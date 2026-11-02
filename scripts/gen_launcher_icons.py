#!/usr/bin/env python3
"""Generate Syncthing Flow launcher icons from the NODE RING spec Rev 07 (§4).

Artifacts:
  * Adaptive icons (API 26+): background field + foreground VectorDrawable +
    monochrome layer — dark and light finishes, plus the application default
    (= dark).
  * Legacy PNG mipmaps (pre-26): ic_launcher{,_dark,_light}[_round].png at
    mdpi..xxxhdpi, rasterized 4x-supersampled with PIL.

Geometry (100x100 space): rail r30 sw6; beads r6.5 at 0/60/120/180/240/300 deg
on r30; arms sw2 C->bead at 60,120,240 deg; hub r8. LINKED beads (with arms)
wear the hub azure; QUIET beads wear cyan. Tokens per spec table.

v1.7.0 (defect: the launcher ring read too large for the icon frame): the
adaptive FOREGROUND content scale was
dropped 1.08 -> 0.75. The outermost mark extent is the beads (r 36.5 in the
100-space): at 1.08 that is 39.4dp from center on the 108dp canvas — OUTSIDE
the 36dp visible-mask radius, i.e. the ring was clipped at the launcher mask
edge. At 0.75 the beads sit at 27.4dp (76% of the visible radius), the rail
outer edge at 24.8dp — a clear inset ring. The group
also translates by canvas/2 - 50*scale so the mark stays optically centered.
Legacy PNGs are UNMASKED full-bleed tiles: their content already sits at 73%
of the tile, so they keep their geometry.

Run: python3 scripts/gen_launcher_icons.py
"""
import math
import os

from PIL import Image, ImageDraw

RES = 'android/app/src/main/res'

# spec tokens (§4)
DARK = dict(field='#001C51', rail='#004596', hub='#069EF9',
            linked='#069EF9', quiet='#0DBCE3', arm='#069EF9',
            mono_ink='#E9F0FB')
LIGHT = dict(field='#EDF3FA', rail='#004596', hub='#069EF9',
             linked='#069EF9', quiet='#0DBCE3', arm='#004596',
             mono_ink='#0F2038')

BEADS = []  # (deg, cx, cy)
for deg in (0, 60, 120, 180, 240, 300):
    r = math.radians(deg)
    BEADS.append((deg, 50 + 30 * math.sin(r), 50 - 30 * math.cos(r)))
ARM_DEGS = (60, 120, 240)


def circle_path(cx, cy, r):
    """VectorDrawable path for a filled circle."""
    return (f'M {cx - r:.2f},{cy:.2f} '
            f'a {r:.2f},{r:.2f} 0 1,0 {2 * r:.2f},0 '
            f'a {r:.2f},{r:.2f} 0 1,0 {-2 * r:.2f},0 Z')


def vector_xml(paths, canvas=100, scale=None):
    body = ''
    if scale:
        # Scale about the origin, then translate the 100-space center (50,50)
        # onto the canvas center so the mark stays optically centered.
        t = canvas / 2 - 50 * scale
        body += (f'  <group android:scaleX="{scale}" android:scaleY="{scale}" '
                 f'android:pivotX="0" android:pivotY="0" '
                 f'android:translateX="{t:.2f}" android:translateY="{t:.2f}">\n')
    for d, color, stroke_w, mode in paths:
        if mode == 'fill':
            body += (f'  <path android:pathData="{d}" '
                     f'android:fillColor="{color}"/>\n')
        else:
            body += (f'  <path android:pathData="{d}" android:strokeColor="{color}" '
                     f'android:strokeWidth="{stroke_w}" '
                     f'android:strokeLineCap="round"/>\n')
    if scale:
        body += '  </group>\n'
    return (f'<vector xmlns:android="http://schemas.android.com/apk/res/android"\n'
            f'    android:width="108dp" android:height="108dp"\n'
            f'    android:viewportWidth="{canvas}" android:viewportHeight="{canvas}">\n'
            f'{body}</vector>\n')


def fg_paths(t, mono_ink=None):
    """Foreground geometry paths: (pathData, color, strokeWidth, mode)."""
    ink_rail = mono_ink or t['rail']
    ink_hub = mono_ink or t['hub']
    ink_arm = mono_ink or t['arm']
    ink_quiet = mono_ink or t['quiet']
    paths = [(f'M 20,50 A 30,30 0 1,1 80,50 A 30,30 0 1,1 20,50 Z' if False else
              circle_path(50, 50, 30).replace(' Z', ''),
              ink_rail, 6, 'stroke')]
    arms = ' '.join(f'M 50,50 L {x:.2f},{y:.2f}' for _, x, y in BEADS
                    if int(_) in ARM_DEGS)
    paths.append((arms, ink_arm, 2, 'stroke'))
    for deg, x, y in BEADS:
        linked = int(deg) in ARM_DEGS
        paths.append((circle_path(x, y, 6.5), mono_ink or
                      (t['linked'] if linked else t['quiet']), 0, 'fill'))
    paths.append((circle_path(50, 50, 8), ink_hub, 0, 'fill'))
    return paths


def adaptive_xml(name_fg, name_bg, name_mono):
    return (f'<?xml version="1.0" encoding="utf-8"?>\n'
            f'<adaptive-icon xmlns:android="http://schemas.android.com/apk/res/android">\n'
            f'  <background android:drawable="@color/{name_bg}"/>\n'
            f'  <foreground android:drawable="@drawable/{name_fg}"/>\n'
            f'  <monochrome android:drawable="@drawable/{name_mono}"/>\n'
            f'</adaptive-icon>\n')


def colors_xml():
    return ('<?xml version="1.0" encoding="utf-8"?>\n<resources>\n'
            f'  <color name="ic_launcher_bg_dark">{DARK["field"]}</color>\n'
            f'  <color name="ic_launcher_bg_light">{LIGHT["field"]}</color>\n'
            '</resources>\n')


def raster(finish, out_prefix, size_px, round_mask):
    """Render one PNG at size_px with 4x supersampling."""
    ss = 4
    px = size_px * ss
    img = Image.new('RGBA', (px, px), (0, 0, 0, 0))
    d = ImageDraw.Draw(img)
    s = px / 100.0
    # field (rounded-rect for legacy square; full circle for round)
    field = tuple(int(finish['field'][i:i + 2], 16) for i in (1, 3, 5)) + (255,)
    if round_mask:
        d.ellipse([0, 0, px, px], fill=field)
    else:
        d.rounded_rectangle([0, 0, px, px], radius=int(26 * s), fill=field)
    def ink(h):
        return tuple(int(h[i:i + 2], 16) for i in (1, 3, 5)) + (255,)

    def p2px(pt):
        return (pt[0] * s, pt[1] * s)

    c = (50 * s, 50 * s)
    rail = ink(finish['rail'])
    # rail
    d.ellipse([(50 - 30) * s, (50 - 30) * s, (50 + 30) * s, (50 + 30) * s],
              outline=rail, width=max(1, int(6 * s)))
    # arms
    arm = ink(finish['arm'])
    for deg, x, y in BEADS:
        if int(deg) in ARM_DEGS:
            d.line([c, p2px((x, y))], fill=arm, width=max(1, int(2 * s)))
    # beads
    for deg, x, y in BEADS:
        linked = int(deg) in ARM_DEGS
        col = ink(finish['linked'] if linked else finish['quiet'])
        r = 6.5 * s
        d.ellipse([x * s - r, y * s - r, x * s + r, y * s + r], fill=col)
    # hub
    hr = 8 * s
    d.ellipse([c[0] - hr, c[1] - hr, c[0] + hr, c[1] + hr],
              fill=ink(finish['hub']))
    if round_mask:
        mask = Image.new('L', (px, px), 0)
        md = ImageDraw.Draw(mask)
        md.ellipse([0, 0, px, px], fill=255)
        out = Image.new('RGBA', (px, px), (0, 0, 0, 0))
        out.paste(img, (0, 0), mask)
        img = out
    img = img.resize((size_px, size_px), Image.LANCZOS)
    img.save(out_prefix + '.png')


DENSITIES = {'mdpi': 48, 'hdpi': 72, 'xhdpi': 96, 'xxhdpi': 144, 'xxxhdpi': 192}


ADAPTIVE_FG_SCALE = 0.75  # v1.7.0: ring inset inside the launcher mask


def main():
    os.makedirs(f'{RES}/values', exist_ok=True)
    with open(f'{RES}/values/ic_launcher_colors.xml', 'w') as f:
        f.write(colors_xml())

    for name, t in (('dark', DARK), ('light', LIGHT)):
        # foreground + monochrome vectors (108dp canvas, content scaled to
        # sit INSIDE the visible mask — see ADAPTIVE_FG_SCALE / header note)
        with open(f'{RES}/drawable/ic_launcher_foreground_{name}.xml', 'w') as f:
            f.write(vector_xml(fg_paths(t), canvas=108, scale=ADAPTIVE_FG_SCALE))
        with open(f'{RES}/drawable/ic_launcher_monochrome_{name}.xml', 'w') as f:
            f.write(vector_xml(fg_paths(t, mono_ink=t['mono_ink']),
                               canvas=108, scale=ADAPTIVE_FG_SCALE))
        # adaptive icon XMLs (square + round)
        for suffix in ('', '_round'):
            fn = f'ic_launcher_{name}{suffix}'
            with open(f'{RES}/mipmap-anydpi-v26/{fn}.xml', 'w') as f:
                f.write(adaptive_xml(f'ic_launcher_foreground_{name}',
                                     f'ic_launcher_bg_{"dark" if name == "dark" else "light"}',
                                     f'ic_launcher_monochrome_{name}'))
        # legacy PNGs
        for dpi, px in DENSITIES.items():
            os.makedirs(f'{RES}/mipmap-{dpi}', exist_ok=True)
            raster(t, f'{RES}/mipmap-{dpi}/ic_launcher_{name}', px, False)
            raster(t, f'{RES}/mipmap-{dpi}/ic_launcher_{name}_round', px, True)

    # application default icon = dark finish (D24: switcher default dark)
    for dpi, px in DENSITIES.items():
        raster(DARK, f'{RES}/mipmap-{dpi}/ic_launcher', px, False)
        raster(DARK, f'{RES}/mipmap-{dpi}/ic_launcher_round', px, True)
    for suffix in ('', '_round'):
        fn = f'ic_launcher{suffix}'
        with open(f'{RES}/mipmap-anydpi-v26/{fn}.xml', 'w') as f:
            f.write(adaptive_xml('ic_launcher_foreground_dark',
                                 'ic_launcher_bg_dark',
                                 'ic_launcher_monochrome_dark'))
    print('launcher icons generated')


if __name__ == '__main__':
    main()
