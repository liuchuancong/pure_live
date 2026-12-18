# MediaActivityWidgetExtension — Xcode 集成步骤

iOS 锁屏歌词 / 灵动岛（ActivityKit Live Activity）的宿主侧工程步骤。Dart 侧接线已完成：
`lib/modules/music/lyric/lockscreen/music_media_activity.dart`（桥接）→
`music_playback.dart`（换歌/换行/播放状态/seek 事件与指令回传）→
`MusicLyricsSettings.lockScreenLyrics`（开关，默认开，非 iOS 平台整行不渲染）。

本机（Windows）无法打开 Xcode，以下三步只能在 macOS 上做一次；做完之前 iOS
侧处于「代码就绪、工程未挂接」状态，应用其余平台不受影响。

## 1. 新建 Widget Extension target（Xcode 15+）

`File > New > Target > Widget Extension`：

- 名称必须叫 **`MediaActivityWidgetExtension`**（`Podfile` 的 target 块与此同名）。
- 取消勾选 *Include Configuration App Intent*。
- *Live Activity* 勾选与否皆可——本目录自带视图；勾了就把 Xcode 生成的模板
  Swift 删掉。

然后把本目录四个文件拖进这个 target（替换 Xcode 生成的同名模板）：

- `MediaActivityWidgetBundle.swift`
- `MediaActivityLiveActivityWidget.swift`
- `Info.plist`
- `MediaActivityWidgetExtension.entitlements`

在 target 的 Build Settings 里确认 `INFOPLIST_FILE` 指向本目录的 `Info.plist`，
`CODE_SIGN_ENTITLEMENTS` 指向本目录的 entitlements。

## 2. Runner 侧工程挂接

- `Runner/Info.plist` 已含 `NSSupportsLiveActivities` +
  `NSSupportsLiveActivitiesFrequentUpdates`（已提交，无需再改）。
- Runner target 的 Signing & Capabilities：**+ App Groups**，加
  `group.media_core.media_activity`；或把本仓库
  `ios/Runner/Runner.entitlements` 设为 Runner 的 `CODE_SIGN_ENTITLEMENTS`。
- 两个 target 签名选同一 Team（Xcode 13+ 多 target 签名规则）。

## 3. 装 pods 并验证

```bash
flutter pub get
cd ios && pod install   # Runner 装 Flutter 插件 pods；扩展装 Shared subspec
```

验收路径（iPhone 8 之后机型 / iOS 16.1+；灵动岛需 14 Pro+）：

1. 播放一首带歌词的歌 → 锁屏出现歌词 Live Activity，Now Playing 卡同在。
2. 歌词换行 → 锁屏行随动；两行之间锁屏按 `rate × Δt` 自走，App 不发进度轮询。
3. 暂停 → 歌词停在前一行；播放继续 → 恢复换行。
4. 换歌 → 旧 activity 被替换（sessionId 变化）。
5. 封面：歌曲开播约一至两秒内，锁屏 activity 与 Now Playing 卡出现封面
   （封面字节经 `prepareArtwork` 写入同一个 App Group 容器；拉取失败保持
   默认占位，不阻塞歌词）。
6. 锁屏/耳机控制：播放、暂停、上一首/下一首、拖动进度 → 回传到应用内播放
   （`MPRemoteCommandCenter` 通路）；Live Activity 本体不带交互按钮
   （iOS 17 ActivityKit 能力，本版不做）。
7. 设置 → 音乐 → 歌词 → 锁屏：开关关闭 → activity 关闭；再开 → 下一首歌
   恢复；关闭状态下锁屏命令一律不驱动播放（桥接层门控）。
