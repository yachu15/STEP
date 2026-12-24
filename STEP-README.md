# STEP

[English](README.md) · [离线地图工具](tools/pmtiles/) · [参与贡献](CONTRIBUTING.md) · [MIT 许可证](LICENSE)

STEP 最初关注街边摊贩和临时服务者。一个摊位换了地方，或者今天提前收摊，附近的人怎样判断手上的信息还管不管用？网络不稳定时，又有哪些信息可以留在本地继续使用？

我们正在开发一款以本地处理为主的 Android 应用，希望帮助人们发现附近的服务、活动和可能错过的合作机会，由参与者自己决定是否建立联系。这个仓库公开可独立使用的工具，暂未发布完整 Android 客户端及其构建工程。

## 现在能用什么

[PMTiles v3 文件头检查工具](tools/pmtiles/) 同时提供 Dart 库和命令行入口。离线地图下载中断时，文件头可能还在，后面的瓦片却不完整。工具只读取前 127 字节和文件大小，核对各数据区是否越界或重叠。全程离线，输出不含坐标或文件路径。

## 用一个小样例试试

安装 [Dart SDK](https://dart.dev/get-dart) 3.10 及以上的 3.x 版本。示例生成一个只有空矢量图层的合成地图包，不必下载真实地图。

```sh
git clone https://github.com/yachu15/STEP.git
cd STEP/tools/pmtiles
dart pub get --offline
dart run example/create_sample.dart sample.pmtiles
dart run bin/step_pmtiles.dart sample.pmtiles
```

样例大小为 187 字节，最后一个数据区从偏移量 177 开始，占 10 字节。如果把文件截断到 186 字节，工具会返回 `out_of_bounds`。文件头检查通过只说明布局符合已检查的条件，瓦片内容仍可能损坏。

- 加上 `--json` 可输出便于程序读取的结果，示例见[工具说明](tools/pmtiles/)。
- 在工具目录运行 `dart run test/check.dart` 可复测边界输入和命令行行为。
- 如遇兼容问题，请按[贡献指南](CONTRIBUTING.md)提供合成样例、生成工具版本和错误码。请勿上传真实位置、聊天记录或私人地图包。

[早期方案](STEP-TECHNICAL-SPECIFICATION.md)仅供了解项目沿革。当前可运行的范围以上述说明为准。
