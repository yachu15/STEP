import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

/// A synthetic zoom-0 archive. The vector layer "demo" has no features.
Uint8List sampleArchive() {
  final metadata = utf8.encode('{"vector_layers":[{"id":"demo","fields":{}}]}');
  const tile = [0x1a, 8, 0x0a, 4, 100, 101, 109, 111, 0x78, 2];
  // Single-byte varints: one entry, tile ID 0, run 1, length 10, offset 0.
  const root = [1, 0, 1, 10, 1];
  final metadataOffset = 127 + root.length;
  final header = ByteData(127);
  void set(int position, int value) =>
      header.setUint64(position, value, Endian.little);
  final bytes = header.buffer.asUint8List();
  bytes.setAll(0, ascii.encode('PMTiles'));
  bytes[7] = 3;
  set(8, 127);
  set(16, root.length);
  set(24, metadataOffset);
  set(32, metadata.length);
  set(56, metadataOffset + metadata.length);
  set(64, tile.length);
  set(72, 1);
  set(80, 1);
  set(88, 1);
  bytes.setAll(96, [1, 1, 1, 1]);
  for (final (position, degrees) in [
    (102, -180),
    (106, -85),
    (110, 180),
    (114, 85),
  ]) {
    header.setInt32(position, degrees * 10000000, Endian.little);
  }
  return Uint8List.fromList([...bytes, ...root, ...metadata, ...tile]);
}

void main(List<String> args) {
  if (args.length != 1) {
    stderr.writeln('Usage: dart run example/create_sample.dart NEW_FILE');
    exitCode = 2;
    return;
  }
  try {
    final file = File(args.single)..createSync(exclusive: true);
    file.writeAsBytesSync(sampleArchive());
  } on FileSystemException {
    stderr.writeln('Choose a new, writable file. Existing files are kept.');
    exitCode = 3;
  }
}
