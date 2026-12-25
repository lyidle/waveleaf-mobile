# 听澜手机端源码地图

[仓库首页](../README.md) · [构建与验收](../docs/build.md) · [插件开发](../docs/plugins.md)

在仓库根目录执行 `node sourcemap/map.mjs check` 检查文件归属和应用标识。新增模块时先在 [project.json](project.json) 指定目录，再用 `node sourcemap/map.mjs update` 更新本页。

| 模块 | 职责 | 文件数 |
| --- | --- | ---: |
| [共享业务](#共享业务) | 曲库筛选和分组、歌单排序、顺序与随机队列、歌词、标签和配色插件 | 10 |
| [测试](#测试) | 共享层与桥接、Android 单元测试和模拟器数据库回归、Swift 存储回归 | 14 |
| [安卓应用](#安卓应用) | 首字母定位与连续拖动、歌曲多选、侧滑队列、封面按需加载、歌单与统计、歌词和资料导出 | 59 |
| [苹果应用](#苹果应用) | SwiftUI 界面、本地存储、系统文件选择与 ZIP 导出 | 40 |
| [鸿蒙应用](#鸿蒙应用) | ArkUI 界面、生命周期、文件选择与 ZIP 导出、原生接口 | 47 |
| [鸿蒙共享层](#鸿蒙共享层) | Kotlin/Native 静态库、业务入口、ArkTS 桥接协议 | 4 |
| [插件与语言](#插件与语言) | 离线插件目录与开发菜单文案，手机界面使用简体中文 | 2 |
| [开发与分发](#开发与分发) | 构建入口、开发菜单、隔离验收和签名验证 | 25 |
| [离线字体](#离线字体) | 霞鹜文楷与 Mochi Mono 完整字库、原始许可及校验 | 4 |

## 共享业务

曲库筛选和分组、歌单排序、顺序与随机队列、歌词、标签和配色插件

- [shared/src/commonMain/kotlin/app/waveleaf/mobile/core/library/CollectionRules.kt](../shared/src/commonMain/kotlin/app/waveleaf/mobile/core/library/CollectionRules.kt)
- [shared/src/commonMain/kotlin/app/waveleaf/mobile/core/library/Library.kt](../shared/src/commonMain/kotlin/app/waveleaf/mobile/core/library/Library.kt)
- [shared/src/commonMain/kotlin/app/waveleaf/mobile/core/library/PlaylistOrder.kt](../shared/src/commonMain/kotlin/app/waveleaf/mobile/core/library/PlaylistOrder.kt)
- [shared/src/commonMain/kotlin/app/waveleaf/mobile/core/library/TitleIndex.kt](../shared/src/commonMain/kotlin/app/waveleaf/mobile/core/library/TitleIndex.kt)
- [shared/src/commonMain/kotlin/app/waveleaf/mobile/core/library/WavTags.kt](../shared/src/commonMain/kotlin/app/waveleaf/mobile/core/library/WavTags.kt)
- [shared/src/commonMain/kotlin/app/waveleaf/mobile/core/lyrics/Lyrics.kt](../shared/src/commonMain/kotlin/app/waveleaf/mobile/core/lyrics/Lyrics.kt)
- [shared/src/commonMain/kotlin/app/waveleaf/mobile/core/playback/Queue.kt](../shared/src/commonMain/kotlin/app/waveleaf/mobile/core/playback/Queue.kt)
- [shared/src/commonMain/kotlin/app/waveleaf/mobile/core/plugins/Actions.kt](../shared/src/commonMain/kotlin/app/waveleaf/mobile/core/plugins/Actions.kt)
- [shared/src/commonMain/kotlin/app/waveleaf/mobile/core/plugins/Catalog.kt](../shared/src/commonMain/kotlin/app/waveleaf/mobile/core/plugins/Catalog.kt)
- [shared/src/commonMain/kotlin/app/waveleaf/mobile/core/plugins/PluginCenter.kt](../shared/src/commonMain/kotlin/app/waveleaf/mobile/core/plugins/PluginCenter.kt)

## 测试

共享层与桥接、Android 单元测试和模拟器数据库回归、Swift 存储回归

- [androidApp/src/androidTest/kotlin/app/waveleaf/mobile/data/LibraryChecks.kt](../androidApp/src/androidTest/kotlin/app/waveleaf/mobile/data/LibraryChecks.kt)
- [androidApp/src/test/kotlin/app/waveleaf/mobile/data/PeriodTest.kt](../androidApp/src/test/kotlin/app/waveleaf/mobile/data/PeriodTest.kt)
- [androidApp/src/test/kotlin/app/waveleaf/mobile/data/WavInfoTest.kt](../androidApp/src/test/kotlin/app/waveleaf/mobile/data/WavInfoTest.kt)
- [androidApp/src/test/kotlin/app/waveleaf/mobile/ui/SegmentsTest.kt](../androidApp/src/test/kotlin/app/waveleaf/mobile/ui/SegmentsTest.kt)
- [ios/Tests/LibraryExportCheck.swift](../ios/Tests/LibraryExportCheck.swift)
- [ios/Tests/SongIndexCheck.swift](../ios/Tests/SongIndexCheck.swift)
- [ios/Tests/StorageCheck.swift](../ios/Tests/StorageCheck.swift)
- [shared/src/commonTest/kotlin/app/waveleaf/mobile/core/CollectionRulesTest.kt](../shared/src/commonTest/kotlin/app/waveleaf/mobile/core/CollectionRulesTest.kt)
- [shared/src/commonTest/kotlin/app/waveleaf/mobile/core/ListeningTest.kt](../shared/src/commonTest/kotlin/app/waveleaf/mobile/core/ListeningTest.kt)
- [shared/src/commonTest/kotlin/app/waveleaf/mobile/core/MusicTest.kt](../shared/src/commonTest/kotlin/app/waveleaf/mobile/core/MusicTest.kt)
- [shared/src/commonTest/kotlin/app/waveleaf/mobile/core/PluginCenterTest.kt](../shared/src/commonTest/kotlin/app/waveleaf/mobile/core/PluginCenterTest.kt)
- [shared/src/commonTest/kotlin/app/waveleaf/mobile/core/TitleIndexTest.kt](../shared/src/commonTest/kotlin/app/waveleaf/mobile/core/TitleIndexTest.kt)
- [shared/src/commonTest/kotlin/app/waveleaf/mobile/core/WavTagsTest.kt](../shared/src/commonTest/kotlin/app/waveleaf/mobile/core/WavTagsTest.kt)
- [shared/src/jvmTest/kotlin/app/waveleaf/mobile/bridge/PortalTest.kt](../shared/src/jvmTest/kotlin/app/waveleaf/mobile/bridge/PortalTest.kt)

## 安卓应用

首字母定位与连续拖动、歌曲多选、侧滑队列、封面按需加载、歌单与统计、歌词和资料导出

- [androidApp/build.gradle.kts](../androidApp/build.gradle.kts)
- [androidApp/src/main/AndroidManifest.xml](../androidApp/src/main/AndroidManifest.xml)
- [androidApp/src/main/kotlin/app/waveleaf/mobile/MainActivity.kt](../androidApp/src/main/kotlin/app/waveleaf/mobile/MainActivity.kt)
- [androidApp/src/main/kotlin/app/waveleaf/mobile/MusicModel.kt](../androidApp/src/main/kotlin/app/waveleaf/mobile/MusicModel.kt)
- [androidApp/src/main/kotlin/app/waveleaf/mobile/data/ChangeIndex.kt](../androidApp/src/main/kotlin/app/waveleaf/mobile/data/ChangeIndex.kt)
- [androidApp/src/main/kotlin/app/waveleaf/mobile/data/Covers.kt](../androidApp/src/main/kotlin/app/waveleaf/mobile/data/Covers.kt)
- [androidApp/src/main/kotlin/app/waveleaf/mobile/data/ExportLibrary.kt](../androidApp/src/main/kotlin/app/waveleaf/mobile/data/ExportLibrary.kt)
- [androidApp/src/main/kotlin/app/waveleaf/mobile/data/Folders.kt](../androidApp/src/main/kotlin/app/waveleaf/mobile/data/Folders.kt)
- [androidApp/src/main/kotlin/app/waveleaf/mobile/data/Import.kt](../androidApp/src/main/kotlin/app/waveleaf/mobile/data/Import.kt)
- [androidApp/src/main/kotlin/app/waveleaf/mobile/data/LibraryAccess.kt](../androidApp/src/main/kotlin/app/waveleaf/mobile/data/LibraryAccess.kt)
- [androidApp/src/main/kotlin/app/waveleaf/mobile/data/LibraryArchive.kt](../androidApp/src/main/kotlin/app/waveleaf/mobile/data/LibraryArchive.kt)
- [androidApp/src/main/kotlin/app/waveleaf/mobile/data/Listening.kt](../androidApp/src/main/kotlin/app/waveleaf/mobile/data/Listening.kt)
- [androidApp/src/main/kotlin/app/waveleaf/mobile/data/MusicDb.kt](../androidApp/src/main/kotlin/app/waveleaf/mobile/data/MusicDb.kt)
- [androidApp/src/main/kotlin/app/waveleaf/mobile/data/Playlists.kt](../androidApp/src/main/kotlin/app/waveleaf/mobile/data/Playlists.kt)
- [androidApp/src/main/kotlin/app/waveleaf/mobile/data/Statistics.kt](../androidApp/src/main/kotlin/app/waveleaf/mobile/data/Statistics.kt)
- [androidApp/src/main/kotlin/app/waveleaf/mobile/data/TextFiles.kt](../androidApp/src/main/kotlin/app/waveleaf/mobile/data/TextFiles.kt)
- [androidApp/src/main/kotlin/app/waveleaf/mobile/data/WavInfo.kt](../androidApp/src/main/kotlin/app/waveleaf/mobile/data/WavInfo.kt)
- [androidApp/src/main/kotlin/app/waveleaf/mobile/library/Collections.kt](../androidApp/src/main/kotlin/app/waveleaf/mobile/library/Collections.kt)
- [androidApp/src/main/kotlin/app/waveleaf/mobile/library/Cover.kt](../androidApp/src/main/kotlin/app/waveleaf/mobile/library/Cover.kt)
- [androidApp/src/main/kotlin/app/waveleaf/mobile/library/FolderList.kt](../androidApp/src/main/kotlin/app/waveleaf/mobile/library/FolderList.kt)
- [androidApp/src/main/kotlin/app/waveleaf/mobile/library/IndexTouches.kt](../androidApp/src/main/kotlin/app/waveleaf/mobile/library/IndexTouches.kt)
- [androidApp/src/main/kotlin/app/waveleaf/mobile/library/Library.kt](../androidApp/src/main/kotlin/app/waveleaf/mobile/library/Library.kt)
- [androidApp/src/main/kotlin/app/waveleaf/mobile/library/LibraryDialogs.kt](../androidApp/src/main/kotlin/app/waveleaf/mobile/library/LibraryDialogs.kt)
- [androidApp/src/main/kotlin/app/waveleaf/mobile/library/LoadingTracks.kt](../androidApp/src/main/kotlin/app/waveleaf/mobile/library/LoadingTracks.kt)
- [androidApp/src/main/kotlin/app/waveleaf/mobile/library/PlaylistManager.kt](../androidApp/src/main/kotlin/app/waveleaf/mobile/library/PlaylistManager.kt)
- [androidApp/src/main/kotlin/app/waveleaf/mobile/library/PlaylistSheet.kt](../androidApp/src/main/kotlin/app/waveleaf/mobile/library/PlaylistSheet.kt)
- [androidApp/src/main/kotlin/app/waveleaf/mobile/library/Sections.kt](../androidApp/src/main/kotlin/app/waveleaf/mobile/library/Sections.kt)
- [androidApp/src/main/kotlin/app/waveleaf/mobile/library/Sleeve.kt](../androidApp/src/main/kotlin/app/waveleaf/mobile/library/Sleeve.kt)
- [androidApp/src/main/kotlin/app/waveleaf/mobile/library/SongColumn.kt](../androidApp/src/main/kotlin/app/waveleaf/mobile/library/SongColumn.kt)
- [androidApp/src/main/kotlin/app/waveleaf/mobile/library/SongRail.kt](../androidApp/src/main/kotlin/app/waveleaf/mobile/library/SongRail.kt)
- [androidApp/src/main/kotlin/app/waveleaf/mobile/library/SongRow.kt](../androidApp/src/main/kotlin/app/waveleaf/mobile/library/SongRow.kt)
- [androidApp/src/main/kotlin/app/waveleaf/mobile/library/StatisticsSheet.kt](../androidApp/src/main/kotlin/app/waveleaf/mobile/library/StatisticsSheet.kt)
- [androidApp/src/main/kotlin/app/waveleaf/mobile/library/TrackList.kt](../androidApp/src/main/kotlin/app/waveleaf/mobile/library/TrackList.kt)
- [androidApp/src/main/kotlin/app/waveleaf/mobile/library/TrackOrder.kt](../androidApp/src/main/kotlin/app/waveleaf/mobile/library/TrackOrder.kt)
- [androidApp/src/main/kotlin/app/waveleaf/mobile/library/TrackSelection.kt](../androidApp/src/main/kotlin/app/waveleaf/mobile/library/TrackSelection.kt)
- [androidApp/src/main/kotlin/app/waveleaf/mobile/library/TrackToolbar.kt](../androidApp/src/main/kotlin/app/waveleaf/mobile/library/TrackToolbar.kt)
- [androidApp/src/main/kotlin/app/waveleaf/mobile/playback/Atmosphere.kt](../androidApp/src/main/kotlin/app/waveleaf/mobile/playback/Atmosphere.kt)
- [androidApp/src/main/kotlin/app/waveleaf/mobile/playback/MiniPlayer.kt](../androidApp/src/main/kotlin/app/waveleaf/mobile/playback/MiniPlayer.kt)
- [androidApp/src/main/kotlin/app/waveleaf/mobile/playback/PlaybackService.kt](../androidApp/src/main/kotlin/app/waveleaf/mobile/playback/PlaybackService.kt)
- [androidApp/src/main/kotlin/app/waveleaf/mobile/playback/PlaybackState.kt](../androidApp/src/main/kotlin/app/waveleaf/mobile/playback/PlaybackState.kt)
- [androidApp/src/main/kotlin/app/waveleaf/mobile/playback/Player.kt](../androidApp/src/main/kotlin/app/waveleaf/mobile/playback/Player.kt)
- [androidApp/src/main/kotlin/app/waveleaf/mobile/playback/QueueContents.kt](../androidApp/src/main/kotlin/app/waveleaf/mobile/playback/QueueContents.kt)
- [androidApp/src/main/kotlin/app/waveleaf/mobile/playback/QueueDrawer.kt](../androidApp/src/main/kotlin/app/waveleaf/mobile/playback/QueueDrawer.kt)
- [androidApp/src/main/kotlin/app/waveleaf/mobile/playback/Timeline.kt](../androidApp/src/main/kotlin/app/waveleaf/mobile/playback/Timeline.kt)
- [androidApp/src/main/kotlin/app/waveleaf/mobile/playback/Transport.kt](../androidApp/src/main/kotlin/app/waveleaf/mobile/playback/Transport.kt)
- [androidApp/src/main/kotlin/app/waveleaf/mobile/playback/TransportControls.kt](../androidApp/src/main/kotlin/app/waveleaf/mobile/playback/TransportControls.kt)
- [androidApp/src/main/kotlin/app/waveleaf/mobile/plugins/PluginPage.kt](../androidApp/src/main/kotlin/app/waveleaf/mobile/plugins/PluginPage.kt)
- [androidApp/src/main/kotlin/app/waveleaf/mobile/plugins/Plugins.kt](../androidApp/src/main/kotlin/app/waveleaf/mobile/plugins/Plugins.kt)
- [androidApp/src/main/kotlin/app/waveleaf/mobile/ui/Controls.kt](../androidApp/src/main/kotlin/app/waveleaf/mobile/ui/Controls.kt)
- [androidApp/src/main/kotlin/app/waveleaf/mobile/ui/EdgeScrollbar.kt](../androidApp/src/main/kotlin/app/waveleaf/mobile/ui/EdgeScrollbar.kt)
- [androidApp/src/main/kotlin/app/waveleaf/mobile/ui/EmptyState.kt](../androidApp/src/main/kotlin/app/waveleaf/mobile/ui/EmptyState.kt)
- [androidApp/src/main/kotlin/app/waveleaf/mobile/ui/FontLoader.kt](../androidApp/src/main/kotlin/app/waveleaf/mobile/ui/FontLoader.kt)
- [androidApp/src/main/kotlin/app/waveleaf/mobile/ui/FontSettings.kt](../androidApp/src/main/kotlin/app/waveleaf/mobile/ui/FontSettings.kt)
- [androidApp/src/main/kotlin/app/waveleaf/mobile/ui/LibraryHeader.kt](../androidApp/src/main/kotlin/app/waveleaf/mobile/ui/LibraryHeader.kt)
- [androidApp/src/main/kotlin/app/waveleaf/mobile/ui/LicensePage.kt](../androidApp/src/main/kotlin/app/waveleaf/mobile/ui/LicensePage.kt)
- [androidApp/src/main/kotlin/app/waveleaf/mobile/ui/Preferences.kt](../androidApp/src/main/kotlin/app/waveleaf/mobile/ui/Preferences.kt)
- [androidApp/src/main/kotlin/app/waveleaf/mobile/ui/Segments.kt](../androidApp/src/main/kotlin/app/waveleaf/mobile/ui/Segments.kt)
- [androidApp/src/main/kotlin/app/waveleaf/mobile/ui/Symbols.kt](../androidApp/src/main/kotlin/app/waveleaf/mobile/ui/Symbols.kt)
- [androidApp/src/main/kotlin/app/waveleaf/mobile/ui/Theme.kt](../androidApp/src/main/kotlin/app/waveleaf/mobile/ui/Theme.kt)

## 苹果应用

SwiftUI 界面、本地存储、系统文件选择与 ZIP 导出

- [ios/Sources/Application.swift](../ios/Sources/Application.swift)
- [ios/Sources/Design/Appearance.swift](../ios/Sources/Design/Appearance.swift)
- [ios/Sources/Design/FontSettings.swift](../ios/Sources/Design/FontSettings.swift)
- [ios/Sources/Design/LibraryExport.swift](../ios/Sources/Design/LibraryExport.swift)
- [ios/Sources/Design/LicenseView.swift](../ios/Sources/Design/LicenseView.swift)
- [ios/Sources/Design/NavigationFonts.swift](../ios/Sources/Design/NavigationFonts.swift)
- [ios/Sources/Design/Segments.swift](../ios/Sources/Design/Segments.swift)
- [ios/Sources/Library/Artwork.swift](../ios/Sources/Library/Artwork.swift)
- [ios/Sources/Library/MusicLibrary.swift](../ios/Sources/Library/MusicLibrary.swift)
- [ios/Sources/Library/Playlists.swift](../ios/Sources/Library/Playlists.swift)
- [ios/Sources/Library/Sleeve.swift](../ios/Sources/Library/Sleeve.swift)
- [ios/Sources/Library/SongIndex.swift](../ios/Sources/Library/SongIndex.swift)
- [ios/Sources/Library/SongList.swift](../ios/Sources/Library/SongList.swift)
- [ios/Sources/Library/SongRail.swift](../ios/Sources/Library/SongRail.swift)
- [ios/Sources/Library/StatisticsSheet.swift](../ios/Sources/Library/StatisticsSheet.swift)
- [ios/Sources/Library/TrackMetadata.swift](../ios/Sources/Library/TrackMetadata.swift)
- [ios/Sources/Library/TrackRow.swift](../ios/Sources/Library/TrackRow.swift)
- [ios/Sources/Library/TrackSelection.swift](../ios/Sources/Library/TrackSelection.swift)
- [ios/Sources/Playback/ListeningPanel.swift](../ios/Sources/Playback/ListeningPanel.swift)
- [ios/Sources/Playback/LyricLines.swift](../ios/Sources/Playback/LyricLines.swift)
- [ios/Sources/Playback/MiniPlayer.swift](../ios/Sources/Playback/MiniPlayer.swift)
- [ios/Sources/Playback/NowPlaying.swift](../ios/Sources/Playback/NowPlaying.swift)
- [ios/Sources/Playback/PlayProgress.swift](../ios/Sources/Playback/PlayProgress.swift)
- [ios/Sources/Playback/Player.swift](../ios/Sources/Playback/Player.swift)
- [ios/Sources/Playback/QueueDrawer.swift](../ios/Sources/Playback/QueueDrawer.swift)
- [ios/Sources/Playback/SystemPlayback.swift](../ios/Sources/Playback/SystemPlayback.swift)
- [ios/Sources/Playback/Transport.swift](../ios/Sources/Playback/Transport.swift)
- [ios/Sources/Plugins/CatalogNetwork.swift](../ios/Sources/Plugins/CatalogNetwork.swift)
- [ios/Sources/Plugins/PluginCard.swift](../ios/Sources/Plugins/PluginCard.swift)
- [ios/Sources/Plugins/PluginScreen.swift](../ios/Sources/Plugins/PluginScreen.swift)
- [ios/Sources/Plugins/PluginStore.swift](../ios/Sources/Plugins/PluginStore.swift)
- [ios/Sources/Storage/ExportLibrary.swift](../ios/Sources/Storage/ExportLibrary.swift)
- [ios/Sources/Storage/Files.swift](../ios/Sources/Storage/Files.swift)
- [ios/Sources/Storage/LibraryArchive.swift](../ios/Sources/Storage/LibraryArchive.swift)
- [ios/Sources/Storage/LibraryManifest.swift](../ios/Sources/Storage/LibraryManifest.swift)
- [ios/Sources/Storage/ListeningData.swift](../ios/Sources/Storage/ListeningData.swift)
- [ios/Sources/Storage/MusicFiles.swift](../ios/Sources/Storage/MusicFiles.swift)
- [ios/Sources/Storage/PlayCounts.swift](../ios/Sources/Storage/PlayCounts.swift)
- [ios/Sources/Storage/Track.swift](../ios/Sources/Storage/Track.swift)
- [ios/project.yml](../ios/project.yml)

## 鸿蒙应用

ArkUI 界面、生命周期、文件选择与 ZIP 导出、原生接口

- [harmony/AppScope/app.json5](../harmony/AppScope/app.json5)
- [harmony/entry/src/main/cpp/CMakeLists.txt](../harmony/entry/src/main/cpp/CMakeLists.txt)
- [harmony/entry/src/main/cpp/bridge.cpp](../harmony/entry/src/main/cpp/bridge.cpp)
- [harmony/entry/src/main/cpp/font_decode.h](../harmony/entry/src/main/cpp/font_decode.h)
- [harmony/entry/src/main/cpp/fonts.cpp](../harmony/entry/src/main/cpp/fonts.cpp)
- [harmony/entry/src/main/ets/common/Controls.ets](../harmony/entry/src/main/ets/common/Controls.ets)
- [harmony/entry/src/main/ets/common/Core.ets](../harmony/entry/src/main/ets/common/Core.ets)
- [harmony/entry/src/main/ets/common/Files.ets](../harmony/entry/src/main/ets/common/Files.ets)
- [harmony/entry/src/main/ets/common/FontSettings.ets](../harmony/entry/src/main/ets/common/FontSettings.ets)
- [harmony/entry/src/main/ets/common/Fonts.ets](../harmony/entry/src/main/ets/common/Fonts.ets)
- [harmony/entry/src/main/ets/common/LibraryArchive.ets](../harmony/entry/src/main/ets/common/LibraryArchive.ets)
- [harmony/entry/src/main/ets/common/LibraryVersion.ets](../harmony/entry/src/main/ets/common/LibraryVersion.ets)
- [harmony/entry/src/main/ets/common/Preferences.ets](../harmony/entry/src/main/ets/common/Preferences.ets)
- [harmony/entry/src/main/ets/common/Rows.ets](../harmony/entry/src/main/ets/common/Rows.ets)
- [harmony/entry/src/main/ets/common/SaveArchive.ets](../harmony/entry/src/main/ets/common/SaveArchive.ets)
- [harmony/entry/src/main/ets/entryability/EntryAbility.ets](../harmony/entry/src/main/ets/entryability/EntryAbility.ets)
- [harmony/entry/src/main/ets/music/Artwork.ets](../harmony/entry/src/main/ets/music/Artwork.ets)
- [harmony/entry/src/main/ets/music/AudioOutput.ets](../harmony/entry/src/main/ets/music/AudioOutput.ets)
- [harmony/entry/src/main/ets/music/Collections.ets](../harmony/entry/src/main/ets/music/Collections.ets)
- [harmony/entry/src/main/ets/music/ExportLibrary.ets](../harmony/entry/src/main/ets/music/ExportLibrary.ets)
- [harmony/entry/src/main/ets/music/ExportNames.ets](../harmony/entry/src/main/ets/music/ExportNames.ets)
- [harmony/entry/src/main/ets/music/ExportPanel.ets](../harmony/entry/src/main/ets/music/ExportPanel.ets)
- [harmony/entry/src/main/ets/music/LibraryToolbar.ets](../harmony/entry/src/main/ets/music/LibraryToolbar.ets)
- [harmony/entry/src/main/ets/music/Lines.ets](../harmony/entry/src/main/ets/music/Lines.ets)
- [harmony/entry/src/main/ets/music/ListeningData.ets](../harmony/entry/src/main/ets/music/ListeningData.ets)
- [harmony/entry/src/main/ets/music/MediaKeys.ets](../harmony/entry/src/main/ets/music/MediaKeys.ets)
- [harmony/entry/src/main/ets/music/MiniPlayer.ets](../harmony/entry/src/main/ets/music/MiniPlayer.ets)
- [harmony/entry/src/main/ets/music/PlayCounts.ets](../harmony/entry/src/main/ets/music/PlayCounts.ets)
- [harmony/entry/src/main/ets/music/Playlists.ets](../harmony/entry/src/main/ets/music/Playlists.ets)
- [harmony/entry/src/main/ets/music/Queue.ets](../harmony/entry/src/main/ets/music/Queue.ets)
- [harmony/entry/src/main/ets/music/QueueDrawer.ets](../harmony/entry/src/main/ets/music/QueueDrawer.ets)
- [harmony/entry/src/main/ets/music/Session.ets](../harmony/entry/src/main/ets/music/Session.ets)
- [harmony/entry/src/main/ets/music/Sleeve.ets](../harmony/entry/src/main/ets/music/Sleeve.ets)
- [harmony/entry/src/main/ets/music/SongIndex.ets](../harmony/entry/src/main/ets/music/SongIndex.ets)
- [harmony/entry/src/main/ets/music/SongRail.ets](../harmony/entry/src/main/ets/music/SongRail.ets)
- [harmony/entry/src/main/ets/music/StatisticsPanel.ets](../harmony/entry/src/main/ets/music/StatisticsPanel.ets)
- [harmony/entry/src/main/ets/music/TrackList.ets](../harmony/entry/src/main/ets/music/TrackList.ets)
- [harmony/entry/src/main/ets/music/TrackSelection.ets](../harmony/entry/src/main/ets/music/TrackSelection.ets)
- [harmony/entry/src/main/ets/music/Tracks.ets](../harmony/entry/src/main/ets/music/Tracks.ets)
- [harmony/entry/src/main/ets/pages/Index.ets](../harmony/entry/src/main/ets/pages/Index.ets)
- [harmony/entry/src/main/ets/pages/License.ets](../harmony/entry/src/main/ets/pages/License.ets)
- [harmony/entry/src/main/ets/pages/Player.ets](../harmony/entry/src/main/ets/pages/Player.ets)
- [harmony/entry/src/main/ets/pages/Plugins.ets](../harmony/entry/src/main/ets/pages/Plugins.ets)
- [harmony/entry/src/main/ets/pages/Settings.ets](../harmony/entry/src/main/ets/pages/Settings.ets)
- [harmony/entry/src/main/ets/plugins/Card.ets](../harmony/entry/src/main/ets/plugins/Card.ets)
- [harmony/entry/src/main/ets/plugins/Catalog.ets](../harmony/entry/src/main/ets/plugins/Catalog.ets)
- [harmony/entry/src/main/module.json5](../harmony/entry/src/main/module.json5)

## 鸿蒙共享层

Kotlin/Native 静态库、业务入口、ArkTS 桥接协议

- [harmony/core/build.gradle.kts](../harmony/core/build.gradle.kts)
- [harmony/core/src/commonMain/kotlin/Portal.kt](../harmony/core/src/commonMain/kotlin/Portal.kt)
- [harmony/core/src/commonMain/kotlin/Product.kt](../harmony/core/src/commonMain/kotlin/Product.kt)
- [harmony/core/src/ohosArm64Main/kotlin/Entry.kt](../harmony/core/src/ohosArm64Main/kotlin/Entry.kt)

## 插件与语言

离线插件目录与开发菜单文案，手机界面使用简体中文

- [locales/dev.zh-CN.json](../locales/dev.zh-CN.json)
- [plugins/catalog.tsv](../plugins/catalog.tsv)

## 开发与分发

构建入口、开发菜单、隔离验收和签名验证

- [build.gradle.kts](../build.gradle.kts)
- [gradle/wrapper/gradle-wrapper.properties](../gradle/wrapper/gradle-wrapper.properties)
- [harmony/build.sh](../harmony/build.sh)
- [harmony/prepare-brotli.mjs](../harmony/prepare-brotli.mjs)
- [scripts/check/library.mjs](../scripts/check/library.mjs)
- [scripts/check/plugins.mjs](../scripts/check/plugins.mjs)
- [scripts/dev.mjs](../scripts/dev.mjs)
- [scripts/dev.ps1](../scripts/dev.ps1)
- [scripts/dev/actions.mjs](../scripts/dev/actions.mjs)
- [scripts/dev/android.mjs](../scripts/dev/android.mjs)
- [scripts/dev/emulator.mjs](../scripts/dev/emulator.mjs)
- [scripts/dev/fonts.mjs](../scripts/dev/fonts.mjs)
- [scripts/dev/menu.mjs](../scripts/dev/menu.mjs)
- [scripts/dev/run.mjs](../scripts/dev/run.mjs)
- [scripts/dev/screen.mjs](../scripts/dev/screen.mjs)
- [scripts/dev/test.mjs](../scripts/dev/test.mjs)
- [scripts/fonts.mjs](../scripts/fonts.mjs)
- [scripts/sign.ps1](../scripts/sign.ps1)
- [scripts/signing/android.sha256](../scripts/signing/android.sha256)
- [scripts/signing/archive.ps1](../scripts/signing/archive.ps1)
- [scripts/signing/backup.ps1](../scripts/signing/backup.ps1)
- [scripts/signing/vault.ps1](../scripts/signing/vault.ps1)
- [settings.gradle.kts](../settings.gradle.kts)
- [shared/build.gradle.kts](../shared/build.gradle.kts)
- [sourcemap/map.mjs](../sourcemap/map.mjs)

## 离线字体

霞鹜文楷与 Mochi Mono 完整字库、原始许可及校验

- [fonts/LXGWWenKai-Regular.br](../fonts/LXGWWenKai-Regular.br)
- [fonts/MochiMono-Regular.br](../fonts/MochiMono-Regular.br)
- [fonts/OFL-LXGW.txt](../fonts/OFL-LXGW.txt)
- [fonts/OFL.txt](../fonts/OFL.txt)
