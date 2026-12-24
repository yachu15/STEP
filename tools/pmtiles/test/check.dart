import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:step_pmtiles/step_pmtiles.dart';

import '../example/create_sample.dart' as example;

void expect(bool ok, String reason) {
  if (!ok) throw StateError(reason);
}

void main() {
  final archive = example.sampleArchive();
  final prefix = Uint8List.sublistView(archive, 0, headerSize);
  PmtilesHeader inspect(Uint8List bytes, [int? size]) =>
      inspectHeader(bytes, fileSize: size ?? archive.length);
  final header = inspect(prefix);
  expect(header.fileSize == 187 && header.tileType == 'mvt', 'sample summary');
  expect(header.sections.length == 3, 'omit absent leaves');
  expect(
    header.sections.last == (name: 'tiles', offset: 177, length: 10),
    'tile range',
  );
  final padded = Uint8List.fromList([0, 0, ...archive]);
  expect(
    inspect(Uint8List.sublistView(padded, 2)).minZoom == 0,
    'nonzero view offset',
  );

  Uint8List fields(Map<int, int> values) {
    final bytes = Uint8List.fromList(prefix);
    final data = ByteData.sublistView(bytes);
    values.forEach(
      (index, value) => data.setUint64(index, value, Endian.little),
    );
    return bytes;
  }

  // Legal section orders are not limited to root, metadata, leaves, tiles.
  final reordered = inspect(fields({24: 142, 56: 132}));
  expect(reordered.sections[1].name == 'tiles', 'relocated tile data');
  final atLimit = inspect(fields({8: 16379}), 16384);
  expect(atLimit.sections.last.name == 'root', 'root ending at 16 KiB');
  final large = inspect(fields({56: 1 << 33}), (1 << 33) + 10);
  expect(large.sections.last.offset == 1 << 33, '64-bit offsets');
  expect(
    inspect(fields({40: 187, 48: 6}), 193).sections.last.name == 'leaves',
    'leaf section',
  );
  expect(
    inspect(fields({64: 0})..[99] = 6).tileType == 'mlt',
    'empty MLT archive',
  );
  expect(
    inspect(Uint8List.fromList(prefix)..[99] = 0).tileType == 'unknown',
    'unknown tile type',
  );

  void reject(String code, Uint8List bytes, [int? size]) {
    try {
      inspect(bytes, size);
    } on HeaderException catch (e) {
      expect(e.code == code, 'expected $code, got ${e.code}');
      return;
    }
    throw StateError('expected $code');
  }

  for (var i = 0; i < headerSize; i++) {
    reject('short_header', Uint8List.sublistView(prefix, 0, i));
  }
  reject('short_header', prefix, 126);
  reject('out_of_bounds', prefix, 186);
  reject('out_of_bounds', fields({56: -1}));
  reject('out_of_bounds', fields({64: -1}));
  reject('out_of_bounds', fields({56: 0x7ffffffffffffffe}), 0x7fffffffffffffff);
  reject('header_overlap', fields({8: 126}));
  reject('section_overlap', fields({24: 131}));
  reject('section_overlap', fields({40: 177, 48: 2}));
  reject('root_limit', fields({8: 16380}), 16385);
  reject('empty_section', fields({16: 0}));
  reject('empty_section', fields({32: 0}));
  for (final (field, value, code) in [
    (0, 0, 'bad_magic'),
    (7, 4, 'unsupported_version'),
    (96, 2, 'clustered_flag'),
    (97, 5, 'compression'),
    (98, 5, 'compression'),
    (99, 7, 'tile_type'),
    (100, 1, 'zoom_order'),
  ]) {
    reject(code, Uint8List.fromList(prefix)..[field] = value);
  }
  stdout.writeln('Header checks passed.');
  checkCli(archive);
}

void checkCli(Uint8List archive) {
  final temp = Directory.systemTemp.createTempSync('step-pmtiles-');
  final file = File.fromUri(temp.uri.resolve('local sample.pmtiles'));
  final binary = File.fromUri(
    temp.uri.resolve(Platform.isWindows ? 'step-pmtiles.exe' : 'step-pmtiles'),
  );
  try {
    // Exercise the native CLI and its exit status without a launcher in between.
    final build = Process.runSync(Platform.resolvedExecutable, [
      'compile',
      'exe',
      'bin/step_pmtiles.dart',
      '-o',
      binary.path,
    ]);
    expect(build.exitCode == 0, 'CLI build failed: ${build.stderr}');
    ProcessResult run(List<String> args, int expectedExit) {
      final result = Process.runSync(
        binary.path,
        args,
        stdoutEncoding: utf8,
        stderrEncoding: utf8,
      );
      expect(
        result.exitCode == expectedExit,
        'expected exit $expectedExit, got ${result.exitCode}: ${result.stderr}',
      );
      expect(
        !'${result.stdout}${result.stderr}'.contains(file.path),
        'local path exposed',
      );
      return result;
    }

    run([], 2);
    run(['--help'], 0);
    run(['--json', file.path], 3);
    file.writeAsBytesSync(archive);
    final ok = run(['--json', '--', file.path], 0);
    expect(
      jsonDecode(ok.stdout)['sections']['tiles']['length'] == 10,
      'JSON tile length',
    );
    expect(ok.stderr == '', 'stderr on success');
    file.writeAsBytesSync(archive.sublist(0, archive.length - 1));
    final bad = run(['--json', file.path], 1);
    expect(
      jsonDecode(bad.stderr)['error'] == 'out_of_bounds' && bad.stdout == '',
      'JSON diagnostic',
    );
    stdout.writeln('CLI checks passed.');
  } finally {
    if (file.existsSync()) file.deleteSync();
    if (binary.existsSync()) binary.deleteSync();
    temp.deleteSync();
  }
}
