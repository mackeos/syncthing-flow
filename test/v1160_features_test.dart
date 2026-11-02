/// v1.16.0 model tests: direct-vs-relay connection classification.
///
/// The relay value comes from the m2 paired-session fixture (real engine
/// output: `"type": "relay-server"` carrying the relay's address); the
/// tcp/quic forms follow the engine v2 type scheme and are re-verified
/// live against the pinned v2.1.7 host binary during the release gates.
/// The load-bearing rule: an UNRECOGNIZED type must classify as `unknown`
/// — the UI renders nothing rather than a guess.
library;

import 'package:flutter_test/flutter_test.dart';
import 'package:syncthing_flow/engine/sync_models.dart';

DeviceConnection _conn(String? type) => DeviceConnection(
      connected: true,
      inBytesTotal: 1,
      outBytesTotal: 2,
      type: type,
    );

void main() {
  test('fixture-verified relay value classifies as relay', () {
    expect(_conn('relay-server').kind, ConnectionKind.relay);
  });

  test('direct transports classify as direct', () {
    expect(_conn('tcp-client').kind, ConnectionKind.direct);
    expect(_conn('tcp-server').kind, ConnectionKind.direct);
    expect(_conn('quic-client').kind, ConnectionKind.direct);
    expect(_conn('quic-server').kind, ConnectionKind.direct);
  });

  test('unknown or absent types never guess', () {
    expect(_conn(null).kind, ConnectionKind.unknown);
    expect(_conn('').kind, ConnectionKind.unknown);
    expect(_conn('future-transport').kind, ConnectionKind.unknown);
  });

  test('matching is case-insensitive (v1-style strings still honest)', () {
    expect(_conn('Relay (Client)').kind, ConnectionKind.relay);
    expect(_conn('TCP (Client)').kind, ConnectionKind.direct);
  });
}
