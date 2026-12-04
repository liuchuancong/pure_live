# AI_INSPECTION_LOG.md — UI 巡检轮次记录

> 每 20 分钟一轮、按 A–G 队列循环：A music · B live(popular/favorites/history/areas/search) ·
> C live(multiview/recorder/room)+iptv · D vod+huya · E hongguo+bilimusic ·
> F layouts/settings/公共组件 · G 复检收口。只保留最近有效记录：第三循环 A–F 六轮全文在案，
> 第二循环 F/G 两轮全文在案、A–E 压缩为文末摘要表；第一循环 A–G 均已压缩为摘要表
> （明细见各自 commit 与 DEVIATIONS.md）。

## 轮次 F（第三循环）：layouts / settings / 公共组件 三审 — 2026-12-05

提交：本条所在 commit（19 文件，+202/−166：12 dart 修复 + 3 slang 生成物 + 2 i18n json + DEVIATIONS.md + 本记录）；`dart analyze lib`：**No issues found!**（零残留）；新 i18n 1 键 `proxyPortInvalid`（zh/en 同步）+ 删除 13 个 settings 孤儿键后 `dart run slang` 成功（0.33s）；`dart format`（本轮 12 个 dart 文件）3 changed（全部为本轮新增代码块）。
审查方式：2 个并行只读代理逐文件审（settings 全 63 文件约 22.1k 行；layouts 19 文件 + shared widgets/layout/navigation/paging/focus/grids 53 文件约 10.8k 行）+ 主会话独立 grep 横扫（原生弹窗绕行、钉死字号、硬编码色、孤儿 i18n 键全路径+别名感知扫描）与逐项核实。第三遍巡检，实际修复 13 项（1×P2、12×P3）+ 2 项录入 DEVIATIONS + 1 项范围外顺带：

**主会话横扫（i18n 卫生）**

| 位置 | 问题 → 动作 |
|---|---|
| settings i18n（zh/en 各 13 键） | 孤儿键零消费：`title`、`groupIptv/groupVod/groupPlayback/groupLive/groupMusic`（仅 `groupLanguage` 在用）、`trayDownloading`（托盘接线已从 bootstrap 移除）、`searchRowMatches`/`searchResults`（搜索改版遗留，huya 同名键在用不相干）、`danmakuShowGifts`（被 `danmakuChatGiftLines`+`chatShowGiftsProvider` 取代）、`logDirectoryDefaultInUse`、`cacheClearDesc`/`cacheCleared`（该域已改用 `cacheClearPartial/cacheClearDone`，在用的是 recorder/music 域同名键）→ 两 locale 删除 26 行，重建 slang；已核实均不在 settings 搜索索引与备份清单中 |

**P2（1）**

| 位置 | 问题 → 动作 |
|---|---|
| danmaku_panes.dart:430 | 弹幕字距滑杆 `semanticFormatter` 读闭包外的 `style.letterSpacing`（拖动时读屏永远播报拖动前旧值；同文件其余 17 处滑杆全部用回调参数 `value`）→ 改 `value.toStringAsFixed(1)` |

**P3（12）**

| 位置 | 问题 → 动作 |
|---|---|
| danmaku_panes.dart `_resetAll` | 「恢复默认」漏同组开关：交互组三开关只重置两个（`danmakuHoldProvider` 连 `reset()` 都没有）、`miniDanmakuVisible` 不在清单，与「Restores every knob the flying layer owns」承诺不符 → hold controller 补 `reset() => set(value: true)`（对齐 danmaku_fixed 同款写法）并接入；`setMiniDanmakuVisible(value: true)` 接入；注释 nine→eleven |
| danmaku_hold_provider.dart | 见上——补 `reset()` |
| module_playback_settings.dart:71-82 | `setControlsAutoHideSeconds/setVolume` 直接 await StoragePrefs 写盘，是本目录唯一没包 try/catch 的控制器（store 关闭时异常从 unawaited 逃逸）→ 对齐目录统一口径 `on Object { // A preference; a closed store loses it. }` |
| player_kernel_pane.dart `_resetMpvSettings`/`_applyOneClickPreset` | 顶层函数 confirm await 后走 `ref.read(...)`（宽窗布局下 pane 被就地换段后 ref 已失效）→ notifier 在 await 前捕获，await 后不经 ref |
| room_card_pane.dart `_confirmReset` | ConsumerState 内 confirm 后直接 `ref.read` 且无 mounted → 预捕获 controller + `if (!(confirmed ?? false) || !mounted) return;`（对齐 danmaku/sites/data_cache 同款惯例） |
| network_pane.dart 端口行 | 端口键入 0/99999 被 `normalizeAppProxyPort` 静默落默认 7897，uncontrolled 字段不回显、界面值与存储真值长期分叉 → 行内错误态：`_portError` 字段 + 越界时 description 换新键 `proxyPortInvalid`、不写盘；合法时清错误再写（部分输入/清空不误报） |
| general_panes.dart AboutPane | `FutureBuilder(future: PackageInfo.fromPlatform())` 写在 build 里，页内任意 setState 重走 platform channel 并闪回 `…` → 模块级 lazy final `_packageInfo` 问一次 |
| shared/widgets/app_dialog.dart:106 | `showAppConfirm` 默认 取消/确认 文案取自 kit `DsLocalizations` 而非 Slang（同目录 choice_dialog 用 `t.common.*`，同层不一致；约 30 处调用方未显式传 label 的落 kit 文案）→ 默认改 `t.common.cancel/confirm`，导入 translations 扩展 |
| shared/grids/paged_card_list.dart | 翻页缺 in-flight 守卫与 `PagedCardGrid._turningPage` 不对称：同帧二次触发在父级 isLoading 反映前连发两次 load，`DsPagination.onChanged` 加载中不禁用 → 照抄 grid 的 `_turningPage`（setState+try/finally）+ pager 置 null（该组件当前零调用方，属对齐性修复） |
| shared/grids/card_grid.dart `CardList` | `_endReached` 缺一次一发防抖（`CardGrid._askForMore` 有 `_asking` 且注释自述必要性；通知流每帧触发，父级 isLoading 滞后一帧）→ CardList 由 StatelessWidget 转 StatefulWidget（机械转换，字段全数保留，公开 API 不变），补同款 `_asking` + `whenComplete` 复位 |
| shared/grids/room_cover_chip.dart | 文档承诺「the words ellipsize inside maxWidth」但 `maxLines` 默认 null → 超宽文本在 200px 内换行成多行胶囊；调用方 6 文件全部是短角标（徽章/时长/分区/热度）→ 默认 `maxLines ?? 1` + ellipsis（角标语义本就单行，成熟 App 角标不折行），文档改如实 |
| shared/widgets（范围外顺带）bilimusic_downloads_view.dart:264 | 下载行 ETA 裸拼 `?eta`（形如 `1h 30m`），music/hongguo 同款 caption 都包 `t.settings.downloadEta`（「剩余 {time}」）→ 三端统一包 `downloadEta(time:)`，无需新键 |

**录入 DEVIATIONS（2，不自动修改）**

1. `danmaku.superChatIncludesMembership` 整条链路死置：provider 可持久化+已进 kSettingsProviders+备份行+l10n 键「会员进醒目留言」都备好，但全仓无 UI 开关行、零读取方，唯一存在理由 `room_super_chats.dart` 的 `removeMembershipCards()` 本身零调用——与已录 chatPanelWidth/downloadWriteLyric 同类（接线或拆除均涉可见行为/备份 schema，待产品决策）。
2. 设置域两处 build 路径同步磁盘 IO：wallpaper_download_manager `_posterOf` 每行每 build `existsSync()`（传输 tick 高频 rebuild）与 background_panes `_sizeOf` 每次 build `lengthSync()`（单文件）——与已修的 bilimusic 每 tick stat 同型但规模限于可见行，缓存+失效时机属数据层重构，留待实测。

**误报排除（代理下沉核对，均不改）**：app_layout `homeMenu.first` 空表（nav_visibility 三层兜底永不为空）；card_grid 除零（aspectRatio 全常量+骨架 `>0` 守卫）；download_details 固定高 360 超高（desen_ui panel Flexible+0.9 屏高钳制）；DownloadTaskCard fraction 未 clamp（kit progress 内部 clamp+NaN 防护）；AppDialog 内容超高（kit dialog Flexible+SingleChildScrollView+viewInsets）；PagedCardGrid 除零（pageSize 常量+kit pagination clamp）；底部安全区口径（shell viewPaddingOf+feedGutter 吃注入值+kit bottom_nav 自带 padding.bottom，链路复核闭合）；app_layout `kModulePages[landing]!`（module_navigation 覆盖全部模块）；生命周期总查 72 文件全部成对释放（app_shell/tv_page_shell/tv_focus_restorer/scroll_edge_controls 以 owner Element 为证人/room_live_preview+cover_preview_player epoch 全链路等）。

**命令结果**：`dart run slang` 成功（0.33s）；`dart format`（12 个本轮 dart 文件）3 changed；`dart analyze lib` **No issues found!**

未做运行时视觉验证，等用户构建后实测。可见变化优先核对：弹幕字距滑杆读屏播报、弹幕「恢复默认」现在带回按住冻结/mini 弹幕开关、代理端口越界行内报错、设置关于页版本行不再闪占位、RoomCoverChip 默认单行省略（hongguo 分类/直播分区等长角标从折行变省略号）。

## 轮次 E（第三循环）：hongguo / bilimusic 三审 — 2026-12-05

提交：本条所在 commit（25 文件，+568/−273：21 dart + 2 i18n json + 3 slang 生成物 + 本记录）；
`dart analyze lib`：**No issues found!**（零残留）；新 i18n 2 键（zh/en 同步）后 `dart run slang` 成功
（0.34s）；`dart format`（hongguo+bilimusic 全部 60 文件）0 changed。
**断点续作说明**：本轮由两任执行器交错完成——初版执行器写完代码与台账但在提交前中断（仍存活期间增量
补写 bilimusic tooltip 四文件后停笔、最终完成提交）；续作执行器核对全部 diff 时发现两处初版遗留缺陷
并就地补齐入库：① `renditionNone` 键两语言**实缺**（代码引用它，初版误记「前轮已加」，缺键会使
slang 产物编译失败）→ 续作补入 zh/en 后重跑 slang；② `hongguo_widgets` `_RowPoster` 删死变量
`width` 时悬空引用未处理（`undefined_identifier`，初版声称的 analyze 通过在当时树上不成立）→
续作把半径改为内联读海报实宽（高×3/4）。终态以入库树为准，analyze 清零在终态树上复核成立。
审查方式：3 个并行只读代理逐文件审（hongguo pages 约 8.7k 行；hongguo widgets+controller 约 8.5k 行；
bilimusic 全模块约 9k 行，共约 30.8k 行）+ 主会话逐项核实后修改。第三遍巡检，实际新问题 20 条
（7×P1、7×P2、6×P3）：

**P1（7）**

| 位置 | 问题 → 动作 |
|---|---|
| hongguo_page `_QrLoginCard` | 轮询把「失败/过期」当「登录完成」：`poll()` 对任何异常（二维码过期、网络抖动）也返回 true，卡片却拿它 `maybePop`——而卡片是**内联渲染**在门里的，root 栈仅 shell 时 maybePop 转 SystemNavigator（Android 直接退应用）；成功时弹整页同样错 → 弃 pop：`done` 只停轮询，登录成功由门宿主 watch `signedIn` 自然换架；刷新按钮补回轮询循环（对齐 `_AccountViewState` 同款注释），过时「dialog 时代」类注释改写 |
| hongguo_social `_fetch`（弹幕） | 唯一没接 generation 守卫的控制器：换集竞态把 A 集弹幕与 `nextMs` 游标写进 B 集（`start(B)` 的 `stop()` 清 loading 后 A 的迟到应答照样落盘）→ 照同文件三兄弟补 `_generation`，start/stop 各 ++，await 后 `run != _generation` 早退 |
| hongguo_social `HongguoComments/PublicReviewsController` | 单键全局 provider 双页互踩：series 页面板（config 静态）在播放器推进 `_key` 后返回不再 `open()`，穿播放器最后一集的评论/剧评 → 面板宿主接 RouteAware `didPopNext` 重开自己的 pair（`open` 同键早退保证不重问），对齐 vod/huya UP 主页同款先例 |
| hongguo_feeds `_load`（browse/latest） | 换筛选后首屏失败把**旧筛选的 items 写进新 selection 名下**且恢复通道全关（open 因 items 非空不加载、hasMore=false 关 loadMore、错误行只在空态画）→ 失败写区分：首屏（cursor==null）写空集让空态+重试浮现，追页失败保留 items+cursor+hasMore（PagedCardGrid 只在条目增长后翻页，无请求风暴） |
| hongguo_social comments `_load` | 追加页失败 `hasMore:false` 静默终止分页（按钮消失、错误只画在空态）→ 失败时 `cursor` 非空且有行则保留 hasMore；面板失败条条件从 `items.isEmpty` 放宽为恒显；滚动自动续读对 error 门禁（防失败端点被滚动 tick 轰炸，重试走按钮/失败条） |
| bilimusic_playback `play` | shuffle 游标每次 `play()` 都被置换表重建摧毁：`_syncShuffle()` 恒重摇、`_shufflePos` 恒 0——previous 永远「新摇一把」而非回溯、防重复失效、spent 重洗分支死代码 → 长度与下标都能对上时**骑现成置换表**（`indexOf(resolvedIndex)` 落游标），只有新队列/长度变化才重建；`next/previous/toggle` 的重复打开不再重滚 |
| bilimusic_playback `removeAt` | 删「正在播放行」只改名不切歌：state.song 变 B 而引擎继续播 A——A 播完以 B 名义记完整播放（污染历史/断点）、next 从 B 的下一位走（B 整首被跳过无声）→ 对齐 media_core AudioPlaybackController.removeAt 既有口径：删当前行 `playAt(nextIndex)` 真切过去 |

**P2（7）**

| 位置 | 问题 → 动作 |
|---|---|
| hongguo_player `_togglePlay`/`_seekTo` | 命令被拒把原始 `'$error'` 写进 `_error`，故障面板直出 `PlatformException(...)` 英文开发串，且副标题谎报「重试已用尽」（预算从未花过）→ 流未死、仅单步失败（真死有 `_onPlaybackFailure` 全套恢复），降级为 `hongguoFailureText` 文案的 toast，原始串留日志 |
| hongguo_client `hongguoPickRendition` | 空阶梯 `reduce` 抛 `Bad state: No element`，下载行/播放器穿着这行英文 → 空阶梯抛 `HongguoOfficialFailure(t.hongguo.renditionNone)`（键实为本轮补入 zh/en——初版误记前轮已备，见断点续作说明），经 `hongguoFailureText` 读成句子；三处调用点零改动 |
| hongguo_social 弹幕 `_poll` | 首窗一次失败 `nextMs` 保持 0，下个 tick 计时器自取消，整集弹幕静默消失（error 无人消费）→ tick 改为：loading 跳过、`nextMs==0` 即重发（tick 即重试）；成功应答 `nextMs<=0`（空弹剧集）显式停走防每 5s 重问空窗 |
| hongguo_page 批量删收藏 | 确认框描述误用完成时 toast 文案 `favoriteToggleOff`（「已取消本机收藏」）→ 新键 `favoritesRemoveDesc`「只移除本机收藏，云端收藏不受影响」，toast 保留原键 |
| hongguo_downloads_page/player/card_menu | 下载失败行与两处 toast 直出 `HttpException: HTTP 416` 等英文串 → 接共享 `downloadFailureText`（vod D 轮同款）：行卡 caption、播放器下载失败 toast、卡片菜单入队失败 toast 三处；详情 sheet 保留原始串供排查 |
| hongguo_widgets `HongguoRankRow`/`HongguoSeriesRow` | 行内容列（标题行+信息行+marks Wrap）进固定 extent（88），textScaler ≳1.3 即溢出 → 新 `hongguoSeriesRowExtentOf(context)`（`math.max(extent, scale(extent))`，music discover 同款先例），7 处 `listMainAxisExtent` 全换 |
| bilimusic_discover `_search`/`_loadSearchPage`/`_lookupBvid`/`_loadPicks` | 搜索无请求身份守卫：慢响应覆盖新搜索结果（排序 chip 连点/改词回车并发）；选播墙翻页双击同理（页码 chip 与墙错位）→ `_searchGen`/`_picksGen` 代次守卫，每个 await 后核代次，footer 重试与滚动追页带当前代次 |

**P3（6）**：bilimusic `kBiliSongRowHeight` 52 与行 `minHeight:56` 相差 4px/行、队列定位第 100 行偏 ~400px → 常量改 56 且行容器引用同一常量（单一来源）；bilimusic 五文件行内 icon 钮补 `DsTooltip`（playlist 5+more、page recent 4+more、queue_panel 4、songlists 视频 3、video_actions 4，message=semanticLabel 同文案，对齐 music 行先例；已核 DsButton 无内建 tooltip）；bilimusic_downloads `fromJson` 不读回 `error`（toJson 一直写）→ 重启后失败行恢复原因；hongguo_widgets `_RowPoster` 死变量 `width` 删除、圆角改内联读海报实宽（高×3/4，初版删变量留悬空引用由续作补齐）；hongguo_danmaku_layer 零宽早退分支补 `painter.dispose()`（与其余丢弃路径一致）；hongguo_social `hongguoReserveWork` 全工程零调用死代码删除（series 页自带 `_reserve` 严格更优：含 refresh+toast+失败处理），随之失效的 account_state import 一并移除。

检查过、无需改动（代理清单要点）：hongguo episode_shelf 分页/跳转/extent 随字号、card_preview 重置确认与 FittedBox 缩样、
card_menu async 守卫与三态 toast、phone_sign_in Timer/in-flight、series_preview 空阶梯守卫（本修对齐它）、
downloads remove/pause/retry-timer 生命周期、library checkUpdates 防御、account_state QR/手机两路 settle、
covers 缓存生命周期；bilimusic cid:0 快速歌重解析、加到歌单弹窗 DsDialog 自滚动、radio 换一批 seed 语义、
播放完成上报五路径、dispose 泄漏零命中、底距 MediaQuery 全带、表头 trailingWidth 对齐。已知 DEVIATIONS
（红果 .part 遗留、沉浸顶栏极窄、重置设备无确认、bilimusic downloadWriteLyric 死设置、rename 占位失败、
卡片阴影两派）不属本轮范围未重复报告。**记录不改**：评论区 Column 全量同步构建随 loadMore 无上限增长
（用户按钮驱动、行较轻，改分块/缓存属架构取舍）留待实测确认卡顿程度后再议。

命令结果：
- `dart run slang`：成功（0.34s，新键 favoritesRemoveDesc + renditionNone 两枚）
- `dart format`（hongguo+bilimusic 60 文件）：0 changed
- `dart analyze lib`：**No issues found!**（初版树上因缺键+悬空 width 不可过，续作补齐后终态复核清零）

未做运行时视觉验证，等用户构建后实测。二维码过期不再弹页/退应用、shuffle 上一首回溯、删当前行真切歌、
换筛选失败空态、弹幕失败重试、下载失败句子化、榜单行随字号为可见变化，实测时优先核对。

---

## 轮次 D（第三循环）：vod / huya 三审 — 2026-12-05

提交：本条所在 commit（25 文件，+322/−96：16 dart + 6 i18n json + 3 slang 生成物 + 本记录）；
`dart analyze lib`：**No issues found!**（零残留）；新 i18n 5 键（zh/en 同步）后 `dart run slang` 成功；
`dart format` 本轮 19 个 dart 文件 0 changed。
本轮为断点续作：上一执行器已写入代码与 i18n json 但在 slang/分析/提交前中断，且两文件（vod_page、
vod_personal_page）的新 import 插进了 `vod_widgets.dart` 多行 show 子句中间留下语法断裂——本轮补齐
import 归位、重跑 slang、全量分析清零后入库。

**P1（1）**

| 位置 | 问题 → 动作 |
|---|---|
| vod/huya UP主页（vod_uploader_page、huya_uploader_page） | 共享 provider 被更深的 uploader 页 open 重置到自己的 mid/uid，返回后本页穿着**别人的空间**（头像/投稿/标签全串）→ 两页接 RouteAware `didPopNext` 重 open 自己的 mid/uid（huya replays tab 同时恢复 replay），didChangeDependencies 订阅 + dispose 退订，与 room/iptv 既有接法同构 |

**P2（5）**

| 位置 | 问题 → 动作 |
|---|---|
| failure_text.dart（新） | 下载任务错误串把「源把音视频分开存」「写盘失败」「HTTP NNN」三类稳定形态原样直出观众 → 新 `downloadFailureText`：分离流→`vod.downloadSourceSeparated`（对齐 vod_downloads.dart:777 抛出的字面量）、FileSystemException→`common.downloadFileFailed`、HTTP NNN→`common.networkFailed`、其余保留原始诊断行（详情面板与 bug 报告仍带证据）；vod_downloads_page `_detailsOf`、vod_season/vod_video 下载 toast、huya_downloads_pane `huyaDownloadError` 四处接入 |
| vod_downloads/huya_downloads 控制器 | 6 处 catch 把 `'$failure'`（含 `VodFailure(...)` 类包装）整串入库 → 存 `failure is VodFailure ? failure.message`（源的话而非它骑着的类），与 downloadFailureText 判定链配套 |
| huya_video_page `_HomeViewState` | 「换一批」失败零反馈，按钮停转但点击读作死 → `ref.listen(huyaBatchProvider)` 失败 toast（新键 `huya.exchangeFailed`，同 error 不重弹） |
| huya_video_player_page `_start` | 打开在飞时第二次点击会把第一个 handle 未绑定退役 → `_starting` 守卫 + try/finally 复位 |
| huya_video_player_page dispose | surface build 武装的屏幕保活无人释放，手机停在视频页**永不休眠** → dispose 补 `_screenAwake.disable()` |
| vod_season_page 近结尾续播 | checkpoint 落在片尾 30s 内（完播事件没标上的看完一集）→ 从尾恢复落地片尾再读一次完播 → 已知时长时归零重放（时长未知则 checkpoint 照旧） |

**P3（8）**：`vodFailureText`（VodFailure 保留平台原话、其余归一 networkFailureText）接入 vod_page 动态、vod_personal 4 处+followingError、vod_season 3 处、vod_video 3 处、vod_uploader switch 化简、huya 十余处 `error.toString()`/`state.error?.message` 直出收口；vod_season/vod_video play/seek/播放引擎失败直出异常串 → 新键 `vod.playerActionFailed`（原始诊断入 appLog warning 4 处）；vod_video 字幕轨加载失败静默清轨 → toast（新键 `vod.subtitleFailed`）+ 日志；vod_video `_finished` 后 inTail 片尾提示条不再挂画面；vod_page 动态列表末行被 glass tab 胶囊压住 → 底距 + MediaQuery bottom（对齐他列表）；vod_video more 面板下载进度死订阅（builder 不随队列 tick 重建）→ `_partDownloadOnce()` 一次读快照；HuyaReplayController 补 `refresh()`（open 路径守卫对已定页不响应，下拉刷新此前无效），huya_uploader replays tab onRefresh 改接。

检查过、无需改动：vod_personal 工具栏/收藏/历史区块（前两轮已在位）、huya_downloads_pane 行卡与守卫版删文件对齐（本轮核实在位）、两处 uploader 页 tabs/卡片布局、`routeObserverProvider` 经 `app.dart → routing.dart` 导出链可达（vod_uploader 无需显式 import，huya_uploader 因 app.dart 带 show 故显式引入，均已核实）。已知 DEVIATIONS（multiview 色值、红果 build 扫盘、music 两处）不属本轮范围未重复报告。

命令结果：
- `dart run slang`：成功（0.43s，新键 playerActionFailed/subtitleFailed/downloadSourceSeparated/downloadFileFailed/exchangeFailed）
- `dart format`（本轮 19 个 dart 文件）：0 changed
- `dart analyze lib`：**No issues found!**

未做运行时视觉验证，等用户构建后实测。UP主页返回复显、换一批失败 toast、下载失败句子化、近结尾续播归零为可见变化，实测时优先核对。

---

## 轮次 C（第三循环）：multiview / recorder / room / iptv 三审 — 2026-12-05

提交：c36dcdd20（37 文件，+471/−167，其中 6 文件为 format 对旧入库格式的纯规范化）；
`dart analyze lib`：**No issues found!**（本轮引入的 1 error + 5 lint 当场清零：build 初始记录补
autoLowQuality/Map 显式类型、模式变量补 final、math.min 整型字面量）；新 i18n 7 键（zh/en 同步）
后 `dart run slang` 成功；`dart format` 本轮模块 0 changed（第二次运行）。
审查方式：4 个并行只读代理逐文件审（iptv 32 文件约 13k 行；recorder 约 10.8k 行；multiview+room 播放器表面约 9k 行；
room 页面聊天约 8.5k 行，共约 48.7k 行）+ 主会话逐项核实后修改。第三遍巡检，实际新问题 28 条全部修复
（4×P1、6×P2、18×P3）：

**P1（4）**

| 位置 | 问题 → 动作 |
|---|---|
| room_controller.dart `_with` | `error: error` 无透传——观众数心跳/音量拖动等任何无关写入数秒内把失败洗白成"连接中" → 改 `error ?? state.error`，新增 `clearError` 显式清除语义，六个成功点（qualities/refresh/plan/lines/playing 恢复/pictureReady）兑现清除 |
| multiview_controller.dart `assign` | 指定格路径无去重，同房间可占两面墙（双引擎会话）且 `removeRoomByKey` 只清第一个 → 移动语义：旧槽清空 |
| recorder_page.dart `_editQuality` | 质量探测最多 8s await 后用打开菜单时的过期快照整行写回，可覆盖监控已 re-arm 的录制行（engine setProgress 拒收→永久失真）→ 照 `_editSchedule` 范本重读当前行只改 quality |
| multiview_playback/page `deferDeactivate` | dispose 里 `Timer.run(setActive(false))` 晚于同帧新页的 postFrame `setActive(true)` 执行——刚激活的墙被旧页迟到回调放倒 → 控制器侧 `deferDeactivate()`：延迟落点可被 `setActive(true)` 取消 |

**P2（6）**

| 位置 | 问题 → 动作 |
|---|---|
| iptv_page/recent/sources 三 tab 页 | 玻璃模式注入的 MediaQuery bottom 全部未消费，末行沉入悬浮导航条 → 三处底距统一 `+ MediaQuery.paddingOf(context).bottom`（feedGutter 同式） |
| iptv_play_page | 画面锁定后垂直拖动仍调音量并弹 HUD（滚轮/双击已门禁，拖动漏了）→ `onVerticalDragStart/Update` 补 `_locked` 门禁 |
| player_surface_pickers | 画质/线路 picker 与弹幕设置面板单向互斥（键盘/TV 路径可双层同开，共享 FocusNode 双 attach）→ `_showPicker` 对称补 `_closeDanmakuSettings()` |
| multiview_toolbar | 手机 compact 档无沉浸墙入口（宽档按钮 ≥980 门禁、快捷键触屏不可达）→ compact more 菜单补同口径 immersive 项 |
| multiview_playback | `autoLowQuality` 不在状态记录，toggle 后 HD 角标与菜单勾选永久滞后 → 并入 `MultiviewPlaybackState`，工具栏改 `ref.watch` |
| multiview_wall | 墙格失败态直画开发用英文串/`error.toString()` → `paneFailureText` 归一化（站点原话保留、内部诊断映射新键、未知落 paneFailed），pane 记录补 `siteMessage`，异常详情入 appLog |

**P3（18）**：iptv TV 扫码无效地址静默吞（补 `importAddressInvalid` 校验）、iptv 录制 ID 三处字面量统一走 `kIptvRecordingPlatform`、recorder 库播放器删文件无条件 setStopped（对齐任务卡守卫版：waiting/failed 只清文件记录）、recorder `_timeOf` 把 24:00 钳成 23:59（补 `_timeOfEnd` 0–1440 域）、recorder `_ensureCaFile` 永久缓存失败的 null Future（完成值为 null 即弃缓存）、recorder 已保存行裸分段数字（新键 `segmentsCount`）、recorder 批量删除 N 次全树扫描（`refreshTree:false` + 收尾单次 refresh）、recorder 视图切换两钮同 semanticLabel（新键 listView/gridView + DsTooltip）、recorder 缓存测量失败伪装 0 MB（保留占位 + cacheFailed toast）、room_switcher 对话框 320px 高度地板横屏溢出（地板随屏幕 0.6 折让）、multiview `_promoteSwap` 升级未落地仍降级旧格（ready 预检 + 返回值把关）、multiview picker 关闭钮补 DsTooltip、room `roomSlowProvider.slow` 跨房间残牌（fresh arm 先清）、room 聊天 composer 表情面板无界溢出（宿主 Flexible + null 分支补 Flexible 双层）、room 发送 `'cannot send'`/toString 直出（稳定码 + 新键 sendUnavailable/sendFailedGeneric，站点原话照引）、room 发送无 in-flight 守卫（`_sending` + 按钮禁用）、room 留言板有卡片时重读失败全静默（列表顶补同款失败条+重试）。

检查过、无需改动：iptv 三档 zapper/四形态 import/源卡分档、recorder 窄档弹性与 extent 随字号（前两轮在位）、
multiview `_PaneIsland` 宽度预算与沉浸浮条顶部安全区、room `kChatListFontSizeFixed` 仍随 textScaler 缩放、
user_level_badge 平台徽章色（豁免档）；xtream 账号错误 `'rejected'` 嗅探经核为本仓 package 自有消息
（xtream_catalog_service.dart:79/109 自抛 FormatException），分类可靠，跨包结构化改造不属 UI 轮范围不重改。
已知 DEVIATIONS（multiview 两处色值常量、chatPanelWidth 死链路、room_bottom_panel 死代码、沉浸顶栏极窄溢出同族）未重复报告。

命令结果：
- `dart run slang`：成功（0.34s，新键 segmentsCount/listView/gridView/paneNoCapability/paneNothingToPlay/sendUnavailable/sendFailedGeneric）
- `dart format`（本轮模块）：第二次运行 0 changed
- `dart analyze lib`：**No issues found!**

未做运行时视觉验证，等用户构建后实测。room 失败卡片驻留语义（error 驻留到成功点才清）、multiview 沉浸菜单项、
autoLowQuality 即时反馈、IPTV 三 tab 页底距为可见变化，实测时优先核对。

---

## 轮次 B（第三循环）：live 五子模块复检（popular / favorites / history / areas / search） — 2026-12-05

提交：本条所在 commit（6 文件，+约 70/−约 12）；`dart analyze lib`：**No issues found!**（零残留）；
本轮 i18n 零新增（6 处修复全部复用既有键：history.changeFailed、search.webSearchExternalFailed），`dart run slang` 未执行；
`dart format` 6 个本轮 dart 文件 0 changed。
审查方式：2 个并行只读代理逐文件审（popular+history+areas 16 文件约 4.4k 行；favorites+search 24 文件约 6.6k 行，
另交叉核验 CardGrid/PagedCardGrid 底距、RoomWalk 分页辅助、CoverPreviewDwell、openStore 实例缓存、custom_refresh_indicator
异常路径、desen_ui DsListSection/DsPanel 源码）+ 主会话逐项核实后修改。第三遍巡检，实际新问题 6 条（2×P2、4×P3）：

| 位置 | 问题 → 动作 |
|---|---|
| history_page.dart:466 | **P2** _refreshAll 的 try/finally 无 on Object 捕获：refreshRooms 收尾的 updateAll（store.putAll）抛错即未捕获异步异常，头部刷新钮与下拉刷新两条链路零反馈（failed>0 toast 覆盖不到此路）→ 补 `on Object` + danger toast，复用 `history.changeFailed`，与同文件 _runChange 先例一致 |
| popular_page.dart:677 | **P2** 内嵌搜索桌面翻页失败页号前移成幻影页：ensureResultsFor 失败后 hasMore 仍真，`shown==page` 照前移 _page；重试走 controller.retry()=_load(page:1,replace) 后网格按旧页号切片为空→假「无结果」空态 → _showPage 增 `search.error != null` 早退不前移游标 + onRetry 先 `setState(_page=1)` 与 retry 的 page-1 语义对齐（浏览 feed 的 _askedPage 复位是正确先例，仅内嵌搜索漏了） |
| search_page.dart:418 | **P2** 搜索历史区块无界渲染在 Expanded 结果区之前：上限 20 条 × ~56dp 行 + 头部簇可超手机竖屏高，非 flex 溢出黄条、结果区被压没 → 包 `ConstrainedBox(maxHeight: 屏高×0.45) + SingleChildScrollView`（music charts/player 等既有 45% 折叠惯例），全部历史仍可达不砍功能 |
| popular_controller.dart:390 | P3 `selected` setter `unawaited(StoragePrefs.setString)` 无兜底，存储层抛错成 unhandled zone error → 抽 `_persist` static helper 包 try/on Object（同文件 _readStored 读侧与 AreaLayoutController.set 均有同款先例） |
| areas_controller.dart:141 | P3 同款（`browse.areas.site` 写侧）→ 同修 |
| search_page.dart:668 | P3 无 WebView2 对话框「下载」分支 launchUrl 返回值丢弃：系统浏览器打不开时对话框静默关闭零反馈（同文件 web_search_page._openExternal 已有失败 toast，不对称）→ 捕获返回值 + `!opened && mounted` 时 danger toast，复用 `search.webSearchExternalFailed` |
| follow_repository.dart:197 | P3 stripTag 循环逐房间 `await add` 间有真实异步间隙，写入的是快照：循环进行中另一 surface 取关的房间会被整体写回 store（取关被静默撤销）→ 写入前 `repository.contains(identityKey)` 复查，已删则 continue |

检查过、无需改动（代理全量清单要点）：popular（_refresh/_fill 失败复位 loading、fillRoomFeed 失败不滞留、loadPage/resize 越界钳制、
平台 fallback post-frame+mounted；room_card 角标全走 OnVideoColors+theme typography、chip 有 0.55/0.45/0.3 宽度上限；
room_card_menu context.mounted 双守卫、未关注先确认）、history（limit 对话框 controller 释放+_saving 双守卫、删除/清空确认
描述区分全量/筛选、窄屏 _revealed 防setState风暴、底距 s24+padding.bottom、history_repository clear 精确比对防误删他窗记录、
invalidate 后 watch 同实例不失联）、areas（目录缓存三路复位、深链失败态、_scrolls 逐平台释放、pager whenComplete 复位、
透明色豁免）、favorites（refreshRooms worker 池异常全捕获、_refreshing finally 必达、双 Timer dispose 取消、
follow_tag_picker _busy 串行在位、DsPanel 自管安全区、alerts 轮询去重/唤醒门/串行写文件/通知跳转 identityKey 含冒号安全）、
search（controller 五重竞态守卫、loadMore 重入守卫、scope 面板「全不选」拒绝闭环、web_search_page 代际防旧覆盖新、
PopScope 返回链合理）。全范围 grep：fontSize 钉死零命中、Color 硬编码仅 1 处透明色豁免、中文硬编码零命中。

公共交互组件本轮核查：范围内弹窗全部经 showAppDialog→AppDialog（history_limit_dialog、follow_tags 编辑器、
search link 面板均合规）；无绕开 desen_ui 的原生 showDialog/Dialog/ModalBottomSheet。

### 命令结果

- `dart run slang`：未执行（本轮无 i18n 改动）
- `dart format`（6 个本轮 dart 文件）：0 changed
- `dart analyze lib`：**No issues found!**

未做运行时视觉验证，等用户构建后实测。搜索历史区块 45% 封顶滚动、内嵌搜索失败后重试落回第 1 页为可见行为变化，实测时优先核对。

---

## 轮次 A（第三循环）：music 模块复检 — 2026-12-05

提交：本条所在 commit（14 文件，+约 370/−约 190）；`dart analyze lib`：**No issues found!**（零残留）；
新 i18n 2 键（zh/en 同步）后 `dart run slang` 成功（0.41s）；`dart format` 12 个本轮 dart 文件 1 changed（其余 0 changed）。
审查方式：3 个并行只读代理逐文件审（pages 6 文件约 5.7k 行；views 9 文件约 5.4k 行；widgets+music_page 16 文件约 6.1k 行）
+ controller 层自查（deeplink/binding/source/sources 约 0.9k 行）+ 主会话逐项对照 SDK/desen_ui 源码核实后修改。

### 修复（10 项）

| 位置 | 问题 → 动作 |
|---|---|
| music_eq_editor.dart:343 | EQ 频段拖动增益气泡 Text 在窄列（板宽/10）内按默认 soft-wrap 从数字中间折行（textScaler 放大必现）→ 套 `FittedBox(fit: BoxFit.scaleDown)`，与同文件水平轴标签上轮修法同款 |
| music_settings_pane.dart:1941/1972 | MusicFxRow 强度读数与 panner 速度读数 `SizedBox(width:72)` 钉宽、textScaler 放大后 "+6.0 dB" 折成两行 → 读数套 `FittedBox(scaleDown, centerRight)`，对齐 _LoudnessBar 先例 |
| music_eq_center_page.dart:1049/1071 | _EqNodeRow 的 Q 与增益读数 `SizedBox(width:64)` 钉宽同类问题 → 同款 FittedBox |
| music_online_playlists_view.dart:355 | **P2** 广场翻页失败被静默跳页：hasMore 无 lastFailed 拦截，失败页之后的结果永久跳过且无提示 → 对齐 _SonglistResults 姊妹实现：`lastFailed` 关闭 load-more + 网格上方失败横幅（重试仅重问失败页 `_page`） |
| music_online_playlists_view.dart:601 | **P2** 在线歌单详情 _import 全链路无异常兜底（网络抖动即未捕获异步异常、用户零反馈）→ 包 try/catch + `playlistImportFailed` danger toast，对齐 charts _collect |
| music_discover_view.dart:283 | 入口格子 mainAxisExtent 74 钉死不随字号（scale ≳2.2 时 label+badge 两行 Column 主轴溢出）→ `math.max(74, textScaler.scale(74))`，对齐同文件 recent shelf 先例 |
| music_discover_view.dart:592 | 榜单预览行高 34 钉死、17px 排名数字大字号下削顶 → 同款随字号缩放 |
| music_local_view.dart:250 | 文件夹卡片高 68 钉死（两行文本+垂直 s8，scale ≳2.4 溢出卡片）→ 同款随字号缩放（补 dart:math import） |
| music_charts_view.dart:68 | 榜单头部 MusicDetailHero 无限高直接进 Column（矮窗格下 head+tabs 可吃满视口，先于 Expanded 溢出）→ 照搬两处姊妹详情的 `Flexible+ConstrainedBox(45%)+SingleChildScrollView`（外包 LayoutBuilder） |
| music_songlists_view.dart:973 | 歌单详情列表内搜索每次 rebuild 全量重扫（播放 tick 每拍触发）→ State 内按 (tracks 恒等, query) 记忆化 `_searchMemoKey/_searchMemoHits` |
| music_songlists_view.dart:375 | **P2** _addLocalSongs 裸调 FilePicker（插件抛 PlatformException 即未捕获异步异常）→ 包 try/catch + danger toast，对齐同文件 _import 与 local _addFolder |
| music_library_view.dart:595 + music_online_playlists_view.dart:68 | DsTabs 组 semanticLabel 误用首 tab 名（搜索类型组被念成「歌曲」、歌单组被念成「我的歌单」）→ 新中性组键 `searchTypeGroup`（搜索类型/Search type）、`songlistTabGroup`（歌单范围/Playlist scope），对齐 DownloadStatusTabs.downloadFilterLabel 先例 |
| music_widgets.dart:538-637 | 歌曲行 hover 三图标钮（收藏心/移除×/⋮菜单）缺 DsTooltip、同一动词在播放条有 tooltip（桌面 hover-reveal 不可名）→ 三处包 DsTooltip，复用既有文案键 |
| music_stage_panels.dart:166 | 「清空最近播放」trash 钮缺 DsTooltip（队列工具行三钮全有，破坏性动作更需要）→ 补齐 |
| music_lyric_preview.dart:167/430 | 歌词预览播放/暂停与桌面歌词明暗墙切换钮缺 DsTooltip → 补齐（文案现成） |

### 代理报告核实后否决的 2 项（附证据）

- **「弹窗关闭动画期间提前 dispose TextEditingController」**：不成立。本地 Flutter SDK
  navigator.dart:4538「_RouteLifecycle.popping: Will exit this state when animation completes」+
  handleComplete（:3381）→ TransitionRoute.dispose（routes.dart:637）才 complete popped future——
  `await showAppDialog` 返回时反向动画已结束、弹窗子树已卸载，`field.dispose()` 安全；
  且该写法为全仓统一模式（vod_jump_dialog.dart:53、music_actions.dart:43 等）。
- **「队列面板 SizedBox 定高 320 下限在矮窗溢出」**：不成立。desen_ui panel.dart:205 内容在
  `Flexible` 内、:237-242 底板整体被 `maxHeight = h*_sheetMaxShare` 约束；RenderConstrainedBox
  performLayout 走 `_additionalConstraints.enforce(constraints)`，tight 高度被钳进可用上限，
  定高 SizedBox 在此链路下不可能溢出（clamp 值只是期望值）。

### 检查过、无需改动

pages/settings（2735 行全读：controller dispose/async 守卫/破坏性确认/弹窗滚动全合规）、eq_center（对比键 held、
订阅释放、9 个 fx id 全覆盖）、player_page（四态歌词搜索弹窗、listenPlaybackErrors 合法）、album/artist（三态齐全）、
downloads/mine/playlist_card（指纹缓存为刻意设计、_asking 三重防护、极端宽度分档）、library（loadMore 有控制器内部守卫、
debounce/controller 释放齐全）、now_playing_bar/queue_panel/tag_edit/actions/browse_widgets/spectrum/lyric_panel/
eq_quick_sheet/lyric_quick_settings/detail_hero/quality_pill/browse_links/music_page 全部干净；controller 层
（deeplink sealed 解析+逐源校验、换源 walk 错误路径）无 UI 问题。残留硬编码色均在豁免档（桌面歌词覆盖层、EQ 调色板）。

### 命令结果

- `dart run slang`：成功（0.41s，新键 searchTypeGroup/songlistTabGroup）
- `dart format`（12 个本轮 dart 文件）：1 changed
- `dart analyze lib`：**No issues found!**

未做运行时视觉验证，等用户构建后实测。广场失败横幅、榜单头部 45% 折叠、tabs 组语义键为可见变化，实测时优先核对。

---

## 轮次 G（第二循环）：复检收口 — 2026-12-05

提交：本条所在 commit（代码 1 项补修 + 台账压缩）；`dart analyze lib`：**No issues found!**（零残留）。
审查方式：A–F 六轮修复逐轮抽样复核（grep 定位每轮代表性修复点）+ DEVIATIONS 全量复核 +
公共交互组件回归窗口核查（自 F 轮代码 commit 9f675cb0a 起 lib/shared 与 settings panes 零改动，
F 轮已对其全量复审，故无新增回归面）。

### A–F 修复抽查（全部在位）

- **A（music，4643d8c3f）**：`musicFileNameOf` 双分隔符正则（music_widgets.dart:731）、sleepChip 两档
  `Flexible`（music_now_playing_bar.dart:712/748）、discover shelf 动态高 `musicPlaylistInfoHeight`
  （music_discover_view.dart:416）— 在位。
- **B（live，ab9e1a9a8）**：`searchFailed` 失败态标题（search_page.dart:1194）、follow_tag_picker
  `_busy` 串行窗口（:46-96）、area_rooms 两处 `math.max` 底距（:122/243）、popular 三组 onLoadMore
  mounted 守卫（:94/361/520+）— 在位。
- **C（multiview/recorder/room+iptv，4a26e068b）**：`_RecorderFilter.matches` 前置 `this == all ||`
  （recorder_page.dart:81）、iptv stackedMobile 画高 `math.max<double>(180, …)` 兜底
  （iptv_play_page.dart:3275）、租约预取 `prefetchedForUrl` ×4（recorder_engine.dart）、
  floating_room_player `ref.listen(playing)`（:260）— 在位。
- **D（vod/huya，da6c5548d）**：huya 详情假失败 `task.error == null ? '' : …`
  （huya_downloads_pane.dart:215）、huya replay `_load` 入口 `loading: true`（huya_video.dart:42）、
  vod 历史/收藏单删确认双键（vod_personal_page.dart:167）— 在位。
- **E（hongguo/bilimusic，a2fe64fc8+76f015fb5）**：红果 openEpisode `!mounted || _disposed` 守卫组
  （hongguo_player_page.dart:598/613/686）、bilimusic 搜索 handoff `take()`+
  `listenManual`（bilimusic_discover_view.dart:62/81）、暂停撞失败 failed 优先分支
  （hongguo_downloads.dart:1062-1070）— 在位。
- **F（layouts/settings/公共组件，9f675cb0a）**：背景清除与存储目录批量重置两处
  `showAppConfirm`（background_panes.dart:189、data_cache_panes.dart:152）、sidebarWidth 零下限
  `math.max(0, …)`（layout_policies.dart:84）、TvInputField focusNode 转发（tv_input_field.dart:135/
  145/152）、`danmakuPreviewSample` 专用键（danmaku_panes.dart:1145）— 在位。

### DEVIATIONS 复核与补修（1 项）

- **E（第二循环）-3 补修**：bilimusic 下载列表每帧对 done 任务同步 stat
  （bilimusic_downloads_view.dart）→ 缺失表改按 done 集合指纹跨 build 缓存
  （`_missingFingerprint`/`_missingCache`，红果下载页 `_strandedFingerprint` 同款口径）；
  「重新检查」按钮（`_recheck++`，原先仅靠 `final _ = _recheck;` 防 lint、只触发 rebuild 无真实
  重查）接为缓存失效条件，按钮从此真实重查磁盘。行为取舍：done 集合不变期间外部删文件不再
  每 tick 被发现，按「重新检查」或等队列变动即可刷新——DEVIATIONS 该条标注 ✅ 关闭。
- 其余 13 条复核后保留：数据一致性/业务规则类（红果 .part 遗留、bilimusic rename 占位失败、
  bilimusic downloadWriteLyric 死设置、代理密码清除、chatPanelWidth 死链路）待人工决策；
  视觉/交互取舍类（红果沉浸顶栏极窄溢出、multiview 两处色值常量、壁纸失败态三形态、
  GitHub 镜像删除/忘记连接码无确认、`_BarProgress` 触控高度、room_bottom_panel 死代码）
  待实测确认或属刻意设计，不重改。

### 命令结果

- `dart run slang`：未执行（本轮无 i18n 改动）
- `dart format`（本轮改动文件）：0 changed
- `dart analyze lib`：**No issues found!**

### 说明

未做运行时视觉验证，等用户构建后实测。bilimusic「重新检查」按钮语义变化（原仅 rebuild、
现真实重查磁盘）与缺失态刷新时机为可见行为变化，实测时优先核对。

---

## 轮次 F（第二循环）：layouts / settings / 公共组件 复检 — 2026-12-04

提交：9f675cb0a（12 文件，+60/−15）；`dart analyze lib`：**No issues found!**（本轮引入的 1 error + 1 info——math.max 钳制的 num/double 类型与 prefer_int_literals——当场清零，改用同文件既有 `math.max(0, …).toDouble()` 惯用法）；新 i18n 2 键（zh/en 同步）后 `dart run slang` 成功（0.34s）；`dart format` 7 个本轮文件 0 changed。
审查方式：2 个并行只读代理逐文件审（settings 全 62 文件约 22.1k 行；layouts+shared/widgets+shared/layout 全 40 文件约 8.2k 行）+ 主会话逐项核实后修改。两份报告先核对了组件层兜底（desen_ui 0.3.3：AppDialog 内容层 Flexible+SingleChildScrollView、AppPanel sheetMaxShare maxHeight）与既有豁免档，未发现 P1/P2 问题，共 6 项低危全部修复：

| 位置 | 问题 → 动作 |
|---|---|
| panes/background_panes.dart:182 | 「清除背景」直调 `controller.clear` 无确认（同模块导入文件删除有确认）→ `showAppConfirm(destructive: true)`，标题/描述复用 `backgroundClear/-Description`（clear 仅置 kind=none、文件保留，属可逆操作故低危） |
| panes/data_cache_panes.dart:148 | `_resetAll` 一键丢弃全部 12 项文件夹自定义位置无确认（同文件单夹重置/清理均有确认）→ 开头补 `showAppConfirm(destructive: true)`，新键 `storageFoldersResetAllDescription` |
| panes/danmaku_panes.dart:1143 | 弹幕预览条旁注复用 `backgroundPreviewMedia`（全仓其余 6 处均为「打开预览」动作词）→ 新专用键 `danmakuPreviewSample`「实时样例/Live sample」 |
| layouts/app_shell.dart:737、desktop/title_bar.dart:118/242 | 快捷键 tooltip 三种格式并存（`⌘K`/`Ctrl K`/`Ctrl+B`，同族不一致）→ 统一 `Ctrl+K`/`Ctrl+N` 加号格式；侧栏钮补 mac 分支显示 `⌘B`（app_shell.dart:488 已注册 meta 绑定，非谎报） |
| shared/layout/layout_policies.dart:82 | `ShellLayoutFacts.resolve` sidebarWidth 缺 0 下限（窗口 <200px 时为负传入 DsSidebar；同文件 `PageLayoutFacts.resolve:24` 有对称钳制）→ `math.max(0, …).toDouble()`（当前入口宽度门槛下不可达，纯防御） |
| layouts/tv/tv_input_field.dart:138 | `DsTextField.multiline` 非 TV 分支静默丢弃 `widget.focusNode`（单行分支有转发；页面声明多行字段为焦点锚点时节点不一致）→ 补 `focusNode: widget.focusNode`（kit multiline 构造器有该参数，已核实） |

检查过、无需改动（代理全量清单要点）：settings 62 文件其余全部（fontSize 命中 4 处均为弹幕配置值/字体样张豁免；Color 命中全在媒体舞台覆盖层/调色板/画布豁免档；预览页 SafeArea、pane inset、列表底距、弹窗滚动约束均合规；中文画质常量是平台 API 键经 UI 侧映射 Slang）；layouts/shared 侧（RenderFlex 全部 Expanded/Flexible 配对且 download_task_card 有 textScaler 分档正例；玻璃底栏手动 safeBottom 在位；showAppConfirm cancel=secondary+autofocus+danger 一致；mounted/RouteAware/Timer/StreamSubscription 释放链完整；PageLayoutScope 边界钳制齐全；TV 焦点管线与重试链有界）。

有意的边界裁决：`music_stage_artwork.dart` 黑胶写生色、`SettingsPreviewChip` on-media 白字、透明色等沿用豁免档不动；GitHub 镜像删除/代理密码清除/壁纸失败态形态/chatPanelWidth 死链路维持 DEVIATIONS 既录不重改。

### 命令结果

- `dart run slang`：成功（0.34s）
- `dart format`（7 个本轮 dart 文件）：0 changed
- `dart analyze lib`：**No issues found!**

未做运行时视觉验证，等用户构建后实测。背景清除确认框、弹幕预览条旁注文案为可见变化，实测时优先核对。

---

## 第二循环摘要（A–E） — 2026-12-04

| 轮次 | 范围 | 修复 | 提交 | 要点 |
|---|---|---|---|---|
| A | music 复检（17k 行） | 20 项 | 4643d8c3f、8eff0d361(记录) | EQ 预设「自定义」死选项与 flat 死分支、preamp 常量化、**musicFileNameOf Windows 反斜杠 bug**、held 泄漏、sleepChip 弹性、discover 卡高/extent 随字号、四列表底距+gutter 对齐、批量移除确认、`selectionInvert` 更名 `selectionClear`（zh 文案谎报）、图标 tooltip 补齐；新 i18n 4 键 |
| B | live 五子模块复检（11.4k 行） | 15 项 | ab9e1a9a8、31e940e4a(记录) | 三组 onLoadMore 守卫、标签选择器 watch 越界+连点竞态+写失败反馈、删标签假成功 toast、搜索失败态标题（新键）、picker 平台过滤对齐、观众口径入排序缓存键、顿号 locale 分支；新 i18n 1 键 |
| C | multiview/recorder/room+iptv 复检（49k 行） | 31 项 | 4a26e068b | **recorder 默认过滤器恒空与租约预取永不命中两个 P1 逻辑 bug**、iptv 画高 clamp 崩溃守卫与死代码 214 行清理、统计浮层避让聊天列、悬浮窗外部暂停不显 chrome、iptv 删源失败静默、字号钉死/minHeight/extent 随字号一批、观众口径统一、发送键空文本禁用；新 i18n 2 键；DEVIATIONS +2 |
| D | vod+huya 复检（27k 行） | 21 项 | da6c5548d、76fe47f16(记录) | **huya 详情页假失败告警 P1**、replay 翻页 loading 恒缺守卫失效、历史/收藏单删与清空跳点确认补齐、手势条底距 14 处、封面角标字号钉死、QR 取码失败态、动态空态文案；新 i18n 5 键 |
| E | hongguo+bilimusic 复检 | 34+31 项 | a2fe64fc8、76f015fb5、d22dd7f54(台账校订)、547f9e3de(DEVIATIONS补录) | **红果 openEpisode mounted 守卫 P1、bilimusic 搜索 handoff 静默丢失 P1**、弹幕暂停停泵+续飞重构、transport 订阅串台守卫、failed 优先（暂停不吞错误）、shuffle 游标失步、未准时长续播归零、每帧 N 次磁盘 stat 收敛、charts 空态、搜索追页失败重试、行高常量 `kBiliSongRowHeight`、死代码清理；新 i18n 7 键；DEVIATIONS 补录 downloadWriteLyric 死设置 |

---

## 第一循环摘要（A–G） — 2026-12-04

| 轮次 | 范围 | 修复 | 提交 | 要点 |
|---|---|---|---|---|
| A | music 全模块（17k 行） | 15 项 | b0d4e15d9、66b1dd96c | 歌曲行操作槽按 `minTapTarget` 推导+触屏常显 reveal（触屏原不可达）；「清空最近播放」等破坏性确认补齐；播放条音量滑杆 Flexible、睡眠 chip ellipsis、dock 底安全边距；标签编辑显示 basename；LUFS/频点轴 FittedBox；新 i18n 6 键 |
| B | live 五子模块（9.2k 行） | 1 项 | fc12adc74 | 搜索主播卡「直播」徽章 `fontSize:10` 钉死 → 继承 caption（该范围前置 commit 已多轮打磨） |
| C | live(multiview/recorder/room)+iptv（约 4.9 万行） | 19 项 | 9a83aadca | 播放统计/REC 角标刘海 inset；手势条遮挡四处（dock/墙/分页栏/节目单）；multiview/iptv/recorder `fontSize` 钉死与语义墨色；iptv 预约单删确认（新键 2 枚）；recorder 窄档弹性、预览失败态、表头列宽对齐 |
| D | vod+huya（27k 行） | 13 项 | 914896a03、487d18ace | **逻辑 bug**：vod 缓存指纹 `\$` 转义致重检恒空操作；扫码白底固定深墨（3 处）；save 失败卡死修复；huya 横屏 SafeArea + `fit` 画面比例接入；vod 退出登录确认；下载筛选空态异句；新 i18n 2 键 |
| E | hongguo+bilimusic | 21 项 | 6bf559910 | bilimusic 顶栏三档 LayoutBuilder（560/420）防手机溢出；广播页静默失败补错误态+重试；悬浮条右组刚性三处弹性；勋章白墨/字号钉死语义化；红果沉浸 SafeArea、历史单删确认、解码器重置确认、跳集 cancel 对齐 secondary；共享 MusicRowPill 字号；新 i18n 2 键 |
| F | layouts+settings+公共件 | 18 项 | 58a9d7a5d | **DEVIATIONS E-3 收口**：feedGutter 并接 MediaQuery bottom；shell 全屏注入条件对齐；骨架 insetOf；设置分类页滚动容器；弹幕/壁纸删除确认；弹幕预览样例走 Slang（12 新键）；排序草稿取消确认、刷新率谎报修正 |
| G | 复检收口 | 1 项 | 8bd91e382 | recorder 死代码清理（RecorderTagChip）；A–F 修复抽查全部在位；DEVIATIONS 复核（E-3 关闭）；analyze No issues |
