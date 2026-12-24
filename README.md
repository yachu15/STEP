# STEP

[简体中文](STEP-README.md) · [Map tools](tools/pmtiles/) · [Contributing](CONTRIBUTING.md) · [MIT](LICENSE)

STEP explores how people can discover local services, events and opportunities to work together. It started with a question about street vendors. If a stall moves or closes, how can someone nearby tell whether the information they have is still useful, even on an unreliable connection?

We are developing a local-first Android app. The broader goal is to help people notice opportunities they might otherwise miss and decide for themselves when to connect. This repository contains independently usable open-source tools. It does not contain the Android app or its build files.

## Available now

**[PMTiles v3 header inspector](tools/pmtiles/)** · Dart library and command-line tool

An interrupted map download can leave a file with a plausible header and missing tiles. The inspector compares the declared byte ranges with the actual file length before a map viewer tries to open it. It reads just 127 bytes, works offline and reports no coordinates or file paths.

### Try it without a map download

Use the [Dart SDK](https://dart.dev/get-dart) 3.10 or later in the 3.x series. All examples use a synthetic map with one empty vector layer.

```sh
git clone https://github.com/yachu15/STEP.git
cd STEP/tools/pmtiles
dart pub get --offline
dart run example/create_sample.dart sample.pmtiles
dart run bin/step_pmtiles.dart sample.pmtiles
```

Expected output

```text
PMTiles v3 | mvt | zoom 0..0 | 187 bytes
Compression: internal=none, tiles=none
root: offset=127, length=5
metadata: offset=132, length=45
tiles: offset=177, length=10
```

The last section ends at byte 187 (exclusive). If this file were cut to 186 bytes, the inspector would report `out_of_bounds`. A successful header check cannot verify the tile payload. See the [tool guide](tools/pmtiles/) for JSON output, limitations and tests.

## Participate

Have a map package that opens in another reader but fails this check? Please [open an issue](https://github.com/yachu15/STEP/issues) with a minimal synthetic example, the writer version and the error code. Keep personal location data out of reports. Small fixes and interoperability tests are welcome in English or Chinese.

The [early design notes](STEP-TECHNICAL-SPECIFICATION.md) document past ideas. For runnable code and supported behavior, use the guides above.
