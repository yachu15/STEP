# Contributing to STEP

English and Chinese reports are welcome. The current executable project is [the PMTiles tool](tools/pmtiles/). Please keep proposals for the wider app separate from bugs in this tool.

## Reproduce an issue

1. Include your OS, `dart --version`, the archive writer and the error code.
2. Describe the expected result and the actual behavior. When a reader accepts an archive that the tool rejects, name the reader and version.
3. Show the smallest change to [the synthetic example](tools/pmtiles/example/create_sample.dart) that reproduces the problem. A failing test is especially useful.

Use synthetic data. Even a raw PMTiles header can contain precise geographic bounds. Leave real map files, private paths, personal messages and credentials out of public reports.

## Send a change

Keep the change focused. For a parser fix, add a case to [the checks](tools/pmtiles/test/check.dart) and link the relevant section of the [format specification](https://github.com/protomaps/PMTiles/blob/main/spec/v3/spec.md). Run the [local checks](tools/pmtiles/#check-changes) and include your results or any checks you could not run. Mention changes to error codes or JSON fields.

## 中文

欢迎用中文提交问题或改进。请注明操作系统、Dart 版本、地图包生成工具、错误码、预期和实际表现。请用合成样例复现问题，真实文件头也可能包含精确地理范围。涉及解析规则时请附规范出处和回归用例，提交时说明已做的检查和未验证的部分。
