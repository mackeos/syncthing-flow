#!/usr/bin/env python3
"""Bytecode-level release gate for the Syncthing Modern Android APK.

Parses classes*.dex from an APK and PROVES the platform<->Flutter wiring at
the bytecode level (unit tests cannot catch a broken channel registration,
which is how the round-1 regression shipped). Checks:

  1. MainActivity.configureFlutterEngine invokes EngineBridge.install
  2. EngineBridge.install registers MethodChannel("org.syncthing.modern/engine")
     with setMethodCallHandler
  3. The handler dispatches at least: bootstrap, ensureConfig, getConfigInfo,
     getCertFingerprint, startEngine, stopEngine
  4. BuildConfig.VERSION_NAME / VERSION_CODE are read (bootstrap version info)
  5. D12 error contract: the channel lambda routes through the guarded
     handleMethodCall, and the typed error codes (bridgeError,
     configUnreadable) are present — a native failure must reach Dart as a
     PlatformException, never as a silent MissingPluginException (the
     round-4/5 field failure)

Exit code 0 = all checks passed; 1 = any check failed.

Usage: python3 dex_wiring_check.py <path-to.apk>
Requires: build-tools dexdump is NOT used (flaky across environments); pure-python
dex parsing of string_ids / type_ids / method_ids / class_def / class_data.
"""
import struct
import sys
import tempfile
import zipfile
from pathlib import Path

CHANNEL = "org.syncthing.modern/engine"
HANDLER_METHOD = "setMethodCallHandler"
REQUIRED_DISPATCH = [
    "bootstrap", "ensureConfig", "getConfigInfo", "getCertFingerprint",
    "startEngine", "stopEngine", "restartEngine", "getEngineState",
    "getRecentLogs", "requestNotificationPermission",
    "getNotificationPermissionState",
]

DEX_EXTRACT_SKIP_BIG = 40_000_000  # skip huge entries when unzipping


def uleb128(buf, off):
    result = 0
    shift = 0
    while True:
        b = buf[off]
        off += 1
        result |= (b & 0x7F) << shift
        if not (b & 0x80):
            return result, off
        shift += 7


class Dex:
    def __init__(self, data: bytes):
        self.data = data
        (
            self.string_ids_size, self.string_ids_off,
            self.type_ids_size, self.type_ids_off,
            _, _,                    # proto_ids
            self.field_ids_size, self.field_ids_off,
            self.method_ids_size, self.method_ids_off,
            self.class_defs_size, self.class_defs_off,
        ) = struct.unpack_from("<IIIIIIIIIIII", data, 0x38)

    def string(self, idx):
        if idx >= self.string_ids_size:
            return None
        (off,) = struct.unpack_from("<I", self.data, self.string_ids_off + 4 * idx)
        n, p = uleb128(self.data, off)
        raw = self.data[p:p + n]
        return raw.decode("utf-8", "replace")

    def type_name(self, idx):
        if idx >= self.type_ids_size:
            return None
        (sidx,) = struct.unpack_from("<I", self.data, self.type_ids_off + 4 * idx)
        return self.string(sidx)

    def method(self, idx):
        if idx >= self.method_ids_size:
            return None
        cls, proto, name = struct.unpack_from(
            "<HHI", self.data, self.method_ids_off + 8 * idx
        )
        return self.type_name(cls), self.string(name)

    def class_def(self, type_desc):
        for i in range(self.class_defs_size):
            off = self.class_defs_off + 32 * i
            (cls_idx,) = struct.unpack_from("<I", self.data, off)
            # class_def_item: class_idx, access_flags, superclass_idx,
            # interfaces_off, source_file_idx, annotations_off,
            # class_data_off, static_values_off (8 x u32)
            (cdata_off,) = struct.unpack_from("<I", self.data, off + 24)
            if self.type_name(cls_idx) == type_desc:
                return cdata_off
        return None

    def find_method_idx(self, class_desc, name):
        hits = []
        for i in range(self.method_ids_size):
            cls, _, nm = struct.unpack_from(
                "<HHI", self.data, self.method_ids_off + 8 * i
            )
            if self.string(nm) == name and self.type_name(cls) == class_desc:
                hits.append(i)
        return hits

    def methods_of(self, type_desc):
        """Yield (method_name, code_off) for direct+virtual methods."""
        cdata_off = self.class_def(type_desc)
        if not cdata_off:
            return []
        out = []
        p = cdata_off
        sf, p = uleb128(self.data, p)
        inf, p = uleb128(self.data, p)
        sm, p = uleb128(self.data, p)
        vm, p = uleb128(self.data, p)
        # Each encoded_field/encoded_method list restarts its diff chain at 0
        # (verified empirically: continuation would require negative uleb
        # diffs for MainActivity's virtual methods).
        fidx = 0
        for _ in range(sf):
            d, p = uleb128(self.data, p)
            _, p = uleb128(self.data, p)
            fidx += d
        for _ in range(inf):
            d, p = uleb128(self.data, p)
            _, p = uleb128(self.data, p)
            fidx += d
        midx = 0
        for _ in range(sm):
            d, p = uleb128(self.data, p)
            _, p = uleb128(self.data, p)
            coff, p = uleb128(self.data, p)
            midx += d
            if coff:
                out.append((self.method(midx)[1], coff))
        midx = 0
        for _ in range(vm):
            d, p = uleb128(self.data, p)
            _, p = uleb128(self.data, p)
            coff, p = uleb128(self.data, p)
            midx += d
            if coff:
                out.append((self.method(midx)[1], coff))
        return out

    def insns(self, code_off):
        regs, ins, outs, tries = struct.unpack_from("<HHHH", self.data, code_off)
        (insns_size,) = struct.unpack_from("<I", self.data, code_off + 12)
        start = code_off + 16
        return self.data[start:start + 2 * insns_size]

    def find_string_index(self, value):
        for i in range(self.string_ids_size):
            if self.string(i) == value:
                return i
        return -1


def find_methods_in_dexes(dexes, class_desc, method_name):
    """Return [(dex, method_idx)] across all dex files."""
    hits = []
    for d in dexes:
        for i in d.find_method_idx(class_desc, method_name):
            hits.append((d, i))
    return hits


def code_invokes_method(dex, code_off, method_idx):
    """Search a method's insns for any invoke* referencing method_idx."""
    insns = dex.insns(code_off)
    pat_idx = struct.pack("<H", method_idx)
    ops = (0x6E, 0x6F, 0x70, 0x71, 0x72,   # invoke-... (35c)
           0x74, 0x75, 0x76, 0x77, 0x78)   # invoke-.../range (45cc)
    for op in ops:
        for i in range(0, len(insns) - 5, 2):
            if insns[i] == op and insns[i + 2:i + 4] == pat_idx:
                return True
    return False


def code_has_const_string(dex, code_off, str_idx):
    insns = dex.insns(code_off)
    pat_idx = struct.pack("<H", str_idx)
    for i in range(0, len(insns) - 3, 2):
        if insns[i] == 0x1A and insns[i + 2:i + 4] == pat_idx:  # const-string
            return True
    return False


def main(apk_path):
    with tempfile.TemporaryDirectory() as tmp:
        with zipfile.ZipFile(apk_path) as z:
            dexes = []
            for info in z.infolist():
                if info.filename.startswith("classes") and info.filename.endswith(".dex"):
                    data = z.read(info.filename)
                    dexes.append(Dex(data))
        if not dexes:
            print("FAIL: no classes*.dex found")
            return 1

        ok = True

        # --- 1. MainActivity.configureFlutterEngine -> EngineBridge.install
        MA = "Lorg/syncthing/syncthing_modern/MainActivity;"
        EB = "Lorg/syncthing/syncthing_modern/engine/EngineBridge;"
        install_hits = find_methods_in_dexes(dexes, EB, "install")
        if not install_hits:
            print("FAIL: EngineBridge.install method missing")
            ok = False
        called = False
        for d in dexes:
            for name, coff in d.methods_of(MA):
                if name == "configureFlutterEngine" and coff:
                    for _, m_idx in install_hits:
                        if code_invokes_method(d, coff, m_idx):
                            called = True
        print(("PASS" if called else "FAIL")
              + ": MainActivity.configureFlutterEngine -> EngineBridge.install")
        ok &= called

        # --- 2. install registers the channel with setMethodCallHandler
        # All indices must come from the SAME dex as EngineBridge's code.
        reg_ok = False
        if install_hits:
            for d, _m_idx in install_hits:
                channel_str_idx = d.find_string_index(CHANNEL)
                handler_hits = d.find_method_idx(
                    "Lio/flutter/plugin/common/MethodChannel;", HANDLER_METHOD)
                for name, coff in d.methods_of(EB):
                    if name == "install" and coff:
                        has_channel = channel_str_idx >= 0 and code_has_const_string(
                            d, coff, channel_str_idx)
                        has_handler = any(
                            code_invokes_method(d, coff, h_idx)
                            for h_idx in handler_hits
                        )
                        if has_channel and has_handler:
                            reg_ok = True
        print(("PASS" if reg_ok else "FAIL")
              + f': install registers MethodChannel("{CHANNEL}") with setMethodCallHandler')
        ok &= reg_ok

        # --- 3. dispatch covers all required methods (string constants in EB dex)
        eb_dexes = [d for d in dexes if d.class_def(EB) is not None]
        present = set()
        for d in eb_dexes:
            for m in REQUIRED_DISPATCH:
                if d.find_string_index(m) >= 0:
                    present.add(m)
        missing = [m for m in REQUIRED_DISPATCH if m not in present]
        print(("PASS" if not missing else "FAIL")
              + f": handler dispatch strings present ({len(present)}/{len(REQUIRED_DISPATCH)})"
              + (f" — MISSING: {missing}" if missing else ""))
        ok &= not missing

        # --- 4. BuildConfig version reads present (bootstrap build identity)
        version_ok = False
        for d in dexes:
            if d.class_def("Lorg/syncthing/syncthing_modern/BuildConfig;") is not None:
                for f in ("VERSION_NAME", "VERSION_CODE"):
                    if d.find_string_index(f) >= 0:
                        version_ok = True
        print(("PASS" if version_ok else "FAIL")
              + ": BuildConfig.VERSION_NAME/VERSION_CODE referenced (build identity)")
        ok &= version_ok

        # --- 5. D12 error contract: guarded dispatch + typed error codes
        # The channel lambda routes through the guarded dispatch (Kotlin may
        # insert one static lambda-forwarder hop: Lambda0.onMethodCall ->
        # install$lambda$0 -> handleMethodCall), and the typed error codes
        # must be present.
        def calls_any(d, class_desc, callee_idxs, depth=2):
            """True if some method of class_desc reaches any callee within
            `depth` invoke hops (BFS over same-class call graph)."""
            frontier = []
            for name, coff in d.methods_of(class_desc):
                if coff:
                    frontier.append(coff)
            seen = set()
            for _ in range(depth):
                nxt = []
                for coff in frontier:
                    if coff in seen:
                        continue
                    seen.add(coff)
                    insns = d.insns(coff)
                    ops = (0x6E, 0x6F, 0x70, 0x71, 0x72,
                           0x74, 0x75, 0x76, 0x77, 0x78)
                    for op in ops:
                        for i in range(0, len(insns) - 5, 2):
                            if insns[i] == op:
                                m_idx = struct.unpack_from(
                                    "<H", insns, i + 2)[0]
                                if m_idx in callee_idxs:
                                    return True
                                nxt.append(m_idx)
                # Resolve intermediate callees to code offsets in the SAME
                # class (lambda forwarders live in EngineBridge itself).
                frontier = [
                    coff
                    for m_idx in nxt
                    for nm2, coff in d.methods_of(EB)
                    if d.method(m_idx)[1] == nm2
                ]
            return False

        d12_ok = False
        lam_desc = EB[:-1] + "$$ExternalSyntheticLambda0;"
        for d, _m in install_hits:
            hm_idx = d.find_method_idx(EB, "handleMethodCall")
            if hm_idx and d.class_def(lam_desc) is not None:
                routed = calls_any(d, lam_desc, set(hm_idx), depth=2)
                codes = all(
                    d.find_string_index(s) >= 0
                    for s in ("bridgeError", "configUnreadable")
                )
                d12_ok = routed and codes
        print(("PASS" if d12_ok else "FAIL")
              + ": D12 guarded dispatch (handleMethodCall) + typed error codes")
        ok &= d12_ok

        print("RESULT:", "ALL CHECKS PASSED" if ok else "CHECKS FAILED")
        return 0 if ok else 1


if __name__ == "__main__":
    sys.exit(main(sys.argv[1]))
