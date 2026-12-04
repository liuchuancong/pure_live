# AI_INSPECTION_LOG.md — UI 巡检轮次记录

> 每 20 分钟一轮、按 A–G 队列循环：A music · B live(popular/favorites/history/areas/search) ·
> C live(multiview/recorder/room)+iptv · D vod+huya · E hongguo+bilimusic ·
> F layouts/settings/公共组件 · G 复检收口。只保留最近有效记录：E/F 全文在案，
> A–D 已于 G 轮压缩为摘要（修复明细见各自 commit 与 DEVIATIONS.md）。下一循环自 A 起。

## 轮次 G：复检收口 — 2026-12-04

**审查范围**：A–F 全部修复项抽查复核、DEVIATIONS.md 逐条复核、公共交互组件全量只读复查
（22 文件：app_dialog/app_panel/choice_dialog/section_header/module_page_head/page_header/
page_head_actions/page_inline_search/inline_filter_bar/cover_fallback/pull_to_refresh/
refresh_progress_bar/chrome_icon_button/page_surface/action_panel/app_switcher/app_layout/
title_bar/sidebar_resizer/liquid_glass/tv_page_shell/page_layout_scope/location_breadcrumb）。
说明：F 轮由并发的另一自动化实例执行并提交（58a9d7a5d，含本会话先期补的 skeletons
const 错误修复），本 G 轮在其提交后开始，工作树已干净。

### 复检结论

- A–E 修复抽查全部在位：D vod 缓存指纹已无 `\$` 转义（vod_downloads_page.dart:492）、
  E bilimusic 顶栏三档 LayoutBuilder（:242,:520）、B search_page 无 `fontSize:10` 钉死、
  C iptv_recent 单删确认（:76,:93）、A music_widgets 触屏 reveal/minTapTarget 在位。
- F 提交逐文件复核：settings_page 分类页滚动包与底距、danmaku 恢复默认确认、
  background 导入删除确认、12 个新 i18n 键齐且 zh/en 同步；共享件 feedGutter 底距并接、
  SkeletonGrid insetOf、app_shell `!fullscreenContent` 注入条件对齐，方向与注释正确。
- 公共组件 22 文件无新问题：弹窗/面板滚动约束成立（DsDialog/DsPanel 内部滚动，已在 F 轮
  对 desen_ui-0.3.3 源码核实）；AppMark/ModuleTile 品牌固定色、玻璃 rim 白高光、
  `Color(0x00000000)` 透明均属既有豁免档。

### 修复（1 项）

| 文件 | 修复 |
|---|---|
| live/recorder/pages/recorder_card_parts.dart | 轮次 C 遗留清理候选落地：删除全库无引用的 `RecorderTagChip` 与 `recorderPunctuationHang`（grep 全 lib 仅定义处、文件内无内部调用；desen_ui 等导入仍被其余类使用，无孤儿导入） |

### DEVIATIONS.md 复核

- E-3（玻璃模式 tab 列表固定底距）已由轮次 F 关闭，标注在案。
- 其余 10 条均为「待人工决策」口径，按规则保留：F-1 壁纸失败态三形态、F-2 GitHub 镜像行删除、
  F-3 清除代理密码、E-1 红果重置设备、E-2 悬浮阴影两派、E-4 下载页 build 扫盘、
  A-1 忘记连接码/吊销设备、A-2 `_BarProgress` 触控高度、C-1 multiview 玻璃底色并存、
  C-2 room_bottom_panel 死代码。

### 台账清理

A–D 四轮压缩为摘要表（见文末；明细见 commit b0d4e15d9 / fc12adc74 / 9a83aadca / 914896a03
与 DEVIATIONS.md）；E/F 全文保留在案。

### 命令结果

- `dart run slang`：未执行（无 i18n 改动）
- `dart format lib/modules/live/recorder/pages/recorder_card_parts.dart`：0 changed（已是格式化状态）
- `dart analyze lib`：**No issues found!**

### 说明

未做运行时视觉验证，等用户构建后实测。

---

## 轮次 F：layouts + settings + 公共弹窗/面板/空态/骨架 — 2026-12-04

**审查范围**：`lib/layouts/` 19 文件（3.9k 行）、`lib/features/settings/` 全部 40 文件（19.8k 行）、
`lib/shared/widgets/` 公共件（app_dialog/app_panel/skeletons/scroll_edge_controls 等骨架面板类）。
公共组件复查：`showAppDialog`/`AppDialog`/`showAppPanel` 长内容滚动依赖 kit `DsDialog` 内部
`Flexible+SingleChildScrollView`（已对 desen_ui-0.3.3 源码核实成立）；`PageLayoutScope` 健康。
审查方式：3 个并行只读代理逐文件审 + 主会话逐项复核后修改。

### 修复（18 项）

| 文件 | 修复 |
|---|---|
| shared/grids/card_grid.dart | **DEVIATIONS E-3 扫尾**：`feedGutter` 默认分支底距固定 s24 → 并接 `MediaQuery.paddingOf(context).bottom`。一处修覆盖全部默认 gutter 网格页（popular×2/favorites×2/search×5/areas/area_rooms/hongguo 宽度计算不受影响——外部调用仅用 `.horizontal`），玻璃 tab 模式下最后一行可从悬浮胶囊后滚出 |
| live/history/history_page.dart:118 | 骨架网格自定义 padding 底距 s24 → +MediaQuery bottom（同上口径） |
| live/history/history_page.dart:336 | 分页行在 Expanded feed 下方 Column 固定底，玻璃模式被悬浮栏压住 → 底距 `math.max(s12, MediaQuery.bottom)` |
| live/popular/popular_page.dart:379,428,635 | hiddenNote 行 + 两处分页行同宿主同修法 → `math.max` |
| live/areas/pages/area_rooms_page.dart:117 | hiddenNote 行同修法（补 `dart:math` 导入） |
| music/views/music_discover_view.dart:64 | 发现 tab 滚动底距 s24 → +MediaQuery bottom |
| music/views/music_songlists_view.dart:659 | 歌单 tab 网格底距 s24 → +MediaQuery bottom |
| layouts/app_shell.dart:387 | rail/底栏徽标 `DsCountStyle.textStyle` 钉死 fontSize:10（低于最小档 11）→ 删覆盖，用 kit 默认 11/w600 |
| layouts/app_shell.dart:592 | 玻璃模式底栏避让 padding 注入条件 `glass && atTab` 漏 `!fullscreenContent`（extendBody/底栏都排除了全屏，唯独注入没排除，全屏页被多让 80px）→ 三处条件对齐 |
| shared/widgets/skeletons.dart | ① SkeletonGrid 默认 padding 固定 16 → null 时解析 `PageLayoutScope.insetOf`（宽窗 16 vs 内容 20，骨架→内容切换整墙横跳 4px；iptv_page:298 同类先例注释在案）② SkeletonRows 第二根条固定 `width:140` 在 Expanded 内窄宿主溢出 → `ConstrainedBox(maxWidth:140)` |
| modules/iptv/pages/iptv_page.dart:121 | 库加载骨架裸 `SkeletonRows()` 无页 gutter，与同文件 :298 已修的那处左右不对齐 → 同款 insetOf 包裹 |
| shared/widgets/scroll_edge_controls.dart:296 | 回顶/回底悬浮钮 bottom 已避让、right 固定 20 → right 并接 `paddingOf.right`（横屏挖孔机型） |
| settings/surface/settings_page.dart | ① 设置根页菜单列表/搜索结果列表底距固定 s24（settings 非 tab，shell 无底栏不 SafeArea，手势条压末行）→ +MediaQuery bottom ×2 ② **P2** 分类列表页 `_CategoryPage`/`SettingsCategoryPane` 直出 DsListSection 无滚动容器，横屏手机/大字号必溢出 → 包 `SingleChildScrollView`（底距一并并接） |
| settings/panes/danmaku_panes.dart:344 | **P2** 「恢复默认」一键重置 9 个 provider 无确认（同批 sites/player_kernel/playback/room_card 重置全部有确认）→ `showAppConfirm(destructive: true)`，新键 `styleResetDesc` |
| settings/panes/danmaku_panes.dart:1020 | 预览样例 8 句硬编码中文（room_card_pane 先例：预览样例走 Slang）→ 全部改走 Slang 键 `danmakuSampleLine1..6/PinnedTop/PinnedBottom`（const → getter，读全局 t 供 timer 用） |
| settings/panes/background_panes.dart:1129 | **P2** 导入的壁纸/视频「删除」真删应用内副本文件却无确认（对照下载管理器删记录都确认）→ `showAppConfirm(destructive: true)`，新键 `backgroundRemoveTitle/Desc` |
| settings/pages/wallpaper_preview_page.dart:1335 | 随机图「换一张」semanticLabel 误用 `backgroundPreviewNext`（读屏两个"下一张"无法区分）→ 新键 `backgroundPreviewShuffle` |
| settings/pages/font_manager_page.dart:913 | 预览占位 `fontSize:10` 钉死 → 继承 caption |
| settings/dialogs/twitch_languages_dialog.dart:32 | 语言摘要 `join('、')` 英文环境出中文顿号 → 照搬 audience pane 的 locale 分支 |
| settings/general/settings_order_list.dart:122 | 排序草稿「取消」直接丢弃 dirty 草稿，与返回手势的确认双标 → dirty 时走同一 `showAppConfirm`（保存路径 `_fold` 静默不问） |
| settings/dialogs/asmr_sleep_dialog.dart:62 | await 之后、mounted 检查之前 `ref.read`（对话框关闭窗口期抛 disposed）→ notifier 在 await 前取出 |
| settings/general/refresh_rate_section.dart:70 | 实际模式不在可选集合时谎报第一档为当前值 → 传真实 `state.mode`（SegmentedRow 契约：未命中即全不选中） |

### i18n

新增 12 键（zh/en 同步）：`settings.styleResetDesc`、`settings.backgroundPreviewShuffle`、
`settings.backgroundRemoveTitle/Desc`、`settings.danmakuSampleLine1..6`、
`settings.danmakuSamplePinnedTop/PinnedBottom`；`dart run slang` 重新生成 translations*.g.dart。

### 检查过、无需改动（要点）

- layouts 全系：app_layout（空菜单回退已核实）、title_bar（窄窗先撤 trail 防溢出）、sidebar_resizer（clamp 防护）、page_head_actions（Flexible+横滚到位）、tv/*（dialog 防连环、exit_confirm cancel=secondary 符合基线）、liquid_glass（白 rim 黑影为玻璃覆盖层豁免）、page_inline_search、location_breadcrumb、tv_input_field/tv_focusable/tv_grow_on_focus。
- 公共件：app_dialog（floor 是 minHeight 不阻断 kit 滚动；showAppConfirm cancel=secondary）、app_panel（scrollable 默认 true）、app_dialog_host、choice_dialog、module_page_head、page_header（SafeArea(top) 契约）、page_surface、section_header、inline_filter_bar（insetOf 正例）、action_panel、chrome_icon_button、pull_to_refresh、refresh_progress_bar、guide_chapter、cover_fallback。
- settings：settings_search（纯检索语料）、settings_sections/navigation（纯注册表/路由）、settings_widgets（惯例源头自身达标）、settings_preview（硬编码色全在豁免档；窄窗 PopScope 先收面板）、browse/ 5 文件与 danmaku/ 7 文件（纯 provider 无 UI）、tv_preferences、window_size_row（弹窗宽度钳制齐全）、auto_shutdown_section（toggle 豁免）、data_cache_panes（清缓存确认齐全）、playback/player_kernel/sites_display/room_card/theme/general/audience/browse_sites panes（重置确认、Slang、分档全部达标）、color_picker/theme_color/danmaku_color/config_preview/live_alert_tags/prefer_platform dialogs（色板豁免/滚动钳制/空态齐全）、background_guide(_pane)/player_guide（文档页）、wallpaper_download_manager（inset/SafeArea/确认/空态全达标）、wallpaper_video_player（底栏在 SafeArea 内）、font_manager（删除有确认）。
- 三条存疑不改记 DEVIATIONS：壁纸失败态三处形态不一、GitHub 镜像行删除无确认（可经恢复内置找回）、清除已存代理密码无确认。

### 命令结果

- `dart run slang`：成功（0.312s）
- `dart format`（24 个本轮相关文件）：6 changed；areas_page.dart 为既有格式漂移与本轮无关，已 `git checkout` 还原出提交
- `dart analyze lib`：**No issues found!**

### 说明

未做运行时视觉验证，等用户构建后实测。feedGutter 并接的底距在桌面玻璃模式同样生效
（barOverlap=80px，悬浮胶囊本就压住内容）；分页行 max() 取设计间距与系统 inset 的较大者。

---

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

## 轮次 A–D 摘要 — 2026-12-04

| 轮次 | 范围 | 修复 | 提交 | 要点 |
|---|---|---|---|---|
| A | music 全模块（17k 行） | 15 项 | b0d4e15d9、66b1dd96c | 歌曲行操作槽按 `minTapTarget` 推导+触屏常显 reveal（触屏原不可达）；「清空最近播放」等破坏性确认补齐；播放条音量滑杆 Flexible、睡眠 chip ellipsis、dock 底安全边距；标签编辑显示 basename；LUFS/频点轴 FittedBox；新 i18n 6 键 |
| B | live 五子模块（9.2k 行） | 1 项 | fc12adc74 | 搜索主播卡「直播」徽章 `fontSize:10` 钉死 → 继承 caption（该范围前置 commit 已多轮打磨） |
| C | live(multiview/recorder/room)+iptv（约 4.9 万行） | 19 项 | 9a83aadca | 播放统计/REC 角标刘海 inset；手势条遮挡四处（dock/墙/分页栏/节目单）；multiview/iptv/recorder `fontSize` 钉死与语义墨色；iptv 预约单删确认（新键 2 枚）；recorder 窄档弹性、预览失败态、表头列宽对齐 |
| D | vod+huya（27k 行） | 13 项 | 914896a03、487d18ace | **逻辑 bug**：vod 缓存指纹 `\$` 转义致重检恒空操作；扫码白底固定深墨（3 处）；save 失败卡死修复；huya 横屏 SafeArea + `fit` 画面比例接入；vod 退出登录确认；下载筛选空态异句；新 i18n 2 键 |

---
