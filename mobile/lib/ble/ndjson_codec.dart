import 'dart:convert';
import 'dart:typed_data';

/// Accumulates BLE write fragments into newline-delimited JSON lines.
class NdjsonLineBuffer {
  final StringBuffer _buf = StringBuffer();
  static const int maxLineBytes = 8192;

  /// Feed raw bytes; returns complete lines (without trailing newline).
  List<String> feed(Uint8List bytes) {
    final out = <String>[];
    for (final b in bytes) {
      if (b == 0x0A || b == 0x0D) {
        if (_buf.isEmpty) continue;
        final line = _buf.toString();
        _buf.clear();
        if (line.isNotEmpty) out.add(line);
      } else {
        if (_buf.length >= maxLineBytes) {
          _buf.clear();
          continue;
        }
        _buf.writeCharCode(b);
      }
    }
    return out;
  }

  void clear() => _buf.clear();
}

/// Encode a JSON object as a single NDJSON line (UTF-8, trailing `\n`).
Uint8List encodeNdjsonLine(Map<String, dynamic> object) {
  return Uint8List.fromList(utf8.encode('${jsonEncode(object)}\n'));
}

/// Split a payload into MTU-sized notification chunks.
/// ATT payload usable bytes ≈ mtu - 3.
List<Uint8List> chunkForMtu(Uint8List data, int mtu) {
  final maxPayload = (mtu - 3).clamp(20, 512);
  if (data.length <= maxPayload) return [data];
  final chunks = <Uint8List>[];
  for (var i = 0; i < data.length; i += maxPayload) {
    final end = (i + maxPayload > data.length) ? data.length : i + maxPayload;
    chunks.add(Uint8List.sublistView(data, i, end));
  }
  return chunks;
}
