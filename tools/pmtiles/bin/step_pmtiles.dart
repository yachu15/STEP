import 'dart:convert';
import 'dart:io';

import 'package:step_pmtiles/step_pmtiles.dart';

const usage = 'Usage: dart run bin/step_pmtiles.dart [--json] [--] FILE';

void main(List<String> args) {
  if (args.length == 1 && const ['-h', '--help'].contains(args.first)) {
    stdout.writeln(usage);
    return;
  }
  final json = args.isNotEmpty && args.first == '--json';
  final rest = args.skip(json ? 1 : 0).toList();
  final escaped = rest.isNotEmpty && rest.first == '--';
  if (rest.length != (escaped ? 2 : 1) ||
      (!escaped && rest.first.startsWith('-'))) {
    stderr.writeln(usage);
    exitCode = 2;
    return;
  }

  void fail(int status, String code, String message) {
    stderr.writeln(
      json
          ? jsonEncode({'error': code, 'message': message})
          : '$code: $message',
    );
    exitCode = status;
  }

  try {
    final file = File(rest.last);
    if (FileSystemEntity.typeSync(file.path) != FileSystemEntityType.file) {
      fail(3, 'io', 'Expected a readable local file.');
      return;
    }
    final input = file.openSync();
    final PmtilesHeader header;
    try {
      header = inspectHeader(
        input.readSync(headerSize),
        fileSize: input.lengthSync(),
      );
    } finally {
      input.closeSync();
    }
    if (json) {
      stdout.writeln(jsonEncode(header));
    } else {
      stdout.writeln(
        'PMTiles v3 | ${header.tileType} | zoom ${header.minZoom}..${header.maxZoom} | ${header.fileSize} bytes',
      );
      stdout.writeln(
        'Compression: internal=${header.internalCompression}, tiles=${header.tileCompression}',
      );
      for (final section in header.sections) {
        stdout.writeln(
          '${section.name}: offset=${section.offset}, length=${section.length}',
        );
      }
    }
  } on HeaderException catch (error) {
    fail(1, error.code, error.message);
  } on FileSystemException {
    fail(3, 'io', 'Cannot read the local file.');
  }
}
