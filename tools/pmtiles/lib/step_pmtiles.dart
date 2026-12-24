/// Header-only checks for local PMTiles v3 archives on the Dart VM.
library;

import 'dart:typed_data';

const headerSize = 127;
const _rootLimit = 16384;
const _compressions = ['unknown', 'none', 'gzip', 'brotli', 'zstd'];
const _tileTypes = ['unknown', 'mvt', 'png', 'jpeg', 'webp', 'avif', 'mlt'];

/// A stable error code for applications that localize their own diagnostics.
final class HeaderException extends FormatException {
  final String code;

  const HeaderException(this.code, String message) : super(message);
}

/// An occupied half-open byte range. Empty sections are omitted.
typedef Section = ({String name, int offset, int length});

final class PmtilesHeader {
  final int fileSize;
  final String tileType;
  final String internalCompression;
  final String tileCompression;
  final int minZoom;
  final int maxZoom;

  /// Ordered by position in the archive, regardless of header field order.
  final List<Section> sections;

  PmtilesHeader._(
    this.fileSize,
    this.tileType,
    this.internalCompression,
    this.tileCompression,
    this.minZoom,
    this.maxZoom,
    List<Section> sections,
  ) : sections = List.unmodifiable(sections);

  Map<String, Object> toJson() => {
    'version': 3,
    'fileSize': fileSize,
    'tileType': tileType,
    'internalCompression': internalCompression,
    'tileCompression': tileCompression,
    'minZoom': minZoom,
    'maxZoom': maxZoom,
    'sections': {
      for (final section in sections)
        section.name: {'offset': section.offset, 'length': section.length},
    },
  };
}

/// Inspects the first 127 bytes and checks ranges against the entire file size.
/// This does not read directories, decompress tiles or establish authenticity.
/// Throws [HeaderException] if the layout is unsupported or inconsistent.
PmtilesHeader inspectHeader(Uint8List prefix, {required int fileSize}) {
  if (prefix.length < headerSize || fileSize < headerSize) {
    throw const HeaderException('short_header', 'Expected a 127-byte header.');
  }
  const magic = 'PMTiles';
  for (var i = 0; i < magic.length; i++) {
    if (prefix[i] != magic.codeUnitAt(i)) {
      throw const HeaderException('bad_magic', 'Missing PMTiles signature.');
    }
  }
  if (prefix[7] != 3) {
    throw const HeaderException('unsupported_version', 'Expected PMTiles v3.');
  }

  final data = ByteData.sublistView(prefix, 0, headerSize);
  final sections = <Section>[];

  void readSection(String name, int field, {bool required = false}) {
    final length = data.getUint64(field + 8, Endian.little);
    if (length == 0) {
      if (required) {
        throw HeaderException('empty_section', 'Missing $name section.');
      }
      return;
    }
    final offset = data.getUint64(field, Endian.little);
    // The VM represents uint64 values with bit 63 set as negative ints.
    // Check by subtraction before computing the end to avoid signed overflow.
    if (offset < 0 ||
        length < 0 ||
        offset > fileSize ||
        length > fileSize - offset) {
      throw HeaderException(
        'out_of_bounds',
        'Section "$name" exceeds the file size.',
      );
    }
    if (offset < headerSize) {
      throw HeaderException(
        'header_overlap',
        'Section "$name" starts inside the header.',
      );
    }
    if (name == 'root' && offset + length > _rootLimit) {
      throw const HeaderException(
        'root_limit',
        'Root must fit in the first 16 KiB.',
      );
    }
    sections.add((name: name, offset: offset, length: length));
  }

  readSection('root', 8, required: true);
  readSection('metadata', 24, required: true);
  readSection('leaves', 40);
  readSection('tiles', 56);
  sections.sort((a, b) => a.offset.compareTo(b.offset));
  for (var i = 1; i < sections.length; i++) {
    final previous = sections[i - 1];
    if (previous.offset + previous.length > sections[i].offset) {
      throw HeaderException(
        'section_overlap',
        '${previous.name} overlaps ${sections[i].name}.',
      );
    }
  }

  if (prefix[96] > 1) {
    throw const HeaderException('clustered_flag', 'Invalid clustered flag.');
  }
  if (prefix[97] >= _compressions.length ||
      prefix[98] >= _compressions.length) {
    throw const HeaderException('compression', 'Unknown compression code.');
  }
  if (prefix[99] >= _tileTypes.length) {
    throw const HeaderException('tile_type', 'Unknown tile type code.');
  }
  if (prefix[100] > prefix[101]) {
    throw const HeaderException(
      'zoom_order',
      'Minimum zoom exceeds maximum zoom.',
    );
  }

  return PmtilesHeader._(
    fileSize,
    _tileTypes[prefix[99]],
    _compressions[prefix[97]],
    _compressions[prefix[98]],
    prefix[100],
    prefix[101],
    sections,
  );
}
