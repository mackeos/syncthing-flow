// v1.12.0: the in-app Web GUI navigation guard — the WebView may load ONLY
// the engine's own GUI origin (the loopback HTTPS URL derived natively by
// WebGuiUrls.kt). Everything else is either handed to the system browser or
// blocked outright.
library;

import 'package:flutter_test/flutter_test.dart';
import 'package:syncthing_flow/ui/web_gui_screen.dart';

void main() {
  group('isSameGuiOrigin', () {
    final origin = Uri.parse('https://127.0.0.1:8384/');

    test('accepts the origin itself and its paths', () {
      expect(isSameGuiOrigin(origin, Uri.parse('https://127.0.0.1:8384/')),
          isTrue);
      expect(
          isSameGuiOrigin(
              origin, Uri.parse('https://127.0.0.1:8384/#devices')),
          isTrue);
      expect(
          isSameGuiOrigin(
              origin, Uri.parse('https://127.0.0.1:8384/rest/system/status')),
          isTrue);
    });

    test('accepts relative references resolved to the origin', () {
      expect(
          isSameGuiOrigin(origin, origin.resolve('assets/modal.css')), isTrue);
      expect(
          isSameGuiOrigin(origin, origin.resolve('rest/db/status?folder=x')),
          isTrue);
    });

    test('rejects other ports, hosts and schemes', () {
      expect(isSameGuiOrigin(origin, Uri.parse('https://127.0.0.1:8385/')),
          isFalse);
      expect(isSameGuiOrigin(origin, Uri.parse('https://localhost:8384/')),
          isFalse);
      expect(isSameGuiOrigin(origin, Uri.parse('http://127.0.0.1:8384/')),
          isFalse);
      expect(
          isSameGuiOrigin(
              origin, Uri.parse('https://evil.example.com:8384/')),
          isFalse);
    });

    test('rejects portless https (default 443)', () {
      expect(
          isSameGuiOrigin(origin, Uri.parse('https://127.0.0.1/')), isFalse);
    });

    test('wildcard-derived origins still guard on the loopback form', () {
      // WebGuiUrls.kt rewrites an empty-host bind (":8384") to 127.0.0.1
      // BEFORE this screen ever sees it; the guard only ever compares
      // against that loopback form.
      final wildcardDerived = Uri.parse('https://127.0.0.1:8384/');
      expect(
          isSameGuiOrigin(
              wildcardDerived, Uri.parse('https://0.0.0.0:8384/')),
          isFalse);
    });
  });
}
