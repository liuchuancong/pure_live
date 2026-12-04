# AI_INSPECTION_LOG.md — UI 巡检轮次记录

> 每 20 分钟一轮、按 A–G 队列循环：A music · B live(popular/favorites/history/areas/search) ·
> C live(multiview/recorder/room)+iptv · D vod+huya · E hongguo+bilimusic ·
> F layouts/settings/公共组件 · G 复检收口。只保留最近有效记录：第二循环 F/G 两轮全文在案，
> A–E 压缩为文末摘要表；第一循环 A–G 均已压缩为摘要表（明细见各自 commit 与 DEVIATIONS.md）。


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
