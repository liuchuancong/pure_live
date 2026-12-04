# AI_INSPECTION_LOG.md — UI 巡检轮次记录

> 每 20 分钟一轮、按 A–G 队列循环：A music · B live(popular/favorites/history/areas/search) ·
> C live(multiview/recorder/room)+iptv · D vod+huya · E hongguo+bilimusic ·
> F layouts/settings/公共组件 · G 复检收口。只保留最近有效记录：第二循环自 2026-12-04
> 轮次 A 起，其记录全文在案；第一循环各轮已压缩为文末摘要表（明细见各自 commit 与 DEVIATIONS.md）。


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

## 轮次 E（第二循环）：hongguo + bilimusic 复检 — 2026-12-04

提交：代码 a2fe64fc8（34 文件，+940/−618；本会话与并行巡检实例共同落盘，修复内容以下表为准），台账为本条所在 commit；`dart analyze lib`：No issues found!（本轮引入 3 个 info 当场清零）；新 i18n 7 键（zh/en 同步）后 `dart run slang` 成功（并行实例二次验证生成零差异；校订 commit 另移除重复孤儿键 `hongguo.deviceResetDone`，toast 实际接线为 settings 家族键）。
审查方式：4 个并行只读代理逐文件审（红果播放器页 / 红果主页+widgets / 红果其余页面+下载控制器 / bilimusic 全模块）+ 主会话逐项复核后修改。说明：部分守卫/tooltip/行高类修复由审查代理直接落盘，主会话已对每个 hunk 逐一复核（含 kBiliSongRowHeight=52 的行高推导核实）后并入本轮提交。

### 红果 hongguo（17 项）

| 文件 | 修复 |
|---|---|
| hongguo_player_page.dart:745 | **P1** `_openEpisode` 成功路径 `_settleRouteAutoplay` await 后 setState 无 mounted 守卫（退出页面窗口期抛 disposed）→ 补 `if (!mounted \|\| _disposed) return;`（同文件其余 await 后守卫齐备，唯此漏网） |
| hongguo_player_page.dart:1044/1070 | **P3** `_transportSub/_eventSub` 两路监听缺 `_boundPlayer != handle.id` 早退（换集失败释放旧 handle 后，旧事件仍会 setState 陈旧 transport；geometry 路有守卫）→ 与 geometry 对齐 |
| hongguo_player_page.dart:1301/1341 | **P3** 小窗 onClose 忽略 `duration/completed` 参数（完播标记依赖 dispose 前缓存的 `_transport.duration` 启发式，窗口里播完不算看完）→ `_saveProgress` 增加 `durationOverride`，窗口上报值优先 |
| hongguo_player_page.dart:3915 | **P3** 选集面板已看刻度 `ref.read`（面板开着进度每 5 秒落库但角标停在打开那一刻）→ `ref.watch`（_panel 在 build 路径内，合法） |
| hongguo_player_page.dart:3653/2073 | **P3** 画质/倍速/选集 picker 紧凑档与剧集栏收起钮仅 semanticLabel 无悬停 tooltip → `DsTooltip` 包裹（MediaBarButton 同款行为） |
| hongguo_player_page.dart:2128 | **P3** `_railStageFloor=420` 注释与 clamp 实际行为不符（regular 档 280 下限先赢）→ 修正注释 |
| hongguo_danmaku_layer.dart | **P2+P3** 暂停时 Ticker 满帧重绘（飞行中弹幕永不过期 → `wanted` 恒真 → CPU 常驻）且暂停瞬间 spawn 循环在右缘堆桩 → 重构：`wanted = playing()`，暂停即停泵 + 早退；恢复播放时屏上弹幕**保留冻结位置续飞**（重锚时钟不重绕）；seek 检测移入 didUpdateWidget（暂停期跳集照样丢弃不合时宜的弹幕） |
| hongguo_page.dart:1168 | **P2** 收藏-账户 tab 读取失败后错误面板无重试入口（桌面死路，页头动作也不覆盖账户 tab；PagedCardGrid 仅 onRetry!=null 才渲染按钮）→ 补 `onRetry`（refresh） |
| hongguo_page.dart:903/1543 | **P2** 收藏/历史两条批量管理底栏固定 `s8`（页面 Column 底部停靠，手机手势区压删除钮；同页滚动容器 1835/2347 已并入）→ `+ MediaQuery.paddingOf(context).bottom` |
| hongguo_page.dart:1982 | **P2** 账户页未登录面板无水平页边距（标题/表单/二维码贴屏；已登录分支有 `_hongguoPageInset`）→ 补 Padding（代理并补了滚动底 MediaQuery） |
| hongguo_page.dart:612 | **P3** 榜单冷启动兜底 `loading:false` 闪一帧空态（找剧视图同构处为 `loading:true` 骨架）→ 对齐 |
| hongguo_page.dart:2567 | **P3** `_clock` 与 `hongguoDurationText` 两套 ms→h:mm:ss 实现并存 → `_clock` 收敛为共享实现薄别名 |
| hongguo_page.dart:1366 | **P3** 历史头筛选 chips 仅按宽度分档，字号档 >1.5x 时溢出（收藏管理栏同位有 21px 上限）→ 补 `textScaler.scale(14) <= 21` 条件 |
| hongguo_page.dart:1874/1967 | **P3** 红果号拼接走硬编码全角冒号 → 新键 `accountIdValue(id)`；退出登录确认后裸 `await` 无 mounted 早退 → 补守卫 |
| hongguo_widgets.dart:810 | **P3** 榜单行名次列 36px 固定，三位名次 × 大字号档折行溢出（行高钉死）→ `FittedBox(scaleDown)+maxLines:1` |
| hongguo_widgets.dart:542 | **P3** 封面红心（取消收藏）无悬停 tooltip → `DsTooltip` |
| hongguo_comment_panel.dart:161 | **P3** vid 未就绪时评论面板整块空白 → 补 `episode.isEmpty` 静默占位文案，新键 `commentsPickEpisode` |
| hongguo_downloads_page.dart:571 | **P2** 下载管理列表底 `s16` 固定（该页非底部 tab、shell 不注入 SafeArea；剧集页同位已并接）→ `s16 + MediaQuery bottom` |
| hongguo_downloads_page.dart:436/450/839 | **P3** 每帧 5N+2N 次同步磁盘 stat（`_visible`/counts/详情各自 stat，注释自称"一 row 一 stat"自相矛盾；250ms tick 下 30+30 集 ≈ 每秒 600 次）→ build 一次 `missingAll` 全量表，`_visible`/counts/卡片 caption 全走表（`_detailsOf` 增加 `missingKnown` 入参，详情弹窗保留按需 stat） |
| hongguo_downloads_page.dart:317 | **P3** 恢复默认下载目录静默完成（同屏姊妹行均有结果反馈；既有键 `downloadDirectoryResetDone` 此前未接线）→ 完成后 success toast |
| hongguo_downloads_page.dart:163/726 | **P3** `_pickDirectory` FilePicker await 后 `ref.read` 无 mounted 早退 → 补；`_phases()` 注释与实现相悖（删除重读、暂停/继续用 build 快照+控制器二次守卫）→ 修正注释与页头过时「表格」描述 |
| hongguo_downloads.dart:1062 | **P3** 暂停与失败同帧竞态：finally 的 pause 分支把已标 failed 的行覆写成 paused 且 copyWith 抹掉 error（自动重试被静默吞）→ failed 优先：保留失败态与错误文案、取消遗留重试 Timer（尊重暂停意图，手动重试仍可用） |
| hongguo_series_page.dart:111 | **P3** `_play` 对空剧集列表无守卫（`episodes.first` 是 StateError；现调用点都有前置判断，公共入口补防线）→ `if (detail.episodes.isEmpty) return;` |
| hongguo_settings_pane.dart:237 | **P3** 重置设备静默完成（同屏解码器重置有 `decoderResetDone` 反馈）→ success toast，新键走 settings 家族 `hongguoDeviceResetDone`（与 `hongguoQuality360`/`hongguoDeviceReset` 同族） |

### B站音乐 bilimusic（15 项）

| 文件 | 修复 |
|---|---|
| bilimusic_page.dart + bilimusic_discover_view.dart + bilimusic_playback.dart | **P1** 搜索交接（handoff）静默丢失：页面用 `ref.listen` 只响应变化，从其他页签交接时 DiscoverView 在值变更后才挂载，listener 永不触发 → 词滞留 provider、搜索不执行（music/iptv 均为 listenManual+take 同构，bilimusic 是唯一漏网）→ 控制器加 `take()`（读后即清）；页面 initState listenManual+postFrame 只切视图；发现页 initState listenManual+postFrame take 并执行搜索（深链词优先并清空 handoff） |
| bilimusic_video_actions.dart:46/70/79 | **P2** `biliPlayVideo/biliPlayNextVideo/biliEnqueueVideo` await 展开后直接 `ref.read`（对照组 biliDownloadVideo 等三处有 `context.mounted`）→ 对齐补守卫 |
| bilimusic_songlists_view.dart:897/279、bilimusic_player_page.dart:124/129 | **P2** 同族守卫缺口（行内 playNext 闭包、`_playRemoteVideo`、`_playRelated/_playNextRelated`）→ 补 `context.mounted`/`mounted` |
| bilimusic_now_playing_bar.dart:84 | **P2** 托盘 close `if (_onPlayerPage && mounted)` 从左到右求值先解引用 context（悬浮条卸载后 GoRouter.of(defunct) 抛异常；:72 的 show 分支顺序是对的）→ 交换为 `mounted &&` |
| bilimusic_downloads_view.dart:216 | **P2** 下载列表底 `s16` 固定（模块内其余全部列表均为 `s24 + MediaQuery bottom`，唯此漏网）→ 对齐 |
| bilimusic_charts_view.dart:125 | **P3** 排行榜 API 成功但返回空时页面只剩标题（无空态；radio 有 `discoverRadioEmpty` 同位空态）→ 补 `DsEmptyState` + 重试，新键 `chartsEmpty` |
| bilimusic_playback.dart:770 | **P3** 未知时长（durationMs≤0）的歌 `playResumed` 恒归零续播（`position >= 0-8s` 恒真）→ durationMs>0 才做尾部判定，否则信任记忆位置 |
| bilimusic_playback.dart:755 | **P3** 随机模式 previous 到队首后跳 `_shuffle.last` 未同步 `_shufflePos`，随后 next 从头部走跳过刚落的尾部 → 置 `_shufflePos = length-1` |
| bilimusic_playback.dart:1191 | **P3** 「播完当前暂停」完成时提前 return 漏写 `recordPlay`（用户确实听完了却不进最近播放）→ 补写历史后返回 |
| bilimusic_discover_view.dart:207 | **P3** 搜索追页失败 `_hasMore=false` → footer 直接消失，中途失败无提示无重试（songlists 同位保留 hasMore）→ 失败保留 hasMore，footer 处渲染错误文案+重试钮；成功路径补 `_searchError=null` 清理 |
| bilimusic_page.dart:365 | **P3** 最近播放续播卡进度未 clamp（重展开后时长元数据变小则进度 >1；queue 面板同位有 clamp）→ `.clamp(0.0, 1.0)` |
| bilimusic_songlists_view.dart:689 | **P3** 合集磁贴副标题与段头同一文案（每个合集卡都写着段名；`ReplayCollection` 无数量字段）→ 副标题改可选并去掉（folderTile `subtitle` 参数放最后，清 lint） |
| bilimusic_downloads.dart:300 | **P3** 死代码 `recheck()` 全仓零调用（下载页「重新检查」只触发 rebuild；missing→cancelled 持久化路径永不执行）→ 删除（保守于接线：不无验证地激活状态变更路径） |
| bilimusic_video_actions.dart:247 | **P3** 死代码 `biliRankPill` 零调用 → 删除（连带清理 imports）；discover `_scroll` 挂接后无任何消费 → 移除 |
| bilimusic_queue_panel.dart + bilimusic_song_row.dart | **P3** 队列「定位当前」按硬编码 60.0/行滚动，实际行高 52（cover 40+s6×2，已核实）→ 提取共享常量 `kBiliSongRowHeight`（行高调整不再漂移）；清空队列确认后 `context.mounted` 守卫；模式按钮大字号档 Flexible+ellipsis 防溢出 |
| bilimusic_settings_pane.dart:40 | **P3** 清空历史确认后裸 `ref.read` 无 mounted 守卫 → 补 |
| bilimusic_now_playing_bar.dart:230/347/469 | **P3** 残留 `fontSize: 11` 覆盖 caption 语义字号 ×3 → 移除（对齐上轮勋章语义化方向）；队列钮/收藏钮补 `DsTooltip`（桌面悬停） |

### 上轮 E 修复复核（均在位）

bilimusic 顶栏三档 LayoutBuilder（560/420）、广播页错误态+重试、悬浮条右组弹性、勋章语义色、红果沉浸 SafeArea、跳集 cancel 对齐 secondary、解码器重置确认——本轮代理未发现回归。

### 有意不改 / 误报澄清

- **跳集 controller dispose 竞态**（episode_shelf:148）：与轮次 A 已核实结论「DsDialog 过场后才 resolve Future」冲突，沿用既有裁决不改。
- **取消收藏无确认**：B 站/YouTube 等主流做法均为即时取消，云端取消同口径不改。
- **`caption.copyWith(fontSize: 11)`**（红果 `_RailAction` 计数、bilimusic song_row）：music/live 各轮保留的最小档既定约定，非钉死缺陷。
- **评论面板骨架、图标裸尺寸 14/16、`${_wait}s` 单位、卡片裸间距**：低收益不改。
- **vod 家族同款沉浸顶栏溢出窗口**：记 DEVIATIONS（E-2）。

### 命令结果

- `dart run slang`：成功（0.33s，新键 `hongguo.commentsPickEpisode`、`hongguo.accountIdValue`、`bilimusic.chartsEmpty`、`bilimusic.relatedFailed`、`bilimusic.queueFilteredEmptyDesc`、`settings.hongguoDeviceResetDone`、`settings.downloadDirectoryResetDone`，zh/en 同步；早稿记 4 键并称 `downloadDirectoryResetDone` 为既有键，经复核实为本轮新增，校订 commit 已更正计数并移除同义孤儿键 `hongguo.deviceResetDone`）
- `dart format`（两模块）：15 changed（均为本轮改动文件的格式收敛）
- `dart analyze lib`：**No issues found!**（本轮引入的 3 个 info 当场清零）

### 说明

未做运行时视觉验证，等用户构建后实测。弹幕暂停/续飞行为、红果下载 failed 优先、搜索 handoff 接线三者属可见行为变化，实测时优先核对。

## 轮次 D（第二循环）：vod + huya 复检 — 2026-12-04

提交：da6c5548d（19 文件，+139/−28）；`dart analyze lib`：No issues found!；新 i18n 5 键（zh/en 同步）后 `dart run slang` 成功。

**vod（11 项）**

| 文件 | 修复 |
|---|---|
| vod_personal_page.dart:_remove | **P2** 历史/收藏行尾单删直接执行无确认（批量删、live 历史单删均有确认）→ `showAppConfirm(destructive: true)`，标题用既有 `historyRemove`/`favouriteRemove`，描述走新键 `historyRemoveConfirmDesc`/`favouriteRemoveConfirmDesc`，收藏确认键沿用「取消收藏」 |
| vod_personal_page.dart:_clearHistory | **P3** 确认后 `clear()` 裸跑无失败反馈 → 对齐 `_removeSelected` 的 try/catch + `saveFailed` danger toast |
| vod_personal_page.dart:385/827/890/261 | **P2** 推入页四处固定底距（历史列表 s20、稍后再看两列表 s24、批量管理栏 s8）→ `+ MediaQuery.paddingOf(context).bottom`（手势条压末行/按钮；该页非底部 tab，shell 不注入） |
| vod_downloads_page.dart:644 | **P2** 队列卡列表底 `s16` 固定 → `s24 + MediaQuery bottom`（同为推入页） |
| vod_season_page.dart:2220/2243/2291/3975 | **P2** 详情路由 `SafeArea(bottom:false)` 下四处滚动容器固定 `s24`（窄屏 stage+集数墙、宽屏 stage 列、集数侧栏、加载骨架）→ 全部 `+ MediaQuery bottom` |
| vod_video_page.dart:2548/2564/2581/2627 | **P2** 播放页 `SafeArea(bottom:false)` 下四处固定 `s24`（手机竖屏主路径、中档、宽屏 stage、rail）→ 全部 `+ MediaQuery bottom`（手势条压「加载更多」） |
| vod_video_page.dart:_clearSkipPoints | **P3** 「清除标记」（当前分P片头片尾点，持久化用户数据）直接执行 → `showAppConfirm(destructive: true)`，新键 `clearSkipPointsConfirmDesc` |
| vod_search_page.dart:630 | **P3** 搜索历史 idle 墙底 `s12` → `s24 + MediaQuery bottom`（与 feedGutter 口径一致；tab 页玻璃模式 shell 已注入、非玻璃 Scaffold 已移除，均不会双计） |
| vod_widgets.dart:564/587/786 | **P3** 封面角标（播放/弹幕数、时长胶囊、评分徽章）`fontSize: 10` 钉死 → 继承 caption（轮次 C recorder_card_parts:209 同口径） |
| vod_app_login_dialog.dart:_qrState | **P3** 取码失败（`_failure != null` 且无 url）时 QR 方块仍显无限 spinner，误导为仍在请求 → 失败显 `cloudOff` 固定墨色图标（下方已有失败文案与重试键） |
| vod_page.dart:238 | **P3** 推荐/热门 feed 空态无条件「换个关键词再试试」（无筛选时文不对题）→ 标题 `filter != null ? common.empty : vod.noResultsTitle`，描述维持 noResultsDescription |

**huya（10 项）**

| 文件 | 修复 |
|---|---|
| huya_downloads_pane.dart:212 | **P1 逻辑 bug** `huyaDetailsOf` 把 `huyaDownloadError`（error 为 null 时兜底返回「下载失败」）无条件传入详情页 `error`，`DownloadDetailsBody` 只要非空就画红色失败告警——排队/下载/暂停/完成所有健康任务打开详情都是假失败 → `task.error == null ? '' : huyaDownloadError(...)`（与 vod_downloads_page:951、hongguo 同款；行内 caption 仍只在 failed 用兜底文案，语义不变） |
| huya_video.dart:_load | **P2 逻辑 bug** `HuyaReplayController._load` 全程不置 `loading: true`：loadMore 守卫 `state.loading` 永不生效（滚动可并发重复请求）、uploader 页回放 tab 翻页无加载指示 → 入口先置位（同文件 uploader/rank 控制器同款），`open()` 去掉先置 true（避免被入口守卫吞掉），状态保留 videos/page/hasMore/loaded |
| huya_video_player_page.dart:1234/1278/1290 | **P2** 播放页 `SafeArea(bottom:false)` 下三处固定 `s24`（窄屏滚动、宽屏 rail、stage）→ `+ MediaQuery bottom` |
| huya_downloads_page.dart:141 | **P2** 队列列表底 `s16` 固定 → `s24 + MediaQuery bottom`（rail 入口推入页，shell SafeArea 只包侧栏） |
| huya_search_page.dart:219 | **P3** 搜索历史 idle 墙底 `s12` → `s24 + MediaQuery bottom`（与 vod_search 同款） |
| huya_uploader_page.dart:211 | **P3** UP 主主页 tab 列表底 `s24` 固定 → `+ MediaQuery bottom` |

### i18n

vod 命名空间新增 5 键（zh/en 同步）：`historyRemoveConfirmDesc`、`favouriteRemoveConfirmDesc`、`clearSkipPointsConfirmDesc`；`dart run slang` 成功（0.32s），translations*.g.dart 重新生成。

### 检查过、无需改动（要点）

- vod 控制器层（library/downloads/social/controller/playback_settings/card_settings/pgc/app_login）：墓碑防复活、串行化队列、generation/revision 竞态防护、文件名非法字符过滤均严密；`vod_library`/`vod_download`/`vod_media_source`/`vod_preview`/`vod_card_settings` 全文通过。
- vod_season 页开集 generation/await 守卫、countdown Timer、`_drainEpisodeOpens` 队列；搜索提交路径；`PagedCardGrid` 翻页双防抖；`PlayerOverlayPanel` 集数面板自带滚动——均正确。
- vod_video 页全部 await 后守卫（代际竞态、`_routePause`、`_fallbackDashAudio` 一致性）、`VodFoldedText` TextPainter dispose、弹窗滚动约束、顶栏 Flexible——均正确；悬浮窗 onClose 捕获 notifier 避免 dispose 后用 ref。
- 破坏性操作其余路径均有确认：下载移除/删文件/清空完成、清空搜索历史、退出登录/重置播放设置（上轮）、卡片预览重置；huya 清空已完成/删除记录/删除文件/清空搜索历史均走 showAppConfirm。
- huya 控制器（downloads 状态机、video_playback generation+seekSerial、video_page 越界防护、material 竞态守卫）通过；`huya_video_page.dart:383` 白色为 `BlendMode.dstIn` alpha 渐隐遮罩（豁免）。
- vod_widgets.dart:391/727 hover 阴影字面量 `Color(0x28000000)`：DEVIATIONS 已有跨模块既有裁决（hongguo/vod/season 两派并存），本轮不动。
- 空态/骨架/错误重试：huya `HuyaLoadPanes`、`HuyaVideoGrid` 接线齐备；网格页走 feedGutter 自带底距。

### 有意不改（沿用既有裁决）

- vod_pgc_page 空态 title `common.empty` + 分类专属 desc 配对自洽，不为对齐而对齐。
- vod_search 历史墙窄容器居中布局保留（桌面建议面形态）。

### 说明

未做运行时视觉验证，等用户构建后实测。手势条底距（14 处）与 huya 详情页假告警为可见行为变化，实测时优先核对。


## 轮次 C（第二循环）：multiview/recorder/room/iptv 复检 — 2026-12-04

**审查范围**：`lib/modules/live/multiview/`、`lib/modules/live/recorder/`、`lib/modules/live/room/`、
`lib/modules/iptv/` 全部 31+30+70+31 个文件约 49k 行；controller/engine/data 层只查 await 守卫与
逻辑 bug。第一循环 C 轮（9a83aadca）19 项修复抽查全部在位；DEVIATIONS 既有裁决（multiview 玻璃
色常量、room_bottom_panel 死代码）未动。审查方式：3 个并行只读代理逐文件审 + 主会话逐项复核
（clamp 断言语义、matches 调用点、lease 全链路、DsTime hour<24 断言等均对源码核实）。

### 修复（31 项，提交见本轮 commit）

**iptv（9 项）**

| 文件 | 修复 |
|---|---|
| iptv_play_page.dart:3269 | **P1** stackedMobile 画高 `(w*9/16).clamp(180, h*0.48)`：视口高 <375px 时下界越过上界，num.clamp 抛 ArgumentError 直接红屏（桌面小窗/分屏）→ 上界 `math.max<double>(180, h*0.48)` 兜底 |
| iptv_play_page.dart:1935 | **P3** more 面板 content 闭包内 `ref.watch(select)`：每次打开面板叠一条订阅且无重建收益 → `ref.read` |
| iptv_play_page.dart:2626 | **P3** 主控制条音量滑杆静音后仍显满格（小窗滑杆 :2148 已按 `_effectivelyMuted` 归零）→ 同一口径 `muted ? 0.0 : …` |
| iptv_import_page.dart:183 | **P3** `readAsBytes` await 后无 mounted 即 `ref.read` → 补守卫（同函数先例） |
| iptv_recent_page.dart:101 | **P3** 单条删除确认后无 `context.mounted`（兄弟 `_clear` 有）→ 对齐 |
| iptv_sources_page.dart:492 | **P3** 删除源失败（deleted=false）静默无反馈 → 补 danger toast；新键 `iptv.deleteFailed` |
| iptv_channel_board.dart:118/162 | **P3** 两处 `fontSize: 11` 钉死 → 继承 caption（轮次 B 口径） |
| iptv_channel_board.dart:242-455 | **P2** `IptvChannelBoard` + state 约 214 行全仓零引用死代码（play_page 只用同文件 CompactBar）→ 删除；孤儿 import 三枚清掉（live_cache/adaptive_layout_scope/shared），`showIptvGuide` 收窄 |

**recorder（17 项）**

| 文件 | 修复 |
|---|---|
| recorder_page.dart:78 | **P1 逻辑 bug** `_RecorderFilter.matches` 漏 `this == all`：默认「全部」只匹配 fileDeleted 行，任务页默认视图近乎恒空、计数恒错、「查看全部」按钮成空操作（自 56d89d79a 即如此）→ 前置 `this == all ||`，fileDeleted 仍只归全部（原设计保留） |
| recorder_page.dart:_deleteTask | **P3** `engine.stop` 失败返回值被忽略仍继续 remove：停止失败时行消失而捕获进程还在写盘 → 失败则 danger toast（复用 `recorderFailureText`）并中止删除 |
| recorder_page.dart:_taskCards | **P3** 无 orElse 的 `firstWhere` 极端时序抛 StateError 红屏 → `firstOrNull` + 缺行返回空（同文件 :270 先例） |
| recorder_page.dart:1753/1795/1854 | **P3** 三处 `fontSize: 11` 钉死 → 继承 caption |
| recorder_page.dart:1868 | **P3** 紧凑卡第二行 qualityButton 无弹性，长画质名溢出 → `Flexible`（同排 watch 开关同款） |
| recorder_page.dart:1376 | **P3** `recordingElapsed` 全仓零调用死函数 → 删除（连同 doc） |
| recorder_page.dart:2164/2166 | **P3** 两条被搬空函数遗留的孤儿 doc 注释 → 删除 |
| recorder_library_pane.dart:1419 | **P3** `_FileManagerRow` 固定 `height: 54` 大字号溢出 → `minHeight` 约束 |
| recorder_library_pane.dart:469 | **P2** 网格卡 extent 的 footer 86px 定高，大字号裁切 → `+ textScaler.scale(86)` |
| recorder_library_pane.dart:1463/1503/1661 | **P3** 三处 `fontSize: 11` 钉死 → 继承 caption |
| recorder_library_pane.dart:1710 | **P3** 行尾 ⋮ 菜单无 tooltip（同宿主播放/文件夹按钮都有）→ `DsTooltip(t.common.more)` |
| recorder_library_pane.dart:1730 | **P3** 行菜单「选中本行」误用 `selectAll` 文案 → 新键 `recorder.selectRow`（选中本行/Select this row） |
| recorder_card_parts.dart:209 | **P3** 封面时长角标 `fontSize: 11` 钉死 → 继承 caption |
| recorder_search_handoff.dart:30 | **P3** `RecorderCenterTab.check` 枚举值零引用 → 删除 |
| recording_library.dart:402-564 | **P3** `RecordingBrowseLevel`/`RecordingEntry`/`recordingEntriesFor`/`takesUnder` 约 163 行全仓零引用死段 → 删除（`recordingTakeOfDay` 有真实调用方，保留） |
| recorder_engine.dart:854/1963 | **P2** 租约预取永不命中：`_armLeasePrefetch` 把 `leasedFromUrl` 覆写成新地址，`_refreshTake` 拿它对比仍是旧地址的 `source.value` 恒假——预取的流从不被无缝换址消费，回退完整 resolve（与两处注释声明的意图矛盾）→ 新字段 `prefetchedForUrl` 单独锚定「预取为哪个地址而铸」，消费守卫改用它；两处注释同步 |
| recording_settings.dart | 复核：`build()` 不回读 pollingEnabled/autoStartOnBoot 系源码注释明示的刻意设计（页面已无开关，恒为默认 true），不改 |

**multiview（3 项）**

| 文件 | 修复 |
|---|---|
| multiview_toolbar.dart:82 | **P3** countBadge 固定 `height: 26` 大字号溢出 → minHeight |
| multiview_picker.dart:409 | **P3** 「仅看直播」chip 固定 `height: 26` → minHeight |
| multiview_picker.dart:520/903 | **P3** 平台 chip 轨道固定 `height: 30` 大字号裁切 → `textScaler.scale(30)`；`_formatViewers` 本地拼 `'w'` 孤例 → 复用共享 `AudienceFormat.format`（popular/room_switcher/huya 同口径） |

**room（5 项）**

| 文件 | 修复 |
|---|---|
| player_surface.dart:1240 | **P2** 播放统计浮层不避让停靠聊天列（TV theatre / cinemaLandscape 抽屉打开时面板压在聊天文字上且拦截该角指针）→ end 并接 `controlBarEndInset`（与控制条同一让位规则） |
| player_surface.dart:774 + player_surface_pickers.dart:150-171 | **P3** `roomStreamPickerAskProvider`/controller/enum/`ref.listen` 整套「窄条 more 菜单回请弹层」机制全仓零调用（`.ask(` 无任何调用方）→ 删除 |
| floating_room_player.dart:247 | **P2** build 不 watch `playback.playing`，而 `_chromeVisible` 依赖它：tray/媒体键外部暂停不触发重建，小窗 chrome 保持隐藏 → 补 `ref.listen(select playing)` |
| room_record_tab.dart:654 | **P3** 非 hover 态 ⋯ 按钮无 tooltip（同排删除按钮有）→ `DsTooltip` |
| room_chat_composer.dart:97 | **P3** 两种形态发送键空文本也可点、按下静默早退 → `ValueListenableBuilder(_field)` 依 trim 非空禁用 |

### 检查过、有意不改（要点）

- iptv：zapper 三档列宽/行高缩放、page 定时器守卫、panels syncAll 守卫、guide_panel docked 底距、
  两个 import pane 状态机、reminders/sources 等 12 个 controller 全部无 context-after-await；
  硬编码色仅剩 6 处透明占位。
- room：`PlayerTopTools.onWake` 缺省仅剩 portrait 静态顶栏一个调用方，该栏挂在页面自身 Stack、
  不在 surface 自动隐藏机制内，缺省无害；room_details 两个 1s Timer 各自 dispose 正确、合并属
  重构非微修；硬编码色仅剩 tier 徽章渐变与封面 scrim（豁免档）。
- recorder：`_timeOf` 把存储的 1440（24:00）显示成 23:59 是 `DsTime` 的 `hour < 24` 断言下的
  唯一合法表示，保存值不受影响；`formatRecordingBitrate` 归属调整无行为收益，不动。
- multiview：墙底色 `0xFF0A0C10` 与 `OnVideoColors.ground`（纯黑）值不同，与既有玻璃色裁决同一
  口径——刻意调校、离线无法验证观感，记入 DEVIATIONS。

### 新增 DEVIATIONS（2 条）

multiview 墙底色常量与 OnVideoColors.ground 并存；聊天列宽死偏好链（provider/存储键/备份行/
Slang 键全链路零消费，接线是可见布局变更、删除涉备份 schema——记录待人工决策）。

### i18n

新增 2 键（zh/en 同步）：`iptv.deleteFailed`、`recorder.selectRow`；`dart run slang` 重新生成
translations*.g.dart。

### 命令结果

- `dart run slang`：成功（0.31s）
- `dart format`（18 个本轮文件）：1 changed（toolbar minHeight 收敛），补修 3 个 analyze 问题后 0 changed
- `dart analyze lib`：**No issues found!**（本轮引入的 3 个问题——clamp num 类型、两处 cascade——当场清零）

### 说明

未做运行时视觉验证，等用户构建后实测。recorder 默认过滤器视图（P1）、iptv 小窗音量滑杆、
统计浮层避让、租约预取消费四处属行为变化，实测时优先核对。

---

## 轮次 B（第二循环）：live 五子模块复检 — 2026-12-04

**审查范围**：`lib/modules/live/` popular/favorites/history/areas/search 五子模块 UI 层约 11.4k 行
（search_page 1610、history_page 925、room_card 871、areas_page 731、popular_page 684、
favorites_page 635 等）；controllers/data/alerts 逻辑层不在范围。上一循环 B 轮仅 1 项
（fc12adc74 搜索徽章字号），F 轮 feedGutter/hiddenNote/分页行底距修复均复核在位。
审查方式：3 个并行只读代理逐文件审 + 主会话逐项复核验证后才修改；riverpod 3.3.2
`ref.read` disposed 后抛错经 consumer.dart 源码核实。公共交互组件自 G 轮（8bd91e382）
全量复审后零改动，本轮顺带检查通过。

### 修复（13 项，提交 ab9e1a9a8）

| 文件 | 修复 |
|---|---|
| popular/popular_page.dart:358 | **P3** 宽档 onLoadMore await 后无守卫即 `ref.read`+`jumpTo`（请求在飞时退出页面抛 disposed，同文件分页 onChanged 有 `if (mounted)` 先例）→ 补 `if (!mounted) return` |
| popular/popular_page.dart:622 | **P3** `_InlineSearchFeed` onLoadMore 同型（`_showPage` 返回后触碰已 dispose 的 `_scroll`）→ 同补 |
| popular/room_card_menu.dart:111 | **P3** `_setTags` 确认弹窗后 `ref.read` 先于 mounted 检查（弹窗期间宿主页销毁，守卫错后一个 await）→ 合并为 `if (!follow ‖ !context.mounted) return` |
| areas/pages/area_rooms_page.dart:233 | **P2** 分页行底距固定 s12（同文件 hiddenNote :122 与 popular 两分页行均已 `math.max`，唯此漏网）→ `math.max(s12, MediaQuery.bottom)` |
| areas/pages/area_rooms_page.dart:179 | **P3** onLoadMore 同型缺守卫 → 同补 |
| favorites/pages/follow_tags_pane.dart:30 | **P2** `_run` 吞错后 `_delete` 无条件弹「已删除标签」——删除失败时先后出现 danger toast 与成功 toast，破坏性操作报假成功 → `_run` 改返 `bool`（onPin/onReorder 两调用点不受影响），成功才弹 |
| favorites/widgets/follow_tag_picker.dart:49 | **P3** `_selected` getter 内 `ref.watch` 被 `_toggle/_add` 异步回调调用（riverpod watch 仅限 build 契约误用）→ 拆 `_selectedOf(rooms)` 纯读快照：build 传 `ref.watch`、回调传 `ref.read` |
| favorites/widgets/follow_tag_picker.dart:58 | **P2** 勾选读-改-写竞态：快速连点两个 checkbox 同取一快照，后次 `setTags` 整体覆盖前次（同目录 pane 与 history_page 均 `_busy` 串行，此处缺口）→ `_busy` 窗口 + `_write` 包裹（in-flight 点击丢弃，同 pane 惯例） |
| favorites/widgets/follow_tag_picker.dart:61/71/91 | **P2** `setTags/add/remove` 三处裸 await 无错误处理（存储抛错即未处理异步异常，界面无反馈）→ 统一 `_write` 内 `on Object` + danger toast `tagSaveFailed`（同模块惯例键） |
| history/history_page.dart:304 | **P2** 主列表（内容 slivers，非已修的 :118 骨架/:336 分页）收尾 spacer 固定 s24，手势条/玻璃胶囊压最后一行 → `s24 + MediaQuery.bottom` |
| search/search_page.dart:892 | **P3** `_openScope` 持久化 `save()`（真实 IO）后无 mounted 重查即 `ref.read`（同文件 `_openLink/_openWebSearch/_clearHistory` 均有守卫）→ 补 |
| search/search_page.dart:1172 | **P2** 整体失败态（cloudOff+错误描述+重试）标题用空态文案 `t.common.empty`（「这里还没有内容」），语义错位；search 命名空间无通用失败标题 → 新键 `searchFailed`（zh「搜索失败」/en "Search failed"），与 `webSearchFailed` 平行 |
| search/room_search_picker.dart:107 | **P2 逻辑一致性** picker 平台列表漏掉 search_page:202-208 同数据源的 `isRetired`/`requiresNativeTls` 两过滤（注册表 `all` 不滤），tab 会提供必败 scope → 补齐同款谓词 + watch `nativeTlsPlatformsProvider` |
| search/search_page.dart:742 | **P3** 观众口径（metric/policy）`ref.read` 参与 `_sortRooms`，且未入 `_viewOf` 缓存键：同窗改口径时卡片人数刷新（card 自己 watch）而排序停留旧口径 → build 期 `ref.watch` 后作参传入 `_viewOf/_sortRooms`，并入缓存键四字段 |
| search/search_page.dart:220/858 | **P3** 失败横幅与主播覆盖行 `join('、')` 英文环境渲染中文顿号（F 轮 twitch 语言摘要已立 locale 分支先例）→ 顶层 `localeListJoiner` getter（zh '、'/en ', '）两处共用 |

### i18n

新增 1 键（zh/en 同步）：`search.searchFailed`；`dart run slang` 重新生成 translations*.g.dart。

### 检查过、无需改动（要点）

- search：300ms 建议防抖与 dispose 取消、scope 切换重跑当前词、`_viewOf` 以 SearchState record
  相等作缓存键、失败横幅 key 化记忆关闭、TV 输入走 TvInputField、webview 房间识别 generation
  防旧盖新、三套骨架/错误/空/hidden-offline 专用空态齐全；`_TargetSegments` 仅出现在宽档；
  `fontSize` 零字面量、零硬编码色（web_search_page 全语义色）。
- popular/areas：房卡封面区全 `OnVideoColors`（on-video 豁免）、`_RemoveButton` 信息区正确切
  textMuted；分区关注心形只显示已关注态、菜单 heartPlus/heartMinus 区分动作、桌面分页 loading
  丢弃翻页点击、resume 15 秒刷新；四态齐全且 area_rooms `state == null` 区分骨架与深链失败。
- favorites/history：live 历史单删基线=已确认（:494-502 destructive+房间名描述），与 hongguo 一致；
  清空历史区分过滤与否；favorites 走 PagedCardGrid→feedGutter 自动含底距；listMainAxisExtent 的
  textScaler 缩放 favorites（kit 内）/history（手动 :251）两口径一致；全部 await 点守卫逐一核查无漏。
- 弹窗/面板：`_SearchFilterPanel`（AppPanel scrollable）、`_pickWebSearchPlatform`（自带滚动）、
  history_limit_dialog（DsDialog 兜底）、follow_tag_picker（DsPanel 消费 bottom inset 并对子树
  removePadding，s16 底距不属清单 6 情形）均安全。
- 附注不计项：`_watchClock` 'HH:mm'/'MM-dd' 数字格式（数值豁免档，国际化取裁待人工）；follow_tags_pane
  复用 `t.recorder.menuMore`（语义无误）；favorites :515 空 onLoadMore 占位（hasMore:false）。

### 命令结果

- `dart run slang`：成功（0.31s）
- `dart format lib/modules/live lib/l10n`：15 changed，其中 14 个非本轮文件为既有格式漂移已
  `git checkout` 还原出提交（areas_page/favorites_page/multiview×3/room×8/search_scope/
  web_search_page/log_settings_section）
- `dart analyze lib`：**No issues found!**

### 说明

未做运行时视觉验证，等用户构建后实测。本轮无桌面可见像素级大改（一处底距、一处失败态标题），
实测时优先核对标签选择器连点不丢勾、删标签失败不再报假成功。

---

## 轮次 A（第二循环）：music 复检 — 2026-12-04

**审查范围**：`lib/modules/music/` UI 层 30 文件约 17k 行（pages/views/widgets + music_page.dart），
controller/source 纯逻辑层不在范围。上一循环 A 轮（b0d4e15d9）15 项与 F 轮两处底距均已复核在位。
审查方式：3 个并行只读代理逐文件审（settings/EQ 组、views 组、widgets/播放器组）+ 主会话逐项
复核后才修改；对 `SettingsConfigRow` 槽位钳制、`DsButton` 无内置 tooltip、`ChipFace` 弹性等
跨文件事实均对源码核实。

### 修复（20 项，提交 4643d8c3f）

| 文件 | 修复 |
|---|---|
| pages/music_settings_pane.dart:1732 | **P2** EQ 预设下拉的「自定义」是常驻死选项（onChanged 无该分支，点了静默无反应）→ 仅当前值确为手工调校时作为回显项出现 |
| pages/music_settings_pane.dart:1749 | **P3** `id == 'flat'` 重置分支不可达（内置预设循环先命中 'flat'）→ 删除；整体重置已有独立确认行 |
| pages/music_settings_pane.dart:1836 | **P3** `_PreampField` 硬编码 `-12`/`18`（实为 kMusicEqMinPreamp/Max，漂移即静默映射错）→ 改用导出常量；内层 `SizedBox(width:220)` 恒被槽位 200 钳制 → 删除 |
| pages/music_eq_center_page.dart:1109 | **P3** `_CompareButton` held 中页面被关（路由弹出/快捷键离开）EQ 链永远旁路 → dispose 时 `_held` 则交回 bypass |
| pages/music_settings_pane.dart:1366 | **P3** 描边色板 `0xFF1E293B`（深灰）与 `0xFF9CA3AF`（灰）读屏都念「灰色」无法区分 → 新键 `desktopLyricColorSlate`（深灰/Dark gray） |
| pages/music_eq_editor.dart:113 | **P3** 频段语义标签 "16k Hz" 单位混写 → kHz/Hz 分档（节点编辑器同款形式） |
| widgets/music_widgets.dart:732 | **P2 逻辑 bug** `musicFileNameOf` 正则 `[\/]` 只匹配正斜杠，Windows 下载行/本地行整路径上屏 → `[\/]` 双分隔符 |
| widgets/music_now_playing_bar.dart:690 | **P2** 展开档右组 sleepChip 刚性（左组有 Flexible+注释，右组忘了同一规则），1020–1150px 档 + 睡眠激活溢出 → `Flexible(child: sleepChip())` |
| pages/music_player_page.dart:562 | **P3** `_exportLyric` await 后 `ref.read` 无 mounted 检查（页面关闭窗口期抛 disposed）→ 补 `if (!mounted) return` |
| widgets/music_tag_edit.dart:215 | **P3** `_matchPicture` 网络往返后 `ref.read` 无 mounted 检查 → 补检查（`_matchLyric` 同款先例） |
| widgets/music_lyric_preview.dart:506/540 | **P3** 悬浮条预览时间标签 `fontSize:10`（低于最小档 11）→ 11；胶囊预览 Row 无弹性会剪裁 → `FittedBox(scaleDown)`（同宿主歌词台同款） |
| widgets/music_now_playing_bar.dart | **P3** 播放条 icon 按钮（收藏/评论/音效/歌词/静音/输出）无 hover tooltip，违反同模块队列面板明文约定 → `DsTooltip` 包裹（message 同 semanticLabel，6 处） |
| views/music_discover_view.dart:422 | **P2** 精选歌单横滑 shelf 固定高 256，字号档 >1.13 即每卡溢出 → `164 + musicPlaylistInfoHeight(context)` 动态高（占位同步，防跳变） |
| views/music_discover_view.dart:668 | **P2** 最近播放网格 `mainAxisExtent: 56` 固定，2.0 字号档溢出 → `math.max(56, textScaler.scale(56))`（card_grid 同款模式） |
| views/music_discover_view.dart:454/502 | **P3** 排行榜两 shelf 空态用通用 `t.common.empty`，与歌单 shelf 专用文案不一致 → 新键 `discoverChartsEmpty`（当前音源暂无上榜歌曲） |
| views/music_charts_view.dart:303 | **P2** 榜单表底距为 0（玻璃模式最后一行被悬浮胶囊压住）→ `s24 + MediaQuery.bottom` |
| views/music_library_view.dart:345/445/477/626 | **P2** 历史/窄结果/宽分页结果/联想提示四列表固定底 `s16` → `s24 + MediaQuery.bottom`；两张裸结果表加页 gutter（与同页 resultsHead 对齐，charts/mine 同款） |
| views/music_songlists_view.dart:992 | **P2** 歌单详情曲表固定底 `s16` → `s24 + MediaQuery.bottom` + 页 gutter（与详情头对齐） |
| views/music_online_playlists_view.dart:714 | **P2** 在线详情曲表固定底 `s16` → `s24 + MediaQuery.bottom`（已有横向 inset） |
| views/music_local_view.dart:339 | **P2** 本地表固定底 `s16` → `s24 + MediaQuery.bottom` + 页 gutter（Play All 行去掉自带横向 inset 改由容器统一）；:257 死三元 `root.trim().isEmpty ? root : root` → `p.basename(root)` |
| views/music_mine_view.dart:230 / views/music_downloads_view.dart:309 | **P2** 我的页收尾 spacer 与下载卡列表固定底 → `s24 + MediaQuery.bottom` |
| views/music_songlists_view.dart:514 | **P3** 批量移除所选（一次点掉 N 行）无确认，同菜单清空/删单均确认 → `showAppConfirm(destructive: true)`，新键 `selectionRemoveConfirmTitle/Desc` |
| l10n selectionInvert | **P3** zh「反选」承诺反选实为清空（en 已是 Select none）→ 键更名 `selectionClear`「取消全选」，两处调用点与注释同步 |

### i18n

新增 4 键（zh/en 同步）：`music.desktopLyricColorSlate`、`music.discoverChartsEmpty`、
`music.selectionRemoveConfirmTitle(count)`、`music.selectionRemoveConfirmDesc`；
更名 1 键：`selectionInvert` → `selectionClear`；`dart run slang` 重新生成 translations*.g.dart。

### 检查过、无需改动（要点）

- settings/EQ 组：全部 await 有 mounted/context.mounted 守卫；弹窗 maxHeight+滚动齐全；重置类确认齐全；
  `controlWidth` 全走响应式槽位；`ChipFace` 对长预设名自带 Flexible+ellipsis。
- views 组：无 fontSize≤10；硬编码色全在豁免档；`_DuplicateTracksDialog` 360px 列表自带滚动；
  `field.dispose()` 在 showAppDialog future 后安全（DsDialog 过场后才 resolve，对 kit 源码核实）；
  library 搜索失败 `searchFailed` 为真搜索语义，保留。
- widgets/播放器组：动画/订阅/Ticker 全部 dispose；±100ms/±10ms 微调项保留 ms 原文案
  （`_offsetLabel` 对 10ms 会产出 "-0.0s"，且 lx-music 参考实现即 ±10/±100ms）；行槽位/手势/焦点链健康。

### 有意不改（沿用既有裁决）

- 队列「清除已播/清除不可用」无确认：E 轮已裁决与 bilimusic 保持两模块一致，本轮不再单方面加。
- 桌面歌词样例歌词/拼音保持中文演示数据（拼音罗马音只对中文成立，属功能演示数据而非 UI 文案）。
- `_takeHandoff` mounted 顺序、lyric_preview 字号两处主会话自审微修一并入本次提交。

### 命令结果

- `dart run slang`：成功（0.31s）
- `dart format`（17 个本轮文件）：4 changed（均为本轮改动文件的格式收敛）
- `dart analyze lib`：**No issues found!**（本轮引入的 4 个问题当场清零）

### 说明

未做运行时视觉验证，等用户构建后实测。discover shelf 动态高、表格 gutter 对齐、tooltip 遮挡
三者属可见像素变化，实测时优先核对。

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

