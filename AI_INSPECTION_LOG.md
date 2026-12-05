# AI_INSPECTION_LOG.md — UI 巡检轮次记录

> 每 20 分钟一轮、按 A–G 队列循环：A music · B live(popular/favorites/history/areas/search) ·
> C live(multiview/recorder/room)+iptv · D vod+huya · E hongguo+bilimusic ·
> F layouts/settings/公共组件 · G 复检收口。只保留最近有效记录：第五循环 B、C、D、E、F 在案，第四循环 A–D 在案，
> 第三循环 A–G 七轮全文在案，第二循环 A–G 均已压缩为文末摘要表；第一循环 A–G 均已压缩为摘要表
> （明细见各自 commit 与 DEVIATIONS.md）。

## 轮次 F（第五循环）：layouts / settings / 公共组件 第五遍 — 2026-12-05

### 审查范围

`lib/layouts/`（19 文件）+ `lib/features/settings/`（63 文件）+ `lib/shared/widgets/`（28 文件）三只只读代理全文第五遍审计，主会话逐项核实修复；公共交互组件随代理核对：DsDialog 内容滚动（Flexible+SingleChildScrollView）、AppPanel floor 280 的 ConstrainedBox 落在其滚动容器内、ds 0.3.3 `DsSearchField` controller 契约（内部 controller 仅首建一次，didUpdateWidget 从不同步 initialValue）均经包源码复核。

### 修复（P1×2、P2×1、P3×6）

| 位置 | 问题 → 动作 |
|---|---|
| data_cache_panes.dart `_refreshThumbnails`/`_run` | **P1×2** await 后 `ref.invalidate(cacheStatisticsProvider)` 落在 mounted 守卫之前：缩略图刷新/缓存清理可跑数秒，pane 换出（切 section）即 Riverpod `_assertNotDisposed` 抛 StateError（第四循环 F 轮守卫链的漏网两行）；而统计 provider 非 autoDispose，若反过来靠 mounted 门跳过 invalidate 则数字永久陈旧 → await 前捕获 `ProviderScope.containerOf(context)`（clipboard_rooms 先例），invalidate 恒落地且不触碰已释放 ref |
| download_workspace.dart `DownloadQueueHeader` | **P2** `query` 是一次性种子：DsSearchField 内部 controller 仅首帧以 initialValue 建立（ds 0.3.3 text_field.dart 证实 didUpdateWidget 从不同步），无 searchController 的三个调用方（bilimusic/hongguo/music 下载页）点「筛选重置」后列表恢复全量而搜索框残留旧词（huya/vod 传了 controller 不受累）→ 转 StatefulWidget，无外部 controller 时自持并在 didUpdateWidget 按 `query` 差量同步（打字路径等值空操作不跳光标，仅重置/程序化种子改写；外部 controller 契约不变），三个调用方一次修复且不碰模块文件 |
| page_head_actions.dart ⋮ 溢出钮 | P3 缺 DsTooltip（同文件 HeadVerb 有）：semanticLabel 只进 Semantics 不渲染悬停 → 包 `DsTooltip(message: t.common.more)` |
| app_shell.dart searchButton | P3 放大镜缺 DsTooltip（同 head 行 ThemeModeToggle 走 ChromeIconButton 自带）→ 包 `DsTooltip(message: t.navigation.search)` |
| toolbox_page.dart LogsSettingsButton | P3 同型（shell head 行唯一无 tooltip 的钮，代理附带提请）→ 包 `DsTooltip(message: t.settings.navLogs)` |
| danmaku_style_providers.dart shadowBlur 注释 | P3 注释称「default 0，开关打开前阴影关闭」与同文件 `_defaults`（showShadow: true, shadowBlur: 2 出厂即开）相反 → 注释归实 |
| twitch_languages_dialog.dart | P3 第四循环 F 轮把 await 后 ref 改调用方捕获后，本对话框 `ref` 零使用仍挂 ConsumerStatefulWidget → 降级 StatefulWidget、去 riverpod import |
| sites_display_provider.dart `encodeFollows`/`decodeFollows` | P3 生产零调用（关注导出/导入已离开设置面，settings_search 注释佐证），仅 test 引用 → 连同其测试组成对删除 + `dart:convert` import 回收 |
| settings_preview.dart `_kPreviewSettingsWidth` 注释 | P3 注释承诺「示例占面板较大半」在 expanded 阈值 960 处不成立（内容 912−500=412px 不足半，~1050px 窗宽才过半）→ 注释归实；不改行为（改阈值/列宽需视觉验证手段） |

### 核实后不改的代理发现（附理由）

- app_layout `homeMenu.first` 无空表守卫：`_visibleOf`/`normalizeNavMenuIds` 保证 provider 永不发空表，异常路径兜底 `kHomeMenuItems`——不可达。
- `kModulePages[navigation.landing]!`：七模块 landing 全在映射内。
- `downloadFilePresent` 每 build 逐行 `existsSync`：代码注释已声明「one stat per row build, never a folder scan」为刻意取舍；网络盘挂起场景 try/catch 本就接不住阻塞，维持现状。
- 壁纸失败态三形态、GitHub 镜像删除无确认、代理密码清除无确认、`superChatIncludesMembership` 死链、wallpaper 两处 build 期同步 IO：DEVIATIONS 在案待人工决策，不重复动。
- 头部宽 Row 溢出、手机底栏 SafeArea、tv_page_shell 重复 subscribe、async gap 全链（`_scheduleSelectionFallback`/`_rescueFocus`/TvDialogFocusGuard 等）、24 个跨目录 provider 引用：代理逐一源码级核实全部成立，无 P1/P2 布局坏点。

### 命令结果

- `dart run slang`：未执行（本轮无 i18n 键改动）
- `dart format`（本轮 10 文件）：1 changed（download_workspace.dart）
- `dart analyze lib`：**No issues found!**；test/features/settings/sites_display_test.dart 单独分析同样干净

### 双执行器对账

本轮窗口与同工作树并行执行器交错但其两笔提交（12:05 轮次E主修 43c88258e、12:17 hongguo official 补记 fd5080a1c）与本轮 F 范围零文件交集；本轮提交时点工作树仅含本轮 10 文件，边界干净。孤儿 i18n 键裸扫描（别名引用/嵌套对象部分引用大量误报，不可靠）留轮次G用正确方法核，本轮未动键表。

未做运行时视觉验证，等用户构建后实测。缓存统计刷新不再随 pane 换出抛错、三个下载页筛选重置后搜索框同步清空、head 行三钮悬停提示为可见行为变化，实测时优先核对。

## 轮次 F（第五循环）第二执行器收口：settings 深审 + shared widgets/layouts 追加 — 2026-12-05

提交：本条所在 commit。上一节（12:31 c97d5b5f0）与本节为同轮双执行器：其提交把本会话开局在盘的 4 文件
在途改动（tooltip×3 + DownloadQueueHeader Stateful 化）收编入库，本节全部修复在其之上继续落笔。

### 审查范围

四只只读代理全文第五遍审计：`lib/layouts/`（19 文件）、`lib/shared/widgets/`（29 文件）、
`lib/features/settings/` dialogs/pages/surface/general/browse/room/playback（39 文件）、
`lib/features/settings/panes/`（13 文件），主会话逐项对照源码核实后修改（async-gap 三处、防抖/批次两处
均先核 Riverpod 3 与 StoragePrefs.persistBatch 源码语义）；公共交互组件随审：DsSearchField
controller/initialValue 互斥断言、DsSlider max 隐式默认 1、DsCount 内置 Semantics（badge.dart）、
showActionsPanel→showAppPanel useRootNavigator 默认 true 均包源码复核。

### 修复（P2×5、P3×17）

| 位置 | 问题 → 动作 |
|---|---|
| cover_preview_player.dart `_open` | **P2** `kernel.create` 成功后 `applyEngineOptions`/`open` 抛错时 handle 孤儿（变量在 try 作用域内，catch 触达不了；`_handle` 唯一赋值路径在 try 后；dispose 只放 `_handle`）——封面 hover 高频挂载，一条必失败线路每 hover 泄漏一个解码器实例 → handle 提为 nullable 进 try，catch 中 silencePlayer+_release 对齐 stale 路径 |
| room_live_preview.dart `_resolveLines` | **P2** ingest relay 的 `proxyRoute` 闭包捕获 widget ref：relay 可比预览活得久（live_ingest.dart 文档自证），findProxy 每上游请求回调，close 握手期在途请求打已卸载 ConsumerState 的 ref.read → Riverpod 3 StateError 变该次请求失败（仅 Bigo 线路）→ await 前捕获 `ProviderScope.containerOf(context, listen: false)`，闭包走 container（container 寿命长于 element） |
| playback_panes.dart `_setWindowsPipAlwaysOnTop` | **P2** `await window.setAlwaysOnTop` 之后才 `ref.read(playbackSettingsProvider.notifier)`：pane 换出即抛（同文件 `_applyOneClickPreset`/player_kernel 均有显式注释约定，此为漏网）→ await 前捕获 notifier |
| sites_display_pane.dart `_save`/`_reset` | **P2** 第二个 `ref.read` 在首个 await 之后无 mounted 门（同库 browse_sites/github_mirror 均注释声明捕获规则）→ 进入即捕获两 notifier 再依次 await |
| auto_shutdown_provider.dart `setEnabled`/`setMinutes` | **P2** 裸 `await StoragePrefs.setBool/setInt` 无 catch（同文件 `_shutdown`/`_read*` 四处均包、唯此两写盘漏；库关时 setInt 抛 → auto_shutdown_section 弹窗 `_apply` 的 toast+pop 全跳过，确认键无 loading 卡死可反复点双写）→ provider 两处包 try on Object（兄弟注释口径「A preference; a closed store loses it」）+ 弹窗补 `_applying`+`loading:` 门（asmr_sleep_dialog 先例）+ notifier await 前捕获 |
| theme_color_dialog.dart `_selectSystem` | P3 只清 `_named/_custom` 不同步 `_hsv/_hex`：先点过自定义色再点「跟随系统」，40×40 预览块与 hex 框残留被放弃的颜色与选中态自相矛盾（`_selectNamed`/`_selectColor` 都同步，唯此不同步）→ 存 `_referenceColor`（开局生效色），system 分支复位 `_hsv`/`_hex` |
| network_pane.dart 端口错误残留 | P3 `int.tryParse` null 直接 return：越界后改敲字母/清空，`proxyPortInvalid` 文案永驻 → null 分支同样清错（半输入是途中的编辑不是错端口，错误只指越界数字，对齐 theme_color_dialog hex 空串口径） |
| network_providers.dart setHost/setPort/setUsername | P3 每敲一键一次 4 键事务+flush（同文件 password 注释自称「slow and pointless」并做 500ms 防抖，此三字段漏）→ 平移同模式：state 先行吃归一化值（路由每请求读 state，中途即真值），`_endpointWrite` 500ms 防抖合并写盘，onDispose 冲刷在途；`setMode` 系点击动词保持直写 |
| danmaku_panes.dart `_resetAll` | P3 11 连发独立写盘事务（9×reset+2×playback set，各自 StoragePrefs.setPrefs）→ `StoragePrefs.persistBatch` 单事务（`_put`/`setPrefs` 均同步并入 batch 已核 live_storage 源码；崩溃不再留半套默认值） |
| danmaku_panes.dart 预览字幕条 | P3 `Color(0xCCFFFFFF)` 裸白 → `OnVideoColors.inkMuted`（settings_preview 同位置先例）；opacity/area 两滑杆补 `semanticFormatter`（全文件其余 20 滑杆均有，detail 本就显示 %）；pip 缩放滑杆补注释声明 max 依赖隐式 1.0 契约（`kPipDanmakuScaleMax` 恒等于 DsSlider 默认 max，显式传同值撞 avoid_redundant_argument_values，上调常量须同步加 `max:`） |
| background_panes.dart | P3 玻璃两滑杆补 `semanticFormatter`（同文件另两滑杆有）；缩略图 play 标记/选中勾裸白两处 → `OnVideoColors.inkMuted`/新增 `_SelectionTick`（coverMark 软底圈+foreground 勾，亮色封面裸白勾不可见，对齐 feed cover chip 先例）；`_sizeOf` 每 build `lengthSync`（进度事件高频重建放大同步 stat，网络盘/冷缓存卡帧）→ 正向记忆化 Map（未命中不缓存：文件未落盘时假阴性不得钉死） |
| wallpaper_download_manager.dart `_posterOf` | P3 每 build `existsSync`（同型）→ 正向记忆化 `_stillOnDisk` |
| 图标钮 DsTooltip 补齐 ×16 | wallpaper_download_manager（compact 动作钮/设置钮/行 ⋯）×3、wallpaper_preview_page（下载/管理器/设置面板）×3、settings_preview（面板开关/返回）×2、settings_order_list `_OrderButton`（一处封装覆盖四排序钮）、refresh_rate_section 刷新钮、data_cache_panes ×5（复制路径×3/刷新统计/明细折叠）、sites_display_pane `_orderButton`（四钮）、download_task_card（行 ⋯ DsPressable/分组头 ⋯）×2、inline_filter_bar 清除钮——semanticLabel 已有只进读屏，桌面悬停无提示，room_card_pane/scroll_edge_controls 先例 |
| browse_sites_panes.dart 首选平台 detail | P3 未选时 detail 复用行标题自身（读作「当前值：首选平台」）→ 新键 `settings.preferPlatformNone`（未设置/Not set）双语 + `dart run slang` |
| music_stage_artwork.dart | P3 `Semantics(button,label)` 包在 GestureDetector 外层且无 onTap：label 节点不带激活动作，读屏聚焦后无法触发（激活落到内层只播专辑名的节点）→ Semantics 补 `onTap: widget.onToggleStyle` |
| download_workspace.dart 窄屏更多面板 | P3 两行 pop 用页面侧 context 的最近 Navigator（面板经 useRootNavigator 默认开在根导航器；头部若被复用到嵌套 Navigator 之下会 pop 掉面板底下页面——page_head_actions.dart 同款问题当年已修并注释）→ 两处改 `Navigator.of(context, rootNavigator: true).pop()` 同款注释；头部自持 controller 恒非空后 `initialValue` 死分支删（DsSearchField 互斥断言路径不可达），`_owned!` 不变量注释在案 |
| app_shell.dart 折叠 rail 徽标 | P3 `_badgeIcon` 的 `DsCount` 不传 `semanticLabel`（kit 内置 Semantics 按 label ?? text 播裸数字，`t.favorites.followCount` 的「N 个关注房间」语境在折叠 rail 丢失，kit 折叠态文档自称「still hear every count」）→ 传 `_badgeLabel(context.t, item)` |
| app_shell.dart 全屏黑底 ×2 | P3 `Color(0xFF000000)`（Scaffold backgroundColor + ColoredBox，全屏播放）→ `OnVideoColors.ground` 令牌（舞台黑，非主题色，注释在案防清扫误伤） |
| menuGroupLabels 整条死链 | P3 app_layout 生产端两分支恒 `add(null)`，app_shell `_groupLead` 的 `expanded && label != null` 恒假、`_SettingsGroupHeading` 永不构造（字段文档宣称的 expanded rail 设置分组标题不存在）→ 构造参数/字段/label 分支/类四点删除，`_groupLead` 归一为分隔线（doc 归实） |
| tv_input_field.dart controller | P3 `late final _own = widget.controller ?? ...` 不响应实例更换（与 TextField 契约不同；现 5 调用方均 State 稳定字段无现行 bug）→ 参数文档补契约声明（换实例须换 key 重挂） |

### 核实后不改的代理发现（附理由）

- music_stage_artwork 漆面/金属/阴影描边 6 处物理色（_VinylGroovesPainter/_TonearmPainter 及装饰层）：黑胶舞台属艺术品绘制，既有「物理色豁免」口径。
- TvDialogLock 布尔锁嵌套 TV 模态提前释放（tv_dialog.dart）：A 存续期内开 B，B 先关 finally 的 350ms 解锁在 A 开着时放锁——协议级缺陷但全部现存调用链均先 pop 再链式开，无触发点 → **DEVIATIONS 留案**（计数锁为协议改动）。
- settings_preview `SettingsPreviewCircleButton` 无 tooltip：媒体画面上避免遮挡预览，维持现状。
- download_status_tabs `Color(0x00000000)`：透明哨兵非物理色违规。
- wallpaper_download_manager 摘要行其余 async/mounted 链、cover_preview_dwell 计时器、scroll_edge_controls element 证人门、choice_dialog `context.mounted`、app_dialog DsDialog 滚动约束：代理逐一核实成立，无新增坏点。

### 命令结果

- `dart run slang`：成功（preferPlatformNone 双语入 translations_en/_zh_CN.g.dart）
- `dart format`：本轮 34 文件 2 changed 后补 2 文件归零
- `dart analyze lib`：**No issues found!**

### 双执行器对账

同工作树并行执行器 12:31 提交 c97d5b5f0（其轮次 F 10 文件：本会话开局在盘的 tooltip×3 +
DownloadQueueHeader Stateful 化 4 文件，加其自查的 data_cache P1×2、twitch_languages_dialog 降级、
sites_display_provider 死码对删等），本节修复全部在其提交之上落笔；两批改动在 data_cache_panes /
settings_preview / app_shell / download_workspace 四文件同文件不同行，行级零冲突，合并后全量
analyze 通过。其「核实后不改」清单（homeMenu.first 空表不可达、downloadFilePresent 每 build stat
取舍等）与本节代理发现重叠处已按其在案结论归并，不重复动。

未做运行时视觉验证，等用户构建后实测。封面 hover 失败不再漏解码器、Bigo 预览中继关停期请求不再报错、
自动关机确认键防重入、代理 host/port/username 打字停顿才落盘、弹幕重置单事务、缩略图选中勾深底圈为可见
行为变化，实测时优先核对。

## 轮次 D（第五循环）收口补记（并行执行器侧） — 2026-12-05

提交：本条所在 commit（vod_personal_page + DEVIATIONS + 本记录）。上一条记录与 bfb2af096 为本轮主
执行器先行落地；本条为其同窗口并行执行器（即上条记录中「并行执行器」侧）的收口与对账余项。

**合流对账（已在 bfb2af096 中、由上条记录如实注记的本文改动）**：`player.videoReplaced`/
`vod.archiveNoParts` 两键与 `kVodFailureVideoReplaced` 稳定码系本侧在盘上补全的半成品（对方遗留
的未定义引用，当时 analyze 挂 3 error），对方接线后一并入库；rank `videosAsked` 旗标、
`settings.downloadRecordRemoveFailed` 键与 4 处调用点接线（移除记录失败误报「文件未能删除」与
确认框承诺相反）、搜索计数行失败态门（对齐素材页）、`vod_social` 点赞/关注失败恢复精确前值
（null 保持 null，迟到真答案仍可落地）均为本侧修复、在其 commit 中落地；`vod_personal_page` 摘要行
首载门在 HEAD 的形态为本侧写法（含 `hasError`/`followingError` 失败态，比上条记录描述的
「首载中省略」更宽——失败且列表空同样不报数），其台账描述以本条为准。

**本 commit 新增（余项）**：

| 位置 | 问题 → 动作 |
|---|---|
| vod_personal_page.dart:576/:829 | P3 账号失败面板与 `_RemoteVideoList` 失败面板重试钮用 `t.vod.retry`，同文件其余三处重试走 `t.common.retry`（渲染串相同，纯口径）→ 统一 `t.common.retry`；`t.vod.retry` 仍被 season/video 两页使用，非孤儿键 |

**核实后不改的代理发现（附理由）**：

- home/频道/排行榜「失败不落定每重建重问」：三视图 postFrame 已有 `state.error != null` 在败门 +
  面板重试动词（主执行器同轮也独立加固了此处），代理报告的循环路径在页面层已断——代理读的是
  控制器层漏看页面层，误报。
- UP主空间 `refresh()` 在飞吞下拉：现行代码已是 `await _flight` 等 in-flight 的「pull always
  lands」形态（主执行器同轮从 `refresh() => _load(1)` 改为此形态），代理基线过期。
- `huya_widgets.dart` `emptyDescription` 文档复制粘贴：实文两行语义各正（"as its title"/"under
  that title"），主执行器同轮已改，误报。
- huya `open()`/`selectQuality` pending seek 无超时兜底：**不确定**，是否可达取决于 media_core
  对 open 后首次 seek 的必答保证；盲目加 deadline 可能与慢首帧正常路径冲突，记 DEVIATIONS。

### DEVIATIONS 新增（2 条，详见该文件轮次 D 节）

1. vod 季进度 `remove` 与在飞 checkpoint 写入无串行队列（数据一致性，低置信，涉存储写序设计）
2. huya pending seek 无超时兜底（跨模块内核契约核实，见上）

### 命令结果

- `dart run slang`：成功 ×3（本侧补键 videoReplaced/archiveNoParts/downloadRecordRemoveFailed
  双语 + 生成物；主执行器侧 feedEmptyDescription 自行建键，最终全量一致）
- `dart format`：本侧 7 个 dart 文件 0 changed（即写即格式化）；收口文件 1 changed
- `dart analyze lib`：**No issues found!**（本侧三次跑通：补全半成品后、代理修复后、收口提交前）

未做运行时视觉验证，等用户构建后实测。本侧可见行为变化（多数已在 bfb2af096 内）：排行榜空榜单
不再每重建打一次接口、首页专区空 listing 不再宣称还有下一页、搜索/素材计数行失败不再报「找到
0 个」、移除记录失败 toast 措辞与确认框一致、点赞/关注失败回退不再伪造确定态、个人页失败首帧
不再闪「共 0 个」。

## 轮次 D（第五循环）：vod / huya 第五遍 — 2026-12-05

提交：本条所在 commit（约 35 文件：28 dart + 4 i18n json + 3 生成 g.dart + DEVIATIONS + 本记录）。
本模块再现双执行器同窗口竞速：另一执行器同轮跑轮次 D，其改动（`kVodFailureVideoReplaced` 稳定码
+ `player.videoReplaced` 键、rank `videosAsked` 空榜单防自循环（控制器层）、`vod.archiveNoParts` 键、
`settings.downloadRecordRemoveFailed` 措辞接线 ×3）与本会话改动在同一工作树合流，逐项核实兼容后
一并入库；本条所在 commit 同时带其内容，台账如实注记。
`dart analyze lib`：**No issues found!**（修复全程两跑一致）。
审查方式：6 个并行只读代理分片通读 vod/huya 全部 40 文件约 28k 行（vod_video 5.5k / season+chrome
4.7k / huya 播放器+控制器 4.7k / 双端下载+库 4k / vod 其余页面+控制器 4.2k / huya 页面+vod widgets
3.3k）+ 主会话逐项核实全部报告后实施；实际修复约 55 项（P1×2、P2×11、P3×42）。

### P1（2）

| 位置 | 问题 → 动作 |
|---|---|
| huya_video_player_page.dart dispose | **P1** 静音/拖动/滚轮改过音量的会话（`_volumeTouched`）在 dispose 里直读 `ref.read(modulePlaybackSettingsProvider...)`——Riverpod 3.3.2 对已 unmount 元素无条件抛 StateError，异常跳过 dispose 全部后续：睡眠定时器解除、悬浮交接、`exit`/`silencePlayer`、`controller.dispose()`（含进度存档）、`kernel.release`、仲裁释放、双订阅取消、观察者注销——引擎带着声泄漏（文件自身 156-163 行注释正是为此才在 initState 捕获三个 notifier）→ `late final ModulePlaybackSettingsController _moduleSettings` initState 捕获后使用 |
| vod_video_page.dart dispose:682 | **P1** 同型：dispose 内 `ref.read(modulePlaybackSettingsProvider(PlayerModule.vod).notifier)`（`_volumeTouched` 时）→ 同法 initState 捕获 `_moduleSettings`；顺带把 release 前的四步拆为逐步守卫（原单 try 包 arbiter 释放/熄屏/进度存档/演示退出，第一步抛错即吞掉熄屏与最后进度） |

### P2（11）

| 位置 | 问题 → 动作 |
|---|---|
| huya_video_playback selectQuality | **P2** 清晰度切换失败一律回拨 `qualityId = previous`：`session.open` 成功后 seek/setVolume/restoreRate/pause 抛错时，画面已是新档在播而芯片标回旧档（对不上）→ `opened` 旗标：open 前失败回拨、open 后失败芯片保持在播档，仅报失败步骤 |
| huya_video_playback `_changed`/`record` | **P2** 上述失败后新开在 ~0s 而 `_lastSaved` 仍是切换前位置，下个 tick 判 ≥5s 漂移即把 ~0 写进续播点（失败自己毁掉续播）→ 两处存档门补 `error == null`，catch 内 `_lastSaved` 重基为当前时钟 |
| vod_video_page `_loadDanmaku` | **P2** 弹幕轨道落地三字段（`_danmakuEntries/_danmakuLines/_danmakuCid`）裸写不走 setState：暂停态/自动播放被抑制时无 tick 重建，列表按钮与飞行层恒关 → setState 包裹（对齐 `_loadExtra`） |
| vod_video_page 锁定与倒计时 | **P2** 观看锁不令下一P倒计时退场：通知活在被锁藏起的底栏里而 `_countdownTimer` 照走，锁定者在片尾被静默拽进下一P且无可取消 → `_toggleLock` 锁定时 `_cancelCountdown()`（对齐房间页锁定退场规则） |
| vod_season_page 完播重看 | **P2** 倒计时与 `_finished` 不理观众重播/回拖：5 秒内被拽进下一集；二刷到尾不再触发完播 → transport 监听补「playing 且 position+15s<duration 即 `_cancelCountdown()`+复位 `_finished`」 |
| vod_season_page 失败重试 | **P3→升** 切集失败 `_episode` 回拨到在播集，重试钮 `_playNow` 打开的是旧集（观众点的 B 不可达）→ 记 `_requestedEpisode`，`_error != null` 时重试优先它 |
| vod_page/pgc/regions 三页滚动保持 | **P2** 每页保留 ScrollController 期望切 tab 回位，但全模块零 PageStorageKey——Flutter 的 writeState 无 key 不落盘，保持机制整链无效 → feed 视图包 `KeyedSubtree(PageStorageKey('vod-feed-$feedKey'))`、pgc/regions 网格键改 `PageStorageKey('vod-pgc-$type')`/`'vod-regions-$feedKey'`（键兼负逐目录重建 pager，areas 先例） |
| huya_video_page 三视图自动重试 | **P2** 持续失败下每次失败重建都 postFrame 再 `open()`——每往返一请求永久自循环、错误与骨架交替闪烁（home/channels/rank 三处）→ postFrame 各补在败门（`state.error != null` 即退，面板重试钮是有意回路）；rank 空榜单成功自循环由并行执行器的 `videosAsked` 旗标在控制器层收口 |
| huya 网格 feed 身份 | **P2** `HuyaVideoGrid` 无身份键：换 shelf/频道/排序/榜单/uid 时 `_asked` 与滚动残留，新 feed 落在旧像素（areas「新 feed 从第一页」规则的反例）→ 组件加 `storageKey` 参数（KeyedSubtree+PageStorageKey），六个调用点各接 shelf/群组+频道+排序/boardId/uid/词 身份 |
| huya_downloads_pane 重下载 | **P2** `onRedownload` 吞结果：源改供 HLS 或画质消失时点击零反馈（vod 孪生有三路 toast）→ 对齐 vod 四路 switch（queued/duplicate/unsupported/failed + huyaDownloadError） |
| huya_downloads boot 修复 | **P2** 非法文件名修复只改记录：done 行（旧名在其他平台合法）被指向发明的新名——原文件成孤儿、行永 missing；传输行旧 `.part` 永久遗弃 → 修复跟随字节：done 行 `renameSync` 旧文件随记录、非 done 行清旧 `.part`，失败保持原 fallback（missing/重下） |

### P3（要点 42 项，按文件归组）

- **huya_video_playback**：`open()` 补 busy 重入门（重试双击双梯读+引擎 stop/open 交错）；`StateError('A different video...')` 与 `_refresh` 两处 `'The video was replaced'` 换 `VodFailure(kVodFailureVideoReplaced)` 稳定码（新键 `player.videoReplaced` 双语）；`_setVolume`/睡眠火/小窗关三处裸 `await` 写补 `catchError`（全 unawaited 调用，拒绝即 zone 错）。
- **huya_video_player_page**：seek 恢复期（busy 至 10s）整条 bar 连同 seek 线塌成 56px 空洞再弹回 → `(!_playerReady && _transport == null)` 才占位，恢复期保位并 `AbsorbPointer` 封 tap；更多容器文档「screenshot 在 bar」按现实改写（截图在画面右缘簇）。
- **huya_material**：`_shelf` 同词并发旧败覆新成 → `_shelfSerial` 单调序号门；素材页计数行失败态也隐藏（原只看 loading，失败时「找到 0 个」与下方错误横幅自相矛盾）。
- **vod/huya 下载控制器**：206 分块响应 `contentLength == -1` 时 `total = written - 1`（百分比 >100%、截断守卫恒死）→ 负长按未知（`-1`）走 `downloadPercentUnknown`（双端）；stop 落在 rename 与 done 写之间 `_drop` 按相位不删文件（观众要的连文件删留在盘上无记录）→ `deleteFile` 补目标文件 `existsSync()` 分支（双端）；vod `clearFinished` 不等在飞弹幕侧车（代次移除使写中止、文件裸奔）→ 先等 `_sidecarWrites` 再删（对齐 `_drop`）；huya `_run` catch 补 `!_stops.containsKey`（pause/remove 的 socket 断开被穿成 failed 行，vod 同位已有此门）；vod 死 `_persistTimer` 字段与不可达 `if (stopped) return;` 删、huya `_clearFinished` 死参删。
- **vod_downloads_page**：设置面 `VodDownloadsPane` 每 tick 对每个 done 行 `existsSync`（页面同型已有指纹缓存，pane 反而裸扫）→ 改 ConsumerStatefulWidget 复用指纹缓存；toolbar 内联词不过滤 `task.part`（页面搜索框能搜到、工具栏词搜不到，两框不同覆盖）；`_phases()` 文档按绘制期快照如实改写；重试延迟 `'${seconds}s'` 与 fps 各补单位符号口径注释。
- **vod_season_page**：≤5s 清晰度切换丢位置（`from > 5000ms` 才 seek，与音频回退路径不一致）→ `from > Duration.zero` 即 seek（checkpoint 近零地板是另一处独立刻意门）；集栏 rail 开合卸载丢滚动 → 提 `_railScroll` controller 进 dispose 链；`_savePosition` 死防御分支删（episode 本就出自同列表）；跳集两处（页面+集区）对 await 后的陈旧列表做界 → 落地重读 fresh 列表再验界；标签 Wrap 徽章 `Text` 无界 → maxLines+ellipsis（RenderFlex overflow 隐患）。
- **vod_player_chrome**：手势提示 `minWidth: 120` 与合法 <200px 小窗相撞（debug 布局异常/release 脏绘）→ 去 minWidth 保 maxWidth。
- **vod_video_page**：`VodFinishAction.exit` `context.pop()` 弹的是顶路由（更多容器开着时完播「退出」只关面板、页面不动、`_finished` 已真）→ `ModalRoute.isCurrent` 门；无分P稿 dead-end（title=description 同串+重试钮永久禁用读作坏页）→ 新键 `vod.archiveNoParts` 专句；dispose 死 `_danmakuBinding?.dispose()`（detach 已置 null）删并注如实；`_resumeSeconds` 只当局部用的字段归局部；dispose 尾重复 unsubscribe 删；更多菜单下载块对 failed/paused/done 记录恒死按钮 → 门改 `running||queued`（对齐 bar pill，队列自答 duplicate）。
- **vod_controller/search**：uploader `refresh()` 被 `state.loading` 门吞（慢尾页在飞时下拉零反应，feed/pgc 同型已修此为最后一个）→ `_flight` 在飞等待（对齐 feed 控制器）；`VodSearchKind` 四值文档三处「five」改四；首页 DsTabs 补 `semanticLabel: t.vod.home`（四页中唯一漏网）；推荐/热门空态误用搜索措辞（「换个关键词」）→ filter 在场才用 noResults，真空态走 `t.common.empty`+新键 `vod.feedEmptyDescription`（对齐 pgc/regions 分叉）。
- **vod_jump_dialog**：controller 在 pop 即 dispose 而退场动画仍持有字段（重建即 "used after disposed"）→ 内容改私有 StatefulWidget 自持自 dispose。
- **huya 页面/widgets**：搜索页计数行新查询进行中闪「0 个」→ `!loading && query == _word` 门；三页刷新图标钮与搜索历史移除 X 补 `DsTooltip`（DsButton.icon 无内建 tooltip，vod_toolbar 先例）；行高钉死 104 → `vodVideoRowExtent(context)` 派生（对齐 vod 三调用点）；`_stamp` 与 `vodWatchStamp(namedDay: false)` 逐字重复 → 归共享版；`emptyTitle/emptyDescription` 复制粘贴同文档改各自语义；uploader `didPopNext` 仅在 provider uid 与本页不同才重开（原每次返回 reset+refetch 骨架闪+丢滚动）；素材/搜索网格 storageKey 接线。
- **huya_downloads_page**：搜索框重置无法清字（header 契约的 `searchController` 未传，框留旧词列表已全量）→ 页自持 controller 并 clear；清空已完成确认流归共享 `confirmClearFinished`（music/hongguo/vod/bilimusic 四页先例）。
- **i18n**：新键 4 枚双语（`player.videoReplaced`、`vod.archiveNoParts` 系并行执行器建键本会话接线；`vod.feedEmptyDescription` 本会话新建；`settings.downloadRecordRemoveFailed` 并行执行器建键其自接线）；`dart run slang` 成功后生成物一并入库。

### DEVIATIONS 新增 4 条

下载队列整体 JSON 零容错无隔离备份（数据一致性）· huya uploader 共享 provider 跨页接管彻底方案
（family provider 化属产品决策，直接恶果本会话已消）· `_phases` 绘制期快照口径存档 · `'s'/'fps'`
单位符号不入翻译口径存档。

### 检查过、无需改动（要点）

两页 transport 订阅/didPushNext/didPopNext 代次与句柄身份守卫、`_recoverSeek`/`_pending` 确认窗、
睡眠/背景门、下载四套代次/停机令牌/`_enqueuing` 去重、`LocalJsonStore` 写序、resume 双方 Interleaving
推演、进度 tombstone/epoch 沉底复核、season 生成守卫与 `_pendingEpisode` newest-wins、feed/search/
social 分页 seen-set 与停滞停走、`PagedCardGrid` 滚动约束、全部 async-gap mounted 门、两播放器图标钮
语义标签、 barren spinner 零残留（骨架惯例已全覆盖）、渲染溢出除已记录 MediaBarButton/徽章两案外无新增。

### 命令结果

- `dart run slang`：成功（0.30s；本会话 `vod.feedEmptyDescription` 双语 + 并行执行器三键合流）
- `dart format`（本轮 huya/vod 全部 44 dart）：3 changed（vod_season/vod_video/vod_downloads_page 归一）
- `dart analyze lib`：**No issues found!**（提交前后两跑一致）

### 并行执行器对账

同一 20 分钟窗口另一执行器亦跑轮次 D：其独立审查落盘 `huya_video.dart` rank `videosAsked`（空榜单
成功自循环的控制器层收口）、`kVodFailureVideoReplaced`+`player.videoReplaced`（与本会话 huya 播放
控制器的稳定码改造同靶，本会话 import 即用其常量）、`vod.archiveNoParts`（本会话 vod_video_page
dead-end 改造接其键）、`settings.downloadRecordRemoveFailed` 三处接线、`failure_text.dart` 映射行。
全部改动经逐 hunk 核实与本会话改动互补无冲突，一并入库并如实注记（ef855b675/b7132da2c 先例）。

未做运行时视觉验证，等用户构建后实测。dispose 音量写不再中断拆解、锁定即停下一P倒计时、完播重播
复位、清晰度切换失败标签真实、三 vod 页切 tab 回位、huya 三视图换 feed 回顶、重下载有反馈、seek
恢复期工具条不消失、6 处网格换 feed 从第一页顶部开始为可见变化，实测时优先核对。

## 轮次 C（第五循环）：multiview / recorder / room + iptv 第五遍 — 2026-12-05

提交：分两笔——ef855b675（并行执行器 10:29 先行落地：其同窗口独立审查的修复与本会话彼时已在盘的
改动一并收编）与本条所在 commit（收口：主会话后段修复 + 路由稳定键/换台反转等 P1 + 双台账合并）。
本模块出现双执行器同窗口竞速：同一 20 分钟调度在另一会话也跑了轮次 C，双方各自派代理落盘修复，
其提交信息中的"折行预算补 next/mute 两 control"即主会话曾误判为待修的 `fixed:` 列表——实为该宽度
档的真实修复；台账以本条为准（两套 DEVIATIONS 留案已合并为 19 条，重叠归并、已收口注记）。
`dart analyze lib`：**No issues found!**（过程中清零：遗留进程的 `commit()` 合并守卫丢失空提升
2 错误、`recorder.deleteFailed` 缺键、`_zapSequenceOf` 改型后的重复声明与 2 处 List 残留用法、
`IptvZapSequence.new` 冗余命名构造）；`dart run slang` 已跑（recorder.deleteFailed 新键接线）。
审查方式：8 个并行只读代理分片通读 iptv play+zapper(4.6k)/iptv pages+views(5.1k)/iptv controllers+
multiview(7.4k)/recorder pages(5.7k)/recorder engine+data(5.9k)/room controller+player(4.9k)/room
surfaces(5.7k)/room rest+chat(7.6k) 共 ~49k 行 + 主会话逐项核实全部报告后实施；多个 iptv/recorder
代理违反只读约定经 Bash 边审边修，其落盘成果逐 hunk 核实后收编（自修含大量报告未提及的修复，
质量普遍过关）。

### 修复（P1×3、P2×14、P3×24，另代理自修 8 项）

**iptv play_page / 路由**

| 位置 | 问题 → 动作 |
|---|---|
| app_router.dart iptvPlay 路由 | **P1** 路由换台"原位切换"机制不成立：默认 pageKey 含频道 id，`context.replace` 整页重挂——旧页拨号后即被销毁、新页二次拨号（双重拨号+画面重启+`_lastSwitchAt` 节流随 state 丢失）→ `pageBuilder` + `NoTransitionPage(key: ValueKey('iptv-play'))`，replace 走 didUpdateWidget 原位更新 |
| iptv_play_page.dart `_switchChannel` | **P1** 换台反转开关全程无效：`IptvZapSequence.reversed` 从不作用于 `.channels`，页面按显示序裸索引步进，设置面板暴露的死开关 → `_zapSequenceOf` 改返序列对象，`order.step(delta, fromId:)` 承载反转与回绕；`_channelByNumber` 顺带改 `byNumber`；托盘 disabled 口径取 `.channels` 不变 |
| iptv_play_page.dart `_floatOnExit`/`_enterMiniWindow` | **P2** 迷你窗重开传路由启动参数而非当前回放节目（换过节目回落旧节目、直播进入选回放后重开回落直播）→ 两处改传 `_catchup` |
| iptv_play_page.dart `_scheduleLiveReconnect` | **P2** 重连梯子不查 `_routeCovered`：路由被覆盖期间内核报失败照样后台重拨再被暂停（无人的拨号+两次状态抖动）→ 入口与定时器回调补 `_routeCovered` 门 |
| iptv_play_page.dart `stackedMobile` 分支 | P3 底部频道条与节目单贴屏幕底缘无 SafeArea（手势条压最后一行，对齐房间页 theater 先例）→ `SafeArea(top: false)` 包 Column |
| iptv_play_page.dart `_kReconnectMaxAttempts` | P3 常量文档"five more times, 8s at most"与实现（8 次、30s 尾）矛盾 → 如实改写 |

**iptv 控制器 / multiview**

| 位置 | 问题 → 动作 |
|---|---|
| iptv_epg_controller.dart `syncSource`/`syncOne`/`_afterImport`、iptv_sources_controller.dart `commitPreview`/`syncPlaylist`/`syncAll`、iptv_controller.dart `_mirror` | **P2** importer 等待可跑数秒，closed notifier 读 state/ref.read 抛错；模块关闭中 verdict 记账与 `_afterImport` 裸奔 → 全链补 `!ref.mounted` 门（代理修） |
| iptv_browse_settings.dart `IptvGroupsController` | **P2** 不听 `library.changes`：导入改分组事实（隐藏+增删频道）后设置页分组列表永久失真，与 zapper 直读相矛盾 → 仿 channels 镜像补订阅（对齐 iptv_controller.dart:179 先例） |
| multiview_playback.dart `setActive(false)` | **P2** 无条件重置 `_restoreDecided`：接受过恢复的用户每次切回都被同一份已存文档再问一遍（拒绝者因文档被清反而不再问）→ 重置删除，应答管整个会话 |
| iptv_controller.dart `loadMore` | P3 一帧延迟后旧库闭包覆写新库镜像（备份恢复/LAN 同步 invalidate 窗口）→ 守卫补 `!identical(library, _library())` |
| multiview_controller.dart 旧文档升级 | P3（代理修）预字符串文档可存六/九格墙，quad 静默丢格 → `>=9→nine, >=6→six` |
| multiview_controller.dart `_save` | P3（代理修）引擎驱动的重排与观众槽位编辑同帧交错双双基于陈旧镜像、后写整块覆写前写 → 写入队列串行化 |
| multiview_playback.dart dispose/decideRestore | P3（代理修）延迟 deactivate 定时器可跨 notifier 存活；clearSlot 抛错留半清状态 → dispose 补 cancel，错误路径补 `_publish()+_sync()` |
| multiview_toolbar.dart `_InlineFocusBar` | P3（代理修）窄端长画质/线路标签+固定滑杆溢出固定高 bar → 两目录 `Flexible` 化 |
| multiview_page.dart `_openPickerSheet` | P3 `.then` 无 onError：sheet Future 带错完成时 `_sheetOpen` 永久卡死、窄屏再也弹不出选择 sheet → `whenComplete` |
| multiview_wall.dart 3 格竖屏 rail / `_buildAutoWall` | P3 竖屏 rail 纵切三份成 ~1/9 高细条 → `wide ? Column : Row` 对偶（代理修）；死 `context` 形参与实参删除（主会话补刀） |

**recorder 引擎与数据层**

| 位置 | 问题 → 动作 |
|---|---|
| recording_repository.dart `finishPostProcessing`/`setFinalPath` | **P1** 守卫要求恰好 `stopped`：启动恢复先把行改回 `waiting` 再起后台 finalize，join 结束双守卫被拒——`postProcessing` 永久卡死、单文件路径永不写回，任务永久无法再录且无自愈路径（默认 autoStartOnBoot 必现）→ 守卫放宽为 `isRunning`+`startedAt` 同刻（对齐 `beginPostProcessing` 既有口径，文档写明"any ended take"）（代理修） |
| recorder_engine.dart transcode 失败分支 | **P2** 不清理半成品 `.transcoded.mp4`（join 失败有对称清理），崩溃窗口内 `_joinedFileOf` 盲目优先 transcoded 会把废片当成品 → 镜像 join 的删除清理 |
| recording_library.dart `deleteTake` | **P2** FFmpeg 启动窗口（行仍 `stopped`）删除可拆掉正在写的目录 → 补引擎忙查询 `isRecording/isPostProcessing` |
| recording_settings.dart `restartBackoffSeconds` | P3 写入 `clamp(1,120)` vs 读回 `clamp(5,120)`：1–4 秒持久化后下次启动静默漂移到 5 → 写侧统一 5..120（UI 滑杆口径） |
| recorder_engine.dart `videoStartedAt` | P3 `late` 字段在"会话入表但未赋值"的启动窗口被 `setChatRecording` 读取抛 LateInitializationError（被吞，弹幕侧车静默缺失）→ `late ... = DateTime.now()` 回退初始化 |
| recorder_engine.dart `_writeProgress`/`_probeVideo`/探针写/flush/lease/后端流 | P3 tick 驱动的仓库写无保护（磁盘满每秒一个未捕获 zone 错误）；各事件流 onError 静默 → 逐处 try/catch+日志（多数代理修）；聊天 onError 从裸空函数改 `_dropChatSession(retry: true)`+日志（代理修） |
| recorder_engine.dart 停止续延/`_renameTake` | P3 关店续延里裸 `ref.read`（provider teardown 竞态跳过 claim 释放）；改名后 `_finalizing` 只护旧路径，rename→finish 窗口内 trim 可删新 take → closed-store 守卫（代理修）+ 双路径 rename 后补挂新路径、finally 双删 |
| recorder_engine.dart fallback 线路 | P3（代理修）fallback 线路不重臂 lease 预取，URL-ahead 每次掉线重付 resolve 往返 → `_armLeasePrefetch` 补挂 |
| recording_monitor.dart `_recoverInterrupted` | P3（代理修）单 try 包全循环，一行失败中断余行恢复；外层日志措辞误导 → 逐行 try 收编为 `_recoverInterruptedRow`，外层只剩 store-open 类错误、措辞自然准确 |
| recording_covers.dart `_known` | P3 按 path 键控，类文档承诺"path+last write 键控、re-join 重新采样"在同一会话内失效 → 改 `Map<path,stamp>`，stamp 变化重新采样 |
| recording_library.dart `_scan` | P3（代理修）树遍历对并发 trim/清缓存删目录零容忍，一个消失目录把整个刷新变错误页 → 各层 `list` 补 `handleError` |
| recorder_page.dart `_deleteTask`/`_setWatched`/retry join | P3 长停的 await 后死 ref read；store 写失败无痕 → await 前捕获 notifier + try/catch/日志/toast（代理修，deleteFailed 键随迁） |
| recorder_page.dart `_takeHandoff` | P2 post-frame 回调先读 `widget`/`ref` 后查 `mounted`（dispose 后 Riverpod 3 抛）→ 守卫提前到首行 |
| recorder_card_parts.dart `recorderPlatformsOf` | P2 名为 unique 实不去重：同站 N 个订阅在平台墙出现 N 次 → `toSet()` |
| recorder_page.dart 死代码 | P3 三 provider（live/scopedListed/listed）+`_RecorderFilter.icon`+`_TaskDetailsPanel.platformName`+`_warningLabel`（共享 `recorderWarningText` 已有，重复映射必漂移）删除；`'file-deleted'` 字面量改 `kRecordingFileDeletedWarning`（多为代理修，主会话收尾） |
| recorder_page/pane 分页 | P3 钳制不回写：列表缩短再变长静默跳回旧高页 → 两处 `if (page != _x) _x = page`；任务页单页也渲染分页条（pane 有 `pageCount > 1` 守卫）→ 同口径补守卫 |
| recorder_library_pane.dart `formatRecordingBitrate` | P3 定义挂 pane 顶层、唯一调用方在 page（room_record_tab 经 barrel 间接用）→ 移入 `recording_preview.dart` 与同族团聚（barrel 导出不变，调用方解析不变） |
| recorder_library_filter.dart `reset()` | P3 死方法删除；`_play` 注释"everything on screen"实为全库 → 如实改写 |

**room 控制器 / 播放器 / 页面**

| 位置 | 问题 → 动作 |
|---|---|
| room_page.dart `withShortcuts` | **P1** 快捷键包裹层嵌套反了：`Focus(_shortcutFocus)` 在 `CallbackShortcuts` 外，而按键从焦点向上冒泡——holder 持焦时（桌面 autofocus、`_keepPageFocus` 的"修复"恰恰再挂上去）内部节点永收不到，Space/F/Esc/±/M/I/R/S/? 全死 → 嵌套交换（对齐 vod_video/archive_player/app_shell/multiview 全部先例），`_keepPageFocus` 重挂自此真正生效 |
| room_page.dart initState | **P2** 睡眠定时器跨房间泄漏：pushReplacement 换房新页 claim 所有权、旧页 dispose 跳过取消，A 房倒计时到期在 B 房触发暂停+弹 toast+chip 显示残留 → initState 清场（ASMR 武装在其后不受影响）；同房悬浮窗重开不清（身份门控语义） |
| room_page.dart dispose 悬浮交接 | **P2** 悬浮窗 ✕ 的 close 同步前缀已清 state，pop 引发的 dispose 仍见 `canShow==true` 而照常交接，`show()` 对僵尸 entry 返回假成功——房间在页面背后无人可见地播到下一页 initState 才清 → 交接条件补 `_roomNotifier.state.handle != null` 活性门 |
| player_surface.dart/top_bar/pip 录制指示 | **P2** 锁屏态左上 pill（onStop=null，注释明言"mark not a switch"）与右上 cluster chip（可点停止）双重绘制且行为相反，TV 同现 → `locked` 穿入 `_PlayerTopBar`→`_PresentationCluster`/`_NarrowRecordingUnderMenu`/`_TopToolCluster` 三处 onStop 同口径置 null |
| room_links.dart `_openReplayCatalog` | **P2** 回放目录走完强制恢复一个观众亲手暂停的房间（`walk.parked` 无法区分暂停来源，两处注释承诺失效）→ walk 前捕获 `playback.playing`，仅"走前在播且被走暂停"才恢复 |
| room_links.dart `openRoomArea` | P3 trim 后判空却把未 trim 的原始 id 传路由 → 路由参数取 `areaId.trim()` |
| room_controller.dart `_onSiteMessage` | **P2** 站点消息入口守卫不对称（`_retract`/`_countShielded` 有 `ref.mounted`，`_applyAudience`/`_collectSuperChat`/shape/attributes 判定裸奔）→ 入口统一补门 |
| room_controller.dart `replayOldest` | P3 死方法（零调用方，且内部礼物计数先减后加会错位）删除；sleep_timer `ticker` getter（暴露内部 Timer 绕过状态机）与 floating_room_player `isShowing`（零调用，僵尸场景下恒真不可用）删除 |
| room_switcher.dart 封面渐变 / room_switcher_panel.dart 兜底 | P3 同一封底渐变三种拼法（0x28/0x8A 裸字面量 vs OnVideoColors 家族）→ 收敛 `veil/clear/coverMark`（α 差 2/255 不可感知）；anchor 空时兜底显示裸平台 id（其余换房面均 `localizedSiteName`）→ panel 改 ConsumerWidget 走本地化站名 |
| room_open_timing.dart `_took` | P3 `mark == at` 按时间值排除自己：同刻的两阶段标记互相排除致段起点回退、诊断时长虚高 → `identical(mark, at)`（调用方传字段引用本身） |
| room_layout_mode.dart `resolveCompactLandscapeBudget` | **P2** 移动端超矮分支漏算 fallback 深色 chrome 38px（`!hasDesktopChrome && !showInfoBar` 时 Column 必 RenderFlex overflow；次级 chat 下限被击穿）→ `mobileChrome` 计入相关分支扣减与门槛 |
| player_surface.dart/control_bar 死参数、part 文件 | P3 `canEnterPortraitFullscreen`/`onPortraitFullscreen` 全链路死参数（唯一构造点从不传）删除；`player_surface_danmaku.dart` 整文件仅剩引不存在 `_BarChip` 的陈旧注释 → 删文件删 part 指令 |
| player_overlay.dart `PlayerPanelChip` | P3 hover 墨色裸 `0x14FFFFFF` 绕开令牌体系 → `OnVideoColors.chipFill`（保留 hover<selected 亮度层级，Option 行的 inkHover 会让当前页与悬停页不可分） |

**room 聊天层**

| 位置 | 问题 → 动作 |
|---|---|
| room_chat_feed.dart 边界标记 | **P2** 「以下为新消息」恒不可渲染：boundary 指向到达消息，暂停态渲染的持有列表永不追加到达 → 标记改挂持有列表最新行（reversed index 0），"下方皆新"语义由列表结构保证 |
| room_chat_composer.dart 瞬断 | **P2** 状态短暂回退整个 composer 卸载、`_field.dispose()` 静默清掉草稿 → connecting/failed 保留挂载：`AbsorbPointer` 封输入、onSubmitted/sendable 门、overline 等待文案（chatConnecting/chatFailedTitle 既有键），仅 unsupported 才移除 |
| room_chat.dart `_after` | P3 mark 行被屏蔽/撤回/挤出时未读徽章按整个 feed 重计（高估）→ 回退保持 `_unread`（与长度收缩分支同口径） |
| room_record_tab.dart `_pickedQuality` | P3 面板 const 复用 state，A 房手选画质残留进 B 房 picker 并作为 label 传引擎（匹配不到静默忽略）→ build 里按身份键切换清空 |
| room_chat_composer.dart 双 Column | P3 三元两分支逐字相同（修复残留）→ 合并（代理修） |
| user_level_badge.dart | P3 `onVideo` 死参数（两调用点随迁删除）；10 档硬编码渐变补"平台色阶物理色豁免"头注 |
| room_danmaku_strip.dart / feed 阈值 | P3 strip 上翻阅读位漂移、2–40px 阈值缝隙 → 各补取舍注记（行为属已接受的简化，与 feed 的 hold 机制成本不对称） |

### DEVIATIONS 新增 19 条（本会话 9 + 并行执行器 10 合并，重叠归并、已收口注记）

recorder moveStrandedTakes 回滚（存储敏感区）· beginSession 抹掉上一 session 事实 · 聊天 XML 部分写
窗口 · createSession timeout 泄漏（低置信）· multiview _paneGlass/格底双色（视觉取舍，并入玻璃案）·
iptv 预约面板整文件不可达（未完成功能）· room 嵌套 PopScope 双层剥壳（pop 语义重构）· TV 折叠聊天
展开钮与顶栏重叠（布局归属重排）· 聊天 `_unseen` 计 superChat/徽章回声（计数口径）· multiview 跨
窗口写串行（存储设计）· recorder 并发 start 竞态（POSIX claim 按进程）· `_addFromSearch` 跨窗口半
缺口 · 卡片 select 无 `==`（性能卫生）· room Escape 聚焦仍离开（有意口径待产品定夺）· switcher 三停
渐变（已收敛收口）· iptv setQuery 无防抖 · shield 滑杆逐 tick 写盘 · warning 码文档（已补全存档）。

### 检查过但无需改动（要点）

iptv_zapper 全文干净（生命周期/索引算术/三档布局/收藏即时刷新）· iptv play 的 epoch/generation、
`_skipInitialCatchup`、dispose 链 · epg/sources busy/importing 经 `previous?` 保留不丢进行中标志 ·
recording_schedule 全天/overnight/backoff 溢出防护 · recording_task JSON 钳制与设置层一致 · engine
`quiet()/settle()` 终态可证、claim/finalize lock 配对完整、`enforceCacheLimit` 并发去重 · room 清晰
度/线路切换 epoch 串行化、dispose 顺序、`closeFromPage` 三重防串房、FloatingRoomPlayer show/hide
generation 状态机、RoomPlaylist 环绕算术 · 聊天滚动锚定主链路、composer 发送竞态、chat_splitter 边
界、room_details/status/bar_plan 算术 · iptv_page/panels 资源 dispose、对话框守卫、导入流 clash 语义。

### 命令结果

- `dart run slang`：已执行，recorder.deleteFailed 双语接线成功。
- `dart format`：本轮全部改动文件。
- `dart analyze lib`：**No issues found!**
- 未做运行时视觉验证，等用户构建后实测。

## 轮次 B（第五循环）：live 五子模块第五遍 — 2026-12-05

提交：本条所在 commit（27 文件：20 dart + 4 i18n json + 3 生成 g.dart；favorites×4、search×4 共 8 新键
与生成物系上一中断进程已落盘未提交的遗留，本轮逐键核对文案、补跑 `dart run slang` 同步后收编接线）；
`dart analyze lib`：**No issues found!**（首轮报 5 项本轮引入 lint 当场清零：`_jsonOf` switch 显式泛型
+final、settings_refresh 冗余 import、popular setter 无 getter 改 `select()` 方法）；`dart format`
22 文件 0 changed。
审查方式：5 个并行只读代理分片通读 popular(2.2k)/favorites(2.7k)/history(1.4k)/areas(1.9k)/search(3.6k)
共 ~11.8k 行 + 主会话逐项核实全部报告后实施。

### 修复（P1×1、P2×8、P3×16）

**popular**

| 位置 | 问题 → 动作 |
|---|---|
| popular_page.dart `_InlineSearchFeed._run` | **P1** 内联搜索只钉 scope 不钉 target：`search()` 透传搜索页记忆的持久化 target，选过「主播」tab 后（含重启）热门页内联搜索实际搜主播，网格只渲染 rooms → 恒「无结果」或裸英文 `'search target … not supported'` → `search()` 增可选 `target` 参数，内联传 `LiveSearchTarget.rooms`（retry/loadMore/_fillTo 沿 `state.target` 自然一致；持久偏好不写） |
| popular_controller.dart `refreshVisibility` | **P2** 第四轮的页码钳制在 hasMore 时恒等空操作（`roomPageCount` hasMore 时 ≥page+1，min 恒等于原页码）：过滤翻转后深页码仍落空网格 → 改钳 `roomLastPage(visible.length, pageSize)`（与 _fill 进度发布同口径） |
| popular_controller.dart `loadPage`/`resize`/`_fill` 终态 | **P2** 分页算术对全量目录度量、显示切片对可见列表度量：hidden 房间多时 `held≥target` 判「已够」→ 切空页；_fill 终态 `walk.hasMore ? page : min` 把进度发布钳下的页码又抬回去 → 三处统一按 `feed.rooms.length`（可见数）度量，终态 `shown = min(page, last)` |
| popular_page.dart resume/retry | P3 恢复前台刷新与错误条重试不回卷滚动（目录已归 1，滚动停在旧页深处）→ 回顶收敛为 `_refreshPlatform`/`_refresh`，resume、头部刷新、错误重试、web 兜底重试四路同型 |
| popular_controller.dart `pageOf`/`selected` getter | P3 死代码删除；setter 改 `select()` 方法（消 setter-without-getter，两调用点随迁） |
| popular_page.dart `_names` | P3 注释与实现矛盾（「once per build」实为每调用重建）→ 注释如实 |

**favorites**

| 位置 | 问题 → 动作 |
|---|---|
| live_alerts.dart `_check` | **P2** 空 covered/空关注两早退分支不落 watch 文件，后台按旧清单继续播报已取关/已排除房间（与 quiet 分支注释自相矛盾）→ ready 且空库、covered 空 两分支落空 watch（后台 rooms 空即停）；未 ready 不写（防半开库清好文件） |
| live_alerts.dart `_check` | **P2** resume 后 app 端 tracker 从不 adopt watch 文件：冻结期后台已播报的开播，回前台按陈旧内存态再报一次（违反自身 once-per-broadcast 契约）→ fetch 前 `adopt(watch.states)`（新者胜不回退） |
| live_alerts.dart `_observeRefresh` | **P2** 刷新 pass 的观察不落盘，冻结窗口内后台对前台已播报的同一次开播再报 → observe 后一律落盘（含 quiet 分支），对齐 `_check` quiet 分支口径 |
| follow_tags_pane.dart `_refuse` | P3 死参数 `t` 删除（5 调用点随迁） |
| favorites_page.dart 标签筛选 | P3 标签筛到零房间落通用空态（刷新不可达、无出口；内联搜索空态已有清除钮先例）→ 头部补 `tagMatches` DsAlert + `tagEmptyTitle/Hint` 空态带 `tagReset` 动作（4 键早已在 json 为孤儿键，本轮接线零新增） |

**history**

| 位置 | 问题 → 动作 |
|---|---|
| history_repository.dart `remove` | **P2** 单删注释承诺「重看过则保留」但实现无条件 delete：确认框打开期间另一窗重看，确认即把最新记录整体删掉（批删 `clear` 有 instant 比较守卫，单删没有）→ `remove` 带 `watchedShown` 同款守卫，页面 `_remove` 传卡片承载的 watchedAt |
| history_repository.dart trim | P3 上限调低不立即生效（`_trim` 只挂在 record 后，1000→100 头部长期显示超限计数）→ 限栏对话框 save 即 `trimTo(limit)` |
| history_repository.dart `entries`/`_jsonOf` | P3 坏行零容错（可解码但形状不对的行在 build/监听里抛穿页面三态成 ErrorWidget；备份导入/手改库可达）→ per-entry try 跳过 + `_jsonOf` 非表值回退空行（与存储层同策略） |
| history_page.dart `_takeHandoff` | P3 `!mounted` 检查晚于 `ref.read`（守卫永远到不了）→ 提到首行 |
| history_repository.dart `list`/`updateRoom` | P3 死代码删除（全仓零调用） |
| room_controller.dart `_recordHistory` | P3 历史写入唯一入口裸 unawaited 无 catch（store 已 dispose 时未处理异步异常；紧邻 `_mergeFollowDetail` 同性质有 try）→ 补 on Object 静默对齐 |

**search**

| 位置 | 问题 → 动作 |
|---|---|
| search_page.dart `chooseScope`/target 分段 | **P2** scope tab 与 target 切换不重置 `_dismissedFailures`：已 ✕ 关闭的失败横幅在新搜索中被错误压制（违背 `_submit` 的 fresh-word 既有约定）→ 两回调发起新查询时置空 |
| search_page.dart narrow 谓词 | **P2** 头部 narrow 含 textScaler 条件、正文补放分段只判 isNarrow：宽窗+大字号（无障碍）下切换控件两处都不渲染 → 谓词提升单一 `narrow` 变量共用（顺带移除 constraints 未读的 LayoutBuilder 包装） |
| search_scope.dart `searchFailureText` | **P2** 搜索自身判词裸英文直达 UI（`'no search capability'`/`'search target … not supported'`/`'search timed out'`/`'every platform failed'`）→ 共享映射函数，popular 内联网格/搜索页空态/picker 三处接线（4 键早已在 json 为孤儿键，本轮接线零新增） |
| room_search_picker.dart dispose | P3 恢复走持久 setter 且 `_savedScope` 捕获显示值（含他人 transient）：popular 内联的临时 scope 会被本面板退出写进持久偏好 → 恢复改读新 `persisted` getter（复用 build 校验）+ `showTransient`，面板全程零持久写 |
| web_search_page.dart `_detectRoom` | P3 await 后读共享 `.resolved`：底层搜索页防抖的并发 resolve 张冠李戴 → `resolve()` 返回值化（toolbox 控制器，全部调用点兼容），web 页/搜索页防抖改用本次运行答案 |
| web_search_page.dart `onUrlChange` | P3 SPA 跳转不清陈旧房间条，返回键第一击浪费在关条 → url 变化即清 `_found` + `_detect++` |
| search_page.dart `_sortAnchors` | P3 audience/followers 档粉丝先于 live 状态，违反自身文档「live 优先于一切排序」且与 rooms 口径不一 → state 比较提为全局前缀 |
| search_page.dart `_showHistory` | P3 注释与实现矛盾（「已提交搜索未显示结果」实为「无已提交查询」）→ 注释如实 |
| search_capability.dart `mayIncludeOffline` | P3 死 getter 删除（全仓零调用） |

**areas**

| 位置 | 问题 → 动作 |
|---|---|
| areas_page.dart 平台目录 | **P2** per-platform 滚动保持机制无效：keepScrollOffset 恢复需祖先链 PageStorageKey，全树无 → 每次切平台 tab 回顶，注释承诺落空 → 网格外包 `KeyedSubtree(PageStorageKey('areas-$platform'))`（music_discover 先例）；chips 换分类补 `jumpTo(0)`（`_stepCategory` 已有——防恢复机制把旧分类偏移带进新分类） |
| areas_page.dart 两处关注/取关 | P3 写失败零反馈且异常逃逸 unawaited（rooms 页第四轮已加 toast，分区页两入口漏）→ 同款 try + `followFailed` toast |
| area_rooms_page.dart `_AreaFollowButton` | P3 store 打开失败（AsyncError 但镜像谎 ready）时点击静默 no-op → null 分支也 toast |
| areas_page.dart `_viewLabel` | P3 followed 死分支删除（调用点只收 platform 视图），注释归实 |
| areas_controller.dart `_load` | P3 恒真死条件 `&& state.containsKey(platform)` 删除 |
| areas_controller.dart `AreasView` | P3 注释描述旧设计（followed 是分区卡片墙非按分区分组的房间）→ 注释如实 |

### 核实后不改的代理发现（附理由）

- history 筛选钮 semanticLabel 字面逗号拼接、popular/areas 英文复数（`1 categories`/`1 streams`）：全仓无
  plural 机制属项目级风格，收益低于风险，记录备查。
- favorites `_checking` 静默丢弃 quiet 重扫（秒级窗口一次 fetch）、确认后删除遇 busy 静默（模态确认数百 ms
  vs store 写毫秒级，注释已言明取舍）、tracker 与文件不清理已取关房间（无正确性问题，缓慢增长）：均不修。
- areas U1 重进同分区显示陈旧目录无刷新指示（initState 守卫吞掉重推；省流量 vs 新鲜度属产品口径，需实测）→ 备查。
- search U2 覆盖句静态表 vs 适配器真实能力失配的潜在空态（依赖站点数据佐证）；U4 `_fillTo` 以 rooms 度量
  （当前唯一调用方只跑 rooms，潜伏）→ 备查。

### DEVIATIONS 新增（2）

1. favorites `setTags`/`stripTag` 用镜像快照整条 `repository.add` 覆写（数据一致性，只记录）。
2. search `room:` 前缀直达未实现（对照参考应用惯例，属功能新增非 UI 修正，只记录）。

### 检查过、无需改动

popular：RoomWalk/fillRoomFeed 失败语义、`_seen`/`_walks`/`_fullRooms` 三方一致性、loading 单飞守卫、
room_card 布局/令牌/tooltips、room_card_menu 守卫链、CardGrid 三态；favorites：DsReorderableList 索引语义
（desen_ui 文档「counted after the move」与 move 实现精确匹配）、riverpod 3.4.3 build 内写 state 合法性、
自动刷新钳制、DsTabs 徽标窄容器、AppPanel scrollable 默认、alerts tracker 判定全档（unknown 跳过/replay
算下播/15 分钟重连窗/±2 分钟容差/adopt 新者胜）、后台逐条 post、watch 文件原子写；history：订阅重订链、
日期分组稳定排序、去重键、游标钳制、骨架同构、handoff 重放；areas：世代贯穿五处、缓存 TTL、store 重开
重订阅、追页 stagnation、`_stepCategory` 取模自愈、三态与防溢出全档；search：generation+CancelToken+
stagnant 三重防护复核在位、三态完备、生命周期卫生（dispose/mounted 全数在位）、历史去重与上限、建议词
防抖、web 页返回键三段链。公共交互组件顺带核查：showAppConfirm（清空历史 destructive:true）、showAppPanel
（scope/picker 滚动约束）、PageLayoutScope.insetOf/isNarrow 口径、DsTooltip/DsPressable 语义标签。

### 命令结果

- `dart run slang`：成功（0.33s；8 新键与生成物系上进程遗留，本轮核对收编，生成物与 json 同步复核）
- `dart format`（本轮 19 dart + 3 生成物 + 1 settings_refresh）：0 changed
- `dart analyze lib`：**No issues found!**

未做运行时视觉验证，等用户构建后实测。内联搜索钉 rooms、失败横幅在 scope/target 切换后重新亮起、主播
排序 live 优先、分区页平台切换滚动恢复、历史单删守卫与上限即时裁剪、watch 文件三处落盘、分区页关注失败
toast 为可见行为变化，实测时优先核对。

---

## 轮次 D（第四循环）：vod / huya 四审 — 2026-12-05

提交：本轮代码修复 19 dart + 6 i18n json + 3 slang 生成物已由并 行执行器以 b7132da2c「上进程遗留改动复核入库」一并收编（该 commit 同时带其自有的 huya_search_page 注释归位、vod_uploader_page 首帧 loading 守卫两处与 `huya.downloadNoQuality` 键；本审查的逐项修复——含完播回拖解锁、0s 锚点保留、速度 hold 残留清理、锁定键盘白名单、refresh 等 inflight、boardsLoaded、onRedownload、稳定码句化等——经逐 marker 核对全部在其入库内容中）；本条所在 commit 仅补记这份台账。
`dart analyze lib`：**No issues found!**（入库前后各验一次，零残留）；新 i18n 6 键（zh/en 同步）`dart run slang` 成功，并与并行进程两键合流无冲突；`dart format` 本轮 21 个 dart 文件 10 文件归一。

**P1（3）**

| 位置 | 问题 → 动作 |
|---|---|
| vod_video_page transport 监听 | position tick 每 ~250ms 重置自动隐藏 Timer，播放中控制栏永不收起、idle 细进度线永不出现、自动隐藏秒数设置整页失效 → 仅播放状态跃迁时调度（对齐 archive 页写法），`_routeCovered` 的 tick 级补暂停保留（防覆盖期间恢复播放） |
| vod_video_page 更多面板 Cast 行 | 只判 `_play != null`，B 站常态 DASH 答案下 `vodCastUrlOf` 为 null，一行点死无反馈 → 条件与顶栏对齐（`vodCastUrlOf(_play!) != null` 才显示） |
| 两页切集 drain 的 force 存档（vod_video_page + vod_season_page） | `++_openGeneration` 抢在 `_saveProgress(force:true)` 之前，存档自身代次守卫必然拦截 → 死调用；旧集最后 5 秒节流窗内进度全部丢失 → 存档提到代次自增之前 |

**P2（7）**

| 位置 | 问题 → 动作 |
|---|---|
| vod_video_page 长按倍速遇切 P | drain 时 `_speedBeforeHold` 被污染成 3×、`_speedHeld` 清 false，新 P 以 3× 播放且抬指永不恢复 → drain 开头 `if (_speedHeld) _speed = _speedBeforeHold` 复原 |
| vod_video_page 完播后回拖重看 | `_finished/_nextPartCheckpointPending/_archiveCompleted` 永不复位：重看期间一切进度保存被拒（含 dispose force 保存）、重看到片尾不再触发完播与 inTail → transport 监听检测位置回落至 tail−30s（短视频半程）以下即复位三态 |
| vod_video_page 完播即写「下一P @ 0s」 | 覆盖观众在下一 P 已有的真实续播位置（重看上一 P 到完播即丢） → 锚点已在下一 P 且秒数 >15 时跳过 0s 写入 |
| vod/huya 下载控制器 | 文件丢失的 done 任务重新下载被判 duplicate，无任何入口能重建文件 → done 且 `existsSync()==false` 放行重入队；共享 `DownloadRowMenuActions` 补 `onRedownload`（missing 行菜单「重新下载」，新键 common.downloadRedownload），vod/huya 下载管理页接线 |
| vod 三控制器 refresh 在飞被吞 | VodFeedController/VodPgcController `if (loading) return` 静默吞掉下拉刷新（慢网下拉无任何反应）→ 按 key/type 记录在飞 Future，refresh 等其落地后再重载（不 bump 全局代次以免误杀其他 feed）；VodComments 控制器按 aid 请求令牌 retire+重开闸门，`setSort` 同路径修复 |
| huya 播放器页键盘绕过画面锁 | Space/方向键/倍速/F/M/I 全部无视 `_locked`（room 页同类 P2 已修，此页漏修）→ 绑定表按 `!locked` 门控，仅保留 Escape 出路；TV 唤醒键保留（无控制语义） |
| huya 矮窗横屏沉浸无快捷键 | 该分支无任何快捷键绑定，Escape/Space/F 全死 → 绑定表上提到分支之前，横屏沉浸分支同样包 CallbackShortcuts+Focus（对齐 vod 页结构） |

**P3（15）**：vod_video_page 音量拖动每帧写盘（500ms 防抖 + dispose 落静值 + `_volumeTouched` 门）、跳转框非法输入静默关闭（保持打开 + toast，复用既有 `vod.jumpRangeInvalid`）、like/follow 在途 loading:true 使页面门禁生效且失败回滚（vod_social 两 toggle）、弹幕列表面板随 tick 全量重建（`_danmakuLines` 按轨道加载时一次投影）、相关视频读取失败静默（补 vodLog.warning 两处）、「换一换」回绕窗口与上一窗大面积重叠（窗口只走到池尾，start 到尾后回顶）、自动连播可能再开当前视频（过滤 `bvid == widget.bvid`）、键盘快捷键纳入锁定门控；vod_download 文件名按 UTF-16 码元截断劈开代理对（改 runes 取字符）；vod_downloads_page PGC 分组键用标题（同名两部剧并块、整块移除误删）→ 改 `pgc:{epId}`；vod_page 动态刷新进度条条件反了（`hasMore==true` 的常态刷新零反馈）→ 与个人页一致；vod_season 更多面板浮层内 `ref.watch` 反模式且百分比冻结（改 `live:false` 快照读 + 注释如实）、页面级下载失败 toast 不带原因（补 `downloadFailureText(item.error)`）；vod 登录二维码轮询异常全量吞、断网死转圈（连续失败 5 次落 `_failure` 出重试钮并停表）且 `_issue` 失败后定时器空转（失败即停）；huya 关注 UP 写盘失败静默吞（回滚 state + rethrow，页面 catchError toast `favorites.followFailed`）、回放翻页失败丢 hasMore 成绝路 + 重试清空整列表（错误路径保留 hasMore；open 对已积累页失败改续读 `page+1`）、首页专区 listing 失败死路（假 hasMore 永转 + 错误零出口）→ 失败即 `hasMore:false` + 按 view 内既有 ref.listen 先例补 toast（新键 huya.listingFailed）、内联过滤零命中误标「首页还没有视频」（新键 huya.filterNoMatch 分叉）、排行页空榜单成功永久骨架 + 每次重建重打网络（`HuyaRankState.boardsLoaded` 落定、`HuyaLoadPanes.loading` 真正消费：无错无载即空态）、自动隐藏不清 `_openPanel` 面板复活吞点击（隐藏回调一并清）、相关视频 `pushReplacement` 触发返回悬浮闪现（`_suppressFloatOnExit` 门）、done 任务重复下载 toast 语义（接现成键 downloadDuplicateRunning/Done 三分叉）、入队失败 toast 裸诊断串（走 downloadFailureText）、滚轮/竖滑音量绕过设置步长不解静音不记忆（改走 `_setVolume` 共享语义，`_setVolume` 同款防抖落盘）；huya 裸英文错误（seek 恢复超时、两版清晰度缺失/下架）→ `failure_text.dart` 稳定码常量映射（新键 player.renditionNone/renditionGone/seekRecoveryStuck）。

检查过、无需改动：切集/清晰度/搜索竞态三重守卫、生命周期卫生（Timer/FocusNode/订阅 dispose、mounted 全数在位）、下载队列四套代次/停机令牌、分页追页与 seen-set 去重、弹窗面板滚动约束、UP 主页 RouteAware、huya 下载页 missing 缓存（指纹门控已在位，代理报告误读为每 tick stat）、共享 done+missing 行 play 门禁（DownloadRowPhase.missing 分支已挡）。记录不改：评论回复数不可点进回复列表（缺的是整条功能链路，非 UI 微修范围）；huya 清晰度记忆依赖起始上限设置（与 bilibili 模块同口径，属行为设计）；二维码白底裸值与卡片悬浮阴影字面量色（均已有 DEVIATIONS 在案或在案同类，改动需实测观感）；历史批量删除确认文案复用清空键（现文案语义兼容，防漂移待人工定键）。

命令结果：
- `dart run slang`：成功（0.4s，合流并行进程两键与本轮六键）
- `dart format`（本轮 21 个 dart 文件）：10 文件归一，其余 0 changed
- `dart analyze lib`：**No issues found!**

未做运行时视觉验证，等用户构建后实测。播放中控制栏自动隐藏、锁定后键盘停用、完播回拖重看、文件丢失重新下载、慢网下拉刷新为可见变化，实测时优先核对。

---

## 轮次 D（第四循环）补记：双执行器切片对账 — 2026-12-05

提交：本条所在 commit（仅本记录）。上条 D 轮 commit（b7132da2c）实际入库 **34 文件**（非台账所记 25）——另一执行器（本条）的全部改动在该提交前的最终 add 一并扫入；台账中「huya_search_page/vod_uploader_page 两文件改动留在工作区未随本轮入库」系时点差，两文件实际已随 commit 入库（stat 各 8/7 行），以本条为准。

另一执行器直接核实并实施、上条台账未单列或需澄清口径的修复：

1. **huya_video_player_page `_start`（P2）**：`setMute` 的 await 是第二个离开窗口——dispose 已见 handle 不见 controller，随后的 HuyaVideoPlaybackController 构造+`_bind` 三订阅在无主页面泄漏、句柄已被 release → 镜像 kernel.create 后的退役分支补第二道 `_disposed` 门（上条 commit message 有「mute await后dispose竞态退役句柄」，P1/P2 表未列）。
2. **huya_video_player_page `_tip`**：入口补 mounted 门——seek 最坏路径（超时+恢复重开）秒级 await 后 defunct setState（经 unawaited 运行异常无人接）。
3. **huya_video.dart `open`**：空榜单 `boards.first` Bad state 被上层 catch 当失败文案 → `boards.firstOrNull?.id ?? ''`（页面 519 行已有空榜单分支；与上条「排行页空榜单成功永久骨架」同函数相邻问题，互补）。
4. **huya_downloads `_qualityOf`（连带死亡映射）**：详情零清晰度时 `qualities.first` Bad state 不可读 → 可空化，两调用点抛 `VodFailure(kHuyaNoDownloadQuality)`；顺带修复 HLS 不支持码永不命中——原 `throw FormatException(code)` 存储为 "FormatException: …" 带类前缀，`huyaDownloadError` 相等比较恒 false → 改抛 `VodFailure(code)` + pane 改 contains（容忍已存量旧行）；`_persistTimer` 死字段删除；新键 `huya.downloadNoQuality` 为本执行器为其映射补建。
5. **huya_downloads_page missing 指纹缓存**：原代码 `_matches`/counts/卡片三处调用点每 build 每行直查 `File.existsSync()`，进度 tick 高频 rebuild 时反复 stat → 移植 vod 同页 `_missingFingerprint`/`_missingCache` 门控（第二循环 bilimusic 先例）。上条「指纹门控已在位，代理报告误读」系其代理读到本执行器已落盘的修复，时点差非误报。
6. **vod_season_page 锁定态片尾自动连播（P3）**：倒计时提示两渲染点均被 `showBar = !_locked && …` 挡死，锁定者面对画面自行换集、5 秒内无从取消 → 主栈补锁定专属 centered 提示 + smallWindow 条件放宽 `showBar || _locked`（cancel 属一次性提议非观看动词，对齐房间页解锁 pill 先例）；同页三处纯图标钮补 DsTooltip（集栏收起钮 + 分组翻页双箭头；DsButton 不内建 tooltip）。
7. **vod_uploader_page 首帧闪帧（P3）**：共享 uploader provider 首帧是空态或上一个 UP 主的已加载内容，闪一帧才落骨架 → `state.mid != widget.mid` 计入 loading（pgc/regions 页既有首帧规则对齐）。
8. **注释劈半/孤儿三处**（前轮 B 补记同型）：huya_search_page `_kSearchHeadMaxWidth` 声明插进 HuyaSearchPage 类 doc 中间致类文档丢失→归位；huya_downloads_page 与 vod_downloads_page 各一处孤儿 doc 注释→删除。
9. **接续更早中断进程遗留并复核入库**：vod_social like/follow 写中 `loading:true` 使页面既有 `!likeLoading`/`loading` 门禁在写途生效（双击不再吞）、失败回翻+rethrow；vod_jump_dialog 解析失败保持打开+toast（`vod.jumpRangeInvalid` 系本执行器为其补建的缺失键，非既有键）；vod_video_page 15 项（弹幕列表 `_danmakuLines` 投影记忆化、音量 500ms 防抖写盘+dispose 落静值、键盘表纳入 `_locked` 白名单、cast 行 `vodCastUrlOf` 门禁、rewind 复位 `_finished` 三态、零秒写不冲抵他 P 锚点、速度 hold 残留清理、related 窗口前进不回绕+失败日志、下一集存档提到代次自增前等）——上条 P1/P2 表已按其视角收录，不重复。

待核实未动（代理报告，本执行器核实后维持不改）：huya home 批次仅按 `channelId` 匹配 shelf（重复 channelId+不同 setId 是否存在需站点数据佐证，代理自评无害）；vod `_EpisodesSection._groupOf` 失配归组 0（B 站 ep_id 稳定，未找到触发路径）。代理报告其余「待核实」P3-7（dispose fire-and-forget）已核实 `silencePlayer` 内部吞错，不成立。

`dart format` 本切片 9 文件 0 changed；`dart analyze lib`：**No issues found!**（与上条同树双跑一致）。

---

## 轮次 C（第四循环）：multiview/recorder/room+iptv — 2026-12-05

提交：本条所在 commit（18 文件：13 dart + 2 iptv i18n json + 3 生成 g.dart + 本记录）；
本轮为续作收口：上一进程在审查+修复完成后于提交前中断，工作树遗留全部改动，本进程逐项复核引用符号
（`recorderFailureText`/`isPostProcessing`/`_chatRetry`/`_openEpoch`/`cacheFailed`/`appPathsProvider` 均
已在库中）与边界（iptv_play_page `context.t` 前有 `isCurrent()` 守卫、chat_writer `fresh` 快照在 await 前取样、
room 弹幕输者退场只清自己仍持有的字段）后跑通三件套。新增 i18n 1 键（`iptv.playerOpenFailedDetail`），
zh/en 同步后 `dart run slang` 成功；`dart format` 13 dart 文件 3 changed；
`dart analyze lib`：**No issues found!**（首轮 1 个本轮引入 cascade_invocations 提示，按
areas/favorites/popular 既有 `ref..watch()` 级联惯例收口当场清零）。

### 修复（续作入库 16 项；P1×3、P2×4、P3×9）

| 位置 | 问题 → 动作 |
|---|---|
| recorder/engine/recording_chat_writer.dart:189 | **P1** `_flushed = _entries.length` 按列表当前长度推进：await 写盘期间 `add()` 进来的条目未写入追加格式（xml/srt/txt）却被标记已刷，弹幕永久丢失 → `_flushed += fresh.length` 按 await 前快照推进 |
| live/room/controller/room_controller.dart:1470 | **P1** `_refreshNow` 无代次/身份凭据：切换房间落在在途刷新后，旧房 `mergedWith(fresh)` 合进新房 state → 记取 `_openEpoch`+`state.room?.ref == room.ref` 双凭据 |
| room_controller.dart:2506 | **P1** 弹幕开连接输者统一 `_closeDanmaku()`：把字段已被新房/房间拆解接管并 dispose 过的旧 pipeline/session 再关一遍，切断新房在用聊天、状态列谎报已连 → 只清 `identical` 仍持有的字段并仅在全归自己时 dispose |
| recorder/pages/recorder_page.dart:1385 | **P1** `openSavedLocation` 对录像路径无条件 `p.dirname`：auto-merge 关闭时存的是目录本身，dirname 打开其父目录 → `.mp4` 后缀才取 dirname，否则目录即目标 |
| recorder/engine/recorder_engine.dart:1472 | **P2** `finishPostProcessing` 抛错跳过 `target.close()` 与缓存 trim，泄漏刚收尾的 FFmpeg 会话 → finish 独立 try/catch，teardown 照走 |
| recorder/engine/recorder_engine.dart:871 | **P2** 租约预取失败按 `_kLeasePrefetchLead` 固定节奏重试：平台无响应则整场录像每拍一次全量 resolve → 连败指数退避（封顶 64×） |
| recorder/engine/recording_monitor.dart:447 | **P2** 轮询开关关死 force tick：手动刷新被开关否决 → 仅定时扫场让路，force tick 继续 |
| recorder/data/recording_settings.dart:330 | **P2** `pollingEnabled`/`autoStartOnBoot` 只写不读，重启被构造默认静默翻回 → 读回（setter 与备份恢复仍写入） |
| iptv/controllers/iptv_controller.dart:332 | **P2** 收藏空态与「源过滤到零行」混为一谈，源缩到零行时误给起始页 → `libraryCount` 改库全量，仅真空库出起始视图 |
| live/room/controller/room_controller.dart:2334 | **P2** 手动重试刚连上，排程中的自动重连定时器随后触发把好会话拆掉重连 → `_openDanmaku` 进场先取消 `_chatRetry` |
| iptv/pages/iptv_play_page.dart:780/792/925 | **P2** 播放失败卡直接展示内核诊断串（源/引擎/地址词汇），`'$failure'` 洗进 UI → 卡片走新键 `playerOpenFailedDetail` 本地化句子，原始记录入 appLog |
| iptv/pages/iptv_recent_page.dart:336 | **P3** 「昨天」用 24h 减法：DST 变更日零点落出日界，整桶漏分 → 归一化日历日 `DateTime(y, m, d-1)` |
| iptv/controllers/iptv_controller.dart:270 | **P3** `toggleFavorite` 存储写失败穿越手势抛出 → 吞掉保持心形原状（页面调用方 unawaited，zapper/播放页心形同法捕获） |
| iptv/controllers/iptv_epg_controller.dart:254/269、iptv_sources_controller.dart:175/188 | **P3** 节目单/播放表 auto-update 开关写库失败穿越手势 → try/catch + appLog |
| recorder/pages/recorder_library_pane.dart:804 | **P3** 批量删除时单行 store 写失败中断整批删除 → 逐行 try/catch，余行继续、末尾 rescan 照跑 |
| recorder/pages/recorder_page.dart:957/1125/1141 | **P3** `retryJoin`/`startNow` 未知失败码把引擎原句/`Exception:` 前缀直接上 toast → 收口 `recorderFailureText` 词汇表 |
| recorder/pages/recorder_page.dart:3095 | **P3** `_mergeStranded` 调 `moveStrandedTakes` 无 try/catch：store 写一半抛错后 `_merging` 条永不落、调用方 unawaited 只进 zone → 捕获落条 + `cacheFailed` toast |
| recorder/data/recording_library.dart:153 | **P3** 库订阅未 watch `appPathsProvider`：设置里改保存目录后仍扫旧树 → 补 watch（级联惯例）；修复过程中引入的 cascade_invocations 提示同步收口 |

检查过但无需改动：multiview 全目录（第三循环已 28 项深修，本轮 diff 内无新问题）、
iptv 其余页面/控制器、room UI 层、recorder 引擎其余文件。

命令结果：
- dart format：13 文件 3 changed（epg/sources 控制器与 play_page 行长归一）+ recording_library 收口后再格式化
- dart run slang：成功（新键 `iptv.playerOpenFailedDetail`，3 个生成 g.dart 更新）
- dart analyze lib：No issues found!
未做运行时视觉验证，等用户构建后实测。

---

## 轮次 C（第四循环）补记：multiview / room 页面与播放器表面 / archive / 浮窗 — 2026-12-05

提交：本条所在 commit（16 文件：12 dart 改 + 2 dart 删 + 2 multiview i18n json + 3 生成 g.dart + DEVIATIONS.md + 本记录）。
本轮为同轮双进程交叉后的后半切片：上条「续作收口」commit（56894b557）由并行巡检进程把本审查已完成的
iptv/recorder/room 控制器层修复复核入库；本条入库其余半场（multiview 全部、room 页面层、TV chrome、
archive 走廊、浮窗）。上条所称「检查过但无需改动：multiview 全目录…room UI 层」与事实相反——那是交叉
时点的口径差，multiview/room UI 层的实际新问题全部在本条，以上条+本条合并为本轮全貌。
审查方式：4 个并行只读代理逐文件通读 iptv 13.1k / recorder 11.6k / multiview+room 播放器表面 10.8k /
room 页面聊天控制器 11.5k，共约 47k 行 + 主会话逐项核实全部报告并实施修复。
新 i18n 1 键（`multiview.pickerFillAllOnWall`），zh/en 同步后 `dart run slang` 成功；`dart format` 本切片 3 changed；
`dart analyze lib`：**No issues found!**

### 修复（16 项；P2×3、P3×13）

| 位置 | 问题 → 动作 |
|---|---|
| room_page.dart `shortcutAction` | **P2** 页面级快捷键完全绕过画面锁：锁的契约明说「reaches across the keyboard 不应改音量/暂停」，但 Space/↑↓/M/S/I/R/F 锁定后照常生效 → 分发处白名单（仅 leave/help 放行），运行时读锁值，无需键位表随锁重建 |
| player_surface.dart TV 顶栏 | **P2** TV 锁定后整条 `_PlayerTopBar` 消失且 TV 无页面级 header，遥控器只剩 Back 离房（死胡同，非 TV 档 `(showBar \|\| _locked)` 语义已存在）→ 同条件放宽，锁定时保留顶栏（more pill → 解锁行可达） |
| multiview_picker.dart `_searchTab` | **P2** 搜索页把失败吞成「没有匹配」：首搜全平台失败时 rooms 空且带 error，落 `pickerNoMatch` 空态无重试（姊妹实现 room_switcher 走 PagedCardGrid error+retry）→ 补 error 分支（loadFailed+错误句+retry→`searchProvider.notifier.retry()`），空结果无错仍走原空态 |
| multiview_playback.dart `_open` | **P3** 直加房间（粘贴链接/`site:id`）的占位 `LiveRoom.normalized` 被 `rememberRoom` 固化，`known ?? _roomOf` 命中后整会话不解析：墙格标题/媒体会话恒为「站点 · id」→ 无 anchor 的 remembered 补一次 `_roomOf`；解析失败保留占位照常起播（不回归） |
| multiview_page.dart `_fillLiveFollows` | **P3** `added == 0` 一律弹「当前没有可填入的开播关注」，墙满与全在墙上两种事实文案皆错 → 区分：仍有候选→`wallFull`，全在墙上→新键 `pickerFillAllOnWall`（info） |
| multiview_playback.dart `build` | **P3** notifier 重建（依赖链改写）清空 sessions 且发布 `active:false`，但 `_active` 仍 true：页面 `setActive(true)` 早退，墙格 `pane==null` 永久 opening 无重试 → build 末尾 `if (_active) Timer.run(_sync)` 自愈重入，返回值改 `active: _active` |
| player_surface.dart `onPointerSignal` | **P3** 滚轮音量门禁漏弹幕设置面板（注释自己写明 quality card 同款理由），滚轮在滑杆面板下改音量弹 HUD → 门禁补 `\|\| _danmakuSettingsOpen` |
| player_surface.dart `onSecondaryTapUp` | **P3** 右键只 `_hidePicker()` 不关弹幕设置面板：面板 barrier 随 windowFullscreen 带入新呈现、anchor 卸载后 barrier 仍吃点击 → 并列 `_closeDanmakuSettings()` |
| player_surface.dart `_openReplays` + room_links.dart `_openReplayCatalog` | **P3** 恢复启发式与自身注释矛盾：只判 paused，观影者进 Replay 前手动暂停也被强行恢复 → `openArchives` 改返回 `({walked, parked})`（beforePlay 实调才算 parked），两处调用仅 parked 时恢复 |
| floating_room_player.dart build select | **P3** select 按 `state.room?.ref`：慢刷新合并出新 LiveRoom 同 ref 不重建，纯音频浮窗封面/标题停留旧值（chrome 内 `_CompactIdentity` watch 整房间会动，行为不一致）→ select 携 `state.room` 整对象 |
| multiview_wall.dart `paneGlass` 渐变/暂停遮罩 + multiview_picker.dart 未直播遮罩 | **P3** 三处裸 Color 与既有 token 数值完全相同（0x99000000=paneGlass、0x66000000=dimLight×2、0x00000000=clear）→ 换 `OnVideoColors` 零视觉变化；拖拽阴影 0x40000000 与直达缩略描边 0xAA000000 无对应档位，按阴影/描边豁免档保留 |
| multiview_wall.dart `_PaneMoreMenu` | **P3** 格面省略号钮唯一缺 DsTooltip 的 hover 图标钮（兄弟 `_PaneIslandButton` 均有）→ 补 `DsTooltip(message: label, excludeFromSemantics: true)` 对齐 |
| room_page_lifecycle.dart `_watchSlow` | **P3** honest-reset 只认 `connecting && _slowTimer == null`：同页换房（`_switchRoomByStep`）连接中但旧 timer 非 null，两头分支都不走，旧房计时到点把新房标 slow → 记 `_slowRoomRef` 身份，换房连接中先作废旧 timer 再走原 honest-reset |
| player_surface_gestures.dart `_showDanmakuActions` | **P3** finally `resumeAllPaused` 无 mounted 守卫：面板开着页面被销毁（换房 pushReplacement）即 "Cannot use ref after the widget was disposed" → 补 `if (mounted)`（房间管道随控制器销毁，暂停项随之消亡，无泄漏） |
| room_status.dart `pictureStateOf` | **P3** 引擎 error 分支 `reason: state.error` 死值（分支仅在 error==null 可达），playbackFailed 卡永无 reason 行 → 删死实参留注释 |
| room/page 死代码两文件 | **P3** `room_facts.dart`（`RoomFacts`/`_RoomWatchedClock`，语义错位：statWatched「已播」配 watchStartedAt）与 `room_page_compact.dart`（`referenceRoomLandscapeBudget`/`RoomLandscapeBudget`，part 文件零引用）全仓 grep 无引用 → 删除并摘除 part 声明；`room.statWatched` 键仍被 room_details `_RoomFactsList` 使用非孤儿 |

### 核实后不改的代理发现（附理由）

- `refreshRoom` 成功点无条件 `clearError`（代理建议 `manual && handle==null` 才清）：经核 `refresh` 是第三循环
  明确设计的「error 驻留到成功点才清」六成功点之一，且 qualities/lines 失败可发生在播放中（画面仍播）——
  若 background 刷新不清，播放中失败卡将永驻（playing 事件只在恢复瞬间清一次）；收紧会造回归，维持设计。
  仅采纳其 (b)：补 `_openEpoch`+房间身份双凭据（已随上条 commit 入库）。
- multiview 浮窗双引擎、锁定快捷键白名单口径两项记入 DEVIATIONS.md（行为/产品决策）。
- 拖拽阴影/直达缩略描边两处裸色无 token 档位，按既有阴影豁免口径保留。

### 检查过、无需改动

multiview_toolbar（640/880/980/1120 四档逐档核算无 overflow）、multiview_controller（`_save` 同步 `_refresh`、
assign 去重移动、扩档边界）、multiview_search_handoff、wall 其余（island 宽度预算/focus 轨/DragTarget/`_streamNoteOf`）、
player_surface 其余（`_scheduleHide` 门禁链、`_onScopeKey` 防抖、REC/统计刘海 inset、PopScope 面板剥离）、
player_surface_pickers/pip/control_bar/top_bar/stage、room_switcher（refresh 守卫+高度地板）、
floating_room_player 其余（show/hide generation 闭环、resize 边界）、player_teardown、auto_room_switch、room_opener、
recorder 引擎其余（start claim/CA/maxTasks、stop `_settling` 互斥、cache trim 防误删）、recorder 卡片/库 pane 布局、
iptv 三档 zapper/导入链/EPG/提醒、room_chat_* 全部（feed/composer/tabs/memory/super_chats/gift/level_badge 豁免档）、
room_open_timing、room_details/room_bar_plan/room_shortcuts。公共交互组件顺带核查：`openArchives` 两个调用点同改、
`showRoomMessageActions`/`showAppPanel`/`showAppConfirm` 路径合规、DsTooltip/DsPressable 语义标签齐。

### 命令结果

- `dart run slang`：成功（新键 `multiview.pickerFillAllOnWall`，3 个生成 g.dart 更新）
- `dart format`（本切片 12 dart + l10n）：3 changed（wall/picker/page 行长与 tooltip 包裹归一）
- `dart analyze lib`：**No issues found!**

未做运行时视觉验证，等用户构建后实测。锁定快捷键白名单、TV 锁定保留顶栏、picker 搜索错误态、
直加房间标题解析、换房 slow 计时重置为可见行为变化，实测时优先核对。

---

## 轮次 B（第四循环）：live 五子模块第四遍 — 2026-12-05

提交：本条所在 commit（30 文件：23 dart + 8 i18n json（4 命名空间）+ 3 生成 g.dart + DEVIATIONS.md + 本记录）；
`dart analyze lib`：**No issues found!**（首轮报 8 个本轮引入错误当场清零）；新/改 i18n：5 新键
（`favorites.refreshPassFailed`/`favorites.followFailed`/`areas.areaNoCapability`/`areas.followFailed`/
`popular.feedNoCapability`）+ 改 1 键（`settings.liveAlertNotificationBody` 补 `{name}` 占位），
zh/en 同步后 `dart run slang` 成功；`dart format` live 目录 46 文件 6 changed（其中 search_scope/
web_search_page 为既有格式漂移，已还原不入提交）。
审查方式：4 个并行只读代理分片通读 popular（2.1k）/favorites（2.4k）/history+search（3.4k）/areas（1.6k）
共 11.5k 行 + 主会话逐项核实全部报告并实施修复。

### 修复（32 项；P1×3、P2×6、P3×23）

| 位置 | 问题 → 动作 |
|---|---|
| popular/popular_controller.dart:240 | **P1** `_refresh` 失败分支把本次全新（全失败时为空）的抓取列表写回 `_fullRooms`，摧毁旧目录：手机端追页静默死亡、一次可见性刷新即清屏 → 失败分支不再写 `_fullRooms`（有进度页时 publish 已写、全失败时旧目录+旧 walk/seen 保持一致） |
| history/history_repository.dart:155 | **P1** `HistoryController` 订阅 `_subscription ??=` 在 provider 重建后永久失联（Riverpod 3 Notifier 实例跨 build 保留，onDispose 已 cancel 旧流但字段非空拒绝重订）：重试后新观看不进列表、单删不消失 → dispose 置空字段 + AsyncData 每 build 先 cancel 再重订 |
| favorites/widgets/follow_tag_picker.dart:65 | **P1** `_removeTag` 确认后绕过 `_busy` 串行窗，与在飞 toggle 写交错时把已删标签从陈旧快照整体写回（死标签复活）→ 守卫下沉到 `_write` 开头一处管住全部入口 |
| popular/popular_controller.dart:93 | **P2** `refreshVisibility` 收缩可见列表不钳 page：深页码桌面端落在空白页（切片越界返回 []）→ 按 `pageCountOf` 钳制 |
| popular/popular_page.dart(_InlineSearchFeed) | **P2** 内嵌搜索翻页在途时改词/切平台，旧 `_showPage` 无凭据把过期页码写进新查询（换词落深页+最多 20 次补抓）→ `_epoch` 世代贯穿 `_run`/`_ensurePage`/`_showPage` |
| areas/controllers/area_rooms_controller.dart | **P2** 跨分区切换不打断在途 `_fill`：`publishProgress` 无条件以旧分区整体覆盖新分区 state，连锁让新分区 `_reload` 把正确结果误判为陈旧丢弃、`_seen` 被污染致追页永久失效 → `_generation` 世代：init 自增、publishProgress/收尾/`_collect` 每页比对（死分区停止拉页） |
| search/room_search_picker.dart:68/87 | **P2** picker 用持久化 setter `selected=` 覆写 `browse.search.site`，与自身注释矛盾（进程被杀即永久丢失用户偏好）→ 两处改 `showTransient`，dispose 恢复逻辑保留 |
| favorites/data/follow_tags.dart:139 | **P2** `_write` 的 `unawaited(setString)` 失败无人知（未处理异步错误+UI 假成功+重启丢数据）→ 改 async await 传播；pane/picker 既有 catch 接住 toast，编辑对话框 `_submit` 补 try→tagSaveFailed |
| favorites/alerts/live_alerts.dart:246 | **P2** `_post` 无逐条容错：一条通知插件异常中断整批+跳过 watch 文件写入+异常逃逸 zone → `_post` 整体 try/appLog（对齐后台路径"一个房间拒绝不停整趟"），循环必走完、`_writeWatch` 必达 |
| favorites/pages/favorites_page.dart:174 | **P2** `_refresh` try 只有 finally：mergeAll/markUnknown 存储写失败零反馈且成未处理错误 → 补 `on Object` + appLog + toast（新键 `refreshPassFailed`，仅手动档） |
| favorites/data/follow_repository.dart:121 | **P2** `FollowsController` 订阅同 history 的 `??=` 陈旧实例 bug（multiview picker invalidate 仓库后跨界面失联）→ 同修（dispose 置空+重订） |
| favorites/alerts/live_alert_watch.dart | P3 `{name}` 占位符死代码：机制在 `contentOf` 全建好、模板却无 `{name}`，主播名认真采集写盘但永不显示 → zh 模板「{name} 正在 {platform} 直播」、en「{name} · Live on {platform}」，新 `liveAlertBodyOf` 统一应用内+后台填充路径，空名剥占位符回退原文案 |
| favorites/alerts/live_alerts.dart:244 | P3 quiet 检查（标签覆盖面变更）早于 `_writeWatch` return：后台最长 15 分钟按旧名单提醒已排除房间 → quiet 分支也落盘 watch 文件 |
| favorites/alerts/live_alerts.dart:284 | P3 `_writeWatch` 写盘前的 provider/paths 读取裸抛（unawaited 即未处理）→ 整体 try 静默容错（文件 courtesy 层） |
| favorites/pages/favorites_page.dart:137 | P3 时钟注释"it stays silent"与事实相反（quiet:false 会通告开播）→ 修正注释 |
| favorites/widgets/follow_tag_picker.dart:26 | P3 footer「保存」实为关闭（全部写穿即时生效）→ 改 `t.common.close` |
| favorites/data/favorites_refresh_handoff.dart | P3 整文件死代码（`followsPageRefreshProvider` 全仓零引用，机制实由 PageHeadActionsScope 承担）→ 删除 |
| history/history_repository.dart:159 | P3 AsyncError 分支置空订阅未先 cancel → 补 cancel（防御） |
| search/search_page.dart:450 | P3 部分失败横幅只认 rooms/anchors 有结果：areas 目标下部分平台失败永不显示 → 条件补 `search.areas.isNotEmpty` |
| search/search_page.dart:74/487 | P3 关闭横幅按失败集合键记忆：同集合的新搜索永远沉默（横幅是唯一部分失败重试入口）→ `_submit`/`_openScope` 实际发起新查询时重置 `_dismissedFailures` |
| search/search_page.dart:911 | P3 scope 面板取消（点外部）也白写一次存储+无条件重发全平台搜索 → 深比较相等即跳过 save+search |
| search/search_page.dart:534 | P3 scope 句 `DsPressable` 缺 semanticLabel（同文件其余两处都有）→ 补 `scopeTitle` |
| search/search_page.dart:148 | P3 `_submit` 对防抖已解析的链接整段重走 resolve（每平台 12s 超时循环跑两遍）→ 防抖完成时本地捕获 `_resolvedLinkRoom`（防 web_search 页 _detectRoom 污染共享 linkTool），submit 直接开房 |
| areas/pages/area_rooms_page.dart | P3 房间页关注钮显示按镜像、操作按底层 store：镜像未 ready/error 时点「关注」实际静默取关 → 镜像未 ready IgnorePointer 等待 + toggle 失败 toast（新键 `areas.followFailed`） |
| areas/pages/areas_page.dart:458/689 | P3 两处 `AreaFollowButton` 缺 DsTooltip（组件文档要求页面侧包裹，rooms 页已包）→ 补齐 |
| areas/controllers/area_rooms_controller.dart:145/188 | P3 `'no area capability'` 裸英文直达错误面板/刷新条 → 页面层 `_areaFailureText` 按 `LiveSiteUnsupported` 映射句子（新键 `areas.areaNoCapability`，对齐 multiview paneFailureText 先例） |
| areas/controllers/area_rooms_controller.dart:125 | P3 `resize` 无任何调用死代码 → 删除 |
| areas/controllers/areas_controller.dart:42 | P3 零分区平台每次切回空转一轮 loading（刷新钮 spinner 闪帧）→ `_answered` 位：已应答过（含缓存命中/合法空目录）不再重跑，错误态保留切回即重试 |
| popular/popular_page.dart:63 | P3 initState post-frame 回调缺 `mounted` 守卫（同文件另两处都有）→ 补齐 |
| popular/popular_page.dart:173 | P3 头部刷新钮与卡片 hover 红心/✕ 缺 DsTooltip（hover-reveal 恰最需要）→ 三处补齐（❤/✕ 语义标签复用） |
| popular/room_card.dart:139 + room_card_menu.dart | P3 关注/取关/先关注再设标签三处 `unawaited` 写存储失败零反馈 → `_unfollow`/`_toggleFollow`/`_setTags` 补 catch+toast（新键 `favorites.followFailed`） |
| popular/popular_controller.dart:210 + popular_page.dart:172 | P3 桌面刷新成功后 pager 归 1 但滚动停在旧页深处（页码与画面不一致）→ `refreshFeed` 完成后 `jumpTo(0)`（对齐 pager/追页路径惯例） |
| popular/popular_page.dart:295/369/374 | P3 `'no discovery capability'` 裸英文直达空态描述 → `_feedFailureText` 映射（新键 `popular.feedNoCapability`） |
| popular/popular_page.dart:352/616 | P3 宽屏 `onLoadMore` 分支死代码（CardGrid paged:true 全部滚动路径短路，注释宣称的"滚轮翻页"不存在）→ 两处删死分支留 null + 注释纠正 |

### 核实后不改的代理发现（附理由）

- history_page `_watchClock` 非 `MM-DD`（如 `12月5日`）：与 B 站等成熟中文 App 观看历史的紧凑日期惯例一致，不改。
- 取关（卡片红心/菜单）无确认：可逆操作，成熟直播 App（B 站/抖音关注列表）均单击即取关，与本项目
  GitHub 镜像行删除的既定豁免口径一致，不改。
- web_search_page 两项极轻观察（build 内 `ref.read(sitesProvider)`、`onPageStarted` 不重置 `_currentUrl`）：
  代理未定级，收益低于风险，不改。
- areas_page 卡片/关注页关注路径写存储失败仍静默（仅房间页补了 toast）：显示均由镜像派生无「假心」风险，
  写失败为稀有 SQLite 异常，跨 3 处复制 toast 逻辑收益低，不改。

### 检查过、无需改动

favorites：follow_tags_pane（busy 窗/确认/stale 拒绝）、live_alert_background（逐条 post 有 catch、
worker next++ 同步段安全、合并以最新文件为准）、watch 文件写（临时名+rename 原子+_inTurn 串行）、
favorites_view/favorite_rules/favorites_inline_search；search：search_controller（generation+CancelToken
+stagnant 三重竞态防护完备）、search_capability、search_scope 防全排除、web_search_page 主体、
web_live_urls/web_search_urls、history_limit_dialog；areas：areas_top_bar_actions、AreasCatalogController
并发写入、`_stepCategory` 负索引环绕、RoomWalk 游标停滞终止、listenManual 生命周期、SafeArea 底距拼接；
popular：SearchController 控制器层竞态体系、openRoom 桌面窗口去重、`_setTags` context.mounted 双查、
RoomWalk/`_fill` 失败写回（以旧目录为底，正确）、room_card 布局无 overflow/无字号钉死。
公共交互组件顺带核查：follow_tag_picker/follow_tags_pane 编辑对话框（showAppDialog）、scope/filter 面板
（showAppPanel，内容层改动不涉容器）、PageLayoutScope.insetOf/isNarrow 使用与各页一致。

### 命令结果

- `dart run slang`：成功（0.33s，5 新键 + 1 键改值）
- `dart format`（live 目录 46 文件）：6 changed，其中 2 文件为既有格式漂移已还原
- `dart analyze lib`：**No issues found!**

### 补记（并行恢复轮收口，独立 commit）

主提交后复检其改动集发现并收口 4 处：area_rooms_page.dart:296 与 popular_page.dart:470 两处
`_failureText` 辅助函数插进了相邻类的文档注释中间（类注释被劈成两半、误挂到函数上）→
各注释归位到所属声明；search_scope.dart、web_search_page.dart 既有格式漂移按任务规程
`dart format` 归一（web 页为 SafeArea 整块缩进错位）；另通读主分片未覆盖的
history_page.dart（932 行）、history_limit_dialog、web_search_page、areas_top_bar_actions、
favorites_view/favorite_rules、search_scope——窄档 HeadVerb、底部 SafeArea、破坏性确认、
验证错误行内报错均在位，无需改动；`dart analyze lib` No issues found!。

未做运行时视觉验证，等用户构建后实测。通知文案（`{name}` 进开播通知）、收藏页刷新失败 toast、
内嵌搜索世代守卫、areas 跨分区世代守卫为可见行为变化，实测时优先核对。

---

## 轮次 A（第五循环）：music 源解析层全文首审 + UI 第五遍 — 2026-12-05

提交：本条所在 commit（16 dart 文件 + DEVIATIONS.md + 本记录）；`dart analyze apps/pure_live/lib`：
**No issues found!**（零残留）；本轮零 i18n 变更（tooltip 全部复用既有 semanticLabel 文案，未跑 slang）；
`dart format` 16 文件 3 changed。
审查方式：6 个并行只读代理——views 9 文件第五遍；widgets 15+顶层入口第五遍（顺手核 desen_ui 0.3.3
DsDialog/DsPanel 自带滚动、riverpod 3.4.3 listenManual 随卸载关闭）；pages 6 文件第五遍；
**sources 解析层首次全文通读**（chinese_s2t 2549 行 + lyric_decoders 1317 行、kg+kw、tx+mg+wy+wy_crypto+
两缓存，此前四轮只做过风险模式扫描）；主会话逐项核实全部报告后落笔。

### 修复（24 项；P1×2，P2×6，P3×16）

| 位置 | 问题 → 动作 |
|---|---|
| lyric_decoders.dart:1258/1262 | **P1** `_teaDecrypt` MX 公式分组移植错：`((C+D)^A)+B`，上游 lx-music-mobile mrc.js 为 `(C+D)^(A+B)`（XOR/加法不可交换）→ MRC 逐字歌词全量乱码静默失效 → 两处改回 `(C+D)^((A)+(B))` 分组 |
| lyric_decoders.dart:1066 | **P1** `_qrcIntervalMs` 把 2 位百分秒 `.45` 当 45ms（主歌词 `_qrcStamp` 为 3 位毫秒），差 405ms 超 100ms 对齐容差 → QQ 翻译行全部静默落选 → 小数段右补零到 3 位 + 从右按 60 进制累加（顺带修 mm 当 hh 的自洽怪值） |
| music_source_tx.dart:399 | **P2** `_recommendPage` 行守卫缺 `basic` 判空，缺字段推荐行抛 TypeError 整页广场报错 → 对齐 :369 补 `['basic'] is Map` 守卫 |
| music_source_cache.dart:73 | **P2** `resolveLyric` 裸吞异常返回 null 无日志（bilibili 源歌词失败零痕，违反 music_source_failure「每次静默留一行」约定）→ 补 `noteMusicSourceSilence('${inner.id} resolveLyric')` |
| music_local_view.dart:67 | **P2** `_selectRange` 用陈旧 `_anchor` 做 sublist，重扫描/删文件夹缩列表后点行抛 RangeError（tap 回调内未捕获）→ anchor 越界按新选处理 + end 钳到 `tracks.length-1` |
| music_eq_config.dart:423 | **P2** EQ reset 连带清空音效与自建节点，确认文案只承诺「频段与预放归零」→ 改 `copyWith(gains 全零, preampDb 0, presetId flat)` 保留 effects/nodes/analysis |
| music_settings_pane.dart:1316+player_page | **P2** 歌词偏移滑杆 ±2000 与微调钮无界累加不一致（推过滑杆量程后拇指钉死、拖动静默截值）→ `_nudgeOffset` 钳制 ±2000（滑杆与菜单预设同界） |
| music_actions.dart:172 | **P2** `_choosePlaylist` 用本地化串「新建歌单」作创建意图哨兵（真实同名歌单误判）且 `listName` 路径按 id find（名字≠id 静默失败）→ 私有 `_createPlaylistChoice` 哨兵对象 `identical` 判定 + listName 改按名解析 |
| music_playback_settings.dart:354 | **P3** reset 七连发逐项写盘（对齐 vod 播放设置既定修法）→ 单次 `StoragePrefs.setPrefs` 批量写 |
| music_source_tx.dart:360 | **P3** `_categoryPage` `playlist['data'] as Map?` 裸强转 → is 判断后转换 |
| music_source_mg.dart:470 | **P3** `musicNum/playNum` 用 `as num?` 与全文件字符串数字口径不符（TypeError 静默退化为名字=id 卡）→ `int.tryParse` 对齐 |
| music_source_kw.dart:426/951 | **P3** `_listDetail`/`catalogItems` 读 `scriptQualities()` 前无 `ensureLoaded`，冷启动音质钉死 128k → 两入口补 `await runtime.ensureLoaded()` |
| music_source_kw.dart:867/895 | **P3** `hotSearches`/`suggestions` 六源中唯一无捕获无日志（端点死亡零痕）→ 补 try-catch + `noteMusicSourceSilence` 对齐 kg/wy/tx/mg 口径 |
| chinese_s2t.dart | **P2+P3 表八条**：钟→鍾移植错位改鐘；删 呼→唿/畲→佘/凌→淩/噼→劈/嚯→謔/坂→阪/嵴→脊/碹→镟/鉅→钜 九条错映射（输出改 pass-through 或纠正）；疴→痾、碱→鹼 两条纠正 |
| chinese_s2t.dart:2546 | **P2** 无词组层多音字系统性转错（头发→頭發/干净→幹淨/皇后→皇後等）→ 新增 `kChineseS2TWordOverrides` 15 词组后置校正层（键=单字表错误输出形态，已繁歌词不命中） |
| lyric_decoders.dart:1328 | **P3** parseMrc 逐字标签缺负值钳制（同构 QRC/YRC 均有）→ 补 `<0 : start-startMs>` |
| tooltip×9 | settings_pane 源删除/设备删除/主机删除/偏移重置 + eq_center 预设删除/节点删除 + player_page 关闭/全屏/更多菜单，全部 DsButton.icon 补 DsTooltip（复用 semanticLabel 文案） |
| music_online_playlists_view.dart:594 | **P3** `_importInFlight` 裸 `info.id` 为键跨源可碰撞（切源导入静默吞）→ 键改 `$sourceId:${info.id}`（add/remove/finally 三处同步） |
| music_browse_widgets.dart:49 + lyric_quick_settings:75/86 | **P3** 返回钮与歌词字号 −/+ 两图标钮补 DsTooltip |

### 核实后否决/不改的代理发现（附理由）

- views 代理上「songlists 详情 `_selectRange` 同型收缩」：`MusicSongRow` selecting 模式尾槽仅复选框、
  行级动词不可达（music_widgets.dart:511-516），无已证触发路径，不报。
- widgets 代理：queue_panel field.dispose 紧跟 dialog future（现代 Flutter removeListener-after-dispose
  为 no-op）；eq_quick_sheet 开关位于 DsListRow MergeSemantics 内——均不改。
- pages 代理：滑杆改 ±60000 的替代修法否决——1200 divisions 丧失 100ms 微调手感，与「fine 100ms steps」
  既有设计注释矛盾，改钳制微调钮保三面对齐。

### 检查过、无需改动

- wy/wy_crypto/music_audio_cache/kg 五文件全读干净（`.first` 守卫/签名拼串/密钥块长/`as num` 数值端点
  逐一核实）；tx `zzcSign` substring 落点、mg 各 `first/texts/columns` 守卫、audio_cache `.part` 先写后改名
  与 abort 配对均无路径。
- views 九文件（songlists/online_playlists/library/discover/downloads/local/charts/playlist_card/mine）
  除上表两处外干净：async gap 纪律、骨架/失败/空态三态、网格间距走浏览设置、无裸色无硬编码文案。
- widgets 十七文件除上表外干净：now_playing_bar 宽度四档、spectrum 双订阅 dispose、tag_edit 五入口
  mounted 门、stage_panels postFrame 门、lyric_panel 代际防陈旧。
- pages 除上表外干净：eq_editor focus dispose+增益钳制、album/artist 双空态、九滑杆范围与写盘钳制
  逐一比对一致（歌词偏移一处例外已修）、全部 showAppConfirm await 后有守卫。

### 命令结果

- `dart run slang`：未执行（零 i18n 变更）
- `dart format`（16 个改动文件）：3 changed（格式化归一，无语义 diff）
- `dart analyze apps/pure_live/lib`：**No issues found!**

未做运行时视觉验证，等用户构建后实测。优先核对：咪咕 MRC/QQ QRC 翻译歌词是否恢复输出（两处 P1），
繁体模式歌词转换（钟/髮/乾/皇后等词组），EQ 重置不再清音效，微调钮推偏移不再顶死滑杆。

---

## 轮次 A（第四循环）：music 控制器层深查 + UI 第四遍 — 2026-12-05

提交：本条所在 commit（30 文件：25 dart + 2 i18n json + 3 生成 g.dart + DEVIATIONS.md + 本记录）；
`dart analyze apps/pure_live/lib`：**No issues found!**（零残留）；新 i18n 1 键（`music.eqNodeEnabled`，
zh/en 同步）后 `dart run slang` 成功（0.47s）；`dart format` music 目录 90 文件 1 changed。
审查方式：4 个并行只读代理（playback/settings/lyric 控制器 9 文件 4.2k 行；sync+playlists/tag_writer
7 文件 3.7k 行——**controller 子目录首次系统审计**，前三轮只查过顶层 4 文件；views+pages 14 文件 5.7k 行；
widgets+顶层+browse 21 文件 5k 行）+ 主会话自查 library/sources 层未分配文件与全部报告逐项核实。

### 修复（24 项，无 P0/P1；P2×6）

| 位置 | 问题 → 动作 |
|---|---|
| music_hotkeys.dart:178 | **P2** 单字符标点键（`-`/`=`/`[` 等）未映射时静默回退 `LogicalKeyboardKey.space`：绑定 `mod+alt+-` 实际注册成 Ctrl+Alt+Space、两个标点组合坍缩同一 activator 后者静默覆盖 → `_logicalKey` 改 nullable、`activator` 改 nullable、bindings 以 null-aware 元素跳过不可表达键（OS 侧走 LX 名串不受影响） |
| music_hotkeys.dart:438 | **P2** `musicHotkeyBindings` 在页面 build 内 `ref.read` 组装绑定表 → 改键后应用内加速器走旧绑定直到无关重建 → 改 `ref.watch` |
| music_playback.dart:1531/1581 | **P2 否决并记录**：代理提议把 `_dislikedSkips++`/`_erroredSkips++` 移到 `repeated` 判定后——经引擎源码核实（playAt 在 resolve 前同步发布新 index，过渡窗口仅 1-2 tick；单曲全不喜欢的队列靠 repeated tick 计数触发停机边界），该修法会让单曲死循环失去停机条件 → **维持现状**，不改 |
| music_sync.dart:189-194 | **P2** flush 的 try 只有 finally：`_readLists()`/`await _readDislikes()` 可抛（dislikeRules 未保存 StateError、dispose 后 ref.read），unawaited 调用即未处理 zone 异常 → 补 `on Object` + appLog warning（脏标记保留、下次调度重试） |
| music_tag_writer.dart:41 | **P2** 「删除封面」在无文本标签文件上静默无效：no-op 判据用合并结果全 null 而非请求变更集为空 → 判据改为 `tags.*` 四字段全 null 且 `tags.picture == null` 才早退（空 picture 列表=删除请求） |
| music_widgets.dart:389 | **P2** 歌曲行 `ref.watch(musicDislikesProvider.notifier).contains(track)` watch 的是 notifier 实例永不重建，⋮ 菜单「不喜欢」标签停留旧值 → 改 watch state（Set<String>）+ `musicTrackKey(track)` |
| music_hotkeys.dart:132 | P3 应用内加速器把 `mod` 永远绑成 Ctrl 而 `display` 在 macOS 标为 Command → `activator` 按平台分支：apple 用 `meta:`、其余用 `control:`（显示=实际=OS 注册） |
| music_hotkeys.dart:196-253 | P3 `MusicHotkeyConfig.read` 只捕 FormatException（store 异常穿透 boot）、`write` 无包裹（assign 全走 unawaited）→ read 改 `on Object`、write 包 try 吞并注释口径 |
| music_hotkeys.dart:319-324 | P3 `_bindGlobal` 在 `isSupported()` await 期间 dispose 后仍挂监听并写过期快照 → await 后补 `ref.mounted` 守卫并改读最新 state |
| music_hotkeys.dart:383 | P3 `runMusicHotkeyAction` 11 个动词裸 await 且全部 unawaited 触发（OS 热键/媒体键）→ 整体 try/on Object + appLog |
| music_playback.dart:676 | P3 引擎换绑时 `_sessionCommands` 被覆盖不取消旧订阅 → 重绑前 cancel |
| music_playback.dart:1145/1164/1311/1333 | P3 公共动词 await 后无守卫用 ref（setRate/removeAt/toggleDesktopLyric/setDesktopLyricVisible×2）→ 补 `ref.mounted` 守卫（bool 返回值保真） |
| music_playback.dart:1562 | P3 引擎错误 warning 日志在去重判定之前、错误态停留时每 tick 重复 → key/repeated 前置，日志只发新位置访问一次（计数语义未动） |
| music_playback.dart:1614 | P3 注释「restored paused」与 ：1690 autoplay/interrupted 无条件 `controller.play()` 矛盾（代码正确）→ 修正注释 |
| music_playback_settings.dart:329 | P3 音量 state 存 clamp 值、写盘写原始值（越界值下次 boot 读回）→ 写 clamp 后值 |
| music_open_api.dart:444-471 | P3 Gate/Port/Lan 三 provider 裸调 StoragePrefs（模块统一模式外）→ 改 `readMusicPrefBool/getInt`+`writeMusicPref*` 容错读写 |
| music_open_api.dart:195 | P3 SSE 订阅分支在 `_serve` try 外，`_playerStatus()` 抛即响应永不关 → 包 try + close |
| music_open_api.dart:430 | P3 歌词加载用引擎当前曲目、缓存键用快照：await 期间切歌则新歌词缓存进旧键 → 缓存前比对 `_readState().track` 一致才落缓存 |
| music_sync.dart:533 | P3 `_host` 按首个冒号切分：`[::1]:9527` 解析出 `'['` → 方括号剥离 + `_port` 改 lastIndexOf |
| music_sync_server.dart:932 | P3 build 的 `microtask(sync)` 无 disposed 守卫（对照 retry Timer 有 cancel）→ microtask 内判 `ref.mounted` |
| music_sync_server.dart:759 | P3 `_syncDislike` 未知模式静默 return 仍置 `dislikeReady=true`（未收敛客户端进广播名单）→ default 分支改 throw 走 failed 路径 |
| music_playlists.dart:538/600 | P3 导出路径硬编码 `'/'` 插值 → `p.join`；`:606` CSV 转义只在含逗号时加引号（含 `"`/换行字段行错位）→ 三字符任一即包裹 |
| views 层 4 项 | P2 广场详情 `_import` 无 in-flight 守卫（双击建两个关联歌单）→ 按 info.id 的 `_importInFlight` 集合；P2 charts `_collect` await 后重触 `ref.read`、songlists `_updateOnline` 同型 → 改用预捕获 controller/notifier；P3 duplicates「移除全部重复」无破坏性确认（选区批量删有）→ 复用 `showAppConfirm` 三键（>1 首才确认） |
| widgets/pages 6 项 | P3 歌词预览 `_ticker` 暂停时仍每帧空转（ticker 强制帧管线）→ `_togglePlaying` stop/start 且 restart 归零 `_lastTick`（否则 delta 恒负永久吞帧）；P3 歌词面板外层 `ref.read(duration)` 门：duration 0→有值不触发外层重建、进度条整曲消失 → 去门（内层 Consumer 自隐藏）；P3 歌曲行时长 Text 固定槽无缩放 → FittedBox+maxLines；P3 换源弹窗播放钮/窄条 ⋮ 钮/MusicToolAction 紧凑态 3 处 DsTooltip 补齐；P3 eq_center M/S 标签宽 16 无 FittedBox、_Hero 与 _EqNodeRow 两 DsSwitch 无 semanticLabel（新键 `eqNodeEnabled`） |
| music_source_bilibili.dart:155 | P3 空音频流 `streams.first` 抛裸 `Bad state: No element`（经 resolveWithToggle 拼进下载行错误串）→ 空表抛可读 `StateError('this video carries no audio stream')` |

### 核实后否决/不改的代理发现（附理由）

- `_dislikedSkips`/`_erroredSkips` 每 tick 计数（上表第 3 行，引擎行为核实后维持现状）。
- 公共动词统一 `_safeEngine` 包裹：改变错误传播语义（部分调用方 await 依赖异常），无运行时验证，不动。
- music_sync `copyWith` null 清除、key 认证无回退、RSA keygen 主 isolate、messages 死链、server 半开连接/回声、
  md5 跨端序列化、tag_writer 原地覆盖无临时文件、open API 无鉴权 —— 数据一致性/凭证流/网络调优/协议口径，
  **全部记入 DEVIATIONS.md（6 条）**，不自动修改。
- `music_player_page.dart:735` `' 100ms'` 等字面量菜单项：技术单位符号，非翻译文案，不改。

### 检查过、无需改动

library 层 8 文件全读（downloads 预留集/requestKey 去重/持久化防抖齐全、local 代次+指纹去重、dislikes 串行写+
规则双向同步、comments 代次守卫、library 序列化写队列、download_settings 钳制、online_playlists 能力门控、
swaps LRU）；sources 层 4 小文件 + bilibili 源 + kg/kw/mg/tx/wy 风险模式扫描（`as int` 强转 0 命中、
first/last 均有守卫、hotSearches 有 isEmpty 分支）；music_settings_store/ui_settings 干净；eq_center 对比键/
订阅释放/9 fx id 覆盖复核；queue_panel/spectrum/stage_panels/tag_edit/actions/browse_widgets/browse_links/
quality_pill/detail_hero/eq_quick_sheet/lyric_quick_settings/music_page/music.dart 新类别复扫干净；
browse/ 4 控制器（search 代次+停滞停翻页、swaps 解析失败回空、catalog 末次错误上抛）干净。

### 命令结果

- `dart run slang`：成功（0.47s，新键 music.eqNodeEnabled）
- `dart format`（music 目录 90 文件）：1 changed
- `dart analyze apps/pure_live/lib`：**No issues found!**

未做运行时视觉验证，等用户构建后实测。快捷键标点键修复、 dislikes 菜单刷新、歌词进度条出现时机、
广场导入防双击、duplicates 确认为可见变化，实测时优先核对。

---

## 轮次 D（第四循环） vod / huya 剩余页面巡检 — 2026-12-05

**范围**：lib/modules/vod/、lib/modules/huya/ 全部剩余文件（widgets 6 + pages 6 + huya 页面 2 + vod 控制器 5，约 6.5k 行；三大页面 vod_video/vod_season/huya_video_player 与 downloads/page/uploader 等已在上进程遗留批次复核入库，commit b7132da2c，26 项）。
**审查方式**：3 个并行只读代理逐文件审 + 主会话逐项对照 shared/desen_ui 源码核实后修改。

### 遗留批次入库（b7132da2c，26 项）
huya 队列无清晰度/换清晰度失效稳定码（VodFailure 常量取代裸串，FormatException 类前缀含匹配）、缺失文件重下载入口（common.downloadRedownload）、榜单空答案 boardsLoaded 防骨架常驻、replay 翻页失败续走 hasMore 保留+失败续页仅重问失败页、关注写盘失败回翻+toast、home 专区失败 toast（huya.listingFailed）+过滤无匹配空态区分（huya.filterNoMatch）+失败 feed stands down、两播放器键盘表上提统一锁定白名单（仅 escape）+横屏小窗接入、音量写盘防抖 500ms 静置值+dispose 补写+touched 门禁、滚轮音量走共享动词（解除静音+设置步长）、自动隐藏折叠打开 picker、换视频 suppressFloatOnExit 防旧视频浮窗闪现、mute await 后 dispose 竞态退役句柄、vod feed/pgc refresh 等待 in-flight 防慢尾吞刷新、comments refresh/setSort 退役 token 重开门、like/follow 写中 loading 闸门、下载文件名 rune 裁剪防孤立代理（errno 123）、pgc 下载分组按 epId 防同名剧合并、失败详情带原因、锁定时倒计时提示仍可见、集数分组钮 tooltip、uploader 首帧他人空间闪帧、cast 死按钮门禁、弹幕列表投影记忆化、自动前进同 bvid 防自播、rewind 解锁 finished、零秒进度不冲抵他 P 锚点、速度 hold 残留清理、related 窗口前进不回绕+失败日志、QR 轮询连败 5 次失败态+无码停轮、跳集解析失败 toast 不关弹窗（vod.jumpRangeInvalid）；新 i18n 9 键。

### 本轮修复（21 项，commit 1a982b371）
| 位置 | 问题 → 动作 |
|---|---|
| huya_material.dart | **P2** 频道条读取失败后整个会话无重试（open 早退挡死）→ videos 已有时 channels 空仍补问 stands（rank 页 boardsLoaded 同型）；stands 成功回写携带 loading/error（搜索与 stands 并发时 loading 标志被清可达）；_shelf 补 loading 闸防重试双发 |
| huya_material_page.dart | 搜索在飞时计数行闪「找到 0 个」→ loading 期间隐藏 |
| huya_uploader_page.dart | **P2** 主页 tab 空态与失败文案混用（videos 空+error 显示「暂无视频」）→ 补错误分支 HuyaLoadPanes+retry；首载裸 DsSpinner ×2 → SkeletonRows（模块自身「裸 spinner 读作卡死」约定） |
| vod_library.dart | **P2** season 进度删除无 tombstone，在播 5s checkpoint 会复活已删记录 → 补 _tombstones（history 同型 1 分钟窗）；updatedAt 损坏回退 DateTime.now() 使坏条目浮到列表顶 ×3 → 回退 epoch 沉底 |
| vod_app_login.dart | 登出三键顺序删、中途失败吞错致会话重启复活 → 逐键独立 try |
| vod_playback_settings.dart | reset() 7 次顺序写盘中途失败留半新半旧 → StoragePrefs.setPrefs 一次批量写 |
| vod_personal_page.dart | **P2** _removeSelected 成功路径 await 后无 mounted 守卫 → 补；摘要行首载闪「共 0 部」→ 首载中省略 count 段 |
| vod_search_page.dart | 深链 initState 同步 _run 违反模块首帧惯例 → postFrame；筛选条件说明行门槛 searched && filterable 放宽为 filterable（条件先行设置后可见，消解确认无反馈死入口） |
| vod_pgc_page.dart / vod_regions_page.dart | 切目录/分区不清 inline filter（旧词静默过滤新目录）→ _select 补 clear（feed 页惯例）；DsTabs 补 semanticLabel（pgcTitle/regions） |
| vod_search_page.dart | DsTabs 补 semanticLabel（t.vod.search） |
| vod_settings_pane.dart | 三个 DsSwitch 补 semanticLabel；退出登录/重置播放设置两确认流补 context.mounted 守卫 |
| vod_widgets.dart | VodStatPill 图标 16 → theme.sizes.iconSm（密度缩放）；评分徽标 Text 补 maxLines/ellipsis（对齐 RoomCoverChip） |
| vod_player_chrome.dart | 焦点环 borderRadius 4 → DsRadii.pill（与宿主 _SeekKeyboard 壳一致，双壳问题本体记 DEVIATIONS） |
| vod_toolbar.dart | 窄态刷新图标钮补 DsTooltip（宽态 ChromeIconButton 有 hover 词，两态不一致） |
| vod_media_source.dart | dash rank() 码率项 clamp(0,9999) 进位隔离 + 权重注释（未来高码率档防静默改选） |

### 核实后不修（附理由）
卡片 hover 阴影字面量 ×3（跨模块视觉调校，提共享常量需实测观感）、头像占位 'UP'（注释明示刻意角色标记，B 站黑话专名）、卡片信息区 padding 常量提取（跨模块零行为）、VodRailDoor RTL chevron（无 RTL 语言）、seek 条禁用态无轨道（边角，多被上层遮蔽）、'.pcdn.' 启发式（影响极低）、vodDashSourceOf 重复排序（微优化）、预览 hover 重复拉详情（代理自评非必改）。

### DEVIATIONS +2
seek 条双壳（Semantics/Focus 冗余+外层 excludeSemantics 吞内层语义+semanticLabel 死参数，涉共享 player_seek_layer 契约）；vod 收藏不订阅 store watch（跨窗口不同步，多窗口同步语义属产品决策，需先补 tombstone/合并语义）。

### 检查过、无需改动
vod_card_settings/vod_settings（零发现）、vod_card_preview_page（干净）、vod_picture_gestures（干净）、vod_preview（功能干净）、vod_uploader_page/huya 素材页布局层（A-I 全过）、regions/pgc 首帧判定与翻页守卫（已核实到位）、personal 页近期修复复核仍成立。

### 命令结果
- `dart run slang`：遗留批次执行成功（0.50s）；本轮无新键，未执行
- `dart format`（15 个本轮文件）：1 changed（vod_library.dart）
- `dart analyze lib`：**No issues found!**

未做运行时视觉验证，等用户构建后实测。uploader 主页 tab 错误分支、素材页计数行隐藏、搜索条件说明行常显为可见变化，实测时优先核对。

---

## 轮次 E（第四循环）：hongguo / bilimusic 四审 — 2026-12-05

提交：本条所在 commit（26 文件，+400/−120 约：18 dart + 2 i18n json + 3 slang 生成物 + DEVIATIONS + 本记录，
另含上轮 D 的台账补记一并入库）；`dart analyze lib`：**No issues found!**（零残留）；
新 i18n 4 键（zh/en 同步）后 `dart run slang` 成功（0.33s）；`dart format` 本轮 18 个 dart 文件 3 changed 后归零。
审查方式：3 个并行只读代理逐文件审（bilimusic 全模块约 9k 行；hongguo pages 约 8.8k 行；hongguo
widgets+controller 约 8.5k 行）+ 主会话逐项对照 media_core/live_vod/riverpod 源码核实后修改。
第四遍巡检，实际修复 18 项（2×P2、7×P2 群组内、9×P3）：

**hongguo（9 项）**

| 位置 | 问题 → 动作 |
|---|---|
| hongguo_series_preview `_resolve` | **P2** onDone 闭包经宿主 `ref.read` 拿 proxy：CoverPreviewPlayer 在自身 dispose 之后才调 onDone（resolve 完成前预览已离开路径），riverpod 3.3.2 对 disposed 元素的 ref.read 无条件抛 StateError → forget 不执行，解密代理 loopback 注册项泄漏（正是该文件注释声称要防的），debug 每次悬停中途移开必报错 → `_resolve` 开头捕获 proxy 实例，register/onDone 均用实例，闭包不再触 ref |
| hongguo_player_page `_startDownload` | **P2** 入队失败 toast description 直出 `result.error` 原始异常串（`FileSystemException: ...`）→ 走共享 `downloadFailureText`（与下载页行卡同源，import 已在位） |
| hongguo_player_page 详情首屏 | **P3** 裸 `DsSpinner(28)` → 复用页内 `_HeadSkeleton`（本页 2118 行 shelf 已用骨架，头部首屏反而裸 spinner） |
| hongguo_series_page 详情首屏 | **P3** 同型裸 spinner → SkeletonRows |
| hongguo_history `_removeSelected` | **P3** 批量删历史成功无反馈（单条删除有 toast、清空有 toast）→ 补 `historyRemove` toast |
| hongguo_downloads_page `_HongguoDownloadsPageState` | **P3** `missingAll` 对每个 done 行逐个 existsSync，运行中下载每 250ms tick 重扫（同文件 239 行 stranded 读已用指纹门控，两处自相矛盾）→ 同款指纹门控（done 行 id:filePath 指纹不变不重扫，State 新增 _missingFingerprint/_missingCache） |
| hongguo_library `_persist` | **P3** 每次变更全量重写 favorites/history/updates 三 key，播放期间 saveProgress 每 5s 白写两个未变 key → 改 named 参数按变更分写，7 个调用点各自声明只写触碰的 shelf |
| hongguo_comment_panel ×2 | **P3** 评论/剧评首屏裸 `Center(DsSpinner)` → SkeletonRows(rows:4, leading:32, trailing:false)（对齐模块骨架惯例） |
| hongguo_episode_shelf | **P3** foldaway `_rowRun = 72*scale` 与 `HongguoEpisodeList._rowExtent = 68*scale` 两套公式漂移：少集数时展开容器比内容多 n*4*scale+4px 空白 → 提文件级 `hongguoEpisodeRowExtentOf(context)` 单一来源（第三轮 kBiliSongRowHeight 同款修法），foldaway 高度公式 s8→s4 贴合列表自身底距 |

**bilimusic（9 项）**

| 位置 | 问题 → 动作 |
|---|---|
| bilimusic_playback `_openPart`/`_openUri` | **P2** 两处硬编码英文 VodFailure（'the source named no audio track…' / 'no audio'）经播放页 errorTitle 前缀直出 → 新键 `partNoAudioTrack`/`audioUrlMissing`（zh/en），controller 引入 translations 后 error 直接落句子；`_messageOf` 兜底 `'$error'` 保留（动态网络异常原文 + errorTitle 前缀 = vod D 轮「失败详情带原因」口径） |
| charts/discover(picks+search)/radio/songlists(索引+远端详情) 六处首屏 | **P3** 裸 `Center(DsSpinner)` → SkeletonRows(rows:6)（模块惯例；player related sheet 的暗叠层 spinner 保留——OnVideo 暗调无骨架先例，不新造组件） |
| bilimusic_player_page `_ensureRelated` | **P3** loading 中切歌的请求被 early-return 吞掉且不补发：related 面板短暂展示上一首列表，需再点 tab 才刷新 → early-return 记 `_relatedPending`，运行中的读落地后自动补发新 bvid；force 路径 `_relatedBvid != bvid` 分支同样补发 |
| bilimusic_radio_view `_syncSeed` | **P3** 有播放中/最近种子时「换一批」恒重拉同一 bvid 的 related（B 站 related 对同一 bvid 稳定，按钮等于空操作）→ 上一把列表里的下一个视频接棒做种子（_seedCursor 轮转，跳过在播），列表用尽才回退 feed 换页分支 |
| bilimusic_actions `biliDownloadSongsWithToast` | **P3** 全部已在队列时 `enqueueAll` 返回 0 仍弹 success「已加入下载队列」→ count==0 改中性 toast 新键 `downloadQueuedNone` |
| bilimusic_queue_panel reorder 分支 | **P3** `showPlayNext: i > currentOrderPos` 只给未播行，普通 ListView 分支给所有行，同一数据两套规则 → 统一 `true`（rowFor 内部 `&& !isCurrent` 已过滤在播行；已播行插队回听与网易云/B 站队列惯例一致） |
| bilimusic_actions `biliExpandVideoToSongs` | **P3** 秒级 detail 展开无 in-flight 去重，连点并发多请求 → 模块级 `_biliExpandsInFlight` map（bvid→共享 Future，whenComplete 移除），播放/下一首/相关面板全部调用点受益 |
| bilimusic_songlists `_loadBilibili` | **P3** 四子请求各自 catchError 吞错返回空，板块失败与真为空不可区分 → `partialFailed` 聚合旗标 + 新键 `biliPartialFailed` 失败条（danger 文案 + ghost retry）置顶索引区 |
| bilimusic_downloads_view 行卡 caption | **P3** failed 行直出 `task.error` 原始串 → `downloadFailureText` 句化（空回退 downloadStatusFailed；详情 sheet 保留原文供排查的既有口径不动） |

**核实后不修（附理由）**：bilimusic_playback `_messageOf` 兜底 `'$error'`（动态异常原文在 errorTitle 前缀下可读，D 轮口径）；
adapter 事件只处理 `PlayerAdapterCompleted`（media_core PlayerAdapterEvent 全变体核实：opened/playing/paused/stopped/
buffering/completed/position/duration/videoSize/volume——**无 error 变体**，内核失败走 open 的 try/catch，忽略其余事件正确）；
account_state 4 处 `error is HongguoLoginFailure ? error.message : '$error'` 改走 hongguoFailureText 的建议（核实后放弃：
hongguoFailureText 兜底同为 `'$error'` 且不识别 HongguoLoginFailure，现状写法更精确）；hongguo_widgets `_FavoriteHeartButton`
三处透明色字面量换 Colors.transparent（撤回：文件无 material import，`const Color(0x00000000)` 已是 const 语境唯一选择）；
_hongguoFileMissing 已有「One stat per row build, never a folder scan」注释但缺跨 tick 门控（本轮补门控即此条的落实）。

**检查过、无需改动**（代理清单要点）：bilimusic settings_pane/song_row/library/eq/settings 控制器、player 顶栏 560 阈值
宽度核算、全部 async-gap mounted 守卫、队列边界与 ETA 除零守卫、三控制器 timer/订阅清理；hongguo card_menu/card_preview/
phone_sign_in/danmaku_layer/comfort/covers/card_settings/settings/decoder、downloads 控制器代次与 json 读回、feeds/social/
danmaku 代次守卫（三审已修复核在位）、official 对外失败串全为成句中文、player_page 4249 行换集/恢复/睡眠/降级链路、
downloads 页确认流与守卫、settings_pane 设备重置（已知 DEVIATION 不重复）。

**新 DEVIATIONS 3 条**：① music/bilimusic 视图错误态 description 直出原始串（跨模块句化口径，music 同款不在单模块轮改）；
② bilimusic 搜索 tab 切走重建丢结果（全 app switch(_view) 同构口径）；③ hongguo 账户 tile 云端空回退本机计数
（行为口径待实测）。上轮 D 的台账补记（1a982b371 文字版漏 add）随本条一并入库。

命令结果：
- `dart run slang`：成功（0.33s，新键 partNoAudioTrack/audioUrlMissing/downloadQueuedNone/biliPartialFailed 四枚，zh/en）
- `dart format`（本轮 18 dart 文件）：3 changed → 归零复核 0 changed
- `dart analyze lib`：**No issues found!**

未做运行时视觉验证，等用户构建后实测。优先核对：悬停预览移开不再报错且代理注册项收敛、播放失败文案为中文句子、
六视图首屏骨架、related 换歌即补发、电台换一批真换内容、下载页多车道滚动不再逐 tick 扫盘、歌单页部分失败条。

---

## 轮次 F（第四循环）：layouts / settings / 公共组件 四审 — 2026-12-05

审查方式：4 个并行只读代理逐文件审（lib/layouts 约 2.6k 行；lib/shared/widgets+paging 约 4.2k 行；
settings pages+surface 约 7.5k 行；settings panes/danmaku/playback/browse/general+dialogs 约 9.3k 行）
+ 主会话逐项对照源码核实后修改（含 desen_ui DsDialog 滚动契约、OnVideoColors 令牌等值性核对）。
第四遍巡检，实际修复 20 项（1×P1、5×P2、14×P3/批组）：

**P1（1）**

| 位置 | 问题 → 动作 |
|---|---|
| wallpaper_preview_page `_advance` | **P1** 随机图源「下一张」失效/跳错：游标读 `_index`，而随机模式游标在 `_shotIndex`、`_index` 恒 0 → 从第 3 张按下一张跳回第 1 张且之后无反应（对照：上一张按钮已用 `_stripIndex`）→ 改读 `_stripIndex` 并注释游标归属 |

**P2（5）**

| 位置 | 问题 → 动作 |
|---|---|
| room_live_preview `_resolveLines` | **P2** 中继泄漏：`startLiveIngest` await 期间 dispose 跑完（`_ingest` 已被 teardown 清空）后无条件回赋 `_ingest = ingest`，该解密中继（socket/代理路由）永不 close → 赋值前 mounted 门，stale 即 `ingest.close()` |
| scroll_edge_controls `_jump` | **P2** 页面被替换的当帧按钮仍可点：直接触碰 `_tracked.$2`，违反本文件自身「dead position 对任何触碰都 assert、以 owner element 为证人」契约（`_detach`/`dispose` 都有 `$1.mounted` 门，唯独用户可触发的 `_jump` 没有）→ 同款证人门 |
| choice_dialog `_DialogChoiceField._open` | **P2** `await showChoiceDialog` 后 `onChanged` 直调，无 mounted 守卫；下层页面被程序化 pop（登出清栈等）时回调打进已卸载元素 → `context.mounted` 门 |
| tv_input_field | **P2** 双缺陷：① State 自建 `TextEditingController`（caller 传 null 时）从不 dispose；② `_stopEditing` 固定还焦 `_displayNode`，而 caller 传入 `focusNode` 时该节点不挂树、`requestFocus` 静默无效（iptv 搜索框等三处在用）→ 按所有权释放 + `(widget.focusNode ?? _displayNode)` |
| font_manager_page `_use` | **P2** Google 字体「使用」失败留半态：先写 fontFamily 再 `await loadGoogleFont`，拉取失败只弹 toast 不回滚——主题穿着未加载字体、行上显示「使用中」→ 失败分支回滚 previous family（回滚路径自带补载旧字体）再 toast |

**P3（14）**

| 位置 | 问题 → 动作 |
|---|---|
| download_details 面板 | **P3** 高度 `.clamp(360, 640)` 矮视口（横屏手机/矮桌面窗）被强抬下限 → 加面板头超出 sheet 份额且 `scrollable:false` 无兜底 overflow → 下限 360→240（内容本身 ListView，240 可读） |
| download_task_card 行菜单 | **P3** 非丢失且 openFile/openFolder/deleteFile 皆 null（下载中任务常态）时相邻双 `DsMenuDivider` → 分区块尾分隔符条件化 |
| music_stage_artwork | **P3** 黑胶/封面切换纯 `GestureDetector` 无语义，读屏用户无法触达切换 → `Semantics(button)` + 新键 `common.stageStyleToggle`（zh/en） |
| prefer_platform_dialog | **P3** 平台目录列表无滚动约束（本文件注释自述「目录够长到需要过滤器」，同级 config_preview/live_alert_tags 均有 `ConstrainedBox(maxHeight)` 先例）→ maxHeight 400 + 滚动 |
| settings_widgets `SettingsChoiceRow._open` | **P3** 同 choice_dialog 同款 await 后直调 `onChanged`（调用方闭包捕获面板 ref）→ `context.mounted` 门 |
| sidebar_resizer | **P3** 键盘可聚焦（Tab+方向键调宽）但视觉态 `active` 只含 hover/drag，键盘聚焦零指示 → `hasFocus` 入视觉态 + focus 监听触发重建 |
| app_shell `_clearInlineSearches` | **P3** 只清 popular/areas/favorites 三槽，而 pageInlineSearch 另向 vod/huya/hongguo 12 个 filter 槽与 6 个 handoff 槽投词，切页/切模块后词留存（与同函数上方「leaving the page drops its word」注释承诺相悖）→ 12 filter 槽 `clear()` + 6 handoff 槽 `take()` 全量清 |
| background_panes 色板分页 | **P3** 窗口变宽 pageSize 增大后 `_solidPage/_gradientPage` 可越界，`_slice` 返回空页且 pager 消失（整板空白无提示）→ build 内按新页数 clamp |
| background_panes 库面板 | **P3** 缓冲已全载（`!_hasMore`）且窗口变高页起点越界时，空 slice 误显「库为空」DsEmptyState（库里有内容）→ 越界且无续载可能时回退末页 |
| semanticFormatter ×9 | **P3** playback_panes volume/controlsAutoHide/windowsPipMinWidth/MinHeight、theme_pane textScale、background_panes scrimOpacity/blurSigma、wallpaper_preview 蒙层/模糊——读屏默认读「范围百分比」与行内 px/s/%/「常显」两套数值对不上（desen_ui 无 formatter 即 percent）→ 按 detail 同款格式补 formatter；danmaku_panes 四滑杆系代理误报（已有 formatter，核实不动） |
| asmrSleepDurationLabel/_intervalLabel | **P3** `'min'`/`'h'` 单位串绕过 Slang → 新键 `common.durationMin/durationHour`（zh/en），helper 带 Translations 参数；9 处调用点随迁（asmr 弹窗/playback 行/general 三处 + huya/iptv/archive/vod 四播放器 + room 面板/更多菜单） |
| wallpaper_download_manager toast | **P3** `showDownloadHandoverToast` 的 `onAction` 捕获调用方页面 context，toast 根层悬浮长于页面，pop 后点「查看」对死 element `Navigator.of` 抛错 → `context.mounted` 门 |
| OnVideo 字面量 → 令牌 ×12 | **P3** wallpaper_preview（ground/dimLight/foreground/lightMuted）、wallpaper_download_manager（InkOnColor.darkMuted/foreground/inkMuted）、settings_preview（chipFill/inkMuted/dimLight/foreground/edge/ground）——逐一核对与 OnVideoColors/InkOnColor 等值，零视觉差；settings_preview chip 底 `0x8A000000` 无精确令牌（coverMark 0x8C000000 不等值）保留字面量 |
| wallpaper_preview `_FailureView`/toast | 核实不动：失败标题已本地化（fetchFailed/unsupported/importFailed），原始串只作 muted detail 行——与 D 轮「失败详情带原因」既定口径同型，不重复记 DEVIATION |

**并行执行器对账**：本轮 `asmrSleepDurationLabel` 签名迁移入库过程中，并行执行器（同任务会话，活动时间与三文件 mtime 吻合）按分析器补齐 room_panel（`sheetContext.t`，非 State 上下文正确解）/room_more_menu/vod_video_page 三处调用点——属签名迁移必要组成，本 commit 一并收编。

**检查过、无需改动**：layouts 全部（app_layout 守卫链/app_switcher/tv 五件/page_head_actions 溢出契约/title_bar 窄窗降级；app_switcher 品牌渐变与 liquid_glass 玻璃光效系物理色豁免）；shared/widgets 其余 22 文件（cover_preview_player epoch 三段式/scroll_edge_controls 生命周期其余/app_panel 契约/paging 三组件 in-flight 守卫无回归）；settings pages/surface 其余（wallpaper_video_player teardown/settings_search 缓存失效/settings_page switch 全覆盖）；settings panes 其余（providers 全键 clamp/reset 批量一次性写/danmaku 预览 Timer 双 dispose/general RefreshPane 区间并集）；i18n 卫生（F 范围 `Text('中文…')` 字面量为零）。

**命令结果**：
- `dart run slang`：成功 ×2（common 新键 stageStyleToggle/durationMin/durationHour，zh/en 同步；生成物 3 文件）
- `dart format`：30 个改动 dart 文件 0 changed（编辑即按格式写入）
- `dart analyze lib`：**No issues found!**（零残留）
- 未做运行时视觉验证，等用户构建后实测。优先核对：随机壁纸「下一张」连续步进、悬停预览移开不再泄漏中继、TV iptv 搜索框编辑退出后焦点回落、下载中任务行菜单无双分隔线、各滑杆读屏播 px/s/%、窗口缩放后色板/库面板不空白。

---

## 轮次 F（第四循环）补记：settings / 共享组件增量三修 — 2026-12-05

上条 F 主 commit（830771401）入库期间，另一执行器以 3 个只读代理复核其代理清单外与清单内文件
（layouts 14 文件、settings 51 文件、shared/widgets 22 文件），发现 3 项（P2 ×2、P3 ×1），均已修复：

| 位置 | 问题 → 动作 |
|---|---|
| browse_sites_panes Twitch 语言行 | **P2** `await showTwitchLanguagesDialog` 后经 widget ref 直读 notifier 与 state：pane 被换出/卸载时 Riverpod 3 对 disposed ref 无条件抛错（同文件 `pickPreferred` 已是 notifier await 前捕获先例，此行是同文件唯一漏网；player_kernel_pane 注释明示该契约）→ notifier 与初值均在 await 前捕获 |
| github_mirror_pane `_addMirror` | **P2** `await showAppDialog` 后 `ref.read(...notifier).addMirror(...)` 先于 mounted 判执行（防护在下一行才做，顺序颠倒，弹窗期间 section 卸载即抛）→ notifier await 前捕获（data_cache_panes `context.mounted` 门禁同口径） |
| download_workspace 头部宽分支 | **P3** `if (!compact) overflow` 无条件渲染菜单锚点，队列空闲时它是 `onPressed: null` 的置灰死按钮——违反本文件 33-36 行自身契约「A verb the queue cannot answer for right now is left out rather than greyed」（窄分支已按 `live.isNotEmpty` 遵守，同一组件两分支两套交互）→ 宽分支同款 `live.isNotEmpty` 门 |

**检查过、无需改动**：layouts 14 文件（page_head_actions 溢出契约/title_bar 窄窗分档/app_layout 空菜单兜底在
nav_visibility_providers/tv_grow_on_focus·tv_page_shell dispose 链/tv_dialog 解锁定时器 cancel 语义/
page_inline_search controller dispose）；settings 其余 51 文件（六 dialogs 滚动约束在位/config_preview copy 后
context.mounted/data_cache 每处 await 后 mounted 门/auto_shutdown·refresh_rate·window_size_row·settings_order_list
守卫链/danmaku_panes reset mounted 门+11 项全覆盖/clipboard_rooms ProviderContainer 捕获规避/纯 Dart provider 无
UI 面）；shared/widgets 其余 21 文件（ModulePageHead/PageHeader/SectionHeader Expanded+ellipsis 溢出契约/
DsDialog·DsPanel 滚动约束经 pub 缓存源码核实/cover_preview_dwell·player epoch 与 dispose 链/pull_to_refresh/
skeletons/inline_filter_bar 走 insetOf）。

**命令结果**：
- `dart run slang`：未执行（本轮无 i18n 变更）
- `dart format`：3 个改动 dart 文件 0 changed
- `dart analyze lib`：**No issues found!**
- 未做运行时视觉验证，等用户构建后实测。

---

## 轮次 G（第四循环）：复检收口 — 2026-12-05

提交：本条所在 commit（11 文件：9 dart 补修 + DEVIATIONS.md + 本记录；无 i18n 变更）。
审查方式：6 个并行只读代理按轮次切片逐项核对第四循环 A–F 六轮修复（每代理认领一个 commit 组，
对照现行代码逐项给「在位/缺失 + 回归风险」），主会话对全部报告逐项核实后实施补修。

### A–F 复检结果：全部在位

- **A（music，04776e280）**：37 处代码级修复全部在位（hotkeys 两处、sync flush 兜底、tag_writer 判据、
  dislikes watch、否决 skip 计数迁移、sessionCommands 换绑、音量 clamp、eq M/S 缩放 + eqNodeEnabled、
  时长 FittedBox、bilibili 空流错误等），i18n 键双语齐；4 个低危残留见下两节。
- **B（live，9c70bdac7 + b4d3ad81b）**：30 项全部在位（三 P1 守卫、世代/epoch 守卫链、6 新键双语齐）；
  2 个窄路径残留见下。
- **C（live/iptv，ff61180da + 56894b557）**：33 项全部在位；1 项真实回归见下。
- **D（vod/huya，b7132da2c + 1a982b371 + 8944f25da）**：83 处全部在位，无被后续轮次回退；1 个体验
  残留见下。
- **E（hongguo/bilimusic，c1ce6e8ce）**：17 项代码修复全部在位，4 新键三处齐全（json/生成物/字符串表）；
  1 处文档破损见下。
- **F（layouts/settings/共享，830771401 + b4a3ad104）**：23 项全部在位，无缺失；台账计数差 1 处
  （asmrSleepDurationLabel 实为 11 调用点非 9，代码无遗漏）。

### 复检发现并补修（9 项）

| 位置 | 问题 → 动作 |
|---|---|
| room_page.dart shortcutAction | **P2（C 轮引入回归）** 锁定白名单判定在 build 建 keys 映射时求值（注释声称 dispatch 时），页面不监听锁翻转 → CallbackShortcuts 持旧闭包：锁后快捷键仍生效、解锁后快捷键暂死直到下次无关重建 → 先解析原动词（leave/help 直接返回），其余包 dispatch 时 `_controlsLock.value` 门的闭包 |
| vod_video_page.dart 回拖三态复位 | **P3（D 轮残留）** 完播回拖复位 `_finished` 三态但未取消已武装的切集倒计时，倒计时到点仍 `_openPart(next)` 覆盖回拖（横幅有取消钮可自救，体验残留）→ 复位分支补 `_cancelCountdown()`（season 页同型场景 drain 内已取消无此问题） |
| follow_tags.dart remove | **P3（B 轮窄路径）** `_write()` 抛出时 stripTag 被跳过，孤儿 tagId 留在 follows 内存快照，之后任一次成功 setTags 会把死 id 写回磁盘 → stripTag 移入 finally（写失败仍清理内存，错误继续传播） |
| follow_repository.dart AsyncError 分支 | **P3（B 轮订阅卫生同文件残留）** 旧订阅仅置 null 未 cancel（history_repository 同分支已 cancel，不对称）→ 对齐补 cancel |
| music_sync_client.dart `_port` | **P3（A 轮残留）** `_host` 已括号感知而 `_port` 未配套：`[::1]`（无端口）的 lastIndexOf 把括号内冒号当分隔符，tryParse("1") → 端口 1 → 括号形态改走 `]` 后端口解析，无端口/解析失败落默认 |
| multiview_playback.dart `_sync` | **P4（C 轮理论边缘）** build 末 Timer.run(_sync) 回调只挡 `!_active` 不挡已 dispose：同轮 invalidate+dispose 时 ref.read 抛 → 头部补 `ref.mounted` 门 |
| iptv_controller.dart toggleFavorite | **P4（口径不一）** 吞错无日志，epg/sources 同类容错均带 appLog → 补 `iptv.library` error 日志（行为不变） |
| music_playlists.dart `_csvEscape` | **P4（A 轮微瑕）** 转义触发条件含 `\n` 不含 `\r`，仅含 CR 的字段在严格解析器下仍串列 → 补 `\r`，doc 措辞改 line break |
| hongguo_episode_shelf.dart | **P3 文档破损（E 轮注释劈半）** `hongguoEpisodeRowExtentOf` 插在 `HongguoEpisodeList` 类 doc 句中把注释劈成两半 → 函数（含自身 doc）移到类 doc 之前，类 doc 还原连续块 |

### 核实后不改（附理由）

- music_widgets.dart:392 dislikes 视觉态不含远端规则（A 轮以重建正确性换规则匹配的取舍）→ 录入
  DEVIATIONS.md（根治需把规则并入 provider 响应式 state，数据层重构待人工决策）。
- bilimusic_player_page `_ensureRelated` stale 分支不复位 `_relatedLoading`（防御分支死锁隐患）：
  `_relatedBvid` 仅在本方法非 loading 时改写、调用点无并发路径，分支当前不可达；修之需把单飞假设
  改多飞语义，维持现状备查。
- music_playback.dart skipOnError=false 分支错误日志去重不成立（旧行为即如此，A 轮只修了 on 路径，
  注释「once per position visit」对该分支不成立）；popular_page 桌面刷新失败仍回顶（B 轮既定取舍）；
  huya home channelId 批次匹配与 vod `_EpisodesSection._groupOf` 归组 0 维持上轮台账口径。

### DEVIATIONS 复核（1 新增，1 注记，其余保留）

- 新增 1 条：music 歌曲行「不喜欢」视觉态不反映 LX 远端规则（见上）。
- 「sync 失败文案硬编码中文」复核后保留（三文件错误流重构，无运行时验证手段）；其余在案条目
  维持原状，无新增可安全补修项。

### 台账维护

AI_INSPECTION_LOG.md 压缩重排：第三循环 A–G 七轮全文压入摘要表；第四循环 A–F 十节按轮次序重排
（原双执行器交错追加致 D/C/B/A 与 D剩余/E/F 分居文件两处）；头部说明同步更新。

### 命令结果

- `dart run slang`：未执行（本轮无 i18n 变更）
- `dart format`（本轮 9 个 dart 文件）：1 changed（music_playlists.dart 多行条件归一），其余 0 changed
- `dart analyze lib`：**No issues found!**

未做运行时视觉验证，等用户构建后实测。本轮可见行为变化仅两处：房间页画面锁定后页面级快捷键立即
失效/解锁后立即恢复（原实现需等一次无关重建）、vod 完播回拖后自动连播倒计时随回拖取消。

---

## 第三循环摘要（A–G） — 2026-12-05

| 轮次 | 范围 | 修复 | 提交 | 要点 |
|---|---|---|---|---|
| A | music 复检 | 15 项 | 6df41df7b | 广场翻页失败 lastFailed+失败横幅、_import/_addLocalSongs 异常兜底+toast、歌单内搜索 (tracks,query) 记忆化、charts 头部 45% 折叠、discover/local extent 随字号、EQ 气泡与 4 处钉宽读数 FittedBox、歌曲行三钮/最近清空/歌词预览 DsTooltip、searchTypeGroup/songlistTabGroup 组语义键；新 i18n 2 键 |
| B | live 五子模块复检 | 6 项 | 1ac0e7029 | history _refreshAll on Object+danger toast、popular 内嵌搜索失败页号早退+重试复位第 1 页、搜索历史区块 45% 封顶滚动、popular/areas 写侧 _persist 兜底、WebView2 下载分支失败 toast、follow_repository stripTag contains 复查防取关被快照回写 |
| C | multiview/recorder/room+iptv 复检 | 28 项 | c36dcdd20 | room _with error 透传+六成功点 clearError、multiview assign 移动语义、recorder _editQuality 重读当前行、deferDeactivate 可取消、iptv 三 tab 底距接 MediaQuery、锁定态垂直拖动门禁、autoLowQuality 入状态+toolbar watch、表情面板双层 Flexible、发送 _sending 守卫、留言板失败条、paneFailureText 归一；新 i18n 7 键 |
| D | vod+huya 复检 | 14 项 | c7b627c60 | 两 UP 主页 RouteAware didPopNext 重 open 自己（huya 兼恢复 replay tab）、downloadFailureText 四接入点、6 处 VodFailure.message 入库、exchangeFailed toast、_starting 守卫、保活 dispose 释放、近结尾续播归零；新 i18n 5 键 |
| E | hongguo+bilimusic 复检 | 20 项 | 63aa56d5c、cdaca32eb(校订) | QR 轮询 done 只停轮不 pop、弹幕/评论/剧评/相关 generation 守卫四兄弟、评论面板 RouteAware、feeds 首屏失败写空集/追页失败保留、shuffle 骑现成置换表、removeAt 删当前行真切歌、renditionNone/favoritesRemoveDesc/downloadEta 三键、_searchGen/_picksGen 代次守卫、kBiliSongRowHeight=56 单源、fromJson 读回 error；新 i18n 2 键 |
| F | layouts+settings+公共件 复检 | 13 项 | 9ce0e3d06 | 弹幕字距滑杆 semanticFormatter 读屏旧值、恢复默认漏 hold/mini 两开关、module_playback 写盘兜底、player_kernel/room_card confirm 后 ref 失效守卫、代理端口越界行内报错（proxyPortInvalid）、AboutPane 问一次、showAppConfirm 默认文案走 Slang、PagedCardList/CardList in-flight 守卫（后者转 StatefulWidget）、RoomCoverChip 默认单行省略、删 settings 孤儿 i18n 键 13 枚；DEVIATIONS +2 |
| G | 复检收口 | 1 项 | 4c199cb98 | bilimusic_discover _lookupBvid 错误路径补 _searchGen 代次守卫（E 轮引入回归补修）；A–F 59 项修复逐项核对全部在位；DEVIATIONS 复核关闭 1 条（红果 build 扫盘维持现状）；第三循环 A–G 压缩入摘要表 |

---

## 第二循环摘要（A–G） — 2026-12-04

| 轮次 | 范围 | 修复 | 提交 | 要点 |
|---|---|---|---|---|
| A | music 复检（17k 行） | 20 项 | 4643d8c3f、8eff0d361(记录) | EQ 预设「自定义」死选项与 flat 死分支、preamp 常量化、**musicFileNameOf Windows 反斜杠 bug**、held 泄漏、sleepChip 弹性、discover 卡高/extent 随字号、四列表底距+gutter 对齐、批量移除确认、`selectionInvert` 更名 `selectionClear`（zh 文案谎报）、图标 tooltip 补齐；新 i18n 4 键 |
| B | live 五子模块复检（11.4k 行） | 15 项 | ab9e1a9a8、31e940e4a(记录) | 三组 onLoadMore 守卫、标签选择器 watch 越界+连点竞态+写失败反馈、删标签假成功 toast、搜索失败态标题（新键）、picker 平台过滤对齐、观众口径入排序缓存键、顿号 locale 分支；新 i18n 1 键 |
| C | multiview/recorder/room+iptv 复检（49k 行） | 31 项 | 4a26e068b | **recorder 默认过滤器恒空与租约预取永不命中两个 P1 逻辑 bug**、iptv 画高 clamp 崩溃守卫与死代码 214 行清理、统计浮层避让聊天列、悬浮窗外部暂停不显 chrome、iptv 删源失败静默、字号钉死/minHeight/extent 随字号一批、观众口径统一、发送键空文本禁用；新 i18n 2 键；DEVIATIONS +2 |
| D | vod+huya 复检（27k 行） | 21 项 | da6c5548d、76fe47f16(记录) | **huya 详情页假失败告警 P1**、replay 翻页 loading 恒缺守卫失效、历史/收藏单删与清空跳点确认补齐、手势条底距 14 处、封面角标字号钉死、QR 取码失败态、动态空态文案；新 i18n 5 键 |
| E | hongguo+bilimusic 复检 | 34+31 项 | a2fe64fc8、76f015fb5、d22dd7f54(台账校订)、547f9e3de(DEVIATIONS补录) | **红果 openEpisode mounted 守卫 P1、bilimusic 搜索 handoff 静默丢失 P1**、弹幕暂停停泵+续飞重构、transport 订阅串台守卫、failed 优先（暂停不吞错误）、shuffle 游标失步、未准时长续播归零、每帧 N 次磁盘 stat 收敛、charts 空态、搜索追页失败重试、行高常量 `kBiliSongRowHeight`、死代码清理；新 i18n 7 键；DEVIATIONS 补录 downloadWriteLyric 死设置 |
| F | layouts+settings+公共件 复检（settings 22.1k + layouts/shared 8.2k 行） | 6 项 | 9f675cb0a、4cfdfdcc7(记录) | 背景清除与存储目录批量重置补确认（destructive）、弹幕预览条旁注专用键 `danmakuPreviewSample`、快捷键 tooltip 统一 `Ctrl+K`/`Ctrl+N` 与侧栏钮 mac `⌘B`、`ShellLayoutFacts.sidebarWidth` 零下限钳制、TvInputField 多行分支补 focusNode 转发；新 i18n 2 键 |
| G | 复检收口（A–F 抽查 + DEVIATIONS 复核） | 1 项 | 30ec0e374 | DEVIATIONS E-3 补修：bilimusic 下载缺失表按 done 集合指纹跨 build 缓存（`_missingFingerprint`/`_missingCache`）、「重新检查」按钮接为缓存失效条件兑现真实重查磁盘；A–F 修复抽查全部在位；台账压缩 A–E 为摘要表 |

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

## 轮次 C（第五循环）：multiview / recorder / room / iptv 第五遍 — 2026-12-05

审查方式：8 个并行只读代理分片通读 iptv(播放页/页面控制器/导入面板共 ~12.6k 行)、recorder
(页面+引擎+数据 ~9.5k 行)、room(控制器页面层+表面聊天层 ~12.8k 行)、multiview 全部 ~5.5k 行；
主会话另通读 live/shield 全目录 + room/identity ~2.4k 行（shield 近几轮未深查），并程序化核对
本轮 947 个 i18n 键引用（0 孤儿）与硬编码颜色分布。主会话逐项核实全部报告后实施，其中 3 项
核实为误报（见下）。

### 修复（P1×1、P2×11、P3×30，共 31 文件）

**iptv 导入流（flow/page/panes/panels）**

| 位置 | 问题 → 动作 |
|---|---|
| iptv_import_flow.dart `commit` | **P2** 无重入守卫：writing 步按钮隐藏靠下一帧 rebuild，同帧第二击再入与首笔竞争（第二笔被 `state.importing` 挡成 failed，先闪「导入失败」再跳 done）→ 开头 `step == writing` 早退；guide 早退可把 flow 永久卡 writing（页脚消失、预览区永远转圈）→ 有效性校验前置，无 playlist 非 guide 提交回 preview |
| iptv_import_flow.dart `backToSource` | P3 done 步「再导入一个」保留刚入库的名字，每次新导入必然撞名 → `keepName` 参数，done 场景清空（preview 步「换源」保留输入的原设计不变） |
| iptv_import_flow.dart `checkXtream` | P3 UI 用异常文本 `contains('rejected')` 反解定红/黄 → state 增 `accountRejected` 标志，判据集中 flow 一处并注释依赖包措辞，pane 只读标志 |
| iptv_import_page.dart `_lastFile` | **P2** 已选文件全量字节驻留页面整个生命周期（TV 低内存设备上百 MB m3u）→ 只存 name+path，切 guide 时按 path 重读，失败退化为同款失败 toast |
| iptv_import_preview_pane.dart | P3 `fontFamily: 'monospace'` Windows 无此家族静默回退 → `theme.typography.monoFamily` |
| iptv_panels.dart | P3 频道行右键菜单 semanticLabel 恒 guideTitle（无节目单入口的行读作「节目单」）→ 按 `onOpenGuide != null` 二选一行名；`IptvOnAirEqualizer` 纯装饰动画无可聚焦语义 → `ExcludeSemantics` |

**iptv 页面/控制器**

| 位置 | 问题 → 动作 |
|---|---|
| iptv_epg_controller.dart `commitPreview` | **P2** `readyIptvImporter` 可等 15 秒，await 后裸读 `state`（dispose 即 StateError）→ `!ref.mounted` 前置 |
| iptv_epg_controller.dart `syncSource`/`_afterImport` | **P2** finally 后 `ref.read` 记账未守卫（dispose 即抛，verdict 日志丢失）→ mounted 早退；`_afterImport` 开头补同款 |
| iptv_sources_controller.dart `syncPlaylist`/`commitPreview`/`syncAll` | **P2** 三处 await 后裸用 ref/state（catch 内二次 read 可再抛）→ 各 await 后 mounted 门；catch 记账移入 mounted 判；syncAll 的 epg notifier read 补即时守卫 |
| iptv_controller.dart `_mirror` | P3 库事件在 dispose 与订阅 cancel 之间触达裸读 state → 补 `ref.mounted`（对齐 epg/sources 版）；类文档 grid→table（页面实为资源表） |
| iptv_zapper.dart `_toggleFavourite` | P3 直连 library 吞错无日志（controller 路径有）→ catch 补 appLog 对齐 |
| iptv_zapper.dart `_liveProgramme` | P3 全天节目播完后回退索引 0（高亮落在清晨第一条，TiviMate 惯例停在最后一条）→ `schedule.length - 1` |
| iptv_page.dart 搜索字段 | P3 Spacer+Expanded 各占一半 flex，`ConstrainedBox(maxWidth:200)` 被紧约束覆盖失效（字段实际取剩余一半且无上限，注释两条承诺皆落空）→ 改宽松 `Flexible` 包裹，上限真实生效 |
| iptv_play_page.dart `playerBarLine` | **P2** fixed 预算漏算「下一台」与「静音」两个按钮，480–640px 中等宽度折行判定乐观（线路/画幅滞留传输行横向滚动，违背 PlayerBarRows 契约）→ 预算补齐两 control（与 vod_season_page 先例对齐） |
| iptv_play_page.dart 无地址频道分支 | **P2** 旧 playing 冻结在 `_playbackState`（silenced 句柄的 paused 事件被请求 epoch 过滤），错误卡常驻期间屏幕保活被错误持有 → setState 内复位 `PlayerCoreState.idle` |
| iptv_play_page.dart 其余 | P3 空格键 `_playback == null` 时死键 → 走 `_togglePlayPause()` 与按钮同入口；`_closeChannel` 裸 `context.pop()` 深链根路由抛错 → canPop 守卫；嵌入式跨台回看先换台后验 catchup URL（失败时头部身份错位）→ URL 前置判 null 早退；录像库读取失败静默 → 补 appLog；autoPlay false→true 翻转调 toggle（已在播会暂停）→ 仅未播放才拉起；托盘上一台端点禁用与按键循环回绕口径不一 → 对齐按键（回绕）；`lastAspect` 文档 route 重建措辞过时 → 按现实重写 |

**multiview**

| 位置 | 问题 → 动作 |
|---|---|
| multiview_controller.dart `_save` | **P2** 写后回读只保护顺序 await，并发变更（自动换房回调 vs 用户编辑）从同一陈旧镜像整份覆写，先发变更静默蒸发 → 进程内 `_queue` 串行队列（失败不楔死队列），注释如实 |
| multiview_controller.dart `_layoutOf` | P3 遗留 int 布局 6/9 槽读回变 quad 截到 4 槽丢格 → `>=9 nine / >=6 six` |
| multiview_playback.dart `ref.onDispose` | P3 `_pendingDeactivate` 零延时 Timer 未随 dispose 取消，迟到 setActive 把刚重建的墙重新按下去 → onDispose 一并 cancel |
| multiview_playback.dart `declineRestoreWall` | P3 clearSlot 抛错跳过收尾 `_publish/_sync`（决定已记录、槽半清、面板打不开）→ 移入 finally |
| multiview_toolbar.dart `_InlineFocusBar` | P3 quality/line chip 非弹性，880–990px 波段长标签+112px 音量可溢出固定高行 → 两 chip 包 `Flexible`（内部已 ellipsis） |

**recorder 引擎/数据**

| 位置 | 问题 → 动作 |
|---|---|
| recording_repository.dart `finishPostProcessing`/`setFinalPath` | **P1** 与 `beginPostProcessing` 状态守卫不对称（begin 收 waiting/stopped/failed，finish 只认 stopped）：boot 恢复 retryFinalize 踢起后台 finalize 后行被翻 waiting，finish/setFinalPath 全被拒 → 行永久钉死 postProcessing=true，isArmed/_tick 拒绝，订阅从此不再自动录制且状态持久化 → 两处守卫对称化为「任意已结束态 + startedAt 匹配」（顺带使 `_moveOneTake` 对 failed/waiting 行的 setFinalPath 生效，原 DEVIATION 条目随之解决） |
| recorder_engine.dart `_refreshTake` | **P2** 兜底 resolve 返回的新租约线从不重挂预取定时器，之后每次断流重开都付全量 resolve 往返 → 返回前 `_armLeasePrefetch` |
| recorder_engine.dart `_endAs` | **P2** dispose 后迟到续体在 try 之外 `ref.read`（claim 泄漏、manager 不 dispose）→ 两处 read 收进 `ref.mounted` 门，else 分支 settings 空安全 |
| recorder_engine.dart 弹幕事件流 | **P2** onError 空吞（websocket 发 error 无 done 时整 take 弹幕静默死亡零观测）→ 记 warning + `_dropChatSession(retry: true)`；backend 状态流 listen 补 onError |
| recorder_engine.dart 进度/探针 | **P2** `_writeProgress` 每秒 tick 的 store 写无 try（故障期每秒一个 zone 错误）、`_probeVideo` 的 setVideo 同 → try/catch + 分类日志 |
| recorder_engine.dart flush/prefetch | P3 弹幕 flush 2s 一轮 catchError 全静默 → 首败与每 10 次记日志；`_prefetchLease` catch 零观测 → 首败记 warning |
| recording_monitor.dart `_recoverInterrupted` | P3 全部任务共享一个 try，单行写失败放弃本次 boot 剩余恢复 → 提取 `_recoverInterruptedRow` 逐行 try/catch（对齐批量删库单行容错先例） |
| recording_library.dart 扫树 | P3 四处 `await for` 无 FSE 防护，扫描期间并发 trim 删目录让整次 refresh 落成 error → 逐层 handleError 降级跳过 |
| recording_task.dart | P3 warning 文档只列 4 码，实际另有 size-cap/disk-low/canceled/file-deleted → 注释补全 |
| 死代码 | P3 `RecordingTasksController.setFailed`、`RecordChatWriter.xmlPath`（全仓零调用）删除 |

**recorder 页面**

| 位置 | 问题 → 动作 |
|---|---|
| recorder_page.dart `_deleteTask` | **P2** `engine.stop` 数秒 await 后裸 `ref.read`（离开页面即 StateError，删除被跳过且无反馈）→ 通知器 await 前快照；remove 补 try + `deleteFailed` toast |
| recorder_page.dart `_addFromSearch` | **P2** 等待分支直写 `state: waiting` 绕过引擎守卫，本窗口该 take 正在 join 时把行翻 waiting → postProcessing 永久卡死、订阅失效（跨窗口半缺口记 DEVIATIONS）→ 写入前 `isPostProcessing` 拒绝 + 提示 |
| recorder_page.dart 任务表格列头 | P2 第 4 列（状态徽章+时长/字节）表头误用筛选 tab 的「全部」→ 新键 `recorder.columnHeaderStatus`（zh 状态/en Status） |
| recorder_page.dart `_warningLabel` | P3 与共享 `recorderWarningText` 逐分支相同的私有副本（两处会漂移）→ 删除，调用点改共享版 |
| recorder_page.dart `_fileDeleted` | P3 魔法串 `'file-deleted'`（常量已在同文件用过）→ `kRecordingFileDeletedWarning` |
| recorder_page.dart 卡片时长 | P3 运行中一律被墙钟覆写（1501 的媒体时间回退成死分支），详情面板刻意用媒体时间并注明卡顿流墙钟虚报——同条 take 两处口径矛盾 → 统一媒体时间优先 |
| recording_settings.dart segment/diskWatermark | P3 数据 clamp 宽于滑杆量程（10s–24h vs 10–60min；50–4096MB vs 50–2048MB），备份恢复大值滑杆钉死一碰静默改写 → 双向收口到滑杆量程（0 不限保留）；`restartBackoffSeconds` setter 经核已是 5..120（代理报告误报） |
| recorder_page.dart 其余 | P3 `_setWatched`/`_retryJoin` 仓库/引擎写路径无 catch（罕见 DB 失败成 zone 错误）→ try + appLog（retry 失败走既有 recorderFailureText 句化）；'REC' 角标补「行业通用捕捉符号不入翻译」注释；`savingNote` 错位文档归位 |

**room 核心/表面**

| 位置 | 问题 → 动作 |
|---|---|
| room_controller.dart 礼物开关 | **P2** 「只显示值钱的礼物」构造时读一次，房间中途切换不生效（`chatAboveTier` setter 零调用，注释承诺 read per gift 落空）；关「聊天显示礼物」不清理已入列礼物行（`setChatGifts`/`removeGifts` 零调用，飞行侧有完整接线先例）→ build 补两个 `ref.listen`（关→setChatGifts(false)+removeGifts；tier→pipeline.chatAboveTier + 开时 removeNormalTierGifts），gift 分支每礼物同步 tier（setter 等值早退） |
| room_controller.dart 裸英文×2 | **P2** `'the site has no room or playback capability'`/`'the room has nothing to play'` 直出全屏遮罩 → 新键 `room.siteCapabilityMissing`/`room.roomUnplayable`（zh/en） |
| room_controller.dart `refreshRoom` | P3 用开刷时捕获的旧 room 对象合并写回，回滚 await 期间 `_applyAudience` 的人气回写 → 用 `state.room` 当前镜像合并（身份校验保留） |
| room_controller.dart unawaited 链 | P3 `_openDanmaku`（只有 finally 无 catch）/`_reopenDanmaku`/`_loadSuperChats` 三条 unawaited 路径依赖「adapter 必不抛」契约，抛出即 zone 错误且 superChat board 卡 beginLoad → 三处补 on Object 兜底：chat 走 failed+重试、reopen 保持旧会话、board.fail；`_armChatRetry` 放宽收 Object（非站点错误按普通退避） |
| room_controller.dart 画质切换失败 | P3 已提交画面切换画质失败仍写全屏 error 遮罩盖住还在播的流（与自身注释「stream keeps playing」相悖）→ handle 在场走 roomHint 提示，仅无画面写遮罩 |
| room_controller.dart 死代码 | P3 `roomChatStandingProvider`/`roomAnchorNameProvider`（全仓零调用）删除 |
| player_surface.dart `_leaveCompact` | **P2** MouseTracker 可在 dispose 后补送 exit，函数在任何 mounted 判断前先 `ref.read`×2（同文件 `_scheduleHide` 为此专有守卫）→ 首行 `!mounted` 前置 |
| player_surface.dart 注释 | P3 孤儿段（已删的 mode-exit chip 字段文档）+ onMore 两段机械拼接 → 删除/重写 |
| player_surface_top_bar.dart 文档 | P3 `_PlayerTopBar` 宣称的质量/线路/比例 picker 已迁底栏、悬停展开不存在 → 按现实重写；`_TopToolCluster` 窄档文字 chips 与弃小窗未实现 → 注释改实况 |
| room_chat_composer.dart | P3 `maxHeight` 三元两分支逐字相同（死分支）→ 合并单 Column |
| room_more_menu.dart | P3 线路行编号 `room.lineIndex + 1` 未钳制（他处全按 lines.length 钳）→ clamp 对齐 |
| player_surface_top_bar.dart | P3 `PlayerCompactChromeTools` 全仓零调用（PiP/录制/更多已由 _TopToolCluster 承担）删除 |

### 核实后不改的代理发现（附理由）

- recorder `_deleteTake`/`openFolder` 「先 pop 后用 context」：row 闭包的 context 是 State 的宿主
  context 而非 sheet 的，pop 后仍 mounted，toast 正常弹出——代理误报，就地撤销试改。
- recorder `restartBackoffSeconds` setter clamp(1,120) 与 build 不一致：实码已是 5..120 且带注释
  ——代理报告过期。
- room `replayOldest` 死代码：全仓 grep 零命中（代理基线陈旧）。
- iptv guide 弹窗节目单非虚拟化：弹窗内容处于 AppPanel/DsPanel 滚动容器内，ListView.builder 会
  unbounded 崩溃，shrinkWrap 无虚拟化收益；分钟 tick 全量重建 288 个轻量行 <5ms，容器契约决定
  维持现状。
- multiview_picker 直播点边框 0xAA000000：彩色点在任意底色上保持清晰的物理色手法，按既有
  「品牌渐变/玻璃光效物理色豁免」口径不换语义色（wall 的 0xFF0A0C10 并入已记录的 _paneGlass 案）。
- room Escape 编辑豁免、iptv 搜索防抖、卡片 select 失效、shield 滑杆写盘：记 DEVIATIONS（交互
  口径/性能实测/数据一致性敏感区）。
- multiview engine start 同任务并发竞态、`_addFromSearch` 跨窗口 claim 半缺口：修法需状态机
  配套 API，改动面超出本轮安全边界，记 DEVIATIONS（P1 守卫对称化已消掉其主要下游恶果）。

### DEVIATIONS 新增（10 条，详见该文件轮次 C 节）

### 命令结果

- `dart run slang`：成功（0.35s；4 新键：recorder.columnHeaderStatus/deleteFailed +
  room.siteCapabilityMissing/roomUnplayable，双语同步）
- `dart format`（本轮 27 dart + 3 生成物）：27 文件 2 changed（room_controller/player_surface_top_bar）
- `dart analyze lib`：**No issues found!**（审查与修复全程该执行器的逐目录分片分析清零；
  提交前曾撞上并行执行器 player_surface 竖屏全屏半成品 4 error，其在本轮等待窗口内自行回退
  收口，提交时点全量通过）

### 并行执行器对账

本轮提交时点撞上另一执行器在同一工作树的活跃编辑（recorder 库筛选重构、player_surface_danmaku
part 删除、switcher 面板等 ~30 文件，其中 recorder_page/player_surface 与本轮混改）：其改动在其
自身窗口内收口（半成品已回退、全量分析通过），按 b7132da2c 先例混入内容一并入库并如实注记。

未做运行时视觉验证，等用户构建后实测。礼物开关中途切换、画质切换失败保画面、折行预算、
守卫对称化后的 boot 恢复、指南末条回退、tier 过滤即时生效为可见行为变化，实测时优先核对。

## 轮次 E（第五循环）：hongguo / bilimusic 第五遍 — 2026-12-05

### 审查范围

`lib/modules/hongguo/`（pages 6 / widgets 8 / controller 10）+ `lib/modules/bilimusic/`（pages 3 / views 7 / controller 6），共 30+ 文件；另复核公共交互组件口径（showDsToast/AppPanel/SettingsChoiceRow 选中匹配）。双执行器同窗口：本执行器以两只只读代理第五遍全文审计 + 主会话逐项核实修复；修复执行器同期在同工作树推进其自身清扫，提交时点按 b7132da2c 先例对账收编。

### 修复（本侧 7 项：P1×1、P2×2、P3×4）

| 位置 | 问题 → 动作 |
|---|---|
| hongguo_series_page.dart `_RelatedSectionState` | **P1** build 内每帧排 postFrame 调 `open(seriesId)`：相关推荐只对异 seriesId 才短路，从相关推荐点进另一部剧后两个系列页同挂同 watch 一 provider，A 页 rebuild 排 open(A)→状态变→B 页 rebuild 排 open(B)→……每帧 2 个网络请求无限互踢直到返回，且被覆盖页短暂显示对方数据 → 改挂 initState/didUpdateWidget(seriesId 变)生命周期 + postFrame 包裹（对齐 comment_panel 先例），注释如实记录竞态成因 |
| hongguo_player_page.dart `_onPlaybackFailure` | **P2** 流未打开的失败恢复断点差一位：`row.episodeIndex` 系 1 基展示序号（`episode.index`，card_menu 的 `position + 1` 回退佐证），与 0 基 `indexWhere` 恒不等 → `_retryPosition` 恒 0，自动恢复/等网恢复/手动重试全部从头播，注释承诺的「该集自己的断点」从不生效 → 改 `row.episodeVid == episode.vid` 身份比对（progress 行自带 vid 字段，天然稳健） |
| hongguo_card_menu.dart `_startDownload` | **P2** `await client.detail(...)` 后裸用 `ref`×4：卡片被虚拟化网格回收或页面 pop 后 ref 失效即抛未捕获异步异常，下载静默不入队无任何提示（同文件对 context.mounted 有守卫唯漏 ref）→ 四个 provider/notifier 读全部前置捕获为局部量（对齐同文件 HongguoSeriesPreview._resolve 先例） |
| hongguo_page.dart `_RankFilterPanel` | **P3** StatelessWidget 冻结开板时 topic：选中 chip 不亮、`topic.isEmpty` 用冻结值使「重置」钮选中后仍禁用（只能点「全部」chip 曲线清除）→ 改 StatefulWidget 自持 `_topic`（initState/didUpdateWidget 同步 + _pick 统一 setState+转发），chip 高亮与重置钮跟随最新选择 |
| hongguo_settings_pane.dart 弹幕字号/不透明度 | **P3** 播放器滑杆连续量程（fontSize 14–40 / opacity 0.2–1）超出设置页选项集（[16..32] / [0.5,0.7,0.9,1]），滑出列表外的值令 SettingsChoiceRow `_selected` 匹配恒 null，设置行显示「未选择」→ 选项集尾部按现值补行（contains 门去重），选中恒可见；不改滑杆语义 |
| bilimusic_models.dart `BiliMusicLibrary.fromJson` | **P3** `favorite` 行未纳入逐行容错（playlists/records 已走 `_rowOf`，注释声称 whole-shelf 防护）：favorite 一行损坏（如 favorite 字段是 List）异常穿到 `_stored()` 外层 catch，整库含自建歌单+播放记录全部清空 → favorite 走 `_rowOf` + 内置空壳回退（BiliSong.fromJson 全防御字段已核，嵌套 song 行无抛出路径） |
| bilimusic_video_actions.dart `biliFavoriteVideo` | **P3** 多分P视频全部已收藏时 `addSongs` 返回 0 仍弹「已将 0 个分 P 加入我喜欢的」成功提示 → `added > 0` 走 addedParts，否则走 `t.bilimusic.alreadyInList` 中性提示（复用既有键） |

### 修复执行器侧修复（同窗口对账收编，30 文件）

| 文件 | 摘要 |
|---|---|
| bilimusic_downloads.dart | dispose 冲刷改 `_lastSnapshot` 镜像（onDispose 期 state getter 已不可读，尾趟 change 的整次持久化被吞）+ `_publish` 统一出口；暂停在飞 sink 排水 await（resume 先量后接字节交错损坏 .part）；open 后 stop 复活门（paused/cancel 竞态重发 running 行无 worker 收尸）；boot 行 running→queued 修复；损坏行逐行隔离 |
| bilimusic_eq.dart | 同型 dispose 冲刷 `_lastConfig` 镜像（拖拽尾趟保存被吞） |
| bilimusic_playback.dart | `playNextFromQueue` 返回是否真移动（已邻行不再谎报）+ shuffle 置换拼接（原 move 全量重建把下一步送随机位丢「下一首播放」承诺）；`toggle` 对 open 失败残留旧引擎改重开当前曲（否则旧源顶着新歌名播放） |
| bilimusic_queue_panel.dart | 「下一首播放」toast 按 moved 门控 |
| bilimusic_player_page.dart | 舞台行 artwork 尺寸改 LayoutBuilder 按行高现算（三行错误横幅挤压裁标题） |
| bilimusic_radio_view.dart | `_syncSeed` 入口 loading 门（首入无种子时空态+刷新钮双击双发） |
| bilimusic_page.dart / discover_view.dart | 深链词改走 biliMusicSearchHandoffProvider 单次接力（与工具栏同槽，启动词不再每手覆盖；discover_view 的 initialSearch 参数删除）；**注记**：BiliMusicPage.initialSearch 参数已接线但路由层暂无传参调用点（app_router 仅给 MusicPage/HongguoPage 传 q），留后续深链裁决 |
| hongguo_covers.dart | `_convert` 优雅 null 也入 `_failed` 记忆（否则每 rebuild 重复下载死图） |
| hongguo_downloads.dart | 停止检查去重（stops 门已有）；`_readTasks` 逐行容错（单行损坏不再清空整个下载队列） |
| hongguo_library.dart | favorites/history/updates 三 shelf 逐行容错（与 downloads 同型） |
| hongguo_downloads_page.dart | `mergeStranded` 抛出捕获（目标目录创建失败整批未动）+ downloadMergeFailed 危险 toast；可播筛改按 missingAll 缓存答（原 filePresent 现场查询被指纹门吞，筛出假缺行）；重检钮重开 `_missingFingerprint` 门（否则队列记录未变的行保留旧盘答，恰是重检要刷新的东西） |
| hongguo_page.dart | 深链 initialSearch 驱动 search 视图切换（didUpdateWidget 链）+ _SearchView 自身 didUpdateWidget 接词；批量管理模式锁列表布局（勾选行在网格卡无处落）；QR 等待改骨架块（240px 空槽内裸 spinner 似卡死） |
| hongguo_player_page.dart | open 成功后音量/静音/倍速/纯音频/seek 五步失败隔离（单步拒绝不再整集进失败态机耗恢复预算，对齐 _seekTo 口径）；下载钮 paused 态走 resume（标签承诺「继续下载」却把任务交回 download() 读作重复）；pip 死分支删除（strip 只在非 pip 呈现渲染）；**注记**：其改动未覆盖本侧 F2 断点差一位（两执行器同文件互补改） |
| hongguo_account_state.dart | 会话控制器寿命文档如实（plain Notifier 随容器而非随视图） |
| hongguo_card_preview.dart / danmaku_layer.dart | 见 diff（骨架/层细节） |
| i18n | bilimusic/hongguo 两 ns 孤儿键清理（discoverRanking/relatedSongs/queueUpNext/queuePlayed/queuePlaying 等接线删除后回收）+ settings 新键 downloadMergeFailed 双语 + slang 全量同步生成物 |

### 核实后不改的代理发现（附理由）

- bilimusic `biliShowAddToPlaylistDialog` 歌单列表无滚动：DsDialog 已把 title+description 包进 Flexible(SingleChildScrollView)，多歌单可滚——误报。
- bilimusic settings `_commit` 无 try 的 unawaited(setString)：try 只挡 jsonEncode 同步异常，settings toJson 全基元不抛，与 library 的 try 防护力等同——非差异缺陷。
- hongguo 卡片阴影 0x28000000、OnVideoColors 封面墨色、透明分隔线：既有物理色豁免口径。

### 命令结果

- `dart run slang`：成功（0.33s；downloadMergeFailed 双语入 translations_en/_zh_CN.g.dart；孤儿键清理同步进生成物）
- `dart format`：本轮 7 文件（2 changed 后 models 复格式化 1 changed）
- `dart analyze lib`：**No issues found!**

### 双执行器对账

本执行器审计窗口与修复执行器同工作树并行：其清扫自 11:35 起逐文件推进（bilimusic 控制器→视图→页面→hongguo 控制器→页面），本侧以 mtime 静默监控避让，静默后重验全部代理发现按盘上最新内容修复（hongguo_player_page/hongguo_page/bilimusic_models 三文件两执行器先后落笔，analyze 全量通过无冲突）。bilimusic_page initialSearch 死链疑点被其同窗口接线消化（handoff 单次接力），路由层传参缺口如实留案。

未做运行时视觉验证，等用户构建后实测。相关推荐双页互踢、失败恢复断点、卡片下载 ref 失效、榜单筛选即时点亮、设置页弹幕行选中可见性、favorite 单行容错为可见行为变化，实测时优先核对。

### 轮次 E 补记（同轮次第二执行器）：hongguo official 解析/签名层全文首审 — 2026-12-05

审查方式：1 只读代理逐行审 official 12 文件（~5.2k 行）+ 主会话逐项对照源码核实后修改（signer 替换行为、
双 gorgon 实现代数对照均主会话复核）。本轮后段共修复 14 项（1×P2 群组、2×P2、11×P3）+ 17 枚孤儿键清理 +
1 新键，与上方主记录的分片修复同属一轮：

| 位置 | 问题 → 动作 |
|---|---|
| hongguo_comments.dart gorgon | 尾字节 `((reversed >>> 24) ^ 0xEB)` 在 8 位 reversed 上恒输出常量 0xEB（非校验和）→ 与 signer 孪生实现（`~(reversed ^ 20) & 0xFF` ≡ `reversed ^ 0xEB`，数据相关）对齐；服务端校验行为无法离线验证，DEVIATIONS 留观察 |
| hongguo_comments.dart 弹幕末窗 | `next_query_danmaku_list_time` 缺省/不推进 → throw「时间段无效」，调用方 tick 出错保持 nextMs 自旋 → 每 5 秒重打同一窗整集不停 → 末窗改返回空窗 `nextMs: durationMs`（走调用方既有停止条件），仅 `> 86400000` 才报无效 |
| hongguo_comments.dart hasMore | `has_more=true` 而 cursor 空时 hasMore 仍 true → 调用方无去重整页重拉重复追加 → `hasMore: more && next.isNotEmpty` |
| hongguo_official.dart Cookie Expires | `DateTime.tryParse` 只认 ISO-8601，RFC-1123 HTTP 日期恒 null → 日期 cookie 永不过期、陈旧 cookie 清扫永不生效（189-192 行注释自警的榜单变空即此）→ 新增 `_httpDateMs` RFC-1123 解析（月份表+两位年窗） |
| hongguo_official.dart `_modelOf` | `video_model` 字符串损坏时裸 `jsonDecode` FormatException 绕过 playbackLadder 网站兜底（同文件 261-267 行注释把该形态列为要消灭项）→ 包 try、坏串按「无 model」处理 |
| hongguo_official.dart `_fallbackLadder` | `deriveKey(spade)` 在 try 之外，spade_a 异常同样绕过兜底（对照 `_inlineRenditions` 已包）→ 包 try、失败置 null key |
| hongguo_official.dart:954 等 15 处 | JSON 数值字段裸强转 `as num?`，字段变字符串即 TypeError；其中 954 行 `data['Code']` 的 TypeError 不被 ladder 降级捕获直通播放器 → 全部改走既有 `_intOf`（num/字符串双形态，603/712 行先例） |
| hongguo_account.dart `_json` | 非 JSON 200 响应裸 FormatException（同码库 official/comments/home_feed/related 全包、唯此处漏）→ 包成 `HongguoAccountFailure('账号接口返回格式异常')`；同文件 9 处 `as num?` 同批改 `_intOf` |
| hongguo_home_feed.dart ×2、hongguo_related.dart ×6 | 同型 `as num?` 裸转 → `_intOf` |
| hongguo_related.dart reserve | 19 位编号可超 int64，`int.parse` 抛未捕获 → 入口 `int.tryParse` 前置、不可表示即报「剧集编号无效」不发 0 |
| hongguo_web_login.dart 轮询 status | 只按字符串形态比较，passport 返回数值时过期不报过期、确认不执行跳转 → `'${data['status']}'` 归一后比较 |
| hongguo_web_login.dart `_mix` | 注释承诺两位十六进制，实现无 `padLeft(2,'0')`（当前 ASCII 输入未触发，补齐与注释一致） |
| hongguo_media_crypto.dart `_counterPlus` | 进位循环允许越过字节 8 与 CENC 语义/注释不符（blocks 有界实际不可达）→ 下限改 `i >= 8`，注释补 CENC 依据 |
| hongguo_device.dart `profile()` | 无在途去重，并发首播各自 POST device_register、各自生成 cdid 后写覆盖 → `_registering` 共享在途 Future（finally 清），两路同得一身份 |
| hongguo_proxy.dart Range | 超长数字 `int.parse` 抛 FormatException 落兜底变 502 → `int.tryParse`、畸形头按无 Range 处理 |

**核实后不修（附理由）**：hongguo_related `plan/v:version` 占位符（P1，signer 无路径替换已核实必 404——
正确版本段需对照参考仓库 N3urda/hongguoTV，修复时点网络不可达，盲改冒充修复不如留案，见 DEVIATIONS）；
bilimusic_songlists 远端 hero「下载全部」只含已加载页（语义裁决留案）；signer `_xmXor` 掩码/hongguo_vendor
sbox 与 hashTable 尺寸/media_crypto AesV3 位抽取（代理逐位核对自洽）。

**i18n**：hongguo ns 10 枚 + bilimusic ns 7 枚孤儿键清理（title/search/openSettings/episodesPrevious/
episodesNext/danmakuOn/danmakuOff/commentsFailed/accountId/episodeNo；discoverRanking/relatedSongs/
queueUpNext/queuePlayed/queuePlaying/downloadsFolder/stageQueue——danmakuOn/Off 系与 common ns 同名键并存、
episodeNo 系 episodeLabel 取代后的遗留），新键 `hongguo.loginSessionMissing`（登录态未下发提示入 Slang），
`dart run slang` 全量同步。

**命令结果**：`dart format`（9 文件 3 changed 归零）；`dart analyze lib`：**No issues found!**
（official 层修复后全树零残留）。

