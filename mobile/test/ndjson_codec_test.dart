import 'dart:convert';
import 'dart:typed_data';

import 'package:buddy_mobile/ble/ndjson_codec.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('NdjsonLineBuffer', () {
    test('reassembles fragmented lines', () {
      final buf = NdjsonLineBuffer();
      final a = buf.feed(Uint8List.fromList(utf8.encode('{"total":1')));
      expect(a, isEmpty);
      final b = buf.feed(Uint8List.fromList(utf8.encode(',"running":0}\n')));
      expect(b, ['{"total":1,"running":0}']);
    });

    test('handles multiple lines in one chunk', () {
      final buf = NdjsonLineBuffer();
      final lines = buf.feed(
        Uint8List.fromList(utf8.encode('{"a":1}\n{"b":2}\n')),
      );
      expect(lines, ['{"a":1}', '{"b":2}']);
    });

    test('ignores bare CR/LF', () {
      final buf = NdjsonLineBuffer();
      expect(buf.feed(Uint8List.fromList([0x0A, 0x0D])), isEmpty);
    });
  });

  group('chunkForMtu', () {
    test('splits large payloads', () {
      final data = Uint8List.fromList(List.filled(50, 65));
      final chunks = chunkForMtu(data, 23); // payload 20
      expect(chunks.length, 3);
      expect(chunks.map((c) => c.length).reduce((a, b) => a + b), 50);
    });
  });

  test('encodeNdjsonLine terminates with newline', () {
    final bytes = encodeNdjsonLine({'ack': 'status', 'ok': true});
    final text = utf8.decode(bytes);
    expect(text.endsWith('\n'), isTrue);
    expect(jsonDecode(text.trim())['ack'], 'status');
  });
}
