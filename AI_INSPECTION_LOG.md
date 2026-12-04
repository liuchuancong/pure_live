# AI_INSPECTION_LOG.md — UI 巡检轮次记录

> 每 20 分钟一轮、按 A–G 队列循环：A music · B live(popular/favorites/history/areas/search) ·
> C live(multiview/recorder/room)+iptv · D vod+huya · E hongguo+bilimusic ·
> F layouts/settings/公共组件 · G 复检收口。只保留最近有效记录。

## 轮次 E：hongguo（红果短剧）+ bilimusic（B站音乐） — 2026-12-04

**审查范围**：`lib/modules/hongguo/` pages 5 + widgets 8 文件、`lib/modules/bilimusic/` pages 4 +
views 10 文件，另涉共享 `MusicRowPill`；controller/official 纯逻辑层不在 UI 范围，约 19k 行 UI。
公共组件复查：`PageLayoutScope`/`app_dialog.dart` 自轮次 C 后无变化，健康。
审查方式：3 个并行只读代理逐文件审 + 主会话逐项复核验证后才修改。

### 修复（21 项，提交见 git log）

| 文件 | 修复 |
|---|---|
| pages/bilimusic_player_page.dart | **P1** 顶栏 Row 无任何弹性：返回胶囊+音质胶囊+歌词源胶囊（`Text` 无界增长）+右侧 6 按钮（≈264px）+窗口按钮，手机 360px 必溢出、桌面 300px 地板更甚 → 重构为 `LayoutBuilder` 三档：≥560 全量 6 按钮单 pill；<560 收藏+队列保留座位、EQ/睡眠/下载/加歌单/音质收进 overflow 菜单；<420 收窄为收藏+菜单（画窗口按钮时菜单独占全部动词，音质转 checked 菜单项）；歌词源胶囊包 `Flexible`+ellipsis（歌名可任意长）。另：facts 错误行 `maxLines` 1→3（网络错误长文案可读） |
| views/bilimusic_now_playing_bar.dart | ① **P2** `soundEnd` 右组刚性溢出（对照 music 基线同位置先例注释）：音量滑杆 `SizedBox(84)` → `Flexible(ConstrainedBox(maxWidth: 84))`；睡眠 chip 包 `Flexible`+文本 ellipsis；时钟文本包 `Flexible+FittedBox(scaleDown)`——1020–1150 宽度档 + 睡眠激活不再溢出 ② quality pill `fontSize: 10` 钉死（低于最小档 11）→ 去钉死继承 caption |
| views/bilimusic_charts_view.dart | `_medalDisc` 奖牌徽章硬编码白 `Color(0xFFFFFFFF)` 两处：数字白字在 danger/warning/accent 亮色填充上浅色主题对比度不足（multiview 同款先例）→ `danger.onFill`/`warning.onFill`/`onAccent` 语义墨色；描边圈 `0.85` 白 → `OnVideoColors.foreground.withValues(alpha: 0.85)`（渲染值不变，纯常量一致性）；榜单失败空态标题 `searchFailed` → 新键 `loadFailed` |
| views/bilimusic_songlists_view.dart | 稍后再看/收藏夹/合集加载失败空态标题 `searchFailed`（"搜索失败"语义错位，×2）→ `loadFailed`；3 处滚动列表固定底 `s24` 补 `MediaQuery.paddingOf(context).bottom` |
| views/bilimusic_discover_view.dart | 推荐流失败空态标题 `searchFailed` → `loadFailed`（搜索失败态 479 行是真搜索，保留原键）；2 处列表底 `s24` 补手势条 inset |
| views/bilimusic_radio_view.dart | **静默失败**：种子 feed 与 related 拉取异常只清 loading 无任何反馈，用户点「换一批」无响应 → 补 `_error` 状态 + `DsEmptyState(loadFailed + 重试)`（对齐 charts 同款模式）；空态自绘 Container+Row → `DsEmptyState`（视图族形态一致）；列表底 `s24` 补 inset |
| views/bilimusic_queue_panel.dart | 工具行计数文本（"显示 3 / 120 首"）无弹性，窄面板与模式按钮+3 图标键同排溢出 → 包 `Flexible`+ellipsis |
| pages/bilimusic_page.dart | ① recent 行 4 个尾按钮全宽度常显，与同模块 playlist 页 <560 折叠 overflow 菜单形态不一致 → 对齐同款 compact 分档（表头 trailingWidth 同步 36/140）② `_resumeCard` 语义标签误用设置项文案 `settingsResumePlayback`（读屏把歌曲卡读成"续播设置"）→ 歌名+续播时刻组合标签 ③ recent 列表底 `s24` 补 inset |
| pages/bilimusic_playlist_page.dart | 宽档表头 `trailingWidth: 104` 与实际 5 按钮（5×32+4×4=176px）错位，表头列与数据列不对齐 → 176；列表底 `s24` 补 inset（推入路由，手势条直接压尾行） |
| pages/hongguo_player_page.dart | **P2** 沉浸分支（portrait/系统全屏/窗口全屏/PIP 共用）Scaffold body 无 SafeArea，`_topStrip`/动作列/解锁 pill/错误卡贴 raw top 边缘，刘海压住 → `SafeArea(bottom: false)` 包 body（对齐轮次 D huya 同款先例；桌面 padding=0 无变化；画面保持底边贴边） |
| pages/hongguo_series_page.dart | 推入式详情页 `SingleChildScrollView` 底部固定 `s24`，手势条压最后一行评论 → 补 `MediaQuery.paddingOf(context).bottom` |
| pages/hongguo_settings_pane.dart | 「解码器教训」重置一键清空学习数据无确认 → 补 `showAppConfirm(destructive: true)`（缓存/重置类项目基线；新键 `decoderLessonsResetDesc`） |
| pages/hongguo_page.dart | 历史单条删除（菜单+行尾按钮，3 入口）直接删仅 toast，而同页清空/批量删均确认，与 live history 单删基线不一致 → `_removeRow` 补 `showAppConfirm(destructive: true)`（复用现有 `historyRemove/Desc` 键，无新增 i18n） |
| widgets/hongguo_episode_shelf.dart | 跳集对话框 cancel 用 `ghost`（全库 31/34 的 cancel 用 secondary）→ 对齐 secondary |
| widgets/hongguo_phone_sign_in.dart | 发送/验证失败直接上屏原始异常串 → 走模块既有 `hongguoFailureText` 映射（typed failure 显示人话，未知仍回退原串） |
| shared/music/music_row_pills.dart | 共享行徽章 `fontSize: 10` 钉死（两音乐模块的 分P/已下载/续播 徽章全经它渲染，低于最小档）→ 继承 overline + w600 |

### i18n

新增 2 键（zh/en 同步）：`bilimusic.loadFailed`（加载失败 / Couldn't load）、
`hongguo.decoderLessonsResetDesc(count)`；`dart run slang` 重新生成 translations*.g.dart。

### 检查过、无需改动（要点）

- bilimusic：`biliVideoRow` 4 键表头 140 对齐正确；加入歌单弹窗 DsDialog 内部滚动兜底、EQ/睡眠面板 `scrollable: true`、队列面板 90% 视高钳制；下载行删除/删文件/清空已完成/删歌单/清空队列确认齐全；触屏可达性（trailing 常显、封面 hover 由整行 press 兜底、⋮ 常显）优于 music 已修基线；inset 全走 `PageLayoutScope.insetOf`；空态 title/desc 全部异句；`'Bilibili'/'AUTO'/'192K'` 为品牌/制式豁免。
- hongguo：播放器 `fit` 已接全局画面比例（2508）、`PlayerIdleProgress` 在位（2829）、横屏 landscapeImmersive 返回 pill 已有 SafeArea；`_topStrip` 等长文本 ellipsis 齐全；下载页全部删除有确认（恢复默认目录与 vod/music/recorder 同惯例可逆，不判违规）；收藏单条取消为 toggle 类（成熟 APP 标准+live 同形态）不加确认；弹幕白字黑影/`Color(0x00000000)`/hover 遮罩为 on-video 与透明豁免档；`'${_wait}s'` 与全库 `'${seconds}s'` 数值单位形态一致；卡片预览重置有确认；评论/影评/空态四态齐全；episode shelf 自动滚至当前集、danmaku ticker 生命周期正确。

### 有意不改 / 记入 DEVIATIONS.md

- 红果「重置设备」无确认：与轮次 A music「吊销设备」同口径（设备身份可自动重注册）→ DEVIATIONS。
- 卡片悬浮阴影字面量 `0x28000000` 与 `colors.overlay` 两派并存（各 3 处，跨 3 模块）→ DEVIATIONS。
- 玻璃模式 tab 列表固定底边距为跨模块存量（live/music 部分），本轮已清 hongguo/bilimusic，其余留待 F/G → DEVIATIONS。
- 下载页 build 期间同步扫盘（数据层反模式）→ DEVIATIONS。
- 播放条 20px seek 命中层压内容行上缘：music 基线同款 `_BarProgress` 为刻意取舍（已记偏差），不动。
- 队列「清除已播」无确认：与 music 模块同款操作一致（两模块形态统一），从严加确认反而制造不一致。
- 队列单行移除无确认：music/bilimusic 两模块一致；歌单移除单曲同理（可逆，成熟 APP 标准）。
- 远程详情行 3 键（缺收藏）vs discover/charts 4 键：不同列表语境的不同 affordance，非不合理。
- `_revealPlaying` 60px 行高估算定位偏差：滚动逻辑，无运行时验证手段。
- 原始异常串进 DsEmptyState.description 为全模块既有形态（charts/songlists/discover/downloads 一致），全局改造超出本轮。

### 命令结果

- `dart run slang`：成功（0.308s），新增 2 键后 translations*.g.dart 重新生成
- `dart format lib/modules/bilimusic lib/modules/hongguo lib/shared/music/music_row_pills.dart lib/l10n`：65 files (16 changed)，其中 7 个非本轮修复文件为既有格式漂移已 `git checkout` 还原出提交
- `dart analyze lib`：**No issues found!**

### 说明

未做运行时视觉验证，等用户构建后实测。顶栏三档分档的宽度档位（560/420）为静态推算（按
`sizes.md=40`、触屏 44 footprint、caption 144 估算），实际观感待实测微调。

---

## 轮次 C：live（multiview/recorder/room）+ iptv 模块 — 2026-12-04

**审查范围**：`lib/modules/live/multiview/`（7 文件）、`lib/modules/live/recorder/pages/`（3 文件）、
`lib/modules/live/room/`（35 文件）、`lib/modules/iptv/`（16 UI 文件），约 4.9 万行；controller/engine/data
纯逻辑层不在 UI 范围。另核查公共组件 `PageLayoutScope`/`AppDialog`/`showAppConfirm`（健康，无需改动），
并删除 `apps/pure_live/AI_INSPECTION_LOG.md` 过期未跟踪副本（内容已含于本文件）。

### 修复（multiview）

| 文件 | 修复 |
|---|---|
| multiview_picker.dart:839,855 | 平台角标与观看数 `fontSize: 10` 钉死（低于 overline 最小档 11，与同行主播名 11/12 两档混排）→ 去钉死继承 overline |
| multiview_picker.dart:879 | 「已在墙上」#N 徽标 accent 填充上硬编码白 `Color(0xFFFFFFFF)` → `colors.onAccent`（浅色品牌主题下白字对比度不足） |
| multiview_picker.dart:33 | dock 底边距固定 16px，手机横屏 ≥760 档列表底被手势条压住 → 加 `MediaQuery.paddingOf(context).bottom` |
| multiview_wall.dart:63 | 墙底部留白固定 16/6px，手机端本页无壳层底部 SafeArea（非 tab 页），最底行格子角标被手势条盖住 → bottomInset 加 `MediaQuery.paddingOf(context).bottom` |

### 修复（room）

| 文件 | 修复 |
|---|---|
| player_surface.dart:1244 | 播放统计浮层固定 `top: 8`，刘海屏沉浸布局（portrait/cinema/系统全屏）压进状态栏 → `widget.topInset + DsSpace.s8`（桌面 topInset=0 行为不变） |
| player_surface.dart:1399 | 录制指示 pill 同场景同修法 → `widget.topInset + DsSpace.s8` |
| room_switcher.dart:912-932 | `_CoverGlassBadge` 四个手写字面量（0xB810131A 底/0x28FFFFFF 描边/0xD8FFFFFF 图标/0xF0FFFFFF 文字）绕开 OnVideoColors 约定，且 fontSize 10.5 低于最小档 → 底 `coverMark`、描边 `edge`、图标 `iconOnChip`、文字 `foreground` + 主题 overline（对齐 `RoomCoverChip` 范式） |
| room_bottom_panel.dart:337 | 拖拽把手 grip 在默认 topStart 的 Stack 中贴左上角不居中 → `alignment: AlignmentDirectional.center`（该文件当前无引用，属潜伏缺陷；死代码状态记入 DEVIATIONS.md） |
| room_chat_line.dart:523 | `_SenderTag` `maxLines: 1` 无 overflow，超宽硬剪裁半字 → 补 `TextOverflow.ellipsis`（与同文件 `_ChatName`/`_ImmersiveCapsule` 一致） |

### 修复（recorder）

| 文件 | 修复 |
|---|---|
| recorder_page.dart:1857+ | 紧凑卡片（容器 <760，手机必走）底部操作 Row 无弹性：开关文案（英文 "Watch for a live start" ≈150px）+action 按钮不可压缩必溢出 → 开关行包 `Flexible`+文案 ellipsis，action 包 `Flexible`（对齐表格模式既有写法） |
| recorder_page.dart:685 | 任务页底部分页栏固定 padding，手机端（record 是底部 tab，玻璃模式 extendBody / !atTab 手势条）遮挡 → 底部加 `MediaQuery.paddingOf(context).bottom` |
| recorder_library_pane.dart:308 | 库底部状态栏（实底 surface）同宿主链路遮挡 → 底部加 `MediaQuery.paddingOf(context).bottom`（IPTV 录制页同受益） |
| recorder_page.dart:1604 | REC 角标 `fontSize: 8.5`（低于最小档 11 且为魔法数）→ 去钉死继承 overline |
| recorder_card_parts.dart:248 | 格式角标 `fontSize: 10`（与同文件时长角标 11 两档混排）→ 去钉死继承 overline |
| recorder_library_pane.dart:1327 | 网格卡 `_TakeRowMenu` 未传 `onSelect`，触屏无 hover 无法进入批量多选 → 传 `widget.onSelect`（与文件管理器行既有形态一致） |

### 修复（iptv）

| 文件 | 修复 |
|---|---|
| iptv_guide_panel.dart:136 | docked 节目单 ListView 底 padding 固定 12px，手机竖屏播放页/平板停靠栏直达屏幕底，手势条盖住最后一行与「预约」钮 → `math.max(s12, MediaQuery.paddingOf(context).bottom)` |
| iptv_play_page.dart:3445 | TV 头部状态徽章 `fontSize: 10`（同行节目名 caption 12 两档混排）→ overline + w700 |
| iptv_play_page.dart:3604 | `_IptvCapsule` 字幕 `fontSize: 10`（capsule 内频道名 caption）→ overline |
| iptv_play_page.dart:3313 | 裸机位台面 `Color(0xFF000000)` 与 `OnVideoColors.ground` 等值 → 统一用常量（纯一致性） |
| iptv_import_preview_pane.dart:145 | 预览页底操作条固定 `horizontal: 16`，宽窗与正文 `insetOf`(20) 不对齐 → `PageLayoutScope.insetOf(context)` |
| iptv_recent_page.dart:296 | 单条最近记录 ✕ 直接删无确认（同页清空、live history 单删均有确认，形态不一致）→ 新增 `_remove` 走 `showAppConfirm(destructive: true)`，新 i18n 键 `recentRemoveTitle/Desc`（中英） |
| iptv_channel_preview.dart:208 | 预览失败后浮窗保留 320×180 空白盒无任何反馈 → 失败态改 muted 图标+「频道播放失败」文案占位（复用 `playerOpenFailed` 键，无新增 i18n） |

### 检查过、无需改动（要点）

- multiview_page：344px dock 有 ≥760 分档+Expanded；清空布局/恢复墙均 destructive 确认；空态 hero。
- multiview_toolbar：112px 音量条仅在 ≥1120 渲染，同排 chip 160 封顶；<360/<440 逐级降档。
- multiview_playback / multiview_search_handoff：纯逻辑无 UI。
- recorder_page 其余：741-744 固定列宽 Row 有 `tableMode ≥760`/`showPlatform ≥860` 双门档+首列 Expanded，逐列核宽不溢出；删任务/停止全部/清缓存/恢复默认/合并滞留/换目录全部 destructive 确认齐全；空态/骨架/错误重试齐。
- recorder_library_pane 其余：表格 ≥680、平台列 ≥740、格式列 ≥860 分档；单删/批量删 destructive；库空/搜索空双空态。
- room 主页面族：room_page SafeArea 闭环完整（theater/compact/immersive 全分支传 topInset）；top_bar 锚点 chip <460 dense；control_bar 由 roomBarPlan 按宽取舍；pip 由 roomPipBarPlan 门控；room_details 宿主 AppPanel 默认滚动；record_tab 删除走确认。
- room 聊天族 40 文件（feed/tabs/danmaku/emotes/user_card/identity_bar 等）：文本约束、四态空态、取关确认、面板滚动全部达标；聊天字号统一派生自 kChatListFontSizeFixed；礼物品牌色为 OnVideoColors.giftGold 约定。
- iptv_page/sources_page/zapper/panels/channel_board/import_source_pane/settings_pane/group_rail/import_dialog：窄分档、语义色、确认、面板滚动均合规；`Color(0x00000000)` 透明豁免；fontSize 11 = 主题最小档不违例。

### 有意不改 / 记入 DEVIATIONS.md

- 取消 IPTV 预约提醒 ✕ 无确认：可从节目单重新预约的 toggle，guide 行与提醒面板两入口形态一致，加确认反而制造新的不一致 → 有意不改。
- multiview_wall `_paneGlass`/`_paneGlassEdge` 本地字面量与 `OnVideoColors.paneGlass`（0x99000000）同用途不同值：改值无法离线验证视觉效果 → 记入 DEVIATIONS.md。
- room_bottom_panel.dart 全库无引用（死代码）：grip 缺陷已就地修复，接线或删除待人工决策 → 记入 DEVIATIONS.md。
- recorder `RecorderTagChip`/`recorderPunctuationHang` 全库无引用：清理候选留待轮次 G。
- 玻璃模式 extendBody 下悬浮玻璃条与 recorder 底栏的重叠补偿（LiquidGlassMetrics.barOverlap）：本轮只做手势条最小修复，深度补偿需实测 → 留待实测后处理。
- iptv_play_page stackedMobile 的 SafeArea 关在固定高度图片框内（白吃手势条高度压缩画面）：重构涉及全部分支的 SafeArea 语义，需实测 → 有意不改，节目单侧已由 docked padding 修复遮挡。

### 命令结果

- `dart run slang`：成功（0.313s），新增 `recentRemoveTitle/Desc` 中英键后 translations*.g.dart 重新生成
- `dart format`（改动文件）：49 files (10 changed)，其中 4 个非本轮功能改动文件（iptv_page、multiview_page/playback/toolbar 的既有格式漂移）已还原出提交
- `dart analyze lib`：**No issues found!**

### 说明

未做运行时视觉验证，等用户构建后实测。

---

## 轮次 B：live（popular/favorites/history/areas/search）模块 — 2026-12-04

**审查范围**：`lib/modules/live/` 五个子模块全部 UI 文件（search_page 1607 行、history_page 932、
room_card 871、areas_page 731、popular_page 669、favorites_page 635、web_search_page、
follow_tags_pane、follow_tag_picker、area_rooms_page、history_limit_dialog、room_card_menu、
room_search_picker、areas_top_bar_actions、search_scope 面板，约 9.2k 行；favorites/alerts 为
纯逻辑层，无 UI）。

### 修复（1 项）

| 文件 | 修复 |
|---|---|
| search/search_page.dart:1442 | 主播卡「直播」徽章硬编码 `fontSize: 10` 钉死字号：低于组件库最小字号档（overline 11）、大字体设置下不随 textScaler 缩放（DsBadgeStyle 高度注释明示"最小高度，大字体增长"即预期文字缩放），且与同一行 offline 文本（caption 12/13px）和 room_card `_StatePill`（caption + w600）两态大小不一致 → 去掉 fontSize 钉死，继承 caption，保留 w600 与 18px 最小高度 |

### 检查过、无需改动

- search_page：PlatformTabRow/LayoutBuilder 窄屏分档（isNarrow + textScaler 21px 档）、
  筛选窄屏走面板/宽屏走 popover、失败横幅 Wrap+ConstrainedBox、链接解析横幅、
  建议列表 DsListSection、`DsPopoverStyle(width: 264)` 为浮层固定宽惯例（仅非窄屏出现）、
  骨架/空态/错误重试齐全、`_AnchorCard` meta 行最短元素远小于最小列宽无溢出点。
- history_page：今日/昨日/更早分组分页、窄屏 verbs 全量移交 PageHeadActionsScope、
  单条删除/批量清空均带 destructive 确认与结果 toast、筛选面板 AppPanel（默认滚动）、
  日期双向边界防倒挂、`_DayHeader`、watch-clock 角标、分页骨架占位、wide/narrow 双形态。
- popular_page：每平台独立 ScrollController 保位、平台隐藏回退、resume 刷新门控、
  hidden 计数行 Expanded 防溢出、wide/narrow 分页形态、inline search 呼出与返回。
- favorites_page：分组/平台/标签三重切片、窄屏 actions 移交、`_TabCountBadge`、
  `_EmptySlice`（含"看离线"引导）、inline 搜索空态、拉取进度条。
- areas_page：平台/关注双视图、类目 chips 自滚动 + 数量行、滑动切类目、
  关注心形状态化、`_matchingAreas` 全词匹配、tile/row 双布局 measure 传递。
- area_rooms_page：deep link 无对象时诚实失败态、`_opened` 门控骨架、
  壁纸透明背景 `Color(0x00000000)` 为透明色非视觉色、PageHeader 动作齐全。
- room_card：hover reveal（触屏常驻）、OnVideoColors 常量白字配 scrim 渐变保证对比度、
  cornerNote/audience chip maxWidth 分档、list 行 meta 全部 Flexible。
- room_card_menu / follow_tag_picker / follow_tags_pane / history_limit_dialog /
  room_search_picker / web_search_page / search_scope 面板 / areas_top_bar_actions：
  破坏性操作确认齐全（删标签、清空搜索历史、吊销类均在）、弹窗经 AppDialog 内部滚动、
  面板经 AppPanel 默认滚动、SafeArea（web_search_page）、语义色、无溢出点。

### 命令结果

- `dart run slang`：未执行（无 i18n 改动）
- `dart format lib/modules/live/search/search_page.dart`：0 changed（已是格式化状态）
- `dart analyze lib`：**No issues found!**

### 说明

未做运行时视觉验证，等用户构建后实测。本范围此前多轮 commit（scope picker 平台行、
compact list 控件、narrow head 约定、feed 分页等）已反复打磨，本轮仅剩 1 处可修问题。

---

## 轮次 A：music（lx-music）模块 — 2026-12-04

**审查范围**：`lib/modules/music/` 全部（music_page、views/ 9 文件、pages/ 6 文件、widgets/ 15 文件，约 17k 行）。

### 修复（15 项，提交见 git log）

| 文件 | 修复 |
|---|---|
| views/music_mine_view.dart | 「清空最近播放」补 destructive 确认弹窗（复用已有 `clearRecentConfirmTitle/Body` 键，与播放器侧 recent 面板一致） |
| pages/music_eq_center_page.dart | ① 预设画廊最后一行落单卡片补 `Spacer` 占位，不再被 Expanded 拉伸数倍宽 ② 「我的预设」删除改走确认弹窗（新键 `eqRemovePresetConfirm`） ③ 重置按钮改走确认弹窗（新键 `eqResetConfirm`） ④ LUFS 读数 56px 定宽加 `FittedBox(scaleDown)`，大字体不再折行 |
| pages/music_settings_pane.dart | ① 「清空不喜欢规则」补 destructive 确认（新键 `dislikeRulesClearTitle/Body`） ② EQ 重置 DsListRow 补确认（同 `eqResetConfirm`） ③ MusicFxRow 效果开关在 EQ 主开关关闭时 `onChanged: null`（灰显不再可点，与 amountControl 既有写法一致） ④ 桌面歌词描边色板在描边宽度为 0 时回调置 null（`_DesktopColorSwatchStrip` 回调改可空） |
| pages/music_eq_editor.dart | 十段频点轴标签包 `FittedBox(scaleDown)`，放大字体下数字不再窜入邻格 |
| widgets/music_widgets.dart | P0：歌曲行尾部操作槽宽改为按主题 `minTapTarget` 推导（触屏平台按钮实占 44px，原 108/140 固定宽必溢出 32/48px），`MusicSongTableHeader` 同步；触屏平台 reveal 常显（hovered 触屏永不触发、focused 受键盘可见性门控，收藏/删除/菜单在手机上原本永不可达） |
| widgets/music_now_playing_bar.dart | ① dock 内容区加底部安全边距（手机无 bottomNavigationBar 的页面播放条压手势条；surface 仍画到物理底边） ② 睡眠 chip 文本加 ellipsis 并在 stageLeft 包 `Flexible`（窄屏开启计时必溢出 ~18px） ③ 音量滑杆改 `Flexible + maxWidth 96`（1020–1120 宽度档右组刚性溢出 ~87px） ④ 睡眠 chip 补 pressed 状态反馈（与 lead() 一致） |
| widgets/music_tag_edit.dart | 「文件名」字段显示 basename 而非完整路径（对话框定宽下 ellipsis 会截掉的恰是文件名本体） |
| l10n music zh/en | 新增 6 键：`dislikeRulesClearTitle/Body`、`eqRemovePresetConfirm`、`eqResetConfirm`，`dart run slang` 重新生成 |

### 检查过、无需改动

music_page.dart（纯路由/状态编排）、music_charts_view、music_local_view、music_downloads_view、
music_discover_view、music_library_view、music_songlists_view、music_playlist_card、
music_online_playlists_view、music_album_page、music_artist_page——窄屏分档
（`PageLayoutScope.isNarrow/isPaging`、LayoutBuilder 列数分档、`AdaptiveLayoutScope` 大字体分支）、
Wrap 动作区、空态/骨架/错误重试、语义色（`DsTheme.colorsOf`）全部符合项目约定。
widgets 侧：queue_panel、stage_panels、lyric_panel、lyric_preview（桌面歌词深色玻璃为刻意镜像）、
spectrum、quality_pill、detail_hero、browse_widgets、actions、browse_links、eq_quick_sheet、
lyric_quick_settings——代理逐项核验无溢出点、弹窗均经 DsDialog 内部滚动约束、零违规硬编码色。

### 有意不改

- `_BarProgress` 20px 触控高度：源码注释明示刻意取舍 → 记入 DEVIATIONS.md。
- 同步「忘记连接码/吊销设备」无确认：属凭证生命周期敏感区 → 记入 DEVIATIONS.md。

### 命令结果

- `dart run slang`：成功（0.27s），translations*.g.dart 重新生成
- `dart format lib/modules/music lib/l10n`：94 files，13 changed
- `dart analyze lib`：**No issues found!**

### 说明

未做运行时视觉验证，等用户构建后实测。本轮期间仓库存在并发写入（另一自动化会话提交了
feed/app 两笔），经核对与本轮 music 范围无交集，未相互覆盖。

---

## 轮次 D：vod（Bilibili 视频站）+ huya（虎牙视频） — 2026-12-04

**审查范围**：`lib/modules/vod/`（pages 11 文件 + widgets 8 文件 + vod.dart，约 19k 行）与 `lib/modules/huya/`（pages 7 文件 + widgets + controllers 4 文件，约 8k 行），共 43 文件约 27k 行。

### 修复（13 项，提交 914896a03）

| 文件 | 修复 |
|---|---|
| widgets/vod_app_login_dialog.dart | **P1** 二维码弹窗固定白底上的主题墨色深色主题不可读（3 处同根因）：已扫描盖罩文字、过期盖罩图标+文字、过期无 url 空态，全部改固定深墨 `InkOnColor.ink/inkMuted`（扫码白底属功能需要，白底上的墨必须同样固定）。**P2** `save` 失败被静默吞掉后 `_completing` 恒真、timer 已取消，弹窗永久卡在"已扫描"盖罩且无重试——save 拆出独立 try，失败时回退 `_completing` 并置 `_failure` 复用既有重试按钮路径 |
| pages/vod_settings_pane.dart | App 接口退出登录一点击即清凭证，补 destructive 确认（对齐 account_pane `_signOut` 基线；新键 `vod.appLogoutConfirmDesc`） |
| pages/vod_downloads_page.dart | **逻辑 bug**：缺失缓存指纹 `'\$directory|\$_recheck|…'` 两处 `\$` 转义成字面量，「重新检查」按钮 `_recheck++` 与目录变更从不参与指纹，重检恒为空操作——去掉反斜杠 |
| pages/vod_video_page.dart | ① 顶条 caption（ConstrainedBox 380）未包 Flexible，520–650 宽档长标题+动词簇必溢出，包 `Flexible` ② 正文 compact 档硬编码 12、narrow 档 `LiveWindow.pageInset(窗口宽)` 未走 `PageLayoutScope.insetOf`，与孪生 season 页左缘错位（桌面含侧栏时窗口宽≠区域宽）——两档与 `_VideoSkeleton` 统一改 `insetOf` ③ 2716 行裸 `Color(0xFF000000)` 改语义 `OnVideoColors.ground` |
| pages/huya_video_player_page.dart | ① **P1** 横屏沉浸分支 Scaffold body 无 SafeArea，刘海/状态栏压住返回胶囊与动作簇（vod 同场景有 `SafeArea(bottom:false)`），补齐 ② **P1** `MediaPlayerView` 未传 `fit`，全局「画面比例」设置对虎牙播放器静默失效（vod/小窗均传入），补 `ref.watch(playbackSettingsProvider).fit.boxFit` ③ 下载 pill 失败态按钮误用过去式统计词 `downloadRetried`（"已重试"），改动作词 `common.retry` ④ 起播失败兜底文案借用搜索空态「换个关键词再试试」，改 `room.replayFailed` ⑤ 控制条收起后画面底边无进度指示与唤醒区（vod/live 均有 `PlayerIdleProgress`），补同款 else 分支 |
| pages/huya_downloads_page.dart | 筛选空态 title 与 description 显示同一句话，补 `settings.downloadFilterEmptyDesc`（对齐 vod/music/hongguo 三模块先例） |
| pages/huya_search_page.dart | 搜索联想 chip 在 Wrap 无界约束下超长联想词撑爆横向，套历史墙同款 `LayoutBuilder + ConstrainedBox(maxWidth ≤320)` + label ellipsis |

### i18n

新增 2 键（zh/en 同步）：`vod.appLogoutConfirmDesc`、`settings.downloadFilterEmptyDesc`；`dart run slang` 重新生成 translations*.g.dart。

### 检查过、无需改动

- vod：vod_page、vod_personal_page、vod_pgc_page、vod_regions_page、vod_search_page、vod_season_page、vod_uploader_page、vod_card_preview_page（LayoutBuilder 分档、destructive 确认、Slang、insetOf 全合规）；vod_jump_dialog、vod_media_source（纯逻辑）、vod_picture_gestures（触屏/桌面双端齐备）、vod_player_chrome（键盘+Semantics+mounted 防护齐备）、vod_preview、vod_toolbar、vod_widgets（ellipsis/分档全面）。
- huya：controllers 4 文件纯数据层零 UI 职责；huya_material_page、huya_uploader_page、huya_video_page、huya_downloads_pane（共享下载行+确认齐全）；huya_widgets（复用 vod 卡片）。
- 硬编码色仅存合法场景：扫码白底、ShaderMask dstIn 透明遮罩、on-video 常量。

### 命令结果

- `dart run slang`：成功（0.30s）
- `dart format lib/modules/vod lib/modules/huya lib/l10n`：47 files，2 changed
- `dart analyze lib`：**No issues found!**

### 说明

未做运行时视觉验证，等用户构建后实测。审查方式：3 个并行只读代理逐文件审 + 主会话逐项复核验证后才修改；代理报告中「退出登录确认」按项目内 account_pane 基线处理（与轮次 A music 同步区凭证类事项不同：此处确认弹窗是项目既有基线做法，非新增交互偏好）。
