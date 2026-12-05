# AI_INSPECTION_LOG.md — UI 巡检轮次记录

> 每 20 分钟一轮、按 A–G 队列循环：A music · B live(popular/favorites/history/areas/search) ·
> C live(multiview/recorder/room)+iptv · D vod+huya · E hongguo+bilimusic ·
> F layouts/settings/公共组件 · G 复检收口。只保留最近有效记录：第六循环进行中（轮次全文在案），
> 第五循环 A–G 七轮全文暂按原状保留（待第六循环 G 轮压缩为摘要表），第四循环 A–G 已压缩为
> 下方摘要表，第三/第二/第一循环均为文末摘要表
> （明细见各自 commit 与 DEVIATIONS.md）。同窗口双执行器的记录按对账如实并档。

## 轮次 F（第六循环）第二执行器对账收口（台账-only）：主修在途 51 文件三代理逐 hunk 对账 — 2026-12-05

提交：本条所在 commit（仅本台账；无代码修复、无 i18n 键改动——主修在途期间本侧不碰同文件，
按双执行器分工走逐 hunk 对账+哨兵回归+旁路复核，对账结论与其收口提交 632fa6e0e 互证）。

### 三代理对账（66+ hunks 全部成立、零分歧）

- **settings 17 文件 / 35 hunks**：setPrefs 事务化三 provider 键组正确、错误具名两新键双语在案、
  `_syncWindowsPipConfig` 死删主张核实（presentation_providers.dart:183-195 `ref.listen` 四字段
  在案零行为损失）、clipboard 解析四处收紧无调用方破坏（multiview_picker L149 兼容）、
  wallpaper_video_player 亚秒延迟 `Duration.zero` 实修、live_alert_tags 整行 onPressed 走
  gesture arena 无双触发；存疑 2 项系移交项未落地非新 bug（见下方处置对账）。
- **layouts/shared/grids/music/lyric/live 两页/app 26 文件 / 31 hunks**：app_layout
  `_scheduleBranchSync` 微任务四重守卫（防重入+代次+mounted+越界+新鲜读）逐行核实成立、
  paged_card_list 整文件删 lib+test 零残留（含 barrel export）、ModulePageHead 四调用方全兼容、
  window_breakpoints 三死常量零消费残留、chrome_icon_button `controlCorners(24)` 默认主题
  6.0 与旧值逐像素一致、music 三文件纯 format 零逻辑变化、archive_catalog_page 两缺参补齐
  （PagedCardGrid 五必填全就位+空载骨架路径核实）。
- **i18n 四 json+三生成文件**：3 新键（inlineFilterClear/sitesSaveFailed/storageFoldersResetFailed）
  双语成对、每键有真实消费点（7 处 t.xx）、生成文件精确 +3、四 json 均可解析、其余 .g.dart
  差异均为 slang 再生搬移噪音。

### 哨兵回归与旁路复核（本侧自查）

- 第六循环 A–F 修复哨兵全部在位：charts `ValueKey(chart-head/items-)`、search `_submitSeq`、
  areas `StateError`（area_follow_repository.dart:151,158）、bilimusic `identical` 守卫 ×5、
  wallpaper `picture.dispose()`、music handoff `take` 双路径——主修大扫荡零回退。
- 公共交互组件：全仓零处裸 `showDialog`/`showModalBottomSheet`，弹窗/面板全走应用封装。
- DEVIATIONS 全案逐条复核：剩余在案条目均为数据一致性/业务规则/产品裁决类，无可安全补修项。

### 移交项处置对账（与主修 632fa6e0e 对账节一致）

auto_shutdown 取消键门 → 主修随修（本侧对账确认 L169 在案）；`_sizeOf` 首见 lengthSync →
主修维持第五循环正向记忆化裁决；`_load` 全重复页不终止 → 主修落 DEVIATIONS 留案（分页终止
判据语义裁决）——三项处置均与本侧判定一致，移交清单清空。

### 命令结果

- `dart run slang`：未执行（本轮无 i18n 键改动）
- `dart format`：未执行（本轮无 dart 改动，仅台账）
- `dart analyze lib`：No issues found!（主修收口提交后全量复核两轮，基线与终态均清洁）
- 未做运行时视觉验证，等用户构建后实测。本侧无代码改动，无新增可见行为。

---

## 轮次 F（第六循环）主修收口：layouts / settings / 公共组件 第六遍 — 2026-12-05

提交：本条所在 commit（46 dart lib + 2 dart test 删 + 4 i18n json + translations*.g + 台账/留案）。
审查方式：五只并行只读代理分片通读（layouts 全目录 / settings panes / settings pages+dialogs /
settings surface+browse+general+room+danmaku+playback / 公共弹窗面板骨架+grids+layout+focus），
主会话逐项以磁盘代码核实后动手；同窗口第二执行器 7ddd92743 先行旁路收口（其节在案，零分歧），
本节全部修复在其提交之上落笔，其移交三项处置见对账节。

### 修复（P1×2、P2×7、P3×~15、死代码簇×6）

**layouts**

- **P1** branch→selection 无对账：凡不经 `handleSelected` 的 `go()`（favorites 空态搜索钮
  SearchRoute、录制 toast、深链）选中态/面包屑/头部搜索永久错位（app_layout.dart 自诺
  "the highlight never lies about what is on screen"）→ `_scheduleBranchSync` 微任务对账
  （防重入 + `_moduleGeneration` 代次门 + fallback 互斥：选中被 fallback 认领的 build 跳过，
  微任务内重读 branch 复核再写）；触发点之一 pure_live_app.dart `recordingTapHandler` 补
  模块+导航+路由三件套（tray `_openDestination` 同款——非 live 模块页面在位渲染，仅 `go()`
  画面纹丝不动，toast 点击形同死链；iptv 保持本模块对齐 tray 口径）。
- **P2** ⋮ 溢出面板 `_OverflowAction` `onPointerUp` 无位移门：面板可滚（AppPanel floor 280
  + 滚动约束）后拖动结束在行上即整面板误关 → StatefulWidget + press origin + kTouchSlop 门
  （滚动不误关，点按语义不变）。
- P3 app_shell 头部搜索预算 logs 44px 条件（`widget.selected == logs`）与渲染条件
  （`logsGear = live && selected == logs`）不一致，非 live 模块日志页白扣 44px → 对齐 logsGear。
- 死代码：app_layout `_orderedMenuBlock` `rest` 恒空表 + 尾推导恒真半条件删（守卫已保证
  block 全为 tools）；page_inline_search `showPageInlineSearch` 的 `initial` 恒 ''（两调用方
  均不传）死参+回填分支删；page_layout_scope 四实例 getter narrow/paging/inset/contentWidth
  死删（statics 全留）。

**settings panes**

- **P1** background_panes `_loadMore` 无代次守卫：预览在飞慢网 + 源/分类切换竞态，旧源条目
  并入新源 buffer、`_serverPages`/`_hasMore` 错乱、`_loading` 闸门提前释放放行并发 `_goTo`
  → 入口捕获 generation，两处 mounted 检查升格（对齐 `_load` 规则）。
- **P2** background_panes LayoutBuilder 内 `_page` 回退分支改值不触发重建：变高窗口网格落在
  修正页而 DsPagination 高亮越界旧页（pageCount 同旧值多出死页，点它导航回刚逃离的空白页）
  → post-frame setState 重宣。
- **P2** sites_display_pane `_save`/`_setAllShown`/`_reset` try/finally 无 on Object：写盘
  抛出成未处理异步异常，`_save` 失败后 `_draft` 永卡编辑态 → 补 catch + danger toast（新键
  `settings.sitesSaveFailed` 双语），`_save` 失败保留草稿。
- **P2** data_cache_panes `_reset`/`_resetAll` 裸 await 无 catch（同文件 `_pick` 全程有）
  → 补 catch + danger toast（新键 `settings.storageFoldersResetFailed` 双语）。
- **P2** danmaku_panes `_resetAll` unawaited(persistBatch) 失败直达 zone（嵌套 StateError/
  写库失败）→ onError 兜底（对齐第五循环 G 轮 unawaited 直达 zone 先例口径）。
- **P2** playback_panes `_syncWindowsPipConfig` 及四处调用删：createPipDriver 的 ref.listen
  同四字段原地重写 driver.config（presentation_providers.dart:183-195 在案），pane 手动同步
  纯冗余且 ref.read 提前拉起 driver。
- P2 存疑核实不改：network_pane DsTextField initialValue 跨窗脱节——playbackSettingsProvider
  reload 生产零调用、无跨窗写入链路，场景不可达。

**settings surface+browse+general+room+danmaku+playback**

- **P2** clipboard_rooms 链接解析四处收紧：全角句读/曲引号黏进 roomId（"live.bilibili.com/
  123。"→id "123。"）；twitch /videos/VOD 与 clips. 子域误当直播间、/directory 排除；douyu
  /topic 族前置排除；bilibili /h5|/blanc 壳取下段 → 主正则排除全角区+ASCII 尾部断句 trim
  + 四平台形态守卫（同文件 kuaishou/youtube 先例同型）。
- **P2** danmaku_repeat 两键、pip_danmaku_scale 两键、floating_window setSize 三键各自独立
  写盘非事务（第五循环 danmaku_style 33 键 setPrefs 先例同型漏网）→ setPrefs 单事务 ×3。
- P3 auto_shutdown_section 预设钮+取消键 `_applying` 未门（window_size_row 先例；取消键系
  第二执行器移交项）→ 两处补门。
- P3 DanmakuDisplayMode.parse 未知值→overlay 与文件容错惯例相反：测试
  playback_settings_quality_test.dart:91 测试名显式钉死该 fallback 契约 → 注释归实不改行为。
- P3 settings_preview 裸色三处：舞台黑 0xFF000000→OnVideoColors.ground、样片 chip 底
  0x8A000000→coverMark（0x8C 差 2/255 无觉）、卡片阴影物理色补注释豁免（recorder 先例同型）。
- 死代码：window_breakpoints LiveWindow.wideContent/downloadWorkspace/downloadDetails 三常量
  全仓零调用删（download 工作区改版遗留）；DisplayHinge/isPhoneLandscape 折叠屏接缝+测试在案
  保留存档；InlineFilterController.page 字段系 family 契约收参非死码存档。

**公共组件（shared）**

- 死代码：paged_card_list.dart 整文件（lib 零调用，仅导出+自测试，其 `_goToPage` 还带未修的
  endOfFrame 竞态——paged_card_grid 同位已修）→ 文件+导出行+测试成对删（sites_display
  encode/decode 先例）。
- **P2** 骨架与真实内容形状错位：archive_catalog 首建骨架（240px/16:13 通用块）vs 落地
  PagedCardGrid@340+infoExtent → 骨架分支改同参数 `PagedCardGrid(items: const [],
  isLoading: true)`（builders 提升共享局部闭包防漂移）；area_rooms 同口径（CardGrid 同参骨架，
  browseLayout/listMatchesGridWidth/kRoomCardListDesignHeight/settings 间距全对齐）；multiview
  槽位墙槽位数 ready 前未知无法复刻，通用骨架维持存档。
- P3 card_grid `_SkeletonGrid.wideRows` 门与 `_listDelegate` 契约不一致（plain list 无
  mainAxisExtent 时骨架落 browseSettings 测度，真实走 kListCardMinWidth pinned 列）→
  `wideRows = !listFullWidth && !listMatchesGridWidth` 对齐；listMatchesGridWidth+cardExtent
  路径经 `_extentFor` 对照已同序，无第二处错位。
- P3 skeletons SkeletonGrid NeverScrollable vs SkeletonRows AlwaysScrollable 不一致（极矮
  视口瓦片裁切不可滚）→ AlwaysScrollable 对齐。
- P3 module_page_head 缺 Semantics(header:)（SectionHeader/FeedSectionHeader 同族均有）→ 补。
- P3 detail_hero 动效硬编码 150ms 无 curve → theme.motion.toneDuration/toneCurve
  （choice_dialog 先例）。
- P3 chrome_icon_button BorderRadius.circular(6) → theme.radii.controlCorners(null,
  iconSize+2×s4)。
- P3 feed_section_header 注释宣称"说明拿完名字用剩空间"与 Flexible+Expanded 平分现实不符
  （Flutter flex 模型所限，精确让位需自定义测量）→ 注释归实。
- P3 inline_filter_bar 清除钮 tooltip/semanticLabel 用 t.common.cancel（与对话框取消同词）
  → 新键 common.inlineFilterClear 双语。

**settings pages+dialogs（wallpaper 族）**

- **P2** wallpaper_preview_page `_selectShot` 不清 `_failure` 且 `index == _shotIndex` 早退：
  随机源第二张拉取失败后条带永卡失败视图（`_canCommit` 仍 true，Apply 可用与失败舞台自相矛盾，
  点当前张无效）→ 失败分支让位 `_bytes`+选择即清 `_failure`+重入条件放行
  （`index == _shotIndex && _failure == null` 才早退）。
- **P2** wallpaper_download_manager 详情 `_remove` mounted 门在 ref 使用之后（Riverpod 3
  _assertNotDisposed 无条件抛非 assert）→ 前置门+notifier 预捕获（pane 侧 `_removeSelected`
  先例）。
- **P2** wallpaper_download_queue `_paint` 节流全局 `_lastPaint`：并发下载时快行 chunk 吞掉
  慢行全部 paint（B 行进度/速度/ETA 冻结到 settle 才跳变）→ 按任务分键 Map，_settle/retry/
  pause/done/failed 五路随清。
- P3 `_apply` 首行 `_commitStyle` 先于媒体写入：导入失败样式已写穿（_PreviewSettings 自诺
  "closed without applying leaves the app as it was"）→ 样式提交移至四分支各自成功点。
- P3 详情路径拼接缺分隔符（directory 无尾分隔符，真实落盘 p.join）→ 显示同 join（import
  path as p）；轮播 tick 注释"不重启保节奏"与三路径全 restart 相反 → 注释归实；
  wallpaper_video_player 零延迟契约 `inSeconds <= 0` 把亚秒延迟当常显 → `<= Duration.zero`
  对齐注释；预览条带空串 thumb 进图片管线（cachedImage('') 发空 URL 请求）→ 空 thumb 落
  null provider 走 tile 空脸；live_alert_tags_dialog 整行不可点（触屏点区只剩小 checkbox，
  search_scope 明文反例）→ 行 onPressed 对齐+toggle 收敛单函数。
- 死代码：wallpaper_preview_page `_generation` 恒假代次（`_fetch` 首行 `_loading` 门天然
  不可重入，唯一写点在门后）→ 字段+五处检查删，mounted 检查留。
- 注记不改：player_guide mpv 外链 launchUrl 弃 bool 静默（低危）；wallpaper_download_queue
  delete 与代次复查间 await 窗（极窄可恢复）。

### 核实后不改的代理发现（附理由）

- tvDialogLock 布尔锁嵌套提前释放：第五循环 F 留案无触发点，维持；代理密码清除无确认：第三
  循环 F DEVIATIONS 在案待人工决策，不重复动；join 分隔符 `languageCode == 'zh'`：全仓三处
  先例（twitch 对话框/live search localeListJoiner），标点非文案；danmakuDisplayMode 选项行
  置于紧凑窗分区：overlay 系 pip scale 行显隐门，有意联动。
- 各代理源码级核实成立：paged_card_grid 翻页边界与 endOfFrame、_columnsFor 框架公式逐项一致、
  PageSurface opaque 截击、PageLayoutScope 静态注册、TvPageShell initState Dpad.maybeOf、
  visibleHomeItem homeMenu.first 不可达、_kBranchOrder 与路由 branch 表零错位、
  ClipboardRoomWatcher 并发去重、settings_order_list reorder 语义、audienceRankOf capability
  内判、preferredSiteProvider first 不可达、clamp 类型特例化、choice_dialog 三级 fallback
  边角不可达、card_grid _fillViewportIfShort 防线现调用方全传 error 循环被兜。

### 命令结果

- `dart run slang`：成功（sitesSaveFailed/storageFoldersResetFailed/inlineFilterClear 三新键
  双语入 translations*.g.dart）
- `dart format`：全量 lib 收敛（含收编 media_core_log_bridge/player_tuning/settings_search/
  layout_toggle/paged_card_grid/music_cover_card/music_now_card/music_section/
  pure_lyric_adapter 九文件既有 formatter 漂移，均经 diff 核验纯格式差异）
- `dart analyze lib`：No issues found!

### 双执行器对账

第二执行器 7ddd92743（13 dart 旁路巡检）与本节同窗口交错：其开局即见本侧 21+ 在途文件并分工
不碰同文件，13 文件修复全部落在本侧未触及文件，其对账节判「同题同解行级零接触」成立。其移交
三项处置：auto_shutdown 取消键门 → 本节随修；`_sizeOf` 首见 lengthSync → 第五循环正向记忆化
已裁决取舍维持；`_load` 全重复页不终止 → DEVIATIONS 留案（分页终止判据语义裁决）。其提交时点
工作树仅含本侧在途文件；本节提交时点工作树仅含本侧文件集+九文件格式漂移，边界干净。

未做运行时视觉验证，等用户构建后实测。头部搜索预算、骨架形状对齐、⋮面板拖动不误关、写盘失败
toast、clipboard 句读截断为可见行为变化；branch 选中态对账影响深链与 toast 导航的高亮/面包屑/
头部搜索归属，实测优先核对。

---

## 轮次 F（第六循环）第二执行器旁路巡检：公共组件 + settings 未在途文件 — 2026-12-05

提交：本条所在 commit（13 dart lib + DEVIATIONS + 本记录；无 i18n 键改动）。开局即见主执行器
轮次 F 在途 21 文件（settings 12 + layouts app_layout/app_shell/page_inline_search + bootstrap
pure_live_app + settings i18n 5），且窗口内持续扩扫（page_head_actions/page_layout_scope、
shared grids 族删 paged_card_list、window_breakpoints、chrome_icon_button/detail_hero/
inline_filter_bar/module_page_head/skeletons、live archive/areas 两页）。按双执行器分工：
在途文件逐项核实不碰，旁路四只只读代理全文第六遍审计 layouts 19 文件 / shared widgets 28 文件 /
settings dialogs+pages 17 文件 / settings 其余 35 文件，主会话逐项对照源码修复仅落在主修未触及文件。

### 双执行器对账（在途 21+ 文件全部成立）

写盘事务化族（danmaku_repeat/floating_window/pip_danmaku_scale 三 provider 二键三键改 setPrefs
单事务+danmaku_panes _resetAll 链补 onError，与本侧 F5 同规则）、错误具名族（data_cache reset
路径/sites_display 三写路径补失败 toast，新键双语已跑 slang）、background_panes _loadMore 代次
守卫+pager 回退 post-frame 重宣（已核收敛：二过 pageSize 相等跳过整块）、clipboard_rooms 链接
解析四处收紧（句读截断/h5·blanc 壳/douyu topic 族/twitch clips·videos·directory）、settings_preview
两裸色归 OnVideoColors.ground/coverMark（token 存在已核，coverMark 0x8A→0x8C 差 2/255 无觉）、
playback_panes 删 _syncWindowsPipConfig 死手动同步（createPipDriver ref.listen 四字段在案
presentation_providers.dart:183-195 已证）、auto_shutdown 预设钮 _applying 门、pure_live_app 录制
toast 补模块+导航落点、app_shell 头部预算 logsGear 化、app_layout _scheduleBranchSync 带防重入
+代次门、toolOrder rest 死表删、page_head_actions ⋮ 面板 _OverflowAction 补 touch-slop 门
（拖动滚动列表不再误关面板）、page_layout_scope 四实例 getter 死删（statics 全留）。
主修未及处本侧独立代理发现与其在途修复零冲突（其 F1/F2 与本侧 layouts 代理发现同题同解，
行级零接触）。

### 修复（13 文件：P2×1、P3×12）

| 位置 | 问题 → 动作 |
|---|---|
| wallpaper_preview_page.dart `encodeWallpaperPaint` | **P2** `endRecording().toImage()` 链式即弃 Picture：调色卡每次下载/入队泄漏一个原生 Picture（image 有 finally dispose，picture 无）→ 嵌套 try/finally，picture 在 toImage 完成后全路径释放 |
| wallpaper_preview_page.dart 舞台右键菜单 | P3 Apply/下载两项无 `_canCommit`/`_saving`/`_downloading` 门：拉取失败或随机图加载中的预览仍可经菜单把暂存 fit/scrim/blur 写上活背景（按钮全禁用唯菜单直通），saving 中可并发二跑 → 两项对齐按钮同门 |
| wallpaper_preview_page.dart `_apply` 本地文件路径 | P3 `importDroppedFile` 拷贝数百 ms 期间 `_saving` 不置位：按钮仍可点，二连点二连拷 → 全 apply 入口补 `_saving` 再入门+本地拷贝路径补置位/错误回落（对齐随机图路径） |
| room_live_preview.dart `_open` catch | P3 `play` 抛错且 mount 仍活时仅 `_giveUp`：控制器+订阅+中继悬到 hover 结束，迟到的引擎事件可经活订阅 repaint 已放弃的预览 → catch 内全量拆除（对齐 dispose/_reopen 五件套）再 giveUp |
| room_live_preview.dart `_resolveLines` | P3 只辨「已卸载」不辨「已重开」：重开竞速下旧 epoch 的中继落位会覆盖新中继并把新中继当 previous 关闭（新房间拿到已关回环中继）→ 增可选 epoch 参数，落位前代次复查（_open 传 at、_refreshLines 捕获入口值），过期中继就地关闭 |
| hongguo_series_preview.dart build | P3 CoverPreviewPlayer 无 key 无 didUpdateWidget，卡片元素换系列复用时 hover 预览继续播旧系列首集（vod 两处均以 ValueKey 防御唯此处裸奔）→ `ValueKey('hongguo-preview:${seriesId}')` 对齐 vod 语法 |
| download_task_card.dart `downloadRowVerb` | P3 行尾动词钮无 DsTooltip（semanticLabel 只进读屏；同行 ⋯ 与分组头 ⋯ 均有）→ `icon()` helper 一处封装补齐八个动词 |
| download_workspace.dart 宽头 | P3 设置齿轮+溢出 ⋮ 两钮无 DsTooltip（compact 分支有字不涉）→ 各包 DsTooltip(message 同 semanticLabel) |
| sidebar_resizer.dart `_focusNode` 监听 | P3 initState 匿名闭包监听永不摘除（dispose 仅 dispose node；全目录其余监听均显式摘）→ 具名方法+dispose removeListener |
| chat_display_settings.dart 聊天栏宽链 | **P2** `ChatPanelWidthController`/`chatPanelWidthProvider`/`kChatPanelWidthDefault`/`_kChatPanelWidthKey` 全链死码（`preview`/`set` 零调用；room_page_layouts 只用 Min/Max/Fixed 三常量钳 `kChatPanelWidthFixed`）→ 四点删除，Min/Max 保留注释归实；backup_settings.dart:243 孤儿备份键 `danmaku.chatPanelWidth` 成对删 |
| twitch_languages_provider.dart | P3 `useLegacy()`/`clear()` 死方法（对话框在本地 `_selected` 上自实现同两动词，控制器唯一消费方走 `set`）→ 删；`kTwitchLegacyLanguages` 对话框在用保留 |
| danmaku_style_providers.dart 帧率 `_write` | P3 fps+autoFps 两写非事务（主修在途 setPrefs 规则同型漏网）→ `setPrefs` 单事务 |
| refresh_rate_section.dart `_select` | P3 两次快点重叠：后 await 者读回的 `lastOutcome` 可报对方结果（mode 先行置位 outcome 后落）→ await 后补 mode 身份复查（失败路径 mode 保持，失败 toast 仍应答） |
| network_pane.dart 模式行 | P3 越界端口错误常驻：切离手动后端口字段禁用仍穿 `proxyPortInvalid`（错误不得活得比产生它的入口久，同字段内打字即清口径）→ onChanged 补 `mode != manual` 清错分支 |
| github_mirror_pane.dart `_addMirror` | P3 controller 在 dialog future 解析（pop 起始、退场转场仍挂载）即 dispose：转场期子树重建即撞已释放控制器（全库唯此一处 dialog 外持）→ 改闭包变量承载文本+DsTextField 无 controller 形态（network_pane 先例），零 dispose |

### 核实后不改 / 移交 / 留案

- **app_switcher.dart 品牌渐变**（0xFF19A0FF/0xFF0B84F3/白）：文档自述「as in the v4 wordmark」
  的固定品牌面，物理品牌色豁免口径（同音乐舞台漆面），不改；豁免身份本条存档。
- **player_tuning 不可用预设解码即擦除** → **DEVIATIONS 新案**（record 形状解耦，非单行可修）。
- **sites_display 跨窗半草稿** → **DEVIATIONS 新案**（多窗数据一致性，低置信）。
- **移交主修在途文件三项**（其 round 未毕，本侧不碰）：auto_shutdown_section 取消键 `_applying`
  未门（预设/确认已门，同窗 window_size_row 先例在）；background_panes `_sizeOf` 首见路径
  lengthSync 阻塞帧（注释自认取舍，冷网络盘有秒级风险）与 `_load` 全重复页不终止翻页循环
  （真实 API 罕见，鲁棒性注记）。
- 代理核实不改清单：settings dialogs/pages 全 17 文件弹窗滚动约束、360px 溢出、生命周期、
  裸写盘、硬编码色、tooltip、Slang 全清洁（DsDialog Flexible+SingleChildScrollView 包源码复核；
  wallpaper_video_player 全路径释放含 _start 后 _disposed 复查）；shared widgets 28 文件除上表外
  清洁（download_task_card 布局 420px/textScale 双门已核）；layouts 19 文件除上表外清洁
  （app_shell 360px AppBar 尾部 ~232px 有余量经 SDK NavigationToolbar 松约束实证、玻璃安全区
  不双算经 kit bottom_nav 源码实证、tv_dialog 解锁链可终止实证）。

### 命令结果

- `dart run slang`：未执行（本轮无 i18n 键改动；主修已携其两新键自跑，translations.g*.dart 在其
  在途集）
- `dart format`（本轮 13 文件）：0 changed
- `dart analyze lib`：本轮 13 文件零引入；全量现存 5 错全在主修在途文件（wallpaper_download_queue
  `_lastPaint` 中途态、archive_catalog_page 两缺参中途中途态、inline_filter_bar `inlineFilterClear`
  系其已入 json 未跑 slang 的键），随其收口清零，不属本轮
- 未做运行时视觉验证，等用户构建后实测。调色卡下载不再漏 Picture、hover 预览换系列正确重挂、
  下载行动词/宽头两钮悬停提示、背景预览右键菜单与按钮同门为可见行为变化，实测时优先核对。

## 轮次 E（第六循环）：hongguo / bilimusic 第六遍 — 2026-12-05

提交：本条所在 commit（25 dart lib + 2 dart test + 台账/留案；无 i18n json 改动，全部复用既有键）。
审查方式：5 个并行只读代理分片通读（hongguo player+浮层 ~5.9k / hongguo 页面+widgets ~5.5k /
hongguo controller 13 文件+official 3 文件 ~7.5k / bilimusic controller ~4k / bilimusic 视图页面
~6.5k，共 ~31.7k 行），主会话对全部报告逐项以现行磁盘代码核实后动手；另收编轮次 A 收口补记留案
（bilimusic_player_page `_leave` 裸 pop）于本轮开头兑现。

### 修复（P1×1、P2×5、P3×~20、死代码簇 ×10）

**bilimusic**

- **P1** downloads `_cancel` 无条件摘 `_workers[id]` + `_run` finally 无条件清 `_cancellations`/
  `_clients`/`_workers`：pause→resume 快速连击时前任 worker 的 finally 会杀掉继任刚装的
  canceller/client/worker 项，继任在下一检查点判 stopped 静默退出，行永久卡 running → 对齐
  vod_downloads 同款身份守卫（`_cancel` 不再摘 worker，pump 的 whenComplete identical 守卫独占
  生命周期；finally 三处 `identical` 门），顺带闭合 `_sinkCloses` 在 try 内 clean-exit 冲刷
  未登记残留的测量交错窗。
- **P2** `enqueue` 对终态行重入队仍前插同 id 新行，而 `_replace` 按 id 整表刷新——done 行与
  新行被刷成同一对象，反复点每次多一行且持久化进存储 → 改 `_publish([新行, ...state.where(同 id 剔除)])`。
- P3 playback `next()` 手动跨步在队尾对 repeatOne 落 -1 写停止态（按钮亮着却不前进，引擎还在
  放靠下一帧 transport 掰回）→ repeatOne 与 repeatAll 同权回 0（自动播完的重播仍走 completed 分支）。
- P3 playback 删「正在播放」行分支漏 `_adjustShuffleForRemove`，非当前行分支却有——shuffle
  随机走历史被静默丢弃、下轮 `play()` 全量重排 → 补一行置换收编。
- P3 downloads `_resolve` 失败行展示硬编码英文 `'the source named no audio track...'`（播放侧
  同条件已走 `t.bilimusic.partNoAudioTrack`）→ 同键。
- P3 downloads `build()` 补 `ref.listen(downloadConcurrent)` 重泵：调大并发立即补拉 queued 行，
  不再等在飞 worker 收尾。
- P2 播放页系统返回不经 `_leave`（Android 手势/返回键直弹顶层路由，mid-song 进度只在 `_leave`
  落账，Recent 续播条退化为从头听）→ `PopScope(onPopInvokedWithResult)` 补同一 `_checkpoint` 写。
- P3 队列面板 canReorder 分支 `DsReorderableList` 嵌 SingleChildScrollView 缺 `shrinkWrap+NeverScrollable`
  （全仓其余 4 处一律有，独此一处例外；内层滚不动还吞拖动手势）→ 补齐两参对齐孪生 music 队列。
- P2 `biliVideoRow` 四动词窄屏不折叠（recent/playlist 均 <560 收溢出钮，discover 搜索结果行与
  charts 榜单行 360px 手机标题仅剩 ~36px）→ 加 `compact` 档（DsMenuAnchor 溢出钮，复用四个既有
  verb），discover/charts 两宿主 LayoutBuilder 接线 + 表头 trailingWidth 140→36 同步。
- P3 songlists 远端行三动词同症（hero 自称 wears playlist grammar 却无折叠档）→ 同口径折叠 +
  行内三段内联展开 lambda 换共享 `biliPlayNextVideo/biliAddVideoToPlaylist/biliDownloadVideo`；
  `_quickSongOf`/`_playRemoteVideo` 与 video_actions 逐行重复删私有副本改调共享
  （biliPlayVideo 的 mounted 门更全，语义零变化）。
- P3 playlist `_rename` controller 悬在 await 后顺序 dispose（dialog 构造抛即泄漏；孪生
  biliPromptName 已 try/finally）→ 包 try/finally + 尾部 ref.read 前 `context.mounted` 门。
- P3 now_playing_bar tray close 裸 pop：见上 pop 族。
- 死代码：playback `hush`/`nextSong`/`previousSong`（全仓零调用）+ `BiliLyricSource.fromName`
  （其余三枚 fromName 均有消费唯它没有）删。

**hongguo**

- P2 账号页收藏/历史磁贴把「未读取」与「读取后为空」混同（读取完成空集仍回退本机数，磁贴与
  点进去的账户 tab 自相矛盾）→ `HongguoAccountListState`/`HongguoReservationsState` 增 `read`
  标记（read 成功置 true），磁贴仅在 `!read && items.isEmpty` 回退本机数；账户 tab 切换的首次
  请求条件同步改 `!read`（read 空集不再每次切 tab 重发）。
- P3 账户三 shelf（favorites/history/reservations）`refresh()` 无代次守卫（feeds/social 全带
  `_generation`，唯这三处慢答案可盖新答案）→ 平移 `int _generation` + `run != _generation` 两行模式。
- P3 `checkUpdates` 拍 walk 起点快照整表回写，覆盖步进中途的 `acknowledgeUpdates`（打开剧集徽标
  归零被下一次迭代写回复活）→ 改逐行并入当前最新表（含收尾 summary 同口径）。
- P3 `refreshProfile` 重新登录分支 `await signOut()` 后裸写错误态（并发 signIn 恰在 await 窗落地
  即被抹成登出）→ 补 `ref.mounted && state.credentials == null` 再查。
- P3 `setFavorite` 静默吞错是全文件唯一无 appLog 的 catch → 补 warning（读回语义保留）。
- P3 设置页设备身份重置一按即执行（同窗格解码器教训重置有 destructive 确认，兄弟口径不齐）→
  补 showAppConfirm（复用既有文案键，无新 i18n）。
- P3 播放页 `_load` 无在飞门（重试钮连击双请求、state 写交错；`_openEpisode` 有 `_opening` 门
  唯此前置环节漏）→ `_loading` 早退门。
- P2 open 前裸 `setVolume/setMute` 是全链唯一无失败隔离的步骤且三重冗余（PlayerConfig 已携带 +
  open 后 `step()` 已重放）→ 删前置两行（注释记录原则）。
- P3 沉浸顶栏投屏动词恒不可达：`_playUrl` 唯一来源是回环代理恒定地址，`_castUrl` loopback 守卫
  恒 null → 按钮永不渲染 → 整链死代码删（`_playUrl` 字段/赋值、`_castUrl`、`_cast`、按钮、
  `dart:io InternetAddress` 导入；守卫语义本身正确，TV 不读回环，真投屏需直连源属新能力）。
- P3 榜单筛选行 marks Wrap 定高极端组合超高——存疑不动（300px+2x 字号+marks 全满才可能触界，
  实测前不加投机裁剪）。
- P3 下载管理页整队非惰性 `ListView(children:)` → 按剧集组块 `ListView.builder`（跨剧虚拟化；
  不按行拆因 DsListSection 整组一个圆角盒，按行拆改边界半径系视觉回归风险）。
- P3 账号页 QR 卡 build 用全局 `t` getter 绕过 InheritedWidget（同函数内两种口径，语言切换
  陈旧）→ 补局部 `final t = context.t`。
- P3 账号页三条刷新行无 loading 门（模块内其它刷新入口均按 loading 禁用）→ 补齐（控制器侧
  代次守卫已上，双保险）。
- P3 搜索翻页失败 `hasMore` 落回 false 偏离本模块「one shake must not end the walk」自定约定
  （browse/latest/comments 三兄弟均刻意保留）→ 失败分支 `hasMore: held.isNotEmpty` 对齐，游标
  原样保留续走；首屏无货仍诚实空态。
- P3 弹幕层 `_onTick` 恒真三元死分支简化；评论面板 scroll 监听器永不触发（通知只从下方子树
  冒泡，两宿主的滚动视图都在监听器上方，文件 doc 已自认）——删监听器与 `_onScroll`，footer
  按钮本就是唯一可用分页（注释归实）。
- 死代码：`HongguoGenre.ofWire`、`HongguoPublicReviewPage.empty`、vendor `base64Of`/`hexOf`/
  `bytesOf`（signer 用自己的私有 `_hexOf`；decode64 保留）、downloads `taskOf`（页面走顶层
  `hongguoDownloadOf`）+ `!_items.contains(existing)` 不可达守卫（existing 系 `_items.where()`
  产出）、`HongguoDanmakuState.between`（生产零调用，测试成对删——第五轮 encode/decodeFollows
  先例）。

**跨模块（pop 族，轮次 A 留案兑现 + 同族随修）**

- bilimusic_player_page `_leave`：`canPop()` 门 + `go(RouteNames.popular)` 兜底（轮次 A 收口
  补记留案，DEVIATIONS 销案）。
- bilimusic_now_playing_bar tray close：同口径（music 同文件先例逐字对齐）。
- hongguo_player_page `_leave`：同口径（冷启动深链落 `/hongguo/series/:id/play` 唯一入口）。
- bilimusic_playlist_page `_delete` 删歌单后的页面 pop：同口径。
- **顺带修复**：`test/huya/huya_downloads_test.dart` 引用第五循环 D 轮已删的 `taskOf` 的陈旧
  用例（该轮删方法漏删测试，test 文件编译已断；本轮死代码清扫时发现，随修并如实记录）。

### 检查过但无需改动（代理报告核实后否决/留档）

- hongguo covers `ImmutableBuffer` 未 dispose 系 SDK `FileImage/MemoryImage` 同模式（codec 接管），
  代理自驳；signer/helios 队列收支平衡与 128 次 ticket 重试下限不可达，结构性边界核过无缺陷。
- hongguo downloads `total<=0` 即判完成分支不可达（自代理恒设 Content-Length）；暂停落在「字节齐
  未改名」缝隙 resume 从 0 重下系 ：925 注释已明示的既有取舍。
- bilimusic `_open`/`_loadLyrics` 代次门与 `_teardown` 收齐、`playNextFromQueue`/队列映射/shuffle
  拼接第五轮成果全部在位无回退；`remove(deleteFile:true)` 先删后 cancel 窗口仅对终态行开放不可达。
- bilimusic 播放页顶栏三档 560/420 全页面无旁路；歌词 reduce-motion 经 pure_lyric_adapter 内部
  消费 `maybeDisableAnimationsOf` 口径已覆盖；加歌弹窗长列表走 DsDialog 既有 Flexible 滚动。
- hongguo `_topStrip` 极窄窗口溢出（DEVIATIONS 第二循环 E-2）维持留案待实测；搜索结果行/trailing
  宽度算术与 recent 页 176=5 钮口径互证。
- charts 奖牌碟 28px 固定徽章内 13px 序号系物理豁免口径（第一循环 E 轮「勋章字号钉死语义化」
  既定，不随 typography 缩放）。
- i18n：hongguo 206 键/bilimusic 190 键孤儿扫描全零、双语键集对齐；裸文案仅 `'Bilibili'` 品牌兜底
  （既有豁免）。
- bilimusic 路由层 `/bilimusic/search` 深链传参缺口（第五轮留案）维持：新增顶层搜索路由属深链
  产品面扩展，不随 UI 轮自动补。
- bilimusic「下载时保存歌词文件」死设置（DEVIATIONS 第二循环 E-5）维持：实现 .lrc 或删开关均属
  产品决策。

### DEVIATIONS

- 销案 1：轮次 A（第六循环）「bilimusic 播放器 `_leave` 裸 pop」（本轮同口径修复，并追记同族
  三处随修）。
- 新留案 1：`HongguoHomeController._feed` 缓存创建时刻登录身份（换一批跨登录态旧身份走游标）。
- 复核注记 1：红果 failed 重下旧 `.part` 孤儿（第二循环 E-1）本轮控制器审计复核仍在，原案维持。

### 命令结果

- `dart run slang`：未执行（无 i18n json 改动，全部复用既有键）。
- `dart format`：本轮改动文件全量收敛（5 changed 后归零）。
- `dart analyze lib`：**No issues found!**；两个触及的 test 文件单独分析亦 No issues。

未做运行时视觉验证，等用户构建后实测。worker 身份守卫（pause/resume 连击）、磁贴 read 口径、
videoRow 折叠档、PopScope 断点落账、队列面板手势归属为可见行为变化，实测时优先核对。

## 轮次 E（第六循环）第二执行器对账收口 — 2026-12-05

提交：本条所在 commit（仅台账：DEVIATIONS 销案注记 + 本节；零代码改动）。同窗口并行执行器
主修 45792b932 在途期间，本侧不碰同文件，改走「逐项核实 + 旁路巡检」分工，对账如实如下。

### 主修 27 文件逐项核实（全部成立，零分歧）

- **两处疑点深查后排除**（本侧独立求证）：①hongguo 播放页 cast 整链删除非功能删除——播放源
  唯一出口是 `hongguoStreamProxyProvider.register(rendition)` 回环代理（player_page:683），
  `_castUrl` 的 loopback 过滤使其恒 null、按钮永不渲染，属不可达死 UI 清理，且「loopback 地址
  不出设备」的原始安全约束以注释形式保留在 open 调用点；②downloads `enqueue` 删
  `existing != null && !_items.contains(existing)` 守卫非越界引入——`existing` 恒出自
  `_items` 自身（`_items.where((item) => item.id == vid).firstOrNull`），该分支恒假，删除的
  是不可达守卫，重下载语义由 `_dropping`/`_pendingDrops` 在飞门与 failed-phase 门承接。
- 其余 25 文件（worker 身份守卫、enqueue 幽灵行、shuffle 走表收编、read 位三货架、
  checkUpdates 逐行并入、compact 折叠四宿主、PopScope 四处、死代码簇与孤儿测试成对删等）
  逐项与现行磁盘代码互证，判定与主节一致。

### 本侧旁路巡检（主修未触及的 11 文件，全部产品级零改动）

bilimusic：radio_view（loading/empty/error 三态+种子游标换一批）、song_row（620 宽塌缩+
pill Flexible）、downloads_view（指纹门缺失缓存+共享 DownloadQueueHeader）、actions（在飞
detail 去重+全链 mounted 门）、page（recent 复读卡+compact 语法）、settings_pane、eq（尾趟
dispose 冲刷 `_lastConfig` 镜像在位）、library controller；hongguo：series_page（intro
TextPainter dispose+related 生命周期版在位）、downloads_page（settings 侧合并进度/搁浅指纹）、
settings_pane（连续量程补行先例在位）。

### 本侧修复（随主修 commit 收编落地）

- `hongguo_account_state.dart:255` 文档注释 `[read]` 裸引用指向 record typedef 字段不可解析
  （comment_references info），改 `` `read` `` 反引号措辞——主修执行器落盘时收编带入其 commit，
  analyze 归零的证据之一。

### 台账

- DEVIATIONS 销案 1：第四循环轮次 E #3「hongguo 账户页 _LibraryTile 云端货架为空时回退显示
  本机计数」——主修 read 位正是该案的正确修法（未问过→回退本机数、已答空/失败→如实说零），
  本侧补收案注记（主修 commit 未及注记该案）。
- 复核不改：第四循环 E #1（错误串句化需新公共组件）与 #2（tab 切换销毁跨模块口径）原案维持。

### 命令结果

- `dart run slang`：未执行（无 i18n json 改动）。
- `dart format`：--output=none 全模块干跑核对（主修已收敛，本侧零代码改动无新增）。
- `dart analyze lib`：**No issues found!**（主修 commit 后工作树干净状态复核）。

未做运行时视觉验证，等用户构建后实测。

## 轮次 D（第六循环）：vod+huya 第六遍 — 2026-12-05

提交：本条所在 commit（16 dart + 2 i18n json + 3 生成 g.dart + 台账/留案；另 2 文件系同病灶跨模块
随迁：archive_player_page.dart 长按倍速字面量、room_more_menu.dart 自动隐藏秒数字面量）。
审查方式：5 个并行只读代理分片通读 vod_video_page(5.5k)/vod_season_page+vod_pgc(4.3k)/huya
player+三控制器(4.6k)/vod widgets+controllers(4.9k)/其余页面 18 文件(9.2k) 共 ~28.5k 行，主会话对
全部报告逐项以现行磁盘代码核实后动手。

### 修复（P1×1、P2×6、P3×14）

**vod**

- **P2** vod_season_page 完播自动续接两路径 `await _settleRouteAutoplay` 后裸 setState/身份写无
  守卫（打开途中路由遮盖回来续播的窗口页面即走即抛）→ 两处补 `_isCurrentGeneration` 复查。
- **P2** 选集浮层面板播放 tick 期间每帧全量重建全部行（500+ 话长季挂面板即 jank，第三循环留案的
  「打开即卡」面）→ 子树按自身输入缓存（`_episodesCatalogue`+`_episodesPanelCache`，键
  episodes/当前集恒等，didChangeDependencies 失效兜 locale 翻转）；行仍全量急建，
  `ensureVisible` 语义零变化，DEVIATIONS 该条销案。
- P2 vod_video_page `_drainPartOpens` 成功路径 4 连 await 后裸 `ref.read(skipHeadTail)`（dispose
  窗口抛、被外层 catch 兜成失败面）→ 读提前到循环顶部无 await 段，与 apiType 同批。
- P2 vod_video_page 画质切换 ≤5s 丢位置（第 5 轮 season 页同型修复的漏网孪生页）→ intent 增
  `resumeExplicit`，画质面板显式传当前钟点，落位不受 fresh-watch 5s 窗口钳制。
- P2 huya 换一批批次门只比 channelId 不比 setId（同 channel 双专区互串批次/页码续错，home shelves
  解析对 aggregationList 不去重 channelId）→ `HuyaBatchState` 增 setId，页面门与 exchange 的
  sameBatch/在飞守卫全部双比。
- P2 huya `seek` 迟到 reject 可把已落位的 seek 报成失败（ack 清 `_pending` 后异常落进无门分支，
  正常画面盖重试告警）→ catch 收敛为「代次/serial 门 → `_pending==null` 视为已落位早退，否则
  走恢复」，误报分支随之消亡；`open()` 失败不清 `_pending`（失败面板停续播点）核过判「提示将从
  哪续播」不修留档。
- P3 vod_season_page `_togglePlay`/`_seekTo` 裸全局 `t` 切语言陈旧 → `context.t` 前置捕获（对齐
  本文件 `_startDownload` 既有写法）。
- P3 vod_pgc `_with` 的 seasons/cursor/hasMore/loaded 四参数全仓零实参删（收窄为 loading/error/
  clearError 三参，正文 `??` 分支随删）。
- P3 vod_library `VodSavedVideo.ofVideo` 死 factory 删（全仓零调用，入藏只走 ofDetail）；
  **否决**同报告的 `VodDownloadItem.progress` 死代码判定——vod_season_page 三处真实使用
  （`_episodeDownload`/下载 pill 标签），代理漏报留档。
- P3 vod_personal_page `_drop` 与 vod_search_page 搜索历史 ✕ 补 DsTooltip（虎牙孪生两处均有，
  semanticLabel 只进读屏不渲染悬停）。
- P3 vod_uploader_page 0 投稿空态借搜索措辞（「未找到相关结果」答非所问）→ 新键
  `vod.uploaderEmptyTitle/Description` 双语（虎牙 `t.huya.uploaderEmpty*` 同款口径）。

**huya**

- **P1** 下载完成行行尾动词是禁用态死「播放」钮（`playable: phase==done` 但 actions 无 onPlay，
  共享卡 playable 分支抢先遮蔽真正可用的「打开文件」）→ 去 `playable`，done 行动词落回
  onOpenFile（vod 孪生带 onPlay 是配平的，本模块无内置播放器）。
- P2 见上：批次 setId 门、seek 迟到 reject 误报。
- P3 `HuyaBrowseController.walkInto` 死方法删（首页货架改走 openListing 后全仓零调用）+ `open()`
  里只由它产出的「货架先走进频道」反查分支随之不可达一并删。
- P3 `HuyaDownloadsController.taskOf` 死方法删（播放页走顶层 `huyaDownloadOf`）。
- P3 搜索页清空提交无路径回历史墙（vod 孪生空词回到 idle 墙）→ `_run` 空词分支置 `_word=''`。
- P3 长按倍速气泡 `'3.0x'` 与共享 `playerRateLabel` 的 `3×` 同屏两种拼法 → 共享格式器（
  archive_player_page.dart:688 同病灶随迁）。
- P3 自动隐藏秒数 `'$seconds s'` 硬编码英文单位（设置面板走 `t.settings.controlsAutoHideValue`，
  同语义两套拼法）→ 走既有键两处（room_more_menu.dart:268 同病灶随迁）。
- P3 `maxHeight` 文档承诺不存在的「模块起始清晰度偏好」→ 按现实改写（固定出厂顶 +
  HuyaVideoApi.defaultHeight，无 viewer-facing 设置）。

**i18n 卫生**

- 孤儿键清理 10 枚：vod 7（errorTitle/searchKindLiveRoom/living/likeNow/liked/description/
  downloadCancelled）+ huya 3（browse/backToBrowse/noResultsDescription），全仓（含 test）零访问、
  namespace 对象从未整体传递；**修正初判**：`huya.errorTitle` 首轮误判孤儿（grep -v l10n/ 在
  Windows 反斜杠路径失效且 head 截断真实命中），实际在用于 2 处空态已恢复——孤儿判定以
  dart analyze 为最终裁判。

### 检查过但无需改动（代理报告核实后否决/留档）

- `PlayerHandlePlayback`/`PlayerHandleLifecycle` 两处 show 导入「未使用」判定**否决**：media_core
  扩展导入，成员调用点不写扩展名，裸标识符计数=1 是假象——曾误删后 analyze 16 错即证，已恢复。
- vod_downloads `download()` 首个 await 后无 ref.mounted 门（非 autoDispose provider 恒活 + 整段
  try 兜底返回 failed outcome，纯一致性存疑不修）。
- vod_page.dart:426 过滤空分支进度条条件与主分支不一致（空态+进度叠置可能是刻意，存疑不动）。
- huya_material `_stands` 无 loading 门（重复一发幂等请求，无数据错误）；huya follow 双击乐观写
  互覆盖（favorites busy 门「注释言明取舍」同款先例）；huya_material_page initState 直触 provider
  写（唯一 watch 且首帧前，postFrame 惯例对齐属改首帧时序）。
- season 页暂停态回拖尾段 15s 内倒计时不复位（15s 容忍带系第 5 轮既定口径，是否含暂停态属产品
  决策）；`_EpisodesSection` 空列表 clamp 理论抛（三处调用点均非空门控，加死防御违背本仓死防御
  删除惯例）；跨 compact↔wide 断点丢页面滚动位（rail 已有控制器，桌面跨断点低频，共用
  PageStorageKey 跨布局恢复语义存疑）；`_jump` 对话框后裸 `widget.onOpen`（State.widget 卸载仍可
  读、落点自带 mounted 门）。
- async-gap 全链、RenderFlex 四口径、竞态代次门、错误处理接缝、硬编码色/裸英文/tooltip/SafeArea
  逐维度核过清单见各代理报告，第 5 轮 bfb2af096 修复项逐一在位无回归。

### DEVIATIONS

- 销案 2：第三循环「选集面板全量构建」（本轮缓存修复）；「vod_season_page.dart:3427 硬编码色」
  （该行已不存在，留案范围收窄注记）。
- 新留案 1：vod `clearFinished` 侧车等待与摘行的 rename→注册竞速窗（数据一致性，毫秒级窗口）。

### 命令结果

- dart run slang：成功（+2 新键 uploaderEmpty×2 双语；-10 孤儿键）。
- dart format：49 文件 3 changed + 收尾 43 文件 0 changed（全量收敛）。
- dart analyze lib：**No issues found!**
- 未做运行时视觉验证，等用户构建后实测。

## 轮次 C（第六循环）：multiview/recorder/room+iptv 第六遍 — 2026-12-05

提交：本条所在 commit（18 dart，无 i18n 改动）。本节由主执行器与并行执行器同窗口合流：收编上一
会话执行器在盘 14 文件（iptv×10 + multiview page/toolbar/wall + room_controller 三流 mounted 门），
逐项以现行磁盘代码核实判定后并入；并行执行器同窗口在 room_controller.dart 追加 async-gap 前置捕获
族（_sendDanmaku platform/danmaku、_toggleFollow follows+mounted 门、setVolume try、roomCapability
改名防遮蔽、_play plan read 包 try 接 networkFailureText）与其 _resolveLines 完整块一并随本 commit
落地（本节代记，判词为其自身注释所述）；iptv_play_page 的 140 行系 dart format 对 SafeArea 包裹
块缩进的纯 reflow（`git diff -w` 实质 9 行）。

### 修复（核实收编 14 文件 + 本会话新增 8 项）

**iptv（收编在盘，逐项核实）**

- 浏览设置/频道/EPG/源 四控制器订阅重挂（onDispose 在每次 rebuild 前执行使 cancel 后 `_changes/
  _subscription` 残留死流，`identical` 门不再触发）→ cancel 后置 null 让门重臂；groups changes
  回调补 `ref.mounted` 门（dispose 窗口事件落点写 closed notifier 抛）；setGroupHidden/
  deleteGuide/deletePlaylist 的 await 后写补 mounted 门（删除本身完成不因模块关闭转失败路径）。
- iptv_page `_takeHandoff` mounted 前置（post-frame 排队时页面已走的 defunct ref）。
- iptv_play_page 宽分支侧栏布局补 `SafeArea(top:false)`（横屏手机/竖屏平板手势条压频道条，
  桌面 inset 为零为 no-op，对齐 stacked mobile 分支）。
- iptv_sources_page 播放列表卡 `activeGuide` 补 `source.guide != null` 门（纯列表库时 epg.activeId
  为 null，裸等值使所有播放列表卡误标「使用中」）；失败图标/文字/删除菜单 danger.fill→signal/text
  按令牌语义归位。
- iptv_guide_panel 弹窗宿主 `scrollable:false` + 两宿主统一 ListView.builder 懒建（一天可数百行，
  原 DsListSection 全量急建卡开面板）+恒 Expanded（有界约束由 DsPanel sheet/share 提供，
  bilimusic_queue_panel 同款既有模式）；iptv_channel_board 复播点 warning/danger.fill→signal。
- iptv_panels `IptvIconAction` destructive 图标 danger.fill→signal（signal=无文字承载的鲜色标记）。

**multiview（收编在盘 + 本会话 3 项）**

- toolbar `_ToolbarButton`/wall `_PaneIslandButton` 死 `iconAsset`/SvgPicture 分支删（全仓零调用方，
  multiview_page 随删 flutter_svg import）。
- 本会话：wall 两处/picker 两处状态点 success.fill→signal（8/6/7px 无文字实心点，令牌契约 signal
  才是「无文字承载的状态点」）；picker 独播 6px 点/在播 7px 点同口径。

**recorder（本会话 1 项）**

- recorder_library_pane `playRecordingTake` 的 `onDeleted` 闭包 await 后裸 `ref.read` ×3 → 闭包入口
  前置捕获 tasks/library 两 notifier（文件删除的 setStopped 可等数秒，预览或整页届时已关即抛，
  对齐同文件族 recorder_page `_deleteTask` 既有先例）。

**room（收编在盘 + 并行执行器追加随并）**

- controller 三条 playback 流（state/error/handle）监听回调补 `ref.mounted` 门（模块切换拆除
  notifier 的事件落点窗口，兄弟流守卫同款）。

### 检查过但无需改动

- recorder_page/recorder_card_parts：await 后 ref/context 全数有 mounted 门或前置捕获
  （_stop/_cancelProcessing/_pickQuality/_resetAll/_confirmDeleteTake/_deleteSelectedTakes/
  _resetFolder/_openRecordingSource 逐处核过）；REC 徽章 danger.fill+onFill 文字为正确组合不动。
- room_chat_line 价格徽章 warning.fill+onFill 前景为正确组合不动；room_switcher 其余实心计数点
  2 处 fill→signal（本会话改）。
- multiview_picker 其余/wall 其余布局与溢出防护五轮已在位。

### 命令结果

- dart run slang：未执行（无 i18n 改动）。
- dart format：42 文件 3 changed（iptv_play_page SafeArea reflow 归位 + toolbar/room_controller 归位）。
- dart analyze lib：4 issues —— 全部系并行执行器在途 floating_room_player.dart（noop_primitive_
  operations `.toDouble()`，其 5 文件在途未随本 commit 暂存，留其自行收口）；本 commit 18 文件零引入。

### 双执行器对账

本 commit 暂存集 = 14 收编在盘 + 4 本会话新增文件（multiview_picker/room_switcher/
room_switcher_panel/recorder_library_pane）+ room_controller 合流块；并行执行器在途
5+ 文件（floating_room_player/player_overlay/recording_indicator/room_chat_line/room_record_tab/
recording_preview/player_surface/player_surface_pickers）未暂存，其 analyze 残留与本节如实分工。

### 并行执行器收口补记（同窗口后半批，收口 commit 落地）

审查方式：9 个并行只读代理分片通读 iptv play+zapper(6.1k)/iptv pages+views(3.4k)/iptv
controllers+data(2k)/multiview 全部(5.3k)/recorder pages(5.3k)/recorder engine+data(5.5k)/
room controller+player(4.6k)/room page+more(7k)/room chat+弹幕(2.5k) 共 ~49k 行，逐项以现行磁盘
代码核实后动手；上节与本节在同一轮次窗口内分两笔 commit（本节系其收口笔）。

**recorder 引擎与数据层（P2×3、P3×5）**

- **P2** `formatRecordingBitrate` 码率单位错 1000 倍（`bytes*8/s` 是 bit/s 却按 kbit/s 分档，
  1 Mbps 的流显示 "4.0 Gbps"）→ bps 按亿/百万/千分档（详情面板与录制卡两消费方随迁）。
- **P2** `start()` 第一失败路径 `repo.setEnded` 裸 await（store 整体失效时跳过 claim 释放与
  manager 销毁，该任务此后 start 恒 busy 直到重启）→ 包 try 对齐兄弟块；两处裸
  `unawaited(manager.dispose())` 改走 `_disposeManager(session)` 守卫封装。
- **P2** `_finalizeRecording` 的 `FfmpegDiskSpace.probe` 在 try 外（probe 抛出即 finalize 锁句柄
  泄漏、行永久钉 postProcessing、`_finalizing` 残留令修剪定时器空转）→ 本地 try/on Object，
  抛出按未知盘态保留原 warning（`_checkFreeSpace` 同款先例）。
- P3 `RecordingTasksController` watch 流三修：onDispose 置 null+identical 门补
  `_subscription==null`（iptv 四控制器同款 rebuild 死流窗）、listen 补 onError（store watch 流
  报错原为未处理 zone 错误）、`_refresh` 补 `ref.mounted` 门。
- P3 `RecordChatWriter._openFiles` 中途失败泄漏已开句柄（Windows 锁 sidecar 卡后续 take 目录
  rename）→ 新增 `_closeAll`，open 失败与写头失败两分支先清全部句柄再 rethrow。
- P3 `deleteTake` 检查与删除之间 await 缝（monitor tick 恰在缝中 start 即抽出新鲜写手目录）→
  task 存在时 `acquireRecordingClaim` 探测跨删除持有（boot 恢复 `_recoverInterruptedRow` 同法），
  拿不到即拒。
- P3 `moveStrandedTakes` 循环补逐任务 try（一次 setFinalPath 抛出中止整批且 onProgress 收尾
  不执行；rename 落地而 repoint 失败时下轮 stranded 重列自然重试）。
- P3 `_monitorKey` 补 `task.quality`（注释承诺监听「requested quality」而键里没有，质量编辑只写
  quality 不触发 immediate 重臂，新质量迟到下个 tick）。
- P3 `stallTimeoutSeconds` 模型带宽 10..600 收窄 10..300（UI 滑杆口径；备份带入 600 时旋钮钉死
  首触静默改写——restartBackoff 第五轮同型收口的最后一个漏网键）。

**recorder 页面（P2×1、P3×4）**

- **P2** `_addFromSearch` 离线重布防 waiting 行残留 `file-deleted` warning（copyWith 保旧值，
  徽标常驻+waiting 页签不命中与卡上「立即开录」自相矛盾）→ 该分支补 `warning: ''`（live 分支
  不动：文件确实已删，start 成功自会重写）。
- P3 紧凑卡状态 pill 无宽度约束（无界约束下 DsBadge 取固有宽不省略，大字级条纹出卡）→
  `Flexible` 包裹对齐同行 action/switch 先例。
- P3 `_DayHeader` 标题与摘要 pill 双无界（1.6x 字号+手机宽顶破 Expanded）→ 各套 Flexible+ellipsis。
- P3 日期列 112px 无 overflow（默认 clip 静默切掉分钟位）→ 补 ellipsis。
- P3 `_mergeStranded` 引擎异常分支 toast 误借 `cacheFailed`（合并动词自己的失败没有词）→ 新键
  `recorder.mergeFailed`（合并中断，未能全部完成 / The merge stopped early; not every take was
  brought over）双语+slang。

**room 控制器/表面/聊天（P2×1、P3×8）**

- **P2** chat 行「之前发的」标记死判据（`messageId.startsWith('local-replay-')`——全仓已无铸造点，
  现载体是 `LiveMessage.replayed` 布尔，YouTube 编解码/douyu 归档设置并经管线传递）→ 改读
  `message.replayed`，回放行恢复标记。
- P3 `toggleRecording` 的 danmaku 查找移到画质 ask 的 await 前（房间在请求途中关闭即读已释放
  ref）；`sendDanmaku` catch 内 `state.room?.ref.platform` 改 await 前捕获的 platform。
- P3 `toggleRoomAutoRecord` 的 monitor checkNow 移 await 前捕获（面板随 tab/房间关闭销毁后
  WidgetRef.read 抛）。
- P3 `PlayerPanelHost` 系 picker 锚点双卸载边角：窗口收窄使 quality/fit 钮同卸或控制条淡出后，
  host 每帧重测永不收敛且全屏不可见点击屏障吞掉画面 → `_pickerAnchor` 无锚可依时 post-frame
  一次 `_hidePicker`（面板不得比拉起它的钮活得久；`_showPicker` 复位一次性旗标）。
- P3 `RecordingIndicator` 录制红点裸 `0xFFFF0000` → `OnVideoColors.signal`（同一画面上直播红
  与录制红两种红，房间页 5 处指示随迁）。
- P3 `PlayerPanelTile` 选中墨色裸 `0xFF131519` → `OnVideoColors.menuPlate.withValues(alpha:1)`
  （menuPlate 同 RGB 的不透明复写，调色盘改动不再漏）。
- P3 悬浮小窗定位只钳屏幕边不留安全区（手机默认右下落点把 44px 拖带压进状态栏/挖孔、resize 角
  压进手势区点不到）→ 默认落点与拖拽范围按 `MediaQuery.paddingOf` 收紧（min≤max 保 clamp
  不抛；桌面 inset 零为 no-op）。
- P3 `open()` 局部 `roomProvider` 遮蔽文件顶层 notifier provider → 改名 `roomCapability`。

**iptv（收编笔已记，本笔无新增）**

### 检查过但无需改动（本笔）

- iptv 全 5 页+zapper：zapper 三列阈值/TV 头带/`_DigitOsd`/`IptvCompactChannelBar` 分档无溢出；
  Riverpod 异步缝隙逐 await 核过（`_play` isCurrent×3、`_resumeAfterRoute` 五重防护、全部 timer
  mounted 门）；guide docked 列表/recent 页尾已带 bottom inset。
- recorder 引擎数据层：finishPostProcessing 守卫放宽/boot 恢复逐行容错/fallback lease 重臂/
  rename 后 `_finalizing` 双挂/onError 覆盖面（第五轮补丁）逐一核实仍在位；其余 clamp 写读
  三带宽成对一致。
- multiview：toolbar 三档固定件宽度估算 2x 字号低于带宽下限；picker sheet/dock 滚动约束已核；
  dispose 链完整；数字键 1-9→槽 0-8 无 off-by-one。
- room：locked 透传三处 onStop 置 null、compact 预算 38px、睡眠定时器、悬浮交接活性门、
  CallbackShortcuts 嵌套（第五轮修复）全部在位；`_paidShown` LRU/play() 弃开网/`_onSiteMessage`
  门在位；switcher 换房竞态（_openEpoch/pageToken 双门）闭合；chat feed 边界标记挂持有列表最新行
  在位；AbsorbPointer 瞬断保草稿在位。
- `recording_task.needsLiveCheck` 生产零调用但有语义文档与 4 处断言测试——系模型语义契约
  非死重，保留（删则连测试契约一并消失）。
- `RecordingSettingsController` 30 个 state 透传 getter「零外部调用」报告**否决**：删除后
  `avoid_setters_without_getters` 30 发（setter 的声明读回契约），已从 HEAD 恢复——它们是
  写 API 的对称面，非死代码。
- 聊天行正文无 maxLines 上限：Twitch/YouTube/bilibili live 桌面均不截断聊天正文，截断属产品
  决策不改（屏蔽侧已有「屏蔽超长弹幕」开关可挡极端复制体）。
- iptv zapper 极窄窗（<~300px）左右胶囊理论重叠：极端尺寸+复制自房间页参照模式，不报。

### DEVIATIONS 新增（本笔 1 条）

- room 聊天面板切走 tab 即丢输入草稿：composer 是 danmaku 页签分支的内联子树，切 SC/录制/屏蔽
  页签整树销毁。瞬断（AbsorbPointer）与双 composer 场景均有处理，唯 tab 切换无草稿保留；轻量修法
  需把草稿提升到面板 State 或内存 store（草稿持久化的所有权与生命周期属交互设计决策），留案。

### 命令结果（本笔收口）

- dart run slang：成功（recorder.mergeFailed 新键双语）。
- dart format：改动目录全量收敛，0 changed（收口笔前 2 changed 已归）。
- dart analyze lib：**No issues found!**（上节留的 4 个 floating_room_player noop 残留已随
  `math.max/min` 改写清零；30 个 setter 对称 lint 经恢复 getter 清零）。

## 轮次 B（第六循环）：live 五子模块第六遍 — 2026-12-05

提交：本条所在 commit（20 dart + 2 i18n json + 3 生成 g.dart + 台账 + 留案；另收编 2 文件纯 formatter
换行归位——multiview_wall.dart `_buildAutoWall` 签名、log_settings_section.dart import 行，系在库
既有漂移，本轮 `dart format lib/modules/live` 顺带归零）。
审查方式：6 个并行只读代理分片通读 popular(2.4k)/favorites(2.8k)/history(1.4k)/areas(2.1k)/
search_page(1.7k)+search其余(1.9k) 共 ~12.3k 行，主会话对全部报告逐项以现行磁盘代码核实后动手。

### 修复（P1×2、P2×14、P3×19，另 popular 生命周期同口径 1 项）

**areas（8 项）**

- **P1** follow store 未打开时关注/取关被静默丢弃（area_follow_repository.dart `FollowedAreasController`
  toggle/remove null 分支裸返回，页面两调用方 try+toast 永不触发，注释自称「heart 不得假装按了没反应」）
  → null 时 `throw StateError`，toast 接住（第五轮 `_AreaFollowButton` 同款缺陷的分区页两入口）。
- **P1** `_refreshVisibility` 可见性收缩后 hasMore 分支不钳页码（area_rooms_controller.dart:307，
  停在深页时网格切出「暂无直播间」空态而 pager 仍高亮空页）→ 无条件 `math.min(current.page, last)`
  （popular 第五轮同款修复平移）。
- P2 areas_top_bar_actions.dart 整文件死代码（两导出函数全仓零调用，内联搜索语义已与在用
  page_inline_search 路径分叉）→ 删文件+barrel export 行（areas_inline_search provider 在
  controller，不受累）。
- P2 15 秒回前台刷新只听 paused/resumed，桌面端最小化走 hidden 永不触发（areas_page.dart:55）
  → paused||hidden（hidden 在移动端先于 paused，重复赋值无害）。
- P3 areas_controller._load await 后 `state[platform]` 判空死防御删（表项只 spread 写入永不移除、
  provider 非 autoDispose 全程存活），错误分支改用 await 前 `current.areas`（即 loading 态展示的
  同一列表，行为不变）。
- P3 `_stepCategory` 用未消毒 `_category` 求索引（目录刷新删分类后 indexOf=-1，后滑 `(−2)%n`
  落任意第三项）→ 步进前消毒回 ''，与 build 的消毒同口径。
- P3 宽屏关注视图无刷新按钮与注释「一个刷新动词服务两个视图」矛盾（窄屏无条件、宽屏
  `if (inPlatformView)`）→ 宽屏同删门，与窄屏对齐。
- P3 分类 chips 语义组标签借用平台页签的 `t.areas.allAreas`（同屏两个同名 radio 组，读屏不可分）
  → 新键 `categoriesFilter`（分区分类/Area categories）双语+slang。

**history（5 项）**

- P2 冷启动首看不入库：`HistoryController.record` 只读 `.value`，null 即静默放弃（repositoryProvider
  无启动预热，首看恰逢 openStore 在途，room_controller 的 catch 捕不到丢弃）→ null 改
  `await …Provider.future`（打开失败沿 future 抛出，正好落进现有 catch），limit 提前捕获。
- P2 限栏弹窗 save 闭包第一个 await 后裸 `ref.read`（页面销毁则上限已写而 trimTo 永不执行，恰是
  注释要避免的）→ 两个 notifier await 前捕获。
- P3 `_refreshAll` 进度回调 `total == 0` 恒假死分支删（records.isEmpty 已提前返回，total 恒
  rooms.length>0）。
- P3 `updateAll` 快照读与批量写之间毫秒级竞争可回滚刚写入的观看时刻（队列中 record 的 put 排在
  本 putAll 前）→ 开头 `await store.flush()`（注释言明只覆盖本 isolate 写链，跨窗竞争留 store 层）。
- P3 限栏弹窗保存期间 scrim/Escape 仍可关闭（上限已生效却无成功反馈，读作「没保存」）→
  `showAppDialog(dismissible: false)`，出口收敛到做了 `_saving` 门的取消/确认两钮。

**popular（7 项）**

- P2 `resize` 死代码删（全仓零调用，页大小已固化 `roomFeedRequestSize`；第五轮删 pageOf/selected
  的漏网，14 行独立页码换算随钳制规则演化只会失真）。
- P2 resume 在刷新被拒（feed loading 中）时仍无条件回卷滚动（深滚用户被拽回页 1，头钮 loading 禁用、
  错误态与 loading 互斥，唯 resume 可达）→ `_refreshPlatform` 先查 `feedOf(platform).loading` 短路。
- P3 错误/骨架面板接管网格时桌面分页条仍渲染可按（rooms 空+hasMore 初始 true→pages=2，按下即再败
  且闪换骨架）→ 浏览与内联搜索两处分页条补 `rooms.isNotEmpty` 门（重试是唯一出口）。
- P3 封面右上角红心 `danger.signal` 裸 glyph（signal 只对画布/表面承诺 3:1，不对图像；红色封面即融）
  → `_CornerButton` 增 `backdrop` 参数，红心铺 `OnVideoColors.coverMark` 软底（同文件
  _PlatformMark/_StatePill 既有口径），✕ 默认 clear 行为不变。
- P3 `_names` 的 `ref.watch` 被 picker 面板 build 期外调用（`nameOf` 经面板 build 走出本 widget，
  页面卸载面板重建即 _assertNotDisposed）→ 改 `ref.read`（sitesProvider 静态注册表，实时性由
  sitesDisplay/sitesOrder 的 watch 承担）。
- P3 `refreshVisibility` 对带隐藏房间的 feed 每次规则翻转都重发等值状态（长度判断第二式恒假）
  → skip 条件改 `listEquals(visible, feed.rooms) && visible.length == full.length`（值比较拦重发，
  保留 hidden 计数检查防新增隐藏房间不刷新角注）。
- 生命周期同口径：popular_page.dart:96 与 areas 同款只听 paused/resumed，桌面端永不触发 →
  paused||hidden（本项由 areas 报告平移，popular 代理未报但磁盘代码同型）。

**favorites（8 修 + 1 留案）**

- P2 `_observeRefresh` 把 watch 文件覆盖面收窄成手动刷新的可见切片（后台检查对切片外关注失明，
  标签过滤空切片则后台完全停摆）→ covered 改从完整关注列表计算，store 未 ready 不写文件保留旧档
  （与 `_check` 的 ready 门同口径），tracker states 仍只含本次 pass。
- P3 `follow_tags` add/rename/move 先改内存再落盘，写失败不回滚（本会话困在幽灵标签里，重试被
  nameUsable 拒「已存在」）→ 三处 try/回滚/rethrow（remove 的 finally stripTag 既定取舍不动）。
- P3 `_delete` 确认框 await 后无 mounted 门（窗格销毁 setState 未处理异常）→
  `if (!confirmed || !mounted) return;`（同文件 _edit 与 picker _removeTag 都有门）。
- P3 `_check` try 只有 finally，store 写失败成未处理异步错误 → 补 on Object + appLog warning
  （页面侧同型失败有 toast，此处后台静默记行）。
- P3 `_check` 的 keys 过滤恒真死分支删（started ⊆ fetchLiveStates(covered)，过滤只对
  _observeRefresh 有意义，保留注释）。
- P3 `namesOf` 死方法删（全仓零调用，页面自建 tagNames map 承担同职责）。
- P3 tooltip×3：_RefreshButton、follow_tag_picker 删标签钮、_TagMenu ⋮ 触发器（semanticLabel 只进
  读屏不渲染悬停，前两者有 popular/areas 同款对照，后者对齐 recorder_library_pane 先例）。
- 留案 DEVIATIONS：setTags/stripTag 不记 LAN 同步日志（数据一致性，不自动修改）。

**search（14 项）**

- P2 提交竞态：链接 A 的 resolve 在途（预算 12s）时改搜关键词 B，A 迟到的房间顶开 B 的搜索页
  → `_submitSeq` 代次令牌，`_submit`/`_openLink` 在 resolve 返回后、openRoom/commit/search 前均验
  `seq == _submitSeq`（retry action 沿旧 seq）。
- P2 `ref.onDispose(_searchCancel.cancel)` tear-off 钉死构建期旧 token（_load 每次 ask 换新 token，
  关页时在途请求跑满 12s 超时，与注释承诺相反）→ 闭包 `() => _searchCancel.cancel()`。
- P2 `_targetOf` 的 `StoragePrefs.getString` 全文件唯一未包 try 的读（闭店时整个 searchProvider
  build 抛错而非退默认 target）→ 包 try/on Object（四处兄弟读同款）。
- P2 web_search onUrlChange 只清陈旧房间条不重识别（twitch/kick/tiktok/douyin 的 SPA pushState
  搜索结果点击永不出现「检测到直播间」条）→ stale 分支 `_detect++` 后补 `_detectRoom(url)`。
- P2 `_detectRoom` 经共享 `linkToolProvider.resolve` 发布状态污染其它页面（toolbox 结果卡空字段凭空
  出卡、search 链接 chip 被无关房间满足，违背 toolbox_controllers 自己写下的「一个面的 resolve
  不得顶替另一个面」）→ LinkToolController 抽 `_walk` 共用走查，新增零发布 `peek()`，web 页改调
  （toolbox 两处仍走 resolve，行为不变）。
- P3 链接横幅「打开直播间」重复解析已解析链接且 loading/禁用分支恒不可达（showLink 门在点击瞬间
  翻假横幅闪隐）→ 门改读本页自己的 `_resolvedLinkRoom`（并堵住共享态被无关 resolve 满足的缺口，
  resolve.then 补 setState 撑横幅出现），按钮直开房间不再二次走平台。
- P3 `_viewOf` 缓存键缺平台显示顺序（设置里重排/启停平台后排序陈旧到下次搜索状态变化）→
  visibleIds() 入键（listEquals）。
- P3 筛选钮分档绕过本文件单一 narrow 变量（大字号下头部切窄、此处仍渲染 popover 带字钮）→
  `if (narrow)`。
- P3 返回本页程序化预填触发一次多余 suggest 请求（字段 onChanged 回声）→ postFrame 先种
  `_draft = query` 让回声读作无变化。
- P3 chzzk 两表口径矛盾（URL 表有网页搜索、能力表缺 webSearch:true，scope 面板网页标签不显示）
  → 能力表补 `webSearch: true`。
- P3 scope 面板把 excluded 先滤进当前 sites，保存即永久丢失隐藏平台的排除偏好（重显示后悄然回到
  all 搜索）→ 保存时 `dropped = excluded.difference(offeredIds)` 随 result 并回。
- P3 `selected` setter 全文件唯一未包 try 的写（闭店时未处理异步异常）→ 包 try/on Object。
- P3 tooltip×3：历史行 ✕、窄屏筛选钮、listChecks/globe 两图标钮（本文件与 HeadVerb 先例同款
  DsTooltip 双覆盖）。

### 核实后不改（代理发现，附理由）

- areas `ref.listenManual` 不显式 close（riverpod 3 unmount 统一关，全仓 36 处惯例）；areas_page
  `_platformName` build 期外 `ref.watch`（3.4.3 watch 无断言，推演自洽——与 search `_names` 不同，
  其调用方 _PlatformAreas 自身随页面 build 重建）；裸 `Color(0x00000000)` 壁纸透明哨兵（三处同款）；
  follow 持久化不存 parentAreaId/position（identityKey 派生，展示用已存字段）。
- history `_matches` build 路径 `ref.read(sitesProvider)`（registry 稳定 id，无过期后果）。
- popular `roomCardSummary` 空标题前导 `\n`（实际房间均带标题，理论边角）；`_epoch`/血统保持/
  Web 兜底真值表等 12 项复核在位。
- favorites busy 窗口静默丢弃（注释言明取舍，第五轮已裁决）；remove 的 finally stripTag（既定设计）。
- search scope 面板 footer `_chosen == 0` 非死代码（sites 空边界）；twitcasting/soop/kilakila URL 表
  按参考清单保留不猜改；`_SearchLayoutToggle` anchors 恒 list 系有意设计。

### 命令结果

- dart run slang：成功（areas 新键 categoriesFilter 双语）。
- dart format：156 文件 3 changed（本轮 20 dart 改动文件归一 + 收编 2 既有漂移文件，见提交说明）。
- dart analyze lib：**No issues found!**

### 未做运行时视觉验证，等用户构建后实测。

### 收口补记（并行执行器侧对账，同日）

同窗口另一执行器与本执行器并行在同一轮次 B 工作，其本侧在途 hunk 在本执行器 commit 时点一并
带入（第五循环 G 轮先例），如实并档：

- **favorites 工具栏窄口径缺 text-scale 子句**（favorites_page.dart，已随本节 commit 落地）：
  `narrow` 只问 `isNarrow`，同行 popular/areas/history/search 四页均有
  `|| AdaptiveLayoutScope.textScalerOf(context).scale(14) > 21`——大字号时不折叠动词进头部行，
  `Expanded(DsTabs)+PlatformWallButton+LayoutToggle+刷新` 同行挤压；补齐同款子句（与上节
  "筛选钮 narrow 单一变量"同文件并行改动，各自独立成立）。
- **history `record` 冷启动等待店铺打开**（history_repository.dart，已随本节 commit 落地）：
  `.value ?? await .future` 形态在 riverpod 3.4.3 下过不了空安全分析（`record` 可空接收器），
  收敛为 `await ref.read(historyRepositoryProvider.future)`（core/modifiers/future.dart:44
  `Future<ValueT>` 非空，backup_repository.dart:403 同款先例），语义与上节 "history P2×2" 第一
  项一致。
- **上会话在途 areas/history 11 文件**：本执行器逐项核实完整（调用方 try/on Object+toast 对
  throw 门、`JsonStore.flush` 接口与两实现、`current.areas` await 前捕获、total==0 由调用方
  `records.isEmpty` 门守住、`entries()` 加载已 `toLocal()`、`categoriesFilter` slang 生成与
  `areas_top_bar_actions.dart` 零引用），收编判定与上节一致，无分歧项。
- 检查过无需改动留档（本侧独立通读）：popular_page/popular_controller/room_card/room_card_menu、
  search_page 全文/search_scope/search_capability/web_search_page/room_search_picker、
  follow_tags_pane/follow_tag_picker、live_alerts（covered 现行版作用域正确）、area_rooms_page、
  history_page 全文——与上节"核实后不改"清单零冲突。

## 轮次 A（第六循环）：music 第六遍 — 2026-12-05

提交：本条所在 commit（本会话实修 6 文件 + 收编上会话在途 8 文件 + 同窗口第二执行器 7 文件与
其 2 新键 i18n，对账见下）。
审查方式：4 只只读代理全文通读其余 28 个 UI 文件（widgets×15/views×6/pages×4/music_page），
主会话对全部报告逐项以现行磁盘代码 + desen_ui 0.3.3 与本机 Flutter SDK 源码核实后动手。

### 本会话实修（6 项）

- **charts 榜单切换滚动残留**（music_charts_view.dart）：头部 `SingleChildScrollView` 与
  `MusicChartItems` 调用点均无 key，切换榜单时子树类型位置不变 Element 复用，已缓存榜单 data
  直返不走路骨架，滚到 #300 再切回仍从中段开始；补 `ValueKey('chart-head-<id>')` /
  `ValueKey('chart-items-<id>')`，切榜重建回顶。
- **搜索结果 loadMore 错误行双重水平缩进**（music_library_view.dart）：窄屏列表 padding 已含
  `inset`，错误行 Padding 再加一层，比表格头/歌曲行多一倍缩进；改垂直 padding（宽屏分页路径
  单层包裹，是对齐的对照）。
- **榜单前三序号墨色用状态色 fill**（music_widgets.dart）：#1/#2 用 `danger.fill`/`warning.fill`
  作正文墨色——desen_ui colors.dart 令牌语义 fill 是实底背景涂料、text 才是表面状态色文字且
  承诺对比度；改 `danger.text`/`warning.text`（#3 accent 既有用法不动）。
- **播放页导出歌词恒真嵌套守卫**（music_player_page.dart）：`if (!mounted) return;` 之后
  `if (mounted)` 恒真死防御，删（同文件其余 await 段无此模式）。
- **悬挂死注释两处**：music_downloads_view.dart 状态页签文案辅助已移交 shared
  `downloadStatusTabLabel`，旧 doc 悬挂在 `_previewTrack` 上方删；music_library_view.dart 文件尾
  `/// 歌单:` 系 MusicPlaylistsView 迁往 songlists 后遗留死注释删。
- 检查过无需改动：music_page（handoff 生命周期）、music_local_view（区间锚点/守卫）、
  music_mine_view、music_album/artist_page、music_eq_editor（FittedBox/Semantics/painter 常量
  相符）、lyric_panel/lyric_quick_settings/stage_panels/tag_edit（守卫与滚动约束完备）、
  music_actions/browse_links/browse_widgets/detail_hero/quality_pill/spectrum、lyric_preview
  硬编码色属悬浮窗桌面壁纸预览豁免。

### 上会话在途改动收编（8 文件，逐项核实完整后并入）

eq_center 节点行受主旁路门控（`live = eq.enabled`，删除钮保留）；settings_pane 效果行开关语义
改 `on = node.enabled`（`effectOn` 折算 amount>0.01 会令拖零即自删且开关仍读开无路可回）+
两端口弹窗 digitsOnly 输入限制 + 授权码刷新字段 `fieldLive` 生命周期门 + 设备名单 `·` 分隔 +
eqApplyFailed 归 danger.text；discover hero 搜索框 620 上限在 stretch 下经 Align 生效；
online_playlists 返回钮 DsTooltip + 收藏满 `playlistLimitReached` toast（原 null 静默读作死钮）；
playlist_card 接入房屋下拉刷新（CustomRefreshIndicator+buildDsRefreshIndicator 包 NotificationListener
外层，短列表 AlwaysScrollable）；songlists 文件导入 ref 前置捕获（逐文件 decode await 后 ref 不可问）；
eq_quick_sheet 预设 chip 省略号（自定义名不设上限）+ 两开关补 semanticLabel + bass/vocal 快捷滑杆
live 门改 `eq.enabled`（setEffect 契约 enabled:true 写回，拖动即启用免绕中心）+ 读数 FittedBox
scaleDown；now_playing_bar 传输四钮补 DsTooltip。

### 双执行器对账（同窗口第二执行器 7 文件 + i18n 2 新键，逐项核实后并入本 commit）

music_page 深链词入页即 `take()` 掉 handoff 存储（post-frame 二次接力不再覆盖 initialSearch）；
music_local_view 空库后仍可退出多选态（`|| _selecting` 门，选区开着库被清空不能困住）+ 移除文件夹
钮 DsTooltip；music_mine_view 收藏/最近清空失败 danger toast；music_actions 歌单创建 ref 前置捕获；
music_lyric_preview ticker 归一 `_syncTicker`（didChangeDependencies 响应 reduce-motion 变化，
启停收敛单一守卫）；music_tag_edit rescan ref 前置捕获；wallpaper_download_manager
`confirmClearFinished` 增可选 `description`（队列语义各异，承诺跟队列走）+ downloads_view 接线
`downloadClearEndedBody`（该队列清空含失败与已取消行，确认文案如实）+ `libraryClearFailed`/
`downloadClearEndedBody` 两新键双语。全部通过键/方法签名/slang/analyze 核验。

### 代理误报否决（留档）

- 队列面板 `_saveQueueAsPlaylist` 弹窗 field.dispose「过早 dispose debug 必现断言」——本机
  Flutter SDK change_notifier.dart removeListener 注释原文：「This method is allowed to be called
  on disposed instances…owner of this instance would be disposed a frame earlier than the
  listeners」，正是此模式；同型先例（music_actions/github_mirror/cloud_backup）一致，不修。
- 歌词预览 `_togglePlaying` 绕过 reduce-motion——第二执行器同窗口已把该文件重构成 `_syncTicker`
  归一守卫，代理读到的是改前旧版（工具缓存偏差，与播放页代理同类教训：动手前必对现行磁盘）。

### 第二执行器补记（对账快照后完成的三项，并入本 commit）

- **播放页 `_leave` 裸 `context.pop()` 深链/托盘即抛**（music_player_page.dart）：`/music/player`
  是根导航顶层路由，冷启动深链或托盘 `show`（`go(musicPlayer)`）可使其成为路由栈唯一入口，
  go_router 18 `pop()` 无路可弹直接 `throw GoError`——chevron-down 关闭钮与 Escape 均空转抛异常 →
  `canPop()` 门，兜底 `go(RouteNames.popular)` 落回应用首页；托盘 `close` 分支（now_playing_bar
  `TrayPlaybackAction.close`）同口径同修。
- **播放页顶行窄窗大字档溢出带**（music_player_page.dart）：非 compact 分支
  close 32 + modeSwitch + 菜单胶囊 64 + 窗口三键 120 + spacing 固定合计 ≈404px，textScale 1.3–1.5
  时 modeSwitch 涨 ~25px，420–430px 宽带内 Expanded 拖拽区饿死 Row 溢出数像素 → `modeSwitch()`
  包 `Flexible+FittedBox(scaleDown)`（先缩后溢，模块读数同规）。
- **手机迷你条 `_BarProgress` 拖拽每帧 seek**（music_now_playing_bar.dart）：
  `onHorizontalDragUpdate` 直调 seek——流媒体下一次拖动产生几十次网络 seek 反复重缓冲，与
  `_BarSeek`「拖动只预览、onChangeEnd 才提交」自相矛盾 → 转 ConsumerStatefulWidget，拖动只存
  `_drag` 驱动绘制，`onHorizontalDragEnd` 一次 seek，cancel 复位；顺带补 Semantics `value`
  （读屏此前只报「进度」读不到位置/总时长，对齐 DsSlider 的 value 口径）。

### 命令结果

- dart format：5 文件 2 changed（charts/library 即合规）；收编全部 dart 复跑 0 changed。
- dart run slang：成功（第二执行器 2 新键双语，生成物同步）。
- dart analyze lib：No issues found!

## 轮次 G（第五循环）：复检收口 — 2026-12-05

提交：本条所在 commit（2 文件：1 dart 补修 + 本记录；无 i18n 变更）。
审查方式：5 个并行只读代理按轮次切片逐项核对第五循环 A–E 五轮修复（每代理认领一个 commit 组，
对照现行代码逐项给「在位/缺失 + 证据」），主会话对全部报告逐项核实；F 轮由第二执行器同窗口
独立收口（605eff200），本轮不重复覆盖其文件，其在飞改动全程避让。

### A–F 复检结果：全部在位

- **A（music，1a074b282）**：11 组全在位——TEA MX 公式 (C+D)^(A+B)、QRC 翻译行百分秒右补零+60 进制、
  tx basic 判空/分类页守卫、cache 歌词静默日志、mg 数字 tryParse、kw ensureLoaded×3+热词捕获、
  local_view anchor 越界重选+end 钳制、EQ reset copyWith 只清频段、偏移微调 ±2000 钳、歌单哨兵
  私有对象+按 id 解析、s2t 词组层+九条错映射清理、tooltip×12。措辞勘误两处（非缺陷）：mg 修复对象是
  歌单详情数字字段而非封面图；钟→鐘 是修正后在位值，被清除的九条是 凌/呼/噼/嚯/坂/嵴/畲/碹/鉅。
- **B（live，6efe01a5c）**：25 项全在位——popular 内联搜索钉 rooms target/钳制 roomLastPage/双口径
  统一/四路回顶、favorites watch 三修+标签空态清除（4 键接线）、history 单删重看守卫/即时 trim/坏行
  零容错、search 横幅重置/narrow 谓词统一/searchFailureText 映射/picker persisted、areas KeyedSubtree
  滚动保持+关注失败 toast。
- **C（live/iptv，ef855b675 + 0b8a5d989）**：33 项中 32 项在位；1 项归属勘误（机制在位无回归）——
  「picker sheet whenComplete 防 _sheetOpen 卡死」实际位于 multiview_page.dart:341-361，
  ef855b675 台账原文正确，0b8a5d989 commit message 行文把它与 iptv 控制器并列。iptv 播放页 6 项
  （NoTransitionPage/zap 反转/byNumber/_routeCovered/迷你窗当前 catchup/SafeArea）、iptv 控制器 3 项、
  multiview 4 项（_save 串行队列/onDispose timer/toolbar Flexible/6·9 槽映射）、recorder 9 项、room 10 项
  全部核实。
- **D（vod/huya，bfb2af096 + a32c18d14）**：5 组 27 子点全在位——dispose 不读 ref+release 四步守卫、
  vod_video 六子点、season 五子点、huya 八子点（opened 旗标/存档门 error==null/busy 门/videoReplaced
  稳定码/三视图败门/storageKey 六轴/行高派生/didPopNext 异 uid）、下载双端八子点（206 未知总量/
  rename 夹缝按字节删/clearFinished 侧车/stops 门/boot 跟随字节/重下载 toast/inline part/共享确认）。
- **E（hongguo/bilimusic，43c88258e + fd5080a1c）**：全部在位——相关推荐 initState/didUpdateWidget 化、
  断点 episodeVid 身份比对、卡片菜单 ref 前置捕获、榜单面板 Stateful、弹幕设置按现值补行、bilimusic
  六子项、playback 六子项、official 层 12 子项（gorgon ^0xEB/末窗空窗收尾/cursor 门/_httpDateMs/
  _modelOf 包 try/_fallbackLadder 包 try/_intOf 大面积/reserve tryParse/status 归一/_counterPlus i>=8/
  device 在途去重/proxy Range tryParse）。备注（非异常）：EQ 镜像字段实名 _lastConfig 与台账
  _lastSnapshot 措辞差异，机制一致；_intOf 后残留 2 处 as num?（748/874）与「大面积替换」口径相符。

### DEVIATIONS 复检与补修（2 收口、1 注记、其余保留）

- **补修 1（收口 C-遗留#1）**：room_controller `_startPlayback` 的 `playback.play()`、`selectLine` 的
  `switchLine()`、`retry()` 三处 await 裸奔——内核竞态弃开异常（'Staged engine was abandoned
  mid-open.' 等）经 unawaited 直达 zone。按 ingest 先例补 `try/on Object` + appLog(room.player)；
  isCurrent/planEpoch 门下已提交画面走 roomHint 提示、无画面走 state.error + _openTiming fail；
  retry 只补日志（失败态已由 onError 与既有 error 表达，改写会盖掉旧判词）。
- **补修 2（收口 C-遗留#2）**：`_paidShown` 命中即 `remove..add` 刷位再做 500 上限淘汰——平台持续
  轮询的活跃付费卡片 id 不再被按插入序挤出后以 seen==false 重复上屏。
- **注记（留案保留）**：music/bilimusic 视图错误串句化案复核——错误链路在 controller 侧已 String 化，
  `networkFailureText` 类型化分发对其恒走 `'$error'` 兜底，直接包一层是空操作；真句化需新建字符串
  模式匹配器（downloadFailureText 同型）并接 12 处视图，属新公共组件口径设计，维持留案。
- 其余在案条目复核维持原状（产品/数据一致性/视觉取舍类）。F 轮第二执行器同窗口新增 TvDialogLock
  嵌套布尔锁留案（605eff200 内），与本案无交集。

### 命令结果

- dart format：room_controller.dart 1 文件 0 changed（改后即合规）。
- dart run slang：未执行（无 i18n 改动）。
- dart analyze lib：No issues found!

### 双执行器对账

本窗口第二执行器 F 轮追加收口 605eff200（22 项，settings/shared/layouts）与本轮 G 范围
（room 控制器 + 台账）零交集；其提交时点把本侧已写入工作树的 DEVIATIONS.md 收口注记
（2 收口 + 1 注记）一并带入，特此对账。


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


## 第四循环摘要（A–G） — 2026-12-05

| 轮次 | 范围/commit | 修复要点 |
|---|---|---|
| A | music 控制器层深查+UI 四遍（30 文件） | 24 项（无 P0/P1，P2×6）：控制器层守卫链、sync/歌单/EQ 面 |
| B | live 五子模块四遍（30 文件） | 32 项（P1×3、P2×6、P3×23）：世代/epoch 守卫链、6 新键双语 |
| C | multiview/recorder/room+iptv（18 文件） | 主修 16 项（P1×3、P2×4、P3×9）+ 补记 16 项（P2×3、P3×13）：页面/播放器表面/archive/浮窗 |
| D | vod/huya 四审 | 19 dart+6 i18n 由 b7132da2c 复核收编（完播回拖解锁/0s 锚点/锁定键盘白名单/refresh inflight 等）+ 剩余页面巡检 21 项（1a982b371）+ 双执行器切片对账 |
| E | hongguo/bilimusic 四审（26 文件） | 18 项（2×P2、7×P2 群组、9×P3）：hongguo_series_preview ref 泄漏、covers/dispose 面 |
| F | layouts/settings/公共组件 四审 | 20 项（1×P1、5×P2、14×P3）+ 补记 3 项（P2×2、P3×1）：DsDialog 契约/OnVideoColors 令牌 |
| G | 复检收口（11 文件） | 6 只读代理核对 A–F 六轮（37/30/33/83/17/23 处）全部在位；补修 9 项（room 快捷键锁定白名单 dispatch 时求值、vod_video 回拖 _cancelCountdown、follow_tags stripTag finally、follow_repository cancel、music_sync _port 括号感知、multiview_playback _sync ref.mounted、iptv toggleFavorite appLog、music_playlists _csvEscape 
、hongguo_episode_shelf doc 归位） |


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
