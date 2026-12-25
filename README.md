<h1 align="center"><img src="docs/cover.svg" width="100%" alt="听澜 · WaveLeaf 手机版"></h1>

<div align="center">

**把本地音乐整理成歌单，从首字母索引找到歌，再从右侧队列安排下一首。**

[上手指南](docs/guide.md)　·　[资料导出](docs/library.md)　·　[插件中心](docs/plugins.md)　·　[开发与验收](docs/build.md)　·　[源码地图](sourcemap/INDEX.md)　·　[桌面版](https://github.com/lyidle/waveleaf-desktop)

</div>

| [![安卓专辑浏览](docs/albums.png)](docs/albums.png) | [![安卓封面与播放控制](docs/player.png)](docs/player.png) | [![安卓同步歌词](docs/lyrics.png)](docs/lyrics.png) |
| :---: | :---: | :---: |
| 专辑浏览 | 封面与播放控制 | 同步歌词 |

<p align="center"><sub>Android 16 模拟器实拍 · 演示数据 · 点击图片可查看原图</sub></p>

## 从一首歌开始

在「设置 → 应用字体」切换**霞鹜文楷**与 **Mochi Mono**，默认使用文楷。「歌词字体」只影响播放页歌词，换界面字体后仍保留原来的歌词排版。

1. **整理曲库**　Android 可选择音乐文件或文件夹。按专辑、歌手或收藏浏览，打开歌曲菜单加入歌单。移出曲库会保留原文件。
2. **接着听**　曲目较多时点右侧 A–Z 展开索引。Android 上轻点字母可平滑滚到对应位置，沿索引拖动可连续定位。在迷你播放器或播放页打开队列，定位当前歌曲，或移出不想听的歌曲。长按 Android 列表里的歌曲可以多选播放、加入队尾或加入歌单。
3. **回顾**　从左上角「音乐库」进入最近播放和收听统计，查看近 7 天、近 30 天、今年或全部记录。
4. **带到电脑**　在「音乐库 → 导出音乐库资料」保存歌曲信息、收藏、歌单顺序和已关联的歌词。音频仍在原位置。[了解导出内容](docs/library.md)

| [![安卓展开首字母索引](docs/index.png)](docs/index.png) | [![安卓只播放选中的歌曲](docs/batch.png)](docs/batch.png) | [![安卓右侧队列 · 深色模式](docs/queue.png)](docs/queue.png) |
| :---: | :---: | :---: |
| 展开首字母索引 | 只播放选中的歌曲 | 右侧队列 · 深色模式 |

<details>
<summary>查看歌曲列表、收听统计和插件中心</summary>

| [![安卓歌曲与迷你播放器](docs/library.png)](docs/library.png) | [![安卓收听统计](docs/statistics.png)](docs/statistics.png) | [![安卓插件中心 · 歌词配色](docs/plugins.png)](docs/plugins.png) |
| :---: | :---: | :---: |
| 歌曲与迷你播放器 | 收听统计 | 插件中心 · 歌词配色 |

</details>

## 版本与平台

当前版本 **0.1.0**。Android 构建号 **106**，通用签名 APK 约 **14.35 MiB**。在 Android 16 x86_64 模拟器上覆盖安装后，系统设置显示应用本体为 **19.35 MB**，不含个人数据和缓存。APK 启用了 R8 和资源收缩，安装占用随设备和系统而变。

| 平台 | 系统和架构 | 界面与验收范围 |
| --- | --- | --- |
| Android | 8.0 起，API 26–36，目标 API 36 | Jetpack Compose。已在 Android 8.0 和 16 的 x86_64 模拟器安装正式包，检查启动和横竖屏，另在 16 检查夜间模式和覆盖升级。 |
| iOS | 16.0 起，arm64 设备，Apple 芯片和 Intel 模拟器目标 | SwiftUI。Swift 语法、存储和导出格式已检查，完整构建和签名需在 Xcode 验证。 |
| 鸿蒙手机 | HarmonyOS 5.1.0，API 18，arm64-v8a | ArkUI 与 Kotlin/Native。已构建未签名 HAP，设备运行需要本地签名。 |

三个客户端使用 Kotlin Multiplatform 共享业务规则，分别使用平台文件选择器与本机存储。手机和电脑可以订阅同一类插件，个人数据分别保存在各设备上。

## 插件中心

打开 **设置 → 插件中心**，预览同一套歌词配色在浅色和深色背景上的效果。订阅后到「已安装」启用，播放页会应用所选配色。

离线时仍可使用内置目录和已订阅内容。遇到标识相同、来源或作者不同的插件，应用会保留原订阅，可点「查看旧版」核对。更新与卸载由你决定。

想分享自己的作品，可以从[内置目录](plugins/catalog.tsv)复制一条记录，按[插件制作与投稿](docs/plugins.md)校验并提交到[社区目录](https://github.com/lyidle/waveleaf-desktop/blob/main/plugins/catalog.tsv)。插件只保存颜色值，不运行第三方脚本。

## 字体与离线使用

[霞鹜文楷](https://github.com/lxgw/LxgwWenKai/releases/tag/v1.530)与 [Mochi Mono](https://github.com/Euphrosina/mochi-mono) 随应用提供。两套字体均保留完整的 Regular 字库，离线可用。字体许可见[霞鹜文楷](fonts/OFL-LXGW.txt)和 [Mochi Mono](fonts/OFL.txt)。

## 开发与签名

准备 Node.js 20 或更新版本、JDK 17、Android SDK 36 和 Build Tools 35.0.0。Windows 运行 [`.\scripts\dev.ps1`](scripts/dev.ps1)，其他平台使用同一个 [Node.js 菜单](scripts/dev.mjs)。

```sh
node scripts/dev.mjs
node scripts/dev.mjs check
node scripts/dev.mjs android-qa --plan
node scripts/dev.mjs release
```

开发包使用 `app.waveleaf.mobile.dev`，可与正式包 `app.waveleaf.mobile` 共存。正式包签名只在本机进行，仓库仅保存[发布证书指纹](scripts/signing/android.sha256)。环境配置、隔离模拟器、验签步骤和其他平台构建见[构建指南](docs/build.md)。

[维护约定](AGENTS.md) · [GPL-3.0-only](LICENSE) · [第三方许可](THIRD-PARTY.txt)
