# Sekiya 文档站原型

基于 [Astro](https://astro.build/) + [Starlight](https://starlight.astro.build/) + [`@m3e/web`](https://matraic.github.io/m3e/) 的文档站本地原型。

`docs/` 和仓库根目录的 `README.md` 不会被修改：构建脚本把文档和 README 复制处理后写入被忽略的生成目录，站点源码与主题都在 `site/` 里。首页由 `site/home.md` 独立维护，不再解析 README 的章节结构。

## 本地预览

需要 Node.js 22.23.4 或更高版本，并使用 corepack 提供的 pnpm。

```sh
corepack enable pnpm
cd site
pnpm install
pnpm dev
```

打开 <http://localhost:4321/>。开发模式不显示站内搜索结果；需要验证搜索时使用完整构建：

```sh
pnpm build
pnpm preview
```

其他命令：

- `pnpm check`：生成内容并运行 Astro 类型检查。
- `pnpm run prepare:content`：只执行内容准备脚本。

## 结构

| 路径 | 作用 |
| --- | --- |
| `scripts/prepare-content.mjs` | 复制 `docs/` 资源、生成 Starlight 页面和 README 文档页、从 `home.md` 生成首页、生成侧栏与更新日志数据、压缩宣传图 |
| `home.md` | 站点自有首页源文件，包含 hero 文案、按钮和占位符 |
| `site.config.mjs` | 站点地址、`base` 路径和仓库链接 |
| `astro.config.mjs` | Starlight 配置、组件覆盖与主题色入口 |
| `src/components/` | M3E 风格的头部、M3E 主题外壳、页面标题、翻页和页脚 |
| `src/scripts/m3e-runtime.ts` | 注册 `@m3e/web` 组件和 SVG 图标，同步 Starlight 与 M3E 的明暗主题 |
| `src/styles/m3e.css` | 品牌色板、首页 landing 和各页样式 |
| `src/content/i18n/zh-CN.json` | 补充 Starlight 未提供的中文 Pagefind 搜索界面文案 |
| `public/` | 手写的站点图标，加上脚本生成的文档附件、`LICENSE`、`pubspec.lock` 和压缩宣传图 |

以下目录由脚本生成并已忽略：`src/content/docs/`、`src/generated/`、`public/docs/`、`public/home/`、`public/LICENSE`、`public/pubspec.lock`。

## 内容映射规则

- `docs/*.md` 生成到站点 `/docs/<name>/`，正文第一个 H1 会变成页面标题，正文中不再重复显示。
- `docs/release-x.y.z.md` 生成到 `/docs/release-x-y-z/`，侧栏标签显示为 `x.y.z`；新版本发布说明放进 `docs/` 后会自动出现在“更新日志”中。
- 根目录 `README.md` 原样生成到 `/docs/readme/`，侧栏第一项显示为“项目说明”。不再解析 README 的章节、列表或链接数量，README 任意增删章节都只会反映在文档页里。
- README 里的 Markdown 相对链接和原始 HTML 相对路径会转换为站点地址；顶部 `<picture>` 字标会转换为跟随站点明暗主题的两个 `<img>`；README 新引用的仓库本地文件会自动复制到站点中。
- 文档里的 Markdown 相对链接会转换为站点路由；`../LICENSE`、`../pubspec.lock`、图片、视频和品牌 SVG 都会复制到站点中。
- 首页只包含 hero（字标、简介、下载与阅读文档按钮、最新版本链接和宣传图），内容写在 `home.md` 中；构建时替换 `{{BASE}}`、`{{RELEASES_URL}}`、`{{README_URL}}`、`{{LATEST_RELEASE}}`、`{{LATEST_RELEASE_URL}}` 这些占位符，因此最新版本链接会自动跟随 `docs/release-*.md`。
- 新增普通文档页面会自动进入“更多”分组；如果需要固定顺序或单独分组，在 `scripts/prepare-content.mjs` 的 `buildSidebar()` 中调整。

## 部署

- 正式站点地址为 <https://sekiya.skono.dev>，`site.config.mjs` 中 `site` 指向该域名、`base` 为 `/`，`public/CNAME` 随构建产物一起发布。
- `.github/workflows/docs.yml` 在 `main` 分支的文档相关文件（`site/**`、`docs/**`、`README.md`、`LICENSE`、`pubspec.lock` 和工作流文件本身）更新时自动构建 `site/`，并通过 GitHub Actions 部署到 GitHub Pages；也可以在 Actions 页面手动触发 `workflow_dispatch`。
- 首次部署前需要仓库管理员在 **Settings → Pages** 把 Source 设为 **GitHub Actions**，配置自定义域名并启用 HTTPS。
