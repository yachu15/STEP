# PMTiles v3 header inspector

[STEP](../../README.md) · [中文快速开始](../../STEP-README.md) · [PMTiles v3 specification](https://github.com/protomaps/PMTiles/blob/main/spec/v3/spec.md)

Use this small Dart VM library or CLI to check a local archive before opening it in a map renderer. It has no third-party dependencies and makes no network requests. It reads the fixed header and compares section bounds with the file size. Memory use does not grow with the map.

## Run

From this directory with Dart 3.10 or later in the 3.x series, choose a new filename for the example. The generator refuses to overwrite an existing file.

```sh
dart pub get --offline
dart run example/create_sample.dart local.pmtiles
dart run bin/step_pmtiles.dart --json local.pmtiles
```

```json
{
  "version": 3,
  "fileSize": 187,
  "tileType": "mvt",
  "internalCompression": "none",
  "tileCompression": "none",
  "minZoom": 0,
  "maxZoom": 0,
  "sections": {
    "root": {"offset": 127, "length": 5},
    "metadata": {"offset": 132, "length": 45},
    "tiles": {"offset": 177, "length": 10}
  }
}
```

Use `--` before a filename beginning with a dash. For automated checks, compile the program once with `dart compile exe bin/step_pmtiles.dart -o step-pmtiles` (use `step-pmtiles.exe` on Windows). Run the resulting binary directly to get its native exit status.

| Exit | Meaning | Next step |
| --- | --- | --- |
| 0 | Header checks passed or help requested | Continue with a full reader if needed |
| 1 | Unsupported or inconsistent header | Check the error code and archive source |
| 2 | Incorrect arguments | Run with `--help` |
| 3 | File unavailable | Check the path and read permissions |

Success goes to stdout. With `--json`, errors 1 and 3 go to stderr as a single JSON object. For example, truncating the sample by one byte produces the following diagnostic.

```json
{"error":"out_of_bounds","message":"Section \"tiles\" exceeds the file size."}
```

## Use as a library

```dart
import 'dart:io';
import 'package:step_pmtiles/step_pmtiles.dart';

PmtilesHeader inspectFile(File archive) {
  final input = archive.openSync();
  try {
    return inspectHeader(input.readSync(headerSize), fileSize: input.lengthSync());
  } finally {
    input.closeSync();
  }
}
```

Pass the full archive length, even when the buffer only contains the header. Catch `HeaderException` for format errors and use its `code` when translating messages.

## What gets checked

- Magic bytes, version, zoom order, clustered flag, compression and tile type codes.
- A nonempty root and metadata section. The root must end within the first 16 KiB.
- Occupied sections must fit inside the file without overlapping each other or the header. Reordered sections and gaps are allowed. Empty leaf and tile ranges are omitted.
- The tool accepts file positions that fit in signed 64-bit integers on the Dart VM.

The tool does not decode directories, inspect metadata or coordinates, decompress tiles, or authenticate the source. Same-length content corruption can pass. Do not use this check alone to decide that an archive is safe or complete.

## Check changes

```sh
dart format --output=none --set-exit-if-changed bin lib example test
dart analyze --fatal-infos
dart run test/check.dart
```

The checks generate bytes in memory and build a temporary native executable. They exercise every short prefix length, the 16 KiB boundary, large offsets, overlap, reordered sections, JSON diagnostics and exit codes. No external map is required.
