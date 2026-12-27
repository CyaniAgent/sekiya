# 第三方组件说明

Sekiya 的项目许可见 [LICENSE](../LICENSE)。依赖包的版本和来源以 [pubspec.lock](../pubspec.lock) 为准。在应用的「关于 Sekiya → 开源许可」中可以阅读 Flutter 汇总的版权信息和许可正文。Android APK 中对应的文件是 `assets/flutter_assets/NOTICES.Z`。

| 组件 | 用途 | 许可与源码 |
| --- | --- | --- |
| Flutter、Dart | 界面与运行时 | [Flutter](https://github.com/flutter/flutter/blob/stable/LICENSE)、[Dart](https://github.com/dart-lang/sdk/blob/main/LICENSE) |
| material_ui | 界面组件、字标 i 上的十二瓣圆点（MaterialShapes.cookie12Sided） | [许可正文](brand/material_ui-LICENSE.txt) |
| ottohub_sdk_dart 1.3.0 | OTTOhub 与直播接口 | [源码与 MIT 许可](https://github.com/SakuraCake/ottohub_sdk_dart/tree/v1.3.0) |
| media_kit、media_kit_video、media_kit_libs_video | 播放控制和画面 | [media-kit](https://github.com/media-kit/media-kit)（MIT） |
| video_player、file_selector、image_picker_android、path_provider、shared_preferences | 系统播放器、照片与文件选择、本机设置 | [Flutter Packages](https://github.com/flutter/packages) |
| canvas_danmaku | 弹幕绘制 | [MIT 许可](https://pub.dev/packages/canvas_danmaku/versions/0.3.4/license) |
| Dio、image、provider | 文件传输、图片处理与状态管理 | [Dio](https://pub.dev/packages/dio/license)、[image](https://pub.dev/packages/image/license)、[provider](https://pub.dev/packages/provider/license)（MIT） |

## Android 原生播放库

`media_kit_libs_android_video` 1.3.8 使用 [libmpv Android 构建 v1.1.7](https://github.com/media-kit/libmpv-android-video-build/releases/tag/v1.1.7) 的默认分架构包。原生库及其依赖分别适用上游许可。可查看[对应的构建脚本与源码版本](https://github.com/media-kit/libmpv-android-video-build/tree/v1.1.7/buildscripts)、[mpv](https://github.com/mpv-player/mpv) 和 [FFmpeg](https://github.com/FFmpeg/FFmpeg)。

## 0.1.0 安装包的 SDK 来源

0.1.0 的 Android 安装包在 SDK 标记为 1.2.0 前生成。与 [1.2.0 提交](https://github.com/SakuraCake/ottohub_sdk_dart/commit/079ea42f942dce5f96aaffb9de29e0a9a47d164c) 对比，SDK 的 `lib/` 下有两个文件存在差异。旧安装包沿用 1.1.0 的默认 User-Agent，正式 SDK 更新了该版本标识，并在已弃用的 `requestImageUpload` 方法中保留旧 JSON 上传方式。Sekiya 使用 `uploadImage` 流式上传。

0.4.2 锁定 `ottohub_sdk_dart` 1.3.0 对应的 [Git 提交](https://github.com/SakuraCake/ottohub_sdk_dart/commit/d5509d0e72d3df68ab69170f3106fec8f4c1859f)。
