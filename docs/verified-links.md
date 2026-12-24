# 安装后默认打开站点链接

Sekiya 已在 Android manifest 声明 App Links，并在 iOS/macOS 配置 Associated Domains。要让系统在未手动勾选域名时识别应用，**每个域名都必须从自己的网站发布与正式签名匹配的关联文件**。从裸域到 `www` 的跳转对关联文件也不能例外。用户之前显式关闭「打开支持的链接」时，应用不能覆盖该选择。

| 域名 | 交给 Sekiya 的公开路径 |
| --- | --- |
| `ottohub.cn`、`www.ottohub.cn` | `/v/*`、`/u/*`、`/b/*`、`/channel/*`、`/media/*` |
| `seiga.ottohub.cn` | `/seiga/*` |
| `otoo.live` | `/live/*` 和根路径下的房间 UUID |

## Android

四个域名分别通过 HTTPS 直返 `200` 和 `Content-Type: application/json`，文件位于 `/.well-known/assetlinks.json`。将以下声明与站点已有的关联合并：

```json
[
  {
    "relation": ["delegate_permission/common.handle_all_urls"],
    "target": {
      "namespace": "android_app",
      "package_name": "dev.skono.sekiya",
      "sha256_cert_fingerprints": ["<正式安装包签名证书的 SHA-256 指纹>"]
    }
  }
]
```

从分发的 APK（`apksigner verify --print-certs Sekiya.apk`）或 Play Console 的 **应用签名密钥证书**取指纹，不使用上传证书。电视版如也需要验证，添加 `dev.skono.sekiya.tv` 的独立声明及其签名。不要加入开发或测试签名。

在装有正式包的 Android 12+ 真机上执行，等系统完成验证后检查四个域名均为 `verified`，再从另一应用点击对应公开链接：

```sh
adb shell pm verify-app-links --re-verify dev.skono.sekiya
adb shell pm get-app-links dev.skono.sekiya
```

## iOS / macOS

各域名通过 HTTPS、无重定向地在 `/.well-known/apple-app-site-association` 返回 JSON（文件名不带扩展名）。将 `appIDs` 换成正式构建的 Application Identifier（App ID prefix + bundle ID；从签名配置核对）。各站仅列与上表对应的路径。例如主站：

```json
{
  "applinks": {
    "details": [
      {
        "appIDs": ["<App ID prefix>.dev.skono.sekiya"],
        "components": [
          {"/": "/v/*"},
          {"/": "/u/*"},
          {"/": "/b/*"},
          {"/": "/channel/*"},
          {"/": "/media/*"}
        ]
      }
    ]
  }
}
```

静画站用 `/seiga/*`，直播站用 `/live/*` 及 `/????????-????-????-????-????????????`。发布后用签名安装包，从 Safari 以外的应用点开关联链接，检查正确进入内容页，并确认站点首页仍留在浏览器。
