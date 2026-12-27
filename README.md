<h1>
  <picture>
    <source media="(prefers-color-scheme: dark)" srcset="docs/brand/sekiya-dark.svg">
    <img alt="Sekiya" src="docs/brand/sekiya.svg" width="262">
  </picture>
</h1>

Sekiya 是面向 Android 手机、平板和 Android TV 的第三方 Flutter 客户端，用于浏览与播放 OTTOhub 内容，也支持单独登录 otoo.live。

[下载最新版本](https://github.com/CyaniAgent/sekiya/releases/latest) · [功能与数据说明](docs/coverage.md) · [0.4.2 更新说明](docs/release-0.4.2.md)

## 功能

- 推荐、热门、最新、动态、发现、搜索、频道、收藏和历史
- 视频播放、弹幕、评论、直播、听视频和后台音频
- 私信、系统消息、评论我的、@我的、审核日志和参演邀请
- 图片查看器、图片收纳、稍后再看、下载缓存
- OTTOhub 与 otoo.live 多账号登录
- 手机与电视布局、遥控器操作、画中画和系统媒体控制
- 主题、语言、导航、播放、弹幕、隐私和缓存设置

消息页支持发起聊天、设置关注自动回复和一键已读。进入会话后会在本地标记已读。

图片使用稳定的缓存身份和分级尺寸，避免消息刷新或布局变化时重复请求。图集支持翻页、缩放、拖动关闭、下载和收藏。上传与下载状态使用波浪进度条。

## 开发

需要 Flutter 3.50 或更高版本、Dart 3.14 或更高版本和 JDK 21。

```sh
git clone https://github.com/CyaniAgent/sekiya.git
cd sekiya
flutter pub get
flutter analyze
flutter test
```

运行 Windows 调试版

```sh
flutter run -d windows
```

运行 Android 调试版

```sh
flutter run --flavor mobile
flutter run --flavor tv
```

Windows 集成测试默认使用游客数据。弹幕集成测试只读，发送测试弹幕需要显式设置 `SEKIYA_POST_TEST_DANMAKU=true`，并登录测试视频作者账号。

```sh
flutter test integration_test/danmaku_test.dart -d windows --flavor verification --dart-define=SEKIYA_TEST_DANMAKU=true
```

## Android 发布

正式构建前设置 `SEKIYA_SIGNING_PROPERTIES`，并沿用已有安装使用的签名配置。

```sh
flutter build apk --release --flavor mobile
flutter build apk --release --flavor tv
```

输出位于 `build/app/outputs/flutter-apk/`。手机版应用 ID 为 `dev.skono.sekiya`，电视版应用 ID 为 `dev.skono.sekiya.tv`。当前版本为 `0.4.2+4002`。

## 目录

- `lib/data` 保存 SDK 适配、账号、缓存和本地数据
- `lib/domain` 保存内容模型与通用格式处理
- `lib/ui` 保存页面、导航、消息和图片查看器
- `lib/player` 保存播放、听视频、弹幕和系统媒体控制
- `test` 与 `integration_test` 保存自动化测试

Sekiya 是独立的第三方客户端，与 OTTOhub、otoo.live 没有官方隶属关系。项目使用 GPL v3 或更高版本许可。
