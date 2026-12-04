# 直播间 UI 重设计：信息条置顶（方案 A，已确认）

2026-11-12 定稿。用户要求放弃逐形态打补丁的旧做法，先设计后编码。
视觉方向经样张选型确认为 **A**；同日用户反馈「不好看我还是喜欢放顶部好一点」⇒ **信息条从视频下方移至顶栏**（宽/常规/紧凑三档与系统 chrome 合并为一条顶栏），视频舞台拿到完整高度。
样张：room-ui-spec.html（交互原型+设计文档）。**2026-11-12 第十四轮起以 ZCode 会话 visualizations 目录副本为唯一工作副本**，qoder 会话目录原件停止改动、仅作历史来源。
本文件是该任务的台账：每轮开工先读，做完回填状态列。

## 诊断（为什么重做）

- 9+ 形态各自在 room_page.dart（2083 行）build 里手写分支，无统一布局模型 → 近期提交链来回振荡。
- 主播身份出现在 4 处（AppBar 标题 / 聊天列头 / 顶条关注胶囊 / 详情面板），无唯一归属。
- 动词散落顶条簇 / 底条 / ⋮ / 聊天 tab / 详情板五处。
- 缺口：宽屏视频下无常驻信息栏；竖屏全屏聊天不可达（room_chat_stream.dart 285 行零引用成孤儿）。
- 巨石：player_surface 3143 / room_controller 2848 / room_page 2082 / room_chat 1472；room 目录 36 文件 14554 行（2026-11-12 wc 核实）。

## 定稿设计

### 五区单一归属

| 区 | 内容 | 归属 |
|---|---|---|
| 舞台 | 视频+弹幕层（宽屏/手机沉浸=滚动覆盖；桌面窄窗/PiP/悬浮窗可选滚动覆盖或底部列表）+手势+瞬态 HUD+锁定 | player_surface |
| 控制 | 底部播放行：播放/画质/线路/比例/倍速(回放)/弹幕开关+设置/音量/全屏/回放 seek；右上工具簇：截屏/录制/PiP/投屏/更多入口；锁定钮 | 控制条+右上簇（视频内浮层，自动隐藏，沿用 shared/player/player_overlay.dart 标准）；锁定钮独立右缘垂直居中（观看守卫，第十二轮） |
| 身份与信息 | 头像/名字/标题/分区/人数/时长/关注/分享（认证 ✓ 徽章删除） | **顶栏=头像＋两行（行1 主播名、行2 平台·类型）**；**标题+观看·已播=大屏视频左上玻璃条**（跟随自动隐藏、锁定消隐）；紧凑=顶栏头像+主播/平台类型＋面板房间信息条（标题+观看·已播）；全屏/横持=胶囊（行2 平台·类型，展开含标题与数据）；PiP=标题条（第二十一轮定稿） |
| 互动 | 聊天/醒目/录制/屏蔽 4 tab+输入 | 宽=右列；常规=堆叠；窄=三停靠点面板；横持=仅消息列；竖屏全屏=上滑临时面板；剧场=覆盖抽屉 |
| 系统 | 返回/窗口键/主题 | 页头或顶条；「更多」唯一入口=视频右上簇（panel/sheet 随尺寸，第十轮）；窗口级动作只走窗口 chrome（□ 键/全屏▾），不进更多（第十一轮） |

### 布局状态机

窗口档（宽≥840 / 常规 600–839 / 紧凑 <600，沿用现值；已核实 `kRoomWideBreakpoint=840`、compact `<600`）× 呈现模式（内联/剧场/系统全屏/窗口全屏/竖屏全屏/PiP/TV）× **平台（Windows/macOS/Android/iOS，第八轮新增）**。
chrome 策略由一张 policy 表驱动，删 build 手写分支。手机横持（高<480 且宽≥600，与代码 `_phoneLandscapeMaxHeight` 一致）：舞台满高 + 右侧仅消息列 280（双列，非单列）。**TV 留位（第十三轮明确）**：呈现模式保留 tv 枚举、策略表留行，但 TV 遥控焦点遍历/10ft 字号不在本轮范围，另立任务补全；现状 `Env.isTv` 仅在 app 壳层使用，room 内无 TV 分支。平台臂只换系统区组件：窗口键（Win −□× / mac 红黄绿 / 移动无）、窗口全屏（仅 Win）、手势与快捷键（桌面/移动）。**更多容器随舞台宽分流（第九轮）**：≥720=玻璃 panel（右下锚定、点外关闭、内部滚动），<720=B站底部 sheet；与 AppShell pageNarrow 同 720 口径。

### 响应式策略表

| 元素 | 宽≥840 | 常规 600–839 | 紧凑<600 | 手机横持 | 竖屏全屏 | 剧场/系统全屏 | PiP |
|---|---|---|---|---|---|---|---|
| 舞台 | 左 Expanded 地板 420 | 全宽≤60%高 | 全宽 16:9 | 满高 | 全屏 | 全屏 | 全屏 |
| 身份 | 顶栏 64px 常驻 | 顶栏 56px | 顶栏 48px | 顶条胶囊 | 胶囊(自动隐藏) | 胶囊 | 隐藏(仅 PiP 标题条) |
| 聊天 | 右列 320(拖 280–520，T 折叠) | 堆叠在下 | 三停靠点 250/44%/68% | 右列 280 仅消息 | 上滑临时面板 | 覆盖抽屉 | 无 |
| 控制条 | 底部通栏·两端锚定·自动隐藏(视频宽<460 收拢+⋮兜底) | 同 | 同 | 同 | 同+底部手势带 | 同 | PiP 条 |
| 右上工具簇 | 5 图标·跟随隐藏 | 5 图标 | 文字 3 芯片 | 文字 3 芯片(视频宽≈580→T3) | 文字 3 芯片 | 5 图标 | —（全量在条） |
| 锁定钮 | 右缘垂直居中·跟随隐藏·锁定态唯一残留（PiP 在条上）·锁定同时挂起亮度/音量/双击手势（B站 app 同款） |||||||
| 次级动词 | 右上簇「更多」→panel/sheet | 同 | 同 | 同 | 同 | 同 | —（全量在 PiP 条） |
| 更多容器 | 右列全高 panel | ≥720 panel 否则 sheet | sheet | ≥720 panel 否则 sheet | sheet | ≥720 panel | —（全量在条） |
| 弹幕 | 滚动覆盖 | 滚动覆盖 | 手机滚动覆盖；桌面窄窗可选底部列表 | 滚动覆盖 | 滚动覆盖 | 滚动覆盖 | 滚动覆盖/底部列表，默认底部 |

### 控件位置与自动隐藏组（2026-11-12 第二轮反馈定稿）

- **控制条位置**：视频**底部通栏、两端锚定**（左=播放/音量，右=画质/线路/弹幕/截屏/PiP/投屏/全屏），底渐变 scrim 承托；窄视频 <460 自动收拢（左=播放+音量图标，右=弹幕+画质+全屏，其余进 ⋮ 兜底）。悬浮胶囊降为可选对比项，不做默认。
- **自动隐藏组**（跟随 `controlsAutoHideSeconds` 一起隐/现）：控制条、右上工具簇、锁定钮（锁定态常驻）、身份胶囊、顶/底渐变 scrim、竖屏全屏手势提示带、PiP 条+标题。**不跟随**：页顶栏（身份常驻）、聊天列/面板（内容）、滚动弹幕层（内容）。
- **锁定作用域（第十三轮补充）**：锁定同时挂起亮度/音量/双击/长按手势与全部视频内 chrome，仅保留右缘解锁钮；解锁后恢复原状态（B站 app 同款防误触语义）。
- **音量分档（第十三轮明确）**：T1=图标+滑杆；T2=图标点击=静音切换、滚轮/键盘微调（不出滑杆，保单行）；T3/T4=文字钮开滑杆弹层。亮度/进度手势仅移动端。
- **删除「直播中」徽标**：用户原话"我都在看直播了我还不知道在直播中吗"——观看即直播，状态冗余；人数与已播时长保留在顶栏/胶囊。录制中状态保留（非冗余）。

### 控件全清单与归属（2026-11-12 第六轮反馈定稿：参考哔哩哔哩）

用户否掉右侧控制条（"我不要右侧栏这种"），贴 B站播放器面板截图要求照它做；并点名**清晰度/线路/画面比例/关注不要图标、小屏不要用图标**。定稿：

1. **底部播放行＝两端锚定双簇**（第十七轮用户定稿）：**左簇**=播放/暂停(错误→重试)·刷新(常驻·重连)·音量(T1 滑杆，图标=静音切换)·弹幕开/关；**右簇**=清晰度·线路·画面比例·倍速(回放)·窗口全屏(仅 Windows)·全屏；弹幕设置齿轮撤条（更多设置行唯一入口）。**单行不换行**（第七轮反馈）：T4 压缩字号 10.5/去前缀/去箭头保证 373px 一行放下（含回放倍速 chip），溢出时横向细滚动条兜底；回放 seek 独立在栏上方一行，不占控制行。T1 加音量滑杆与全标签。
2. **右上工具簇**（第十轮定骨架，第十七轮改成员）：截屏/录制/画中画/⋯更多（投屏移入更多面板 tile）；桌面单行图标、小屏文字芯片(截屏/录制/更多)，全档位常驻视频右上、跟随自动隐藏；**更多唯一入口=右上簇**（底部行与顶栏不再放更多）。画中画/投屏小屏仍进更多面板。**锁定/解锁钮独立右缘垂直居中**（第十二轮纠正，B站 app/腾讯视频/MX Player 防误触位）：观看态守卫、拇指弧内，锁定后唯一残留、同位置解锁；不进右上簇也不进更多。
3. **「更多」容器随尺寸（第九轮定稿，第十五轮照参考图重排）**：舞台宽 ≥720=**右列全高面板**（照 B站 web：覆盖聊天列、点外关闭、内部滚动、圆 tile 均匀网格 5 列），<720=**B站样式底部 sheet**（照 B站 app：「分享/工具/设置」分区分组、圆 tile 行）；内容同一套：分享圆 tile(分享/复制链接/外部打开/房间详情)＋带字工具 tile(截屏/录制/小窗播放/投屏/播放统计/切换房间/后台听，开关式 tile、不另设重复开关行)＋设置行：倍速行内分段、控件自动隐藏行内分段、清晰度/线路/画面比例/弹幕设置/定时关闭箭头行。锁定不在 tile（第十二轮：右缘独立，第十三轮已修正此处漏改）。**窗口级动作（窗口全屏）不进更多**。入口=右上簇⋯/更多（唯一）；打开期间暂停自动隐藏。
4. **页顶栏/视频左上条/胶囊**（第二十一轮用户定稿）：**顶栏=头像＋两行**——行1=主播名（14px 粗体）、行2=平台·类型（哔哩哔哩 · 电台·虚拟主播）；右侧=**关注纯文字**＋分享/详情/主题/折叠/窗口键；**标题+观看·已播=大屏（宽/常规/窗口全屏）视频左上玻璃条**——省略号兜底、悬浮显全文、点击开详情、跟随控件自动隐藏、锁定态消隐；紧凑=顶栏头像+主播/平台类型＋底面板房间信息条（标题+观看·已播）；全屏/横持=胶囊（行2 平台·类型，展开=标题+观看·已播+分享/详情）；PiP=标题条。
5. 无右侧栏、无折叠 deck、无图标堆砌；PiP 条单行容纳全量。
锁定态：视频内 chrome 全隐只留解锁钮；错误态：播放行出重试+画面错误卡。
画面比例选项：自适应(铺满舞台)/16:9/4:3/21:9（后三者 contain 真 letterbox），JS 按视频盒计算场景几何。
逐控件落位依据（频率×状态×层级三问、参考对照与用户拍板列）见样张 #map「控件落位分析」表；本文件只记结论，不重复论证。

### 竖屏补强

- **手机直播按视频形态分流**（第六十六轮用户参考图定稿）：真实竖屏视频继续满铺沉浸，并在画面下方显示紧凑聊天与固定输入框；横屏、方形、虚拟主播/多人画面改为完整适配舞台＋下方聊天＋固定输入框，不再把横屏内容铺满后遮挡。滚动覆盖与底部列表沿用既有弹幕显示方式且互斥；完整四 tab 聊天仍是临时展开面板，不是旧浮聊或第二套消息流。
- 竖屏全屏上滑唤出聊天面板（复用 RoomBottomPanel 内容），补"聊天不可达"缺口。

### 平台差异（2026-11-12 第八轮反馈定稿）

用户："不同平台还有不同的组件功能，比如 windows 上还有窗口全屏功能"。平台是策略表第三维：

| 组件 | Windows | macOS | Android | iOS |
|---|---|---|---|---|
| 窗口键 | − □ ×（自绘标题栏） | 红黄绿 | 无 | 无 |
| 窗口全屏 | **有**·铺满屏幕保留标题栏 | 无 | 无 | 无 |
| 系统全屏/剧场 | 有 | 有 | 系统全屏 | 系统全屏 |
| 画中画 | 应用小窗 | 应用小窗 | 系统 PiP | 系统 PiP |
| 投屏 | DLNA/Miracast | AirPlay/DLNA | DLNA/Miracast | AirPlay/DLNA |
| 手势/键盘快捷键 | 无手势·有快捷键 | 同左 | 有手势·无快捷键 | 同左 |

Windows 窗口全屏入口（第十五轮改）：播放行「全屏｜窗口全屏」**同行双芯片**＋标题栏 □ 键；全屏▾ 二选弹层删除（第十一轮的两入口方案废止其一）。窗口级动作不进更多面板。

## 现状审查（2026-11-12 第十六轮，双探索代理核实，仅事实与行号）

### 现状地图（关键锚点）

- **布局分支**：room_page.dart build 手写分支 L890-1374——悬浮窗 L890／竖屏全屏 L756-772（入口 L1134）／横持 L786-797（判定 L941）／竖屏流底部面板 L1167-1201／窄堆叠 L1149-1232／宽窗 L1234-1271／TV L1273-1338／ownsWindow 整页 L1364-1365。
- **身份散 5 处**：AppBar `_RoomTitleBar`（仅标题，L1511）／`_ChatRoomHeader`（L1539，宽列头 L1264+窄窗 L1229）／`_RoomHero`（L1840，竖屏面板头）／`_AnchorFollowChip`（player_surface L2083，immersive 顶条+折列两场景）／详情面板 `_Streamer`。关注按钮 3 个实现（`_FollowPill` L1652／chip 内嵌 L2159／`_DetailsFollow`）。AppBar 现无头像/人数/关注。
- **控制条**：`_ControlBar`（player_surface L2793-3052）画面底 Positioned（bottomInset/controlBarEndInset），非通栏；控件=播放/重试/弹幕组（开关+齿轮）/画质线路比例（`_StreamPickerRow` L1643，<600 fitOnly 移 ⋮）/窗口全屏（**仅条宽≥720，L2929/L2999**）/全屏（L3012）；回放另有 seek 行（L2939）。**缺**：音量条上入口（现仅滚轮/拖拽/↑↓）、倍速（media_core adapter 已暴露 `setRate` player_adapter.dart L91，不动内核即可接）。
- **右上工具**：`_PlayerTopBar`（L1782-2077）**仅 immersive/tv/横持显示**（identity L1276）→ **宽窗普通态无截屏/录制/PiP/投屏入口**（截屏仅 S 键、PiP 无入口）。簇内件：截屏 pill L1964／音频 pill L1953／`_PresentationCluster`（录制/PiP/投屏 L2465-2634，narrow<460 投屏录制退出）／More pill L1923。
- **更多**：⋮=DsMenuAnchor 固定下拉（AppBar `_RoomMenu` L1808-1829 / 画面条 More pill 两挂载）；`roomMenuItems`（L1716-1801）=切房/画质线路(compact)/投屏/睡眠定时/独立房间窗口/快捷键帮助。
- **锁定**：已有，右缘垂直居中（player_surface L1440-1454）✓位置同设计，但**仅 immersive** 显示。
- **弹幕**：flame 滚动层✓；弹幕设置面板已有（四滑杆+高级页，`_DanmakuSettingsControls` L2276-2395）与设计一致，直接保留。
- **聊天列**：折叠已接（chatCollapsedProvider+AppBar toggle+T 键）；**拖拽零接线**——ChatSplitter（186 行，拖/双击复位/键盘）与 chatPanelWidthProvider（280-520 持久化）已就绪但无消费方，宽度硬编码 360（L1239）；折叠态非 TV 无画面重开钮。
- **竖屏**：RoomBottomPanel 三停靠点（250/44%/68%+拉穿进全屏）已存在且 6 例护栏测试锁定，与设计同数值✓；横持 feedOnly 280 列✓已存在；**竖屏全屏无聊天入口**（`_buildPortraitFullscreen` L756-772 仅 swipe hint）。
- **断点**：840/600/480/280 与设计一致；720 已用于控制条（L2929）与设计同口径；缺 T1-T4 控件档位体系（现仅 narrow<460/crowded<320 两级）。
- **护栏**：仅 room_bottom_panel_test（6 例）；无 840 断点/布局分支护栏测试 → P1 验证门需先补最小护栏。
- **其他**：「直播中」徽标代码本无（P3 该项作废）；死代码确认：room_chat_stream（285 行，L1084 注释"已移除"）、chat_display_settings 的 chatMode/chatStreamCorner provider（仅 settings_refresh 引用）。

### 差距表（定稿 → 现状 → 落点）

| 设计定稿 | 现状 | 差距 | 步骤 |
|---|---|---|---|
| 身份唯一归属顶栏 | AppBar 仅标题，身份散 5 处、关注 3 实现 | AppBar 吸收头像/人数/关注；收编 4 widget；胶囊扩标题/人数/已播 | P2 |
| 控制条底部通栏两端锚定+scrim | 已在画面底但非通栏 | 通栏化+音量入口新增+倍速（回放，走 setRate） | P3 |
| 全屏｜窗口全屏同行文字芯片 | 已相邻两个图标钮 | 图标→文字芯片、撤 ≥720 门槛、<460 压缩「窗口」 | P3 |
| 右上簇全档位常驻（跟随隐藏） | 仅 immersive 顶条；宽窗普通态无会话工具 | 提为 surface 级常驻浮层，不依赖顶条形态 | P3 |
| 更多=右列全高 panel／分区 sheet | ⋮ 固定下拉菜单 | 新造两容器；roomMenuItems 迁移（见下）；撤两挂载点 | P5 |
| 聊天列可拖 280-520+折叠+重开条 | 折叠✓；拖拽零接线；无重开钮 | 接线 ChatSplitter+chatPanelWidthProvider；右缘重开条 | P3 |
| 锁定全档位 | 仅 immersive | 撤 immersive 门槛 | P5 |
| 竖屏全屏聊天可达 | 无聊天入口 | 上滑临时面板（复用 RoomBottomPanel 内容） | P4 |
| TV 留位 | TV 专属分支已存在（玻璃列 overlay） | P1 枚举映射现状分支，行为不变 | P1 |

### 两种显示方法 → 现状映射（第十六轮结论）

- **大屏（B站 web，图2/图4）**：`Row[stage+聊天列]` 骨架已同构；差「顶栏常驻身份」（=P2/P3）、「右列全高更多面板」（=P5 新造）、「底行动词全文字芯片」（=P3 升级）。
- **小屏（B站 app，图1/图3）**：三停靠点面板/横持单消息列已存在且数值与设计一致；差「sheet 分区分组」（=P5 新造）、「竖屏全屏聊天可达」（=P4）、「右上簇小屏文字芯片」（=P3 常驻化时一并落）。
- **内容迁移（roomMenuItems 六项去留）**：切换房间→工具 tile；画质/线路（compact 兜底）→撤（`_StreamPickerRow` 底条已承担）；投屏→撤（右上簇已有）；睡眠定时→更多设置行；**独立房间窗口→工具 tile（第十六轮新增内容项）**；快捷键帮助→设置行尾部（仅桌面臂）。

### 风险

- 护栏薄：P1 动手前先补「断点→形态枚举」最小护栏测试，否则「行为不变」无法自证。
- AppBar 高度 40/toolbarHeightOf → 设计 64/56/48：ownChrome 时 `WindowDragArea`（L1428）必须包住新身份块，拖拽区不得缩水。

## 实施步骤（按依赖排序，每步可独立验证）

| # | 步骤 | 主要路径 | 验证门 | 状态 |
|---|---|---|---|---|
| P0 | **补最小护栏**：断点→形态枚举测试（840/600/480 分界 × 竖屏流/横持），锁定现状行为基线 | 新 test/live/room_layout_guard_test.dart | analyze + 新护栏绿 | **已做**（7 例全绿） |
| P1 | 布局状态机 + chrome policy 表（纯重构，行为不变；tv 枚举映射现状玻璃列分支 L1273-1338） | room/layout/room_layout.dart（常量+枚举+resolve），room_page 构建分支改读机器旗标（assert 桥已撤，手算公式与 `_phoneLandscapeMaxHeight` 已删，见第二十七轮） | analyze ✓ + P0 护栏绿 ✓ + room_bottom_panel_test 绿 ✓ + 行为等值改写 ✓ | **已做**（内容盒级 wide 复查保留，属内容度量） |
| P2 | 身份唯一归属 RoomIdentityBar（顶栏/胶囊多态一件） | room/identity/room_identity_bar.dart 已建并接入 AppBar（两行=主播/平台·类型，头像带 live 环，`WindowDragArea` 包整块，高度≥56）；actions 增关注 pill+详情门；`_RoomTitleBar` 删除；标题移交 PlayerSurface（见 P3a）；`_ChatRoomHeader`/`_RoomHero`/`_AnchorFollowChip` 收编随 P3/P4 | analyze ✓ | **已做**（列头收编随 P3） |
| P3 | 宽窗骨架落 A：P3a 视频左上标题+数据条已挂（`_RoomTitleCaption`，宽/常规内联显示，跟随自动隐藏，点击开详情）；P3b 控制条已按双簇重排（左=播放/刷新/静音/音量滑杆(≥720)/弹幕，右=清晰度/线路/比例｜窗口全屏(撤 720 门槛)/全屏）；P3c ChatSplitter 已接线宽窗聊天列（拖拽 preview/松手 set 持久化/双击复位 340，宽度走 `chatPanelWidthProvider`，semanics 键 `chatColumnWidth` 新增于 room l10n）；P3d 右上簇已收口——更多 pill 内联常驻（`menuItems: widget.roomMenu` 不再按 immersive 门控）、投屏撤出条（split 簇只留录制/PiP，投屏在 ⋮ 菜单与（P5 后）更多面板）；P3e replay 倍速文字芯片已挂（循环 1.0/1.25/1.5/2.0，`handle.setRate`，引擎拒绝时芯片仍显示所请）；scrim/两端锚定经复核为现状已有（`_ControlBar` 底渐变 + `Positioned(left:0,right:inset)`），无需改动；右上簇成型（现挂顶条动词行内）随 P6 拆分顺带 | room_page.dart、player_surface.dart | analyze ✓ 全绿 + 测试 105/105 ✓ | **已做**（簇成型随 P6） |
| P4 | 竖屏：竖屏全屏聊天可达——`_buildPortraitFullscreen` 加聊天面板（`_portraitChatOpen` 状态，下方 62% `RoomGlassCard`+`RoomChatPanel(translucent)`，把手点击/下滑关闭，离开竖屏全屏自动复位）+ 开门 pill（`DsIcons.messageCircle`，位于还原区上方，Tap 开启不用手势避免与设置冲突） | room_page.dart | analyze ✓ + 底部面板 6 例绿 ✓ | **已做**（横持/紧凑复检随 P5） |
| P5 | 更多容器：新造 `room/more/room_more_menu.dart`——`showRoomMore` 双形态（≥720 右停靠全高 panel 宽 372、顶让位 56；<720 分区 sheet ≤76% 高；`showGeneralDialog` 滑入、点障碍关），内容=分享圆钮行（shareRoom/copyRoomLink/openRoomExternally/详情）+工具 tile（截屏/录制/画中画/投屏/纯音频/切换房间/新窗口，各按能力门控）+设置行（自动隐藏 1–10 滑杆、清晰度/线路/比例（关容器后走 `roomStreamPickerAskProvider`）、弹幕设置、睡眠定时、快捷键说明（桌面））；入口=右上簇⋯唯一：`roomMenuItems`+`_RoomMenu` 删除，PlayerSurface/顶条参数 `roomMenu/menuItems` 改 `onMore`；撤条上 cast pill（split 簇只留录制/PiP，投屏移容器 tile）；锁定撤 immersive 门槛（`!mini && (_locked‖showBar)`）并删 didUpdateWidget 自动解锁；`RoomStreamPicker` 增 `fit`；死代码清除：room_chat_stream 删（grep 零引用）、chatMode/chatStreamCorner provider+键+refresh 列表清；l10n 增 chatColumnWidth/moreTools/moreSettings | room_page.dart、player_surface.dart、more/room_more_menu.dart（新）、chat_display_settings、settings_refresh、room l10n | analyze ✓（room+test/live 0 issues）、format ✓、grep 零引用 ✓；测试结果见第二十四轮 | **已做**（Esc 关闭于第二十六轮补齐） |
| P6 | 巨石按区拆分（纯移动，Dart `part` 方案——私有名零改名、入口 import 路径不变）：room_chat 1472→入口 222+feed 405+line 460+composer 185+tabs 194；room_page 2031→入口 1468+bar 134+hero 435；player_surface 3297→入口 1501+stage 158+top_bar 452+pickers 196+danmaku 267+pip 295+control_bar 440 | room/** | analyze ✓（room+backup+test/live 0 issues）；测试构建归用户 | **已做**（两入口的巨型 State 类无法跨文件，如实超 500，见第二十五轮） |

每步开工前 `git status` 复查共享文件归属；format 只点本轮改过的单文件；提交按 pathspec、英文信息。

## 禁区与约束

- 不动：录像 lane 文件（recorder_page/recorder_library_pane/recorder_card_parts）、直播设置导航顺序、live_sites 站点包、播放内核/media_core、AppShell。
- 保留：剧场模式（参考没有≠该删）、player_overlay 玻璃浮层标准（全播放页共用）、现有全部功能（零回退）、三停靠点数值、断点现值。
- 主题走现有 token + 玻璃两滑杆策略；舞台恒深色；文案走 slang。
- 运行时验收归用户（analyze 绿即交付，不跑 build/截屏）。

## 进度回填

- 2026-11-12：方案 A 选型确认；交互原型+设计文档 room-ui-spec.html 交付并浏览器实测（七形态/折列/弹层/发送/录制/屏蔽/明暗零报错）。
- 2026-11-12：用户反馈信息条改置顶 ⇒ 宽/常规/紧凑三档身份并入顶栏（与返回/主题/⋮/窗口键同条），视频不再被信息条切高度；原型与本文档同步更新，待复验后进入 P1。
- 2026-11-12：第二轮反馈 ⇒ 控制条定稿底部通栏两端锚定（窄收拢+⋮兜底）；自动隐藏组扩到胶囊/scrim/手势带/PiP条；删「直播中」徽标。原型已更新并复验。
- 2026-11-12：第三轮反馈 ⇒ 补全 19 项控件（含画面比例/倍速/seek/锁定/重试/统计/切房等），按视频宽四档排版 T1–T4，T4 用控件 deck 保证全控件可达；⋮ 收窄为房间级操作。原型已更新并复验。
- 2026-11-12：第四/五轮反馈 ⇒ 否掉单行堆砌与折叠 deck；定稿四个归属家（底部播放行/右上玻璃簇/右侧控制条/页顶栏），右侧控制条宽窗竖条常驻、窄屏单行芯片常驻、沉浸右缘竖玻璃条；零折叠面板。原型已更新并复验。
- 2026-11-12：第六轮反馈 ⇒ 否掉右侧栏；照 B站播放器面板定稿：底部播放行全文字芯片（小屏零图标、关注纯文字），次级进 B站样式「更多」底部 sheet（圆 tile+带字动作 tile+设置行/分段/开关），右上簇仅桌面。原型已更新并复验。
- 2026-11-12：第七轮反馈 ⇒ 控制栏单行不换行：T4 压缩字号/去前缀/去箭头，373px 含回放倍速仍一行；seek 独立栏上方；七形态单行+无横向溢出复验过。
- 2026-11-12：第八轮反馈 ⇒ ① 视频区只留滚动弹幕：删底部浮动聊天（fstrip/开关/pref 计划全撤）、置底展示与醒目入弹幕层；② 平台维度：Windows 窗口全屏（第八形态 winFull，□ 键/全屏▾/更多行三入口）+−□×，macOS 红黄绿，移动端无窗口键；策略表加 Platform 第三维+平台差异表。复验：八形态单行无溢出、顶栏无溢出、winFull 进出/平台切换/全屏▾/mac 绿点/移动全屏流程全过、滚动弹幕仅上区飞行、零控制台报错。
- 2026-11-12：第九轮反馈 ⇒ 更多容器随尺寸分流：舞台≥720=玻璃 panel（右下锚定/点外关闭/内部滚动）、<720=B站 sheet，内容同一套；顺带修 row* 行开弹层后容器 DOM 残留（改 render 再 openOvl）、后台听去重为开关式 tile（删重复开关行、标签不再折行）。复验：wide/theater/phoneLand/regular=panel、compact/portraitFull=sheet，panel 在框内且不压顶栏、tile 高度齐平、audio tile 开关保持容器、Esc/点外/× 关闭、rowq/rowd 正确交接弹层、零控制台报错。
- 2026-11-12：第十轮反馈 ⇒ 常用会话工具放出右上：右上簇=截屏/录制/画中画/投屏/锁定/⋯更多（桌面图标、小屏文字 截屏/录制/更多，全档位），更多唯一入口移右上簇；底部播放行与顶栏撤更多。复验：七形态簇单行且在视频内、与胶囊/聊天退出钮零重叠、T1 六图标/锁定只留解锁、簇开 panel/sheet 正常、录制簇钮红点状态同步、底行仍单行、顶栏无溢出、零控制台报错。
- 2026-11-12：第十一轮反馈 ⇒ 窗口全屏撤出更多（"窗口全屏咋能跑更多去"）：窗口级动作只留标题栏 □ 键与全屏▾ 二选两入口；更多只装会话工具与播放设置。复验：panel/sheet 均无窗口全屏、全屏▾ 二选与 □ 键进出 winFull 正常、窄桌面窗顶栏 □ 键仍在、零控制台报错。
- 2026-11-12：第十二轮反馈 ⇒ 锁定钮移右缘垂直居中（"锁定图标应该在右侧中间位置"，B站 app/腾讯/MX 防误触惯例），撤出右上簇与更多；锁定态唯一残留同位解锁；顺带修 PiP 锁定态解锁钮被 CSS 隐藏、regular 形态漏挂锁定钮。用户批评"没有分析乱设计"⇒ 文档新增「控件落位分析」表：频率×状态×层级三问，逐控件给参考依据（B站 app/web·YouTube·腾讯视频·MX Player）与用户拍板列。复验：七形态锁定钮垂直居中且与簇/胶囊/聊天退出钮/底行零重叠、锁定/解锁/PiP 锁定流程全过、更多无锁定、零控制台报错。
- 2026-11-12：第十三轮（文档一致性梳理，无代码改动）⇒ ① 事实核实：room_page 行数 2083→2082、巨石总计 9,548→9,545；`room_chat_stream` 零引用成立、`chat_splitter` 仅 huya 在用（P5 结论维持）、断点 840/600 与代码 `kRoomWideBreakpoint`/compact 一致、横持 480/280 与 `_phoneLandscapeMaxHeight`/`_phoneLandscapeChatWidth` 一致。② 五区表修正：截屏/录制/PiP/投屏归右上簇（第十轮口径补齐）、锁定归右缘（第十二轮口径补齐）、「更多」唯一入口改右上簇（撤页头 ⋮ 旧口径），互动区补常规/横持/剧场归属。③ 策略表修正：控制条「视频底浮层」→底部通栏口径；次级动词 ⋮→右上簇「更多」；PiP 次级动词→全量在条；PiP 身份→隐藏(仅标题条)；横持右上簇→文字 3 芯片。④ 缺口补齐：TV 枚举留位说明（`Env.isTv` 仅壳层、room 无 TV 分支，TV 焦点/10ft 另立任务）、锁定挂起手势作用域、音量 T1–T4 分档、横持"单列"矛盾更正为双列。⑤ 样张同步修正（见样张同日记录）。
- 2026-11-12：第十四轮（样张排版/UI 优化，无规格变更）⇒ 控制台参数分五组（形态·平台/控件布局/弹幕/外观·主题/状态模拟）；「控件位置」卡片长文改八项要点网格（顺带修正残留的"锁定小屏进更多面板"旧口径）；策略表加斑马纹+悬停高亮；视频内设计标注 .an 半透明模糊化（与真实 UI 区分）；竖屏全屏身份胶囊 max-width 70%→60%（消除与右上文字簇碰撞）；三停靠点提示字号 9→10；补 `data-zcode-design` 标记（浏览器设计工具可拾取元素）。div 配平与 JS 绑定 ID 经脚本核验，浏览器渲染复验归用户。
- 2026-11-12：第十五轮（用户提供 4 张 B站参考图：app 竖屏 sheet/web 宽屏更多面板/手机横屏全屏/web 直播页；要求先做显示排版分析再定方案）⇒ ① **全屏+窗口全屏同行**（用户点名）：底行最右改「全屏｜窗口全屏」同行双芯片（仅 Windows 显示后者，T4 压缩为「窗口」），删除全屏▾ 二选弹层，标题栏 □ 键保留；② **大屏更多容器改右列全高面板**（AskUserQuestion 用户拍板，照图2 B站 web）：覆盖聊天列、顶随顶栏高度避让、点外关闭/Esc、内部滚动，圆 tile 统一网格 5 列（分享 4+工具 7）；③ **小屏 sheet 照图1 分区分组**：「分享/工具/设置」小节标签+圆 tile 行+工具圆 tile 网格（tile 由方圆角统一为圆形 46px）；④ 小屏右上簇保持「截屏/录制/更多」（AskUserQuestion 用户拍板，不改 B站 分享+⋮）；⑤ 顺带修正 md 第十二轮漏改：「更多」tile 清单里的「锁定」移除。已确认不变项：底行只放播放动词、锁定右缘、更多入口右上簇唯一、内容同一套容器随尺寸。样张与台账同步更新；渲染复验归用户。
- 2026-11-12：第十六轮（真实代码现状审查，双探索代理 + 人工复核，无代码改动）⇒ 审查 room_page/player_surface/room_controller/room_chat 及 shared/player 现状并回填「现状审查」节：①差距定位——身份散 5 处（AppBar 仅标题）、控制条非通栏、⋮ 固定下拉、**宽窗普通态无截屏/录制/PiP/投屏入口**（_PlayerTopBar 仅 immersive 显示）、聊天拖拽零接线（ChatSplitter+chatPanelWidthProvider 已就绪无消费方）、竖屏全屏无聊天入口、锁定仅 immersive；②好消息——断点 840/600/480/280 与设计全一致、三停靠点面板已存在且数值相同（6 例测试锁定）、锁定位置已是右缘垂直居中、弹幕设置面板四滑杆已与设计一致、全屏/窗口全屏已相邻（仅差图标→文字与撤 720 门槛）、TV 分支已存在可映射枚举；③事实修正——「直播中」徽标代码本无（P3 该项作废）、回放倍速可行（media_core adapter 已暴露 setRate，不动内核）、护栏仅 room_bottom_panel_test 6 例（新增 P0 补断点护栏）；④roomMenuItems 六项去留定案（切房/独立窗口→工具 tile，睡眠/快捷键→设置行，画质线路/投屏撤重复）；⑤P1-P6 全部挂上行号锚点并新增 P0。方案已达可开工状态，等用户确认后进入 P0/P1。
- 2026-11-12：第十七轮（用户反馈"越改越差"，点名组件排版重定）⇒ ① **底行双簇**（用户逐项点名）：左簇=播放暂停·刷新(常驻重连)·声音·弹幕（弹幕从右簇移左、设置齿轮撤条归更多设置行）；右簇=清晰度(原"画质"更名贴B站)·线路·画面比例·倍速(回放)·窗口全屏·全屏，两端锚定；② **右上簇改成员**：截屏/录制/画中画/更多（投屏撤出簇归更多 tile，此前为第十轮五件套）；③ **顶栏瘦身**（用户："标题加分区等太长了"）：删「标题—分区」，改两行=名字+认证／观看数·已播时长，标题分区只在详情面板+全屏胶囊展开出现；④ 音量统一为图标=静音切换（T1 加滑杆），撤小屏音量弹层（手势/滚轮/键盘已覆盖）；⑤ 样张内 8 处规格表格/要点网格同步，md 五区表/控件清单 1/2/4 同步。同步项：错误态重试与刷新共用（错误时刷新钮隐藏避免重复）。待浏览器复验后同步到实现方案 P3 锚点描述（_ControlBar 控件清单同步该双簇顺序）。
- 2026-11-12：第十八轮（用户纠正："是优化不是把标题分类删掉"，要求重新设计归属而非删除）⇒ 标题/分区回归并重新定家：① 宽/常规顶栏改两行——第一行「名字+认证+分区小徽章（chip，短文本正好）」、第二行「标题独占（省略号兜底+悬浮显全文+点击打开房间详情）」，观看数·已播移回右侧独立数据区（不再挤占身份行）；② 紧凑竖屏=底面板顶部新增信息条（标题省略+分区徽章），对齐 B站 app「标题在视频下方」惯例；③ 全屏/横持胶囊展开与 PiP 标题条维持原样；④ 实现 P2 映射更新：_ChatRoomHeader(L1539) 的 标题/分区 信息并入 RoomIdentityBar 两行结构，分区渲染为 chip。教训记录：信息删除前必须先找到新家，「显示过长」的解法是分层与省略，不是移除。
- 2026-11-12：第十八轮补充（用户拍板）⇒ 删掉名字旁的认证 ✓ 徽章（无信息量）：顶栏/全屏胶囊/详情面板三处同步移除；实现映射：RoomIdentityBar 不含认证徽章。
- 2026-11-12：第十九轮（用户纠正："大屏标题应放直播左上角""别我说啥改啥，认真设计"）⇒ 标题的归属按观看语境系统化定家：① **内联大屏（宽/常规/窗口全屏）=视频左上玻璃条**——省略号兜底、悬浮显全文、点击开详情、跟随控件自动隐藏组、锁定态消隐；② 顶栏回归**单行**（名字+分区 chip｜观看·已播数据区｜关注+系统键），第二行删除；③ 紧凑=面板信息条维持、全屏/横持=胶囊展开维持、PiP=标题条维持。**设计原则沉淀：标题的"家"随观看语境变化——内联贴画面、全屏进胶囊、小屏贴视频下方；页面 chrome 只管身份与动作，不承载内容说明。** 实现映射更新：P2 RoomIdentityBar=单行（名字+分区），标题条归 P3 舞台层（PlayerSurface 内新增、跟随 controlsAutoHideSeconds），宽窗普通态因此获得标题可见性（此前无）。
- 2026-11-12：第二十轮（用户明确"标题栏第二行放名字+分区"）⇒ 视频左上标题栏定稿为**两行堆叠**：第一行=标题（省略·点击开详情），第二行=名字+分区徽章（无头像）；顶栏=纯系统条（返回+观看·已播+关注+分享/详情/主题/折叠/窗口键），不含身份。紧凑形态维持原样（顶栏名字+面板信息条标题分区）。实现映射：PlayerSurface 新增 vhead 双行玻璃条（宽/常规/窗口全屏），跟随 controlsAutoHideSeconds 与锁定消隐。
- 2026-11-12：第二十轮修正（用户严正纠正："是在标题栏，不是视频左上方"）⇒ 撤销视频左上叠层（vhead 全部移除，残留 grep=0），**最终定稿：页面标题栏两行**——行1=标题（省略·悬浮全文·点击开详情）、行2=小头像+名字+分区徽章；右侧观看·已播数据区与动作簇（关注/分享/详情/主题/折叠/窗口键）垂直居中；视频画面左上保持无叠层。紧凑维持单行。实现映射更新：RoomIdentityBar 两行结构置于 AppBar 内，AppBar 高度维持 64/56，`WindowDragArea` 包整条。教训补记：位置类反馈中的歧义词（"标题栏"=页面顶栏，而非标题条）必须在动手前用一句话复述确认，不再靠猜。
- 2026-11-12：第二十一轮（用户给出明确终稿）⇒ 顶栏重设计定稿：**顶栏=头像＋两行（行1 主播名、行2 平台·类型）**，右侧关注+系统键；**大屏视频左上=标题+观看·已播 双行玻璃条**（vhead，跟随自动隐藏/锁定消隐）；**小屏=标题+观看·已播 放入面板房间信息条**（pinfo，B站 app 标题在视频下方惯例）；胶囊行2 改平台·类型、展开补观看·已播；A/B/C 顶栏切换器按约删除（选择器/绑定/状态位全清，残留 grep=0）。实现映射：RoomIdentityBar=头像+主播名/平台·类型两行；PlayerSurface vhead=标题/数据两行；紧凑 RoomBottomPanel pinfo=标题/数据。校验：JS 语法 ✓、div 296/296 ✓、残留 0 ✓、浏览器截图确认 ✓。
- 2026-11-12：第二十三轮（代码实施第二阶段：P4 + P3e）⇒ ① **P4 竖屏全屏聊天可达**：`_buildPortraitFullscreen` 增聊天面板——`_portraitChatOpen` 状态（离开竖屏全屏自动复位）、下方 62% 玻璃面板（`RoomGlassCard`+`RoomChatPanel(translucent)`，把手 tap/下滑关闭）、开门 pill（`DsIcons.messageCircle`+`t.room.expandChat`，置于还原区上方，用 tap 而非手势以免与聊天设置互斥）；② **P3e replay 倍速**：控制条右簇增倍速文字芯片（循环 1.0/1.25/1.5/2.0，`PlayerHandle.setRate`，引擎拒绝时按 hongguo 先例吞错并保持所请显示；rate 读取 `handle.rate`，芯片只在 replay 房间出现）；MediaBarButton 是纯图标按钮（label 只作 tooltip），故芯片用 `_StreamPickerRow` 的文字+描边写法。验证：room+test analyze **0 issues**、护栏+底部面板 **13/13** 全绿。**未做**：P5 更多容器、P6 拆分；运行时验收归用户。
- 2026-11-12：第二十四轮（代码实施第三阶段：P5 更多容器 + 死代码收尾）⇒ ① **新造 `room/more/room_more_menu.dart`**：`showRoomMore` 双形态容器（≥720 右停靠全高 panel 宽 372 顶让位 56；<720 分区 sheet ≤76% 高；showGeneralDialog 滑入、点障碍关、barrierLabel=更多），内容=分享圆钮行（分享/复制链接/外部打开/详情）＋工具 tile（截屏 canCaptureScreenshot 门控/录制/画中画 pipAvailable 门控/投屏 lines 门控/纯音频/切换房间/新窗口 offersRoomWindow 门控）＋设置行（自动隐藏 DsSlider 1–10、清晰度/线路/比例行先 pop 再走 roomStreamPickerAskProvider（`RoomStreamPicker` 增 `fit`）、弹幕设置走 SettingsSectionRoute、睡眠定时、快捷键说明仅非手机）；② **入口收口唯一**：PlayerSurface/顶条 `roomMenu/menuItems` 参数改 `onMore`，`roomMenuItems`+`_RoomMenu`（~120 行）删除、DsMenuAnchor 两挂载撤除；③ 条上 cast pill 撤除（split 簇只留录制/PiP，投屏在容器 tile 可达）；④ 锁定撤 immersive 门槛（`!mini && (_locked||showBar)`）并删 didUpdateWidget 自动解锁；⑤ **死代码清除**：room_chat_stream.dart 删（grep 零引用）、chatMode/chatStreamCorner provider+键清、补漏：backup_settings 两条死备份项（danmaku.chatMode/chatStreamCorner）与 settings l10n 10 对死键（chatPresentation*4+chatStreamCorner*6，均 grep 零 dart 引用）删除、slang 重生成；room l10n 增 moreTools/moreSettings。验证：analyze（room+features/backup+test/live 作用域）**0 issues**（最终状态）、format ✓、grep 残留 0、lan_sync_scopes_test 6/6（backup 删除影响面）；**test/live 全量未在最终状态执行（按用户指示测试构建归用户自行执行；此前房间代码终态快照为 105/105）**。**未做**：P6 拆分；Esc 关容器未接（遗留 P6 顺带）；运行时验收归用户。
- 2026-11-12：第二十五轮（代码实施第四阶段：P6 巨石拆分收尾）⇒ ① **方案**：Dart `part` 纯移动——三巨石转库+part 文件，私有名零改名、入口 import 路径与公开 API 不变（`RoomChatPanel`/`chatSeenEmotesProvider`/`RoomPage`/`followsRoomProvider`/`PlayerSurface`/`PictureActionButton`/`kPlayerStageColor`/`RoomStreamPicker`/`roomStreamPickerAskProvider`/`roomRecordingTaskOf`/`toggleRoomRecording`/`toggleRoomPip` 均保持入口可见）；不用 import+公开化改名，避免把 30+ 私有类泄进模块 API；② **room_chat 1472→5 文件**：入口 222（枚举+emotes provider+面板）、room_chat_feed 405（_chatStateArea+_ChatFeed）、room_chat_line 460（_ChatLine/_ChatName/_ChatHover/墨色三 helper/_giftOf/_superChatPrice/_SenderTag）、room_chat_composer 185、room_chat_tabs 194（noticeBar+superChat+shield）；③ **room_page 2031→3 文件**：入口 1468（RoomPage+State）、room_page_bar 134（followsRoomProvider+_roomAppBar+_FollowPill+_ChatColumnToggle）、room_page_hero 435（hint+列头+hero+_Elapsed+_SleepChip）；④ **player_surface 3297→7 文件**：入口 1501（_openReplays+墨色常量+PictureActionButton+PlayerSurface+State+_veilOf）、stage 158（backdrop/ambient 三件+_PictureDrag）、top_bar 452（caption+_uptimeText+顶条+State+_AnchorFollowChip）、pickers 196（_StreamPickerRow+枚举+ask provider+_lineShortLabel/_lineDetail）、danmaku 267（弹幕簇+设置面板+录制/PiP 公开动词+_NarrowRecordingUnderMenu）、pip 295（_PresentationCluster+_PipBar/_PipButton）、control_bar 440（控制条+State+_BarDivider+_IdleWakeStrip+_RestoreSwipe）；⑤ **偏差如实**：两入口文件超 500（1468/1501）——`_RoomPageState`（~1380 行）与 `_PlayerSurfaceState`（~1220 行）在 Dart 里类体不可跨文件，再拆需把方法组提炼为新类（超出纯移动口径，未做，另立任务）。验证：`dart format` ✓、analyze（room+features/backup+test/live）**0 issues**；**测试与构建按用户指示归用户执行**（此前三轮快照：护栏 7 例+底部面板 6 例+test/live 105/105 均在拆分前的代码态）。**至此 P0–P6 全部完成**；运行时验收归用户。
- 2026-11-12：第二十六轮（P5 遗留补齐：Esc 关闭更多容器）⇒ `room_more_menu.dart` 增 `_RoomMoreEscape`——`CallbackShortcuts`+`SingleActivator(LogicalKeyboardKey.escape)`→`Navigator.pop`，`Focus(autofocus: true)` 保底持焦；焦点落入 tile 后快捷键仍在其子树生效（键事件冒泡至最近含绑定的祖先）；showRoomMore 文档口径同步为"barrier tap or Escape to close"，panel/sheet 两形态同享。验证：format ✓、room analyze **0 issues**；运行时验收归用户。**余项**：两入口巨型 State 类的方法组提炼（>500 偏差修正，行为级重构，另立任务待确认）。
- 2026-11-12：第二十七轮（P1 收尾：policy 表全量收编）⇒ room_page 构建分支改读布局状态机——撤手算 `landscapePhone` 公式与 assert 桥，`landscapePhone`/`wideWindow` 直接取 `RoomLayout.resolve` 的 `landscapePhone`/`windowClass`（等值改写：`!landscape && width≥840` ≡ `class==wide && !landscape`）；`_phoneLandscapeMaxHeight` 常量随公式删除（机械值由 `kRoomLandscapeMaxHeight` 与护栏测试钉住）；内容盒级 `wide` 复查（`constraints.maxWidth`，聊天列吃宽后的再判定）保留，属内容度量非窗口度量，机器不越权。验证：format ✓、analyze（room+test/live）**0 issues**。**State 提炼评估结论（第二十六轮余项）**：入口行数地板=imports+widget(~280)+字段+生命周期(~200)+build 体(room_page 510/player_surface 577)；仅搬 helper 组（可编译验证）→入口仍 ~900-1050 超 500，不付；达标须分解 build 闭包为带参 mixin 方法——转写风险真实存在而 test/live/运行时验收尚未在用户手里执行，**决定冻结代码待用户验收**；分解方案保留（分段带参提炼，编译器可查类型、运行时需回归），验收通过后按需另启。
- 2026-11-12：第二十八轮（用户运行时反馈"实现与设计稿 UI/行为/布局不符"⇒ 全量重审计 + 差异修复第一、二批）⇒ ① **重读设计原型全文（1263 行 CSS+HTML+JS），逐区审计得差异表 A–G**：A=内联视频右上应为单一悬浮玻璃簇（截屏/录制/画中画/⋯，窄屏文字芯片 截屏/录制/更多），实现却是分散 pill 行（音频+截屏+录制/PiP+⋯+折列主播芯片）；B=全屏/剧场身份应为玻璃胶囊（头像+名+平台·分区+关注+展开→标题/观看/已播/分享/详情）+右上文字钮（聊天/退出），实现是全宽渐变身份条；C=控制条应全文字芯片（弹幕文字开关、齿轮撤条、窗口全屏/全屏文字、T1=≥960 全标签+音量滑杆），实现是图标混合+齿轮；D=紧凑应为 拖手柄+pinfo 信息条（标题+观看·已播）+tabs+三停靠，实现是旧 _ChatRoomHeader 卡；E=更多面板应为玻璃+「更多」标题栏+X，工具 tile=截屏/录制/小窗/投屏/**统计**/切房/后台听，自动隐藏=分段；F=PiP 条应全量图标（17 键）+左上标题条；G=页顶栏缺分享钮、紧凑顶栏多按钮。根因：实施时只对齐了"簇成员归属"，外壳沿用了旧组件形态，analyze 绿不验形状；② **修复 A（落地）**：新增 `_TopToolCluster`（top_bar part）——玻璃 pill 一枚、DsIcons.ellipsis（水平 ⋯ 合原型 i-more）、录制态 danger 红、窄图(<460)文字芯片且撤画中画；内联挂载替换 `_PlayerTopBar`（后者仅余 immersive/tv/onTitle 形态，identity 参数与 false 分支、`_PresentationCluster.split` 分支随死代码清除；音频 pill 撤出视频顶（更多 tile 仍可达）、折列主播芯片撤（身份在页顶栏常驻）；`_NarrowRecordingUnderMenu` 迁 top_bar part）；③ **修复 C（落地）**：新增 `_BarChip`（控制条文字芯片：icon/svg+可选文字+selected+dimmed+TV 焦点环）；弹幕=文字芯片（弹幕/弹幕 关，关态变暗，**齿轮撤条**——`onDanmakuSettings/danmakuSettingsAnchor` 参数、State 的 `_danmakuSettingsOpen/_danmakuSettingsAnchor/_toggleDanmakuSettings/_closeDanmakuSettings`、PopScope 分支、条上弹幕设置浮层全部移除，设置走更多面板的弹幕设置行→弹幕样式页；danmaku part 两组件删除、录制/PiP 公开动词迁 pip part）；窗口全屏=文字芯片（选中态 tint）、全屏=文字芯片（原型无 on 态）；播放/重试 T1(≥960) 图标+文字；音量滑杆 720→**960**（T2 不出滑杆，第十三轮口径）；l10n 增 danmakuChip/danmakuChipOff/fullscreenChip（中英）；④ **刻意差异（记账）**：更多面板的弹幕设置行维持"跳弹幕样式页"（原型为画内快捷滑杆面板+高级按钮跳页，快捷面板暂不建页级宿主，后续可补）；验证：format ✓、analyze（room）**0 issues**；测试/构建归用户。**余项**：B 胶囊、D 紧凑 pinfo、E 更多面板材质/标题栏/tile/分段、F PiP 全量条、G 顶栏分享+紧凑顶栏精简（按此顺序续作）。
- 2026-11-12：第二十九轮（差异修复第三批：B 全屏/剧场/横持/竖屏全屏身份胶囊）⇒ ① **`_PlayerTopBar` 收敛为 TV 专属**（top_bar part）：构造裁至 `{room,onLeave,onWake,onMore,endInset}`，fullscreen/portraitExit/onTitle 参数与对应分支删除，返回 pill 恒显（t.common.close）；文档注明其余沉浸形态改画胶囊+工具簇（gcap/tcluster）；② **新 `_ImmersiveCapsule`**（top_bar part）：玻璃 pill=头像(DsAvatar sm)+主播名/平台·分区两行+关注钮（未关注=accent 底、已关注=onVideo 悬浮底，heartCrack/heart 图标，同 TV 条 _AnchorFollowChip 口径）+chevronDown/Up 展开钮；展开行（.xtra）=标题 · 观看数 · 已播 · 分享(下划线链接→shareRoom) · 详情(下划线链接→showRoomDetails)，Text.rich+WidgetSpan，maxLines 2 省略；身份半区按压=onTitle（横持房间卡移交）否则 showRoomDetails；ConstrainedBox(maxWidth 420) 对应原型 .gcap max-width 60% 封顶；③ **新 `_ModeExitChip`**（top_bar part）：玻璃文字钮（gbtn 退出），标签按形态=退出全屏/退出窗口全屏/退出竖屏全屏/退出剧场，onPressed=widget.onLeave（room_page `leave()` 先退模式后退房间，与原型 exitfull 同义）；④ **入口挂载重构**（player_surface.dart）：`capsuleIdentity = !tv && (immersive || portraitFullscreen || onTitle != null)` 局部；内联形态（vhead 标题条+悬浮簇）与胶囊形态互斥；胶囊形态挂左上胶囊(top:12/start:12)+右上列（退出芯片+悬浮簇，spacing s4，对应原型 tcluster 落 top:54）；TV 保留全宽顶条；`room_details.dart show shareRoom` import 补入；⑤ **刻意差异（记账）**：原型沉浸形态右上文字钮含「聊天」（剧场开覆盖抽屉/竖屏全屏开底部面板），实现暂无聊天抽屉回调且剧场聊天抽屉为既有缺口，本批不挂聊天钮，待抽屉功能另立任务一并补。验证：format ✓、analyze（room）**0 issues**；测试/构建归用户。**余项**：D 紧凑 pinfo、E 更多面板材质/标题栏/tile/分段、F PiP 全量条、G 顶栏分享+紧凑顶栏精简。
- 2026-11-12：第三十轮（差异修复第四批：D 紧凑拖手柄+pinfo 信息条+三停靠）⇒ ① **停靠几何升为共享 API**（room_bottom_panel.dart）：`_Stops`→公开 `RoomPanelStops`，`_stops/_stopOf/_target/_entersFullscreen` 提为 `RoomBottomPanel.stopsOf/stopOf/nearestStop/entersFullscreen` 公有静态（sheet 私有方法改委托，行为零变化，guard 测试面不变）；② **新 part `room_page_compact.dart`**：`_CompactRoomBody`（fCompact 堆叠形态）=Expanded 画面（吃面板余高，AspectRatio 保形）+grip 拖手柄行（48px 触达行+38×4 圆条，垂直拖 120–greatest）+面板（动画 spring 与 sheet 同源）=pinfo+Expanded(chat)+stops 行；松手=最近停靠（甩动优先），拉穿最低档（距离≥clamp(30%·least,72,144) 或 900fling+28px）→竖屏全屏（与 sheet 同一 `entersFullscreen` 语言）；旋转/缩窗时钳回最近档；`_RoomPanelInfo`（pinfo）=标题（省略+悬浮全文 tooltip+点击详情+hover accent）+tstat（**观看数** 观看 · 已播 **_WatchedClock**，数字 w700，逐秒走字），单行 6/12 padding+底描边；`_PanelStops`=停靠：250px/44%/68% 三芯片（当前档 accent 描边+加粗，点击落档）+「· 拉穿最低档进竖屏全屏」提示，Wrap 防窄溢出；③ **接线**：紧凑堆叠分支（非竖屏流/compatibility）旧 `picture+SizedBox+maxPicture/desired 手算` 全撤换 `_CompactRoomBody`；**竖屏 sheet 面板头 `_RoomHero` 大卡→pinfo**（第二十一轮"小屏=pinfo"定稿落地，身份在页顶栏、标题数据在面板头、聊天多得一卡高度）；④ **死代码清除**：`_RoomHero`+`_Elapsed`+`_SleepChip` 删（sheet 头换 pinfo 后零引用），`_ChatRoomHeader` 撤 `hoverStats` 参数与 false 分支（紧凑用途已不存在，宽列 hover figures 恒开），`showRoomSleepTimer` 撤出 room_page import show 列表，room_page_hero 435→176 行；⑤ **l10n**：room 增 panelStops（停靠：/Stops:）+panelStopsHint（拉穿最低档进竖屏全屏/Pull past the lowest stop for portrait full screen），statWatched zh 已观看→**已播**（对齐原型 gcap xtra 与 pinfo 同词），slang 重生成。验证：format ✓、analyze（room+test/live）**0 issues**；测试/构建归用户。**余项**：E 更多面板材质/标题栏/统计tile/隐藏分段、F PiP 全量条、G 顶栏分享+紧凑顶栏精简。
- 2026-11-12：第三十一轮（差异修复第五批：E 更多面板玻璃+「更多」头部+统计 tile+自动隐藏分段）⇒ ① **容器材质**：panel/sheet 的不透明 surface→`RoomGlassCard` 磨砂玻璃（`RoomGlassCard` 增可选 `borderRadius` 覆写：panel 停靠右缘、仅 start 侧圆角，对齐原型 `morepanel` 14px 单侧圆）；**panel 头部 `.ph2`**=「更多」(w800)+关闭 ✕（新 `_CloseButton`，30×30 hover 亮，pop），头部下描边分隔，面板体内滚（旧版无滚动、短窗溢出风险顺带修复）；sheet 保持把手无头部（原型 sheet 口径），分组标签按原型口径 panel 隐、sheet 显（`_RoomMoreContent(labeled:)`）；② **工具 tile 对齐原型 fCompact 七件**：截屏/录制(录制中变体)/小窗播放/投屏/**播放统计**/切换房间/后台听——**统计 tile 新增**（DsIcons.gauge，handle 门控，pop 后翻 `playerStatsVisibleProvider`；**房间画面新挂 `PlayerStatsOverlay`**（其余四个播放页早已挂、房间漏挂——右上图层，非 mini），provider 文档纠正「I 键」说法为 tile 入口）；**新窗口 tile 删除**（offersRoomWindow 判定、roomPlaylistProvider import、openRoom 调用随之清）——记账：新窗口本为第十三轮房间菜单迁移项，原型 morepanel 七件无它；独立窗口仍可从详情面板/其他入口到达则路径不变，若原型口径为唯一口径需用户验收确认；③ **自动隐藏=分段**：更多面板滑杆行→`_Seg` 分段芯片（`.sg`：常显/2s/4s/6s/10s，当前值 accent 底 w800；滑杆遗留的中间值不高亮直至点选）——**配置域扩容**：`kControlsAutoHideSecondsMin` 1→**0**（0=常显，set 控件 doc 同步），player_surface `_scheduleHide` 0 时不启定时器，设置页滑杆 detail 0 显「常显」（新增 settings.controlsAutoHideAlways 中英），双入口共用同一 provider 永不一致；④ 面板宽 372/顶部让位 56 维持（原型 360/顶栏高差为像素级差异未改）。验证：format ✓、analyze（room+features/settings）**0 issues**；测试/构建归用户。**余项**：F PiP 全量条+标题条、G 顶栏分享+紧凑顶栏精简。
- 2026-11-12：第三十二轮（差异修复第六批：F PiP 全量图标条+顶部标题条）⇒ ① **`.piptitle` 标题条**（新 `_PipTitle`）：左上 dark scrim 圆 pill（scrimDeep+pill 圆角），「主播名 · 标题(12字截断…)」，strip 可拖窗（`startDragging`，吃掉原本落在画面上的拖拽）+双击还原，对齐原型 top:8/left:10；② **`.pipbar` 全量图标条**（`_PipBar` 改 stateful）：28px 渐变条→**36px 玻璃条**（shade 渐变+顶描边，对齐原型 height:36/glass/border-top），**移到画面底部**（旧实现竟挂 top:0）；按钮列表（解锁态 13 键，顺序照原型）：播放/暂停、静音切换、倍速(仅回放，`_PipSpeedChip` 循环 1.0/1.25/1.5/2.0，与控制条芯片同语言)、弹幕开关（切 `miniDanmakuVisible`，关态变暗）、截屏（canCapture 门控）、录制（录制中 danger 红）、定时（showRoomSleepTimer）、后台听（on 态 accent）、切房（showRoomSwitcher）、**统计**（翻 `playerStatsVisibleProvider`，**统计浮层撤 mini 排除**——PiP 窗内也可显示，其余四个播放页同款）、锁定、返回应用、关闭；**锁定态只余解锁键**（原型 fPip locked 口径）；窄窗横向滚动（原型 overflow-x: auto）；`_PipButton` 增 lit/danger/dim 三态墨色；`_toggleLock`/`_locked` 接入（PiP 窗内锁定与主窗各自独立 State，窗内自洽）；拖手柄图标与空档拖拽撤除（画面本身就是拖拽面，见 onPanStart mini 分支，条上不再重复）。**记账偏差**：画质/线路/比例三拾取与弹幕设置（齿轮）不进 PiP 条——ask 通道指向主窗拾取器（画中画窗按了会开在主窗），设置页整页也不宜渲染进小窗，需窗内拾取器宿主另立任务；PiP 内 seek 条（原型 pipseek，仅回放）同属该任务。验证：format ✓、analyze（room）**0 issues**；测试/构建归用户。**余项**：G 顶栏分享+紧凑顶栏精简。
- 2026-11-12：第三十三轮（差异修复第七批：G 顶栏分享+紧凑顶栏精简，**A–G 审计修复收官**）⇒ ① **分享钮补入页顶栏**（新 `_ShareButton`，room_page_bar part）：`_roomAppBar` actions 在详情键前插入 share（`DsIcons.share`→`shareRoom`，detail 门控，tooltip 底出）——原型 sys 组头即分享；② **紧凑顶栏精简**：`width < kRoomCompactBreakpoint(600)` 时 actions 只留 关注 pill + 窗口键（ownChrome 桌面才有），分享/详情/主题/聊天列折叠全部撤出——原型 compact topbar 口径（`compact?'':sys`），这些动词的既有家：分享/详情在更多容器（分享圆钮行/详情行）、pinfo 标题点击亦开详情、主题在设置；`_ChatColumnToggle` 维持自折（<840 已不显示）。验证：format ✓、analyze（room+test/live）**0 issues**；测试/构建归用户。**至此第二十八轮差异表 A–G 全部落地**：A 悬浮工具簇、B 身份胶囊+退出芯片、C 控制条文字芯片、D 紧凑 grip+pinfo+三停靠、E 更多面板玻璃+头部+统计+分段、F PiP 全量条+标题条、G 顶栏分享+紧凑精简；遗留记账：剧场聊天抽屉（B/E 均涉及）、窗内拾取器（F）、横持语义（原型 tcluster 落位）、主题色 tile/倍速分段细节、PiP seek。运行时视觉验收与测试构建归用户。
- 2026-11-12：第三十四轮（A–G 后续优化第一批：剧场聊天抽屉 + PiP 窗内拾取器 + 统计快捷键 + 回放倍速分段）⇒ ① **剧场聊天抽屉**（第二十九/三十一轮记账项落地，原型 fTheater `.chat.glassy`）：新 part `room_page_theater.dart`——`_TheaterChatDrawer` 玻璃列沿窗口右缘满高（`RoomGlassCard` 仅 start 侧圆角，宽=聊天列宽设置 clamp(280, 窗宽 44%)），内容=`RoomChatPanel(translucent)`，tab 行尾挂 ✕（`trailing` 参数，该参数本为剧场列而设）；页面 `_theaterChatOpen` 状态（`PresentationMode.fullscreen` 即剧场 ownsWindow 分支 Stack：画面+scrim(0x59 黑，点外关)+抽屉；离开剧场自动复位；Esc 先关抽屉再退模式）；**PlayerSurface 增 `onChatDrawer/chatDrawerOpen` 参数**，沉浸右上列（gbtns）增「聊天/收起聊天」文字钮（复用 `_ModeExitChip`，文档泛化为 gbtn 文字钮），仅在页面有抽屉可开时出现——B/E 批的「聊天钮依赖抽屉缺口」就此闭合；窗口全屏（winFull）无抽屉（原型口径）；② **PiP 窗内拾取器**（第三十二轮记账项落地）：`_PipBar` 增 画质/线路/比例三枚 `DsMenuAnchor` 菜单钮（`_PipMenuButton`，当前项打勾）——`selectQuality/selectLine/setFit` 直连控制器，不走指向主窗的 ask 通道；统计钮图标 gauge→**activity**（与其他播放页一致，gauge 让位画质）；③ **统计 I 键**：`RoomShortcutAction.stats`+KeyI 绑定（非 TV），帮助表同步出行，兑现 provider 文档口径；④ **更多面板回放倍速分段**：`_Seg` 泛型化（`T extends num`），设置区首行增倍速 seg（0.75/1.0/1.25/1.5/2.0/3.0×，仅回放且 handle 在，原型 moreInner 同款，与控制条倍速芯片同一 setRate）。验证：format ✓、analyze（room）**0 issues**（每步均绿）；测试/构建归用户。**余下记账**：PiP seek 条（窗内拾取器宿主已有，seek 属回放域另议）、横持 tcluster 落位核对、主题色 tile。
- 2026-11-12：第三十五轮（A–G 后续优化第二批：PiP 回放时间线 + 横持退出钮纠偏，**后续优化项全部清零**）⇒ ① **PiP 回放时间线**（第三十二轮记账项落地，原型 `.pipseek`）：新 `_PipSeek`（pip part）——位置/DsSlider/时长三段行（44px 数字标签，vod 页同款 idiom：拖动即显指尖秒位、松手 `handle.seek`），挂画面 bottom:42（图标条上方 6px），`_PipBar` 增 `transport` 参数（表面 State 的 `_transport` 快照透传）；显示条件=回放（isRecord 或 非直播且有时长）且未锁定，与控制条 seekLine 同判据；② **横持退出钮纠偏**（"横持 tcluster 落位核对"的发现）：普通态胶囊形态=手机横持，退出芯片此前误标「退出剧场」（theaterOff 的 `_` 兜底），改 `t.common.close`（横持不是演示模式，动词就是关房间——`onLeave` 在普通态=路由退出，标签与行为自此一致；竖屏全屏分支保留 portraitFullscreenExit）；③ "主题色 tile" 记账注销：核对原型 moreInner/sys 组，主题钮家在页顶栏 sys 组（第三十三轮 G 已交付 `ThemeModeToggle`），更多面板本无主题 tile，系笔记误差。验证：format ✓、analyze（room）**0 issues**；测试/构建归用户。**至此台账所有已知差异与记账项全部闭环**；运行时视觉验收与测试构建归用户。
- 2026-11-12：第二十二轮·续（P3 余项）⇒ ① **P3c 聊天列可拖**：`ChatSplitter` 接入宽窗分支（`columnWidth` 改读 `chatPanelWidthProvider`，拖拽 preview/松手 set/双击复位 340；上限仍 `columnMaxWidth`）；l10n 增 `chatColumnWidth`（中英）并 `dart run slang` 重新生成；② **P3d 右上簇收口**：更多 pill 不再按 immersive 门控（`menuItems: widget.roomMenu` 恒传，内联右上有了唯一更多入口）；投屏撤出内联条（split 簇仅录制/PiP，投屏在 ⋮ 菜单可达，零回退）；③ scrim/两端锚定复核为现状已有，记账不改。验证：room+test analyze 0 issues、测试 105/105 全绿；全仓 analyze 仅 1 条 iptv 存量 info（该文件非本轮触碰；工作区另有用户并行的 iptv/live_iptv/live_storage 改动，与本轮无关、未触碰）。
- 2026-11-12：第二十二轮（代码实施第一阶段：P0+P1+P2+P3a/P3b）⇒ ① **P0**：`test/live/room_layout_guard_test.dart` 7 例（840/600 分界、横持旗标、桌面短窗），全绿；② **P1**：新建 `room/layout/room_layout.dart`（kRoomWideBreakpoint=840/kRoomCompactBreakpoint=600/kRoomLandscapeMaxHeight=480 + RoomWindowClass 枚举 + `RoomLayout.resolve` 工厂），room_page 常量改为委托（`_wideBreakpoint`/`_phoneLandscapeMaxHeight`）、构建入口接 `RoomLayout.resolve`（assert 桥接校验一致），原公开常量名由导入供给；③ **P2**：新建 `room/identity/room_identity_bar.dart`（头像 live 环 + 两行主播名/平台·类型，骨架占位防跳动），`_roomAppBar` 重写：高度 ≥56、title=RoomIdentityBar（ownChrome 时 WindowDragArea 包裹）、actions 增 `_FollowPill` 与详情门（ChromeIconButton+badgeInfo），`_RoomTitleBar` 删除（标题移交播放器）；④ **P3a**：player_surface 新增 `_RoomTitleCaption`（标题/观看·已播两行玻璃条，PlayerGlassPill 承载，点击 showRoomDetails，宽/常规内联跟随自动隐藏，immersive/tv/竖屏全屏不挂）；⑤ **P3b**：`_ControlBar` 双簇——左簇新增 静音切换（`t.room.mute/unmute`，状态回读 setState 刷新）与音量滑杆（DsSlider 0-100，≥720 显示），窗口全屏按钮撤 ≥720 门槛全档位可见；验证：`flutter analyze`（room+shared/player+test）**0 issues**、全仓 analyze **0 issues**、护栏 7 例+底部面板 6 例全绿。**未做（后续轮次）**：P3 通栏 scrim/右上簇常驻浮层/ChatSplitter 接线/倍速、P4 竖屏聊天、P5 更多容器（含投屏迁更多——现仍可从 ⋮ 菜单到达，无功能回退）、P6 拆分；运行时视觉验收归用户。

- 2026-11-12：第三十六轮（用户拍板：直播间不需要 seek——seek 属红果短剧/bilibili 视频/虎牙回放视频域；撤直播间改动并把设计语言带去其它播放模块）⇒ ① **撤 PiP 回放时间线**（第三十五轮①整项回退）：`_PipSeek` 删、`_PipBar` transport 参数与挂载层撤、mount 的 bottom:42 时间线层删；**控制条既有的回放 seek 行保留**——房间内播放的虎牙回放/bilibili 回放正是用户点名的 seek 目标，行仅在回放房出现，直播房不受影响；② **0=常显 跨页回归修复**（第三十一轮 E 引入的适配面缺口）：hongguo `_scheduleHide`、vod `_scheduleHide`、wallpaper_video_player `_scheduleHideBar`（media_preview 的 barHideAfter 宿主）此前读 0 会 `Duration(0)` 立即隐藏——三处均增 `<=0 跳过`（常显=播放中条不隐）；IPTV 未动（其 info 条 6s 固定、不读该设置，且为用户并行开发区，是否接入留给用户）；③ **统计 I 键补齐**：hongguo/vod 的 CallbackShortcuts 表在 keyF 后增 `KeyI → playerStatsVisibleProvider.toggle()`（非 TV，与房间同键同面板）；media_preview 无既有快捷键表，维持菜单入口。验证：format ✓、analyze（room/hongguo/vod/settings 四作用域）**0 issues**；测试/构建归用户。**其余播放页与房间设计语言的差异面（统计浮层四页均已挂、菜单入口三页均有）核对完毕，本轮不再有已知缺口。**

- 2026-11-12：第三十七轮（用户「继续」拍板 IPTV 接入）⇒ `iptv_play_page` `_showInfo` 撤固定 6 秒，改读 `controlsAutoHideSeconds`（0=常显：换台提示条不再自动隐，直到下次换台；>0 按设定秒数隐）——settings.dart 本已导入，零新增依赖。验证：format ✓、analyze（iptv）**0 issues**；测试/构建归用户。**候选待用户确认**：vod/hongguo 两页的画中画窗 chrome 是否对齐直播间 F 条（13 键玻璃条+标题条）——两页无设计原型背书，不经审计不动手，等用户立项。

- 2026-11-12：第三十八轮（vod/hongguo 画中画窗差异审计，探索代理全量清点，无代码改动）⇒ ① **架构事实**：两页 pip 走 `modeOwnsWindow` immersive 分支（vod :1470-1472 / hongguo :1209-1212），渲染的是与全屏同一套沉浸面（非裸画面）；pip 窗=独立窗口+独立 Navigator（window_root :86-141），窗内菜单/面板/弹层均落窗内，与直播间同机制；**两页 immersive 分支均不包 CallbackShortcuts**（键盘在 pip 窗内全盲）。② **共同缺失**（对照直播间 F 条）：窗口拖动零接线（两页对 windowsPipWindowProvider 零引用，仅窗顶 resize band）、双击恢复零接线（vod 双击=±10s/播放暂停、hongguo=播放暂停——视频语义该保留，恢复应挂标题条）、关闭窗口动词缺、控件锁缺、**Esc 未绑**；**pip 态动词错位**：两页顶部「退出全屏」pill 与 hongguo 底栏全屏钮（:2240-2244 无 pip 门控）在 pip 态按下会**切系统全屏而非回页面**（与第三十五轮横持退出钮同类错位）；vod 顶部 pip-exit 钮才是恢复动词。③ **两页既有优势（保留，不换直播间条）**：vod=缓冲/章节/预览进度行+两端时间、上下分段 chip、画质/分段/倍速/字幕四选、弹幕开关+设置直达、收藏、投屏、横向滚动兜底；hongguo=选集网格、右侧动作栏（下一集/赞/收藏/评论/分享）、睡眠定时（菜单）、长按倍速。④ **候选方案待确认**：P1 pip 态动词纠偏（退出 pill→恢复回页面+label 改 pipOff，含 hongguo 底栏全屏钮门控）；P2 标题条承载窗口拖动+双击恢复；P3 关闭窗口动词（需先核实两页窗口宿主 API）；P4 immersive 态 Esc=退出 pip 回页面。

- 2026-11-12：第三十九轮（用户确认立项：vod/hongguo 画中画窗对齐直播间窗口层，P1–P4 全量落地）⇒ ① **P1 动词纠偏**：vod 顶 strip 前导 pill 在 pip 态改绘 恢复动词（pip-exit.svg + `t.room.pipOff` → `_togglePip` 即 `_exitTo(_returnMode)` 回页面），非 pip 态维持退出全屏；action pill 的 pip 钮在 pip 态隐藏（前导已是同一动词，不再重复）；hongguo 同改前导 pill，底栏全屏钮加 pip 门控（pip 中收起——小窗没有自己的全屏可切）；② **P2 窗口拖动+恢复**：两页顶 strip 标题区（Expanded 文本）包 GestureDetector——pip 态 `onPanStart` → `windowsPipWindowProvider.startDragging`、`onDoubleTap` → `_togglePip` 恢复（房间 `_PipTitle` 同对动词；全屏态 strip 保持惰性不抢手势）；③ **P4 owned-window 键盘**：两页 immersive 分支包 `CallbackShortcuts`+`Focus(autofocus)`——Esc=`_leave`（退出所在模式：pip 回页面/全屏回布局）、I=`playerStatsVisibleProvider.toggle()`（非 TV；tv 局部上提至分支前），pip 窗内键盘自此不再全盲（chromium 自动隐藏时焦点随 chrome 消失属既有限，常显下恒可用）；④ **P3 关闭窗口**：核实 `roomLeaveProvider` 在 window_root :148-153 对非主窗 override 为 `host.close`（通用窗口关闭动词，经 app.dart 导出，两页零新增 import）——两页顶 strip 末尾（vod 在 morePill 后 / hongguo 在角簇后）pip 态增 ✕ 玻璃 pill：先 `_handle?.pause()` 再 close（窗体 dispose 的 silence+release 兜底音频不外泄），主窗（provider=null）不显示。**两页内容条（进度/选集/字幕/弹幕/动作栏等）按第三十八轮结论原样保留**。验证：format ✓、analyze（vod+hongguo）**0 issues**；测试/构建归用户。

- 2026-11-12：第三十九轮·补（同类错位清尾+全仓校验）⇒ hongguo 错误浮层「回选集」在 pip 态原会 `_toggleFullscreen`（落入全屏而非回选集页）——改读 pip 态走 `_togglePip` 回页面（全屏态维持原语义）。**全仓校验**：`flutter analyze`（纯 live 全应用）+ `test` 作用域 → **0 issues**（含用户自有并行的 iptv/live_iptv 等改动区）。

- 2026-11-12：第三十九轮·补二（死键清尾+入口去重）⇒ ① room `openInNewWindow` 死键删除（第三十一轮新窗口 tile 撤除后零 dart 引用；中英 json 同删，slang 重生成，json 校验过）；② hongguo ⋮ 菜单的 pip 项在 pip 态隐藏（`pipIn && !pipInMode`，图标简化为进入态）——顶 strip 前导 pill 已是恢复动词，菜单不再重复同一动词（与 vod 第三十九轮①同口径）。其余候选键逐一核查存活（theaterOff/theaterOn=media_preview、fullscreenOn/Off、windowFullscreenOn/Off、portraitFullscreenExit、danmakuChipOff、moreTools/moreSettings、panelStops/Hint、controlsAutoHideValue 均有引用）。校验：format ✓、analyze（hongguo/vod/live 三作用域+**纯 live 全应用+test**）→ **全部 0 issues**；测试/构建归用户。

- 2026-11-12：第四十轮（「继续」触发 State 提炼的"安全部分"尝试 → **尝试失败，全额回滚，冻结结论加强**）⇒ ① 尝试：把两入口的**方法组**（room_page 生命周期/浮窗/面板簿记 239+28 行、竖屏全屏/横持/切房 176 行；player_surface 拾取机制 98 行、画面手势/弹幕持有/HUD 235 行、tv scope/veil 22 行）以 P6 纯移动口径搬入新 part 文件——**前提误判**：P6 移动的是顶层类/函数，而本次搬的是 `_RoomPageState`/`_PlayerSurfaceState` 的**类成员**，Dart 类体不可跨文件，成员出类即失去 `mounted`/`_panels`/`_openPanelKind` 等接收者（304 errors）；② 回滚：以块长反拼原文件（part 文件为块源、@override 上锚定拼接点）、撤 part 指令、删三个新文件、恢复 pickers/stage 追加块——analyze **0 issues**、行数回到 1500/1523（与提取前一致），无一残留；③ **结论入账**：两入口剩余的 >500 偏差是 Dart「类体不可跨文件」的**结构性结果**——build 体（room 540/surface 612 行）与其依赖的字段/生命周期同生共死；唯一达标路径就是第二十七轮冻结的带参 mixin 分解（编译器可查类型、运行时需回归），**该路径维持冻结，且本次失败即其风险的实锤演示**。不建议再以"纯移动"口径重试。验证：format ✓、analyze（room）**0 issues**；测试/构建归用户。

- 2026-11-12：第四十一轮（「继续」授权的 State 提炼以**扩展（extension）机制**落地，第四十轮失败口径的可行解）⇒ ① **机制**：Dart 类体不可跨文件（第四十轮实锤），但同库 part 文件里的 `extension _RoomPageLifecycle on _RoomPageState` / `extension _PlayerSurfacePictureGestures on _PlayerSurfaceState` 可跨文件承载 State 成员且完整保有 `this`（私有字段/mounted/ref 全解析）；顶层函数（`_veilOf`/`_panelWidth`）本就可自由移动；**纯机械搬移，零逻辑改动**；② **迁移清单**：room_page 1666→**1081**——lifecycle part 258（写后帧/朝向/屏幕常亮/app 生命周期暂停/画中画簿记/浮窗武装/面板栈 `_onRoomPanelChanged`+`_showRoomPanel`）、layouts part 183（竖屏全屏/手机横持/画面比例/切房滑动）；player_surface 1501→**1173**——gestures part 242 新建（画面 tap/长按/弹幕持有与消息/HUD/拖亮/滚轮音量/手势边缘/飞行弹幕配置）、pickers part 追加拾取机制 98、stage part 追加 `_tvScope`+顶层 `_veilOf`；③ **机制的三条硬约束（全部落地并记账）**：(a) extension 成员**不可覆写父类**——`didChangeAppLifecycleState` 搬入 extension 后 `WidgetsBindingObserver` 的回调分发会静默失效（lint=override_on_non_overriding_member，本质是行为破坏而非风格问题），已搬回类体（dispose 之后）；今后凡 `@override` 的 State 成员必须留在类体；(b) extension 内不可裸引宿主类 static——`_phoneLandscapeChatWidth` 限定为 `_RoomPageState.` 前缀、`_panelWidth` 从 extension static 改为库级函数；(c) extension 调 `setState` 触发 invalid_use_of_protected_member（receiver 本就是 State 实例，语义安全）——四个承载 part 文件头加 `ignore_for_file` 与两句缘由注释；④ **过程偏差如实**：中途解析曾报 428–501 issues，三处根因均已修复——三个新 part 文件漏写 `part of` 头（被当独立库解析，几百个 undefined 即源于此）、wrap 脚本对已包裹文件二次包裹（双 extension 头+残留旧 doc 碎片，两文件按块重建）、build 的 `@override` 被切进 gestures 块尾；⑤ **验证**：format ✓、analyze（room）→（lib+test 全量）**两轮 0 issues**；入口仍超 500 的偏差=build 体（同第二十七轮口径），进一步达标需分解 build 为分段方法，仍属冻结事项；测试与构建按用户指示归用户执行；运行时行为等价性由「纯机械搬移+编译器全检」背书，视觉/运行时验收归用户。

- 2026-11-13：第四十二轮（用户点名「虎牙视频UI和播放页面也有优化，只要涉及播放都要优化，比如录制播放等」+ 拍板补下载 ⇒ 全部播放面对齐直播间设计语言，P0–P3 四批落地）⇒ 双探索代理全量盘点（各播放页动词矩阵 × 9 项共享基建）后实施：① **P0a 虎牙视频页表现层整套接入**（`huya_video_player_page.dart` 742→1413，此前无全屏/无统计/无快捷键的裸播放器）：全屏/窗口全屏/画中画三形态（roomPresentationProvider）+沉浸分支 Esc/I、覆盖条（strip=返回|退出 pill+标题+截屏+小窗+✕，pip 标题拖动+双击恢复）、底栏=seek 行(VodSeekBar)+文字芯片（播放/静音+音量/时钟/清晰度/倍速/窗口全屏/全屏）随 controlsAutoHideSeconds 自动隐藏（0=常显）、统计浮层+I 键、截屏（capturePlayerFrame，canCaptureScreenshot 门控）、键盘全量（space/F/I/Esc/↑↓音量/←→递增 seek/,/. 倍速步进/M 静音/TV 唤醒）、VodPictureGestures 手势面（tap 开关 chrome/双击 ±10/横扫 scrub/竖拖音量/滚轮/长按 3x）、geometry 双驱动喂养、后台门 BackgroundPlaybackGate、常亮、朝向策略；PageHeader 撤除（strip 即页头，vod 同口径）；② **P0b 虎牙下载**（用户拍板「补下载」）：新 `huya/controller/huya_downloads.dart`（502 行）——持久化队列（StoragePrefs 'huya.downloads'，跨会话续传 .part+range/200/416 语义照 vod）、单车道、任务时经 `HuyaVideoApi.detail` 重解析新鲜地址（签约 URL 不入库）、按观看清晰度取源（缺失回落最优）、文件落站内视频文件夹、复用 vod 的文件名助手；页内接入=strip 下载钮+画面进度 pill（运行中转圈+百分比+暂停；暂停/失败态=恢复/重试 pill，弥补暂无管理页）+入队三态 toast+完成 toast（ref.listen 相变）；l10n 增 vod.downloadResume（恢复下载/Resume download）slang 重生成；③ **P1 回放页对齐**（`archive_player_page.dart` 448→1181，虎牙/斗鱼/SOOP 回放共用）：同 P0a 全套口径（覆盖条+芯片栏+统计+I/Esc/截屏/键盘/手势/后台门/双驱动/常亮/朝向），分P行保留常态页布局（沉浸态暂无分P入口，记账遗留）；弹幕层与开关原样保留；④ **P2 IPTV 补角**（iptv_play_page，用户并行开发区，仅增量）：I 键（统计）、pip 窗内 CallbackShortcuts（Esc=还原/I=统计）+窗内统计浮层挂载、✕ 改走 roomLeaveProvider（host.close，先 pause）、控制条/光标隐藏改读 controlsAutoHideSeconds（撤固定 3s，0=常显；信息条原本已读）、画面挂 RecordingIndicator 录制红点（呼吸点+计时+点击停止，对齐直播间录制反馈）；⑤ **P3 零散补缺**：hongguo——pip 驱动喂养补齐（此前只喂 fullscreen，小窗锁 16:9）、,/.\u3000倍速步进+M 静音+←→ 递增 seek（5/10/20 逐级，与 vod 同语言）、条上窗口全屏芯片（_desktop 门控）；media_preview——pipOwned 裸舞台→窗口层三件套（恢复 pill+标题拖动/双击还原+✕ 走 roomLeaveProvider）+窗内 Esc/I 键；⑥ **决策点回执**：录制不进点播型页面（vod/hongguo/虎牙视频/回放——录制引擎面向直播流，点播的动词是下载，vod/hongguo 已有、虎牙本轮补齐）；各页 ⋮ 下拉→玻璃更多面板维持另立任务；⑦ **过程如实**：`dart format` 目录级运行时顺带规整了 hongguo 模块 10 个本轮未触碰文件的纯格式差异（逐文件核对 vs HEAD 均为 format-only、无语义混入，无用户未提交工作受影响）；验证：format ✓、analyze 逐批（huya/archive/iptv/hongguo/media_preview）全 0 issues、最终 lib+test 全量 **0 issues**；测试与构建按用户指示归用户执行。**遗留记账**：虎牙/回放沉浸态无分P入口（需玻璃面板另立）、虎牙下载无管理页/设置 pane（当前以页内 pill+文件落盘覆盖基本环，管理面待用户立项）、IPTV 窗口全屏动词缺、iptv 嵌入态光标隐藏语义复核归用户、运行时视觉验收归用户。

- 2026-11-13：第四十三轮（用户「开始」触发第四十二轮遗留批次清尾：A 回放页沉浸态分P入口 / B 虎牙下载管理面 / C IPTV 窗口全屏动词）⇒ ① **A 回放页沉浸态分P**（`archive_player_page.dart` 1181→1250）：启用全 App 播放器统一弹层语言（shared 的 `PlayerPanelHost`+`PlayerOverlayPanel`+`PlayerPanelOption`，即 vod 拾取面板同一套）——沉浸态条上增「分P」芯片（仅 `segments.length > 1` 且 immersive 时出现，`KeyedSubtree` 锚点+`_barAnchor` 供宿主居中测量），面板列 P1..Pn（SOOP 按 order、斗鱼按序号，当前项打勾），选分P先收面板再 `controller.open`；`_scheduleHide` 增 `_partsOpen` 守卫（面板开着 chrome 不隐，随 bar 隐藏而收起）；常态页的分P行原样保留；② **B 虎牙下载管理面**：新 `SettingsSection.huyaDownload`（虎牙模块此前无任何设置页——`module_navigation` 的 huya 模块注释原话"Huya has no settings page of its own yet"）+ 新 pane `huya/pages/huya_downloads_pane.dart`（199 行）：全队列行式管理（任务名+相位字幕+进度条/速度、行尾相位动词钮=暂停/恢复/重试/打开、⋯ 菜单=打开文件/打开文件夹/删除文件（destructive）/移除任务）+ 下载文件夹行（openDownloadedPath，与 vod 同一 appPaths.videos 存放点）；ripple 全套：settings_sections 枚举+label/desc 双 switch+groupHuya 三表（label/desc/icon）、module_navigation huya 模块 settingsGroups 增自有组（单节组按 settingsSolePageOf 折叠，不重复占行）、settings_page dispatch+barrel import（huya.dart 增导出 pane）、settings_search 两条命中、settings l10n 增 huyaDownloadTitle/huyaDownloadDescription（中英，slang 重生成）；pane 文案复用 vod/common 既有下载键（零新增冗余键）；③ **C IPTV 窗口全屏动词**：条上全屏钮前增窗口全屏芯片（`_desktop` 门控+pip 态隐退，`toggleWindowFullscreen` 直连，选中态 tint），与直播间/vod/hongguo 条上双动词同一口径——iptv 此前是唯一没有窗口全屏的播放页；④ **过程如实**：一处 python 脚本转义事故——`'P\${part.order}'` 被 bash/python 双层转义写成字面 `\${`（插值失效，Dart 字符串显示原文），use_raw_strings lint 兜住，已修为真插值；hongguo 目录级 format 的教训生效，本轮各目录 format 均 0 changed（未再波及未触碰文件）；⑤ **验证**：format ✓、analyze（archive/iptv/huya/settings/app 五作用域逐批）全 0 issues、最终 lib+test 全量 **0 issues**；测试与构建按用户指示归用户执行；运行时视觉验收归用户（分P面板居中弹出/选集切换、pane 行操作与删除文件、窗口全屏进出）。

- 2026-11-13：第四十四轮（用户「继续 该走的功能不能少」⇒ 差距表剩余缺口清尾：睡眠定时四页接入 + media_preview 沉浸态键盘）⇒ ① **睡眠定时接入 vod / 虎牙视频 / 回放 / IPTV 四页**（此前仅房间与红果有，对照差距表该列为四页全空）：房间既有模式照搬——入页捕获 `sleepTimerProvider.notifier` 并设 `onFire_ = _onSleepFire`（fire=handle.pause+`t.room.sleepDone` toast，房间同款），离页 `onFire_ = null` + `Timer.run(start(null))` 解除武装（Timer.run 即房间的写后帧口径，dispose 期 ref 不可用）；面板入口 `showRoomSleepTimer`（room_panel 直引，page-agnostic，room.dart barrel 未导出 panels 维持原 API 面）；**入口落位**：vod ⋮ 菜单尾部增「定时关闭」行；虎牙视频/回放两页 strip 增 ⋯ 玻璃 pill（此前无更多菜单，睡眠作为"选择"进 ⋯ 与 vod 同口径，pill 行=动作、⋯=选择）；IPTV 页头 demoVerbs 增「定时关闭」verb（宽头按钮/窄头 ⋯ 折叠双形态自动覆盖，直播/ASMR 语义）；四页 fire 语义统一为**暂停**（直播频道与视频都是"看到这里睡着"）；② **media_preview 沉浸态 Esc/I**：非 pip 沉浸分支包 CallbackShortcuts+Focus(autofocus)——Esc 走 `_leave`（抽屉先让、再退全屏，与 PopScope 同序）、I 翻统计浮层（此前该页无任何键盘绑定）；③ **过程如实**：iptv import 插入一度把多行 import 语句拦腰截断（`iptv_user_agent.dart'` 无分号续行），解析报 16 错，已按字母序重排至 `live/recorder` 之后（recorder < room）修复；archive/huya 同类 directives_ordering 一并按序归位；④ **验证**：format ✓、analyze（vod/huya/archive/iptv/media_preview 五作用域）**0 issues**、lib+test 全量 **0 issues**；测试与构建按用户指示归用户执行；运行时验收归用户（定时面板弹出/到点暂停+toast、离页解除、各页 ⋯ 与页头 verb 落位）。
- 2026-11-13：第四十五轮（用户「红果短剧我一直觉得详情版面不好看帮我优化一下」→ 提案9点 → 用户「继续」授权实施）⇒ 红果剧集详情页对齐剧集家族标准（`hongguo_series_page.dart` 547→618）：① 页面骨架加阅读宽度上限——`_body` 的滚动内容套 `Center`+`ConstrainedBox(maxWidth: 1100)`（与 vod season 同读宽），宽窗口不再把字拉过一版头能承受的宽度，货架/相关/评论同受益；② 海报位重做——88×118 小图改 **3:4 大海报**（宽窗 200 / 窄窗 116，`LiveWindow.isCompact` 判定），底部 `kRoomCoverScrim` 渐变压脚，右上角**评分强调章**（accent 底 + onAccent 字 + 圆角章 + numeric w700，照抄 vod `_scoreBadge` 制式，rating>0 才出现）；③ 标题升格 heading w600 两行；④ 徽章行=排行榜奖杯（warning 保留）+ 分类徽章 + 评分章（角与行各说一次分，vod 同款双置）；⑤ 弱信息行降格——状态/热度/播放/粉丝/点赞/集数收进一行灰 caption（两行封顶），评分从该行摘出（升级为章）；⑥ 进度条脱离信息列——有进度时在按钮上方独立成条（第N集·时长 + HongguoProgressStripe）；⑦ 按钮全面降为 sm 且只留一个主声——▶ 继续观看/立即播放（唯一 primary）→ 从头看（secondary，仅有进度时）→ ♡ 收藏（ghost，收藏态只换 heart/heartOff 图标+文字，不再变 primary）→ 云收藏（ghost，登录态）→ 分享（ghost 纯图标 `DsButton.icon`，vod 惯例）；⑧ 简介保留 3 行 TextPainter 折叠原机制；⑨ DsCard 外壳拆除，头直接落页面（`_SeasonHead` 同款无卡）。验证：hongguo 定向 analyze **0 issues**、全量 lib+test analyze **0 issues**、dart format 已过（仅触碰本文件）。**未做/归用户**：视觉验收与运行验证归用户；架子（剧集货架/相关/评论区）本轮未动（收益于宽度上限），玻璃 more 面板共享组件化仍是挂账项。
- 2026-11-13：第四十六轮（用户「继续」接四十五轮未动项 → 提案5点 → 用户「开始」授权）⇒ 红果详情页剩余段落优化（页级节奏 + 评论区语言统一）：① 页级分隔线对齐 vod season 家族节奏——`hongguo_series_page.dart` 列 children 在 head 之后补唯一一条 `DsDivider`（DsDivider 取自身 1px 无边距，s16 间距不变），货架/相关/评论之间仍纯间距；② 剧集货架段头补总数（`hongguo_episode_shelf.dart`）：`剧集` → `剧集 · N`（vod 同款 `episodes · length`），≤20 集不翻页的剧此前从不显示总数；③ 评论区语言统一（`hongguo_comment_panel.dart`，详情页+播放页两宿主同受益）——剧集评论行距 s4→s12 且行间加细线 `DsDivider`（行块独立子 Column spacing 0 自管节奏，避免外层 s8 与分隔线叠加）；站点短评**去 DsCard 外壳**改与评论同款细线分行（头像 sm/名字 w600/评分/点赞/内容保留），两段一个语言；面板 title 行补 `Semantics(header: true)`（两货架段已有）；④ 硬编码 `红果用户` 兜底名×2 → `t.hongguo.anonymousUser`（zh 红果用户 / en Hongguo user，插在 commentsEmpty 后，zh/en 同位；`dart run slang` 重生成，键分布与四十三轮 huyaDownloadTitle 同模式）；⑤ 相关作品段与剧集卡片不动（骨架/空态/错误态已完整）。踩坑：`DsSpace` 刻度 8→12 无 s10，行距改 s12。验证：hongguo 定向 analyze **0 issues**、全量 lib+test analyze **0 issues**、dart format 已过（3 文件触碰仅 1 变更）。**未做/归用户**：视觉验收与运行验证归用户；玻璃 more 面板共享组件化仍挂账。
- 2026-11-13：第四十七轮（用户「继续」对四十六轮挂账项拍板 → 提案两阶段 → 用户「继续」授权）⇒ **玻璃 more 容器共享化**（阶段一容器落地 + 阶段二第一站虎牙接入）：① **PlayerGlassCard 提升共享**——`lib/shared/player/player_glass_card.dart` 新建（RoomGlassCard 原逻辑平移：LiveGlassLevel.standard 磨砂 + surface 86% 底 + border 边），`room_glass_card.dart` 64→9 行改 **typedef 别名**（原案"薄子类"因 final class 禁库外 extends 落空，typedef 保住"房间引用零改动"承诺，Dart 3 类别名构造/静态全通），房间 5 文件引用零改动；② **player_more_container 新建**（`lib/shared/player/player_more_container.dart` 382 行）——`showPlayerMoreContainer(context, content:)`：≥720 右停靠玻璃面板（372 宽、仅 start 侧圆角、header 更多+✕）/ <720 底部玻璃 sheet（grip+分组标签 labeled 标志传给内容），showGeneralDialog 滑入 easeOutCubic、barrier、Esc+autofocus 关闭全数平移；原语泛化 `playerMoreSectionLabel`/`PlayerMoreTile`（圆钮+lit accent 环）/`PlayerMoreRow`（label+value+chevron|trailing）/`PlayerMoreSeg<T>`（段选 chips）；player.dart barrel 字母序插两行；③ **showRoomMore 改薄壳**（room_more_menu.dart 622→295）——容器接管 chrome，`_RoomMoreContent` 内容原样平移（自绘 grip 块移交容器、`_Tile/_Row/_Seg/_sectionLabel` 换共享原语、`_Circle` 彩色分享圆留在房间），文案/动词/交互零变化，删除 `kRoomMorePanelBreakpoint/_RoomMoreEscape/_RoomMorePanel/_RoomMoreSheet/_CloseButton`（断点常量无外部引用已核）；④ **虎牙视频页 ⋯ 接入**（huya_video_player_page.dart 1447→1504）——`DsMenuAnchor`(仅睡眠) → `showPlayerMoreContainer` + 新 `_HuyaMoreContent`（ConsumerWidget）：定时关闭 row + **自动隐藏 seg row**（0/2/4/6/10s 读同一 `playbackSettingsProvider.controlsAutoHideSeconds`——虎牙 :453 已生效该设置但此前无处可调，真实补缺）；bar 常驻动词（下载/截图/PiP/画质/倍速/适配）不重复收纳（房间"面板是索引"规则）；labeled 时补 `t.room.moreSettings` 组标签。验证：定向（shared+live+huya）analyze **0 issues**、全量 lib+test analyze **0 issues**、dart format 已过（6 触碰 3 变更，9 个用户未格式化 live 文件未触碰）。**未做/归用户**：视觉与运行验收归用户（房间 more 零变化属静态平移保证）；回放/IPTV/vod 视频/红果播放器四页接入待后续轮按同规则各自成图。
- 2026-11-13：第四十八轮（用户严厉纠偏「设计的UI只是原型，需要根据实际情况分析优化而不是机械照抄」点名四条 + 「回放也不需要 不管是直播还是录播都不需要」）⇒ 直播间照抄清除（对照用户提交 9eb7308a8 旧版逐条复原）：
- 2026-11-13：第四十八轮（用户严厉纠偏「设计的UI只是原型，需要根据实际情况分析优化而不是机械照抄」点名四条 + 「回放也不需要 不管是直播还是录播都不需要」）⇒ 直播间照抄清除（对照用户提交 9eb7308a8 旧版逐条复原）：① **房间控制条时间轴+倍速整体删除**（用户拍板：直播/录播都不要——房间页是"看直播"的地方，值得拖动进度的回放属于 vod 页）：`seekLine`/`speedChip`/`replay` 判定/`_dragSeconds`/`_rate`/`didUpdateWidget`/`vodDurationText` import 全清——原"直播误判 replay"bug（`isLiveNow` 在平台不填状态时默认 false → 虎牙等直播被套上回放形态）随删除一并消灭；② **按钮化**（"窗口全屏和全屏是按钮"）：播放/重试 `_BarChip` 文字档（原型 T1 tier 照搬）→ `PlayerBarButton` 图标（pause/play.svg、refreshCw）；窗口全屏文字芯片 → 图标按钮（square/copy、selected 态、wide≥720 门恢复）；全屏文字芯片 → 图标按钮（maximize/minimize、selected、fullscreenOn/Off 键回归）；`_BarChip` 类整体删除；③ **弹幕设置整套复原**（"我之前的弹幕和弹幕设置不是挺好的吗"）：`_DanmakuBarCluster`（danmaku-on/off.svg 开关 + danmaku-settings.svg 齿轮）+ `_DanmakuSettingsControls` 四滑条（显示区域/字号/不透明度/速度 + 高级设置入口），`_danmakuSettingsOpen/_danmakuSettingsAnchor/_toggleDanmakuSettings/_closeDanmakuSettings`，`_scheduleHide` 加守卫，PopScope `canPop` 收紧+返回先关面板，面板宿主块（`PlayerPanelHost` 280 宽挂齿轮上方 + Esc 焦点 + barrier 点关）——此前我把它删成文字芯片+更多面板跳设置页，是本轮最大错误；④ **更多面板去重**（"更多里面有画中画 外面也有 重复了"）：删 截图/录制/PiP 三 tiles（顶栏呈现簇已有）→ 工具格剩 投屏/统计/切房间/纯音频；删 回放倍速 seg 行（②的另一半，房间倍速全面退场）；删 弹幕设置行（齿轮是家）；imports 清理（recorder/room_screenshot/app.dart 移除 → environment_providers 直接 show platformRuntimeProvider）。原则确立并写入面板头注释：**原型只是参照，bar 常驻动词不进面板，面板只收 bar 上没有的动词与设置**。验证：定向 live+shared analyze **0 issues**（控制条全文件重写一次过）、全量 lib+test **0 issues**、format 过（仅触碰本轮 3 文件，9 个用户未格式化 live 文件未动）。**未做/归用户**：运行验收（齿轮弹面板/开关即时生效/窄窗 sheet 形态）；IPTV 头部折叠菜单另议；三页容器接入（回放/vod/红果）暂缓，待用户重新定夺——此前提案的内容清单需按"bar 收不下的才进面板"重新核对。

- 2026-11-13：第四十九轮（product-design Audit 走查 + 全量机会点排期，用户拍板六包按序）⇒ 用户点名「针对当前直播间 UI 优化设计」：三路探索代理对 48 轮后现状做 Nielsen 12 维全页走查，**25 findings（major 10 / minor 15 / blocker 0）聚 6 机会点**，报告落 spark-output/audit/pure-live-room.md + context/audit.json（对话内已呈现 Major 10 条）。用户拍板：**六包按序全排**、竖屏全屏**接线**且**按画幅路由**——统一全屏动词按 `pictureRatio` 分流：竖屏视频（<1）→竖屏全屏形态（聊天面板/退出手势启用），横屏视频（≥1）→系统全屏（横屏显示）；适用于拉穿/F 键/控制条全屏钮/自动全屏全部入口。批次表（验证门=逐包 room 作用域 analyze + format 只点本轮文件，l10n 触碰即 slang 重生成）：
  - **O1 连接生命周期可见性**：audit-1 聊天断连状态迁移（socket 掉线回写 chat status 让故障横条接管）/ audit-2 reconnecting 死枚举处理（media_core 属禁区，引擎无重连信号则删死枚举并在 buffering 卡文案兜底）/ audit-6 睡眠定时面板显激活档+剩余 / audit-4 键盘 ↑↓ 音量接 PlayerVolumeHud / audit-5 静音回显改监听控制器。
  - **O2 竖屏形态接线**：audit-9+10 按画幅路由接线（竖屏流 sheet 拉穿、紧凑体拉穿、F 键、全屏钮、自动全屏 latch 全走同一分流；PlayerSurface 竖屏参数 canEnterPortraitFullscreen/onPortraitFullscreen/onPortraitRestore/onPortraitSwipe 全接）。
  - **O3 身份与动词语义统一**：audit-13 宽窗列头收编（_ChatRoomHeader 身份+关注撤除，身份唯一归顶栏；TV 双份记账保留）/ audit-7 refresh 独立文案（不再冒名 retry）/ audit-8 错误卡返回统一 back / audit-14 门控统一（PiP 条截屏不可用改隐藏，与常驻簇同口径）/ audit-15 ⋯ 方向统一水平。
  - **O4 设置与帮助诚实性**：audit-21 更多面板快捷键帮助传真表 / audit-17 不可发言 composer 位留 muted 提示（按未登录/平台不支持分文案）/ audit-18 礼物过滤接线管线+设置入口 / audit-19 聊天字号残留清尾。
  - **O5 健壮性与反馈细节**：audit-24 统计浮层 handle! 摘除 / audit-16 发送字数上限 / audit-23 发送失败 toast 带原因 / audit-20 聊天 tab 持久化。
  - **O6 窄口径与 PiP 兜底**：audit-11 更多面板补弹幕开关行（窄条兜底）/ audit-25 表情收集 O(n) 评估后闭环（受 200+60 上限约束，若无感知收益则记录"评估不修"依据）/ audit-12 PiP 不可达动词**维持记账**（窗内拾取器宿主另立任务，历轮已定）。
- 2026-11-13：第四十九轮·实施（O1–O6 全部落地，全量 lib+test analyze **0 issues**；测试构建与运行时验收归用户）⇒ 逐包回填：
  - **O1 完成**：① **RoomState 收编 muted/volume**（audit-5 真因）——原"state echo 回显"注释是错的：Riverpod 3 Notifier 默认 `updateShouldNotify = previous != next`（structural），`_with()` 复制同值 record 相等**根本不通知**，回显全靠手动 setState、PiP 条本地 `_muted` 镜像永不刷新。修法=muted/volume 进 record（_initial 带参、open 先设字段后写 state、setVolume 按**整百分点节流**推 state 防拖拽逐帧刷页），控制条删 `.then(setState)` 改读 `room.muted/room.volume`，PiP 条删本地 `_muted` 镜像改读 record；② **聊天断连状态迁移**（audit-1）——站点包早有现成信号：`DanmakuSessionBase.states`（Connecting/Joined/Reconnecting/Exhausted，18 家会话继承，barrel 已导出），控制器从没订阅。新增 `_chatStates` 订阅（`LiveDanmakuStatusEvents` 能力接口仍零实现属包内挂账，本轮零包改动）：Joined→connected、Reconnecting→connecting（横条 spinner）、Exhausted→failed 带原因；events 流 onDone（自身断绝，非基类会话如 bigo 的终端路径）→failed；后台 resume 失败也写 failed。回调带 `identical(_danmaku, from)` 守卫防换房竞态；③ **reconnecting 死枚举删除**（audit-2，media_core 属禁区无引擎信号，播放侧重连期维持 buffering 卡）；④ **睡眠定时剩余**（audit-6）——room_panel sheet 头新增 `_SleepRemaining`（endsAt 逐秒走字 mm:ss，控制器清零即消失），键 sleepRemaining；⑤ **键盘音量 HUD**（audit-4）——新 `PlayerSurfaceHud` 回执对象（页面持有、surface initState 挂 `_showAdjust`/dispose 摘），nudgeVolume 先 show 再 setVolume，避开共享 provider 的跨窗泄漏（PiP 窗独立页面实例各自持有）。
  - **O2 完成（按画幅路由，用户口径）**：统一全屏动词 `pictureRatio<1 → 竖屏全屏形态 / ≥1 → 系统全屏`——`_enterFullscreen` 改路由版（sheet 圆钮/紧凑拉穿/竖屏流拉穿全走它，**sheet 实例补传 onPortraitFullscreen** 修复 audit-10 拉穿弹回）；新 `_toggleFullscreenVerb`（先退竖屏面、再退系统全屏、再按形状进入）接管 F 键/遥控 fullscreen/控制条全屏钮（surface 新增 `onFullscreen` 可选回调，双击同动词）；`_maybeAutoFullscreen` 按形状分流；playerWith 补传 `onPortraitRestore`（还原带手势）+`onPortraitSwipe`（中段滑切房，swipeSwitch&&mobile 门控）——竖屏全屏形态自此全链路可达（audit-9）；补 PopScope（仅竖屏全屏态拦截返回，`canPop: !_portraitFullscreen`，先退形态再退房）。
  - **O3 完成**：① **宽窗列头收编**（audit-13）——`_ChatRoomHeader` 整类删除（含第二身份/第二关注钮/悬停数字），宽列=纯 `RoomChatPanel`（tab 行自起），身份唯一归顶栏；`_roomClock` 留给 compact pinfo；live_cache import 随删；**死键 statOnAir 删除**（detailsHint 仍有多消费者保留）；TV 的 AppBar+画面条双份维持记账；② **refresh 独立文案**（audit-7）：新键 reloadRoom（重新打开房间/Reopen the room），离线卡不再冒名 retry；③ **错误卡返回统一 back**（audit-8）；④ **PiP 条截屏不可用改隐藏**（audit-14，与常驻簇同口径：面板=置灰、常驻条=隐藏）；⑤ **TV ⋯ 改水平 ellipsis**（audit-15，与右上簇同向）。
  - **O4 完成**：① **快捷键帮助传真表**（audit-21）——showRoomMore 增 `shortcuts` 参数（页内 build 局部 bindings 闭包直传），帮助弹窗与 `?` 键同一张表；② **不可发言提示**（audit-17）——composer 位留 muted 提示行（chatViewOnly："这个平台只能看，不能发言"）；按 LiveDanmakuSending 契约"要登录的平台不藏接口"，composer 隐藏=平台根本无发送能力，单一文案成立；③ **礼物过滤接线**（audit-18）——管线硬编码 true/false 改读 `chatShowGiftsProvider/chatGiftsAboveTierProvider`（闭包按事件现读，切换免重开）；弹幕设置 look 段新增「聊天列表」分组两行开关 + settings_search 目录两条登记；④ **字号残留清尾**（audit-19 降级为纯删除）——复核发现渲染早已用固定常量（`kChatListFontSizeFixed`），audit 的"旧值仍生效"不成立；chatNames/fontSize/lineSpacing 三 provider+键零消费者全删（含 settings_refresh 三条登记、backup_settings 三行备份项）。
  - **O5 完成**：① **统计浮层摘 `handle!`**（audit-24）——挂载加 `handle != null` 守卫（开关留着等引擎回来）；② 发送字数上限 100+计数器（audit-16，DsTextField maxLength）；③ 发送失败 toast 带平台原因（audit-23，description 参数）；④ 聊天 tab 持久化（audit-20，`danmaku.chatTab` 存名读名，未知名回弹幕 tab）。
  - **O6 完成**：① **更多面板补弹幕开关行**（audit-11，DsSwitch 读同一 danmakuVisible，条宽 <320 弹幕簇消失时仍有路径）；② **audit-25 评估不修**：表情收集 O(n) 受 200+60 行上限与每帧批处理双重钳制（room_controller 811-828 帧合并），最坏 ~15.6k 轻量字符串操作/秒，无感知收益，增量缓存属无收益抽象——记录依据后关闭；③ **audit-12 维持记账**（窗内拾取器宿主另立任务，历轮已定）。
  - 验证：每包 room 作用域 analyze → 全量 lib+test analyze **0 issues**（六包终态复跑亦绿）；dart format 仅触碰本轮 18 个文件（3 changed）；slang 重生成两轮（room+settings 键增删）。**未做/归用户**：运行时验收（竖屏全屏进出/拉穿/返回键、断连横条、PiP 条截屏隐藏、帮助表、礼物开关、定时剩余、静音/音量跨面回显）；测试构建归用户。**本轮未提交。**

- 2026-11-25：第五十轮（用户确认在当前工作区实施「直播 UI 优化 + 全屏修复」统一方案，三批落地）⇒
  - **房间信息层级**：新增 `room/page/room_facts.dart`，标题玻璃条、沉浸胶囊展开态与紧凑信息条共用「观看·已播」；已播计时收进单一秒级 `Timer`，compact 旧 `_WatchedClock` 与 hero 旧 `_roomClock` 删除，避免同屏重复计时。标题保持单行省略，胶囊按「标题 / 事实 / 分享·详情」分层。
  - **手机竖屏与横持**：竖屏沉浸删除视频区浮聊，恢复滚动弹幕，完整聊天改临时抽屉并补可见聊天入口；横持沉浸补 280px 可收起聊天列，打开时顶条/控制条同步预留末端空间；常规窄窗横屏增加 420px 舞台地板，放不下聊天列时改用底部面板，不再把视频挤成窄条。
  - **控制条与更多面板**：正常态刷新=「重新打开房间」，错误态播放位=「重试」且隐藏重复刷新；全屏图标/文案/selected 同时识别页面竖屏全屏与系统全屏。更多面板补「播放统计」tile，handle 未就绪时禁用，不复制底条已有截图/录制/PiP 动词。
  - **聊天与小窗身份**：已连接但无发送能力的房间保留只读说明，不再整条消失；桌面应用小窗标题合并主播名与房间标题，同名不重复。
  - **全屏与键盘/TV**：F、屏幕全屏钮、双击、自动全屏按画幅路由（竖屏流→页面竖屏全屏，横屏流→系统全屏）；F11 固定系统全屏。新增 `toggleFullscreenResult` 保留旧 `Future<void>` API，房间请求失败时 toast 反馈；系统全屏传顶部/底部安全区。Escape 顺序=面板/聊天 → 退出呈现 → 离开房间；TV Up/Down 增加 primary-focus 守卫，按钮/滑块聚焦时不再误触换房；面板开启期间自动隐藏守卫保留。
  - **列表与回放状态**：关注分区仓库/监听异常进入可重试错误态；多窗选房只监听当前历史/关注来源；关闭离线过滤后，主播结果可恢复显示离线主播；回放分P/普通面板开启或暂停时控制条不自动隐藏，Escape 先关面板。
  - **清理与文案**：零引用 `room_chat_overlay.dart` 与对应测试删除，barrel 同步移除；Slang 增 `chatViewOnly`、`fullscreenFailed`、`shortcutSystemFullscreen`（中英）并重生成三份 translations。无新增持久化配置；聊天/全屏/错误均为页面或运行时状态，播放统计与既有设置 provider 共用。
  - **多平台/主题**：布局覆盖桌面宽窗、窄桌面窗、手机竖屏、手机横持、竖屏全屏、系统全屏、窗口全屏、桌面小窗与 TV 焦点路径；颜色/间距/字体继续走 desen_ui 与现有主题 token，舞台保持深色。均为静态实现核对，未声称真机视觉通过。
  - **验证**：`dart run slang` 成功；仅格式化本轮单文件；`dart analyze lib` **No issues found**；受影响既有测试 **72/72 通过**（布局/底部面板/聊天/关注分区/多窗/搜索/回放）；目标路径 `git diff --check` 无空白错误。**未构建 APK/桌面产物、未截图、未运行 UI，运行时视觉与交互验收归用户。**
  - **限制与归属**：Windows `multiview_desktop` 的全屏状态及进入前窗口状态属进程全局，多窗互相影响需上游包修复，本轮未改 Pub cache。共享工作树既有并行改动全部保留；本轮未提交、未推送。

- 2026-11-25：第五十一轮（下载/播放器关联缺口 + IPTV 录制分离 + IPTV 全屏）⇒
  - **录制作用域**：共享 `RecorderEngine`、任务仓库和 `recordings` 根目录不变；`RecorderPage` 新增 `RecordingPageScope.live/iptv`，任务、统计、状态筛选、当前 tab、停止全部、预览列表和文件库均按作用域读取。IPTV 页不再显示开播检测、排程编辑、立即开录、直播间搜索或进入直播间；来源动作改为查找频道并打开 `/iptvPlay`，缺失频道有提示。直播列表排除 IPTV，IPTV 文件库只读 `iptv` 分树。
  - **模型与监控**：`RecordingTask.isIptv` 统一识别 `iptv:<channelId>`；IPTV 的停止态显示「已保存」而不是直播订阅的「已暂停」。监控器的排程、武装、窗口结束与 tick 快照排除 IPTV；中断恢复仍结算/重试合并 IPTV 文件，但不会把它重新武装成直播等待任务。
  - **录像库**：`RecorderLibraryPane` 支持 `platforms/excludedPlatforms/filterByPlatform` 与独立空状态说明；IPTV 不显示直播平台筛选，文件卡的来源动词改为「打开频道」。IPTV 设置组补共享录制设置，录制页设置入口不再落到不存在的 section。
  - **IPTV 全屏**：系统全屏与窗口全屏时，`AppLayout` 直接用不透明黑色 `PageSurface` 承载播放器，移除 AppShell、侧栏、标题栏、手机 AppBar/底栏；`IptvPage` 同时绕过三栏浏览器，只返回嵌入舞台。`_withBoard` 在非 normal 呈现只保留舞台。IPTV 模块内容使用稳定 `GlobalKey` 跨根重挂载，离开 IPTV 时更换 key；退出全屏可恢复原频道选择、三栏页面和同一播放器实例，而不是重建流。TV 根返回仍保留退出确认。
  - **下载/播放器**：共享 PIP chrome 隐藏时增加 `ExcludeFocus`，与既有 `IgnorePointer`、`ExcludeSemantics` 一起移出焦点/指针/语义树；虎牙下载的移除记录和删除文件统一走现有破坏性确认弹窗，复用 Slang 文案。
  - **配置/状态**：无新增持久化配置；录制页 scope、tab family、过滤/分页和页面 key 属运行时状态。Slang 新增 IPTV 录制空状态与外部播放器中英文案并重生成；磁盘布局、录制 ID 和共享引擎均未改。
  - **多平台/主题**：全屏改造覆盖桌面、窄桌面、手机、TV 的 AppShell 祖先链；录制页沿用现有宽工具栏/窄屏页头动作、分页和 desen_ui 主题组件。颜色/字体/间距仍走现有主题 token，全屏舞台为黑色。仅做静态实现核对，未声称真机视觉通过。
  - **验证**：`dart run slang` 成功；仅格式化本轮单文件；`dart analyze lib` **No issues found**；录制/监控相关模型、路径、预览、排程、仓库、虎牙下载、浮动播放器与房间布局/控制条既有测试 **78/78 通过**；`git diff --check` 无空白错误（仅 CRLF 提示）。**未构建 APK/桌面产物、未截图、未运行 UI；GlobalKey 重挂载后的实际连续播放、退出全屏布局恢复及多平台交互仍须用户运行时验收。**
  - **归属**：共享工作树既有并行改动全部保留；本轮未提交、未推送，未改 Pub cache。

- 2026-11-25：第五十二轮（虎牙关闭仍有声音 + Bilibili DASH 无声）⇒
  - **虎牙退出根因**：页面与浮动窗口虽然调用 `silencePlayer`，但 `PlayerHandle.dispose` 同步清掉 source/backend guard 后，排队的 `setVolume` 会被跳过；旧 open/play 仍占命令队列时，真实后端可能继续出声。共享 `PlayerAdapter` 新增 `silenceNow` 契约，`PlayerHandle.dispose` 在进入 runtime dispose 队列前直接调用，500ms 超时后继续释放；media_kit/mpv 用 native `set-property volume 0` 与 `pause true` 绕过 Dart command lock。其他继承 `PlayerAdapterBase` 的后端获得 volume=0 + pause 默认实现。
  - **Bilibili 根因**：应用层已正确生成 video/audio `CompositeMediaSource`；media_kit/mpv 原实现只向 `audio-files` 列表选项追加 URL，并未把音轨挂入已经打开的当前文件。改为运行时 `audio-add`，首条外部音轨 `select`、后续音轨 `auto`，避免后续 Dolby/高码率音轨抢走首选；请求头、音视频对齐和外部音轨存在性诊断保留，单条失败仍记录且不杀主视频。
  - **配置/状态**：无新增持久化配置；`silenceNow` 是播放器适配器生命周期契约，不是用户设置。未改应用层音量、全局静音、模块仲裁、Media3 原生 composite 或录制配置。
  - **文件**：本地 media_core 的 adapter contract/base、PlayerHandle、fake adapter 与两项测试；media_core_media_kit 的 adapter 与命令测试，共 8 文件。PureLive 侧只回填本台账，应用代码无需新增页面级释放补丁。
  - **验证**：media_core 与 media_core_media_kit `flutter analyze` 均 **No issues found**；PureLive `dart analyze lib` **No issues found**；media_core 全量 **2668/2668**、media_kit 全量 **30/30**、PureLive 播放器/浮动窗/虎牙/VOD 聚焦回归 **28/28** 通过；两仓 `git diff --check` 通过（PureLive 仅既有 CRLF 提示）。
  - **平台/主题与限制**：修复覆盖共享释放链及 media_kit/mpv 的 Windows、macOS、Linux、Android、iOS 路径；不涉及 UI 或主题。未构建、未截图、未运行 UI，未亲耳验证虎牙关闭瞬间静音、Bilibili 外部音轨选择/同步及移动端 Media3 行为；这些运行时验收仍归用户。共享工作树既有并行改动全部保留；未改 Pub cache，未提交、未推送。

- 2026-11-25：第五十三轮（整体产品 UI/功能/性能审计，待确认）⇒
  - **范围**：共享 AppShell/设置/播放器、直播/房间/回放、IPTV、Bilibili、虎牙、红果、音乐、下载与录制；实际对照 `E:/study/newBV-main/newBV-main`、`E:/study/webtv-main/webtv-main`、`E:/study/lx-music-desktop-master/lx-music-desktop-master`。
  - **结果**：44 项可定位发现（2 blocker / 21 major / 21 minor），聚类为 8 个机会点。最高优先级为 PGC 切集失败沿用旧 handle、录像库批量删除无确认、IPTV 当前频道状态分叉、嵌套路由/音乐音频仲裁、红果回环地址投屏、音乐中等宽度双栏溢出。
  - **方案**：阶段 0 正确性与数据安全；阶段 1 共享 UI 基础与主路径；阶段 2 下载/录制任务中心；阶段 3 性能与可访问性。保留单一 AppShell、模块沙盒、PiP/悬浮窗/多画面、回放弹幕与 live/iptv 录制分域，不重排直播设置。
  - **产物**：`spark-output/context/audit.json`、`spark-output/audit/pure-live-product-audit.md`、`spark-output/dashboard.html` 与本台账。未修改业务代码；JSON 计数与 dashboard 注入已程序化校验。
  - **限制**：仅静态源码与参考代码审查，未构建、测试、截图或运行 UI；性能结论为重建范围风险，真实帧率、TV 焦点、音频、投屏与横竖屏行为仍待运行时验收。等待用户确认实施范围。

- 2026-11-26：第五十四轮（全产品优化阶段 0–3 实施）⇒
  - **正确性与数据安全**：修复 PGC 切集时旧播放器继续播放、请求等待与失败清理竞态；VOD/虎牙/红果的休眠停止意图跨后台和路由返回保留，显式播放才恢复。虎牙关闭的排队静音改由 media_core 的 `silenceNow` 在释放前立即停声；Bilibili DASH 外部音轨改走 mpv 运行时 `audio-add`。下载在解析前同步预留任务身份，先删文件再移除记录，文件删除失败保留任务并提示；批量暂停覆盖 queued/running。红果回环投屏安全禁用，未引入局域网代理。
  - **共享 UI 与主路径**：沿用单一 AppShell、既有模块导航和 desen_ui；优化直播间信息层级、聊天遮挡/窄横屏舞台、刷新/重试、统计、只读聊天、全屏与返回/Escape/TV 焦点；IPTV 系统全屏改为纯播放器根，不再携带侧栏或三列祖先；音乐播放页按高度和剩余宽度切换歌词/封面。隐藏播放器控件同时退出 pointer、semantics 和 focus 树；共享控制条、选择条、seek 层、悬浮窗和回放页统一动作与可访问名称。
  - **任务与资产管理**：回放下载从页面生命周期移到窗口/container 级，离开回放页不自动取消；仅支持当前会话持续，拒绝 AES、fMP4 map 和 byte-range playlist。录像库补批量删除确认、文件/房间/站点搜索、当前任务文件保护；录制父页只订阅结构投影，任务卡独立订阅完整进度。`RecordingLibraryController` 仅在任务结算信号变化时扫描磁盘。IPTV/live 录制仍共享引擎和仓库，任务、筛选、统计、预览、动作与磁盘分树严格分域。
  - **性能**：多窗父层只看选中/静音/房间结构投影，单格、选中控制条和工具栏按需订阅；单格 transport 更新不重建兄弟格或整墙。音乐下载队列、多窗选房、当前房间录制文件、录像库按日行改为 lazy builder；录像库一次分组和汇总；音乐下载在筛选/计数/构建间复用文件缺失缓存，避免每个进度 tick 重复 stat。音乐在线歌单父层只订阅当前曲目，IPTV 最近页移除逐行 EPG 订阅。
  - **无障碍**：`MediaBarButton` 将 selected 传入共享 pressable 语义；移动端抽屉关注角标使用关注数量文案；壳内页面搜索补表单语义名称。新增共享播放器语义回归。静态检查确认共享 PIP/overlay 隐藏状态已退出焦点与语义树。
  - **配置/状态**：未新增持久化播放器配置；录制 scope、窗口级回放任务、结构投影与列表缓存属运行时状态。播放器内核/实例仍按模块隔离，主题/语言/外观/共享播放偏好仍全局。用户可见文案继续走 Slang；生成文件已同步。磁盘录制目录和任务 ID 规则不变。
  - **文件范围**：应用层涉及共享 layouts/player/settings、直播/房间/多窗/录制/回放、IPTV、VOD、虎牙、红果、音乐及其测试；`packages/live_vod` 补 Bilibili 外部音轨选择信息。本地 media_core、media_core_media_kit、media_core_audio 在仓外修复释放静音、外部音轨、音乐 mute 保持和下载删除安全。共享工作树其他未提交改动保留，未读取凭据或 Pub cache，未提交、未推送。
  - **多平台与主题**：逻辑与响应式覆盖桌面、平板、手机和 TV 分支；IPTV 全屏替换 AppShell 祖先；窄屏页级动作交壳层头部，宽屏保留工具栏。UI 使用现有主题 token 和浅/深/自定义主题链。多窗、全屏 reparent、音频后端、TV D-pad、触控和读屏实际效果仍需对应设备验收，不能由静态分析代替。
  - **验证**：`dart analyze lib` 与 `dart analyze test` 均 **No issues found**；回放 4/4、录制 provider 2/2、设置搜索 9/9、下载聚焦 28/28、音乐 provider/playback 13/13、VOD/虎牙/红果播放 30/30、IPTV/录制 40/40、多窗与录制 11/11、共享播放器语义 1/1 均通过；media_core 2668/2668、media_core_media_kit 30/30、media_core_audio 下载/后台 23/23 已通过，相关两包 `flutter analyze` 通过；`live_vod` `dart analyze` 与全量 **69/69** 通过；App `flutter test --no-pub` 全量 **1241/1241** 通过（03:57，退出码 0；运行期有既有 drift 多数据库调试警告，无失败）。`git diff --check` 仅既有 CRLF 提示。
  - **未完成与限制**：回放进程重启恢复和断点续传未实现；跨模块统一任务中心、全部 secondary surface/细粒度订阅、TV/触控/读屏全矩阵未完成；红果局域网代理有意延后。未构建 APK/桌面产物、未截图、未运行 UI、未做真实音频与设备视觉验收。页面 builder 化的主要行为由静态分析和既有聚焦测试覆盖，不宣称完整运行时回归。

- 2026-11-26：第五十五轮（继续审查与竞态收口）⇒
  - **IPTV 首态**：首次加载且无缓存时显示既有骨架；只有无可用数据的错误才显示失败与重试，刷新失败但仍有旧库时继续展示可用内容，与指南/最近页一致。
  - **播放器离页静音**：共享 `silencePlayer` 先走适配器即时 `silenceNow`，再排队暂停，避免慢 open 堵住命令队列时音频跨页面继续播放；`PlayerHandle` 暴露即时静音 API，并在 dispose 清空 guard 后复用同一私有实现。清理了共享 helper 的重复暂停。
  - **小窗替换**：关闭回调归具体 State 所有，旧视图 dispose 只在仍是当前所有者时清空静态槽位，防止 supersede 后误删新窗口回调。
  - **录制时钟**：页面与详情按运行状态启停局部秒级 builder，时长和码率随墙钟刷新；不再依赖相同 child 实例触发重建，也不持续刷新父结构投影。
  - **回放完成竞态**：所有字节已写入后，以 `sink.close()` 成功作为提交点；最终关闭期间取消不再删除完整成品，传输阶段取消仍删除半文件。
  - **直播候选绑定**：media_core_live 在 open 前按 sweep 身份发布 staged handle，房间去掉按 URI 轮询同窗口全部句柄的旧逻辑，改用代次校验的直接回调；正式接管仍只发生在验证提交。
  - **配置/状态与文件**：无新增持久化配置、Slang key 或主题 token；改动集中在 PureLive 的 IPTV 页、共享播放器、录制页、回放下载、房间控制器及对应测试，以及仓外 media_core/media_core_live 的句柄、sweep、fake 与回归测试。保留其他并行未提交改动。
  - **验证**：PureLive `dart analyze lib`/`dart analyze test`、media_core 与 media_core_live `dart analyze lib test` 均 **No issues found**；聚焦回归 App **31/31**、media_core **6/6**、media_core_live **19/19** 通过；全量 media_core **2669/2669**、media_core_live **58/58**、App **1242/1242** 通过（最终 App 03:33，退出码 0）。两仓 `git diff --check` 无空白错误，PureLive 仅四条既有 CRLF 提示。
  - **平台/主题与限制**：首态骨架沿用现有 desen_ui 与主题链；生命周期修复覆盖共享播放器调用面，不区分桌面、平板、手机或 TV。未构建 APK/桌面产物、未截图、未运行 UI、未做真实音频、TV/触控/读屏及多窗口视觉验收；回放断点续传与进程重启恢复仍未实现。本轮未提交、未推送。

- 2026-11-26：第五十六轮（请求代次、下载一致性与音乐窗口状态收口）⇒
  - **播放请求代次**：直播间连续切换清晰度时，旧解析、ingest、open 与 staged 回调不能覆盖新选择；过期 ingest 只关闭自己的 relay。IPTV 的 `engine_release_pending` 重试在延迟前后均校验请求代次。VOD/红果的路由暂停记录绑定具体 handle，返回时不会恢复已替换的播放器；三个播放页 F11 统一走窗口全屏。
  - **下载与录制**：红果续传仅接受起点正确的 206，服务器忽略 Range 返回 200 时截断重下；最终 `sink.close()` 成功才是提交点。VOD/红果成品文件名占用同时检查 `.part`。录制进度和磁盘空间检查在异步等待后复核 session 身份与 `startedAt`，旧场次迟到结果不能停止或覆盖新场次。
  - **播放器音频**：Bilibili 首选外部音轨的加载、选中或超时失败进入统一错误流，可选语言音轨仍 best-effort。红果切集/离页、IPTV 频道页、多窗格、房间/IPTV 预览和壁纸预览统一使用即时 `silencePlayer`，消除慢 open 队列期间的漏声窗口。
  - **下载列表性能**：VOD 下载页按任务 id、阶段、路径和目录缓存文件存在性，进度 tick 不再反复 stat；缺失成品的播放按钮禁用。音乐「仅可播放」筛选和播放队列同样排除已删除文件。
  - **音乐状态**：歌词面板改用 `sourceId + trackId` 身份，跨平台同 ID 不再复用旧 State。音频缓存盒从进程单例改为窗口级 Riverpod provider，设置页与当前播放来源共享同一实例；模块重建替换来源、离开时解除引用，目录或容量变化时重建缓存，加载期间环境变化不会安装过期实例。红果排队中的打开请求完整保留续播、恢复、降级和自动播放参数。
  - **配置/状态与文件**：无新增持久化配置、Slang key 或主题 token；请求代次、窗口缓存盒和文件状态缓存均属运行时状态。改动涉及直播房间/多窗/录制、IPTV、VOD、虎牙、红果、音乐、共享预览和对应测试；仓外 media_core_media_kit 补充外部音轨统一错误路径。保留其他并行未提交改动。
  - **验证**：PureLive `dart analyze lib`/`dart analyze test` 均 **No issues found**；音乐缓存 **15/15**、下载/录制聚焦 **47/47**、直播/多窗/红果/IPTV 聚焦 **80/80** 通过；App `flutter test --no-pub` 全量 **1248/1248** 通过（最终 03:44，退出码 0）。media_core_media_kit `dart analyze lib` 无问题，适配器测试 **20/20** 通过。`git diff --check` 仅既有 CRLF 提示。
  - **平台/主题与限制**：修复沿用现有 desen_ui、主题与响应式分支，未改导航或设置结构。未构建 APK/桌面产物、未截图、未运行 UI、未做真实音频、TV/触控/读屏及多窗口视觉验收；桌面歌词恢复、宽屏设置 section 同步和极窄屏歌单动作仍待后续有证据时处理。本轮未提交、未推送。

- 2026-11-26：第五十七轮（只读复查）⇒
  - **上轮闭环**：即时静音、请求代次、红果续传、文件名占用、录制进度/空间身份、VOD 文件状态缓存和窗口级缓存盒均有实现与调用；本轮未修改业务代码。
  - **确认遗漏**：录制 `_endAs` 先释放 claim 再无身份校验写 `setEnded`，同 ID 新场次可被旧结束写入覆盖；VOD/红果/虎牙 `_drop` 删除期间允许同 ID 重入，旧删除可按 ID 删掉新任务；运行中「删除并删文件」的意图未传给最终 drop，且停止后的本地 `stopped` 标记存在时间差，可能留下孤儿成品。
  - **音乐与播放器**：多个 `CachedTrackSource` 各自持有同目录缓存索引，但设置盒只保存最后一个，usage/clear 漏算漏删；歌词面板监听、加载参数与完成保护仍用裸 track.id；桌面歌词恢复与首轨恢复并发，存在冷启动时序缺口。VOD/虎牙/红果 autoplay 在音量/静音恢复前启动，存在短暂默认音量窗口。
  - **性能与界面**：三个 VOD/红果播放页直接 watch 完整下载队列，其他任务进度 tick 仍会重建播放页；transport tick 直接触发根 State 重建。IPTV 最近/指南的窄屏页级动作仍在页内固定行；空库进入指南无导入出口。音乐下载宽屏设置同时开 pane 并 push 子页。
  - **排除与边界**：五个播放页 dispose 中 `ref.read` 在框架 unmount 流程仍可读取，不构成已确认清理中断；IPTV 自动回退后的实际 sourceIndex 同步缺少仓外证据，不列已确认缺陷；本轮未运行 analyze/test/build，未截图或做设备验收，也未提交、未推送。上述发现只作为下一轮修复候选，不代表已经修复。

- 2026-11-26：第五十八轮（录制场次身份、下载删除与播放订阅收口）⇒
  - **录制旧场次隔离**：`setEnded`/`setStopped`/`setFailed` 强制校验 `expectedStartedAt`，监控、引擎、录制页、录像库和房间录制页全部传入当前场次身份；旧结束、失败和迟到进度不能覆盖同 ID 新场次。`_endAs` 在 recording claim 仍持有时提交结束状态，finalize 锁覆盖 take 改名、最终路径、后处理状态提交和 backend 关闭。
  - **下载删除一致性**：VOD/红果/虎牙队列引入任务代次、删除锁和运行中删文件意图；删除、暂停、恢复、排队调度和清理完成项均拒绝删除中任务。旧 run 只关闭自己的 client/sink，不再消费新 run 的停止标记或写入失败状态；最终关闭与改名前后检查停止意图，运行中「删除并删文件」会传到最终 drop。红果 stranded 合并在移动前后复核代次，失效结果不能回写新任务路径。
  - **音乐状态收口**：同目录、同容量的多个 `CachedTrackSource` 共享一个缓存与实时索引，usage/clear 去重；窗口级缓存盒 disarm 会清空来源并使在途加载失效，不影响另一窗口。歌词监听、请求和完成保护统一使用 `sourceId:trackId` 复合身份与请求代次；桌面歌词等待首轨状态真正发布后仅尝试恢复一次。
  - **播放性能与窄屏流程**：VOD 视频页、季页和红果播放页只 `.select` 当前分P/集数的下载投影，其他任务进度不再重建整页；完成/失败提示改用 `ref.listen`。IPTV 最近与指南在页宽 `<720` 时把页级动作发布到 AppShell 头部，宽屏保持原工具栏；指南空库补回播放列表导入和节目单导入入口。
  - **配置/状态与文件**：无新增持久化配置、Slang key、主题 token 或新文件；代次、删除意图、缓存盒和歌词代际均为运行时状态。修改 `recording_repository.dart`、`recorder_engine.dart`、`recording_monitor.dart`、录制页/录像库/房间录制页、三个下载控制器、`music_audio_cache.dart`、`music_playback.dart`、`music_lyric_panel.dart`、VOD 视频/季页、红果播放页、IPTV 最近/指南页，以及录制、三个下载和音乐缓存回归测试；保留其他并行未提交改动。
  - **验证**：本轮 Read/Edit 的 22 个 Dart 文件完成单文件格式化；`dart analyze lib test` **No issues found**；录制、VOD/红果/虎牙下载和音乐缓存聚焦回归 **60/60** 通过；App `flutter test --no-pub` 全量 **1255/1255** 通过（04:01，退出码 0）。`git diff --check` 无空白错误，仅四条既有 CRLF 替换提示。
  - **平台/主题与限制**：沿用现有 desen_ui、主题和响应式分支，未改导航或设置结构；IPTV 仅调整窄屏动作归属，宽屏布局不变。未构建 APK/桌面产物、未截图、未运行 UI、未做真实音频、多窗口、TV、触控或读屏验收；自动验证完成时尚未提交、推送，后续提交状态以 Git 历史为准。
  - **剩余候选**：后台播放 gate 快速切换恢复竞态、红果/VOD/虎牙 autoplay 早于音量/静音恢复，以及红果 stranded 合并 copy 中途异常时的目标文件清理仍待后续取证；桌面歌词冷启动恢复与窄屏动作仅有静态/自动测试验证，仍需真机确认。

- 2026-11-26：第五十九轮（播放恢复代次、autoplay 音频与红果合并收口）⇒
  - **后台播放**：`BackgroundPlaybackGate` 串行化 pause/resume，前台返回等待在途暂停完成；再次进入后台或 dispose 会使旧恢复代次失效，短暂 inactive 只取消尚未执行的延迟暂停。
  - **路由恢复**：VOD、红果、虎牙播放页的 push/pop 暂停绑定 handle 与请求代次；返回时等待暂停结束，期间换集、睡眠、离页或再次覆盖路由都不会让旧 play 覆盖新状态，迟到 play 会自行暂停。
  - **autoplay 音频**：VOD、红果创建 handle 时带模块音量和全局/页面静音状态，并在 open 前恢复；虎牙初次打开、切档和 seek 恢复重开前恢复模块音量，避免默认音量窗口。
  - **红果合并与删除**：stranded 文件先写隐藏临时副本、逐字节校验，再提交到重新选择的空闲正式名；新路径持久化成功后才删源文件，复制异常/取消清理临时文件。删除在等待合并前同步占位，清理、暂停、恢复和调度跳过待删除任务，合并提交后按新路径删除。
  - **配置/状态与文件**：无新增持久化配置、Slang key 或主题 token；代次、暂停串行队列、待删除占位和合并队列均为运行时状态。修改共享后台 gate、VOD/红果/虎牙播放页、虎牙播放控制器、红果下载控制器及对应回归测试；保留其他并行未提交改动。
  - **验证**：本轮 Read/Edit 的 8 个 Dart 文件完成单文件格式化；`dart analyze lib test` **No issues found**；后台 gate 与红果下载聚焦回归 **23/23** 通过；App `flutter test --no-pub` 全量 **1263/1263** 通过（03:50，退出码 0）。`git diff --check` 无空白错误，仅三条既有 CRLF 替换提示。
  - **平台/主题与限制**：修复沿用现有播放器、desen_ui、主题与响应式分支，未改导航或设置结构。未构建 APK/桌面产物、未截图、未运行 UI、未做真实音频、后台切换、多窗口、TV、触控或读屏验收；自动验证完成时尚未提交、推送，后续提交状态以 Git 历史为准。

- 2026-11-26：第六十轮（录制场次准备、跨窗口收尾锁与音乐恢复收口）⇒
  - **录制场次身份**：引擎取得 claim 后按当前存储行准备新场次，不再整行回写启动前快照；准备、running、失败和结束共用同一个 `startedAt`。自动监测在准备完成后仍要求订阅启用，用户暂停或替换场次时停止启动。
  - **订阅设置保留**：新场次显式清空上一场的路径、结束时间、文件统计、媒体信息、错误和后处理状态，同时保留最新房间信息、质量、检查节奏、启用开关和日程。running 构造也保留检查节奏，避免准备后的设置被默认值覆盖。
  - **跨窗口后处理**：finalize marker 解锁后保留在磁盘，探测锁也不再删除；所有窗口持续锁同一 inode，消除解锁与删标记之间换 inode 导致的双 finalizer 窗口。
  - **旧预览删除**：录像库删除回调先验证当前任务仍拥有预览所指路径，旧场次预览不能把新场次标成文件已删除。
  - **音乐恢复**：初始 `PlayerConfig` 携带模块音量与合成静音；适配器重建后补放音量/倍率。模块切换续播先登记待恢复 seek，首轨时长可用后再定位；播放、切歌、seek 等新意图使旧恢复失效。离页保存期望音量，避免尚无引擎句柄时被默认状态覆盖。
  - **下载重查**：音乐下载列表指纹恢复真实目录与重查代次插值，「重新检查」会使文件缺失缓存失效。
  - **配置/状态与文件**：无新增持久化配置、Slang key、主题 token 或新文件；期望音量、待恢复 seek 与重查代次均为运行时状态。修改录制仓库/引擎/监测/页面、音乐播放控制器/下载页及两项录制回归测试；保留其他并行未提交改动。
  - **验证**：本轮 Read/Edit 的 Dart 文件完成单文件格式化；`dart analyze lib test` **No issues found**；录制、finalize 锁和音乐设置聚焦回归 **23/23** 通过；App `flutter test --no-pub` 全量 **1267/1267** 通过（03:45，退出码 0）。`git diff --check` 本轮路径无空白错误。
  - **平台/主题与限制**：修复沿用现有 desen_ui、主题与响应式分支，未改导航或设置结构。未构建 APK/桌面产物、未截图、未运行 UI、未做真实音频、多窗口 finalize、TV、触控或读屏验收；自动验证完成时尚未提交、推送，后续提交状态以 Git 历史为准。
  - **剩余候选**：录像库对活动/后处理临时目录的删除门控、音乐冷恢复下载的 URL 解析续期、跨窗口音乐缓存 `.part` 清理，以及 IPTV 浮窗音频所有权/句柄释放仍需后续取证。

- 2026-11-26：第六十一轮（共享下载 UI 与背景失败态收口）⇒
  - **下载卡片契约**：`DownloadTaskCard` 开始渲染已有的 `leading`、`meta`、`badgeLabel`，并用共享 `downloadRowBadge` 替换仅依赖颜色的 8px 状态点；标题、清晰度、状态、进度与行尾动作保持同一卡片层级，四个下载管理器无需重复实现。
  - **窄屏队列头**：compact 只保留带文字的「更多」动作面板，宽屏才显示图标溢出菜单，消除同一组队列动词的两个入口；设置按钮同时要求回调与可访问标签，避免空标签断言。
  - **背景失败态**：letterbox 模糊副本与主图共用 frame/error builder，并遵循调用方 alignment；图片加载失败时模糊层也显示配置的 placeholder/fallback，不再绕过失败处理。
  - **配置/状态与文件**：无新增持久化配置、Slang key、主题 token 或新文件；仅修改 `download_task_card.dart`、`download_workspace.dart` 与 `image_background_view.dart`，保留其他并行未提交改动。
  - **验证**：三个 Dart 文件完成单文件格式化；App 与 `live_uikit_background` 的 `dart analyze lib test` 均 **No issues found**；背景包 **38/38**、App `flutter test --no-pub` 全量 **1267/1267** 通过（03:46，退出码 0）；`git diff --check` 本轮路径无空白错误。
  - **平台/主题与限制**：沿用现有 desen_ui、主题与响应式分支，未改导航或设置结构。未构建 APK/桌面产物、未截图、未运行 UI，未做窄屏/大字体、TV、触控或读屏视觉验收；自动验证完成时尚未提交、推送，后续提交状态以 Git 历史为准。
  - **剩余候选**：壳层窄屏动作溢出、平板设置导航双模式、设置缩窄丢 section、字体目录错误态、横屏聊天遮挡顶栏、竖屏全屏安全区、PiP 裁剪规划不一致，以及红果移除确认/IPTV 长源名仍需后续核实；相关页面已有并行改动，本轮未覆盖。

- 2026-11-26：第六十二轮（长标题、抽屉可达性与设置异常态收口）⇒
  - **直播详情**：房间标题取消三行省略，`AppPanel` 的滚动区现在可以完整阅读长标题，不再把关键房间信息截断。
  - **VOD 抽屉**：边缘抽屉门改用 `DsPressable`，保留 28px 视觉 tab 的同时提供 44px 命中区、按钮语义、键盘 Enter/Space 激活和焦点环。
  - **指南章节**：折叠行合并语义并发布当前 `expanded` 状态，读屏可以区分展开与收起，原有点击和箭头视觉不变。
  - **平板设置导航**：设置路由镜像 AppShell 的 `isTabletSized` 判定；手机/平板启用侧栏壳时不再叠加 stacked 分类页，TV 与窄桌面保持原分支。
  - **字体目录异常态**：中文/Google 目录失败时使用 `DsTable.errorView` 显示刷新失败和重试，不再伪装成无结果或继续展示旧行；重试只失效当前目录 provider。
  - **配置/状态与文件**：无新增持久化配置、Slang key、主题 token 或依赖；仅修改 `room_details.dart`、`vod_widgets.dart`、`guide_chapter.dart`、`settings_navigation.dart` 和 `font_manager_page.dart`，保留其他并行未提交改动。
  - **验证**：五个 Dart 文件完成局部格式化并撤回无关格式差异；App `dart analyze lib test` **No issues found**；`flutter test --no-pub` 全量 **1267/1267** 通过（03:17，退出码 0）；`git diff --check` 本轮路径无空白错误，仅既有 CRLF 替换提示。
  - **平台/主题与限制**：改动沿用现有 desen_ui、主题 token 和响应式分支，覆盖桌面、平板、手机与 TV 的导航判定，不区分浅色/深色/自定义主题。未构建 APK/桌面产物、未截图、未运行 UI，未做真实键盘、TV、触控、大字体或读屏验收；这些行为目前只有源码核对、静态分析和全量自动测试证据。
  - **剩余候选**：横屏聊天对非 TV 顶栏的 `endInset`、竖屏全屏 SafeArea、PiP 控件宽度与顺序规划、IPTV 窄屏长源名、红果移除确认、虎牙同构抽屉门及设置缩窄丢 section 仍需后续取证；相关文件已有并行改动，本轮未覆盖。

- 2026-11-26：第六十三轮（全屏安全区、小窗宽度规划与 IPTV 来源栏收口）⇒
  - **直播间全屏**：竖屏全屏把系统上下安全区传给播放器；聊天面板、聊天入口与滑动提示分别按底部安全区抬升。横持沉浸式聊天打开时，非 TV 顶栏按聊天面板宽度加 12px 让位，关闭时恢复 12px；顶栏内部不再重复追加该间距。
  - **小窗播放器**：`PlayerPipChrome` 公开共用间距与玻璃胶囊宽度，`roomPipBarPlan` 按同一度量预留置顶、播放、静音、音量、弹幕、截图、录制和仅音频；跳过的控件不占位，录制红点与完整计时器按真实剩余宽度降级。规划与渲染顺序一致，贪婪规划不假设更宽窗口必然保留更多后续控件。
  - **IPTV 来源栏**：直播源与节目指南按钮改为 `Flexible`，宽屏保持自然宽度，窄屏共同收缩并按现有单行省略规则显示；新增 320px 长中文源名回归测试。
  - **配置/状态与文件**：无新增持久化配置、Slang key、主题 token 或依赖；修改 `room_page.dart`、`room_page_layouts.dart`、`player_surface.dart`、`player_surface_pip.dart`、`player_pip_chrome.dart`、`iptv_page.dart`、`room_bar_plan.dart` 与对应两项测试。前六项页面/播放器文件同时含有其他并行重构，本轮未整文件覆盖或回退。
  - **验证**：本轮 Read/Edit 的 Dart 文件完成单文件格式化；App `dart analyze lib test` **No issues found**；小窗规划/真实 chrome 一致性与 IPTV 来源栏聚焦回归 **25/25** 通过；App `flutter test --no-pub` 全量 **1268/1268** 通过（04:33，退出码 0）。`git diff --check` 本轮修改路径无空白错误。
  - **平台/主题与限制**：沿用现有 desen_ui、主题和响应式分支，覆盖竖屏全屏、横持聊天、桌面/手机小窗及 320px IPTV 窄屏，不区分浅色/深色/自定义主题。未构建 APK/桌面产物、未截图、未运行 UI，未做刘海/挖孔、TV、触控、大字体或读屏真机验收；自动测试不能替代这些验收。`docs/ai/PRODUCT_DEVELOPMENT_STANDARD.md` 当前缺失，本轮按 `agents.md` 与现行台账执行。
  - **提交隔离与剩余**：小窗生产接线依赖尚未入库的 `CompactRoomChrome` 整体重构，HEAD 仍使用旧 `_PipTransportBar`；多个页面也混有并行改动。为避免把其他工作树内容带入提交，本轮保留已通过验证的工作树改动，未提交、未推送。待对应重构独立入库后再补提交；第六十一轮列出的红果移除确认、虎牙抽屉门与设置缩窄丢 section 仍未处理。

- 2026-11-26：第六十四轮（Windows 高窄窗与可切换底部弹幕）⇒
  - **Windows 窄窗根因**：原布局只看窗口形状，把真实桌面高窄窗也当成手机沉浸页，视频下方保留大面积模糊背景且控制条脱离画面。现在只有真实触屏设备进入手机沉浸分支；桌面 `<600px` 窄窗保留 AppBar/SafeArea，关闭该形态 ambient 背景，并按视频真实适配高度占位，不再给 16:9 画面预留整块高槽。
  - **弹幕模式**：`playback.danmakuDisplayMode` 新增 `overlay`（滚动覆盖）/`bottom`（底部显示），无存储值默认底部；底部列表与 Flame 飞行层互斥。普通桌面窄窗由页面持有列表，原生 PiP 与 App 悬浮窗在控制条上方挂载最高 96px、且不超过窗口高度 32% 的列表。宽屏直播间与真实手机沉浸仍保持原滚动覆盖，不改变完整聊天面板、手机浮聊或右栏聊天职责。
  - **复用与操作**：新增 `RoomDanmakuStrip`，直接复用房间聊天消息源、`_ChatLine` 和连续说话人折叠，保留角色/等级/表情与消息长按操作；列表最新消息在底部，覆盖连接中、安静和失败空态。底部显示仍受“显示弹幕”和“小窗显示弹幕”控制，音频房不显示。
  - **设置与配置**：入口在「弹幕设置 → 高级设置 → 小窗」的“弹幕显示方式”下拉；只有滚动覆盖模式显示小窗比例/自动比例，底部模式不保留失效滑杆。设置随“恢复默认”回到底部；key 已加入备份白名单，并登记设置搜索目录（“底部 小窗”可命中）。中英文 Slang 已补齐并通过 `dart run slang` 重生成，无新依赖、主题 token 或独立状态容器。
  - **文件**：新增 `room_danmaku_strip.dart`、`danmaku_display_mode_test.dart`；修改播放设置 provider、弹幕设置页、备份白名单、设置搜索、房间页/布局/播放器/悬浮窗、聊天库 part、中英文 Slang，以及播放设置、设置搜索、房间布局和弹幕模式回归测试；本台账同步旧“唯一滚动弹幕”口径。
  - **验证**：本轮 Dart 文件仅做单文件格式化；`dart analyze lib test` **No issues found**；设置持久化、设置搜索、窄窗几何与显示层归属聚焦回归 **35/35** 通过；App `flutter test --no-pub` 全量 **1280/1280** 通过（04:54，退出码 0）。`git diff --check` 本轮路径无空白错误，仅 `danmaku_panes.dart` 既有 CRLF 替换提示。
  - **平台/主题与限制**：布局按真实平台与窗口尺寸分支，覆盖 Windows 高窄窗、原生 PiP 和 App 悬浮窗；列表及设置沿用 desen_ui 与浅色/深色/自定义主题。未构建 APK/桌面产物、未截图、未运行 UI，未做真实 Windows 缩放、原生 PiP、手机沉浸、TV、触控、大字体或读屏视觉验收。共享工作树仍混有并行改动，本轮未提交、未推送；`docs/ai/PRODUCT_DEVELOPMENT_STANDARD.md` 当前缺失，按 `agents.md` 与现行台账执行。
  - **剩余候选**：底部 strip 尚未给 `unsupported` 独立文案；已有旧消息后聊天转为连接中/失败时，也还没有完整 feed 那样的精简状态条与重试入口。上述为下一轮可补齐的异常态，不影响本轮默认底部列表、滚动覆盖和宽屏/手机既有链路。

- 2026-11-26：第六十五轮（IPTV 随频道节目单、跨模块选台与订阅源更新中心）⇒
  - **选台与音频生命周期**：新增独立 `iptvChannelSelectionProvider`，持久保存频道身份和一次性播放意图，不再把“正在播放”标记当选台状态。切走 IPTV 再回来时恢复原频道与嵌入播放器，但不自动续播；主动播放、切换频道或点击回放才请求 open。离开时消费待播放意图，删除频道后清理失效身份；捕获 Riverpod notifier 后再异步清理，避免 dispose 中 `ref.read`。
  - **播放器销毁竞态**：仓外 media_core 的 `PlayerKernel` 拒绝销毁后创建播放器，并销毁初始化期间迟到的句柄；media_core_live 在 open 前登记 staged handle，pause/close/dispose 都立即对候选句柄 `playIntent=false + silenceNow`，正式提交或失败后摘除。修复离页只剩声音及慢 open 期间候选实例逃逸，不改变直播/IPTV 各自的播放器沙盒边界。
  - **节目单随频道**：删除频道板底部常驻完整节目单和独立 `iptvGuidePage`，导航、路由、页内搜索、移动 tab、导出与设置搜索同步清尾，「最近观看」保留。频道板与嵌入播放器通过同一 `showIptvGuide` 打开频道节目弹窗，保留当前/下一节目、进度、收藏、回放和回到直播。回放只对已结束且处于回放窗口的节目显示，并必须通过可用性检查及实际 URL 构造；未来节目、无模板和不支持的占位符不提供假入口。
  - **订阅源管理**：新增 IPTV「订阅源管理」页，合并播放列表与节目单来源，支持名称/地址搜索、全部/频道源/节目单/失败筛选、共享预览导入、单个更新/失败重试、全部更新进度与结果、最后成功更新时间、删除确认、当前节目单选择、来源排序和 URL 用户信息脱敏。本地文件来源不显示无法执行的网络更新动作；窄屏把搜索、导入、筛选和全部更新发布到页面头部。
  - **更新策略与失败保留**：`IptvPlaylist` 新增持久化 `autoUpdate`（旧记录默认开启），重导保留策略；节目单沿用自身策略。全局自动更新默认关闭，启用后仅应用运行期间检查到期网络来源；单个来源开关只影响定时任务，手动「全部更新」覆盖所有远程来源。间隔为 2/6/12/24/48/72/168 小时，失败后等完整间隔再试；失败保留旧频道/节目单并展示原因和重试，成功重试或删除后清除运行态失败。IPTV 设置移除重复更新控件，入口统一收进订阅源管理。
  - **一致性与性能**：播放列表与节目单更新共用 `p:<id>` / `g:<id>` 失败跟踪；更新全部逐个走同一同步路径，不再绕过失败记录。`IptvLibrary` 用写入计数、写入空闲 completer 和 revision 守卫外部 store reload，避免多文档提交的半快照覆盖新状态，也避免微任务空转。播放列表导入的频道与来源元数据同批持久化。
  - **配置、导航与本地化**：新增/沿用 `iptv.update.hours`、`iptv.autoSync`、`iptv.sources.order`、`iptv.guide.active` 与来源 `autoUpdate`；选台/播放意图、同步进度、筛选和失败属页面或窗口运行态。桌面菜单与手机底部 tab 均加入订阅源管理；中英文 Slang 已重生成，设置搜索移除已迁移/删除控件的死命中。无新增依赖或主题 token。
  - **多平台与主题**：新页宽屏为横向来源卡，窄屏改纵向详情/动作区并使用页面宽度作用域而非窗口宽度；动作、弹窗、空态和状态继续使用 desen_ui 与浅色/深色/自定义主题。320px 窄屏有边界回归；TV、触控、大字体和读屏效果未做真机验收。
  - **验证**：仅格式化本轮明确点名的 22 个 Dart 文件；IPTV 聚焦 **36/36**、`live_iptv` 全包 **132/132**、App 全量 **1297/1297** 通过（退出码 0）；`live_iptv` 与 App 的 `dart analyze lib test` 均 **No issues found**；仓外 media_core 销毁竞态测试通过，media_core_live 控制器 **20/20** 通过；`git diff --check` 无空白错误，仅四条其他并行路径既有 CRLF 替换提示。
  - **未完成与归属**：未构建 APK/桌面产物、未截图、未运行 UI，未做真实音频、跨模块切台、多窗口、回放流、TV、触控、大字体或读屏验收；自动更新只是进程内 Timer，不是系统后台任务。仓外 media_core 修复未提交；PureLive 共享工作树仍含其他并行改动，本轮未提交、未推送。`docs/ai/PRODUCT_DEVELOPMENT_STANDARD.md` 缺失，按 `agents.md` 与现行台账执行。

- 2026-11-26：第六十六轮（手机直播按真实视频形态分流）⇒
  - **形态判定**：手机竖屏窗口读取播放器真实 `aspectRatio`；比例 `<1` 的真实竖屏视频进入满铺沉浸布局，横屏、方形、虚拟主播/多人画面进入适配舞台布局。比例未知时先按 16:9 堆叠，几何到达后自动切换；音频房保持原音频呈现，横持手机、桌面、平板、TV、系统/窗口全屏与 PiP 不改变既有契约。
  - **横屏舞台**：视频按真实比例完整 contain 在页面上方，身份胶囊留在舞台内；下方使用共享 `RoomDanmakuStrip` 显示最近聊天，输入框固定在安全区上方。底部弹幕模式显示消息区，滚动覆盖模式保留飞行层并显示可展开的聊天入口；同一消息不同时进入飞行层和列表。完整聊天面板可从消息区展开，遮罩、拖拽把手和键盘避让沿用房间既有模式。
  - **竖屏沉浸**：真实竖屏画面继续满铺；底部弹幕模式在控制条上方叠加有高度上限的紧凑消息卡，滚动覆盖模式保留飞行层。页面持有唯一 `RoomChatComposer`，连接后可发消息时持续显示，只读房显示既有只读说明，断线/失败不显示失效输入框；展开面板设置 `showComposer:false`，草稿和焦点不分裂。
  - **异常与去重**：紧凑列表补齐连接中、空聊天、不支持聊天和失败状态；失败态提供重试，成功连接/安静/失败不再混用同一空态。`PlayerSurface` 新增可选 `showCapsule`，只有手机堆叠舞台显式开启，既有沉浸、全屏、桌面和 TV 胶囊规则保持默认；`flyingDanmaku` 与 `danmakuBelowPicture` 明确分离渲染归属。
  - **配置与文件**：无新增持久化配置、菜单、设置页、Slang key、依赖或主题 token，沿用 `playback.danmakuDisplayMode`。修改 `room_page.dart`、`room_page_layouts.dart`、`player_surface.dart`、`room_chat.dart`、`room_chat_composer.dart`、`room_danmaku_strip.dart` 与本台账；聊天输入框由原私有 `_ChatComposer` 提升为共享 `RoomChatComposer`，旧调用方默认行为不变。
  - **验证**：仅格式化本轮点名的六个 Dart 文件；App `dart analyze lib test` **No issues found**；`git diff --check` 本轮路径无空白错误。按项目 UI-only 约束未构建、未新增/运行测试、未截图或启动 UI。
  - **多平台与限制**：新分支只作用于真实手机竖屏窗口，舞台/聊天/输入框沿用 desen_ui 与浅色、深色、自定义主题 token；其他平台与全屏/PiP 保持原路径。未做真机、TV、触控、大字体、读屏、键盘弹出和实际视频比例切换验收，不能将静态分析通过描述为视觉或运行时验收。共享工作树仍含既有并行改动，本轮未提交、未推送。
  - **验收回执（2026-11-26）**：用户视觉验收未通过，指出竖屏结果与参考图不一致、左上角标题不正确。后续审计确认反馈截图实际走 Windows 高窄窗分支，上一轮手机分支没有覆盖该场景；该轮只能记为静态实现完成，不能记为产品验收完成。

- 2026-11-26：第六十七轮（专业 UI 收口第一阶段：直播间窄窗与设置中心）⇒
  - **Windows 窄窗直播间**：手机舞台与桌面窄窗共用堆叠布局。桌面窄窗始终保留真实比例舞台和独立聊天区；底部弹幕模式显示最近消息，滚动覆盖模式显示可展开聊天入口，连接后可发消息时显示唯一 `RoomChatComposer`。展开面板继续使用共享聊天面板并关闭第二个输入框，键盘弹出时为舞台和输入框重新分配高度，极矮窗不显示输入框。
  - **身份与标题**：沉浸胶囊改为真实房间标题优先，主播名、平台和分区作为副信息；标题为空才回退主播名，主播名与标题相同不重复。展开事实区不再复述标题。宽屏房间身份栏和站点解析契约不变，不通过改写平台数据迎合 UI。
  - **设置搜索**：桌面 pane 与手机路由共用 `_SettingsSearchScaffold`、查询状态、模块过滤、页面命中、行命中、空态和打开逻辑；TV 仍不显示搜索，字体管理页仍使用自身搜索。手机搜索结果不再维护另一套分组实现。
  - **设置排版**：`SettingsChoiceRow` 从设备类型判断改为当前可用宽度判断：宽度达到设置行阈值使用下拉，窄 pane 使用整行选择弹窗。启动、刷新、关于页移除与路由页头/面包屑同名的首段标题；主题预览收为单个 `DsListSection`，去掉标题与卡片的双重留白。
  - **配置与边界**：无新增持久化配置、Slang key、依赖、主题 token 或业务状态；沿用现有弹幕显示方式、聊天状态、设置 section 和 desen_ui 组件。修改 `room_page.dart`、`room_page_layouts.dart`、`player_surface_top_bar.dart`、`settings_page.dart`、`settings_widgets.dart`、`general_panes.dart`、`theme_pane.dart` 与本台账。
  - **验证**：仅格式化本轮点名的七个 Dart 文件；App `dart analyze lib test` **No issues found**；`git diff --check` 本轮路径无空白错误。按项目 UI-only 约束未构建、未新增/运行测试、未截图或启动 UI。
  - **多平台与限制**：布局和选择控件按真实可用宽度响应，聊天与设置沿用浅色、深色、自定义主题。未做 Windows 真机缩放、手机/TV、触控、大字体、读屏、键盘弹出和实际视觉对照验收；上一轮用户否决的视觉结果仍需在活窗口复验。共享工作树仍含既有并行改动，本轮未提交、未推送。

- 2026-11-26：第六十八轮（跨平台响应式 UI 设计基线）⇒
  - **设计文档**：新增 `docs/ui-responsive-design.md`，以窗口宽、页面可用宽、设备形态、窗口高度和真实媒体比例五维判定布局；覆盖 320–1280+ 边界、手机横持、平板、桌面窄窗/宽窗、TV、全屏和 PiP，明确导航、页头动作、卡片网格、直播间、设置、各模块、异常状态、主题和验收矩阵。
  - **现状与目标分离**：逐项标记已实现行为与待实施目标。保留 `PageLayoutScope.paging` 按整窗宽的产品契约，避免把侧栏折叠误判为数据分页变化；页边距/动作迁移则目标统一按页面可用宽。
  - **模块证据**：核对 IPTV、虎牙/Bilibili、红果、音乐、下载和录制的入口与宽窄屏分支。已确认待收口项包括虎牙播放/下载的整窗判断、IPTV 内嵌头部整窗压缩、红果整窗分栏及账户三入口、共享下载工具栏整窗 compact。
  - **壳层与房间约束**：页头动作收口为 owner + 生命周期注册、两个直接动作 + 更多面板；直播间以真实媒体比例和设备形态分流，Windows 高窄窗不伪装成手机，真实房间标题优先，聊天展开后只保留一个 composer。
  - **实施顺序**：阶段 A 壳层事实与动作预算，B 直播间真机形态验收，C 直播列表与设置，D IPTV 与全屏，E 视频/短剧/音乐，F 下载与录制，G 跨平台 QA 与性能。
  - **文件与验证**：仅新增设计文档并回填本台账，未修改产品代码；只做源码与文档机械复核，未运行 analyze、构建、测试、截图或 UI。未做视觉、真机、TV、触控、大字体和读屏验收，未提交、推送；后续实现仍以重新读取的共享工作树为准。

- 2026-11-26：第六十九轮（响应式阶段 A：页头动作生命周期、溢出与页面宽度口径）⇒
  - **实例注册**：`PageHeadActions` 从全局单槽改为 `owner / actions / active / revision` 注册表；`PageHeadActionsScope` 为每个页面实例分配独立注册键，在帧末发布，避免 build 期间改 provider，并在更新、隐藏和卸载时刷新或清理。AppShell 只读取当前导航 owner 的最新 active 注册，热门、关注、分区不再由 Shell 固定拼接动作。
  - **动作预算**：页面可用宽 `<720` 时由页头承载页级动作，默认最多两个直接动作，其余进入带边框“更多”和 `DsPanel`。极窄窗口按搜索、日志设置、主题按钮的实际预留宽度动态降为 0/1 个直接动作，标题与全局动作优先。不可见的空动作不再进入列表，覆盖空曲库选择和多视窗无播放 pane 的暂停动作。
  - **溢出交互**：通用“更多”在指针抬起或键盘触发后的帧末关闭，只移除原 More 路由；动作打开新对话框或面板时不会误关新路由。平台/布局/排序等离散选择改为 `DsButton + showChoiceDialog`，IPTV 多动作导入改为独立 `AppPanel`，搜索保留独立面板，页面不再发布自己的 More，避免双层菜单和通用 More 内嵌 `DsMenuAnchor`。
  - **页面迁移**：热门正常浏览只发布刷新/布局/平台，页内搜索只发布布局；关注发布刷新/布局/平台；分区保留视图切换优先，关注视图不发布无效平台刷新。VOD、搜索、历史、多视窗、录像库、IPTV 订阅源、虎牙视频、红果和音乐沿用同一实例注册与真实动作构造；IPTV 搜索动作由文本框改为按钮。
  - **宽度与页边距**：AppShell 按扣除侧栏后的页面区域发布 `narrow / inset / contentWidth`，面包屑紧凑折叠与页级动作迁移统一使用页面可用宽；独立 AreaRooms 路由补齐作用域。`PageLayoutScope.paging` 继续按整窗宽 768 判断，侧栏折叠不改变分页契约。页面级 `LiveWindow.pageInset(MediaQuery.sizeOf(context).width)` 收敛到 `PageLayoutScope.insetOf(context)`，仅保留作用域 fallback；播放器等明确使用局部 constraints 的组件不改。
  - **共享动作与配置**：新增 `LayoutChoiceButton`、`PlatformChoiceButton` 和页面专用 `FavoritesPlatformChoice` / `PopularPlatformChoice`，删除旧 `PlatformToolbarMore` 与三个旧 TopBarActions 包装；关注页不再向 Shell 交接刷新回调。无新增持久化配置、Slang key、依赖或主题 token；注册表、revision 和动作预算均为窗口运行态。
  - **主要文件**：`layouts/page_head_actions.dart`、`layouts/app_shell.dart`、`layouts/page_layout_scope.dart`、`layouts/location_breadcrumb.dart`、`shared/layout/window_breakpoints.dart`、`shared/grids/layout_toggle.dart`、`shared/platforms/platform_picker.dart`、`app/routing/router/app_router.dart`；页面侧涉及直播热门/关注/分区/搜索/历史/多视窗、录制、IPTV、VOD、虎牙、红果、音乐及其动作组件，并同步 `test/iptv/iptv_sources_page_test.dart` 的窄屏动作断言。设计规格与台账同步更新，保留其他并行未提交改动。
  - **验证**：仅格式化本轮点名的 Dart 文件；App `dart analyze lib test` **No issues found**。机械复核确认旧动作类名、`PlatformToolbarMore`、`_pageVerbs`、`publishPageHeadActions` 均无残留；`followsPageRefreshProvider` 只剩无消费者的定义，其 barrel export 已移除；页面级旧页边距表达式只剩 `page_layout_scope.dart` fallback；`git diff --check` 无空白错误，仅既有 CRLF 提示。按项目 UI-only 约束未构建、未新增/运行测试、未截图或启动 UI。
  - **平台/主题与限制**：动作、面板和选择对话框沿用 desen_ui 与浅色/深色/自定义主题，宽屏工具栏保持原职责，窄屏按页面可用宽重排。未做真实 Windows 缩放、多窗口、指针/键盘/焦点恢复、大字体、读屏、TV、触控或视觉验收；同 owner 多实例切换和 More 关闭时序仍只有源码与静态分析证据。无消费者且不再导出的 `favorites_refresh_handoff.dart` 本轮未删除。共享工作树仍含其他并行改动，本轮未提交、未推送。

- 2026-11-26：第七十轮（响应式阶段 C 第一轮：直播网格字号适配与设置行宽收口）⇒
  - **设置行宽**：`SettingsConfigRow.controlFitsInline` 按 `controlWidth + 240 + 20` 判断标签与控件能否共用一行，`SettingsConfigRow`、`SettingsChoiceRow`、`SettingsSegmentedRow` 共享同一口径；移除固定 640 阈值造成的 medium pane 提前堆叠。堆叠控件宽度按行内可用空间封顶，极窄 pane 不再撑出固定 200/220/240 宽度。
  - **直播网格字号**：`CardGrid` 的固定列表行、分区紧凑行与房间信息区按 `MediaQuery.textScalerOf` 放大但不缩小；首屏骨架使用相同高度，D-pad 的 `_revealItem` 也按放大后的行高计算，避免大字体裁字、骨架跳变和焦点滚动错位。封面仍保持 16:9，只增长文字信息区。
  - **状态条边距**：刷新失败条从硬编码左右 20 改为 `PageLayoutScope` 的页面 gutter，320 窄屏与列表边缘对齐；不新增状态组件或配置。
  - **复核范围**：直播热门/关注/分区已共用 `CardGrid` 与实例页头动作，设置搜索 scaffold、560 搜索框和 960 正文最大宽保持原实现；设置搜索目录本轮只复核，未改条目。无新增持久化配置、Slang key、依赖或主题 token。
  - **主要文件**：`features/settings/surface/settings_widgets.dart`、`shared/grids/card_grid.dart`；同步 `docs/ui-responsive-design.md` 的阶段 C 实现与当前完成状态。
  - **验证**：仅格式化本轮点名的两个 Dart 文件；App `dart analyze lib test` **No issues found**。按项目 UI-only 约束未构建、未新增/运行测试、未截图或启动 UI。
  - **平台/主题与限制**：修改沿用 desen_ui 与现有浅色/深色/自定义主题，不区分设备另设配置。未做 320/768/1280 实窗、Windows 缩放、多窗口、大字体、读屏、TV、触控或视觉验收；静态分析通过不代表这些验收通过。共享工作树仍含其他并行改动，本轮未提交、未推送。

- 2026-11-26：第七十一轮（响应式阶段 B：手机直播间覆盖层与沉浸输入收口）⇒
  - **竖屏消息层**：真实手机竖屏移除最近消息的整块主题玻璃卡和重复“聊天”标题，改为按键盘外可用高度取 24%、限制在 104–184 的轻量层；消息直接叠在视频上，底部使用深色渐变，右上角仅保留展开聊天按钮，列表为按钮预留 44px 顶部空间。
  - **沉浸输入**：新增 `RoomChatComposer(immersive: true)`，复用同一 controller、表情插入、字数限制、只读与失败提示，只改视觉和交互层：40px 深色 pill 输入框、同排表情/发送图标、`PlayerGlassPill` 容器。普通桌面、堆叠窗、小窗与完整聊天面板仍使用默认版本；展开聊天后不挂载第二个 composer。
  - **视频消息配色**：`RoomDanmakuStrip(onVideo: true)` 与 `_ChatLine(onVideo: true)` 使用固定 `OnVideoColors`，移除视频上的主题 surface 和顶边线，保留消息顺序、连续发送者省略名字、徽章、角色、复制和屏蔽逻辑；浅色主题不会把覆盖层切回浅色面板。
  - **横持沉浸**：手机横持分支纳入 `immersiveSurface`，去掉外层 AppBar/SafeArea；竖屏继续由页面自行抬升 composer/控制条，横持交给 Scaffold 键盘避让；播放器控制栏补底部安全区，聊天展开时为顶栏和控制栏预留侧栏宽度。
  - **短屏堆叠**：Windows 高窄窗、平板等 stacked 聊天标题栏固定为 40px 小标题工具栏，给消息列更多高度；未改变真实比例舞台、bottom/overlay 弹幕模式或 Windows 桌面形态。
  - **复核未改**：`narrowRoomStageHeight(showBottom: true)` 已始终为对话区预留至少 28%，无需再改；沉浸胶囊已经是真实房间标题优先，身份栏显示主播身份是既有分工，本轮未机械改写标题数据链。
  - **配置与主要文件**：无新增持久化配置、Slang key、依赖、主题 token 或业务状态。修改 `modules/live/room/chat/room_chat_line.dart`、`room_danmaku_strip.dart`、`room_chat_composer.dart`、`modules/live/room/page/room_page_layouts.dart`、`room_page.dart`；同步 `docs/ui-responsive-design.md` 的阶段 B 实现与当前完成状态。
  - **验证**：仅格式化本轮点名的 Dart 文件（最终两个文件无变化）；App `dart analyze lib test` **No issues found**；`git diff --check` 五个目标路径无空白错误。按项目 UI-only 约束未构建、未新增/运行测试、未截图或启动 UI。
  - **多平台与限制**：改动仅作用于真实手机沉浸层和共享 stacked 标题栏；桌面、平板、TV、全屏与小窗保持既有骨架，视频覆盖层不跟随浅色主题。未做手机竖屏/横持、Windows 高窄窗、平板、TV、大字体、读屏、触控、键盘、安全区、聊天 sheet 和真实竖横视频切换验收；用户此前否决的视觉结果仍需活窗口复验。共享工作树仍含其他并行改动，本轮未提交、未推送。

- 2026-11-26：第七十二轮（参考播放器对照、首帧计时与候选画面收口）⇒
  - **参考对照**：逐项核对 `E:\study\PureLive` 的会话、计时与直播 sweep，确认当前也是详情→清晰度→线路的串行链路；参考主要的 1 MiB/1 秒探测、6 秒缓存和低延迟写入参数已经在当前默认值中。没有证据支持盲降缓存档位或把站点请求强行并发，本轮不重复实现已有能力。
  - **首开计时纠偏**：旧实现把 `ready && hasSource` 当作原生输入已打开、把 `playing` 当作首开完成，且首帧监听在候选提交后才挂上。现改为监听真实的 `PlayerAdapterOpened`，从 staged 候选开始观察 `PlayerAdapterVideoFrameProgress`；其他平台以首个有效视频尺寸作为引擎能提供的最接近首帧信号。播放与首帧两个标记都到齐才结束计时，`total` 取两者较晚时间。
  - **候选画面状态**：`RoomState` 新增运行时 `pictureReady`，候选句柄切换时清零；监听器同时校验当前 open/source 与 `state.player` 的句柄身份，旧候选排队到达的事件不能把新线路标成有画面。候选已出画而 sweep 仍在验证位置时，不再覆盖“连接中/慢”卡片；慢连接计时同步停用，失败、缓冲、暂停和离线状态仍按原优先级显示。
  - **窄窗 UI**：沉浸胶囊的身份文本外层增加 `Flexible`，让长房间标题先收缩省略，避免挤掉返回、关注和详情按钮并触发 RenderFlex 溢出；不改标题数据来源或既有信息层级。
  - **配置与主要文件**：无新增持久化配置、Slang key、依赖或主题 token；`pictureReady` 与候选监听均为房间运行态。修改 `room_controller.dart`、`room_open_timing.dart`、`room_status.dart`、`room_page_lifecycle.dart`、`player_surface_top_bar.dart` 和 `room_open_timing_test.dart`；仓外 media_core 与本轮其他并行工作树内容未修改。
  - **验证**：六个 Dart 文件完成单文件格式化；候选身份补强后再次 `dart analyze lib test` **No issues found**；`flutter test --no-pub test/live/room_open_timing_test.dart` **9/9** 通过；`git diff --check` 本轮路径无空白错误，`pubspec.yaml`/`pubspec.lock` 无本轮依赖变化。
  - **平台/主题与限制**：改动沿用现有播放器、desen_ui 和浅色/深色/自定义主题；胶囊收缩只影响沉浸顶栏。未构建 APK/桌面产物、未截图、未运行 UI、未做真实线路切换、手机/TV、触控、大字体、读屏或视觉验收；静态分析与计时单测不能证明真实秒开或流畅度提升。
  - **剩余性能边界**：当前 `RoomOpenTiming` 仍从 `RoomController.open()` 起算，路由/窗口创建与首帧绘制不在区间内；仓外 live sweep 的原生 initialize/open 尚未套 18 秒 open 超时，失败线路仍串行尝试，Windows 首帧心跳来自约 1 秒一次的 estimated-vf-fps。后续应以当前构建的真实点击到首帧、切线和持续卡顿日志取证，再决定是否调整媒体核或并发策略。提交范围仅限上述文件，其他并行改动保留在工作树。

- 2026-11-26：第七十三轮（直播候选原生打开有界化与失败线路续试）⇒
  - **打开截止时间**：仓外 `media_core_live` 的同引擎换线与 staged 引擎候选统一经过 `_openCandidate`，使用 `LiveWatchdogs.sourceReadyTimeout`（默认 18 秒）限制原生 `open()`；`Duration.zero` 保持完全关闭。打开与位置验证是两个先后不重叠的独立窗口，不把 18 秒误称为两阶段共享总预算。
  - **卡住句柄退役**：超时后先取消当前句柄的控制器订阅、清理 source/watchdog/capability，再调用 `PlayerKernel.release`。release 会同步摘除内核注册并立即标记句柄 disposed；原生 dispose 仍可能排在被卡住的 open 后，因此后台完成，不再让下一条线路额外等待释放超时。
  - **回归覆盖**：新增 staged open 挂起后下一引擎成功、同引擎第二条线 open 挂起后正确耗尽并清空句柄、零截止时间不干预慢 open 三项测试；同时断言旧原生调用迟到完成不会夺回当前播放或重新注册句柄。
  - **配置与主要文件**：无新增持久化配置、Slang key、依赖、主题 token 或 App 业务状态。仓外修改 `live_playback_sweep.dart`、`live_playback_controller.dart`、`live_watchdogs.dart`、`live_playback_controller_test.dart`；PureLive 仅回填本台账。外部仓库已有其他并行修改，本轮未整文件覆盖、未提交或推送。
  - **验证**：控制器定向测试 **23/23**、`media_core_live` 全包 **62/62** 通过；`flutter analyze --no-pub` 与 App `dart analyze lib test` 均 **No issues found**；本轮四个外部文件完成单文件格式化，两个仓库 `git diff --check` 无空白错误（PureLive 仅既有 CRLF 替换提示）。
  - **平台/主题与限制**：修复位于共享直播播放核，不区分桌面、平板、手机、TV 或浅色/深色/自定义主题。未构建 APK/桌面产物、未截图、未运行 UI，未做真实慢线路、原生 open 挂起、切线、音频、多窗口、TV、触控、大字体或读屏验收；自动测试不能证明真实秒开或流畅度已经提升。
  - **剩余边界**：原生 initialize/create 仍不受该 open 截止时间保护；候选线路依旧串行，连续多个卡住候选会分别消耗打开窗口，并受内核在途释放数量上限约束。Windows 首帧信号仍约为 1 秒分辨率，真实点击到首帧仍应结合当前构建日志取证。

- 2026-11-26：第七十四轮（播放器内核初始化截止时间与未注册句柄退役）⇒
  - **初始化有界化**：`PlayerKernel.create()` 现在将既有 `PlayerConstants.initializationTimeout`（15 秒）应用到 `handle.initialize()`。直播 sweep 使用无 source 的 `kernel.create(preferredBackend: engine)`，此前不会进入 create 自带的 18 秒 open 超时，因此这是独立于第七十三轮的另一条启动卡死边界。
  - **超时退役**：初始化超时时句柄尚未注册，不能走 `kernel.release`；改为立即调用 `handle.dispose()` 同步标记退役，但不等待原生销毁。原生 initialize 无法取消，dispose 会排在其后，迟到初始化完成后先经过既有 500ms 静音保护，再执行 adapter/runtime 释放。后台释放失败记录 lifecycle warning，调用方只收到原始 `TimeoutException`。
  - **错误路径保持**：非超时初始化异常仍等待 `handle.dispose()` 完成后才抛出，保持原有清理契约；超时句柄不进入内核 registry，也不占用 pending-release 槽位。
  - **回归覆盖**：新增真实时钟测试验证 15 秒截止、超时返回时无注册句柄且原生 dispose 尚未执行、首个 initialize 仍挂起时第二个 create 已成功、旧 initialize 迟到完成后旧 adapter 被销毁且 healthy 句柄继续独占 registry、release 后 registry 清空。
  - **配置与主要文件**：无新增持久化配置、Slang key、依赖、主题 token 或 App 业务状态。仓外修改 `player_kernel.dart`，新增 `test/kernel/player_kernel_initialization_timeout_test.dart`；`player_handle.dart` 仅复核既有同步退役与静音契约，最终无本轮差异。PureLive 仅回填本台账，外部仓库未提交或推送。
  - **验证**：初始化超时及既有 kernel dispose race 定向测试 **2/2** 通过；`media_core` 全包 **2671/2671** 通过；`media_core_live` 全包 **62/62** 通过且分析无问题；media_core `lib` 分析与 App `dart analyze lib test` 均 **No issues found**；本轮两个外部目标 `dart analyze` 无问题，`git diff --check` 无空白错误。media_core 全包分析仍报告并行未入库测试 `kernel_dispose_race_test.dart` 的两条 info，本轮未改动该文件。
  - **平台/主题与限制**：修复位于共享播放器内核，不区分桌面、平板、手机、TV 或浅色/深色/自定义主题。未构建 APK/桌面产物、未截图、未运行 UI，未做真实原生 initialize 挂起、慢引擎、切线、音频、多窗口、TV、触控、大字体或读屏验收；自动测试不能证明真实秒开或流畅度已经提升。
  - **剩余边界**：同步 adapter factory `create()` 与 create 之前的 source 解析不在该截止时间内；候选线路仍串行，多个永久挂起的原生 open 仍可能陆续触及内核在途释放上限。Windows 首帧信号仍约为 1 秒分辨率，真实点击到首帧仍应结合当前构建日志取证。

- 2026-11-27：第七十五轮（Bilibili 音频恢复、音乐沉浸页、哔哩哔哩音乐源与 IPTV 频道交互）⇒
  - **Bilibili 音频恢复**：UGC/PGC 外挂音轨报错时先逐个尝试 `VodDashAudio.backupUrls`，始终保留原 DASH 视频 essence、codec、bitrate、quality 与请求头；备用地址耗尽或不支持合成后才请求合流兼容流，UGC/PGC 合流参数统一修正为 `fnval=0`。恢复使用请求代次与播放器 handle 身份防止旧错误落到新会话，并保留播放位置、音量、静音、倍率及 UGC audio-only 状态。本轮没有新增 FFmpeg 拼接器或依赖。
  - **音乐沉浸页**：音乐播放页自行承载窗口拖动区和窗口按钮，路由不再叠加独立 `WindowCaptionBar`；无歌曲时仍保留关闭、拖动与窗口控制，macOS inset 控件场景不重复绘制。
  - **哔哩哔哩音乐源**：在既有音乐架构注册 `bilibili` source，复用搜索、播放器、队列、音频缓存、歌词补全、下载解析、Bilibili client 与 LRCLIB；接入音乐区榜单、第一 P 时长、DASH/FLAC 音频与 64K/132K/192K/杜比/Hi-Res 音质映射。共享音质胶囊按 source 档位映射并显示实际服务音质，没有另建播放内核或 lx script 适配。
  - **IPTV 播放与频道交互**：播放/暂停按钮按 `canPause`/`canPlay` 分流，不再在播放中继续调用 resume；频道列表选中态改读真正达到播放的 `iptvNowPlayingProvider`，起播失败不再被标成当前播出频道。其他频道点击请求播放，当前频道再次点击打开随频道节目单；节目单回放通过既有 `IptvPlayLaunch` 记录进入播放页。频道行增加 `DsContextMenuRegion`，支持长按、右键、键盘菜单与读屏菜单，提供节目单和收藏动作。
  - **配置、状态与主要文件**：无新增持久化配置、Slang key、主题 token 或依赖；音频恢复代次、备用地址下标和频道交互均属运行时状态。修改 `modules/vod/widgets/vod_media_source.dart`、`modules/vod/pages/vod_video_page.dart`、`modules/vod/pages/vod_season_page.dart`、`packages/live_vod/lib/src/bilibili_vod_client.dart`、`modules/music/pages/music_player_page.dart`、`modules/music/controller/sources/music_source_bilibili.dart`、`modules/music/controller/music_source.dart`、`modules/music/widgets/music_quality_pill.dart`、`app/routing/router/app_router.dart`、`modules/iptv/pages/iptv_play_page.dart`、`modules/iptv/pages/iptv_page.dart`、`modules/iptv/views/iptv_panels.dart` 与对应测试。共享工作树其他未提交改动保留，未整文件覆盖或回退。
  - **验证**：App `dart analyze lib` 与 `dart analyze test` 均 **No issues found**；IPTV 全量 **76/76**、Bilibili 音乐源 **6/6**、音乐模块 **238/238**、VOD media source **3/3**、`live_vod` Bilibili client **29/29** 通过；最新 IPTV/Bilibili 音乐定向 **9/9** 通过。仅格式化本轮明确点名的两个测试文件，共享源码采用窄编辑；`git diff --check` 本轮 IPTV 路径无空白错误。本轮未重跑 App 全量测试。
  - **平台/主题与限制**：沿用现有 desen_ui、主题和响应式分支，IPTV 频道行覆盖 320px 窄屏，音乐页覆盖桌面自绘/inset caption 分支；逻辑不区分浅色、深色或自定义主题。未构建 APK/桌面产物、未截图或运行 UI，真实 Bilibili 外挂音轨/合流清晰度、音乐播放/缓存/下载/歌词/榜单、IPTV 暂停/节目单回放/长按菜单及 TV、触控、读屏效果仍待运行时验收。自动测试不能替代这些验收；本轮未提交或推送，仓外 media_core 没有本轮修改。

- 2026-11-27：第七十六轮（跨模块路由覆盖恢复、下载提交点与录制后处理保护）⇒
  - **路由覆盖生命周期**：IPTV、VOD 单片/剧集、虎牙视频和红果播放页统一按 RouteAware 处理覆盖暂停与返回恢复；只订阅一次当前 route，以覆盖深度保证嵌套路由仅在最外层返回时恢复。保存原始播放意图，opening 期间被覆盖时抑制自动播放，transport 在缓冲后开始播放也补暂停；恢复前等待 pause 完成并校验 handle、频道和请求代次，睡眠与销毁时清理全部恢复状态。虎牙 controller 的 `open()` 增加 `autoPlay` 参数，红果继续尊重显式不自动播放意图。
  - **Bilibili DASH 重开**：单片与剧集页在每次 DASH、合流和备用音频 open 前撤销旧 adapter 事件订阅并递增 attempt 代次，同时清除旧 pending 标记；没有 source/open token 的迟到 `PlayerAdapterErrorEvent` 不再把新会话误判为音频恢复失败。恢复播放仍考虑路由覆盖状态。
  - **下载提交点**：VOD、虎牙和红果在 `.part` rename 成功后立即发布 done，再检查停止请求，避免停止恰好落在提交点时留下完成文件却显示暂停；pause 也不再把已完成任务改回 paused。VOD/虎牙失败重试在扩展名不变时复用旧目标路径，不再遗失既有 `.part`。
  - **弹幕 sidecar 与删除**：VOD 按任务串行写入最新弹幕 sidecar，每个写任务都复核 generation、删除和停止状态；删除等待在途 sidecar 写完并继续拒绝迟到写入。下载仍沿用 generation token、删除重入保护和 retry timer 清理。
  - **录制后处理**：RecorderEngine 新增 `isPostProcessing(taskId)`，正常停止和 finalize 重试均跟踪在途任务。页面删除前若仍在合并、改名或归档，保留任务行并提示处理中，不再让 `RecordingLibrary.deleteTake()` 因任务记录提前消失而失去活动目录保护。
  - **音乐音质复核**：共享音质胶囊把 `flac24bit` 视为可满足 lossless，实际服务档位高于请求档位时不再误标降级。匿名实测 Bilibili `fnval=16` 与 `4048` 的音频 id 集合一致，抽样未见 Dolby/FLAC 解锁证据，本轮保留 `audioStreams()` 的 `fnval=16`，不把登录态高音质推测当作修复。
  - **配置与主要文件**：无新增持久化配置、Slang key、依赖或主题 token；路由深度、播放意图、pause generation、adapter attempt、sidecar 写锁和 finalize 任务集合均为运行时状态。修改 `modules/iptv/pages/iptv_play_page.dart`、`modules/vod/pages/vod_video_page.dart`、`vod_season_page.dart`、`modules/huya/pages/huya_video_player_page.dart`、`controller/huya_video_playback.dart`、`modules/hongguo/pages/hongguo_player_page.dart`、`modules/vod/controller/vod_downloads.dart`、`modules/huya/controller/huya_downloads.dart`、`modules/hongguo/controller/hongguo_downloads.dart`、`modules/music/widgets/music_quality_pill.dart`、`modules/live/recorder/engine/recorder_engine.dart`、`recorder/pages/recorder_page.dart` 与本台账；`music_source_bilibili.dart`、`bilibili_vod_client.dart` 仅只读复核。
  - **验证**：下载聚焦回归 **38/38**、播放器/录制聚焦回归 **60/60** 通过；App `dart analyze lib`、`dart analyze test` 均 **No issues found**；`flutter test --no-pub` 全量 **1310/1310** 通过（03:26，退出码 0）。仅格式化本轮明确修改的 Dart 文件，仓外 media_core 无本轮修改。
  - **多平台与限制**：播放、下载和录制修复沿用 desen_ui 与浅色/深色/自定义主题，不按设备复制配置；路由恢复覆盖页面级弹窗和嵌套路由源码路径。未构建 APK/桌面产物、未截图或运行 UI，未做真实外挂音轨、慢缓冲期间覆盖/返回、停止与 rename 并发、sidecar 删除并发、录制 finalize、多窗口、TV、触控、大字体或读屏验收。自动测试不能替代这些验收；共享工作树其他并行改动保留。本轮已隔离提交为 `ec544124e`，推送因本地代理不可用及 GitHub 直连被重置而失败，本地提交完整保留。

- 2026-11-27：第七十七轮（路由恢复过期暂停与录制后处理重入防护）⇒
  - **路由恢复纠正暂停**：IPTV、VOD 单片/剧集、虎牙视频和红果播放页在 `resume/play` 返回后执行纠正性 `pause` 前，除既有 generation 外还要求覆盖深度确实增加。返回页面后用户立即切台/切集时，旧恢复 continuation 不再暂停新媒体；只有 resume 期间又推入覆盖路由且仍处于覆盖状态时才补暂停。
  - **录制后处理重入**：`RecorderEngine.start()` 在任务仍处于本进程 finalize 集合时直接返回 `busy`，避免停止后的旧归档尚未完成就重新开录，进而让缓存清理按新任务行误判旧成果的活动状态。
  - **未采纳候选**：同名并发下载争路径缺少稳定复现条件；Dart 单线程中从同步选取目标到写入 `_items` 没有让出点，现有磁盘检查与队列写入之间不会插入另一任务，因此本轮不引入额外路径锁。
  - **配置与主要文件**：无新增持久化配置、Slang key、依赖或主题 token；仅复用既有路由深度、generation 与 finalize 任务集合。修改 `modules/iptv/pages/iptv_play_page.dart`、`modules/vod/pages/vod_video_page.dart`、`vod_season_page.dart`、`modules/huya/pages/huya_video_player_page.dart`、`modules/hongguo/pages/hongguo_player_page.dart`、`modules/live/recorder/engine/recorder_engine.dart` 与本台账。
  - **验证**：App `dart analyze lib`、`dart analyze test` 均 **No issues found**；播放/录制聚焦回归 **17/17**、录制仓库 **11/11** 通过；`flutter test --no-pub` 全量 **1310/1310** 通过（04:51，退出码 0）。仅格式化本轮明确修改的六个 Dart 文件，仓外 media_core 无本轮修改。
  - **多平台与限制**：修复位于共享播放与录制运行时，不区分桌面、平板、手机、TV 或浅色/深色/自定义主题。未构建 APK/桌面产物、未截图或运行 UI，未做真实覆盖返回与切台并发、录制 finalize 期间重开、多窗口、TV、触控、大字体或读屏验收；自动测试不能替代这些运行时验收。

- 2026-11-27：第七十八轮（开放 API 歌词身份、在途请求与缓存清理竞态）⇒
  - **歌词身份与过期响应**：`MusicOpenApi` 的歌词缓存键改用既有 `musicTrackKey`（`sourceId:id`），不同平台的同名歌曲不再共用一份歌词。每次加载前清空旧文档，完成后仅在缓存键仍等于捕获键时提交；切歌、切偏移或刷新 revision 后，迟到的旧响应返回空文档，不能覆盖新状态或污染后续缓存。
  - **歌词缓存写入串行化**：`CachedLyricSource` 对 forget、clear 与网络回写共用进程内 Future 队列，每次读改写都在前一次提交完成后读取最新存储，避免多个平台包装器并发完成时丢失其他歌曲。clear 同步递增 generation，清空前发起的网络请求即使之后完成也不会把已删除歌词重新写回；清空操作排在已有写入之后，保证最终状态为空。
  - **音频缓存清理容错**：Windows 播放器仍占用某个缓存文件时，`MusicAudioCache.clear()` 捕获该文件的 `FileSystemException` 并继续删除其余文件，不再因首个占用文件中断整批清理。文件仍被占用时保留磁盘文件，但缓存账目仍按用户清理动作清空；没有引入自动重试或活动文件保护锁。
  - **回归覆盖**：新增开放 API 同 ID 跨平台歌词、慢旧请求不能覆盖新歌曲、清空期间在途歌词不复活、两首歌乱序完成均保留，以及音频缓存单文件占用不阻断其余清理五项测试。
  - **配置与主要文件**：无新增持久化配置、Slang key、依赖或主题 token；generation、歌词写入队列和缓存键均属运行时状态。修改 `modules/music/controller/playback/music_open_api.dart`、`modules/music/controller/sources/music_source_cache.dart`、`modules/music/controller/sources/music_audio_cache.dart`、`test/music/music_open_api_test.dart`、`music_browse_and_lyric_wrappers_test.dart`、`music_audio_cache_test.dart` 与本台账。
  - **验证**：本轮六个 Dart 文件完成单文件格式化；App `dart analyze lib`、`dart analyze test` 均 **No issues found**；聚焦回归 **37/37**、音乐模块全套 **243/243**、App 全量测试 **1315/1315（3 分 47 秒）** 通过。仓外 media_core 无本轮修改。
  - **多平台与限制**：修复位于音乐运行时，不区分桌面、平板、手机、TV 或浅色/深色/自定义主题。未构建 APK/桌面产物、未截图或运行 UI，未做真实跨平台同 ID 歌曲、快速切歌、清缓存同时播放、多窗口、TV、触控、大字体或读屏验收；自动测试不能替代这些运行时验收。

- 2026-11-27：第七十九轮（小窗排队交接、音乐引擎重建与下载归属）⇒
  - **小窗排队交接**：`FloatingVideoWindow.show()` 在同一帧插入前收到多次请求时，最新 handoff 覆盖旧 handoff，两个调用方共享同一次插入结果；被替换的旧请求收到带恢复位置的 `onClose`，重入 dismiss 也不会清空尚未返回的 completer。
  - **开放 API 命令与重配**：`/play`、`/pause` 分别调用显式 `playCurrent()`、`pause()`，不再用 toggle 表达暂停；新增 `MusicOpenApiPlayer` 命令接口，隔离播放器具体实现。开关、端口和 LAN 监听改为串行同步，配置变化会停止、重启或重绑当前端点，并保留一次延迟重试。
  - **音乐引擎重建**：Riverpod 3 在依赖变化时保留 Notifier 实例，原 `late final` 引擎字段会在模块切换重建时二次赋值崩溃。本轮把引擎与运行字段改为可变并按 build 代次重置，旧 state、媒体会话、EQ、桌面歌词和恢复回调均校验 generation；启动恢复音量、静音和倍速不再覆盖用户刚发出的新意图。
  - **缓存与下载归属**：窗口作用域的音频缓存 box 销毁时取消所有在途下载，取消令牌同时作为提交所有权，旧会话不能向新会话提交或删除文件。下载自动换源后，初次解析与过期重解析都使用实际音频来源及匹配歌曲读取歌词，避免音频与歌词来自不同平台。
  - **截图文件名**：共享播放器截图时间戳从秒精度提升到毫秒精度，避免连续截图在同一秒互相覆盖。
  - **回归覆盖**：新增同帧小窗 handoff 替换、开放 API play/pause 非 toggle、音频缓存 disarm 取消在途传输三项回归。
  - **配置与主要文件**：无新增持久化配置、Slang key、依赖或主题 token；generation、同步 Future 队列、下载取消令牌和解析来源归属均为运行时状态。修改 `shared/player/floating_video.dart`、`shared/player/player_screenshot.dart`、`modules/music/controller/music_source.dart`、`modules/music/controller/library/music_downloads.dart`、`modules/music/controller/playback/music_open_api.dart`、`music_playback.dart`、`modules/music/controller/sources/music_audio_cache.dart`、`test/shared/floating_video_test.dart`、`test/music/music_open_api_test.dart`、`music_audio_cache_test.dart` 与本台账。
  - **验证**：本轮 Dart 文件仅做单文件格式化；App `dart analyze lib test` 为 **No issues found**；聚焦回归 **31/31**、音乐加共享播放器回归 **248/248**、App 全量测试 **1318/1318（3 分 48 秒）** 通过。仓外 media_core 无本轮修改。
  - **多平台与限制**：修复位于共享播放与音乐运行时，不区分桌面、平板、手机、TV 或浅色/深色/自定义主题。未构建 APK/桌面产物、未截图或运行 UI，未做真实模块切换重建、开放 API 热重绑、自动换源下载歌词、缓存取消同时重开、多窗口、TV、触控、大字体或读屏验收；自动测试不能替代这些运行时验收。

- 2026-11-27：第八十二轮（LX 同步 WebSocket 生命周期与在途调用收口）⇒
  - **传输状态监听**：`MusicSyncClient` 从 `messages` 的 `onDone/onError` 改为订阅 `LiveWebSocketClient.states`，按 connecting、connected、reconnecting、disconnected 处理连接阶段；握手失败后传输会自行重连，因此 `connect()` 返回时额外校验 socket 身份与实际连接状态，不再把失败握手报告为已连接。
  - **在途调用释放**：主动断开、远端掉线进入重连以及重连耗尽时，立即用错误完成所有 pending RPC，调用方无需等待 30 秒超时；消息与状态订阅统一取消，旧 socket 的迟到状态事件不能关闭或覆盖新连接。
  - **回归覆盖**：新增拒绝握手不误报 connected、主动断开立即释放在途调用、远端掉线重连期间立即释放在途调用三项本地 HTTP/WebSocket 集成回归。
  - **配置与主要文件**：无新增持久化配置、Slang key、依赖或主题 token；socket 订阅、身份守卫与 pending 调用清理均属运行时状态。修改 `modules/music/controller/sync/music_sync_client.dart`、`test/music/music_sync_test.dart` 与本台账。
  - **验证**：两个修改文件单文件格式化无变化；音乐同步聚焦回归 **20/20** 通过；App `dart analyze lib test` 为 **No issues found**；`flutter test --no-pub` 全量 **1326/1326（4 分 34 秒）** 通过。仓外 media_core 无本轮修改。
  - **多平台与限制**：修复位于音乐同步运行时，不区分桌面、平板、手机、TV 或浅色/深色/自定义主题。未构建 APK/桌面产物、未截图或运行 UI，未做真实 LX 服务握手、长连接重连、同步中主动断开、多窗口、TV、触控、大字体或读屏验收；自动测试不能替代这些运行时验收。

- 2026-11-27：第八十三轮（LX 同步坏帧隔离与迟到消息守卫）⇒
  - **坏帧失败路径**：客户端解压或解析远端帧失败时不再让异常从 WebSocket 监听器逃逸，而是按服务端既有策略关闭当前会话、释放在途调用并报告 failed；非法 JSON、损坏的 `cg_` gzip/base64 都走同一路径。
  - **消息身份守卫**：消息监听器携带创建时的 socket 身份，处理帧前先确认它仍是当前连接；旧连接迟到的帧不会重置新连接的空闲计时、回答 RPC 或关闭新会话。
  - **回归覆盖**：新增本地服务发送非法 JSON 后同步会话进入 failed 且 `isConnected` 为 false 的集成回归，测试进程无未捕获监听异常。
  - **配置与主要文件**：无新增持久化配置、Slang key、依赖或主题 token；帧解析错误与 socket 身份均属运行时保护。修改 `modules/music/controller/sync/music_sync_client.dart`、`test/music/music_sync_test.dart` 与本台账。
  - **验证**：两个修改文件单文件格式化无变化；音乐同步聚焦回归 **21/21** 通过；App `dart analyze lib test` 为 **No issues found**；`flutter test --no-pub` 全量 **1327/1327（4 分 08 秒）** 通过。仓外 media_core 无本轮修改。
  - **多平台与限制**：修复位于音乐同步运行时，不区分桌面、平板、手机、TV 或浅色/深色/自定义主题。未构建 APK/桌面产物、未截图或运行 UI，未做真实 LX 服务坏帧注入、断网重连、多窗口、TV、触控、大字体或读屏验收；自动测试不能替代这些运行时验收。

- 2026-11-27：第八十四轮（LX 同步回调生命周期收口）⇒
  - **回调归属与失效**：`MusicSyncClient` 为每次调用记录生成的函数回调名及独立失效计时器；调用超时、发送失败、主动断开、远端掉线重连或最终关闭时，同步移除 pending 与回调表项，迟到或旧连接回调不再执行。重连清理覆盖已正常响应但按协议暂存的回调，不只清理尚未完成的调用。
  - **协议保守边界**：核对 LX Desktop 客户端与固定版本 `message2call@0.1.3` 后，没有“收到响应即可删除函数槽”的完成帧依据；正常响应后回调保留至该调用超时，避免误杀响应后仍可能到达的合法回调；若连接先失效则立即清理，保留时间有界。
  - **回归覆盖**：新增调用超时后迟到回调不执行、旧 socket 断开重连后其回调不能在新连接执行、已响应调用暂存的回调也随重连失效三项本地 HTTP/WebSocket 集成回归；均以客户端 barrier 确认回调帧已按序处理后再断言。
  - **配置与主要文件**：无新增持久化配置、Slang key、依赖或主题 token；回调归属与失效计时器均属运行时状态。修改 `modules/music/controller/sync/music_sync_client.dart`、`test/music/music_sync_test.dart` 与本台账。
  - **下载恢复边界**：复核 `MusicDownloadQueue.restore` 与重试路径后确认，恢复仅把未完成任务标为 paused，不保存也不接受重新解析闭包；App 侧没有可安全挂接 resolver 的公开 API。重启后若旧取流地址失效，恢复任务仍可能重试失败，需在外部 media_core 提供恢复解析扩展点后才能闭环，本轮未修改该包。
  - **验证**：两个修改文件单文件格式化无变化；音乐同步聚焦回归 **24/24** 通过；App `dart analyze lib test` 为 **No issues found**；App 全量测试 **1330/1330** 通过。仓外 media_core 已有并行改动，本轮未修改。
  - **多平台与限制**：修复位于音乐同步运行时，不区分桌面、平板、手机、TV 或浅色/深色/自定义主题。未构建 APK/桌面产物、未截图或运行 UI，未做真实 LX 服务回调、长连接重连、多窗口、TV、触控、大字体或读屏验收；自动测试不能替代这些运行时验收。

- 2026-11-27：第八十五轮（LX 同步异步写入确认收口）⇒
  - **协议依据**：核对 LX Desktop 列表与屏蔽规则的客户端 handler，`list_sync_set_list_data`、`dislike_sync_set_list_data` 都是先等待本地写入再返回的 async handler；客户端提前确认会让服务端在落盘完成前结束同步阶段。
  - **异步 RPC 生命周期**：`MusicSyncClient` 统一等待普通与 push handler 返回的 Future，工作完成后才发送结果或 null 确认；同步异常与异步异常均转换为 RPC error，避免未捕获 Future。所有确认与错误帧继续绑定发起请求时的 socket 身份，旧连接的迟到工作不会写入 replacement socket。
  - **双向写入边界**：列表与屏蔽规则覆盖写入直接返回写入 Future；远端 overwrite action 同样等待实际本地写入，不提前结束 push action。本轮未把仍无生产调用者的本地变更推送接入新流程，也未改变 recent/favourites/playlists 的既有顺序写入。
  - **回归覆盖**：新增普通 async handler 与 async push handler 都在 gate 完成后才确认、旧 socket 的迟到 async reply 不进入新 socket 两项本地 HTTP/WebSocket 集成回归；以 barrier 请求确保后续帧已按序处理后再断言。
  - **配置与主要文件**：无新增持久化配置、Slang key、依赖或主题 token；异步处理与 socket 身份均属运行时状态。修改 `modules/music/controller/sync/music_sync_client.dart`、`modules/music/controller/sync/music_sync.dart`、`test/music/music_sync_test.dart` 与本台账。
  - **验证**：三个修改文件仅做单文件格式化；音乐同步聚焦回归 **26/26** 通过；App `dart analyze lib test` 为 **No issues found**；App 全量测试 **1332/1332（4 分 16 秒）** 通过；`git diff --check` 通过。仓外 media_core 已有并行改动，本轮未修改。
  - **多平台与限制**：修复位于音乐同步运行时，不区分桌面、平板、手机、TV 或浅色/深色/自定义主题。未构建 APK/桌面产物、未截图或运行 UI，未做真实 LX 服务并发写入、落盘失败、长连接重连、多窗口、TV、触控、大字体或读屏验收；自动测试不能替代这些运行时验收。

- 2026-11-27：第八十六轮（LX 同步回调应答与 RSA 安全随机）⇒
  - **协议依据**：核对 `message2call@2.0.3` 的数组 wire 后确认，远端执行本地函数回调后必须收到 `CALLBACK_RESPONSE`；回调返回值、异步结果或异常都需要回帧，已释放回调则返回 `${name} is released`。本轮修复 PureLive 当前采用的 2.x wire，不把旧版 0.1.3 对象协议混入同一解析路径。
  - **回调应答**：`MusicSyncClient` 现在等待同步与异步回调完成并发送类型 3 结果帧；同步异常和 Future 异常转为回调 error，未知回调返回 released error。回调应答绑定原 socket 身份，旧连接的迟到结果不会写入 replacement socket。
  - **RSA 随机源**：首次授权生成 RSA 密钥时的 Fortuna 种子由时间戳线性同余改为 `Random.secure()` 的 32 字节系统安全随机数，避免同一时间窗内授权密钥可预测。
  - **回归覆盖**：新增回调结果应答、异步回调完成后才应答、异常与已释放回调错误应答、旧 socket 的迟到异步回调不进入新连接四项本地 HTTP/WebSocket 集成回归；wire 单测补充 `replyError` 帧断言。
  - **配置与主要文件**：无新增持久化配置、Slang key、依赖或主题 token；回调结果与 socket 身份均属运行时状态。修改 `modules/music/controller/sync/music_sync_client.dart`、`music_sync_codec.dart`、`music_sync_wire.dart`、`test/music/music_sync_test.dart` 与本台账。
  - **验证**：四个修改文件仅做单文件格式化；音乐同步聚焦回归 **30/30** 通过；App `dart analyze lib test` 为 **No issues found**；App 全量测试 **1336/1336（4 分 25 秒）** 通过；`git diff --check` 通过。仓外 media_core 无本轮修改。
  - **多平台与限制**：修复位于音乐同步运行时，不区分桌面、平板、手机、TV 或浅色/深色/自定义主题。未构建 APK/桌面产物、未截图或运行 UI，未做真实 LX 服务回调、授权失败、长连接重连、多窗口、TV、触控、大字体或读屏验收；本地 LX Desktop checkout 锁定的 0.1.3 与当前 2.x wire 不同，真实跨版本互通仍需以目标服务版本抓包联调，自动测试不能替代这些运行时验收。

- 2026-11-27：第八十七轮（LX 同步音质保真、畸形列表容错与服务端异步确认）⇒
  - **音质往返**：`musicSyncTrackFromInfo` 现在读回 `meta.qualitys`，已知 id 映射为共享 `MusicQuality` 常量，未知 id 保留为通用档位；同步后的 recent、favourites 与歌单歌曲不再丢失音质信息，音质徽标、列表说明和 lx 取流梯度可继续读取原有数据。
  - **畸形列表容错**：`musicSyncApplyListData` 对 `userList` 采用与 `defaultList`、`loveList` 一致的类型检查，远端返回对象、字符串或数字时按空歌单处理，不再因单个畸形字段抛 `TypeError` 中断整个列表同步。
  - **服务端异步确认**：`MusicSyncServerSocket` 的 push handler 改为可返回 Future，列表与屏蔽覆盖动作等待实际写入及广播完成后再回包；同步异常和异步异常转为 RPC error，避免服务端在落盘前误报成功。
  - **回归覆盖**：新增已知与未知音质 id 往返、三类畸形列表字段容错、异步 push 在 gate 完成后才确认且后续快请求先返回、异步 push 失败返回 RPC error 四项回归；后两项使用本地 HTTP/WebSocket，不依赖延时猜测。
  - **配置与主要文件**：无新增持久化配置、Slang key、依赖或主题 token。修改 `modules/music/controller/sync/music_sync_data.dart`、`music_sync_server.dart`、`test/music/music_sync_test.dart`、`music_sync_server_test.dart` 与本台账。
  - **验证**：四个 Dart 文件仅做单文件格式化；音乐同步聚焦回归 **47/47** 通过；App `dart analyze lib test` 为 **No issues found**；App 全量测试 **1340/1340（4 分 22 秒）** 通过；`git diff --check` 通过。仓外 media_core 无本轮修改。
  - **多平台与限制**：修复位于音乐同步运行时，不区分桌面、平板、手机、TV 或浅色/深色/自定义主题。未构建 APK/桌面产物、未截图或运行 UI，未做真实 LX 服务音质同步、畸形 payload、落盘失败、多客户端广播、多窗口、TV、触控、大字体或读屏验收；下载恢复仍受外部 `media_core_audio` 缺少 resolver 重绑 API 限制，本轮未修改该包。

- 2026-11-27：第八十八轮（Bilibili 搜索入口、追番分页、UP 主页信息与详情操作区）⇒
  - **搜索用户入口**：用户搜索结果接入既有 `/vod/u/:mid` 路由，不再只展示不可进入的文本行；空或非法 mid 不发起跳转。
  - **追番真实分页**：`vodFollowingSeasonsProvider` 替换为按番剧/影视类型独立的 `vodFollowingProvider`，个人页在首次进入、切换类型和刷新时驱动首屏，滚动继续加载下一页。请求携带正确 `vmid`、`type`、`ps`、`pn`，按季去重、识别无新增页并终止；账号变化、重复刷新及迟到响应均有代次守卫，游客直接显示空状态。
  - **UP 主页信息与关注**：UP 页复用既有 `vodUploaderCardProvider`，优先展示平台返回的昵称、头像、粉丝数、签名和投稿数，视频列表数据作为回退；可写账号显示关注/已关注按钮，失败沿用本地化提示。搜索入口与主页详情形成闭环。
  - **详情操作区响应式**：点赞、投币、收藏、稍后再看和分享保持胶囊组；容器宽度达到 720px 时下载按钮固定在同行最右，窄容器时下载按钮换到独立行并右对齐，移除 `Wrap` 内 `Spacer` 的不确定布局。
  - **配置与主要文件**：无新增持久化配置、Slang key、依赖或主题 token；追番分页、请求代次与页面标签均为运行时状态。修改 `modules/vod/controller/vod_social.dart`、`modules/vod/pages/vod_personal_page.dart`、`vod_search_page.dart`、`vod_uploader_page.dart`、`vod_video_page.dart`、`modules/vod/widgets/vod_widgets.dart`、`test/vod/vod_dynamics_test.dart` 与本台账；共享工作树其他并行改动保留，未整文件覆盖或回退。
  - **验证**：`dart analyze lib` 为 **No issues found**；`flutter test test/vod` **78/78** 通过；本轮精确路径 `git diff --check` 无空白错误。测试覆盖游客追番、首屏参数、第二页追加去重、分页终止与影视类型；未重跑 App 全量测试。
  - **多平台与限制**：沿用现有 desen_ui、主题和响应式分支，详情操作区覆盖 720px 内容宽阈值，不复制 TV 四列布局，也未改写播放器。未构建 APK/桌面产物、未截图或运行 UI，未做真实搜索跳转、账号切换并发、追番长列表、关注写入、窄屏/大字体/TV/触控/读屏验收；自动测试不能替代这些运行时验收。DASH 音视频轨下载仍作为独立后续任务，本轮未实现。

- 2026-11-27：第八十九轮（Bilibili 分页重试、账号代次与社交写入互斥）⇒
  - **搜索与 UP 分页**：搜索和 UP 投稿控制器监听 VOD 客户端身份变化并递增请求代次，旧账号迟到响应不再写入新状态。搜索失败后的重试保留已加载列表并重试失败页；UP 页新增独立 `retry()`，第二页失败不再退回第一页。UP 分页遇到空页或完全重复页立即终止，避免平台仍声明 `hasMore` 时无限加载。
  - **社交写入互斥**：点赞和关注在请求进行中忽略重复触发，杜绝快速连点产生乱序写请求；失败仍回滚并抛出本地化提示。账号切换同时递增代次，旧写入的失败回滚不会覆盖新账号状态。
  - **UP 头部窄屏降级**：内容宽小于 420px 时，头像与资料保持一行，关注按钮换到独立一行并右对齐；较宽容器维持原有横向布局。复用既有 desen_ui 头像、徽标、按钮与主题 token，不新增配置或依赖。
  - **配置与主要文件**：无新增持久化配置、Slang key、依赖或主题 token；请求代次、写入互斥和分页终止均为运行时状态。修改 `modules/vod/controller/vod_controller.dart`、`modules/vod/controller/vod_social.dart`、`modules/vod/pages/vod_uploader_page.dart`、`test/vod/vod_search_and_pgc_test.dart`、`vod_signed_walks_test.dart`、`vod_social_test.dart` 与本台账；共享工作树其他并行改动保留。
  - **验证**：六个 Dart 文件仅做单文件格式化；App `dart analyze lib` 为 **No issues found**；`flutter test test/vod` **85/85** 通过。新增回归覆盖搜索失败页重试、搜索与 UP 账号切换迟到响应、UP 重复页终止、UP 失败页重试，以及点赞/关注在途重复触发。
  - **多平台与限制**：沿用现有 desen_ui 和浅色/深色/自定义主题；UP 头部按 420px 内容宽降级，桌面和平板保持原布局。未构建 APK/桌面产物、未截图或运行 UI，未做真实账号切换、慢网连续点击、窄屏/大字体/TV/触控/读屏验收；自动测试不能替代这些运行时验收。Bilibili 原生收藏、投币、评论写入和 DASH 轨下载仍不在本轮范围。

- 2026-11-27：第九十轮（Bilibili 评论账号隔离、失败页重试与下载主动停止）⇒
  - **评论账号隔离**：评论控制器监听 VOD 客户端身份变化并递增账号代次；切换账号时清空按视频缓存的评论，旧账号迟到的成功或失败响应均不能写回新状态。每个视频持有独立请求代次，不同视频的并发读取互不取消。
  - **评论分页与排序**：新增独立 `retry()` 重试当前失败页并保留此前评论，失败不再把 `hasMore` 置为 false；手动刷新仍从第一页开始。评论请求进行中禁用最热/最新切换，避免点击被静默忽略。
  - **下载主动停止**：暂停或删除正在运行的任务时，连接关闭异常不再发布为失败，也不调度自动重试；最终状态统一由停止意图转为 paused 或删除记录。排队任务移除无效的“恢复”按钮，仅暂停任务显示该操作。
  - **配置与主要文件**：无新增持久化配置、Slang key、依赖或主题 token；评论账号/请求代次和下载停止意图均为运行时状态。修改 `modules/vod/controller/vod_social.dart`、`modules/vod/controller/vod_downloads.dart`、`modules/vod/pages/vod_video_page.dart`、`modules/vod/pages/vod_downloads_page.dart`、`test/vod/vod_social_test.dart` 与本台账；下载页其他并行改动未纳入本轮。
  - **验证**：五个 Dart 文件仅做单文件格式化；App `dart analyze lib` 为 **No issues found**；`flutter test --no-pub test/vod` **88/88** 通过；本轮精确路径 `git diff --check` 无空白错误。新增评论失败页重试、第二页失败保留第一页、跨视频并发读取、账号切换迟到响应四项回归。
  - **多平台与限制**：修复位于 VOD 运行时和现有下载操作行，不区分桌面、平板、手机、TV 或浅色/深色/自定义主题。未构建 APK/桌面产物、未截图或运行 UI，未做真实账号切换、慢网暂停/删除、排队任务操作、大字体/TV/触控/读屏验收；自动测试不能替代这些运行时验收。Bilibili 原生收藏、投币、评论写入和 DASH 轨下载仍不在本轮范围。

- 2026-11-27：第九十一轮（Bilibili 本地收藏可靠性、点赞数字与统计胶囊适配）⇒
  - **收藏写入可靠性**：本地收藏由乐观更新改为串行写入队列，快速连续点击按调用顺序持久化，写失败回滚到操作前状态并抛出错误；视频详情页与个人页不再把失败提示为成功。批量删除合并为一次最终快照写入，减少磁盘写入并避免中间状态。
  - **点赞数字即时一致**：详情页记录首次读取的点赞基线，点赞或取消点赞后按当前状态与基线差值更新展示数字；请求失败回滚时数字同步恢复，初始读取完成前不开放点赞，避免把未知状态当成未点赞。
  - **大字号统计胶囊**：`VodStatPill` 取消固定 32px 高度，改为最小高度 32px 加纵向留白；默认字号保持原观感，系统大字号或自定义字体放大时胶囊随内容增高。
  - **配置与主要文件**：新增 `vod.saveFailed` 中英文 Slang key；无新增持久化配置、依赖或主题 token，收藏队列和点赞基线均为运行时状态。修改 `modules/vod/controller/vod_library.dart`、`modules/vod/pages/vod_video_page.dart`、`modules/vod/pages/vod_personal_page.dart`、`modules/vod/widgets/vod_widgets.dart`、`test/vod/vod_library_history_test.dart`、VOD 中英文文案、生成翻译文件与本台账；个人页既有 `PageLayoutScope` 并行改动未纳入本轮。
  - **验证**：五个 Dart 文件仅做单文件格式化并重新生成 Slang；App `dart analyze lib` 为 **No issues found**；`flutter test --no-pub test/vod` **91/91** 通过。新增收藏写失败回滚、快速连续切换顺序、批量删除单次写入三项回归。
  - **多平台与限制**：收藏与点赞逻辑不区分平台或主题；统计胶囊沿用现有 desen_ui token，默认尺寸不变并允许大字号自然增高。未构建 APK/桌面产物、未截图或运行 UI，未做真实存储失败、慢网点赞、大字体/TV/触控/读屏验收；自动测试不能替代这些运行时验收。Bilibili 原生收藏、投币、评论写入和 DASH 轨下载仍不在本轮范围。

- 2026-11-27：第九十二轮（Bilibili 失败页重试、搜索状态恢复、下载暂停与历史写入竞态）⇒
  - **搜索失败页重试**：新搜索请求开始时固定当前页码，首页失败不再沿用旧查询的下一页；重试始终请求失败页并保留已加载结果。
  - **影视目录重试**：新增独立 `retry()` 重试失败 cursor，失败不再永久关闭 `hasMore`；目录错误按钮从整目录刷新改为失败页重试，已加载剧集保留。
  - **搜索页状态恢复**：重新进入页面时恢复上次结果类型、排序和时长条件；同一页面实例的路由查询词变化会更新输入框并在帧后重新搜索。
  - **社交与下载停止**：旧关注读取失败不再清除读取期间产生的乐观关注状态；运行中任务暂停立即发布并持久化 paused，暂停全部会取消尚未执行的自动重试定时器。
  - **历史清空可靠性**：历史保存、单条删除和清空串行执行；清空扫描存储中的全部进度键并取消待刷新，不再遗漏页面防抖刷新期间刚写入的记录。
  - **配置与主要文件**：无新增持久化配置、Slang key、依赖或主题 token。修改 `modules/vod/controller/vod_controller.dart`、`vod_pgc.dart`、`vod_social.dart`、`vod_downloads.dart`、`vod_library.dart`、`modules/vod/pages/vod_search_page.dart`、`vod_pgc_page.dart`、`test/vod/vod_search_and_pgc_test.dart`、`vod_social_test.dart`、`vod_downloads_test.dart`、`vod_library_history_test.dart` 与本台账；两个页面既有 `PageLayoutScope` 并行改动未纳入本轮。
  - **验证**：本轮 Dart 文件仅做单文件格式化；App `dart analyze lib` 为 **No issues found**；`flutter test --no-pub test/vod` **97/97** 通过。新增回归覆盖替换搜索首页失败、影视失败 cursor、搜索页恢复所需状态、旧关注读取失败、运行中暂停落库、暂停全部取消重试和立即清空新历史。
  - **多平台与限制**：修复位于 VOD 控制器和现有页面状态，不区分桌面、平板、手机、TV 或浅色/深色/自定义主题。未构建 APK/桌面产物、未截图或运行 UI，未做真实搜索深链、慢网暂停、进程中断恢复、大字号/TV/触控/读屏验收；自动测试不能替代这些运行时验收。DASH 音视频轨下载仍不在本轮范围。

- 2026-11-27：第九十三轮（Bilibili 设置搜索、下载续传竞态、DASH 下载边界与账号状态隔离）⇒
  - **设置搜索补全**：VOD 播放页已有的“接口类型”和“App 扫码登录”加入设置搜索目录，可按接口、扫码、账号等关键词直达对应页面。
  - **下载暂停续传**：单个恢复和全部恢复会先等待旧 worker 释放停止信号，再重新入队，避免刚暂停就恢复时第二次下载被旧停止信号吞掉；worker 结束仅清理自己对应的句柄。
  - **DASH 下载边界**：站点回退为仅含视频 essence 的 `m4s` 地址时明确失败，不再把无声视频保存为完成任务；完整音视频轨下载仍留待后续实现。
  - **账号状态隔离**：B 站账号切换会推进动态列表请求代次，旧账号迟到的响应不能写入新账号界面。
  - **会话写入一致性**：App 扫码登录的 access token、device id 和 UID 通过同一偏好事务写入，避免崩溃或部分写入形成半套会话。
  - **下载连接清理**：HttpClient 清理不再依赖任务代次仍为当前值，弹幕 sidecar 写入未完成时清理已完成任务也不会漏关连接。
  - **配置与主要文件**：无新增持久化配置、Slang key、依赖或主题 token。修改 `modules/vod/controller/vod_app_login.dart`、`vod_downloads.dart`、`vod_social.dart`、`features/settings/surface/settings_search.dart`、`test/vod/vod_downloads_test.dart`、`vod_social_test.dart`、`test/features/settings/settings_search_test.dart` 与本台账；设置搜索文件中的多词搜索、弹幕显示方式及 IPTV 目录并行改动未纳入本轮。
  - **验证**：本轮 Dart 文件仅做单文件格式化；App `dart analyze lib test` 为 **No issues found**；`flutter test --no-pub test/vod test/features/settings/settings_search_test.dart` **111/111** 通过。新增回归覆盖暂停后立即恢复、DASH 单 essence 拒绝落盘、账号切换动态隔离，以及接口类型和 App 扫码登录搜索命中。
  - **多平台与限制**：修复位于 VOD 控制器、登录会话和设置搜索层，不区分桌面、平板、手机、TV 或浅色/深色/自定义主题。未构建 APK/桌面产物、未截图或运行 UI，未做真实慢网恢复、进程中断、大字号/TV/触控/读屏验收；自动测试不能替代这些运行时验收。DASH 音视频轨下载仍不在本轮范围。

- 2026-11-27：第九十四轮（Bilibili 登录轮询、个人页状态隔离、TV 方向键与进度条无障碍）⇒
  - **扫码登录轮询**：二维码登录的轮询增加在途保护，慢请求不会与下一次定时轮询重叠；重新发起登录时推进请求代次，旧二维码或旧轮询的迟到响应不能覆盖新尝试。
  - **个人页账号状态**：账号读取中显示骨架，读取失败显示可重试错误，不再把加载或失败误报为未登录；稍后再看、历史、收藏等个人页签切换时清除共享的页内筛选，避免筛选条件跨页签泄漏。
  - **TV 方向键**：剧集播放页在 TV 上把方向键交还焦点遍历；控制栏隐藏时方向键仅负责唤醒控制栏。桌面键盘继续保留左右seek、上下音量、逗号/句号倍率与统计信息快捷键。
  - **进度条键盘与读屏**：自定义 Bilibili 进度条可聚焦，左右方向键每次 seek 5 秒，Home/End 跳到首尾，并暴露焦点环与读屏增减语义；鼠标、触控和拖动逻辑保持不变。
  - **下载生命周期**：下载失败后的自动重试调度先检查 provider 是否仍挂载，避免已释放容器中的迟到失败路径读取无效 `Ref`。
  - **配置与主要文件**：无新增持久化配置、Slang key、依赖或主题 token。修改 `modules/vod/widgets/vod_app_login_dialog.dart`、`modules/vod/pages/vod_personal_page.dart`、`vod_season_page.dart`、`modules/vod/widgets/vod_player_chrome.dart`、`modules/vod/controller/vod_downloads.dart`、`test/vod/vod_seek_bar_test.dart` 与本台账；个人页和剧集页既有 `PageLayoutScope` 并行改动未纳入本轮。
  - **验证**：本轮六个 Dart 文件仅做单文件格式化检查，结果为 0 个变更；App `dart analyze lib test` 为 **No issues found**；`flutter test --no-pub test/vod` **101/101** 通过。新增回归覆盖进度条聚焦、方向键、Home/End seek；下载测试覆盖 provider 释放后的迟到失败路径。
  - **多平台与限制**：修复位于 VOD 页面、登录弹窗、播放器控件和下载控制器，不区分桌面、平板、手机、TV 或浅色/深色/自定义主题。未构建 APK/桌面产物、未截图或运行 UI，未做真实扫码慢网、账号读取失败、TV 遥控器、触控、大字号和读屏验收；自动测试不能替代这些运行时验收。DASH 音视频轨下载仍不在本轮范围。

- 2026-11-27：第九十五轮（Bilibili 分P/剧集完成状态、播放面板与账号切换）⇒
  - **完成状态语义**：普通视频只有当前分P是最后一个分P且触发播放结束事件才标记整稿完成；非末P结束写入下一P的零秒续播点，不再因接近片尾或打开最后一集而提前完成。剧集同样只有最后一集播放结束才标记整季完成，切集、周期保存和页面释放不会覆盖该完成标记。
  - **分P跳过点隔离**：片头、片尾按 `bvid + cid` 独立保存，读取优先使用当前分P记录并回退旧版整稿记录；切换分P时重新加载对应跳过点。
  - **控制面板生命周期**：剧集页清晰度、倍率和选集面板打开时取消闲置隐藏，关闭后重新计时；已有计时器不能在面板打开后把面板一起隐藏。
  - **账号状态隔离**：动态页的账号读取失败与未登录分离，提供失败提示和重试；推荐、热门浏览源随 VOD 客户端变化重置，旧账号迟到的响应不能写入新账号。
  - **配置与主要文件**：无新增 Slang key、依赖或主题 token；跳过点偏好键由整稿键扩展为分P键，并保留旧键读取。修改 `modules/vod/controller/vod_controller.dart`、`vod_library.dart`、`modules/vod/pages/vod_page.dart`、`vod_season_page.dart`、`vod_video_page.dart`、`test/vod/vod_library_history_test.dart`、`vod_signed_walks_test.dart` 与本台账；三个页面既有 `PageLayoutScope` 并行改动未纳入本轮。
  - **验证**：本轮 Dart 文件仅做单文件格式化；App `dart analyze lib test` 为 **No issues found**；`flutter test --no-pub test/vod` **104/104** 通过。最终全量重跑在并行负载下于 `music_open_api_test.dart` 的 3 例歌词测试超时（其余 1364 例通过），该音乐文件单独重跑 **9/9** 通过。新增回归覆盖分P跳过点隔离与旧记录回退、零秒续播点、最后一集不等于已完成、账号切换浏览源与迟到响应隔离。
  - **多平台与限制**：修复位于 VOD 状态与播放页逻辑，不区分桌面、平板、手机、TV 或浅色/深色/自定义主题。未构建 APK/桌面产物、未截图或运行 UI，未做真实多P播放结束、剧集切集、账号慢请求、TV 遥控器和读屏验收；自动测试不能替代这些运行时验收。DASH 音视频轨下载仍不在本轮范围。

- 2026-11-28：第九十六轮（Bilibili 分区/影视账号重载、PGC 迟到响应与下载重试设置）⇒
  - **页面账号重载**：已打开的分区页和影视页监听 VOD 客户端变化，自动重新请求当前分区或当前影视分类；页面只观看 feed 状态，不直接承担请求代次管理。
  - **PGC 账号隔离**：影视控制器随账号变化清空全部目录缓存并推进请求代次，旧账号的成功或失败响应不能覆盖新账号目录。
  - **下载重试设置**：关闭自动重试会取消全部等待中的重试计时器；调整重试间隔会按新值重新排程；计时器触发时再次校验当前重试次数上限。
  - **参考结论**：核对 newBV 的 `PlayRelated` 与 PGC 详情链路后确认影视详情不产生相关视频列表，空列表会回退下一集/结束行为；PureLive 现有下一集语义已一致，未新增猜测接口或把 PGC `aid` 当作 `bvid` 请求。
  - **配置与主要文件**：无新增持久化配置、Slang key、依赖或主题 token。修改 `modules/vod/controller/vod_pgc.dart`、`vod_downloads.dart`、`modules/vod/pages/vod_regions_page.dart`、`vod_pgc_page.dart`、`test/vod/vod_search_and_pgc_test.dart`、`vod_downloads_test.dart`、新增 `test/vod/vod_account_reload_test.dart` 与本台账；两个页面既有 `PageLayoutScope` 并行改动未纳入本轮。
  - **验证**：本轮 Dart 文件仅做单文件格式化；App `dart analyze lib test` 为 **No issues found**；`flutter test --no-pub test/vod` **109/109** 通过。新增回归覆盖分区/影视页面账号切换重载、PGC 旧账号迟到成功隔离、关闭重试取消等待、缩短间隔后按新值重试。
  - **多平台与限制**：修复位于 VOD 页面监听、控制器状态和下载计时器，不区分桌面、平板、手机、TV 或浅色/深色/自定义主题。未构建 APK/桌面产物、未截图或运行 UI，未做真实账号切换慢网、电视遥控器、触控、大字号和读屏验收；自动测试不能替代这些运行时验收。DASH 音视频轨下载仍不在本轮范围。

- 2026-11-28：第九十七轮（Bilibili App 解析回退、分享身份、小窗完成状态、下载并发与记录上限）⇒
  - **App 解析回退**：UGC/PGC 在 App 返回成功但没有可播放视频时抛 `VodFailure`，让既有页面回退到 Web；FLAC、Dolby 只接受 HTTP 地址，无效高级音轨不再伪装成有声结果或阻止静音视频播放。
  - **影视身份与空态**：PGC 搜索保留 `episode_id`，预览优先使用该集；详情没有集数时返回空而不是抛异常；`nav` 只有明确的 `-101` 才视为游客，风控、无效 JSON 和异常数据继续作为失败处理。
  - **分享与小窗完成状态**：普通视频分享保留当前分P，影视分享指向当前剧集；共享小窗关闭时回传其最终 position/duration，并在距结尾 5 秒内传递完成状态，VOD 历史与追剧据此保存，替换尚未显示的小窗不会误报完成。
  - **下载并发释放**：删除运行中任务后，无论清理成功或失败都会补启动下一项；提高并发上限时扣除已在运行的任务数，避免超额启动。
  - **记录持久化裁剪**：历史与追剧写入后从 `StoragePrefs.snapshot()` 读取权威集合再删除最旧记录，不再依赖可能滞后 800ms 的内存 state；并发突发写入仍保留各自上限。
  - **配置与主要文件**：无新增持久化配置、Slang key、依赖或主题 token；共享小窗 callback 扩展可选 `duration`/`completed`。修改 `packages/live_vod/lib/src/bilibili_app_client.dart`、`bilibili_vod_client.dart`、`test/bilibili_app_client_test.dart`（新增）、`test/bilibili_vod_client_test.dart`，App 的 `modules/vod/controller/vod_library.dart`、`vod_downloads.dart`、`modules/vod/pages/vod_video_page.dart`、`vod_season_page.dart`、`modules/vod/widgets/vod_preview.dart`、`lib/shared/player/floating_video.dart`、五个既有小窗消费者、`test/vod/vod_library_history_test.dart`、`vod_downloads_test.dart`、`test/shared/floating_video_test.dart` 与本台账；并行布局、PiP 与其他模块改动未纳入本轮。
  - **验证**：本轮 Dart 文件仅做单文件格式化；App `dart analyze lib test` 为 **No issues found**；`flutter test --no-pub test/vod test/shared/floating_video_test.dart` **118/118** 通过；`packages/live_vod` 的 `dart analyze lib test` 为 **No issues found**，`dart test` **73/73** 通过。新增回归覆盖 App 空 ladder、无效高级音轨、游客错误码、PGC 集数身份、并发记录裁剪、删除任务释放 lane、动态并发上限和小窗完成阈值。
  - **多平台与限制**：解析、队列与持久化修复不区分平台或主题；共享小窗关闭逻辑统一服务桌面、平板、手机和 TV 宿主。未构建 APK/桌面产物、未截图或运行 UI，未做真实 App/Web 回退、扫码风控、分享打开、小窗真实进度、TV 遥控器、触控和读屏验收；自动测试不能替代这些运行时验收。账号登录竞态、newBV 试看流与 DASH 音视频轨下载留待后续独立任务。

- 2026-11-28：第九十八轮（Bilibili 窄屏操作、预览一致性与筛选分页收口）⇒
  - **播放与选集**：影视播放页在切源期间禁用播放、静音、窗口全屏和系统全屏，绘制仍保留当前 handle；选集按实际容器宽判断，窄侧栏和手机把上一组、下一组与数字跳转移到第二行右对齐，不再丢失顺序浏览能力。首页、动态、个人页、搜索页、影视页及骨架的页边距统一读取 `PageLayoutScope`。
  - **详情与卡片预览**：「显示详情」只控制 UP 主、数据和简介，不再连带隐藏评论；卡片预览按真实 16:9 视频卡与影视海报比例约束高度，并按文字缩放调整信息区，小舞台仍整体等比缩小。
  - **悬停预览与搜索**：UGC/PGC 共用最低清晰度选轨，只有同清晰度才优先 AVC，避免高分辨率 AVC 压过低清晰度 HEVC；窄屏搜索筛选并入现有 `VodFeedToolbar` 页头动作，与刷新同组发布，不再挤压搜索框或被另一组动作覆盖。
  - **个人与下载**：收藏接入页内搜索并区分「无收藏」和「无匹配」空态；下载详情跟随指针点选或键盘聚焦的记录，筛选后无选中项时不再静默回退首条；空态重置同时清除页内搜索、页头筛选、状态和可播放条件。
  - **筛选分页**：`PagedCardGrid` 新增可选 `itemFilter`，先按原始累计数据切页再过滤当前显示页；推荐和热门直接传入原始列表，整个原始页无匹配时仍可按真实数据增长加载下一页，不再中断。
  - **配置与主要文件**：无新增持久化配置、Slang key、依赖或主题 token；下载选中项为页面临时状态，筛选回调不改变数据层。修改 `modules/vod/pages/vod_season_page.dart`、`vod_video_page.dart`、`vod_card_preview_page.dart`、`vod_page.dart`、`vod_personal_page.dart`、`vod_search_page.dart`、`vod_downloads_page.dart`、`modules/vod/widgets/vod_preview.dart`、`shared/grids/paged_card_grid.dart` 与本台账；同文件其他并行改动保留且不纳入本轮结论。
  - **验证**：九个 Dart 文件仅做单文件格式化；App `dart analyze lib` 为 **No issues found**；`flutter test test/shared/paged_card_grid_test.dart` **6/6** 通过；`git diff --check` 无空白错误，仅工作树既有 CRLF 替换提示。未新增自动测试，既有分页测试未直接覆盖新的过滤回调。
  - **多平台与限制**：沿用现有 desen_ui、主题和 `PageLayoutScope`，选集按容器宽适配桌面窄侧栏、平板和手机；卡片预览允许系统大字号。未构建 APK/桌面产物、未截图或运行 UI，未做真实主题、大字号、TV、键盘、触控和读屏验收；自动测试不能替代这些运行时验收。追番远程列表过滤、评论回复列表入口和共享下载栏的页面宽判断仍待后续独立处理。

- 2026-11-28：第九十九轮（Bilibili 窄屏空态、远程筛选分页、大字号卡片与下载布局）⇒
  - **个人与追番**：历史筛选无匹配时显示明确空态；稍后再看和追番区分「列表为空」与「筛选无匹配」；追番接入页内搜索，并改为先按原始累计数据切页再过滤当前显示页。追加页失败后的重试保留已加载剧集，首屏失败仍走首次打开流程；紧凑批量管理栏改为两行，宽屏动作组允许换行。
  - **评论与下载**：评论排序在窄容器移到第二行，日期、点赞和回复数改为可换行元数据且图标与数字保持成组；共享下载头部按实际容器宽判断紧凑形态，VOD 状态 tabs 与「仅可播放」在内容宽不足时改为两行。
  - **独立搜索与信息流**：独立 `/vod/search` 路由发布 `PageLayoutScope`，窄屏筛选和刷新直接绘制在页面内；`VodFeedToolbar` 外层改为最小 44 高，大字号 tabs 可自然增高。影视目录和分区同样使用 `PagedCardGrid.itemFilter`，不再预过滤全部远程累计数据。
  - **UP 与卡片**：UP 资料区、投稿标题和网格统一读取页面 scope 边距；加载骨架复用真实 `PagedCardGrid` 的 grid/list、间距和信息区几何。季节卡信息区从固定 76 高改为最小 76 高，大字号可增长；卡片预览取消整体等比缩小，窄舞台按自然尺寸纵向滚动，宽舞台保留并排。
  - **配置与主要文件**：无新增持久化配置、Slang key、依赖或主题 token；筛选、页面临时选择和布局状态不改变数据层。修改 `modules/vod/controller/vod_social.dart`、`modules/vod/pages/vod_personal_page.dart`、`vod_video_page.dart`、`vod_downloads_page.dart`、`vod_search_page.dart`、`vod_pgc_page.dart`、`vod_regions_page.dart`、`vod_uploader_page.dart`、`vod_card_preview_page.dart`、`modules/vod/widgets/vod_toolbar.dart`、`vod_widgets.dart`、`shared/widgets/download_workspace.dart`、`app/routing/router/app_router.dart`、`test/vod/vod_dynamics_test.dart` 与本台账；同文件其他并行改动保留且不纳入本轮结论。
  - **验证**：十四个 Dart 文件仅做单文件格式化；App `dart analyze lib test` 为 **No issues found**；`paged_card_grid_test.dart` **18/18**、`vod_social_test.dart` **12/12**、`vod_dynamics_test.dart` **5/5** 通过；`git diff --check` 本轮路径无空白错误，仅工作树既有 CRLF 替换提示。新增回归覆盖追番第二页失败后重试并保留第一页。
  - **多平台与限制**：沿用现有 desen_ui、主题 token 和页面/容器宽度分支，覆盖桌面窄窗、平板、手机和大字号信息区；共享下载头部同样按实际容器适配其四个既有消费者。未构建 APK/桌面产物、未截图或运行 UI，未做真实浅色/深色/自定义主题、大字号、TV、键盘、触控和读屏验收；自动测试不能替代这些运行时验收。评论回复列表入口和 DASH 音视频轨下载仍留待后续独立任务。

- 2026-11-28：第一百轮（Bilibili 共享区块、筛选反馈、大字号选集与窄屏播放器动作）⇒
  - **共享区块与反馈**：`SectionHeader` 的标题、数量和提示在窄宽或大字号下自然换行，右侧动作保持行末；卡片刷新失败提示在实际容器宽小于 520 时把重试、关闭移到文案下方，按钮组自身也可换行。
  - **个人与动态筛选**：动态页接入现有页内搜索，按作者、正文和 bvid 过滤，无匹配显示明确空态且保留远程加载更多；稍后再看、收藏、追番统一显示筛选反馈条，收藏恢复先按原始累计数据分页再过滤当前页，不再破坏页码和远端增长语义。
  - **搜索与影视**：搜索历史标题、清空和词条分行，长词条限宽并单行省略，保留独立删除；影视详情骨架在极窄屏改用有界宽度和 `Wrap`，移除沉浸式顶部按钮簇重复的选集锚点 `GlobalKey`。
  - **播放器与卡片语义**：分P列表行高随系统文字缩放增长，自动定位、容器高度和 `itemExtent` 共用同一行高，当前分P播报选中状态；沉浸式播放器在实际容器宽小于 520 时顶栏只保留更多，截图、投屏、PiP 和小窗收入现有更多面板。视频行时间戳可收缩省略，只读统计胶囊不再冒充禁用按钮，可交互统计正确播报选中状态。
  - **排除的误报**：独立 `/vod/search` 路由不经过 AppShell，页面内窄屏动作宿主必须保留；个人页切页签和外部路由更新已清除页内筛选，无需重复增加清理逻辑。
  - **配置与主要文件**：无新增持久化配置、Slang key、依赖或主题 token；筛选与更多面板均复用现有 provider 和共享组件。修改 `shared/widgets/section_header.dart`、`shared/grids/card_grid.dart`、`modules/vod/pages/vod_page.dart`、`vod_personal_page.dart`、`vod_search_page.dart`、`vod_season_page.dart`、`vod_video_page.dart`、`modules/vod/widgets/vod_widgets.dart` 与本台账；同文件其他并行改动保留且不纳入本轮结论。
  - **验证**：八个 Dart 文件仅做单文件格式化；App `dart analyze lib test` 最终为 **No issues found**；`card_grid_widget_test.dart` **7/7**、`paged_card_grid_test.dart` **6/6**、`vod_dynamics_test.dart` **5/5** 通过；`git diff --check` 无空白错误，仅工作树既有 CRLF 替换提示。机械复核确认收藏原始分页入口、四个筛选反馈条、选集锚点唯一消费者、窄屏更多面板参数和统一选集行高均已接线。
  - **多平台与限制**：沿用现有 desen_ui、主题 token、页面 scope 和实际容器宽度分支，覆盖桌面窄窗、平板、手机与大字号选集；共享 `SectionHeader` 和刷新提示修复同时惠及其他模块。未构建 APK/桌面产物、未截图或运行 UI，未做真实浅色/深色/自定义主题、大字号、TV、键盘、触控和读屏验收；自动测试不能替代这些运行时验收。评论回复列表入口和 DASH 音视频轨下载仍留待后续独立任务。

- 2026-11-28：第一百零一轮（Bilibili 页签生命周期、筛选分页稳定性、播放器焦点与共享状态收口）⇒
  - **页签与筛选**：主页、个人、分区和 PGC 页在 AppShell 重建时比较旧 widget，不再把用户当前页签重置回路由初值；主页真正切页签时清除行内筛选。主页 feed/动态、分区和 PGC 在筛选条出现时保持同一 `Column → Expanded` 子树，网格分页与滚动状态不再因筛选重建。
  - **动态与下载**：动态控制器监听完整客户端实例，同账号 Cookie 更新会重建 feed；追加页失败保留已加载内容、游标与继续分页能力，首屏失败仍关闭分页。动态追加失败展示原因和原地重试。下载页持有搜索 controller，重置筛选时同步清空输入，共享下载头部以可选 controller 接入且不改变其他消费者。
  - **窄宽与大字号**：`VodVideoRow` 按实际容器宽缩减封面，极窄且非侧栏形态把时间戳放到标题下方；侧栏门宽和旋转标签随系统文字缩放增长。UP 加载骨架与真实头部一致，在 420 以下预留关注按钮第二行。共享空态/错误态改为有界可滚动，短视口和大字号不再直接裁切。
  - **共享状态与语义**：空的分页网格/列表不再绘制虚假页码；刷新覆盖层优先重试当前页；区块标题带 header 语义；播放面板选项 detail 并入读屏名称，更多磁贴 lit 同步 selected 且禁用时不误报。
  - **播放器交互**：视频与影视播放页的完整普通/沉浸式表面均包在 `PlayerBarTier` 中；控制栏后代获得焦点时暂停自动隐藏，隐藏控制栏时同步关闭面板。Escape 优先关闭当前面板。游客在“无字幕但需登录”时仍可打开字幕入口。空剧集改走带明确空态的详情页，不展示空白播放器；影视选集的信息区、网格 `mainAxisExtent` 与容器高度统一随文字缩放增长。
  - **配置与主要文件**：无新增持久化配置、Slang key、依赖或主题 token。修改 `modules/vod/controller/vod_social.dart`、`modules/vod/pages/vod_page.dart`、`vod_personal_page.dart`、`vod_regions_page.dart`、`vod_pgc_page.dart`、`vod_downloads_page.dart`、`vod_uploader_page.dart`、`vod_video_page.dart`、`vod_season_page.dart`、`modules/vod/widgets/vod_widgets.dart`、`shared/widgets/download_workspace.dart`、`shared/widgets/section_header.dart`、`shared/grids/card_grid.dart`、`paged_card_grid.dart`、`paged_card_list.dart`、`shared/player/player_control_bar.dart`、`player_overlay.dart`、`player_more_container.dart` 与本台账；同文件其他并行改动保留且不纳入本轮结论。
  - **验证**：十八个 Dart 文件仅做单文件格式化；App `dart analyze lib test` 最终为 **No issues found**；`vod_dynamics_test.dart` **5/5**、`card_grid_widget_test.dart` **7/7**、`paged_card_grid_test.dart` **6/6** 通过；`git diff --check` 无空白错误，仅工作树既有 CRLF 替换提示。机械复核确认两种播放模式均有 TV tier、三处游客字幕入口条件一致、两个播放页均接入控制栏焦点、选集 delegate 与卡片共用动态高度、空列表分页受原始数据非空条件保护。
  - **多平台与限制**：沿用现有 desen_ui、主题 token、页面 scope、实际容器宽与文字缩放，覆盖桌面窄窗、平板、手机、TV 遥控和大字号；共享空态、分页和语义修复同时惠及其他模块。未构建 APK/桌面产物、未截图或运行 UI，未做真实浅色/深色/自定义主题、大字号、TV、键盘、触控和读屏验收；自动测试不能替代这些运行时验收。骨架区域级加载语义因缺少通用 Slang 文案未新增，评论回复列表入口与 DASH 音视频轨下载仍留待后续独立任务。

- 2026-11-28：第一百零二轮（Bilibili 下载身份、失败页重试、评论播报与播放器焦点收口）⇒
  - **下载身份**：旧影视任务从 `ep<id>:cid` 恢复 `epId`，`copyWith` 不再丢影视单集身份和封面；下载列表按 bvid 或影视标题稳定分组，避免每集单独成组或复制任务后换组。共享下载任务的「更多」按钮带任务名称，同名图标不再混淆读屏。
  - **失败页重试**：推荐/热门/分区、UP、追番、影视目录和评论均记录真实失败页或游标；后续页失败保留已有分页，刷新首页失败后原地重试第一页，不再误请求旧 `nextPage`。首屏浏览失败仍关闭分页，保持既有空态约束。
  - **评论与焦点**：已有评论的加载失败移至列表底部并自动播报，与普通加载更多互斥；作者头像与作者名不重复朗读，点赞数和回复数有完整语义。卡片预览开关有独立名称，UP 行、分P行、影视续播卡、共享图标按钮和统计胶囊补齐可见焦点态。
  - **播放器**：普通视频与悬浮小窗在控制栏后代有焦点时暂停自动隐藏；弹幕/字幕面板关闭后恢复触发器焦点，指针离开和进入自有 PiP 不抢焦点。滑杆标签在窄面板限宽省略，弹幕列表行播报跳转时间；VOD 字幕避让测量整个实际底部 chrome，包含下载 pill、提示条和控制栏。
  - **配置与主要文件**：新增 Slang `vod.commentsReplies` 与 `player.danmakuSeekTo`（中英），无新增持久化配置、依赖或主题 token。修改 `modules/vod/controller/vod_controller.dart`、`vod_downloads.dart`、`vod_pgc.dart`、`vod_social.dart`，`modules/vod/pages/vod_card_preview_page.dart`、`vod_downloads_page.dart`、`vod_page.dart`、`vod_pgc_page.dart`、`vod_regions_page.dart`、`vod_uploader_page.dart`、`vod_video_page.dart`，`modules/vod/widgets/vod_widgets.dart`、`shared/widgets/chrome_icon_button.dart`、`download_task_card.dart`、`shared/player/floating_video.dart`、`player_overlay.dart`、`player_danmaku_list_panel.dart`、中英 Slang 源与生成文件、六个 VOD 测试文件及本台账；同文件其他并行改动保留且不纳入本轮结论。
  - **验证**：本轮 Dart 文件仅做单文件格式化；`dart run slang` 成功，App `dart analyze lib test` 最终为 **No issues found**；六个套件逐文件运行：`vod_downloads_test.dart` **21/21**、`vod_feeds_and_history_test.dart` **10/10**、`vod_search_and_pgc_test.dart` **14/14**、`vod_signed_walks_test.dart` **12/12**、`vod_social_test.dart` **13/13**、`vod_dynamics_test.dart` **6/6**，合计 **76/76** 通过；`git diff --check` 无空白错误，仅工作树既有 CRLF 替换提示。新增回归覆盖影视身份复制与旧记录恢复、六类失败页/游标重试及后续页分页保留。
  - **多平台与限制**：播放器和共享焦点/语义修复服务桌面、平板、手机与 TV，布局沿用主题 token、实际容器宽和文字缩放。未构建 APK/桌面产物、未截图或运行 UI，未做真实浅色/深色/自定义主题、大字号、TV 遥控、键盘、触控、读屏、PiP 焦点与字幕遮挡验收；自动测试不能替代这些运行时验收。评论回复列表因缺少 API 不伪造入口，DASH 音视频轨下载仍留待后续独立任务。

- 2026-11-28：第一百零三轮（Bilibili 失败恢复、选择安全、沉浸反馈与短视口收口）⇒
  - **失败恢复**：搜索后续页失败不再提前关闭分页；推荐/热门/分区与 UP 刷新失败保留旧列表和 `hasMore`，重试首页后按第一页替换。追番刷新开始保留旧内容，动态记录真实失败 offset，刷新与追加失败都保留旧内容并各自重试原请求；动态错误条自动播报，空态和底部按钮统一走 `retry`。
  - **选择与关注安全**：个人页管理态在筛选变化时按当前页签和实际可见条目收敛选择集，批量删除不再包含被隐藏项。UP 关注状态读取失败时按钮明确显示重试并重新读取，不再把未知状态画成“关注”；控制器增加显式 `reload`，保留既有读取中乐观翻转契约。
  - **筛选与空态**：影视目录和分区在“有数据但筛选无结果”时显示筛选空态，不再误报分类无内容；影视继续观看语义包含标题和进度。下载空态与共享 `SkeletonRows` 改为可滚动，短窗口和大字号不再被固定内容高度裁切。
  - **播放器反馈**：矮窗横屏沉浸模式在画面内显示分P失败原因、重试和无声提示，不再依赖被隐藏的正文详情；提示区为有界可滚动布局并避让控制栏。浮窗尚无播放句柄时移除中央禁用播放键和底部 transport，加载/失败文字与重试不再被遮挡。播放器 picker 读屏包含当前值并公布展开状态，极窄详情骨架取消固定双列宽度。
  - **共享语义**：`VodVideoRow` 只有无行尾操作时才用父级标题语义包裹子树，有删除按钮时保留行尾操作的可读名称；下载分组「更多」按钮带分组标题。
  - **配置与主要文件**：无新增 Slang key、持久化配置、依赖或主题 token。修改 `modules/vod/controller/vod_controller.dart`、`vod_social.dart`，`modules/vod/pages/vod_page.dart`、`vod_pgc_page.dart`、`vod_regions_page.dart`、`vod_downloads_page.dart`、`vod_uploader_page.dart`、`vod_personal_page.dart`、`vod_video_page.dart`、`modules/vod/widgets/vod_widgets.dart`、`shared/player/floating_video.dart`、`shared/widgets/skeletons.dart`、六个 VOD/共享测试文件及本台账；同文件其他并行改动保留且不纳入本轮结论。
  - **验证**：本轮 Dart 文件仅做单文件格式化；App `dart analyze lib test` 最终为 **No issues found**；七个套件逐文件运行：`vod_downloads_test.dart` **21/21**、`vod_feeds_and_history_test.dart` **10/10**、`vod_search_and_pgc_test.dart` **14/14**、`vod_signed_walks_test.dart` **12/12**、`vod_social_test.dart` **14/14**、`vod_dynamics_test.dart` **7/7**、`floating_video_test.dart` **5/5**，合计 **83/83** 通过；`git diff --check` 无空白错误，仅工作树既有 CRLF 替换提示。新增回归覆盖关注未知状态重读、动态刷新/追加失败 offset、追番刷新失败保留分页和浮窗失败态无中央播放键。
  - **多平台与限制**：沿用 desen_ui、主题 token、页面 scope、实际容器宽和文字缩放，覆盖桌面窄窗、平板、手机、TV 与大字号状态。未构建 APK/桌面产物、未截图或运行 UI，未做真实浅色/深色/自定义主题、大字号、TV 遥控、键盘、触控、读屏、PiP 焦点和字幕遮挡验收；自动测试不能替代运行时验收。评论回复列表与 DASH 音视频轨下载仍留待后续独立任务。

- 2026-11-28：第一百零四轮（Bilibili 侧栏焦点、横屏加载几何与悬浮窗缩放收口）⇒
  - **侧栏与选集**：普通视频的「相关视频」侧栏和影视的「选集」侧栏在收起后保留可聚焦入口，打开后焦点落到关闭按钮，收起后回到侧栏门；两个控件均公布展开/收起状态，键盘和 TV 可连续操作而不会丢失当前位置。
  - **横屏加载**：影视页在矮窗横屏沉浸布局加载详情时改用 16:9 黑色舞台占位，与加载完成后的 stage-only 播放器一致；普通详情、错误和空剧集仍沿用各自既有流程。
  - **悬浮窗缩放**：右下角从被动语义标签改为真实 `PlayerBarButton`，保留拖动调宽和 scale 持久化，同时支持 44px 触控目标、键盘激活、读屏按钮语义和焦点阻止控制栏自动隐藏；单击按 48px 步进，达到上限后回到最小可用宽度，拖动与单击共用 200–720px 边界。
  - **复查结论**：个人页的页签筛选、选择收敛、管理栏、历史/收藏空态和远程分页未发现新的高置信缺口，本轮不修改；未重写播放器或新增接口。
  - **配置与主要文件**：无新增 Slang key、持久化配置、依赖或主题 token；侧栏开合和焦点为运行时状态，悬浮窗继续写既有横屏/竖屏 scale。修改 `modules/vod/widgets/vod_widgets.dart`、`modules/vod/pages/vod_video_page.dart`、`vod_season_page.dart`、`shared/player/floating_video.dart`、`test/shared/floating_video_test.dart` 与本台账；同文件其他并行改动保留且不纳入本轮结论。
  - **验证**：五个 Dart 文件仅做单文件格式化；App `dart analyze lib test` 最终为 **No issues found**；三个套件逐文件运行：`floating_video_test.dart` **6/6**、`vod_playback_settings_test.dart` **9/9**、`vod_seek_bar_test.dart` **1/1**，合计 **16/16** 通过；`git diff --check` 无空白错误。新增回归通过真实 tap 验证悬浮窗声明宽度和实际渲染表面均增加 48px。侧栏焦点目前只有源码与静态分析验证，未新增专门自动测试。
  - **多平台与限制**：沿用 desen_ui、主题 token、实际容器宽和文字缩放，桌面、平板、手机与 TV 共用焦点和语义实现。未构建 APK/桌面产物、未截图或运行 UI，未做真实浅色/深色/自定义主题、大字号、TV 遥控、触控、读屏、侧栏焦点、横屏加载跳变和悬浮窗拖动验收；自动测试不能替代运行时验收。评论回复列表与 DASH 音视频轨下载仍留待后续独立任务。

- 2026-11-28：第一百零五轮（Bilibili 个人列表失败反馈与短视口状态收口）⇒
  - **失败反馈**：追番网格把同一失败同时接入首次错误态和 `refreshError`，首页刷新或后续分页失败时保留已有内容与分页，并显示可重试错误条；稍后再看刷新失败但 Riverpod 仍保留旧列表时，在列表顶部显示自动播报的错误说明和重试动作，窄屏将动作放到错误说明下方，整个区域随列表滚动，避免矮窗溢出。
  - **短视口状态**：个人页账号读取失败、登录邀请、历史空态、稍后再看首次错误/空态及历史筛选无结果统一使用有界可滚动的居中状态布局；内容短时保持居中，内容高时保留重试和登录按钮可达。追番与收藏继续复用共享网格已有的滚动空态。
  - **复查结论**：个人页页签生命周期、筛选与选择收敛、管理栏、历史/收藏数据和远程分页未发现新的高置信缺口；未改播放器、接口、下载或社交写入链路。
  - **配置与主要文件**：无新增 Slang key、持久化配置、依赖或主题 token；新增状态布局和错误提示均为页面临时状态。修改 `modules/vod/pages/vod_personal_page.dart` 与本台账；同文件其他并行改动保留且不纳入本轮结论。
  - **验证**：本轮 Dart 文件仅做单文件格式化；App `dart analyze lib test` 最终为 **No issues found**；四个套件逐文件运行：`vod_dynamics_test.dart` **7/7**、`vod_feeds_and_history_test.dart` **10/10**、`paged_card_grid_test.dart` **6/6**、`card_grid_widget_test.dart` **7/7**，合计 **30/30** 通过；`git diff --check` 无空白错误。未新增专门自动测试，个人页新状态布局只有源码与静态分析验证。
  - **多平台与限制**：沿用 desen_ui、主题 token、页面 scope、实际容器宽和文字缩放，覆盖桌面窄窗、平板、手机、TV 与大字号状态。未构建 APK/桌面产物、未截图或运行 UI，未做真实浅色/深色/自定义主题、大字号、TV 遥控、键盘、触控、读屏和刷新失败重试验收；自动测试不能替代运行时验收。评论回复列表与 DASH 音视频轨下载仍留待后续独立任务。

- 2026-11-28：第一百零六轮（Bilibili 共享滚动状态与窄舞台重试收口）⇒
  - **共享状态**：把上一轮个人页的私有滚动状态容器提升为 `VodStatePane`，内容矮时居中，内容高于可用空间时可滚动，重试与登录动作保持可达；个人页原有七处状态改为复用，未改变其数据和分页行为。
  - **页面收口**：动态页账号失败、登录邀请、首次加载失败、空动态与筛选无结果，搜索页空查询与空历史，视频详情和番剧详情的首次加载失败统一接入该容器；下载页原本已有滚动保护，不重复修改。
  - **窄舞台反馈**：视频全屏/沉浸播放失败时，宽度低于 `LiveWindow.table` 的告警不再把重试按钮挤在同一行，而是移到说明下方并右对齐；宽舞台和无可重试分 P 的行为保持原样，无声提示不改。
  - **复查结论**：本轮未改播放器内核、接口、下载、社交写入或配置；二维码登录弹窗的固定扫码区与外部弹窗约束未确认存在缺陷，不盲目改动。评论回复列表与 DASH 音视频轨下载仍留待后续独立任务。
  - **配置与主要文件**：无新增 Slang key、持久化配置、依赖、Provider 或主题 token。修改 `modules/vod/widgets/vod_widgets.dart`、`modules/vod/pages/vod_page.dart`、`vod_search_page.dart`、`vod_personal_page.dart`、`vod_video_page.dart`、`vod_season_page.dart` 与本台账；同文件其他并行改动保留且不纳入本轮结论。
  - **验证**：六个 Dart 文件仅做单文件格式化；App `dart analyze lib test` 最终为 **No issues found**；六个套件逐文件运行：`vod_dynamics_test.dart` **7/7**、`vod_search_and_pgc_test.dart` **7/7**、`vod_account_reload_test.dart` **2/2**、`vod_feeds_and_history_test.dart` **10/10**、`paged_card_grid_test.dart` **6/6**、`card_grid_widget_test.dart` **7/7**，合计 **46/46** 通过；`git diff --check` 无空白错误。未新增专门自动测试，新共享状态与窄舞台告警只有源码和静态分析验证。
  - **多平台与限制**：沿用 desen_ui、主题 token、实际容器宽和文字缩放，桌面、平板、手机与 TV 共用状态布局。未构建 APK/桌面产物、未截图或运行 UI，未做真实浅色/深色/自定义主题、大字号、矮窗、TV 遥控、键盘、触控、读屏、搜索/动态空态和播放失败重试验收；自动测试不能替代运行时验收。本轮未提交或推送。

- 2026-11-28：第一百零七轮（Bilibili 详情与评论失败反馈统一收口）⇒
  - **自适应告警**：把普通视频详情、全屏/沉浸播放和评论区的失败提示统一为页内 `_RetryAlert`；容器宽低于 `LiveWindow.table` 时重试按钮移到说明下方并右对齐，宽容器保持原有横向布局，没有可重试动作时不生成按钮。评论首次失败与保留旧内容后的分页失败都保留自动播报和原重试链路。
  - **复查结论**：登录弹窗、UP 主页面、分区、PGC、卡片预览、搜索工具栏和跳转弹窗未发现新的高置信缺口；通用 AppDialog 已由 desen_ui 提供内容滚动和窄屏动作堆叠，不重复改造。本轮未改播放器内核、接口、下载、社交写入或配置。
  - **配置与主要文件**：无新增 Slang key、持久化配置、依赖、Provider 或主题 token；告警与重试均为页面临时状态。修改 `modules/vod/pages/vod_video_page.dart` 与本台账；同文件其他并行改动保留且不纳入本轮结论。
  - **验证**：本轮 Dart 文件仅做单文件格式化；App `dart analyze lib test` 最终为 **No issues found**；`vod_social_test.dart` 逐文件运行 **14/14** 通过；`git diff --check` 无空白错误。未新增专门自动测试，自适应告警只有源码和静态分析验证。
  - **多平台与限制**：沿用 desen_ui、主题 token、实际容器宽和文字缩放，桌面窄窗、平板、手机与 TV 共用告警布局。未构建 APK/桌面产物、未截图或运行 UI，未做真实浅色/深色/自定义主题、大字号、矮窗、TV 遥控、键盘、触控、读屏及三类失败重试的运行时验收；自动测试不能替代运行时验收。评论回复列表与 DASH 音视频轨下载仍留待后续独立任务，本轮未提交或推送。

- 2026-11-28：第一百零八轮（Bilibili 选集换行与胶囊读屏去重）⇒
  - **窄屏选集**：影视详情在低于播放器紧凑断点的容器中，将上一组、下一组和跳转动作由固定 `Row` 改为右对齐 `Wrap`；宽度不足时按行折行，避免大字号或极窄侧栏把三个动作挤出容器，宽屏操作位置不变。
  - **无障碍名称**：`VodStatPill` 在 `label` 与 `value` 相同时只读一次文案，不同时继续拼接“标签 + 数值”；收藏/已收藏不再被读屏重复，点赞、投币、收藏计数仍保留完整名称。
  - **复查结论**：详情操作区、评论、UP 主行、共享 SectionHeader 和播放器控制栏未确认新的高置信缺口，不做推测性重排。本轮未改视觉 token、Provider、接口、播放器、下载、社交写入或配置。
  - **配置与主要文件**：无新增 Slang key、持久化配置、依赖或主题 token。修改 `modules/vod/widgets/vod_widgets.dart`、`modules/vod/pages/vod_season_page.dart` 与本台账；同文件其他并行改动保留且不纳入本轮结论。
  - **验证**：两个 Dart 文件仅做单文件格式化；App `dart analyze lib test` 最终为 **No issues found**；`vod_social_test.dart` **14/14**、`vod_search_and_pgc_test.dart` **14/14** 逐文件运行通过，合计 **28/28**；`git diff --check` 无空白错误。未新增专门自动测试，两处修复只有源码、静态分析和现有相关测试验证。
  - **多平台与限制**：沿用 desen_ui 动作、主题 token、实际容器宽和文字缩放，桌面窄窗、平板、手机与 TV 共用选集布局。未构建 APK/桌面产物、未截图或运行 UI，未做真实浅色/深色/自定义主题、大字号、极窄侧栏、TV 遥控、键盘、触控和读屏验收；自动测试不能替代运行时验收。评论回复列表与 DASH 音视频轨下载仍留待后续独立任务，本轮未提交或推送。

- 2026-11-28：第一百零九轮（Bilibili 大字号选集与窄海报信息收口）⇒
  - **分 P 编号**：视频详情选集行的固定 36px 编号栏改为按 `MediaQuery.textScaler` 同步扩宽；默认字号保持原宽度，大字号下 `P100` 等编号不再提前省略，标题仍由 `Expanded` 占用剩余空间。
  - **当前集信息**：影视详情海报旁的内容区低于 `LiveWindow.pair` 时，当前集徽标与标题改为上下排列；宽内容区继续保持原来的同行布局，避免窄海报栏和大字号把徽标、标题互相挤压。
  - **复查结论**：作者行、操作胶囊、评论、共享 SectionHeader 和播放器控制栏未确认新的高置信缺口，不做推测性重排。本轮未改视觉 token、Provider、接口、播放器、下载、社交写入或配置。
  - **配置与主要文件**：无新增 Slang key、持久化配置、依赖或主题 token。修改 `modules/vod/pages/vod_video_page.dart`、`modules/vod/pages/vod_season_page.dart` 与本台账；同文件其他并行改动保留且不纳入本轮结论。
  - **验证**：两个 Dart 文件仅做单文件格式化；App `dart analyze lib test` 最终为 **No issues found**；`vod_search_and_pgc_test.dart` 逐文件运行 **14/14** 通过；`git diff --check` 无空白错误。未新增专门自动测试，两处布局修复只有源码、静态分析和现有相关测试验证。
  - **多平台与限制**：沿用 desen_ui、主题 token、实际容器宽和文字缩放，桌面窄窗、平板、手机与 TV 共用信息布局。未构建 APK/桌面产物、未截图或运行 UI，未做真实浅色/深色/自定义主题、大字号、极窄海报栏、TV 遥控、键盘、触控和读屏验收；自动测试不能替代运行时验收。评论回复列表与 DASH 音视频轨下载仍留待后续独立任务，本轮未提交或推送。

- 2026-11-28：第一百一十轮（Bilibili UP 主页身份去重与下载分组头收口）⇒
  - **UP 主页顶栏**：顶栏固定显示内容所属平台，UP 主姓名只保留在下方身份区；避免首屏重复同一姓名，也避免数据从空态进入后顶栏标题随姓名出现而跳变。加载、失败与空态仍沿用原有骨架和内容区。
  - **下载分组头**：共享 `DownloadGroupHead` 的集数/分部文案改为 `Flexible` 单行省略，标题继续占用剩余宽度，菜单按钮保持可达；窄窗、大字号或长本地化文案不再由无弹性计数行挤爆整行。
  - **复查结论**：UP 头像与资料区、下载筛选、批量动作面板、任务状态行和详情栏已有响应式收口，本轮不做推测性重排。未改视觉 token、Provider、接口、播放器、下载写入、社交行为或配置。
  - **配置与主要文件**：无新增 Slang key、持久化配置、依赖或主题 token。修改 `modules/vod/pages/vod_uploader_page.dart`、`shared/widgets/download_task_card.dart` 与本台账；同文件其他并行改动保留且不纳入本轮结论。
  - **验证**：两个 Dart 文件仅做单文件格式化；App `dart analyze lib test` 最终为 **No issues found**；`vod_downloads_test.dart` 逐文件运行 **21/21** 通过；`git diff --check` 无空白错误。未新增专门自动测试，两处 UI 修复只有源码、静态分析和现有相关测试验证。
  - **多平台与限制**：沿用 desen_ui、主题 token 与实际容器约束，桌面窄窗、平板、手机与 TV 共用实现。未构建 APK/桌面产物、未截图或运行 UI，未做真实浅色/深色/自定义主题、大字号、极窄窗口、TV 遥控、键盘、触控和读屏验收；自动测试不能替代运行时验收。评论回复列表与 DASH 音视频轨下载仍留待后续独立任务，本轮未提交或推送。

- 2026-11-28：第一百一十一轮（Bilibili 动态消息行窄屏收口）⇒
  - **封面宽度**：`VodDynamicRow` 按卡片内容实际宽度选择 88px/112px 封面；窄内容区不再让固定大封面占满正文空间，宽屏保持原尺寸。
  - **作者与日期**：日期由无弹性 `Text` 改为 `Flexible` 单行省略并右对齐，作者继续占用剩余宽度；长姓名、跨年日期或大字号不再把消息行顶出容器。
  - **复查结论**：卡片预览已按文字缩放信息区高度并在窄舞台改为纵向排列，用户搜索行的粉丝/视频数也已使用 `Wrap`，本轮不做重复改造。未改视觉 token、Provider、接口、播放器、下载、社交写入或配置。
  - **配置与主要文件**：无新增 Slang key、持久化配置、依赖或主题 token。修改 `modules/vod/widgets/vod_widgets.dart` 与本台账；同文件其他并行改动保留且不纳入本轮结论。
  - **验证**：Dart 文件仅做单文件格式化；App `dart analyze lib test` 最终为 **No issues found**；`vod_dynamics_test.dart` **7/7**、`vod_card_settings_test.dart` **6/6** 逐文件运行通过，合计 **13/13**；`git diff --check` 无空白错误。未新增专门自动测试，布局修复只有源码、静态分析和现有相关测试验证。
  - **多平台与限制**：沿用 desen_ui、主题 token 与实际容器约束，桌面窄窗、平板、手机与 TV 共用实现。未构建 APK/桌面产物、未截图或运行 UI，未做真实浅色/深色/自定义主题、大字号、极窄窗口、TV 遥控、键盘、触控和读屏验收；自动测试不能替代运行时验收。评论回复列表与 DASH 音视频轨下载仍留待后续独立任务，本轮未提交或推送。

- 2026-11-28：第一百一十二轮（Bilibili 搜索历史与影视追番徽标窄屏收口）⇒
  - **搜索历史标题**：历史标题改为单行省略，长本地化文案或大字号不再在清空按钮旁折成多行；标题让出剩余宽度，清空按钮继续完整显示并保持可点击。
  - **影视追番徽标**：游客已追状态的 `DsBadge` 改为 `Flexible` 单行省略，影视标题继续由 `Expanded` 占用剩余空间；极窄海报旁信息区或大字号不再由无弹性徽标挤压标题乃至撑出行。
  - **复查结论**：搜索结果网格、筛选面板、历史词条与删除按钮、影视选集分页/跳转和信息区文字缩放已有响应式处理，本轮不做重复改造。未改视觉 token、Provider、接口、播放器、下载、社交写入或配置。
  - **配置与主要文件**：无新增 Slang key、持久化配置、依赖或主题 token。修改 `modules/vod/pages/vod_search_page.dart`、`modules/vod/pages/vod_season_page.dart` 与本台账；同文件其他并行改动保留且不纳入本轮结论。
  - **验证**：两个 Dart 文件仅做单文件格式化（0 changed）；App `dart analyze lib test` 为 **No issues found**；`vod_search_and_pgc_test.dart` **14/14**、`vod_feeds_and_history_test.dart` **10/10** 逐文件运行通过，合计 **24/24**；`git diff --check` 无空白错误。未新增专门自动测试，两处布局修复只有源码、静态分析和现有相关测试验证。
  - **多平台与限制**：沿用 desen_ui、主题 token 与实际容器约束，桌面窄窗、平板、手机与 TV 共用实现。未构建 APK/桌面产物、未截图或运行 UI，未做真实浅色/深色/自定义主题、大字号、极窄窗口、TV 遥控、键盘、触控和读屏验收；自动测试不能替代运行时验收。评论回复列表与 DASH 音视频轨下载仍留待后续独立任务，本轮未提交或推送。

- 2026-11-28：第一百一十三轮（Bilibili 视频详情与 UP 主页身份行收口）⇒
  - **视频详情关注按钮**：作者身份与关注按钮在内容区低于 `LiveWindow.pair` 时改为上下排列，关注按钮在身份行下方右对齐；宽内容区继续同行。游客、无有效 mid 与关注状态加载中的按钮呈现条件不变，姓名、粉丝/视频数和签名仍单行省略。
  - **UP 主页平台徽标**：姓名旁的 `DsBadge` 改为 `Flexible` 单行省略，姓名继续占用剩余宽度；长平台名、长 UP 名或大字号不再由无弹性徽标挤爆身份行。
  - **复查结论**：评论区排序、评论元信息、分 P 列表、选集信息、下载任务卡与下载状态页已有换行、文字缩放或弹性文本处理，本轮不做重复改造。未改视觉 token、Provider、接口、播放器、下载、社交写入或配置。
  - **配置与主要文件**：无新增 Slang key、持久化配置、依赖或主题 token。修改 `modules/vod/pages/vod_video_page.dart`、`modules/vod/pages/vod_uploader_page.dart` 与本台账；同文件其他并行改动保留且不纳入本轮结论。
  - **验证**：两个 Dart 文件仅做单文件格式化，最终复跑 0 changed；App `dart analyze lib test` 最终为 **No issues found**；`vod_signed_walks_test.dart` **12/12**、`vod_social_test.dart` **14/14** 逐文件运行通过，合计 **26/26**；`git diff --check` 无空白错误。未新增专门自动测试，两处布局修复只有源码、静态分析和现有相关测试验证。
  - **多平台与限制**：沿用 desen_ui、主题 token、实际容器宽和文字缩放，桌面窄窗、平板、手机与 TV 共用身份布局。未构建 APK/桌面产物、未截图或运行 UI，未做真实浅色/深色/自定义主题、大字号、极窄窗口、TV 遥控、键盘、触控和读屏验收；自动测试不能替代运行时验收。评论回复列表与 DASH 音视频轨下载仍留待后续独立任务，本轮未提交或推送。

- 2026-11-28：第一百一十四轮（Bilibili 操作胶囊与分 P 时长窄屏收口）⇒
  - **详情操作胶囊**：`VodStatPill` 的数值/动作文字改为 `Flexible` 单行省略，胶囊图标保持原尺寸；窄内容区、大字号或较长本地化动作文案不再由无弹性文字撑出胶囊，读屏仍使用完整 `label + value`。
  - **分 P 时长**：选集行尾时长改为 `Flexible` 单行省略并右对齐，编号栏继续按文字缩放扩宽，标题保留 `Expanded`；大字号下编号、标题、时长和当前播放图标共同竞争宽度时不再由时长顶出行。
  - **复查结论**：动态卡片封面与作者/日期、视频行封面与标题、详情操作区换行、评论元信息和下载区域已有响应式处理，本轮不做重复改造。未改视觉 token、Provider、接口、播放器、下载、社交写入或配置。
  - **配置与主要文件**：无新增 Slang key、持久化配置、依赖或主题 token。修改 `modules/vod/widgets/vod_widgets.dart`、`modules/vod/pages/vod_video_page.dart` 与本台账；同文件其他并行改动保留且不纳入本轮结论。
  - **验证**：两个 Dart 文件仅做单文件格式化（0 changed）；App `dart analyze lib test` 为 **No issues found**；`vod_signed_walks_test.dart` **12/12**、`vod_card_settings_test.dart` **6/6** 逐文件运行通过，合计 **18/18**；`git diff --check` 无空白错误。未新增专门自动测试，两处布局修复只有源码、静态分析和现有相关测试验证。
  - **多平台与限制**：沿用 desen_ui、主题 token、实际容器约束与文字缩放，桌面窄窗、平板、手机与 TV 共用实现。未构建 APK/桌面产物、未截图或运行 UI，未做真实浅色/深色/自定义主题、大字号、极窄窗口、TV 遥控、键盘、触控和读屏验收；自动测试不能替代运行时验收。评论回复列表与 DASH 音视频轨下载仍留待后续独立任务，本轮未提交或推送。

- 2026-11-28：第一百一十五轮（Bilibili 视频行时间戳与详情窄栏动作收口）⇒
  - **视频行时间戳**：宽行标题后的历史/稍后再看时间戳改为 `Flexible` 单行省略，标题继续由 `Expanded` 占用剩余空间；极窄信息区、大字号或较长时间文案不再挤压标题。低于 `LiveWindow.table` 时时间戳置于标题下方的原有分支保持不变。
  - **详情窄栏动作**：分 P 的“跳转”与“相关推荐”的“换一换”在实际容器宽低于 `LiveWindow.toolbar` 时移到对应标题下方并右对齐，宽栏继续与标题同行；选集数量、推荐数量条件、忙碌禁用状态和点击行为均不改变。
  - **复查结论**：动态卡片、用户搜索行、历史/收藏行高、批量管理栏、评论区排序和下载区域已有响应式处理，本轮不做重复改造。未修改共享 `SectionHeader`，避免扩大其他模块的影响面；未改视觉 token、Provider、接口、播放器、下载、社交写入或配置。
  - **配置与主要文件**：无新增 Slang key、持久化配置、依赖或主题 token。修改 `modules/vod/widgets/vod_widgets.dart`、`modules/vod/pages/vod_video_page.dart` 与本台账；同文件其他并行改动保留且不纳入本轮结论。
  - **验证**：两个 Dart 文件仅做单文件格式化（`vod_video_page.dart` 1 changed，另一个 0 changed）；App `dart analyze lib test` 为 **No issues found**；`vod_signed_walks_test.dart` **12/12**、`vod_card_settings_test.dart` **6/6**、`vod_dynamics_test.dart` **7/7**、`vod_feeds_and_history_test.dart` **10/10** 逐文件运行通过，合计 **35/35**；`git diff --check` 无空白错误。未新增专门自动测试，三处布局修复只有源码、静态分析和现有相关测试验证。
  - **多平台与限制**：沿用 desen_ui、主题 token、实际容器约束与文字缩放，桌面窄窗、平板、手机与 TV 共用实现。未构建 APK/桌面产物、未截图或运行 UI，未做真实浅色/深色/自定义主题、大字号、极窄窗口、TV 遥控、键盘、触控和读屏验收；自动测试不能替代运行时验收。评论回复列表与 DASH 音视频轨下载仍留待后续独立任务，本轮未提交或推送。

- 2026-11-28：第一百一十六轮（Bilibili 播放器悬浮预览与提示条窄窗收口）⇒
  - **进度悬浮预览**：`VodSeekBar` 的预览宽由固定 168 改为 `min(168, 进度条实际可用宽)`，起点 clamp 与预览图尺寸同步使用收缩后的宽度，宽屏仍保持原 168×94 比例；小窗扣除两端时钟与边距后不再把固定宽预览顶出进度条。
  - **画面提示条**：`VodPictureNotice` 的长文案改为 `Flexible`、最多两行并省略，图标和操作按钮保持不收缩；窄窗、大字号或较长本地化提示不再由无弹性正文撑出玻璃胶囊。倒计时、续播、片头片尾提示的触发条件和点击行为不变。
  - **复查结论**：搜索、UP 主页、动态、影视选集、评论区、下载页、封面角标和共享网格已覆盖窄栏、换行、省略或文字缩放；`DsBadge` 自带弹性标签与单行省略，本轮不做重复改造。未修改共享 `PlayerSeekLayer` 或 `PlayerGlassPill`，未改视觉 token、Provider、接口、播放、下载、社交写入或配置。
  - **配置与主要文件**：无新增 Slang key、持久化配置、依赖或主题 token。修改 `modules/vod/widgets/vod_player_chrome.dart` 与本台账；同文件其他并行改动保留且不纳入本轮结论。
  - **验证**：Dart 文件仅做单文件格式化（0 changed）；App `dart analyze lib test` 为 **No issues found**；`vod_seek_bar_test.dart` **1/1** 逐文件运行通过；`git diff --check` 无空白错误。未新增专门自动测试，两处布局修复只有源码、静态分析和现有 seek 交互测试验证。
  - **多平台与限制**：沿用 desen_ui、主题 token、实际容器约束与文字缩放，桌面窄窗、平板、手机与 TV 共用实现。未构建 APK/桌面产物、未截图或运行 UI，未做真实浅色/深色/自定义主题、大字号、极窄窗口、TV 遥控、键盘、触控和读屏验收；自动测试不能替代运行时验收。评论回复列表与 DASH 音视频轨下载仍留待后续独立任务，本轮未提交或推送。

- 2026-11-28：第一百一十七轮（播放器时钟大字号与手势提示窄窗收口）⇒
  - **进度条时钟**：共享 `PlayerSeekLayer` 不再把起止时间固定为 46 宽，而是按实际文字缩放测量较长时间文本；宽度足够时保持起止时间—进度条—起止时间的单行结构，空间不足或大字号时改为上下两行，进度条继续占满可用宽。时钟均单行省略，小时时长、大字号和极窄小窗不再发生时间换行或横向溢出，拖动、键盘与回调逻辑不变。
  - **画面手势提示**：`VodGestureTip` 增加 320 最大宽，数值和说明均改为居中单行省略；长倍速、长本地化说明或大字号不再撑高、撑宽画面中央提示胶囊。音量、亮度、倍速与滑动的触发条件和反馈时序不变。
  - **复查结论**：`DsChip` 内部已有 `Flexible` 标签、单行省略和 `DefaultTextStyle`，搜索历史不重复改造；工具栏、动态行、用户行、评论区与影视选集已有窄栏保护。本轮修改共享进度层，收益同时覆盖 Bilibili、虎牙、红果、IPTV、直播回放、影视与壁纸播放器，未改直播徽标行或各自业务状态。
  - **配置与主要文件**：无新增 Slang key、持久化配置、依赖或主题 token。修改 `shared/player/player_seek_layer.dart`、`modules/vod/widgets/vod_player_chrome.dart` 与本台账；同文件其他并行改动保留且不纳入本轮结论。
  - **验证**：两个 Dart 文件仅做单文件格式化（`player_seek_layer.dart` 2 changed，另一个 0 changed）；App `dart analyze lib test` 为 **No issues found**；`vod_seek_bar_test.dart` **1/1**、`floating_video_test.dart` **6/6** 逐文件运行通过，合计 **7/7**；`git diff --check` 无空白错误。未新增专门布局测试，修复由源码、静态分析和现有交互回归测试验证。
  - **多平台与限制**：沿用 desen_ui、主题 token、实际容器约束与文字缩放，桌面窄窗、平板、手机与 TV 共用实现。未构建 APK/桌面产物、未截图或运行 UI，未做真实浅色/深色/自定义主题、大字号、极窄窗口、TV 遥控、键盘、触控和读屏验收；自动测试不能替代运行时验收。评论回复列表与 DASH 音视频轨下载仍留待后续独立任务，本轮未提交或推送。

- 2026-11-28：第一百一十八轮（Bilibili 画面提示动作与扫码弹窗窄窗收口）⇒
  - **一次性提示动作**：`VodPictureNotice` 的操作按钮改为 `Flexible`，与提示正文共同分配胶囊内的可用宽度；按钮继续沿用 `DsButton` 内部的单行省略，极窄小窗、大字号或较长“从头播放/跳过片头片尾/取消”文案不再由不可压缩按钮撑出玻璃胶囊。图标、文案两行上限和全部回调保持不变。
  - **扫码登录二维码**：`VodAppLoginDialog` 的二维码区域由固定 `184×184` 改为按弹窗实际内容宽收缩的 `SizedBox.square`，边长上限仍为 184；正常窗口保持原尺寸，极窄窗口下保持正方形和白色扫描底。二维码申请、轮询、确认保存、过期与重试流程均不改变。
  - **复查结论**：`DsDialog` 虽会随窗口缩窄，但内边距会进一步压缩内容宽，原固定二维码在内容宽低于 184 时没有收缩路径；详情头部、UP 头部、分 P、评论区、控制栏、搜索历史和下载分组已有弹性或窄栏分支，本轮不重复改造。未修改 desen_ui 包或共享 `PlayerGlassPill`。
  - **配置与主要文件**：无新增 Slang key、持久化配置、依赖、Provider 或主题 token。修改 `modules/vod/widgets/vod_player_chrome.dart`、`modules/vod/widgets/vod_app_login_dialog.dart` 与本台账；同文件其他并行改动保留且不纳入本轮结论。
  - **验证**：两个 Dart 文件仅做单文件格式化（均 0 changed）；App `dart analyze lib test` 为 **No issues found**；`vod_settings_and_login_test.dart` **6/6** 逐文件运行通过；`git diff --check` 无空白错误。未新增专门布局测试，修复由源码、静态分析和现有登录会话回归测试验证。
  - **多平台与限制**：沿用 desen_ui、主题 token 和实际容器约束，桌面极窄窗、平板、手机与 TV 共用实现。未构建 APK/桌面产物、未截图或运行 UI，未做真实浅色/深色/自定义主题、大字号、极窄窗口、扫码、TV 遥控、键盘、触控和读屏验收；自动测试不能替代运行时验收。评论回复列表与 DASH 音视频轨下载仍留待后续独立任务，本轮未提交或推送。

- 2026-11-28：第一百一十九轮（Bilibili 影视播放器顶部条窄窗收口）⇒
  - **标题与画面动作分槽**：影视非沉浸播放器顶部条的 `PlayerCapsuleHead` 改为放入 `Expanded + Align(centerStart)`，右侧画中画、小窗和更多动作组保持原样。标题胶囊继续受自身 420 最大宽与内部单行省略约束，同时完整让出右端动作所需宽度；长剧名、大字号或窄舞台不再通过不可压缩标题把动作组顶出画面。
  - **复查结论**：共享 `PlayerCapsuleHead` 已有内部弹性标题，缺陷在影视页父 `Row` 的装配方式，因此只改调用处、不改共享组件。影视详情头部、选集网格、小窗 chrome、控制栏和浮层宿主已有按实际宽折叠、收缩或滚动保护，本轮不重复改造；返回、播放、下载和画面动作逻辑不变。
  - **配置与主要文件**：无新增 Slang key、持久化配置、依赖、Provider 或主题 token。修改 `modules/vod/pages/vod_season_page.dart` 与本台账；同文件其他并行改动保留且不纳入本轮结论。
  - **验证**：`vod_season_page.dart` 单文件格式化 0 changed；App `dart analyze lib test` 为 **No issues found**；`vod_playback_settings_test.dart` **9/9**、`vod_seek_bar_test.dart` **1/1** 逐文件运行通过，合计 **10/10**；`git diff --check` 无空白错误。未新增专门布局测试，修复由源码、静态分析和现有播放交互回归测试验证。
  - **多平台与限制**：沿用 desen_ui、主题 token 和实际容器约束，桌面极窄窗、平板、手机与 TV 共用实现。未构建 APK/桌面产物、未截图或运行 UI，未做真实浅色/深色/自定义主题、大字号、极窄窗口、TV 遥控、键盘、触控和读屏验收；自动测试不能替代运行时验收。评论回复列表与 DASH 音视频轨下载仍留待后续独立任务，本轮未提交或推送。

- 2026-11-28：第一百二十轮（Bilibili 普通视频下载胶囊与影视静音提示收口）⇒
  - **下载进度可收缩**：普通视频播放器的 `_downloadPill` 将进度文字放入 `Flexible`，并限制为单行省略；加载圈与暂停按钮保持原有尺寸和回调。长本地化文案、大字号或极窄小窗不再通过不可压缩进度文字撑出玻璃胶囊。
  - **静音提示避开画面动作**：影视页非沉浸且非舞台模式显示顶部条时，“仅画面”徽标由 `top: 8` 下移到现有间距档位组合的 `48 + 8`，不再覆盖右上角画中画、小窗和更多动作；沉浸、舞台模式与小窗模式的原有位置和显隐条件不变。
  - **复查结论**：普通视频非沉浸顶部条没有标题且窄栏已折叠为更多按钮，沉浸标题已有弹性槽位；分 P 列表、`VodStatPill`、控制栏、小窗 chrome 和浮层宿主已有收缩保护，本轮不重复改造。无新增 Slang key、持久化配置、依赖、Provider 或主题 token，下载与播放业务逻辑不变。
  - **配置与主要文件**：修改 `modules/vod/pages/vod_video_page.dart`、`modules/vod/pages/vod_season_page.dart` 与本台账；同文件其他并行改动保留且不纳入本轮结论。
  - **验证**：两个 Dart 文件仅做单文件格式化（均 0 changed）；App `dart analyze lib test` 为 **No issues found**；`vod_downloads_test.dart` **21/21**、`vod_playback_settings_test.dart` **9/9**、`vod_seek_bar_test.dart` **1/1** 逐文件运行通过，合计 **31/31**；`git diff --check` 无空白错误。未新增专门布局测试，修复由源码、静态分析和现有下载、播放回归测试验证。
  - **多平台与限制**：沿用 desen_ui、主题 token 和实际容器约束，桌面极窄窗、平板、手机与 TV 共用实现。未构建 APK/桌面产物、未截图或运行 UI，未做真实浅色/深色/自定义主题、大字号、极窄窗口、TV 遥控、键盘、触控和读屏验收；自动测试不能替代运行时验收。评论回复列表与 DASH 音视频轨下载仍留待后续独立任务，本轮未提交或推送。

- 2026-11-28：第一百二十一轮（Bilibili 影视宽窗舞台宽度与选集范围收口）⇒
  - **海报跟随舞台实际宽度**：影视宽窗打开选集侧栏时，`stage` 接收扣除侧栏与页面内边距后的可用宽度，再按同一紧凑断点选择 110 或 216 海报宽。侧栏拖宽或默认打开时，标题、标签和动作区不再被固定 216 海报挤压；单列布局与侧栏收起状态保持原有尺寸规则。
  - **选集范围从 1 开始**：分页提示由 `$first–$last` 改为 `${first + 1}–$last`，首屏显示 `1–20`，后续页显示 `21–40`，消除从 0 开始和页边界重复的误导。选集数量、分组大小、跳转和播放逻辑不变。
  - **复查结论**：影视详情头部已有标题省略、事实两行、当前剧集窄栏换行和动作 Wrap；选集卡片已有按文字缩放计算的信息区高度。本轮只修正舞台宽度传入与分页范围两处确定问题，不重复改造已有保护。无新增 Slang key、持久化配置、依赖、Provider 或主题 token。
  - **配置与主要文件**：修改 `modules/vod/pages/vod_season_page.dart` 与本台账；同文件其他并行改动保留且不纳入本轮结论。
  - **验证**：`vod_season_page.dart` 单文件格式化 0 changed；App `dart analyze lib test` 为 **No issues found**；`vod_playback_settings_test.dart` **9/9**、`vod_seek_bar_test.dart` **1/1** 逐文件运行通过，合计 **10/10**；`git diff --check` 无空白错误。未新增专门布局或分页测试，修复由源码、静态分析和现有播放交互回归测试验证。
  - **多平台与限制**：沿用 desen_ui、主题 token 和实际容器约束，桌面极窄窗、平板、手机与 TV 共用实现。未构建 APK/桌面产物、未截图或运行 UI，未做真实浅色/深色/自定义主题、大字号、极窄窗口、侧栏拖拽、TV 遥控、键盘、触控和读屏验收；自动测试不能替代运行时验收。评论回复列表与 DASH 音视频轨下载仍留待后续独立任务，本轮未提交或推送。

- 2026-11-28：第一百二十二轮（Bilibili 影视选集角标窄卡收口）⇒
  - **角标跟随卡片内宽**：选集封面左上角的播放中徽标与 `RoomCoverChip` 统一包入 `ConstrainedBox`，最大宽度取当前网格列宽减去左右各 6 的定位边距。播放中徽标不再按内容无限撑开，非播放状态也不再受共享胶囊默认 200 上限影响；文字继续由 `DsBadge` 继承单行省略规则，强调色、定位和卡片点击行为不变。
  - **复查结论**：影视详情头部的标题、标签、事实、当前剧集和动作区，以及普通视频分 P、评论、下载胶囊和播放器浮层已有按实际宽收缩、换行或省略保护，本轮不重复改造。无新增 Slang key、持久化配置、依赖、Provider 或主题 token。
  - **配置与主要文件**：修改 `modules/vod/pages/vod_season_page.dart` 与本台账；同文件其他并行改动保留且不纳入本轮结论。
  - **验证**：`vod_season_page.dart` 单文件格式化 0 changed；App `dart analyze lib test` 为 **No issues found**；`vod_playback_settings_test.dart` **9/9**、`vod_seek_bar_test.dart` **1/1** 逐文件运行通过，合计 **10/10**；`git diff --check` 无空白错误。未新增专门布局测试，修复由源码、静态分析和现有播放交互回归测试验证。
  - **多平台与限制**：沿用 desen_ui、主题 token 和实际网格列宽，桌面极窄窗、平板、手机与 TV 共用实现。未构建 APK/桌面产物、未截图或运行 UI，未做真实浅色/深色/自定义主题、大字号、极窄窗口、长本地化文案、TV 遥控、键盘、触控和读屏验收；自动测试不能替代运行时验收。评论回复列表与 DASH 音视频轨下载仍留待后续独立任务，本轮未提交或推送。

- 2026-11-28：第一百二十三轮（Bilibili 详情头部大字号宽度预算）⇒
  - **UP 关注按钮让出身份空间**：普通视频详情头部的横向 UP 行仍由身份区吸收剩余宽度，但关注按钮新增不超过行宽 45% 的上限。常规字号下按钮保持原尺寸；长本地化文案或大字号把按钮撑大时，按钮内部文字优先省略，不再挤占头像与 UP 名称或顶出行外。窄屏下移到身份区下方的布局不变。
  - **海报评分守住海报内边**：影视详情海报右上角评分徽标新增 `posterWidth - 12` 的最大宽度，与左右各 6 的定位边距一致。评分在 110 或 216 海报宽、大字号和自定义主题下都保留完整胶囊，不越过海报边缘；评分内容、强调色与显隐条件不变。
  - **复查结论**：普通视频统计、规格、动作胶囊、分 P 与评论，以及影视标题、标签、事实、当前剧集、选集网格和播放器浮层已有收缩或换行保护，本轮不重复改造。无新增 Slang key、持久化配置、依赖、Provider 或主题 token，关注与播放业务逻辑不变。
  - **配置与主要文件**：修改 `modules/vod/pages/vod_video_page.dart`、`modules/vod/pages/vod_season_page.dart` 与本台账；同文件其他并行改动保留且不纳入本轮结论。
  - **验证**：两个 Dart 文件仅做单文件格式化（均 0 changed）；App `dart analyze lib test` 为 **No issues found**；`vod_playback_settings_test.dart` **9/9**、`vod_seek_bar_test.dart` **1/1** 逐文件运行通过，合计 **10/10**；`git diff --check` 无空白错误。未新增专门布局测试，修复由源码、静态分析和现有播放交互回归测试验证。
  - **多平台与限制**：沿用 desen_ui、主题 token 和实际容器宽度，桌面极窄窗、平板、手机与 TV 共用实现。未构建 APK/桌面产物、未截图或运行 UI，未做真实浅色/深色/自定义主题、大字号、长本地化文案、极窄窗口、TV 遥控、键盘、触控和读屏验收；自动测试不能替代运行时验收。评论回复列表与 DASH 音视频轨下载仍留待后续独立任务，本轮未提交或推送。

- 2026-11-28：第一百二十四轮（Bilibili 影视窄舞台画面动作收口）⇒
  - **窄舞台只保留更多**：影视播放器在实际舞台宽低于播放紧凑断点时，顶部画面动作组由画中画、小窗、更多三枚按钮收口为仅“更多”；沉浸模式按窗口宽判断，普通页面按扣除选集侧栏后的 stage 可用宽判断。返回胶囊与标题因此获得完整空间，宽舞台继续保持原有三按钮布局。
  - **收起动作进入更多**：紧凑形态下，画中画与小窗动作移入播放器更多菜单，继续沿用原有可用性判断、图标、选中态和回调；宽屏更多菜单不重复显示这两项。没有删除功能，也没有改变画中画、小窗或播放状态逻辑。
  - **复查结论**：普通视频已有同类窄舞台收口，影视详情头部、选集角标、侧栏舞台宽度、控制栏与画面提示也已有响应式保护，本轮只补齐影视顶部画面动作这一处确定性缺口。无新增 Slang key、持久化配置、依赖、Provider 或主题 token。
  - **配置与主要文件**：修改 `modules/vod/pages/vod_season_page.dart` 与本台账；同文件其他并行改动保留且不纳入本轮结论。
  - **验证**：`vod_season_page.dart` 单文件格式化成功（1 changed）；App `dart analyze lib test` 为 **No issues found**；`vod_playback_settings_test.dart` **9/9**、`vod_seek_bar_test.dart` **1/1** 逐文件运行通过，合计 **10/10**；`git diff --check` 无空白错误。未新增专门布局测试，修复由源码、静态分析和现有播放交互回归测试验证。
  - **多平台与限制**：沿用 desen_ui、主题 token、实际 stage 可用宽与文字缩放，桌面窄窗、宽窗展开侧栏、平板、手机与 TV 共用实现。未构建 APK/桌面产物、未截图或运行 UI，未做真实浅色/深色/自定义主题、大字号、极窄窗口、侧栏拖拽、TV 遥控、键盘、触控和读屏验收；自动测试不能替代运行时验收。评论回复列表与 DASH 音视频轨下载仍留待后续独立任务，本轮未提交或推送。

- 2026-11-28：第一百二十五轮（Bilibili 详情动作、选集时长与加载骨架窄栏收口）⇒
  - **下载按钮守住宽栏预算**：普通视频详情操作区在宽栏单行布局中，为下载按钮增加不超过操作区 45% 的最大宽度。常规文案与字号下保持原尺寸；长本地化文案或大字号把按钮撑大时，由按钮内部单行省略吸收压力，不再挤压左侧点赞、投币、收藏和分享胶囊。窄栏原有换行布局不变。
  - **选集时长保持单行**：影视选集卡片信息区的时长文本增加单行省略约束，与标题共用按文字缩放增长的信息区高度。极窄网格列、大字号或异常时长文本不再换行撑出卡片，播放状态、封面、点击与选集逻辑不变。
  - **加载骨架按内容区分宽**：普通视频加载态的两组双条骨架由固定 88 宽改为各占一半可用宽，仍保留 8 间距。极窄窗口下两条骨架随内容区收缩，不再以固定宽度相加溢出；正常窗口的加载形状与真实内容结构不变。
  - **复查结论**：详情 UP 行、统计胶囊、影视头部、选集角标、播放器顶部动作与控制栏已有弹性或响应式保护，本轮不重复改造。无新增 Slang key、持久化配置、依赖、Provider 或主题 token。
  - **配置与主要文件**：修改 `modules/vod/pages/vod_video_page.dart`、`modules/vod/pages/vod_season_page.dart` 与本台账；同文件其他并行改动保留且不纳入本轮结论。
  - **验证**：两个 Dart 文件仅做单文件格式化（均 0 changed）；App `dart analyze lib test` 为 **No issues found**；`vod_playback_settings_test.dart` **9/9**、`vod_seek_bar_test.dart` **1/1** 逐文件运行通过，合计 **10/10**；`git diff --check` 无空白错误。未新增专门布局测试，修复由源码、静态分析和现有播放交互回归测试验证。
  - **多平台与限制**：沿用 desen_ui、主题 token、实际容器宽度与文字缩放，桌面极窄窗、平板、手机与 TV 共用实现。未构建 APK/桌面产物、未截图或运行 UI，未做真实浅色/深色/自定义主题、大字号、长本地化文案、极窄窗口、TV 遥控、键盘、触控和读屏验收；自动测试不能替代运行时验收。评论回复列表与 DASH 音视频轨下载仍留待后续独立任务，本轮未提交或推送。

- 2026-11-28：第一百二十六轮（Bilibili 卡片角标与 UP 关注按钮宽度预算）⇒
  - **卡片时长让出封面空间**：普通视频网格卡片底部行以实际可用宽为准，为时长胶囊增加不超过 45% 的最大宽度。播放量与弹幕胶囊继续由 Expanded 包裹的 Wrap 吸收剩余空间；常规尺寸下布局不变，长时长、大字号或极窄卡片不再把时长胶囊顶出封面。
  - **UP 关注按钮守住身份区**：UP 主页宽栏身份行为关注按钮增加不超过容器宽 45% 的最大宽度，按钮仍沿用 desen_ui 的单行内部省略。长本地化文案或大字号下优先省略按钮文字，不再挤压头像、名称与平台徽标；低于 420 时按钮移到身份区下方的既有布局不变。
  - **复查结论**：动态行、用户行、列表行、统计胶囊和影视继续观看行已有弹性收缩或单行保护，本轮不重复改造。无新增 Slang key、持久化配置、依赖、Provider 或主题 token。
  - **配置与主要文件**：修改 `modules/vod/widgets/vod_widgets.dart`、`modules/vod/pages/vod_uploader_page.dart` 与本台账；同文件其他并行改动保留且不纳入本轮结论。
  - **验证**：两个 Dart 文件仅做单文件格式化（均 0 changed）；App `dart analyze lib test` 为 **No issues found**；`vod_card_settings_test.dart` **6/6**、`vod_search_and_pgc_test.dart` **14/14** 逐文件运行通过，合计 **20/20**；`git diff --check` 无空白错误。未新增专门布局测试，修复由源码、静态分析和现有卡片配置、搜索与影视回归测试验证。
  - **多平台与限制**：沿用 desen_ui、主题 token、实际容器宽度与文字缩放，桌面极窄窗、平板、手机与 TV 共用实现。未构建 APK/桌面产物、未截图或运行 UI，未做真实浅色/深色/自定义主题、大字号、长本地化文案、极窄窗口、TV 遥控、键盘、触控和读屏验收；自动测试不能替代运行时验收。评论回复列表与 DASH 音视频轨下载仍留待后续独立任务，本轮未提交或推送。

- 2026-11-28：第一百二十七轮（Bilibili 封面角标按实际封面收口）⇒
  - **列表时长不越出封面**：普通视频列表行的时长胶囊新增 `coverWidth - 8` 的最大宽度，与底部 4、末端 4 的定位边距一致。88、112、104 和 148 四种封面宽下都保留完整胶囊外观；大字号或异常时长文本由内部单行省略吸收，不再向左越过封面边缘。
  - **影视角标守住海报内边**：影视卡片左上角评分或状态徽标改为同时约束起边与终边，并由起始对齐保留原有位置。长状态文案、大字号和极窄海报列宽下徽标在海报内省略，不再只受自身默认最大宽度约束而顶到海报外。
  - **复查结论**：网格卡片底部角标、影视详情海报评分和选集角标已有宽度预算，本轮只补齐列表行时长与影视卡片角标。评分、状态、时长内容及显隐规则不变，无新增 Slang key、持久化配置、依赖、Provider 或主题 token。
  - **配置与主要文件**：修改 `modules/vod/widgets/vod_widgets.dart` 与本台账；同文件其他并行改动保留且不纳入本轮结论。
  - **验证**：`vod_widgets.dart` 单文件格式化 0 changed；App `dart analyze lib test` 为 **No issues found**；`vod_card_settings_test.dart` **6/6**、`vod_search_and_pgc_test.dart` **14/14** 逐文件运行通过，合计 **20/20**；`git diff --check` 无空白错误。未新增专门布局测试，修复由源码、静态分析和现有卡片配置、搜索与影视回归测试验证。
  - **多平台与限制**：沿用 desen_ui、主题 token、实际封面宽度与文字缩放，桌面极窄窗、平板、手机与 TV 共用实现。未构建 APK/桌面产物、未截图或运行 UI，未做真实浅色/深色/自定义主题、大字号、长本地化文案、极窄窗口、TV 遥控、键盘、触控和读屏验收；自动测试不能替代运行时验收。评论回复列表与 DASH 音视频轨下载仍留待后续独立任务，本轮未提交或推送。

- 2026-11-28：第一百二十八轮（Bilibili 下载宽窗口空白详情栏收口）⇒
  - **详情栏只随可见选择出现**：下载页仅在窗口达到 `downloadWorkspace` 且当前筛选结果中确有选中任务时显示 340px 详情栏。未选中任务或筛选隐藏选中项时，列表占满内容区，不再长期保留一条空栏；选中可见任务后仍按原位置展开详情。
  - **保持现有下载能力**：任务搜索、状态筛选、仅可播放筛选、批量操作、详情弹窗、打开文件与删除逻辑均不变。共享 `DownloadDetailsPane` 的空态处理保留，本轮只调整 Bilibili 页面是否挂载该栏。
  - **复查结论**：VOD 工具栏、搜索筛选面板与下载状态栏已有窄屏动作发布、Wrap 和可滚动页签保护，本轮不重复改造。无新增 Slang key、持久化配置、依赖、Provider、主题 token 或数据层变更。
  - **配置与主要文件**：修改 `modules/vod/pages/vod_downloads_page.dart` 与本台账；同文件其他并行改动保留且不纳入本轮结论。
  - **验证**：`vod_downloads_page.dart` 仅做单文件格式化；App `dart analyze lib test` 为 **No issues found**；`vod_card_settings_test.dart` **6/6**、`vod_search_and_pgc_test.dart` **14/14** 逐文件运行通过，合计 **20/20**；`git diff --check` 无空白错误。未新增专门布局测试，现有回归测试覆盖卡片配置、搜索和影视状态，不覆盖本次宽窗详情栏挂载条件。
  - **多平台与限制**：沿用 desen_ui、主题 token 和实际页面可用宽，桌面窄窗、宽窗、平板、手机与 TV 共用实现。未构建 APK/桌面产物、未截图或运行 UI，未做真实浅色/深色/自定义主题、大字号、长本地化文案、极窄窗口、TV 遥控、键盘、触控和读屏验收；自动测试不能替代运行时验收。评论回复列表与 DASH 音视频轨下载仍留待后续独立任务，本轮未提交或推送。

- 2026-11-28：第一百二十九轮（Bilibili 列表行高随主题字号与文字缩放增长）⇒
  - **视频行不再被固定高度裁住**：新增 `vodVideoRowExtent(context)`，以 104 为基线，按主题 body/caption 的实际字号、行高和系统文字缩放预算两行标题、堆叠时间戳与元信息；内容预算更高时列表行随之增高。首页、分区、搜索视频结果、UP 投稿与加载骨架、收藏列表统一使用该计算。
  - **用户搜索行保留完整身份信息**：新增 `vodUserRowExtent(context)`，按一行名称、两行签名和可换行的两项统计计算保守高度，避免大字号或窄宽时签名、统计挤出固定行。
  - **保持既有信息与操作**：卡片/列表切换、间距、封面、显隐设置、分页、筛选和点击行为不变；历史记录使用自适应高度的 `SliverList`，本轮不改为固定行高。无新增 Slang key、持久化配置、依赖、Provider、主题 token 或数据层变更。
  - **配置与主要文件**：修改 `modules/vod/widgets/vod_widgets.dart`、`modules/vod/pages/vod_page.dart`、`modules/vod/pages/vod_search_page.dart`、`modules/vod/pages/vod_regions_page.dart`、`modules/vod/pages/vod_uploader_page.dart`、`modules/vod/pages/vod_personal_page.dart` 与本台账；同文件其他并行改动保留且不纳入本轮结论。
  - **验证**：六个 Dart 文件仅做单文件格式化；App `dart analyze lib test` 为 **No issues found**；`vod_card_settings_test.dart` **6/6**、`vod_search_and_pgc_test.dart` **14/14** 逐文件运行通过，合计 **20/20**；`git diff --check` 无空白错误。现有测试不覆盖本次行高公式，已机械复核视频/用户行高调用点和骨架一致性。
  - **多平台与限制**：沿用 desen_ui 主题排版和系统文字缩放，桌面极窄窗、平板、手机与 TV 共用实现。未构建 APK/桌面产物、未截图或运行 UI，未做真实浅色/深色/自定义主题、大字号、长本地化文案、极窄窗口、TV 遥控、键盘、触控和读屏验收；自动测试不能替代运行时验收。评论回复列表与 DASH 音视频轨下载仍留待后续独立任务，本轮未提交或推送。

- 2026-11-28：第一百三十轮（Bilibili 剧集恢复、窄屏动作与预览生命周期收口）⇒
  - **剧集失败可直接恢复**：仅在播放器尚未取得句柄且打开失败时显示完整危险提示；普通页面置于播放器下方，沉浸与横屏舞台置于画面内，窄宽时重试按钮移到提示下方。重试沿用当前失败集数，运行期 seek/播放错误仍保留底部单行提示，不误判为打开失败。
  - **控制栏与目录跟随观看状态**：错误存在时暂停自动隐藏，已有隐藏计时器触发前再次校验错误；打开剧集目录后定位当前集，普通页面顶部移除与页面标题重复的季名，返回按钮和图片动词保持原功能。
  - **窄屏动作不再重复且可防溢出**：独立搜索路由只绘制本地动作，不再同时发布到 AppShell；共享页头直接动作区可横向滚动，更多按钮保持可见，长文案与大字号不再挤爆行。
  - **进度条与网格预览交互收口**：VOD 进度条命中高度由 18 增至 24，视觉轨道粗细不变；仅自定义进度条的外层键盘壳跳过 Tab 遍历，保留其自身键盘能力与内置进度条焦点；视频、影视预览按内容身份重建播放器，避免网格复用后继续播放上一条。
  - **配置与主要文件**：修改 `modules/vod/pages/vod_season_page.dart`、`shared/player/player_overlay.dart`、`shared/player/player_seek_layer.dart`、`layouts/page_head_actions.dart`、`modules/vod/widgets/vod_toolbar.dart`、`modules/vod/widgets/vod_player_chrome.dart`、`modules/vod/widgets/vod_preview.dart` 与本台账。无新增 Slang key、持久化配置、依赖、Provider、主题 token 或数据层变更。
  - **验证**：七个 Dart 文件仅做单文件格式化；App `dart analyze lib test` 为 **No issues found**；`vod_seek_bar_test.dart` **1/1**、`vod_search_and_pgc_test.dart` **14/14**、`vod_playback_settings_test.dart` **9/9** 逐文件运行通过，合计 **24/24**；`git diff --check` 无空白错误。现有测试覆盖进度条键盘、搜索与影视状态、播放设置，不覆盖本次错误覆盖层、目录滚动、动作行布局和预览重建。
  - **多平台与限制**：沿用 desen_ui、主题 token、现有断点与页面可用宽，桌面极窄窗、平板、手机与 TV 共用实现。未构建 APK/桌面产物、未截图或运行 UI，未做真实浅色/深色/自定义主题、大字号、长本地化文案、极窄窗口、TV 遥控、键盘、触控和读屏验收；自动测试不能替代运行时验收。影视卡片大字号时预览与全网格高度仍未统一，留待共享网格尺寸契约专项处理；评论回复列表与 DASH 音视频轨下载仍留待后续独立任务，本轮未提交或推送。

- 2026-11-28：第一百三十一轮（Bilibili 大字号网格、沉浸播放与信息流状态收口）⇒
  - **影视卡片高度统一**：新增共享 `ratioCardTileHeight`，比例卡只放大超出设计基线的信息区；真实网格、加载骨架和设置预览共用公式，影视首页、搜索结果与关注影视网格补齐比例和信息区参数，避免大字号裁切或骨架高度跳变，并同步改善 D-pad 行定位。
  - **播放器状态与锁定一致**：普通视频沉浸模式也显示已有错误、静音和重试层；侧栏在存在分 P 时显示“分 P”，否则显示“相关”。影视页补齐 F11 窗口全屏，沉浸退出、图片动词与 stageOnly 返回统一遵守锁定状态，只保留解锁入口。
  - **信息流与 UP 主页状态连续**：动态页筛选条在加载、首屏错误、源为空和正常列表状态持续可见；UP 首屏失败显示独立错误与重试，不再伪装成空主页。关注状态区分读取中、已知结论和读取失败，读取中禁用按钮，失败后可重试，乐观切换与迟到读取保护保持不变；UP 身份行去除与页头重复的平台信息。
  - **配置与主要文件**：修改 `shared/grids/card_grid.dart`、`modules/vod/pages/vod_card_preview_page.dart`、`modules/vod/pages/vod_pgc_page.dart`、`modules/vod/pages/vod_search_page.dart`、`modules/vod/pages/vod_personal_page.dart`、`modules/vod/pages/vod_video_page.dart`、`modules/vod/pages/vod_season_page.dart`、`modules/vod/pages/vod_page.dart`、`modules/vod/pages/vod_uploader_page.dart`、`modules/vod/controller/vod_social.dart`、`test/vod/vod_social_test.dart`、`test/shared/card_grid_columns_test.dart` 与本台账。无新增 Slang key、持久化配置、依赖、Provider 或主题 token；关注控制器仅将状态改为现有 Provider 上的记录类型。
  - **验证**：十二个 Dart 文件仅做单文件格式化；App `dart analyze lib test` 为 **No issues found**；`vod_social_test.dart` **14/14**、`vod_search_and_pgc_test.dart` **14/14**、`vod_seek_bar_test.dart` **1/1**、`card_grid_columns_test.dart` **7/7**、`card_grid_widget_test.dart` **7/7**、`card_grid_dpad_test.dart` **5/5**、`paged_card_grid_test.dart` **6/6**、`vod_playback_settings_test.dart` **9/9** 逐文件运行通过，合计 **63/63**；`git diff --check` 无空白错误。新增比例卡高度回归覆盖常规字号、2 倍文字缩放和无信息区三种情况，并机械复核网格、骨架、预览、锁定条件、F11 与关注状态消费者。
  - **多平台与限制**：沿用 desen_ui、主题 token、系统文字缩放与现有页面可用宽，桌面极窄窗、平板、手机与 TV 共用实现。未构建 APK/桌面产物、未截图或运行 UI，未做真实浅色/深色/自定义主题、大字号、长本地化文案、极窄窗口、TV 遥控、键盘、触控和读屏验收；自动测试不能替代运行时验收。评论回复列表与 DASH 音视频轨下载仍留待后续独立任务，本轮未提交或推送。

- 2026-11-28：第一百三十二轮（Bilibili 状态语义、剧集兜底与分页连续性收口）⇒
  - **点赞区分读取中与读取失败**：`VodLikeState` 记录已知点赞结论和读取状态；读取中禁用写入，失败后提供重试，乐观切换、失败回滚与 generation 防迟到覆盖保持不变，并新增两项控制器回归。
  - **影视页交互与剧集文案收口**：追番写入期间禁用按钮，避免快速重复提交；空或纯空白剧集标题在头部、网格文字、网格语义、封面兜底与图片语义统一显示“第 N 话”，封面集数徽标限制单行省略。
  - **列表切换不沿用旧分页状态**：搜索结果按查询、类型、排序和时长重建网格子树，个人页追番按类型重建；追番首帧未完成时显示加载态而非空态，稍后再看带旧数据刷新时显示顶部进度条。
  - **大字号与下载统计校正**：用户搜索行粉丝数、视频数单行省略，避免固定行高被统计换行撑破；下载页与下载设置入口的已完成字节均排除磁盘文件已缺失的任务，其余清理记录行为不变。
  - **配置与主要文件**：修改 `modules/vod/controller/vod_social.dart`、`modules/vod/pages/vod_video_page.dart`、`test/vod/vod_social_test.dart`、`modules/vod/pages/vod_season_page.dart`、`shared/grids/room_cover_chip.dart`、`modules/vod/pages/vod_search_page.dart`、`modules/vod/pages/vod_personal_page.dart`、`modules/vod/widgets/vod_widgets.dart`、`modules/vod/pages/vod_downloads_page.dart` 与本台账。无新增 Slang key、持久化配置、依赖或主题 token；点赞沿用既有 Provider，仅细化状态类型。
  - **验证**：九个 Dart 文件仅做单文件格式化；App `dart analyze lib test` 为 **No issues found**；`vod_social_test.dart` **16/16**、`vod_search_and_pgc_test.dart` **14/14**、`vod_feeds_and_history_test.dart` **10/10**、`vod_downloads_test.dart` **21/21** 逐文件运行通过，合计 **61/61**；`git diff --check` 无空白错误。已机械复核点赞消费者、追番 busy 传参、剧集标题兜底、两处分页 key、下载缺失文件排除与共享 chip 默认行为。
  - **多平台与限制**：沿用 desen_ui、主题 token、系统文字缩放与现有页面可用宽，桌面极窄窗、平板、手机与 TV 共用实现。未构建 APK/桌面产物、未截图或运行 UI，未做真实浅色/深色/自定义主题、大字号、长本地化文案、极窄窗口、TV 遥控、键盘、触控和读屏验收；自动测试不能替代运行时验收。共享卡片网格尚无独立翻页错误通道，翻页失败仍沿用“刷新失败”横幅，留待后续专项；评论回复列表与 DASH 音视频轨下载仍未实施，本轮未提交或推送。

- 2026-11-28：第一百三十三轮（Bilibili 分页时序、播放器可用态与大字号交互收口）⇒
  - **替换列表后翻页不再丢失**：分页请求返回后等待父组件下一帧重建，再判断是否新增数据；等待期间拒绝重复翻页，解决控制器替换列表并立即完成 Future 时误判“没有新增内容”的问题。
  - **保留内容的失败提示不再误称刷新失败**：共享卡片网格将翻页或刷新后的横幅标题统一为现有“加载失败”，沿用原 `refreshError` 入口、具体错误原因、重试、关闭和读屏播报，避免扩大公共 API 迁移。
  - **播放进度条按内容变化重绘**：自绘进度条改为比较完整缓冲区间和章节位置列表，并补齐悬停颜色与章节颜色比较；播放位置不变时，缓冲推进或章节标记更新也会刷新画面。
  - **沉浸播放保留完整键盘操作**：普通与沉浸式布局共用同一份快捷键表，全屏或画中画中仍可使用播放、音量、进度、倍速、静音和退出键；Adapter 错误出现时立即取消隐藏计时器，并在调度和回调时再次校验错误，避免错误提示被自动隐藏。
  - **倍速能力与视觉状态一致**：普通视频和影视页在取得可播放句柄前禁用倍速入口及选项，键盘调倍速、悬停开启和迟到面板请求同步守卫；共享播放器选项与选择按钮以弱化前景表达禁用，已打开的目录可关闭但不可选择。
  - **大字号网格行高只缩放一次**：VOD 视频行与用户行高度 helper 改为提供主题字号预算，由 `CardGrid` 统一应用系统文字缩放，避免浏览、搜索、UP 主和个人页列表被连续放大两次。
  - **空搜索不再提供无效动作**：搜索按钮随输入控制器更新，空白输入时禁用；键盘提交与 `_run` 内部的空白保护保留，不新增搜索配置或状态。
  - **配置与主要文件**：修改 `shared/grids/paged_card_grid.dart`、`shared/grids/card_grid.dart`、`modules/vod/widgets/vod_player_chrome.dart`、`modules/vod/pages/vod_video_page.dart`、`modules/vod/pages/vod_season_page.dart`、`modules/vod/pages/vod_search_page.dart`、`modules/vod/widgets/vod_widgets.dart`、`shared/player/player_overlay.dart`、`shared/player/player_bar_choice.dart`、`test/shared/paged_card_grid_test.dart`、`test/shared/card_grid_widget_test.dart`、`test/vod/vod_seek_bar_test.dart`、`test/shared/card_grid_columns_test.dart` 与本台账。无新增 Slang key、持久化配置、依赖、Provider 或主题 token；禁用能力直接读取现有可播放句柄。
  - **验证**：十三个 Dart 文件仅做单文件格式化（2 changed）；App `dart analyze lib test` 最终为 **No issues found**；`paged_card_grid_test.dart` **7/7**、`card_grid_widget_test.dart` **7/7**、`card_grid_columns_test.dart` **8/8**、`vod_seek_bar_test.dart` **2/2**、`vod_search_and_pgc_test.dart` **14/14** 逐文件运行通过，合计 **38/38**；`git diff --check` 无空白错误。新增回归覆盖替换列表后的翻页、加载失败文案、播放静止时缓冲区间变化和 VOD 行高不重复缩放。
  - **多平台与限制**：沿用 desen_ui、主题 token、系统文字缩放与现有播放器能力，桌面、平板、手机与 TV 共用实现。未构建 APK/桌面产物、未截图或运行 UI，未做真实浅色/深色/自定义主题、大字号、长本地化文案、极窄窗口、TV 遥控、键盘、触控和读屏验收；自动测试不能替代运行时验收。评论回复列表与 DASH 音视频轨下载仍留待后续独立任务，本轮未提交或推送。

- 2026-11-28：第一百三十四轮（Bilibili 加载反馈、分页可用态、大字号目录与读屏语义收口）⇒
  - **分页请求期间明确禁用**：共享分页网格在数据源加载或异步翻页等待期间向 `DsPagination` 传空回调，使用原生禁用前景与语义；返回后恢复，避免仅丢弃点击却仍显示为可操作。
  - **动态末页刷新完整反馈**：已有动态且无更多页时，首页刷新或重试显示顶部进度条；末页刷新失败不再被“无更多”分支隐藏，错误原因与重试动作保留在列表底部。
  - **播放器禁用态一致**：不可用的已选目录项同步弱化勾选颜色；集数方块与分段按钮由固定宽高改为最小尺寸约束，常规字号保持基线，大字号允许内容增高而不裁切。
  - **共享卡片读屏信息完整**：视频卡按当前显示设置播报标题、UP 主、播放量、弹幕、时长和榜单排名；动态卡播报作者、日期与正文，避免 `DsCard.semanticLabel` 替换内部语义后丢失可见信息。
  - **配置与主要文件**：修改 `shared/grids/paged_card_grid.dart`、`modules/vod/pages/vod_page.dart`、`shared/player/player_overlay.dart`、`modules/vod/widgets/vod_widgets.dart`、`test/shared/paged_card_grid_test.dart` 与本台账。无新增 Slang key、持久化配置、依赖、Provider 或主题 token；语义文案复用 VOD 现有字段与日期、时长格式器。
  - **验证**：五个 Dart 文件仅做单文件格式化；App `dart analyze lib test` 为 **No issues found**；`paged_card_grid_test.dart` **8/8**、`vod_feeds_and_history_test.dart` **10/10**、`vod_dynamics_test.dart` **7/7**、`vod_social_test.dart` **16/16**、`vod_card_settings_test.dart` **6/6**、`vod_seek_bar_test.dart` **2/2** 逐文件运行通过，合计 **49/49**；`git diff --check` 无空白错误。新增回归覆盖加载中与异步翻页中的分页器禁用及恢复。
  - **多平台与限制**：沿用 desen_ui、主题 token、系统文字缩放与共享卡片组件，桌面、平板、手机与 TV 共用实现。通用网格骨架的加载语义因缺少合适的现用本地化文案暂缓，未复用“加载更多”“正在读取弹幕”等语义不同的字符串。未构建 APK/桌面产物、未截图或运行 UI，未做真实浅色/深色/自定义主题、大字号、长本地化文案、极窄窗口、TV 遥控、键盘、触控和读屏验收；自动测试不能替代运行时验收。评论回复列表与 DASH 音视频轨下载仍留待后续独立任务，本轮未提交或推送。

- 2026-11-28：第一百三十五轮（Bilibili 搜索闭环、UP 登录入口、卡片语义与大字号浮层收口）⇒
  - **搜索清空形成完整闭环**：输入被清空或空提交时退出旧结果并回到历史页，保留当前搜索类型；复用 controller 的空白查询重置与在途请求作废能力，不新增状态。
  - **窄屏保留搜索提交**：搜索字段旁始终保留可聚焦按钮，窄屏收为带语义标签的图标按钮，宽屏保留文字按钮；搜索历史标题与清空动作在窄屏或大字号下改为纵向排列，避免长本地化文案溢出。
  - **UP 主页只读账号可继续操作**：支持内置浏览器的宿主在只读账号下显示登录入口，登录后继续使用原关注链路；无内置浏览器或无效 mid 时不展示无效动作，加载骨架仍只对应关注按钮。
  - **共享卡片读屏信息补齐**：影视卡补评分与更新状态，用户行补简介、粉丝数与视频数，视频行补副标题、播放量、弹幕、时长与时间戳；带尾部操作的视频行不覆盖删除等内部按钮语义。
  - **播放器浮层适应长内容**：滑杆数值、统计面板数值和弹幕高级样式入口改为可收缩文本或最小高度约束，大字号与长 backend/renderer/本地化文案不再挤压或裁切。
  - **配置与主要文件**：修改 `modules/vod/pages/vod_search_page.dart`、`modules/vod/pages/vod_uploader_page.dart`、`modules/vod/widgets/vod_widgets.dart`、`shared/player/player_overlay.dart`、`shared/player/player_stats_overlay.dart`、`shared/player/player_danmaku_quick_controls.dart` 与本台账。无新增 Slang key、持久化配置、依赖、Provider 或主题 token。
  - **验证**：六个 Dart 文件仅做单文件格式化（1 changed）；App `dart analyze lib test` 为 **No issues found**；`paged_card_grid_test.dart` **8/8**、`vod_feeds_and_history_test.dart` **10/10**、`vod_dynamics_test.dart` **7/7**、`vod_social_test.dart` **16/16**、`vod_card_settings_test.dart` **6/6**、`vod_seek_bar_test.dart` **2/2**、`vod_search_and_pgc_test.dart` **14/14** 逐文件运行通过，合计 **63/63**；`git diff --check` 无空白错误。
  - **多平台与限制**：沿用 desen_ui、主题 token、系统文字缩放与内置浏览器能力探测，桌面、平板、手机与 TV 共用实现，登录入口仅在实际支持时显示。未构建 APK/桌面产物、未截图或运行 UI，未做真实浅色/深色/自定义主题、大字号、长本地化文案、极窄窗口、TV 遥控、键盘、触控、内置登录页和读屏验收；自动测试不能替代运行时验收。评论回复列表与 DASH 音视频轨下载仍留待后续独立任务，本轮未提交或推送。

- 2026-11-28：第一百三十六轮（简介展开状态与登录能力边界收口）⇒
  - **简介内容切换后恢复折叠**：普通视频与影视季页共用的 `VodFoldedText` 在文本或折叠行数变化时重置展开状态，避免切换到新视频或新剧集后仍显示上一条内容的完整简介。
  - **展开动作读屏状态补齐**：展开/收起按钮通过 desen_ui 的 `semanticExpanded` 暴露当前状态，复用现有展开与收起文案，不新增本地化 key。
  - **无效 WebView 登录入口下线**：Bilibili 主页动态、个人页平台列表与播放器字幕面板仅在 `bilibiliWebLoginAvailable` 为真时显示网页登录按钮；无内置浏览器时保留说明与空态，不再提供打不开的入口。
  - **配置与主要文件**：修改 `modules/vod/widgets/vod_widgets.dart`、`modules/vod/pages/vod_page.dart`、`modules/vod/pages/vod_personal_page.dart`、`modules/vod/pages/vod_video_page.dart` 与本台账。无新增 Slang key、持久化配置、依赖、Provider 或主题 token。
  - **验证**：四个 Dart 文件仅做单文件格式化（0 changed）；App `dart analyze lib test` 为 **No issues found**；`vod_search_and_pgc_test.dart` **14/14**、`vod_settings_and_login_test.dart` **6/6**、`vod_card_settings_test.dart` **6/6** 逐文件运行通过，合计 **26/26**；本轮编辑路径 `git diff --check` 无空白错误。
  - **多平台与限制**：沿用 desen_ui、主题 token、系统文字缩放与内置浏览器能力探测，桌面、平板、手机与 TV 共用实现。未构建 APK/桌面产物、未截图或运行 UI，未做真实浅色/深色/自定义主题、大字号、长本地化文案、极窄窗口、TV 遥控、键盘、触控、内置登录页和读屏验收；自动测试不能替代运行时验收。评论回复列表与 DASH 音视频轨下载仍留待后续独立任务，本轮未提交或推送。

- 2026-11-28：第一百三十七轮（下载工具栏响应式规则统一）⇒
  - **中窄宽度下载页使用明确动作入口**：共享下载队列头改为按页面可用宽 `< LiveWindow.toolbar` 折叠批量动作，600–719px 区间从图标溢出菜单切换为带文字的“更多”弹窗按钮，避免桌面窄窗、平板分栏与手机出现不同的动作发现方式。
  - **详情操作区复用统一断点**：普通视频详情操作区原有的 `720` 魔法数字替换为 `LiveWindow.toolbar`，保持现有横排与纵排行为不变，后续调整工具栏规则时两处同步。
  - **配置与主要文件**：修改 `shared/widgets/download_workspace.dart`、`modules/vod/pages/vod_video_page.dart` 与本台账。无新增 Slang key、持久化配置、依赖、Provider 或主题 token。
  - **验证**：两个 Dart 文件仅做单文件格式化（0 changed）；App `dart analyze lib test` 为 **No issues found**；`vod_downloads_test.dart` **21/21**、`vod_search_and_pgc_test.dart` **14/14** 逐文件运行通过，合计 **35/35**；本轮编辑路径 `git diff --check` 无空白错误。
  - **多平台与限制**：沿用 desen_ui、主题 token、系统文字缩放与页面可用宽，桌面、平板、手机与 TV 共用实现。未构建 APK/桌面产物、未截图或运行 UI，未做真实浅色/深色/自定义主题、大字号、长本地化文案、极窄窗口、TV 遥控、键盘、触控和读屏验收；自动测试不能替代运行时验收。评论回复列表与 DASH 音视频轨下载仍留待后续独立任务，本轮未提交或推送。

- 2026-11-28：第一百三十八轮（下载窄屏动作收口与大字号徽标约束）⇒
  - **窄屏设置入口并入更多面板**：下载队列可用宽低于 `LiveWindow.toolbar` 时隐藏独立设置图标，将设置项放入带文字的“更多”弹窗；即使没有可用批量动作，设置入口仍可打开，宽屏继续保留原有设置图标与溢出菜单。
  - **下载状态徽标允许收缩**：共享任务行的状态徽标增加 `Flexible` 约束，沿用 desen_ui 徽标自身的文本收缩能力，避免长本地化文案或系统大字号把进度条与任务说明挤出可用宽度。
  - **配置与主要文件**：修改 `shared/widgets/download_workspace.dart`、`shared/widgets/download_task_card.dart` 与本台账。无新增 Slang key、持久化配置、依赖、Provider 或主题 token。
  - **验证**：两个 Dart 文件仅做单文件格式化（0 changed）；App `dart analyze lib test` 为 **No issues found**，最终编辑路径复查同样无问题；`vod_downloads_test.dart` **21/21**、`hongguo_downloads_test.dart` **19/19** 逐文件运行通过，合计 **40/40**；本轮编辑路径 `git diff --check` 无空白错误。
  - **多平台与限制**：共享下载组件同时服务 VOD、虎牙、红果与音乐下载页，桌面、平板、手机与 TV 共用同一套响应式行为；未新增模块专属分叉。未构建 APK/桌面产物、未截图或运行 UI，未做真实浅色/深色/自定义主题、大字号、长本地化文案、极窄窗口、TV 遥控、键盘、触控和读屏验收；自动测试不能替代运行时验收。评论回复列表与 DASH 音视频轨下载仍留待后续独立任务，本轮未提交或推送。

- 2026-11-28：第一百三十九轮（影视季页窄内容区标题与追番状态收口）⇒
  - **标题不再与追番徽标争宽**：影视季页头部按标题区域的实际可用宽布局；低于 `LiveWindow.pair` 时把只读“正在追”徽标移到标题下方，宽内容区继续保留标题与徽标同行，长标题仍为两行省略。
  - **保持既有信息与动作**：可写账号继续使用关注按钮，不显示重复只读徽标；海报、评分、选集、播放、下载、分享和简介行为不变。无新增 Slang key、持久化配置、依赖、Provider、主题 token 或数据层变更。
  - **配置与主要文件**：修改 `modules/vod/pages/vod_season_page.dart` 与本台账；同文件其他并行改动保留且不纳入本轮结论。
  - **验证**：季页仅做单文件格式化（1 changed）；App `dart analyze lib test` 为 **No issues found**；`vod_search_and_pgc_test.dart` **14/14** 逐文件运行通过；本轮编辑路径 `git diff --check` 无空白错误。现有测试覆盖搜索与影视状态，不覆盖本次头部响应式排布。
  - **多平台与限制**：沿用 desen_ui、主题 token、系统文字缩放与 `LiveWindow.pair` 现有断点，桌面极窄窗、平板、手机与 TV 共用实现。未构建 APK/桌面产物、未截图或运行 UI，未做真实浅色/深色/自定义主题、大字号、长本地化文案、极窄窗口、TV 遥控、键盘、触控和读屏验收；自动测试不能替代运行时验收。评论回复列表与 DASH 音视频轨下载仍留待后续独立任务，本轮未提交或推送。

- 2026-11-28：第一百四十轮（下载空态居中与宽度收口）⇒
  - **空队列不再贴顶**：下载管理的真正空队列与筛选无结果状态复用 `VodStatePane`，在剩余高度内垂直居中，内容超高时仍可滚动，宽屏限制空态内容宽度，窄屏继续完整显示说明与操作。
  - **保持既有操作与文案**：打开文件夹、清除筛选、空队列标题与说明、筛选状态和队列数据行为均不变；只替换页面级空态容器，不修改下载状态机或共享卡片。无新增 Slang key、持久化配置、依赖、Provider、主题 token 或数据层变更。
  - **配置与主要文件**：修改 `modules/vod/pages/vod_downloads_page.dart` 与本台账；同文件其他并行改动保留且不纳入本轮结论。
  - **验证**：下载页仅做单文件格式化（1 changed）；App `dart analyze lib test` 为 **No issues found**；`vod_downloads_test.dart` **21/21** 逐文件运行通过；本轮编辑路径 `git diff --check` 无空白错误。现有测试覆盖下载记录与状态机，不覆盖本次空态布局。
  - **多平台与限制**：复用 VOD 模块现有空态容器、desen_ui 和主题 token，桌面、平板、手机与 TV 共用实现。未构建 APK/桌面产物、未截图或运行 UI，未做真实浅色/深色/自定义主题、大字号、长本地化文案、极窄窗口、TV 遥控、键盘、触控和读屏验收；自动测试不能替代运行时验收。评论回复列表与 DASH 音视频轨下载仍留待后续独立任务，本轮未提交或推送。

- 2026-11-28：第一百四十一轮（影视继续观看占位与 UP 头部大字号收口）⇒
  - **无封面继续观看不再撑破横排**：影视首页继续观看卡片的封面与缺失封面占位统一放进 44×58 固定槽位，图片加载失败或没有封面时仍保持同一几何形状，标题与进度继续占据剩余宽度。
  - **UP 头部随大字号纵向收口**：UP 主页身份区与加载骨架统一读取 `LiveWindow.pair`，并在系统文字缩放超过 1.5 倍时把关注或登录动作移到身份信息下方；宽屏常规字号继续保留右侧动作，避免骨架与真实内容切换时跳版。
  - **配置与主要文件**：修改 `modules/vod/pages/vod_pgc_page.dart`、`modules/vod/pages/vod_uploader_page.dart` 与本台账。无新增 Slang key、持久化配置、依赖、Provider、主题 token 或数据层变更；同文件其他并行改动保留且不纳入本轮结论。
  - **验证**：两个 Dart 文件仅做单文件格式化（1 changed）；App `dart analyze lib test` 为 **No issues found**；`vod_search_and_pgc_test.dart` **14/14**、`vod_social_test.dart` **16/16** 逐文件运行通过，合计 **30/30**；本轮编辑路径 `git diff --check` 无空白错误。现有测试覆盖影视目录与关注状态，不覆盖本次封面占位和头部响应式排布。
  - **多平台与限制**：沿用 desen_ui、主题 token、系统文字缩放与现有断点，桌面、平板、手机与 TV 共用实现。未构建 APK/桌面产物、未截图或运行 UI，未做真实浅色/深色/自定义主题、大字号、长本地化文案、极窄窗口、TV 遥控、键盘、触控和读屏验收；自动测试不能替代运行时验收。评论回复列表与 DASH 音视频轨下载仍留待后续独立任务，本轮未提交或推送。

- 2026-11-28：第一百四十二轮（影视状态、个人批量和下载筛选的大字号收口）⇒
  - **影视标题状态随大字号纵排**：影视季页的只读追番徽标与当前集徽标在内容区不足或系统文字缩放超过 1.5 倍时移到标题下方，避免大字号重新挤进窄内容区；宽屏常规字号保留原有横排。
  - **个人页批量栏按组件宽度布局**：历史与收藏的批量操作栏改用自身可用宽和 `LiveWindow.compact` 判断，并在大字号下将已选数量与删除/完成动作改为上下两行，不再只依赖窗口宽度。
  - **下载筛选允许大字号换行**：状态页签与“仅可播放”筛选在系统文字缩放超过 1.5 倍时切为纵向布局，避免加大的标签挤占状态页签空间。
  - **配置与主要文件**：修改 `modules/vod/pages/vod_season_page.dart`、`modules/vod/pages/vod_personal_page.dart`、`modules/vod/pages/vod_downloads_page.dart` 与本台账。无新增 Slang key、持久化配置、依赖、Provider、主题 token 或数据层变更；同文件其他并行改动保留且不纳入本轮结论。
  - **验证**：三个 Dart 文件仅做单文件格式化（3 changed）；App `dart analyze lib test` 为 **No issues found**；`vod_search_and_pgc_test.dart` **14/14**、`vod_library_history_test.dart` **19/19**、`vod_downloads_test.dart` **21/21** 逐文件运行通过，合计 **54/54**；本轮编辑路径 `git diff --check` 无空白错误。现有测试覆盖影视目录、个人库与下载状态，不覆盖本次大字号响应式排布。
  - **多平台与限制**：沿用 desen_ui、主题 token、系统文字缩放与现有断点，桌面、平板、手机与 TV 共用实现。未构建 APK/桌面产物、未截图或运行 UI，未做真实浅色/深色/自定义主题、大字号、长本地化文案、极窄窗口、TV 遥控、键盘、触控和读屏验收；自动测试不能替代运行时验收。评论回复列表与 DASH 音视频轨下载仍留待后续独立任务，本轮未提交或推送。

- 2026-11-28：第一百四十三轮（UP 加载骨架与搜索组件宽度收口）⇒
  - **UP 骨架补齐登录动作槽位**：未登录且 Web 登录可用时，真实 UP 头部会出现登录按钮；加载骨架此前只识别关注动作，会在内容到达后多出一行或一个右侧按钮。骨架现同时接收 `canSignIn`，关注与登录共用同一账号动作占位，窄屏和大字号的纵横排布与真实头部保持一致。
  - **搜索按钮按自身可用宽切换**：搜索输入行改用 `LayoutBuilder` 和 `LiveWindow.toolbar` 判断，侧栏、分栏或其他容器压缩内容区时，即使窗口本身不窄，搜索按钮也会提前收成图标形态，为输入框和筛选入口留出空间；筛选动作的既有窄屏面板路径不变。
  - **配置与主要文件**：修改 `modules/vod/pages/vod_search_page.dart`、`modules/vod/pages/vod_uploader_page.dart` 与本台账。无新增 Slang key、持久化配置、依赖、Provider、主题 token 或数据层变更；同文件其他并行改动保留且不纳入本轮结论。
  - **验证**：两个 Dart 文件仅做单文件格式化（0 changed）；App `dart analyze lib test` 为 **No issues found**；`vod_search_and_pgc_test.dart` **14/14**、`vod_social_test.dart` **16/16**、`card_grid_columns_test.dart` **8/8** 逐文件运行通过，合计 **38/38**；本轮编辑路径 `git diff --check` 无空白错误。现有测试覆盖搜索、影视、关注状态与卡片几何，不覆盖本次登录骨架和容器宽度排布。
  - **多平台与限制**：沿用 desen_ui、主题 token 与现有断点，桌面、平板、手机与 TV 共用实现。未构建 APK/桌面产物、未截图或运行 UI，未做真实浅色/深色/自定义主题、大字号、长本地化文案、极窄窗口、TV 遥控、键盘、触控和读屏验收；自动测试不能替代运行时验收。评论回复列表与 DASH 音视频轨下载仍留待后续独立任务，本轮未提交或推送。

- 2026-11-28：第一百四十四轮（热门排名与动态卡片窄屏收口）⇒
  - **热门卡片接入榜单序号**：热门页此前没有使用视频卡已有的排名角标能力，榜单与推荐页在卡片视图下缺少明确的次序表达。现按热门列表的累计顺序向卡片传递 1 基排名；筛选隐藏条目时保留原榜单位置，推荐与分区页不显示排名，列表视图保持原有信息密度。
  - **动态卡片按容器宽与字号重排**：动态作者与发布时间在组件可用宽不足 `LiveWindow.pair` 或系统文字缩放超过 1.5 倍时改为纵排；可用宽不足 320 且存在封面时，封面移到文字下方并限制为 160 宽，避免头像、长文和固定封面把正文压成窄条。宽屏常规字号仍保持作者、时间与封面同行。
  - **不可打开动态去掉悬停反馈**：没有关联视频、`onOpen` 为空的动态卡片不再显示可点击的悬停背景，避免静态内容伪装成入口；有关联视频的动态保持原有整卡点击与悬停状态。
  - **配置与主要文件**：修改 `modules/vod/pages/vod_page.dart`、`modules/vod/widgets/vod_widgets.dart` 与本台账。无新增 Slang key、持久化配置、依赖、Provider、主题 token 或数据层变更；排名复用现有卡片参数与榜单顺序，同文件其他并行改动保留且不纳入本轮结论。
  - **验证**：两个 Dart 文件仅做单文件格式化（1 changed）；App `dart analyze lib test` 为 **No issues found**；`vod_feeds_and_history_test.dart` **10/10**、`vod_dynamics_test.dart` **7/7**、`vod_card_settings_test.dart` **6/6** 逐文件运行通过，合计 **23/23**；本轮编辑路径 `git diff --check` 无空白错误。现有测试覆盖榜单取流、动态状态与卡片可见性，不覆盖本次排名角标和动态响应式排布。
  - **多平台与限制**：沿用 desen_ui、主题 token、系统文字缩放与现有断点，桌面、平板、手机与 TV 共用实现。未构建 APK/桌面产物、未截图或运行 UI，未做真实浅色/深色/自定义主题、大字号、长本地化文案、极窄窗口、TV 遥控、键盘、触控和读屏验收；自动测试不能替代运行时验收。评论回复列表与 DASH 音视频轨下载仍留待后续独立任务，本轮未提交或推送。

- 2026-11-28：第一百四十五轮（详情页大字号重排与评论首屏状态）⇒
  - **详情页横向区域统一按字号收口**：UP 身份与关注按钮、点赞/收藏/分享/下载动作、分 P 标题与跳转、评论标题与排序此前只按容器宽度决定是否同行，系统文字放大后长文案仍会挤回横向布局。现四处都同时检查组件可用宽与文字缩放，宽度不足 `LiveWindow.pair` 或 `LiveWindow.toolbar`，或文字缩放超过 1.5 倍时，动作移到下一行并保持既有右对齐；宽屏常规字号布局不变。
  - **评论首次请求显示加载态**：评论 Provider 尚未建立该视频状态、首帧请求尚未开始时，页面此前只显示标题。现将该阶段视为加载中并显示现有 `DsSpinner`，同时禁用排序切换，避免把待加载误显示为空列表或允许并发重排；已有错误、空列表、分页与重试状态保持原路径。
  - **配置与主要文件**：修改 `modules/vod/pages/vod_video_page.dart` 与本台账。无新增 Slang key、持久化配置、依赖、Provider、主题 token 或数据层变更；复用现有 desen_ui 控件与断点，同文件其他并行改动保留且不纳入本轮结论。
  - **验证**：一个 Dart 文件仅做单文件格式化（1 changed）；App `dart analyze lib test` 为 **No issues found**；`vod_social_test.dart` **16/16**、`vod_search_and_pgc_test.dart` **14/14** 逐文件运行通过，合计 **30/30**；本轮编辑路径 `git diff --check` 无空白错误。现有测试覆盖评论状态、搜索与影视目录，不覆盖本次大字号响应式排布和首屏加载视觉。
  - **多平台与限制**：沿用 desen_ui、主题 token、系统文字缩放与现有断点，桌面、平板、手机与 TV 共用实现。未构建 APK/桌面产物、未截图或运行 UI，未做真实浅色/深色/自定义主题、大字号、长本地化文案、极窄窗口、TV 遥控、键盘、触控和读屏验收；自动测试不能替代运行时验收。评论回复列表与 DASH 音视频轨下载仍留待后续独立任务，本轮未提交或推送。

- 2026-11-29：第一百四十六轮（全模块窄容器、大字号与异步状态收口）⇒
  - **播放器按实际内容宽重排**：虎牙视频播放页与红果播放页改用自身 `LayoutBuilder` 约束决定紧凑布局、舞台列宽和侧栏宽度，侧栏折叠或嵌入容器压缩时不再错误保留双栏。IPTV 窄舞台把频道胶囊下移，为右上动作簇让出第一行；频道名和节目副标题进入 `Flexible`，长文案省略但不丢按钮。
  - **音乐与红果动作区可换行**：音乐收藏页播放全部、随机播放和清空收藏改为 `Wrap`；歌曲行与表头、字体 specimen、录像库日期组头由固定高度改为最小高度，系统大字号下自然增高。红果收藏与历史批量栏按组件可用宽和字号切换上下两行，保留计数及删除、完成动作。
  - **IPTV 导入与频道信息不再挤压**：导入预览、Xtream 检查账号与预览动作改为右对齐换行；频道板“接下来”节目文本进入 `Expanded`；节目时间列由固定宽改为最小宽。无新增入口或删除既有动作。
  - **共享下载行与排队操作修复**：下载任务卡在窄于 `LiveWindow.pair` 或文字缩放超过 1.5 倍时，把进度条移到徽标和说明下方；虎牙、红果与 VOD 的排队任务统一接入可用暂停动作。音乐 skipped 任务列表复用现有“已跳过”文案，与详情状态一致。
  - **直播房间区分加载、失败与空**：直播间详情请求失败且无缓存时显示错误说明和重试，不再永久骨架；房间录制文件面板分别显示加载、扫描失败重试和真正空态，已有缓存继续展示。
  - **录制筛选与卡片共用展示状态**：录制页筛选改用 `RecordingDisplayState`，录制中、加入中、等待、暂停、失败、已保存和文件已删除与卡片徽标保持同一归类；录制卡操作组和开播检测开关允许窄宽换行，紧凑状态行改为上下分层。
  - **后台播放引导补齐状态**：加载时显示设备与步骤骨架，错误时显示错误说明和重新读取，真正不可用仍保留原说明。复用现有 desen_ui、主题 token 与 Slang key，无新增依赖、Provider、持久化配置或数据层能力。
  - **配置与主要文件**：修改 `modules/huya/pages/huya_video_player_page.dart`、`modules/huya/pages/huya_downloads_pane.dart`、`modules/hongguo/pages/hongguo_player_page.dart`、`modules/hongguo/pages/hongguo_page.dart`、`modules/hongguo/pages/hongguo_downloads_page.dart`、`modules/iptv/pages/iptv_play_page.dart`、`modules/iptv/views/iptv_import_preview_pane.dart`、`modules/iptv/views/iptv_import_source_pane.dart`、`modules/iptv/views/iptv_channel_board.dart`、`modules/iptv/views/iptv_guide_panel.dart`、`modules/music/views/music_mine_view.dart`、`modules/music/widgets/music_widgets.dart`、`modules/music/views/music_downloads_view.dart`、`modules/vod/pages/vod_downloads_page.dart`、`shared/widgets/download_task_card.dart`、`modules/live/room/page/room_details.dart`、`modules/live/room/chat/room_record_tab.dart`、`modules/live/recorder/pages/recorder_page.dart`、`modules/live/recorder/pages/recorder_library_pane.dart`、`features/settings/pages/background_guide_pane.dart`、`features/settings/pages/font_manager_page.dart` 与本台账。同文件其他并行改动保留且不纳入本轮结论。
  - **验证**：21 个 Dart 文件仅做单文件格式化（10 changed）；App `dart analyze lib test` 为 **No issues found**；`huya_downloads_test.dart` **8/8**、`hongguo_downloads_test.dart` **19/19**、`vod_downloads_test.dart` **21/21**、`recorder_page_providers_test.dart` **2/2**、`iptv_guide_test.dart` **3/3**、`iptv_channel_tile_test.dart` **3/3**、`music_browse_and_lyric_wrappers_test.dart` **11/11**、`hongguo_widgets_test.dart` **13/13**、`room_layout_guard_test.dart` **10/10** 逐文件运行通过，合计 **90/90**；本轮编辑路径及新增频道板文件 `git diff --check` 无空白错误。现有测试覆盖对应状态机和部分组件几何，不覆盖全部本轮响应式与错误态视觉。
  - **多平台与限制**：沿用 desen_ui、语义主题 token、系统文字缩放和现有 `LiveWindow` 断点，桌面、平板、手机与 TV 共用实现；浅色与深色均由现有主题接管。未构建 APK/桌面产物、未截图或运行 UI，未做真实浅色/深色/自定义主题、大字号、长本地化文案、极窄窗口、TV 遥控、键盘、触控和读屏验收；自动测试不能替代运行时验收。音乐歌词固定行高定位、红果剧集固定高度定位、播放页标题栏动作预算和壁纸预览动作区留待后续专项处理，本轮未提交或推送。

- 2026-11-29：第一百四十七轮（全模块响应式播放控制与加载状态收口）⇒
  - **歌词与剧集定位跟随系统字号**：音乐歌词的实际行高同时用于列表 `itemExtent`、自动揭示与拖拽 scrub 行号；红果剧集列表、折叠区和自动定位也使用同一动态行高，range tab 与集数 chip 由固定高度改为最小高度。系统放大文字时不再裁切或用旧行高跳错位置，缩小文字时不压缩既有触控几何。
  - **播放页与设置标题栏按容器宽重排**：音乐播放页、虎牙播放器顶栏在窄于 `LiveWindow.pair` 或文字缩放超过 1.5 倍时将模式切换或动作簇移到第二行；设置预览标题栏在窄于 `LiveWindow.toolbar` 或大字号时将 trailing 动作移到第二行。关闭、拖动、窗口控制、返回、标题和既有动作均保留。
  - **设置与导入动作不再挤进单行**：设置排序行、存储目录行、平台显示编辑行在窄容器或大字号时把动作组移到下一行并保持右对齐；平台行继续使用 `KeyedSubtree(ValueKey(id))` 维持重排序身份。IPTV 导入页在 compact、容器宽不足 720 或大字号时将步骤条与来源类型切换移出页头，手机 compact 仍只显示类型切换。
  - **虎牙区分未加载、空结果与失败**：列表状态增加 `loaded`，分组状态增加 `groupsLoaded`；空分组完成请求后显示既有空态，不再每帧重新 `open()` 或永久骨架，失败仍保留重试。搜索历史词条与清空按钮改为有限宽 `Wrap`，长词条可收缩并省略。
  - **IPTV 无流切台与迟到事件收口**：切到无线路频道时递增播放请求代次、取消重连并立即静音旧 handle，清空线路与 handle 后显示无流说明；state、handle、error 广播订阅绑定当前请求代次，旧请求迟到事件不能覆盖新频道，dispose 先取消订阅再释放播放器。无线路时不显示投屏动作，TV 页头投屏也受可用线路与窄顶栏条件约束。
  - **IPTV zapper 行高与键盘定位一致**：分组、频道和节目三列根据系统文字缩放动态增高，列表 `itemExtent`、行容器最小高度和键盘揭示使用同一实际行高；中窄窗分组选择行与手机分组 chip 同样取消固定高度，避免大字号裁切。
  - **直播与录制异步状态补齐**：录制中心存储加载时先显示骨架，再区分错误和空态；分类 catalog 尚未加载时保持加载态；大字号下录制卡动作组不强行内联。房间事实标签改为 `Wrap`，弹幕设置两端标签改为 `Flexible`，搜索部分失败的重试、范围切换和关闭动作使用按容器宽约束的 `Wrap`，窄提示内可换行。
  - **窄频道板保留完整操作**：频道头与节目卡按自身可用宽和字号决定是否纵排，收藏、“回到直播”和直播徽标在紧凑布局移到下一行，头像、标题、事实与节目信息不丢失。
  - **配置与主要文件**：修改 `modules/music/widgets/music_lyric_panel.dart`、`modules/hongguo/widgets/hongguo_episode_shelf.dart`、`modules/music/pages/music_player_page.dart`、`features/settings/surface/settings_preview.dart`、`features/settings/general/settings_order_list.dart`、`modules/huya/controller/huya_video.dart`、`modules/huya/pages/huya_video_page.dart`、`modules/iptv/pages/iptv_play_page.dart`、`features/settings/panes/data_cache_panes.dart`、`features/settings/panes/sites_display_pane.dart`、`modules/live/recorder/pages/recorder_page.dart`、`modules/live/areas/pages/areas_page.dart`、`modules/live/room/page/room_details.dart`、`modules/live/room/page/player_surface_control_bar.dart`、`modules/live/search/search_page.dart`、`modules/iptv/views/iptv_zapper.dart`、`modules/huya/pages/huya_video_player_page.dart`、`modules/huya/pages/huya_search_page.dart`、`modules/iptv/pages/iptv_import_page.dart`、`modules/iptv/views/iptv_channel_board.dart` 与本台账。无新增 Slang key、持久化配置、依赖、Provider、主题 token 或数据层能力；共享工作区同文件其他并行改动保留且不纳入本轮结论。
  - **验证**：20 个 Dart 文件逐文件格式化，收尾修改 zapper 后再次单文件格式化（0 changed）；App `dart analyze lib test` 为 **No issues found**。25 个相关测试文件逐个运行，合计 **192/192**：`hongguo_episode_shelf_test.dart` 6、`hongguo_widgets_test.dart` 13、`music_browse_and_lyric_wrappers_test.dart` 11、`huya_video_test.dart` 12、`huya_material_test.dart` 4、`huya_downloads_test.dart` 8、`iptv_channels_test.dart` 10、`iptv_reminders_test.dart` 10、`iptv_browse_settings_test.dart` 6、`iptv_small_state_test.dart` 11、`iptv_source_pickers_test.dart` 1、`iptv_channel_selection_test.dart` 5、`iptv_guide_test.dart` 3、`iptv_sources_flow_test.dart` 14、`iptv_epg_controller_test.dart` 9、`iptv_sources_page_test.dart` 4、`iptv_channel_tile_test.dart` 3、`areas_controllers_test.dart` 5、`recorder_page_providers_test.dart` 2、`search_controller_test.dart` 8、`recording_settings_reset_test.dart` 1、`settings_search_test.dart` 11、`danmaku_style_settings_test.dart` 22、`playback_settings_quality_test.dart` 10、`module_settings_test.dart` 4。跟踪文件 `git diff --check` 与新增频道板 `git diff --no-index --check` 均未发现空白错误；仅有 Git 的 CRLF 转 LF 提示。现有测试覆盖对应状态机与部分组件几何，不覆盖全部本轮响应式视觉和真实播放器切换。
  - **多平台与限制**：沿用 desen_ui、主题 token、系统文字缩放和现有断点，桌面、平板、手机与 TV 共用实现，浅色与深色由现有主题接管。未构建 APK/桌面产物、未截图或运行 UI，未做真实浅色/深色/自定义主题、大字号、长本地化文案、极窄窗口、TV 遥控、键盘、触控和读屏验收；自动测试不能替代运行时验收。窄多窗 Pane 在 `wholeSetFits=false` 时缺失“打开房间/交换”替代入口；上一轮遗留的固定行高与动作区候选已在第一百四十八轮核查，影视分 P 与剧集网格确认已动态适配，IPTV 分组栏、音乐歌曲徽标和影视剧集工具栏完成收口，详见下一轮。本轮未提交或推送。

- 2026-11-29：第一百四十八轮（影视、IPTV 与音乐列表响应式收口）⇒
  - **IPTV 分组栏行高跟随系统字号**：新增 `iptvGroupRowExtent(context)`，按主题正文实际行高计算分组行最小高度；`ListView.builder.itemExtent` 与 `DsListRowStyle.height` 共用同一值，系统放大文字时列表不再以旧 48px 行高裁切名称或数量。
  - **影视剧集工具栏纳入大字号重排**：季页剧集分组在容器宽度不足或文字缩放超过 1.5 倍时，把上一组、下一组和跳转动作移到标题下一行并右对齐；原有按钮、顺序和分组范围提示保持不变。
  - **音乐队列与歌曲行窄宽收口**：队列面板本身使用自然行高和 `GlobalKey` 定位，没有固定 `itemExtent` 算术，无需改动；共享歌曲行已将不可用原因和音质徽标放入 `Flexible` 并限制单行省略，长文案或大字号下不再以非弹性徽标撑出标题行。
  - **影视既有动态高度复核持平**：`vod_video_page.dart` 的分 P 列表已让 `itemExtent`、列表高度和当前项定位共用动态行高；`vod_season_page.dart` 的剧集网格已按字幕实际行高计算信息区与卡片总高，本轮确认无需重复修改。
  - **搜索失败提示动作可靠换行**：部分失败提示外层使用自身 `LayoutBuilder`，动作组限制为容器宽度的一半并由 `Wrap` 排列；既避免 `DsAlert.action` 非弹性槽位的无界宽度，也避免直接使用 `Flexible` 与正文 `Expanded` 平分整行宽度。重试、切换范围和关闭顺序不变。
  - **配置与主要文件**：修改 `modules/live/search/search_page.dart`、`modules/iptv/views/iptv_group_rail.dart`、`modules/vod/pages/vod_season_page.dart`、`modules/music/widgets/music_widgets.dart` 与本台账。只读复核 `modules/vod/pages/vod_video_page.dart`、`modules/music/widgets/music_queue_panel.dart`；无新增 Slang key、持久化配置、依赖、Provider、主题 token 或数据层能力，共享工作区同文件其他并行改动保留且不纳入本轮结论。
  - **验证**：4 个编辑文件仅做单文件格式化；App `dart analyze lib test` 在最终搜索布局调整后再次为 **No issues found**。6 个相关测试文件逐个运行，合计 **48/48**：`search_controller_test.dart` 8、`music_browse_and_lyric_wrappers_test.dart` 11、`iptv_guide_test.dart` 3、`iptv_small_state_test.dart` 11、`iptv_channel_selection_test.dart` 5、`vod_feeds_and_history_test.dart` 10；搜索布局最终调整后另重跑 **8/8**。本轮 4 个编辑路径 `git diff --check` 无空白错误。现有测试覆盖对应状态机和部分组件几何，不覆盖全部响应式视觉。
  - **多平台与限制**：沿用 desen_ui、主题 token、系统文字缩放和现有断点，桌面、平板、手机与 TV 共用实现，浅色与深色由现有主题接管。未构建 APK/桌面产物、未截图或运行 UI，未做真实浅色/深色/自定义主题、大字号、长本地化文案、极窄窗口、TV 遥控、键盘、触控和读屏验收；自动测试不能替代运行时验收。本轮未提交或推送。

- 2026-11-29：第一百四十九轮（共享布局、内容卡片与播放器窄容器收口）⇒
  - **共享组件取消无效固定高**：平台 Tab 行与模块页头改用最小高度；平台选择面板按主题实际字号和行高计算网格高度，大字号不再裁切。信息流失败提示按自身容器宽和文字缩放上下排列，动作组限制最大宽度后换行；关注区标题进入 `Flexible`，长标题单行省略。
  - **音乐与红果卡片高度统一**：音乐歌单卡片、真实网格和加载骨架共用动态信息区高度。红果卡片信息区、Shelf、预览与 7 个 `PagedCardGrid` 共用同一高度口径，网格只增加大字号信息区增量，避免把基础信息区重复叠加。
  - **下载与节目行按真实容器宽重排**：虎牙下载页不再按整窗宽决定 340px 详情栏，窄侧栏不会挤空任务列表；音乐和红果下载页在窄容器或大字号时把可播放筛选移到状态 Tabs 下一行并右对齐。IPTV 节目动作文案进入 `Flexible` 并单行省略，标题与按钮保持可见。
  - **播放器与房间异步状态、动作去重**：虎牙相关推荐浮层区分加载、失败重试和真正空态；嵌入播放器窄顶栏收起重复的音频模式按钮，关注按钮降为图标且保留无障碍名称，音频模式仍可从 More 面板进入。房间 AppBar 按主题文字实际行高和系统缩放计算最低高度，快捷键键帽改用最小高度。
  - **列表、封面与设置预览同步适配**：直播历史页自绘网格、房间切换器本地网格统一动态高度；红果详情封面改按 LayoutBuilder 内容宽选择尺寸；壁纸预览媒体条在窄容器或大字号时把翻页与随机动作移到第二行，保留原有顺序和禁用条件。影视 VOD 本轮只读复核，未发现需重复修改的同类固定高度。
  - **配置与主要文件**：修改 `shared/grids/card_grid.dart`、`shared/platforms/platform_picker.dart`、`shared/widgets/module_page_head.dart`、`shared/grids/feed_section_header.dart`、`modules/music/views/music_playlist_card.dart`、`modules/music/views/music_downloads_view.dart`、`modules/hongguo/widgets/hongguo_widgets.dart`、`modules/hongguo/widgets/hongguo_card_preview.dart`、`modules/hongguo/pages/hongguo_page.dart`、`modules/hongguo/pages/hongguo_series_page.dart`、`modules/hongguo/pages/hongguo_downloads_page.dart`、`modules/huya/pages/huya_downloads_page.dart`、`modules/huya/pages/huya_video_player_page.dart`、`modules/iptv/views/iptv_zapper.dart`、`modules/live/history/history_page.dart`、`modules/live/room/page/room_page_bar.dart`、`modules/live/room/page/player_surface_top_bar.dart`、`modules/live/room/page/room_shortcuts.dart`、`modules/live/room/player/room_switcher.dart`、`features/settings/pages/wallpaper_preview_page.dart` 与本台账。无新增 Slang key、持久化配置、依赖、Provider、主题 token 或数据层能力；共享工作区同文件其他并行改动保留且不纳入本轮结论。
  - **验证**：20 个本轮源码文件仅做单文件格式化，收尾修复再次格式化相关单文件；App `dart analyze lib test` 最终为 **No issues found**。14 个相关测试文件逐个运行，合计 **117/117**：`card_grid_widget_test.dart` 7、`paged_card_grid_test.dart` 8、`history_page_test.dart` 4、`hongguo_card_preview_test.dart` 7、`hongguo_widgets_test.dart` 13、`hongguo_series_preview_test.dart` 5、`music_playlists_test.dart` 6、`huya_downloads_test.dart` 8、`huya_video_test.dart` 12、`iptv_channel_tile_test.dart` 3、`room_bar_plan_test.dart` 24、`room_layout_guard_test.dart` 10、`room_bottom_panel_test.dart` 6、`room_card_view_test.dart` 4。本轮编辑路径 `git diff --check` 无空白错误，仅有 Git 的 CRLF 转 LF 提示。现有测试覆盖对应状态机和部分组件几何，不覆盖全部本轮响应式视觉。
  - **多平台与限制**：沿用 desen_ui、语义主题 token、系统文字缩放和现有 `LiveWindow` 断点，桌面、平板、手机与 TV 共用实现，浅色与深色由现有主题接管。未构建 APK/桌面产物、未截图或运行 UI，未做真实浅色/深色/自定义主题、大字号、长本地化文案、极窄窗口、TV 遥控、键盘、触控和读屏验收；自动测试不能替代运行时验收。本轮未提交或推送。

- 2026-11-29：第一百五十轮（直播间动作预算、音乐换行与播放器恢复态收口）⇒
  - **直播间事实与顶栏按剩余空间排布**：紧凑房间的事实统计进入 `Flexible`，标题与人数、观看时长共同分配宽度，长文案和大文字不再以无界统计撑出面板。窄舞台同时遇到大文字时，顶部名称芯片与录制计时降为图标形态，关注、截图、小窗、录制、More 和退出动作及顺序不变。
  - **堆叠房间先预留表情托盘高度**：页面记录 composer 的表情展开状态，舞台先按实际可用高度扣除 180px 表情面板预算；托盘在有界 composer 内通过 `Flexible` 收缩并保留自身滚动。composer 重建时同步真实表情状态，两个布局分支均采用最小主轴尺寸，避免受限输入区下方留下空白。
  - **音乐播放条和快捷设置不再裁切**：歌曲动作与右侧工具改为有限宽 `Wrap`，56/60px 条高改为最小高度，进度时钟改为最小宽度，默认视觉尺寸保持。歌词对齐控件在窄于 `LiveWindow.table` 或大文字时移到 `DsListRow` 的有界标题列，不进入无界 trailing 槽。
  - **内容模块统一保留可增长的 44px 基线**：音乐榜单 Tabs、换源 Chips、虎牙首页/频道/榜单 TopNav、红果榜单/收藏/历史/预约/搜索工具栏以及 IPTV 范围 Tabs，取消会裁切大文字的精确高度外壳；依赖控件自身最小高度或显式 `ConstrainedBox(minHeight: 44)`，常规字号基线不缩小。
  - **虎牙频道与卡片高度收口**：频道 Chip 条改用横向滚动加自然高度 `Row`，不再被横向 ListView 的紧约束裁切；UP 页热门推荐与精彩视频两处卡片统一使用 `ratioCardTileHeight`，封面比例和大字号信息区增量与其他网格一致。
  - **播放器恢复动作保持可达**：红果错误层在矮画面、大文字和多个恢复动作下改为内部滚动，保留最近失败原因、等待网络、自动重试、重试耗尽、立即重试、降清晰度、返回剧集和停止自动重试。IPTV 重连提示与打开失败分支同样可滚动，完整错误文本和重试动作不丢失。
  - **配置与主要文件**：修改 `modules/live/room/page/room_page_compact.dart`、`modules/live/room/page/player_surface_top_bar.dart`、`modules/live/room/page/room_page.dart`、`modules/live/room/page/room_page_layouts.dart`、`modules/live/room/chat/room_chat_composer.dart`、`modules/music/widgets/music_now_playing_bar.dart`、`modules/music/widgets/music_lyric_quick_settings.dart`、`modules/music/views/music_charts_view.dart`、`modules/music/widgets/music_actions.dart`、`modules/huya/pages/huya_video_page.dart`、`modules/huya/pages/huya_uploader_page.dart`、`modules/hongguo/pages/hongguo_page.dart`、`modules/hongguo/pages/hongguo_player_page.dart`、`modules/iptv/pages/iptv_page.dart`、`modules/iptv/pages/iptv_play_page.dart` 与本台账。只读复核 `modules/live/room/page/room_facts.dart`、`modules/vod/pages/vod_video_page.dart`；无新增 Slang key、持久化配置、依赖、Provider、主题 token 或数据层能力，共享工作区同文件其他并行改动保留且不纳入本轮结论。
  - **验证**：15 个编辑文件仅做单文件格式化；App `dart analyze lib test` 最终为 **No issues found**。13 个相关现有测试文件逐个运行，合计 **106/106**：`room_layout_guard_test.dart` 10、`room_bottom_panel_test.dart` 6、`room_bar_plan_test.dart` 24、`music_browse_and_lyric_wrappers_test.dart` 11、`music_playback_settings_test.dart` 1、`huya_video_test.dart` 12、`hongguo_widgets_test.dart` 13、`hongguo_card_preview_test.dart` 7、`hongguo_playback_test.dart` 1、`hongguo_comfort_test.dart` 6、`iptv_source_pickers_test.dart` 1、`iptv_channel_tile_test.dart` 3、`iptv_small_state_test.dart` 11；composer 最终调整后重跑直播间 3 个测试为 **40/40**，为上述用例的重复验证。跟踪编辑路径 `git diff --check` 与两个未跟踪源码文件的空基线 `git diff --no-index --check` 均无空白错误。现有测试覆盖对应布局函数、状态机和部分组件几何，不覆盖全部本轮真实响应式视觉。
  - **多平台与限制**：沿用 desen_ui、主题 token、系统文字缩放和现有断点，桌面、平板、手机与 TV 共用实现，浅色与深色由现有主题接管。未构建 APK/桌面产物、未截图或运行 UI，未做真实窄窗、嵌入播放器、小窗、平板、手机、TV、大文字、浅色/深色/自定义主题、长本地化文案、TV 遥控、键盘、触控和读屏验收；自动测试不能替代运行时验收。本轮未提交或推送。

- 2026-11-29：第一百五十一轮（音乐响应式、设置动作与共享播放控件收口）⇒
  - **音乐来源与音质文案随语言显示**：杜比标签仅在服务端音质 ID 为 `dolby` 时使用现有 Slang 文案，真实 64K/132K/192K 码率标签保持原样；哔哩哔哩来源别名使用现有模块名，英文不再回退到中文“哔哩哔哩音乐”。
  - **音乐动作区按容器宽和字号重排**：评论页头分段控件进入 `Expanded`，计数可收缩省略；搜索结果在窄宽或大文字时把数量和动作改为上下两行，`Wrap` 获得有界宽度。本地音乐与歌单页在窄宽或大文字时把导入、新建、扫描等动作交给页头，工具栏不再重复显示；搜索、返回、浏览和歌单工具栏由精确 44px 改为最小 44px。在线歌单详情失败新增现有文案的行内重试。
  - **加载、表单与 EQ 收口**：红果播放页头部骨架改为可换行 `Wrap`，不再要求固定 318px；手机扫码表单请求携带本地化提交文案并继续做 HTML 转义；EQ 对比按钮由精确 44px 改为最小 44px。
  - **设置动作保持完整且可触控**：壁纸下载窄表动作列按 `max(sm, minTapTarget)` 计算两个图标按钮及间距，桌面保持 72px 视觉预算、触控平台保持 96px，不再把按钮压进 56px。缓存过期清理、缩略图刷新、图片清理和全部清理四项在容器不足 520 或大文字时把按钮移到说明下方并右对齐，禁用、忙碌、危险确认和动作顺序不变。
  - **录制与播放器不再裁切大文字**：房间录制“更多”由 23px 裸手势改为带语义、焦点和主题命中区的 `DsButton.icon`；多窗工具栏、标题标签、声音标签、房间选择行、回放分段栏和共享 LIVE 徽标由精确高度改为最小高度，纯图标 26px 控件保持原尺寸。
  - **配置与主要文件**：修改 `modules/music/widgets/music_quality_pill.dart`、`modules/music/controller/playback/music_playback_settings.dart`、`modules/music/widgets/music_stage_panels.dart`、`modules/music/views/music_library_view.dart`、`modules/music/widgets/music_browse_widgets.dart`、`modules/music/views/music_local_view.dart`、`modules/music/views/music_online_playlists_view.dart`、`modules/music/views/music_songlists_view.dart`、`modules/music/pages/music_eq_center_page.dart`、`modules/hongguo/pages/hongguo_player_page.dart`、`shared/phone/phone_bridge.dart`、`shared/phone/tv_phone_server.dart`、`modules/iptv/pages/iptv_import_page.dart`、`features/settings/pages/wallpaper_download_manager.dart`、`features/settings/panes/data_cache_panes.dart`、`modules/live/room/chat/room_record_tab.dart`、`modules/live/multiview/multiview_page.dart`、`modules/live/archive/archive_player_page.dart`、`shared/player/player_seek_layer.dart` 与本台账。无新增 Slang key、持久化配置、依赖、Provider、主题 token 或数据层能力；共享工作区同文件其他并行改动保留且不纳入本轮结论。
  - **验证**：编辑过程仅对点名 Dart 单文件运行 `dart format`，壁纸动作列最终修正后单文件格式化 1 changed；App `dart analyze lib test` 最终为 **No issues found**。改动前全量基线 **1396/1396**；本轮前段相关测试 **58/58**。收尾 8 个相关测试文件逐个运行，合计 **73/73**：`multiview_page_test.dart` 4、`multiview_controller_test.dart` 8、`recording_preview_test.dart` 6、`recording_take_move_test.dart` 5、`archive_replay_playlist_test.dart` 12、`music_eq_custom_presets_test.dart` 3、`danmaku_style_settings_test.dart` 21、`iptv_sources_flow_test.dart` 14。19 个本轮源码路径 `git diff --check` 无空白错误，仅有 Git 的 CRLF 转 LF 提示；均为跟踪文件，无需空基线检查。现有测试覆盖对应状态机与部分组件几何，不覆盖全部本轮响应式视觉。
  - **多平台与限制**：沿用 desen_ui、语义主题 token、系统文字缩放、主题命中区和现有断点，桌面、平板、手机与 TV 共用实现，浅色与深色由现有主题接管。未构建 APK/桌面产物、未截图或运行 UI，未做真实浅色/深色/自定义主题、大字号、长本地化文案、极窄窗口、TV 遥控、键盘、触控和读屏验收；自动测试不能替代运行时验收。评论回复列表、DASH 音视频轨下载、通用网格骨架语义及窄多窗 `wholeSetFits=false` 的替代入口仍留待后续独立任务。本轮未提交或推送。

- 2026-11-29：第一百五十二轮（全模块短窗口、动作区与无障碍收口）⇒
  - **直播与录制工具栏获得有效宽度和可增长基线**：热门、搜索、分区、历史页在系统大字号时同样采用窄屏排版，工具栏由精确 44px 改为最小 44px；录制文件工具栏通过 `Expanded + Align` 取得有限宽度，内部 `LayoutBuilder` 不再收到无限宽。录制与日志目录行改用 `SettingsConfigRow`，选择、打开和重置动作在窄容器换行，目录路径直接可读，空目录打开动作仍禁用。
  - **IPTV 节目单与 TV 控制保持完整**：节目行按面板真实宽度和系统字号决定详情与回放、提醒动作是否分行，当前、回放、预约、不可回放状态互斥且不丢失。TV 窗口小于 420px 时，时钟、收藏、上一频道和下一频道收入现有 More 菜单，底栏删除重复切台与录制入口；播放、静音、线路、比例、PiP、More 和全屏保持直接可达。
  - **音乐详情、播放页与编辑表单可滚动且状态完整**：共享浏览工具按钮改用页面内容宽判断，窄屏或大字号退化为图标，不再在非弹性 Row 中使用无界 `LayoutBuilder`。标签编辑器补齐空路径和失败重试，加载或失败时禁止保存，重试框可增高，字段具有关联语义，文件名解析、图片和歌词动作按有界 `Wrap` 排列。本地与在线歌单详情将头部限制在可用高度 45% 内滚动，歌曲列表保留 `Expanded`；堆叠播放页的封面和歌曲头部有界滚动，歌词区继续占据剩余空间。
  - **红果与虎牙短窗口恢复可达**：红果登录二维码、搜索建议/历史和全屏动作栏加入有界滚动，服务错误提示与结果网格保持固定；下载合并/取消在窄行移到说明下方。虎牙素材 Chips 改用横向滚动加自然高度 Row，大字号不再被紧约束裁切；小窗下载状态文案可收缩、单行省略，失败原因完整显示。匿名账号显示层使用 Slang，API 模型不再返回中文 fallback。
  - **共享播放与设置控件补齐无障碍和触控**：全画面单击唤醒控制条增加本地化按钮语义，内部手势排除重复语义，VOD、剧集、回放与虎牙共用修复。音乐迷你进度条命中区从 3px 提升到平台 `minTapTarget`，VOD seek bar 从固定 24px 提升到 `max(24, minTapTarget)`，视觉线条仍为 3px 与 4/6px。色相条保留 20px 视觉高度但手势区达到最小触摸尺寸；EQ 禁用状态、剧集与跳转数字框具有对应语义，回放失败提示在矮窗口可滚动到重试。
  - **配置与主要文件**：修改 `modules/music/widgets/music_browse_widgets.dart`、`modules/music/widgets/music_tag_edit.dart`、`modules/music/widgets/music_now_playing_bar.dart`、`modules/music/pages/music_eq_editor.dart`、`modules/music/pages/music_player_page.dart`、`modules/music/views/music_songlists_view.dart`、`modules/music/views/music_online_playlists_view.dart`、`modules/huya/pages/huya_material_page.dart`、`modules/huya/pages/huya_video_player_page.dart`、`modules/iptv/views/iptv_guide_panel.dart`、`modules/iptv/pages/iptv_play_page.dart`、`modules/hongguo/official/hongguo_account.dart`、`modules/hongguo/pages/hongguo_page.dart`、`modules/hongguo/pages/hongguo_player_page.dart`、`modules/hongguo/pages/hongguo_downloads_page.dart`、`modules/hongguo/widgets/hongguo_episode_shelf.dart`、`modules/live/archive/archive_player_page.dart`、`modules/live/popular/popular_page.dart`、`modules/live/search/search_page.dart`、`modules/live/areas/pages/areas_page.dart`、`modules/live/history/history_page.dart`、`modules/live/recorder/pages/recorder_page.dart`、`modules/live/toolbox/log_settings_section.dart`、`modules/vod/widgets/vod_jump_dialog.dart`、`modules/vod/widgets/vod_picture_gestures.dart`、`modules/vod/widgets/vod_player_chrome.dart`、`shared/player/player_seek_layer.dart`、`features/settings/dialogs/color_picker.dart`、中英文 `l10n/messages/player/player_*.i18n.json`、Slang 生成文件与本台账。无新增依赖、持久化配置、Provider、主题 token 或数据层能力；共享工作区同文件其他并行改动保留且不纳入本轮结论。
  - **验证**：28 个本轮 Dart 文件仅做单文件格式化；`dart run slang` 生成成功。App `dart analyze lib test` 最终为 **No issues found**。最终代码与文案生成后运行全量 `flutter test`，**1396/1396 All tests passed**。本轮跟踪编辑路径 `git diff --check` 无空白错误，仅有 Git 的 CRLF 转 LF 提示。现有测试覆盖对应状态机、 seek 键盘交互和部分组件几何，不覆盖全部本轮响应式视觉。
  - **多平台与限制**：沿用 desen_ui、主题 token、系统文字缩放、平台最小命中区和现有断点，桌面、平板、手机与 TV 共用实现，浅色与深色由现有主题接管。未构建 APK/桌面产物、未截图或运行 UI，未做真实浅色/深色/自定义主题、大字号、长本地化文案、极窄窗口、TV 遥控、键盘、触控和读屏验收；自动测试不能替代运行时验收。评论回复列表、DASH 音视频轨下载、通用网格骨架语义及窄多窗 `wholeSetFits=false` 的替代入口仍留待后续独立任务。本轮未提交或推送。

- 2026-11-29：第一百五十三轮（功能补齐：分模块托盘、跨窗控制与独立同步闭环）⇒
  - **桌面托盘改为按播放会话动态生成**：新增稳定 session、窗口身份、模块、窄快照和窗口内 executor 注册表；菜单不再只显示静态窗口动作，而是按真实播放会话提供打开播放器、播放/暂停、静音、截图、上一/下一曲、分 P/剧集切换、快进/快退、队列、节目单、聊天、录制和关闭等能力。跨窗口仅发送带 session id 与 action name 的 typed command，不传递播放器句柄；消息接收端再次校验来源窗口、能力集合和禁用状态。
  - **八个播放面接入真实动作**：直播房间、直播回放、IPTV、音乐、Bilibili 单视频、Bilibili 剧集、红果、虎牙视频逐页绑定现有 controller 与页面方法。截图、录制、上一/下一项等动作按当前媒体能力、分 P/剧集边界、过渡状态与 busy 状态禁用；虎牙视频没有伪造不存在的有序上一曲/下一曲。直播托盘的“模块首页”和“录制中心”通过真实 `router.go` 切换 `StatefulNavigationShell` 分支，IPTV 录制中心保留在当前模块。
  - **多窗作用域与 Riverpod 3 依赖链收口**：每窗 override 窗口身份、router、模块与导航、播放/预览内核、standby、房间、音乐播放器、队列请求、multiview 和临时 presentation 状态；窗口销毁注销其全部托盘会话。系统检查构建阶段读取 scoped Provider 的依赖链，补齐模块设置、播放内核、音乐播放器/音频设备/open API、系统 PiP、房间、刷新率、弹幕及导航等 Provider 的 `dependencies`，测试确认两个同时挂载窗口的模块与导航状态不会互相串线。
  - **录制退出和托盘状态完整**：退出确认后先停止并保存录制；全部停止会逐项尝试，任一失败都阻止退出。托盘图标按录制优先于播放、其次 idle 切换，新增绿色播放、红色录制和黄色异常三枚 22px 状态资产；宿主对漏配状态回退 idle，不再静默保留旧图标。tooltip 与菜单刷新只跟随离散状态，不跟随每秒播放或下载位置。
  - **独立闭环功能补齐**：LX 收藏、歌单和不喜欢在本地持久化成功后才推送，同事件循环合并并用内容 MD5 去重，远端覆盖抑制回显，重连按连接/client generation 丢弃迟到事件；远端不喜欢规则已接入自动跳过和界面。音乐队列打开请求改为每窗隔离。通用首屏网格骨架增加单一 loading live region，骨架子项排除语义；追加加载保留独立 live region。窄多窗在 `wholeSetFits=false` 时把暂停、交换和打开房间收入 More，支持 Enter/Space、方向键、Escape、焦点恢复和平台最小命中区。
  - **主要文件**：新增 `app/providers/window/tray_playback.dart`、`app/windows/tray/{desktop_tray_controller,tray_menu,tray_playback_binding}.dart`、`app/windows/shell/tray_recording_quit.dart`、`test/app/tray_playback_test.dart`、桌面包 `test/tray_manager_host_test.dart` 和三枚状态图标；修改 `app/windows/shell/{desktop_shell_wiring,window_root}.dart`、桌面包 `desktop_message_bus.dart`、`tray_manager_host.dart`、上述八个播放页、音乐同步/队列相关 controller、导航/播放/房间 scoped Provider、`shared/grids/card_grid.dart`、`modules/live/multiview/multiview_page.dart` 与本台账。复用现有 Slang、desen_ui、主题和存储配置，无新增第三方依赖。
  - **验证**：App `dart analyze lib test` 与桌面包 `dart analyze lib test` 均为 **No issues found**；App 全量 **1425/1425 All tests passed**；托盘聚焦 **9/9**；LX/骨架/多窗聚焦回归 **49/49**；桌面包 Flutter 全量 **20/20**；托盘 Host 回退 **1/1**；播放内核 **5/5**、弹幕显示模式 **5/5**。三枚图标机械核验为 22×22、与 idle 像素不同且含对应状态色；新增 Dart 文件空基线与仓库根 scoped `git diff --check` 均无空白错误，仅有 Git 的 CRLF 转 LF 提示。
  - **外部边界与多平台限制**：托盘为桌面能力，桌面多窗使用同一 `multiview_desktop` Engine 与共享容器；其余功能沿用现有桌面、平板、手机和 TV 共用实现及浅色/深色主题。未构建、未截图或运行 App UI，未验证原生托盘菜单视觉、真实多窗点击、真实 LX 网络同步和真实录制停止确认。音乐下载恢复仍只保留状态与字节进度并将未完成任务恢复为暂停；重新绑定已失效媒体地址必须扩展仓外 media_core 的 resolver restoration 边界，本轮未在 App 层伪造 resolver、闭包或过期 URL。评论回复列表与 DASH 音视频轨下载仍为后续独立任务；本轮未提交或推送。
  - **多平台与限制**：沿用 desen_ui、主题 token、系统文字缩放、平台最小命中区和现有断点，桌面、平板、手机与 TV 共用实现，浅色与深色由现有主题接管。未构建 APK/桌面产物、未截图或运行 UI，未做真实浅色/深色/自定义主题、大字号、长本地化文案、极窄窗口、TV 遥控、键盘、触控和读屏验收；自动测试不能替代运行时验收。评论回复列表、DASH 音视频轨下载、通用网格骨架语义及窄多窗 `wholeSetFits=false` 的替代入口仍留待后续独立任务。本轮未提交或推送。

- 2026-11-29：第一百五十四轮（托盘与音乐同步未完成项补充审查）⇒
  - **首次配对与随机端口闭环**：修正 LX 首次配对误用认证消息的问题，连接消息与后续 key 重认证消息分别使用各自协议常量；随机端口启动后保存实际绑定端口并报告给客户端。真实 `MusicSyncServer` / `MusicSyncClient` 集成回归覆盖验证码首次配对、签发 key 后重认证与设备去重。
  - **远端覆盖统一走控制器边界**：新增 App 作为 LX 服务端时的公开远端列表/不喜欢覆盖入口，与客户端共用 coordinator 的静默写入、持久化成功检查、回显抑制、dirty 保留和基线更新流程。服务端不再直接替换列表存储或写不喜欢 preference；远端删除规则时同步清理本地 metadata，避免 `lxRules` 复活已删除规则。
  - **同步竞态与可靠性补齐**：列表与不喜欢分别维护 MD5 基线和 dirty revision；持久化成功后才推送，同事件循环合并。远端应答失败保留 dirty，飞行中的新编辑再次补推，overwrite revision 阻止旧应答污染新基线，失败覆盖不成为基线，epoch/reset 丢弃迟到连接事件；即使旧覆盖跨重连结束，也会重新调度当前连接上的 dirty 编辑。
  - **音乐后台托盘只有一个发布者**：模块壳持续挂载的 `MusicNowPlayingBar` 发布 `music-player`，沉浸式播放页只复用可见底栏并显式 `publishTray: false`，避免两处注册覆盖 executor。上一曲、播放/暂停、下一曲、静音、显示播放器、打开队列和关闭均按窗口内会话执行；队列请求每窗 override，两个可见底栏原子消费一次请求。
  - **自动跳过边界补齐**：不喜欢和播放错误的跳过身份由单纯 track key 改为 `(track key, queue index)`，同一歌曲在另一合法队列位置不被误判为重复跳过；超过当前队列长度后停止并保留队列，避免死循环。
  - **配置、状态与主要文件**：未新增持久化配置、Slang key 或第三方依赖；沿用每窗播放器、导航和队列 request ProviderScope，远端覆盖状态仍由同步 coordinator 管理。修改 `modules/music/controller/sync/{music_sync,music_sync_server,music_sync_client}.dart`、`modules/music/controller/library/music_dislikes.dart`、`modules/music/controller/playback/music_playback.dart`、`modules/music/widgets/music_now_playing_bar.dart`、`modules/music/pages/music_player_page.dart`、`layouts/app_layout.dart`、`test/music/{music_library_sync_mutations_test,music_sync_test}.dart` 与本台账。共享工作区同文件其他并行改动保留且不纳入本轮结论。
  - **验证**：最终三个同步/回归文件单文件格式检查为 0 changed；App `dart analyze lib test` 为 **No issues found**；聚焦回归 `music_library_sync_mutations_test.dart` **23/23**、`music_sync_test.dart` **33/33**、`tray_playback_test.dart` **9/9**，合计 **65/65**。本轮源码 scoped `git diff --check` 无空白错误；最终树全量 App `flutter test` **1435/1435 All tests passed**。
  - **多平台与限制**：托盘能力仅限桌面，其他修改沿用现有桌面、平板、手机与 TV 共用实现及浅色/深色主题。未构建、未截图或运行 App UI，未验证原生托盘菜单视觉、真实多窗点击、真实 LX 网络同步与录制停止确认；无 controller 级 stale-generation 覆盖中断和 skip key+index 运行时测试，也无真实 Provider 装配下的服务端远端覆盖集成测试。recent/favourites/playlists 三次写入仍非单事务，generation 变化只能阻止后续写入，不能回滚已成功写入；离线 pending outbox 仍仅存在进程内存。音乐下载恢复仍需仓外 media_core resolver restoration，评论回复列表与 DASH 音视频轨下载仍为独立后续任务。本轮未提交或推送。

- 2026-11-29：第一百五十五轮（LX 协议互通与服务端并发写入收口）⇒
  - **RPC 调用身份与方法路由分离**：依据 `message2call@0.1.3` 源码核对，LX 请求的唯一 event name 与真实方法 path 是两个字段；PureLive 不再把调用 ID 当方法名，也不再发送空 path。客户端和服务端发送调用均显式携带 `methodName`，接收 push/handler 均按 path 的末段分发，应答仍回传原 event name。回归直接断言 `[0, name, [method], args, callbacks]`，消除真实 LX 握手报 `getEnabledFeatures_<id> is not defined` 和后续推送无法路由的阻断点。
  - **错误帧恢复 LX 字符串协议**：`message2call` 的失败帧使用 `err.message` 字符串，PureLive 原先把错误编码成 `{message: text}`，LX 侧会丢失为 `[object Object]`。普通 RPC、异步 handler 和 callback 失败现统一发送字符串错误，同时继续兼容读取旧的 `{message: …}` 入方向错误；服务端 push 失败测试同步改为断言真实错误文本。
  - **服务端远端写入统一串行**：连接握手、远端列表覆盖和远端不喜欢覆盖进入同一 `_remoteWriteTail` 队列，不再使用只保护握手的 `_syncingClientId` 或只保护列表的 `_applyingRemote`。单个 action 失败只向该请求返回错误，队列尾捕获异常后继续执行后续 action；真实三客户端回归用两个阻塞 gate 验证两个覆盖不会重叠执行。
  - **覆盖期间真实本地编辑不丢**：远端队列非空时本地列表变更只置 `_localListChangesPending`，不抢先广播可能被远端覆盖的中间快照；最后一个 action 完成后读取最新列表快照补推。三客户端回归验证最终顺序严格为 `first → second → local`，并确认观察客户端保持连接。
  - **不喜欢快照持久化进入成功边界**：`syncDislikeRules()` 不再只返回统一后的规则字符串，而是先通过控制器静默持久化，写入返回 false 时抛错且不继续作为成功快照。回归验证快照落盘且不会触发本地编辑通知；当前 StoragePrefs 测试基础设施无法直接注入写失败，因此失败分支仍只有生产检查而非专门失败注入测试。
  - **真实 Provider 装配闭环**：App 作为 LX 服务端时，远端列表与不喜欢覆盖统一委托 `musicSyncProvider.notifier.applyRemoteListData/applyRemoteDislikeRules`，复用客户端的静默写入、持久化检查、回显抑制和 dirty 保留。新增真实 Provider、HTTP 认证、WebSocket、MusicSyncClient 与服务端集成回归，确认客户端覆盖后 `musicRecentProvider` 实际更新，而不是只验证自定义 server callback。
  - **配置、状态与主要文件**：未新增持久化配置、Slang key、Provider 或第三方依赖；同步 coordinator、远端写队列和每窗播放器/托盘边界保持分离。修改 `modules/music/controller/sync/{music_sync_wire,music_sync_client,music_sync_server,music_sync}.dart`、`test/music/{music_library_sync_mutations_test,music_sync_test,music_sync_server_provider_test,music_sync_server_test}.dart` 与本台账。`music_library_sync_mutations_test.dart` 为本轮未跟踪新增文件；共享工作区同文件其他并行改动保留且不纳入本轮结论。
  - **验证**：所有本轮修改 Dart 文件仅做单文件格式化；App `dart analyze lib test` 为 **No issues found**；四个同步测试文件聚焦回归合计 **76/76 All tests passed**，包含协议路由、字符串错误、串行覆盖、延迟补推、真实 Provider 装配和快照持久化。第一次全量测试唯一失败是旧断言仍把字符串错误当 Map，更新为 LX 真实协议后重跑；最终全量 App `flutter test` **1439/1439 All tests passed**。跟踪修改路径 scoped `git diff --check` 无空白错误。
  - **多平台与限制**：修改位于桌面 LX 同步服务和共享音乐数据边界，不新增 UI、主题 token 或平台分支；桌面、平板、手机和 TV 现有布局及浅色/深色主题不受影响。未构建、未截图或运行 App UI，未连接真实 LX Desktop 成品做网络互通验收，也未验证真实托盘、多窗点击和录制停止。recent/favourites/playlists 仍是三次独立写入而非单事务，generation 变化只能阻止后续写入，不能回滚已成功写入；离线 pending outbox 仍仅存在进程内存，服务端 action 失败后继续执行缺少独立聚焦回归，音乐自动跳过仍无 controller 级运行时测试。音乐下载恢复仍需仓外 media_core resolver restoration，评论回复列表与 DASH 音视频轨下载仍为独立后续任务。本轮未提交或推送。

- 2026-11-29：第一百五十六轮（同步覆盖数据保护与托盘剩余项复核）⇒
  - **托盘与跨窗控制复核持平**：重新核对 tray registry、每窗 binding、菜单装配、源窗口能力检查和目标窗口消息接收，确认播放会话按稳定 ID 注册，跨窗命令携带 typed action 与 session ID，两端均校验 view/session、支持动作和 disabled 状态；本轮未发现新的高置信托盘缺陷，也未改动托盘文件。
  - **错误整包不再清空音乐数据**：客户端控制器和 App 服务端都在写入前校验整包边界，列表覆盖必须是 Map，不喜欢规则覆盖必须是 String；错误形状抛 `FormatException`，不再被解码为空列表或空规则。列表 Map 内部部分字段仍沿用原有宽容解码，不扩大本次修复范围。
  - **未知方法不再假成功**：服务端收到未注册 push 时返回 `${methodName} is not defined` 的错误帧，而不是成功应答；客户端诊断同步改为真实路由方法名，不再泄露唯一 call ID 当作方法名，应答 event name 仍保持原协议身份。
  - **失败覆盖不阻塞后续写入**：真实双客户端回归先发送错误列表/不喜欢载荷并断言 RPC 失败，再由另一客户端发送合法覆盖；最终只记录合法快照，证明错误 action 不会进入存储、不会广播，也不会毒化既有远端写队列。
  - **配置、状态与主要文件**：未新增配置、Slang key、Provider 或依赖；校验放在同步控制器/服务端网络边界，持久化、回显抑制和每窗播放器状态保持原边界。修改 `modules/music/controller/sync/{music_sync,music_sync_client,music_sync_server}.dart`、`test/music/{music_library_sync_mutations_test,music_sync_test,music_sync_server_test}.dart` 与本台账；`music_sync_server_provider_test.dart` 本轮只复验未修改。
  - **验证**：仅格式化本轮六个 Dart 文件；App `dart analyze lib test` 为 **No issues found**。逐文件复验 `music_sync_server_test.dart` **16/16**、`music_library_sync_mutations_test.dart` **25/25**、`music_sync_test.dart` **37/37**、`music_sync_server_provider_test.dart` **2/2**，合计 **80/80 All tests passed**；完整 App `flutter test` **1443/1443 All tests passed**。本轮跟踪修改路径 scoped `git diff --check` 无空白错误。
  - **多平台与限制**：修复位于共享音乐同步数据边界，无 UI、主题或平台分支变更，桌面、平板、手机和 TV 布局及浅色/深色主题不受影响。未构建、未截图或运行 App UI，未连接真实 LX Desktop 成品，未验证原生托盘、真实多窗点击和录制停止。recent/favourites/playlists 仍是三次独立写入，generation 变化不能回滚已成功写入；离线 pending outbox 仍仅在进程内存，StoragePrefs 写失败注入、音乐自动跳过 controller 运行时测试仍待补。音乐下载恢复仍需仓外 media_core resolver restoration，评论回复列表与 DASH 音视频轨下载仍为独立任务。本轮未提交或推送。

- 2026-11-29：第一百五十七轮（同步服务停机队列与音乐库原子覆盖收口）⇒
  - **托盘与跨窗控制复核持平**：再次核对模块托盘发布者、每窗播放器与队列 request、源窗口能力门控和目标窗口 typed command 接收；未发现新的高置信缺陷，本轮未改托盘或窗口控制代码。
  - **停机不再执行旧会话排队写入**：`stop()` 先使会话 generation 失效并停止接受新远端写入，等待已进入队列的 active action 完成，旧 generation 的 queued action 则跳过；迟到的 WebSocket upgrade 与 socket callback 不能注册进重启后的新会话。新增确定性回归阻塞首个写入、再排队第二个写入并停止服务，修复前实际执行 2 次，修复后只执行已接受的 1 次。
  - **音乐三列表改为单事务覆盖**：远端列表覆盖与 `.lxmc` 导入共用 `replaceMusicLibraryLists()`，通过 `StoragePrefs.setPrefs` 一次写入 recent、favourites、playlists；任一编码或存储失败不再留下部分提交。recent 数量上限与 playlist position 归一化保留，持久化成功后才更新 Provider；等待存储期间发生的本地编辑通过 Notifier 内部身份检查保留，不被旧远端快照覆盖。
  - **事务回归使用正确观察面**：直接监听 `StorageStores.instance.changes`，断言三个列表键只出现在同一个 `StorageChange` 中，避免 `StoragePrefs.watch()` 按键拆分事件造成假失败；同时复验真实 Provider 状态与 LX 服务端装配集成。
  - **配置、状态与主要文件**：未新增配置、Slang key、Provider 或依赖；会话生命周期留在同步服务端，原子持久化留在共享音乐库辅助函数，Riverpod 状态提交仍由各 Notifier 负责。修改 `modules/music/controller/sync/{music_sync,music_sync_server}.dart`、`modules/music/controller/library/{music_library,music_playlists}.dart`、`test/music/{music_library_sync_mutations_test,music_sync_test}.dart` 与本台账；`music_sync_server_test.dart`、`music_sync_server_provider_test.dart` 本轮只复验未修改。
  - **验证**：仅格式化本轮六个 Dart 文件；App `dart analyze lib test` 为 **No issues found**。四个同步文件聚焦回归合计 **82/82 All tests passed**；完整 App `flutter test` **1445/1445 All tests passed**。本轮修改路径 scoped `git diff --check` 无空白错误。
  - **多平台与限制**：修复位于共享音乐同步与持久化边界，无 UI、主题 token 或平台分支变更，桌面、平板、手机与 TV 现有布局及浅色/深色主题不受影响。未构建、未截图或运行 App UI，未连接真实 LX Desktop 成品，未验证原生托盘、真实多窗点击和录制停止；StoragePrefs 写失败注入、音乐自动跳过 controller 运行时测试仍待补。离线 pending outbox 仍仅在进程内存；音乐下载恢复仍需仓外 media_core resolver restoration，评论回复列表与 DASH 音视频轨下载仍为独立任务。本轮未提交或推送。

- 2026-11-29：第一百五十八轮（音乐库写入顺序、LX 元数据与录制退出收尾）⇒
  - **音乐库本地写入统一串行**：recent、favourites、playlists 的编辑和远端三列表原子覆盖进入同一条 Future 写队列；action 到达队首时才读取最新状态，存储成功后才提交 Provider。较早的慢写不再覆盖较晚的远端快照，单个 action 失败也不会毒化后续写入。`.lxmc` 导入直接提交自身 Notifier 状态，移除读取自身 Provider 造成的 Riverpod 自依赖。
  - **LX 歌单元数据完整往返**：出站列表 DTO 保留 `source`、`sourceListId`、`createdAt` 和 `locationUpdateTime`，入站恢复这些字段；时间断言按同一时刻比较，兼容 UTC 毫秒还原为本地 DateTime 表示的既有行为。普通同步的部分载荷宽容解码保持不变。
  - **`.lxmc` 破坏性导入改为严格边界**：`defaultList`、`loveList`、`userList` 必须是列表，用户歌单必须含非空 String id、String name 和列表 `list`，每首歌必须可解码；任一项失败即在任何写入前返回 null，不再静默过滤坏歌后报告成功。有效导入仍按既有规则合并歌单、替换 recent/favourites，并保留数量上限与位置归一化。
  - **录制停止与退出等待完整收尾**：新增 `RecorderEngine.settle()`，停止全部活动捕获并循环等待停止动作新产生的 join/transcode/archive 任务，直到最终状态写入完成；重复停止复用同一 in-flight Future，后端自行终止也纳入等待。托盘“全部停止”和桌面退出均等待 settle，退出顺序固定为关闭房间窗口 → 录制收尾 → 关闭 StorageStores，避免 active 列表已空但后台转码仍在写库时提前关存储。
  - **确定性录制回归**：新增 `test/live/recording_settle_test.dart`，用临时目录内已有合并文件避免真实 FFmpeg，以门控 JsonStore 阻塞最终 `postProcessing: false` 写入；断言 settle 在门打开前不完成，释放后最终路径和仓库状态均已提交。修复前测试因缺少 `settle()` 与测试目录注入接口编译失败，修复后通过。
  - **配置、状态与主要文件**：未新增持久化配置、Slang key、Provider 或第三方依赖；写队列是进程内运行时状态，录制目录注入仅用于测试，生产仍读取 `appPathsProvider.recordings`。修改 `modules/music/controller/library/{music_library,music_playlists}.dart`、`modules/music/controller/sync/music_sync_data.dart`、`modules/live/recorder/engine/recorder_engine.dart`、`app/windows/tray/desktop_tray_controller.dart`、`app/windows/shell/desktop_shell_wiring.dart`、`test/music/{music_library_sync_mutations_test,music_sync_test,music_playlists_test}.dart`、`test/live/recording_settle_test.dart` 与本台账；`music_library_sync_mutations_test.dart` 与 `recording_settle_test.dart` 为本轮未跟踪新增文件，另外两个音乐测试为既有文件扩充；共享工作区同文件其他并行改动保留且不纳入本轮结论。
  - **验证**：仅格式化本轮十个 Dart 文件；App `dart analyze lib test` 最终为 **No issues found**。录制、托盘与三个音乐文件聚焦回归合计 **84/84 All tests passed**；完整 App `flutter test` **1450/1450 All tests passed**。本轮修改路径 scoped `git diff --check` 无空白错误。
  - **多平台与限制**：音乐修复位于共享数据边界，录制修复主要影响桌面托盘和退出；无 UI、主题 token 或平台布局分支变更，现有桌面、平板、手机与 TV 布局及浅色/深色主题不受影响。未构建、未截图或运行 App UI，未验证原生托盘、真实多窗点击、真实 LX Desktop 网络同步和真实 FFmpeg 录制退出。离线 pending outbox 仍仅在进程内存；音乐下载恢复仍需仓外 media_core resolver restoration，评论回复列表与 DASH 音视频轨下载仍为独立任务。本轮未提交或推送。

- 2026-11-29：第一百五十九轮（跨模块功能正确性与恢复链路审查）⇒
  - **备份恢复补齐遗漏偏好**：为 `playback.floatWindow`、虎牙关注 UP 与搜索历史、音乐不喜欢曲目详情和同步规则、托盘录制退出确认补充 typed backup 条目；恢复后同时失效虎牙历史 Provider 和音乐库变更通知 Provider，避免界面仍是旧快照。备份捕获/恢复回归验证新增字符串与布尔值原样往返。
  - **LX 空闲连接与歌曲身份**：任意合法 WebSocket 帧（含裸 `ping`）都会重置 60 秒空闲计时器，短超时注入回归证明持续心跳不会被误判断线；最近播放和队列自动定位改用 `sourceId:id`，不同站点相同歌曲 ID 不再互相覆盖或错误跳转。
  - **虎牙下载恢复单车道**：恢复多个暂停任务时只启动一个 running 行；删除当前 running 行后，无论是否同时删除文件，都会继续最早的 queued 行。新增 resolver Provider 作为网络边界测试 seam，生产仍读取真实虎牙 API，未新增依赖。
  - **Bilibili 投屏与评论边界**：DASH、空地址和仅视频轨地址不再显示投播按钮或进入 DLNA；首页评论为空但 `hasMore=true` 时仍显示加载更多，不再被空状态遮住。投播 URL 选择逻辑有独立回归。
  - **红果与模块播放设置**：显式选择剧集只应用同一 `episodeVid` 的保存进度，路由指定秒数仍优先；红果下载页设置入口先切到设置主导航再开子页，桌面原位面板不再吞掉跳转。IPTV、虎牙、B 站、红果的音量和控件自动隐藏读写各自模块 Provider，新模块首次读取继承旧共享音量，直播和音乐保持原共享行为。
  - **IPTV 与录制时序**：首次节目单回放在 `_open()` 即标记已消费，返回直播后重新进入不会重复播放同一回放；录制平台检查返回后重新验证启用状态、当前时间窗与 rearm 约束，跨过结束时间的迟到响应不能启动录制，同一窗口也不能重复武装。
  - **配置、状态与主要文件**：本轮仅补齐既有备份键与模块播放键的读写，不新增 Slang key、第三方依赖或主题 token；Huya resolver 是测试装配点，录制窗口校验是纯函数。修改 `features/backup/document/backup_settings.dart`、`app/providers/settings/settings_refresh.dart`、`features/settings/{playback/module_playback_settings,panes/playback_panes,surface/settings_search}.dart`、`modules/music/controller/{sync/music_sync_client,playback/music_playback}.dart`、`modules/music/widgets/music_queue_panel.dart`、`modules/huya/controller/huya_downloads.dart`、`modules/vod/{widgets/vod_media_source,pages/vod_video_page}.dart`、`modules/hongguo/pages/{hongguo_player_page,hongguo_downloads_page}.dart`、`modules/iptv/pages/iptv_play_page.dart`、`modules/live/recorder/engine/recording_monitor.dart`、八个对应测试文件与本台账；`test/live/recording_monitor_test.dart` 为新增文件。共享工作区同文件其他并行改动保留且不纳入本轮结论。
  - **验证**：仅格式化本轮 23 个 Dart 文件；App `dart analyze lib test` 最终为 **No issues found**。十个聚焦文件 **120/120 All tests passed**，LAN scope 测试另复验 **6/6**，音乐同步整文件单独复验 **40/40**，设置搜索 **11/11**；偏好清单护栏通过（414 prefs keys、385 backup entries、140 invalidations）。首次全量测试暴露新增托盘偏好未登记为本机设备项，已修正 scope 回归；音乐同步挂起未在单独文件复现，随后单独运行完整 App `flutter test` **1460/1460 All tests passed**。本轮修改路径 scoped `git diff --check` 无空白错误。
  - **多平台与限制**：修复沿用现有 desen_ui、主题 token 和桌面/平板/手机/TV 共用布局，未重排直播菜单或设置。未构建、未截图或运行 App UI，未验证真实 DLNA 投屏、真实 LX Desktop 网络同步、真实虎牙下载、真实录制跨窗和桌面设置跳转；Bilibili 空评论分页、红果剧集进度/导航与 IPTV 回放交接缺少专门页面 Widget 回归。音乐下载恢复仍需仓外 media_core resolver restoration，评论回复列表与 DASH 音视频轨下载仍为独立后续任务。本轮未提交或推送。

- 2026-11-30：第一百六十轮（跨模块状态竞态、媒体迟到响应与删除边界）⇒
  - **音乐库写入与歌曲身份**：不喜欢编辑、远端规则替换和 LAN 批量修改进入统一写队列，读取、计算、持久化与 Provider 提交不再被并发编辑穿插；LX 合并和 addToTop 去重改用 `(source, id)`，不同音源同 ID 歌曲同时保留。歌单替换到已有目标歌曲只保留一份；创建和导入歌单使用时间戳加安全随机后缀，修复 Windows 连续创建时微秒 ID 碰撞。播放重置说明按真实默认值改为 128K、新歌排顶部。
  - **录像删除与场次保护**：磁盘库允许删除已保存的当前 take，保留任务行并标记文件已删除；正在录制或正在合并的 take 仍拒绝删除。直播间录制面板删除后重读当前任务并核对 `startedAt` 与路径归属，旧扫描快照不会污染新场次。
  - **红果自动重试闭环**：全部暂停会取消已排定重试但保持 failed 状态；关闭重试、降低次数或改变等待时间都会取消并重排 Timer，回调再次读取最新上限。取消和重排后立即发布状态，页面不再显示已失效的等待重试。
  - **跨页面迟到响应**：IPTV 翻页同时校验订阅源、分组、范围和查询；虎牙旧榜单失败不再污染新榜单；Bilibili 旧字幕失败不再清掉新选字幕。IPTV 小窗展开保留频道和当前回放节目身份，回到页面时不再退化为直播流。
  - **配置、状态与主要文件**：未新增持久化配置、Slang key、Provider 或依赖；写队列和重试 Timer 均为既有运行时状态。修改 `modules/hongguo/controller/hongguo_downloads.dart`、`modules/live/recorder/data/recording_library.dart`、`modules/live/recorder/pages/recorder_library_pane.dart`、`modules/live/room/chat/room_record_tab.dart`、`modules/music/controller/library/{music_dislikes,music_playlists}.dart`、`modules/music/controller/sync/music_sync_data.dart`、`features/lan_sync/data/music_library_sync.dart`、`modules/iptv/controllers/iptv_controller.dart`、`modules/iptv/pages/iptv_play_page.dart`、`modules/huya/controller/huya_video.dart`、`modules/vod/pages/vod_video_page.dart`、音乐中英文 i18n 与生成翻译、六个聚焦测试文件及本台账；`test/live/recording_library_delete_test.dart` 为本轮新增文件。共享工作区同文件其他并行改动保留且不纳入本轮结论。
  - **验证**：仅格式化本轮触碰的单个 Dart 文件；六个聚焦文件 **125/125 All tests passed**；完整 App `flutter test --reporter expanded` **1475/1475 All tests passed**；`dart analyze lib test` 最终为 **No issues found**；偏好清单通过（414 prefs keys、385 backup entries、140 invalidations）；本轮路径 scoped `git diff --check` 无空白错误。
  - **多平台与限制**：修复位于共享状态、数据和播放页边界，无主题 token 或平台布局分支变更，现有桌面、平板、手机和 TV 布局及浅色/深色主题不受影响。未构建、未截图或运行 App UI，未验证真实 LX Desktop 同步、真实录制/删除、自动重试倒计时和多窗播放。IPTV 小窗展开与 Bilibili 字幕迟到失败仍缺专门页面 Widget 回归；音乐下载恢复、评论回复和 DASH 音视频轨下载仍为独立后续任务。本轮未提交或推送。

- 2026-11-30：第一百六十一轮（IPTV、直播状态与下载生命周期收口）⇒
  - **IPTV 失效订阅源筛选自动归一**：删除当前选中的订阅源后，频道控制器把不存在的 `playlistId` 清为 `null`，立即恢复完整频道列表；翻页请求同时核对订阅源身份，切换筛选后迟到的下一页不能覆盖新列表。
  - **直播刷新不能复活已取消关注**：关注仓库新增仅更新既有条目模式，刷新和开播检测在写回前重新核对当前关注集合；刷新途中取消关注的房间不会重新入库，也不会触发开播提醒或进入新鲜状态列表。
  - **搜索范围切换使旧请求整体失效**：搜索 Provider 重建时同时递增搜索、建议和填充代次并取消旧传输。仅切换平台范围也会清空旧查询，旧搜索和无法取消的建议接口迟到响应均不能写回新范围。
  - **红果下载队列按真实运行数占用车道**：删除运行中任务后，无论停止动作成功或失败都会继续泵入下一任务；每次泵入先扣除已有 running 行，再填充空余车道，重复触发设置刷新或提高并发上限不会超开，也不会在该补一条时漏启动。预期暂停/删除停止不再记成真实下载失败。
  - **壁纸传输按代次和 worker 隔离**：网络下载增加 generation、response 与 worker 生命周期记录；暂停只保留 `.part`，删除先使旧 worker 失效并等待退出再清理。流正常关闭不再被误判为完整下载，暂停后立即恢复会等待旧流结束后再写同一 `.part`，旧 worker 也不能删除新响应或新代次状态。
  - **配置、状态与主要文件**：未新增持久化配置、Slang key、Provider、第三方依赖或主题 token；新增状态均为下载队列进程内运行时状态。修改 `modules/iptv/controllers/iptv_controller.dart`、`modules/live/favorites/data/follow_repository.dart`、`modules/live/search/search_controller.dart`、`modules/hongguo/controller/hongguo_downloads.dart`、`app/background/library/wallpaper_download_queue.dart`、对应五个测试文件与本台账；`test/app/background/wallpaper_download_queue_test.dart` 为本轮新增文件。共享工作区其他并行改动保留且不纳入本轮结论。
  - **验证**：五个聚焦测试文件 **59/59 All tests passed**；App `dart analyze lib test` 为 **No issues found**；偏好清单通过（414 prefs keys、385 backup entries、140 invalidations）；本轮路径 scoped `git diff --check` 与新增壁纸测试的空基线检查无空白错误。完整 App `flutter test --no-pub --concurrency=1` **1483/1483 All tests passed**。
  - **多平台与限制**：修复位于共享状态、下载数据和文件边界，无 UI、主题 token 或平台布局分支变更，现有桌面、平板、手机和 TV 布局及浅色/深色主题不受影响。未构建、未截图或运行 App UI，未验证真实网络下载、暂停/删除/立即恢复、文件系统失败、多窗和桌面托盘。录制监视器复用旧查询的静态疑点尚未找到安全Resolver注入点，本轮未扩展外部 media_core 或下载恢复边界；评论回复和 DASH 音视频轨下载仍为独立后续任务。本轮未提交或推送。

- 2026-11-30：第一百六十二轮（下载完整性、队列取消与录制身份收口）⇒
  - **下载完成必须有完整字节**：壁纸与更新安装包在发布最终文件前校验已知 `content-length`；仅未压缩或 `identity` 响应要求实际接收字节一致，避免把 gzip/br 的压缩长度与解压字节误比较。正常关闭但字节不足的响应显示失败并删除 `.part`，不再被当成完整下载。
  - **更新包与回放取消可收尾**：更新请求使用 `CancelToken`，连接尚未返回时取消也能中止；响应打开后及最终 rename 前后重新检查取消/销毁状态，迟到的取消不发布安装包。回放流迟到 chunk 不再从 `Stream.listen` 回调抛异常，取消 Future 能完成、subscription 能释放，partial 文件按既有失败路径清理。
  - **回放正常结束也校验完整性**：回放每个响应在 `onDone` 重新检查取消状态和未编码响应的已知 `content-length`，短响应或取消后直接结束的流不能发布残片；全部字节已经写入后、最终 `sink.close()` 门控期间才到达的取消仍保留完整文件，维持原有关闭提交边界。
  - **录制迟到流与中断恢复按身份隔离**：自动开播检查同时核对任务 id、平台、房间和清晰度，房间或清晰度已编辑的旧流不能启动新订阅；无关编辑不会误拒绝仍有效的流。中断恢复在 finalize 后重读任务，已删除的任务不会复活，同 id 的新场次也不会被旧快照改回 waiting，仍存活的非 IPTV 任务保留 finalize 期间的编辑并恢复。
  - **VOD 与虎牙下载释放真实车道**：入队时把队列中尚未落盘的 `filePath` 也计入同名文件预留；resolver 等待可由暂停、全部暂停、删除和 dispose 通过每次 run 独立的取消信号中止，迟到 resolver 错误不逃逸。VOD 恢复操作增加任务/队列代次，等待旧 worker 时较新的暂停或删除优先；删除还覆盖 run Future 已完成、worker 注册项尚未移除的短窗口。虎牙重复泵入前先检查已有 running 行。
  - **音乐下载队列生命周期与输出身份**：运行中的 `musicDownloadsProvider` 不再被全局设置刷新失效重建，队列继续通过自身 listener 应用并发设置，避免 `late final` 队列二次赋值和正在传输的任务被取消。应用层预留与最终去重包含目录、命名 pattern、有效歌单分组、rendition 和规范化输出路径，同一歌曲进入不同分组目录不再误判 duplicate；换源重试后新来源歌词解析失败时返回 `lyric: null`，不复用旧来源歌词。
  - **配置、状态与主要文件**：未新增持久化配置、Slang key、第三方依赖或主题 token；新增取消信号、操作代次和路径预留均为进程内运行时状态。修改 `app/background/library/wallpaper_download_queue.dart`、`features/version/update_download.dart`、`modules/live/recorder/engine/recording_monitor.dart`、`modules/live/archive/archive_replay_download.dart`、`modules/vod/controller/{vod_download,vod_downloads}.dart`、`modules/huya/controller/huya_downloads.dart`、`modules/music/controller/library/music_downloads.dart`、`app/providers/settings/settings_refresh.dart`、`tool/check_prefs_manifest.ps1`、七个对应测试文件与本台账；本轮触及的未跟踪测试文件为壁纸、录制、回放、更新和音乐下载五个文件。共享工作区其他并行改动保留且不纳入本轮结论。
  - **验证**：七个聚焦测试文件 **63/63 All tests passed**，其中回放文件 **8/8 All tests passed**；App `dart analyze lib test` 为 **No issues found**；偏好清单通过（414 prefs keys、385 backup entries、139 invalidations），音乐下载队列以有理由的生命周期例外保留，不进入全局失效列表；本轮路径 scoped `git diff --check` 与五个未跟踪测试的空基线检查无空白错误。完整 App `flutter test --no-pub --concurrency=1` **1504/1504 All tests passed**。
  - **多平台与限制**：修复位于共享下载、录制和文件边界，无 UI、主题 token 或平台布局分支变更，现有桌面、平板、手机和 TV 布局及浅色/深色主题不受影响。未构建、未截图或运行 App UI，未验证真实网络下载、文件系统失败、真实 resolver 换源、录制 finalize 和多窗播放。更新包最终 rename 前后的极小取消窗口已加源码守卫，但没有注入可延迟 rename 的测试钩子，故无独立确定性回归；现有三条更新 Widget 回归覆盖连接前取消、传输中取消和短响应。音乐下载恢复、评论回复和 DASH 音视频轨下载仍为独立后续任务。本轮未提交或推送。

- 2026-11-30：第一百六十三轮（Windows 托盘点击事件闭环与启动失败清理）⇒
  - **右键菜单从安装变为打开**：`TrayHost` 增加 `openMenu()` 契约，`TrayManagerHost` 通过 legacy facade 的 `popUpContextMenu()` 打开已安装原生菜单。Windows/Linux 右键事件先刷新当前模块菜单再显式打开，不再只重建菜单后等待系统自动弹出；右键不恢复或聚焦窗口，macOS 保持菜单栏原有交互。
  - **左键恢复不信任缓存可见状态**：Shell 已认为 visible 时仍执行 `window.show()`，恢复空闲状态与活动计时并刷新托盘，覆盖窗口已显示但失焦、被遮挡或最小化的缺口；其他可见状态策略不变。MultiView 宿主在最小化时先 `restore()` 再显示和聚焦，避免 `show()` 对最小化窗口无效，也避免把最大化窗口误恢复为普通尺寸。
  - **启动中断销毁孤儿托盘**：`startDesktopShell()` 启动失败时释放 listener、取消 Shell 订阅并销毁已创建的 tray，防止菜单创建或图标刷新失败后留下无人处理的原生状态栏图标。
  - **原生点击回归**：新增桌面宿主测试，覆盖 legacy 左键/右键到 pointer stream、菜单选择到 selection stream、安装后 popup 次数；Shell 回归覆盖 visible-but-unfocused 左键仍调用 show、右键刷新并 popup 且不 reveal。两条 Shell 回归在修复前分别得到空调用列表与缺少 openMenu 的调用列表，修复后通过。
  - **配置、状态与主要文件**：未新增持久化配置、Slang key、Provider、依赖或主题 token；新增方法属于既有窗口/托盘宿主契约，最小化判断直接读取 MultiView 插件状态。修改 `packages/live_shell/lib/src/{tray/tray_host,shell/desktop_shell}.dart`、`packages/live_shell/test/{desktop_shell,idle_watcher}_test.dart`、`packages/live_shell_desktop/lib/src/{tray_manager_host,multiview/multi_view_window_host}.dart`、`apps/pure_live/lib/app/windows/shell/desktop_shell_wiring.dart` 与本台账；`packages/live_shell_desktop/test/tray_manager_host_test.dart` 为本轮新增未跟踪测试。共享工作区同文件其他并行改动保留且不纳入本轮结论。
  - **验证**：仅格式化本轮触碰的单个 Dart 文件；Shell `dart test` **153/153 All tests passed**，桌面包 `flutter test --no-pub --concurrency=1` **22/22 All tests passed**（含托盘宿主 3/3），App 托盘播放聚焦 **9/9 All tests passed**；两个包 `dart analyze lib test` 与 App `dart analyze lib test` 均为 **No issues found**；偏好清单通过（414 prefs keys、385 backup entries、139 invalidations）；本轮路径 scoped `git diff --check` 与新增托盘宿主测试的空基线检查无空白错误。完整 App `flutter test --no-pub --concurrency=1` **1504/1504 All tests passed**。
  - **多平台与限制**：托盘修复仅改变 Windows/Linux 点击行为与桌面启动清理，不改变页面布局、主题或手机/TV 交互。未构建、未截图或运行 App UI；原生 `TrackPopupMenu` 是否实际显示、真实多窗左键恢复/聚焦和启动失败后的托盘图标清理仍待 Windows 真机验收。用户原生日志只证明原生点击到达 nativeapi，不能单独证明 Dart listener、菜单 popup 或多窗 view id 路由全部成功，故不宣称已确认用户机器上的唯一根因。本轮未提交或推送。

- 2026-11-30：第一百六十四轮（桌面高窄窗直播间沉浸化，控制栏不动）⇒
  - **只改桌面宽 `<600` 的房间表面**：Windows/macOS/Linux 高窄窗改用独立连续黑底舞台，移除页面 AppBar、外层 SafeArea、普通主题画布、分割线和独立聊天标题；房间身份、返回、关注与更多交给播放器既有顶部胶囊。宽桌面、平板、TV 和手机既有分支不变，也不把手机横持侧栏、竖屏满铺或手机全屏权限下放给桌面窄窗。
  - **真实比例与聊天分区**：舞台高度由真实媒体比例、窗口可用高度、键盘与 composer 预算共同决定；下方保留深色最近消息区和唯一沉浸 composer。底部弹幕模式使用 `RoomDanmakuStrip(onVideo: true)`，其他模式保留黑色消息区与展开聊天入口；完整聊天以覆盖层打开，复用共享 `RoomChatPanel` 且 `showComposer: false`。
  - **控制栏零改动**：本轮没有编辑 `player_surface_control_bar.dart`，没有增删、重排或简化播放控件；仅让页面把既有 `danmakuBelowPicture` 与顶部胶囊参数接到桌面窄窗分支。工作区内该控制栏文件已有的其他未提交差异保留，不纳入本轮结论。
  - **配置、状态与主要文件**：未新增持久化配置、Slang key、Provider、依赖或主题 token；复用页面既有的聊天覆盖与表情展开状态。修改 `apps/pure_live/lib/modules/live/room/page/room_page.dart`、`room_page_layouts.dart`、`docs/ui-responsive-design.md` 与本台账。共享工作区其他并行改动保留且不纳入本轮结论。
  - **验证**：App `dart analyze lib` 为 **No issues found**；四个聚焦测试文件 `room_layout_guard_test.dart`、`room_bottom_panel_test.dart`、`room_bar_plan_test.dart`、`danmaku_display_mode_test.dart` 共 **45/45 All tests passed**；两个本轮 Dart 文件格式检查 **0 changed**，本轮路径 scoped `git diff --check` 无空白错误；机械复核确认 `compactDesktop` 旧分支引用归零。
  - **多平台与限制**：沉浸表面固定使用 `OnVideoColors`，不随浅色、深色或自定义主题退回普通聊天配色；宽桌面、平板、TV、手机和既有菜单/设置不参与本轮布局变化。未构建、未截图、未运行 App UI；Windows/macOS/Linux 真实窄窗的视觉、键盘、安全区、聊天覆盖层、媒体比例切换和主题对比度仍待活窗口验收，静态通过不代表视觉完成。本轮未提交或推送。

- 2026-11-30：第一百六十五轮（统一设备与尺寸适配器阶段 1，页面和壳层接入）⇒
  - **事实层**：新增 `AdaptiveDeviceFacts`、`AdaptiveWindowFacts`、`AdaptiveAreaFacts`、`AdaptiveLayoutFacts`，区分设备形态/平台能力、窗口 `W`、局部容器 `C`、安全区、键盘、文字缩放和铰链。可用尺寸扣除安全区，键盘高度单独暴露，不对已经反映在 `MediaQuery.padding` 的键盘重复扣除。
  - **局部作用域**：新增 `AdaptiveLayoutScope`，通过 `LayoutBuilder` 发布每个 Widget 树的窗口和区域事实；无界轴回退窗口尺寸，sibling 窗口互不串事实，不使用全局尺寸单例，兼容 MultiView 单 Engine 多窗口。
  - **纯策略**：新增 `PageLayoutFacts` 和 `ShellLayoutFacts` resolver，保留 600/720/768/960 页面断点、整窗宽分页、底栏/侧栏切换、TV/平板例外、侧栏 200px 内容下限和 64px 折叠栏。设备形态决定交互/能力政策，几何尺寸决定布局，不把窄桌面窗口降级成手机。
  - **迁移范围**：`PageLayoutScope` 改为发布完整 `PageLayoutFacts` 并同时提供局部自适应作用域；AppShell、分区房间独立路由、VOD 搜索独立路由和 IPTV 订阅源测试统一接入。播放器控制栏视觉、动作顺序、直播菜单和设置导航均未改动；真实媒体比例、控制条宽度和播放器动作预算留待下一阶段。
  - **包选型与依赖**：核查 `flutter_screenutil_plus`、`responsive_framework`、`adaptive_navigation`、`adaptive_breakpoints`、`flutter_adaptive_scaffold` 和 `material3_layout` 后，没有包完整覆盖本项目的设备、窗口、容器、系统遮挡、铰链、能力与媒体比例组合；保留现有 `responsive_breakpoints` 断点常量，不新增依赖。
  - **配置、状态与主要文件**：未新增持久化配置、Slang key、Provider、第三方依赖或主题 token。新增 `apps/pure_live/lib/shared/layout/{adaptive_facts,adaptive_layout_scope,layout_policies}.dart`、`apps/pure_live/test/shared/adaptive_layout_test.dart`；修改 `apps/pure_live/lib/shared/layout/layout.dart`、`layouts/{app_shell,page_layout_scope}.dart`、`app/routing/router/app_router.dart`、`test/iptv/iptv_sources_page_test.dart`、`docs/ui-responsive-design.md` 与本台账。共享工作区其他并行改动保留且不纳入本轮结论。
  - **验证**：App `dart analyze lib` 为 **No issues found**；`adaptive_layout_test.dart`、`window_breakpoints_test.dart`、`window_class_test.dart`、`room_layout_guard_test.dart`、`iptv_sources_page_test.dart` 共 **35/35 All tests passed**。只格式化本轮点名的 Dart 文件；本轮路径 scoped `git diff --check` 无空白错误。未重跑 App 全量测试。
  - **多平台与限制**：策略覆盖 phone/tablet/desktop/TV 形态和窗口/容器边界，不区分浅色、深色或自定义主题；未改变播放器或房间视觉。未构建、未截图、未运行 App UI；MultiView 多窗口真实尺寸变化、安全区、键盘、200% 文字缩放、铰链、TV D-pad、主题、真实媒体比例与控制条预算仍待运行时验收。本轮未提交或推送。

- 2026-11-30：第一百六十六轮（统一设备与尺寸适配器阶段 2，播放器事实与页面迁移）⇒
  - **统一播放事实**：扩展 `PlaybackLayout`，同时承载窗口 `W`、本地容器 `C`、可用高度 `H`、控制条内容宽 `barWidth`、真实媒体比例 `R`、设备形态和能力。窗口/容器/控制条宽度类别独立；显式容器高度优先，隐式容器使用局部安全区高度。保留 600/840 播放断点、短横屏沉浸和 `sizeLike` 关闭条件。
  - **真实媒体比例**：`RoomState` 新增 `mediaAspectRatio`，新流绑定重置旧比例，几何监听带 mounted、handle identity、有限值和 epsilon guard，并驱动全屏/PiP。媒体预览、红果、B 站视频/分季、回放和虎牙播放页同样发布几何变化，修复只改字段不触发重建和迟到几何事件污染新流的问题。
  - **迁移范围**：直播间 body、聊天列、顶部控制条、全屏方向、自动全屏竖屏判断和悬浮窗比例接入统一事实；媒体预览、红果、B 站视频/分季、回放和虎牙按真实本地容器宽决定布局。控制栏视觉、按钮顺序、直播菜单和设置导航未改；`RoomBarPlan`、`RoomPipBarPlan` 的阈值和精确宽度预算保持不变。
  - **设备能力边界**：新增 app 边界 `adaptiveDeviceProvider`，从 boot 的平台快照注入 `AdaptiveDeviceFacts`；窗口托管/PiP 动词由能力门控，不再用目标平台猜测。resolver 保持纯 Dart，不依赖 Riverpod、go_router、desen_ui 或 media_core。
  - **配置、状态与主要文件**：未新增持久化配置、Slang key、第三方依赖或主题 token。新增 `apps/pure_live/test/shared/playback_layout_test.dart`；修改 `apps/pure_live/lib/shared/player/playback_layout.dart`、`app/providers/boot/environment_providers.dart`、直播房间 controller/page/bar plan、媒体预览、红果、B 站视频/分季、回放、虎牙播放页及对应测试、`docs/ui-responsive-design.md` 与本台账。共享工作区其他并行改动保留且不纳入本轮结论。
  - **验证**：App `dart analyze lib` 最终为 **No issues found**；`playback_layout_test.dart`、`adaptive_layout_test.dart`、`room_layout_guard_test.dart`、`room_bar_plan_test.dart` 共 **50/50 All tests passed**。只格式化本轮点名的 Dart 文件；本轮路径 scoped `git diff --check` 无空白错误。未重跑 App 全量测试。
  - **多平台与限制**：策略覆盖 phone/tablet/desktop/TV 形态及窗口/容器边界，不区分浅色、深色或自定义主题；未重排控制栏或模块设置。未构建、未截图、未运行 App UI；真实媒体比例切换、多窗口尺寸变化、全屏/PiP、键盘、安全区、200% 文字缩放、TV、触控、主题和视觉验收仍待运行时完成。本轮未提交或推送。

- 2026-11-30：第一百六十七轮（统一设备与尺寸适配器阶段 3，IPTV、悬浮窗、多画面与直播间残余迁移）⇒
  - **IPTV 与悬浮播放器**：IPTV 页面和两类悬浮播放器接入 `PlaybackLayout`，IPTV 新绑定重置真实媒体比例，IPTV 与共享悬浮播放器几何监听增加 mounted、handle identity、有限值和 epsilon guard，避免迟到几何或无效比例污染当前画面。悬浮窗尺寸仍按实际裁取比例计算。
  - **多画面与顶部动作簇**：多画面保留 760/560 产品断点，Picker 停靠、头部、网格间距、方向与焦点墙预算改读本地 `C/H`。音乐、B 站视频/分季和虎牙顶部动作簇按本地容器宽与统一文字缩放事实决策，不改动作集合、顺序或原阈值。
  - **直播间残余入口**：顶栏紧凑档、聊天列、全屏方向、自动全屏、竖屏判断、手势尺寸回退和详情间距统一读取自适应事实。聊天覆盖层使用局部高度，显式 `LayoutBuilder` 继续以真实约束计算可用高度，键盘高度由统一事实提供；系统手势边缘仍使用窗口高度，避免把局部坐标与系统坐标混用。
  - **控制栏与底层边界**：没有编辑或重排 `PlayerBarRows`、`playerBarLine`、`PlayerPipChrome`、全屏方向策略或 `RoomBarPlan`/`RoomPipBarPlan`；控制条精确宽度预算、按钮顺序、直播菜单和设置导航保持不变。未新增持久化配置、Slang key、Provider、第三方依赖或主题 token。
  - **配置、状态与主要文件**：修改 `apps/pure_live/lib/modules/iptv/pages/iptv_play_page.dart`、`shared/player/floating_video.dart`、`modules/live/room/player/floating_room_player.dart`、`modules/live/multiview/multiview_page.dart`、`modules/vod/pages/{vod_video_page,vod_season_page}.dart`、`modules/huya/pages/huya_video_player_page.dart`、`modules/music/pages/music_player_page.dart`、`modules/live/room/page/{room_page,room_page_bar,room_page_layouts,room_page_lifecycle,player_surface,player_surface_gestures,player_surface_top_bar,room_details}.dart`、`docs/ui-responsive-design.md` 与本台账。共享工作区其他并行改动保留且不纳入本轮结论。
  - **验证**：仅格式化本轮点名的 16 个 Dart 文件；App `dart analyze lib` 为 **No issues found**；`playback_layout_test.dart`、`adaptive_layout_test.dart`、`room_layout_guard_test.dart`、`room_bar_plan_test.dart` 共 **50/50 All tests passed**。本轮未新增测试文件，复用阶段 1/2 的边界与房间护栏回归；未重跑 App 全量测试。
  - **多平台与限制**：迁移覆盖桌面、平板、手机和 TV 共用的尺寸/能力事实，不按 Windows/macOS/Linux 拆页面，也不区分浅色、深色或自定义主题。未构建、未截图、未运行 App UI；IPTV/悬浮窗真实媒体比例切换、多窗口尺寸变化、键盘避让、聊天覆盖层、全屏/PiP、大字体、TV、触控、主题和视觉验收仍待运行时完成。本轮未提交或推送。

- 2026-11-30：第一百六十八轮（统一设备与尺寸适配器阶段 4，残余局部页面收口）⇒
  - **局部页面迁移**：WebDAV 工具栏与配额、工具箱日志页脚、版本下载/历史页边距、设置预览和壁纸预览改读 `AdaptiveLayoutScope` 的当前区域宽度；原 560/480/600/960 断点、动作集合与顺序不变。B 站视频骨架改从统一窗口事实取尺寸，保留窗口级 gutter 语义。
  - **保留窗口语义**：AppShell/app layout、侧栏拖拽、设置导航、路由分页、下载/音乐弹窗高度、全屏壁纸预览、房间切换器、系统手势边缘及底层默认回退继续读取窗口尺寸，避免把系统坐标或壳导航误当局部容器。
  - **配置、状态与主要文件**：未新增持久化配置、Slang key、Provider、第三方依赖或主题 token。修改 `apps/pure_live/lib/features/backup/webdav/webdav_file_manager.dart`、`modules/live/toolbox/toolbox_page.dart`、`features/version/version_page.dart`、`features/settings/surface/settings_preview.dart`、`features/settings/pages/wallpaper_preview_page.dart`、`modules/vod/pages/vod_video_page.dart`、`docs/ui-responsive-design.md` 与本台账。控制栏、直播菜单和设置导航未改。
  - **验证**：仅格式化本轮点名的 6 个 Dart 文件；App `dart analyze lib` 为 **No issues found**；`playback_layout_test.dart`、`adaptive_layout_test.dart`、`room_layout_guard_test.dart`、`room_bar_plan_test.dart` 共 **50/50 All tests passed**。复用既有适配边界与房间护栏回归，未重跑 App 全量测试。
  - **多平台与限制**：迁移不区分 Windows/macOS/Linux 页面实现，也不区分浅色、深色或自定义主题。未构建、未截图、未运行 App UI；窄设置面板、预览页、大字体、多窗口、TV、触控和视觉验收仍待运行时完成。本轮未提交或推送。

- 2026-11-30：第一百六十九轮（统一设备与尺寸适配器阶段 5，活跃布局文字缩放收口）⇒
  - **统一入口**：`AdaptiveLayoutScope.textScalerOf` 从统一窗口事实读取 `TextScaler`，无作用域时回退当前 `MediaQuery`；保持 `AppTextScaler` 注入与缩放结果，不使用跨窗口全局状态。
  - **迁移范围**：VOD、红果、IPTV、音乐、直播、设置、共享网格、下载卡片和平台选择器共 39 个活跃布局文件，覆盖卡片行高、工具栏堆叠、顶部动作簇及窄内容判断；原断点和 `scale(14) > 21`、`scale(14) <= 21` 语义不变。仅保留 App 级注入、播放器底层渲染原语和两处显式 `Text.textScaler` 参数共五处直接读取。
  - **配置、状态与主要文件**：未新增依赖、持久化配置、Slang key、Provider 或状态。修改 `apps/pure_live/lib/shared/layout/adaptive_layout_scope.dart`、`test/shared/adaptive_layout_test.dart` 及上述 39 个活跃布局文件，并回填 `docs/ui-responsive-design.md` 与本台账。控制栏视觉、按钮顺序、直播菜单、设置导航、播放器预算和主题皮肤未改。
  - **验证**：仅格式化本轮点名的 41 个 Dart 文件；App `dart analyze lib` 为 **No issues found**；`playback_layout_test.dart`、`adaptive_layout_test.dart`、`room_layout_guard_test.dart`、`room_bar_plan_test.dart` 共 **51/51 All tests passed**；限定迁移路径的空白检查通过。未重跑 App 全量测试。
  - **多平台与限制**：迁移覆盖桌面、平板、手机和 TV 共用的事实入口，不按 Windows/macOS/Linux 拆页面，也不改变浅色、深色或自定义主题。未构建、未截图、未运行 App UI；大字体窄面板与卡片工具栏、多窗口、TV、触控和视觉验收仍待运行时完成。本轮未提交或推送。

- 2026-11-30：第一百七十轮（参考直播间横竖屏重排，移除右侧竖列并修复离页音频）⇒
  - **参考布局**：非 TV 房间按本地容器宽高分流；竖屏与桌面高窄窗画面满铺，返回/头像/主播名/更多叠加左上，消息与唯一 composer 在底部渐变层内。横屏与矮窗使用约 40–56dp 黑色信息条、中间画面、底部常驻消息区，不再使用被否定的固定最小底 sheet 或手机横屏右侧抽屉。TV 保留既有全屏舞台和焦点聊天列。
  - **尺寸与异常态**：`referenceRoomLandscapeBudget` 保证画面下限，极矮窗口先收信息条；竖屏按键盘、安全区、表情面板、控制条预留和消息优先级连续预算，空间不足时收起 composer。固定“这个房间只能查看消息”提示移除；右侧截图/锁定竖列移除，截图和锁定/解锁进入更多菜单，PiP/录制留在顶部动作簇。
  - **音频交接**：按用户选择保留 `floatPlay` 开启时的自动悬浮续播。普通离页、窗口关闭和悬浮交接失败路径先即时静音、再暂停，随后 close/park 或 dispose；`closeFromPage` 延迟清理带房间身份 guard 并释放 departing `AudioOwner`。悬浮层插入异常会 abort 并返回 false，使页面继续执行关闭回退，不会悬空等待。
  - **控制栏与配置**：未编辑 `player_surface_control_bar.dart`，未改底部控制栏视觉、动作顺序、`RoomBarPlan`/`RoomPipBarPlan`、直播菜单和设置导航。未新增依赖、持久化配置、Slang key、Provider 或主题 token；页面锁状态使用 `PlayerControlsLock`。旧 `RoomBottomPanel` 已无房间调用，本轮保留文件与独立测试，未扩大删除范围。
  - **文件与验证**：修改 `apps/pure_live/lib/modules/live/room/page/{room_page,room_page_layouts,room_page_compact,player_surface,player_surface_top_bar}.dart`、`more/room_more_menu.dart`、`chat/room_chat_composer.dart`、`controller/room_controller.dart`、`player/floating_room_player.dart`、`apps/pure_live/lib/shared/player/player_teardown.dart`、`apps/pure_live/test/live/room_layout_guard_test.dart` 及两份台账。App `dart analyze lib` 退出码 0，无 error/warning，仅余 29 条其他模块既有 info；四个聚焦测试文件共 **52/52 All tests passed**。仅格式化点名文件，限定路径空白检查通过。
  - **多平台与限制**：复用统一自适应事实和本地容器尺寸，覆盖桌面、平板、手机与非 TV 高窄窗；沉浸表面固定 `OnVideoColors`，不改变浅色、深色或自定义主题皮肤。未构建、未截图、未运行 App UI、未提交或推送；真实横竖屏视觉、键盘/安全区、悬浮成功与失败交接、关闭后静音、TV、大字体与主题对比度仍待活窗口验收，静态通过不代表运行时验收通过。

- 2026-11-30：第一百七十一轮（跨模块导航、筛选恢复与下载完整性）⇒
  - **托盘与播放器可达性**：非直播模块执行托盘目标时统一 `router.go` 回 Shell 根，避免只更新 Provider 而把详情页留在上方；托盘回归测试从 `/detail` 起步，分别验证直播录制、IPTV 录制和 VOD 下载真实离开详情。直播悬浮窗控制条增加焦点参与显隐，缩放徽标改为可键盘激活的 `PlayerBarButton`，拖动行为保留。
  - **模块状态正确性**：IPTV Zapper 空分组直接返回，不再索引空列表；音乐页只在外部 `view` 真变化时同步内部导航。红果、音乐下载的筛选激活和重置纳入页内搜索；虎牙下载空态同时清理状态分组、页内搜索和共享 inline 过滤。录制中心筛选后为空时按平台筛选前总数显示，并提供“全部”恢复入口。
  - **虎牙下载安全**：按 `HuyaVideoQuality.format` 与 URL path 识别 HLS，在创建目录和任务前拒绝播放列表，旧任务执行时再次校验；非 HLS 文件名使用声明格式或安全 path 扩展名，不携带签名查询串。HLS 错误在播放页和下载详情复用 Slang 文案，内部 sentinel 不直接展示。
  - **红果空状态**：详情返回零剧集时提前显示 `DsEmptyState`，提供返回和刷新，不再停留在播放器加载态；中英文 Slang key 已生成。音乐搜索源与录制 polling/autoStart 候选经源码复核为误报或既有设计，未反向修改。
  - **文件、配置与验证**：修改 `apps/pure_live/lib/app/windows/tray/desktop_tray_controller.dart`、`modules/live/room/player/floating_room_player.dart`、`modules/iptv/views/iptv_zapper.dart`、`modules/music/music_page.dart`、三个模块下载页、虎牙下载控制器/播放页/设置入口、录制页、红果播放页、对应测试、红果中英文消息与生成文件、`docs/ui-responsive-design.md` 和本台账。未新增依赖、Provider 或持久化配置；仅新增一个 Slang key。只格式化本轮点名文件；`dart analyze lib` 退出码 0、无 error/warning，保留 29 条既有 info；虎牙两条新增测试初次因缺少测试目录注入失败，修正夹具后单文件 13/13 通过，虎牙路径定向 analyze 为 No issues。最终 `flutter test --no-pub test/app/tray_playback_test.dart test/huya/huya_downloads_test.dart test/live/recorder_page_providers_test.dart` 共 **24/24 All tests passed**；限定路径 `git diff --check` 无空白错误（仅 Git 报告测试文件现有 CRLF 归一化提示）。
  - **多平台与限制**：修复沿用 desen_ui、现有主题和自适应断点，不重排直播控制栏、菜单或设置导航，桌面/平板/手机/TV 共用实现。未构建、未截图、未运行 UI、未提交或推送；托盘原生点击与跨窗路由、悬浮窗 Tab/Enter、红果零剧集视觉、真实 HLS/MP4 下载、大字体、主题、TV、触控及读屏验收仍待运行时完成。剩余候选：回放下载 master 循环重读上限、二进制响应全文解码、下载记录移除是否统一确认、设置搜索失效索引。

- 2026-11-30：第一百七十二轮（回放下载边界与失效设置索引收口）⇒
  - **回放读取有界**：原始地址最多再读取一个最高带宽 master variant；自引用、环路和更长唯一链统一以 playlist 失败结束，不再无界请求。媒体列表文本限制为 2 MiB，声明超限或流式读取超限都会停止并删除半成品。
  - **二进制安全与请求预算**：`.mp4`/`.flv` 直接进入单次流式下载，不再探测并解码正文；无扩展名响应只读取 `#EXTM3U` 前缀判断类型，非播放列表取消 sniff 后重新流式下载。播放列表非法 UTF-8 归为 playlist 失败，不再误报网络失败。原有取消、短正文校验、flush/close 提交和失败清理语义保持。
  - **设置目录一致性**：删除录制“开机后立即检查监控的直播间”的搜索索引，因为对应设置控件已移除；`recorder.autoStartOnBoot` 偏好、录制引擎恢复逻辑、备份兼容和翻译条目均保留，不恢复已否定的 UI 开关。设置搜索文件中其他并行未入库改动保留，不纳入本轮结论。
  - **文件、配置与验证**：本轮修改 `apps/pure_live/lib/modules/live/archive/archive_replay_download.dart`、`lib/features/settings/surface/settings_search.dart`、`test/archive/archive_replay_download_controller_test.dart`、`test/features/settings/settings_search_test.dart` 和两份台账。未新增依赖、Provider、持久化配置、Slang key 或主题 token。先补失败回归复现二进制解码、master 自指重读和失效搜索三项问题（20 通过、3 失败）；修复后三个聚焦测试文件 **37/37 All tests passed**，覆盖直接 MP4、无扩展名 sniff、自指、两级 master 上限、正常 master→segment 与目录清理。四个修改 Dart 文件定向 analyze 为 **No issues found**；App `dart analyze lib` 退出码 0、无 error/warning，仍为其他模块 29 条既有 Future info。只格式化本轮点名文件，限定路径 `git diff --check` 无空白错误。
  - **多平台与限制**：下载逻辑位于 App 边界，桌面/平板/手机/TV 共用，不改变页面布局、控制栏、菜单、设置导航或浅色/深色/自定义主题。未构建、未截图、未运行 UI、未提交或推送；真实 MP4/HLS 下载、超长播放列表、签名/一次性地址、失败重试、大字体、主题、TV、触控及读屏仍待运行时验收。下载记录移除确认一致性仍是候选，未在本轮修改。

- 2026-11-30：第一百七十三轮（一次性回放响应续传与下载移除确认一致化）⇒
  - **回放单请求续传**：无扩展名二进制响应通过前缀识别后，继续使用同一个已打开的响应流，不再 cancel sniff 后重新请求；已读前缀仍计入进度与 Content-Length 完整性校验。签名或一次性 URL 不会因第二次请求返回 403 而误报网络失败，master 意外返回二进制时仍按 playlist 失败拒绝。
  - **移除记录确认**：音乐下载的宽栏、取消任务主操作、行详情和行菜单四个入口统一先确认，再执行移除；红果行详情和行菜单改走既有 `_removeRecord`，与宽栏确认一致。移除记录与删除文件保持区分，确认取消不改变任务记录。
  - **回放取消与错误文案**：直播回放下载运行中点击下载磁贴先确认删除半成品，取消确认保留更多面板和任务；只有 encrypted/playlist 映射为不支持提示，普通网络失败使用既有失败文案。
  - **文件、配置与验证**：修改 `apps/pure_live/lib/modules/live/archive/archive_replay_download.dart`、`archive_player_page.dart`、`modules/music/views/music_downloads_view.dart`、`modules/hongguo/pages/hongguo_downloads_page.dart`、`test/archive/archive_replay_download_controller_test.dart`、`test/hongguo/hongguo_downloads_test.dart` 和两份台账。未新增依赖、Provider、持久化配置、Slang key 或主题 token；仅格式化本轮点名测试文件。一次性 URL 回归在修复前因第二次请求 403 失败，修复后五个聚焦测试文件 **58/58 All tests passed**；红果单文件 26/26，定向 analyze 无问题，App `dart analyze lib` 无 error/warning（29 条既有 info），限定路径 `git diff --check` 无空白错误。音乐和直播文件存在并行改动，本轮只认领上述确认与文案修复。
  - **多平台与限制**：确认与下载路径为跨平台共用实现，不改变响应式断点、直播控制栏、菜单、设置导航或主题皮肤。未构建、未截图、未运行 UI、未提交或推送；真实签名/一次性回放、MP4/HLS、异常播放列表、音乐/红果/回放确认弹窗与活动任务移除、大字体、主题、TV、触控和读屏仍待运行时验收。

- 2026-11-30：第一百七十四轮（回放 200 响应与空媒体校验）⇒
  - **播放列表身份校验**：声明为 M3U8 的响应也必须以 `#EXTM3U` 开头；HTML 登录页、错误页和空正文归为 playlist 失败，不再把正文行当成分段地址或重新请求后写成视频。空 master、空媒体列表和只有头的媒体列表同样拒绝。
  - **空正文完整性**：无扩展名流完成 sniff 后若没有读到任何字节，或任一分段为空，按 network 失败删除半成品，不再提交零字节 `.ts`/视频文件。正常二进制前缀续传、Content-Length 校验、取消和关闭提交语义保持不变。
  - **文件、配置与验证**：修改 `apps/pure_live/lib/modules/live/archive/archive_replay_download.dart`、`test/archive/archive_replay_download_controller_test.dart` 和两份台账。未新增依赖、Provider、持久化配置、Slang key 或主题 token。新增四条回归在修复前均错误地返回成功文件，修复后回放与播放列表两个文件 **30/30 All tests passed**；五个跨模块聚焦测试文件 **62/62 All tests passed**。修改文件定向 analyze 无问题，App `dart analyze lib` 无 error/warning（29 条既有 info），从仓库根执行的限定路径 `git diff --check` 无空白错误。
  - **多平台与限制**：仅收紧跨平台共用的下载边界，不改变页面布局、响应式断点、直播控制栏、菜单、设置导航或主题。未构建、未截图、未运行 UI、未提交或推送；真实 200 错误页、空列表、异常分段、签名 URL、MP4/HLS、大字体、主题、TV、触控及读屏仍待运行时验收。

- 2026-11-30：第一百七十五轮（回放清晰度续播与打开重入收口）⇒
  - **SOOP 清晰度续播**：切换清晰度后显式 seek 回切换前位置，再恢复暂停与倍速；此前只重开媒体源，实际从片头播放而进度字段仍显示旧位置，暂停切换时尤其明显。
  - **打开重入保护**：SOOP、虎牙、斗鱼的 `open` 在异步保存进度前即进入 busy，并拒绝处理中再次打开，避免两个打开请求共用同一解码句柄。播放页的 SOOP/斗鱼分段按钮在 busy 时禁用，托盘切段入口也先检查 busy。
  - **文件、配置与验证**：修改 `apps/pure_live/lib/modules/live/archive/soop_archive_controller.dart`、`huya_archive_controller.dart`、`douyu_archive_controller.dart`、`archive_player_page.dart` 和两份台账；播放页同时存在其他并行改动，本轮只认领 busy 切段保护。未新增依赖、Provider、持久化配置、Slang key 或主题 token。四个修改文件格式化无变更；六个回放、下载、设置与红果聚焦测试文件 **85/85 All tests passed**。定向 analyze 无新增问题，App `dart analyze lib` 无 error/warning（29 条既有 info），限定路径 `git diff --check` 无空白错误。因 media_core 的 `PlayerHandle` 为 final 且 App 层没有可替换句柄，本轮未新增控制器级自动化回归，不以源码核对替代真实播放验收。
  - **多平台与限制**：修复为跨平台共用的播放控制逻辑，分段按钮只增加忙碌禁用态，不改变响应式断点、控制栏视觉与顺序、直播菜单、设置导航或主题。未构建、未截图、未运行 UI、未提交或推送；真实 SOOP 清晰度切换、暂停续播、快速切段、离页销毁与音频释放仍需运行时验收。

- 2026-11-30：第一百七十六轮（回放下载目录切换资源释放）⇒
  - **空闲实例释放**：同一窗口从新目录开始下一次回放下载时，先创建新 downloader，再异步 dispose 被替换的旧空闲实例；此前旧实例被直接覆盖，资源无法释放。活动任务仍由 running 门控拒绝重入，取消与 Provider 销毁路径保持不变。
  - **回归与配置**：新增“第一次下载完成 → 目录变化 → 第二次下载”回归，验证旧实例释放一次、新实例运行一次且完成路径属于新目录；修复前该断言实际为 0 次释放，修复后通过。修改 `apps/pure_live/lib/modules/live/archive/archive_replay_download_controller.dart`、`test/archive/archive_replay_download_controller_test.dart` 和两份台账；未新增依赖、持久化配置、Provider 产品接口、Slang key 或主题 token。
  - **验证**：两个回放下载与播放列表测试文件 **31/31 All tests passed**；修改文件定向 analyze 与 App `dart analyze lib` 无 error/warning（29 条既有 info），仓库根限定路径 `git diff --check` 无空白错误。
  - **多平台与限制**：修复为跨平台共用的资源生命周期逻辑，不改变布局、响应式断点、控制栏、直播菜单、设置导航或主题。未构建、未截图、未运行 UI、未提交或推送；真实目录设置切换、连续下载、取消、异常关闭及多平台运行时验收仍未完成。

- 2026-11-30：第一百七十七轮（回放下载连续任务取消竞态）⇒
  - **当前任务身份保护**：上一条下载写入 done/failed 状态时，同步监听器可立即开始下一条；旧任务的 finally 原先无条件清空 `_active`，使随后取消误认为没有活动任务并提前返回。现由每次 start 包装自己的完成回调，只有句柄仍指向该操作时才清理，取消继续等待当前传输及半成品清理。
  - **回归与配置**：新增可连续完成的受控 downloader，覆盖“完成第一条 → 同步启动第二条 → 取消第二条 → 第二条失败收尾”，断言取消在传输结束前不返回且最终状态为 canceled；修复前该回归实际为 false，修复后通过。修改 `apps/pure_live/lib/modules/live/archive/archive_replay_download_controller.dart`、`test/archive/archive_replay_download_controller_test.dart` 和两份台账；未新增依赖、Provider 产品接口、持久化配置、Slang key 或主题 token。
  - **验证**：控制器与回放播放列表两个测试文件 **32/32 All tests passed**；修改文件定向 analyze 无问题，App `dart analyze lib` 无 error/warning（29 条既有 info），仓库根限定路径 `git diff --check` 无空白错误。首次组合测试误写不存在的 `archive_replay_download_test.dart`，已按实际入口重跑，不把该次加载失败计为通过。
  - **多平台与限制**：修复为跨平台共用的任务生命周期逻辑，不改变布局、响应式断点、控制栏视觉与顺序、直播菜单、设置导航或主题。未构建、未截图、未运行 UI、未提交或推送；真实连续下载、同步重试入口、取消等待、异常关闭及多平台运行时验收仍未完成。

- 2026-11-30：第一百七十八轮（回放进度并发保存丢更新）⇒
  - **串行读改写**：`LocalJsonStore.put` 在写入队列中提交后才更新内存快照，`ArchiveProgress.save` 原先在入队前读取整张进度图；两个保存重叠时，后者会用旧图覆盖前者。现在所有 `ArchiveProgress` 实例共享一条写队列，每次执行到该保存时才读取最新图，并按调用顺序更新、提升最近分集和裁剪 200 条上限。
  - **回归与配置**：新增两个 `ArchiveProgress` 实例并发保存不同分集，以及同一分集并发保存两个位置的回归；修复前跨实例保存把第一条位置丢成未记录，修复后均通过。修改 `apps/pure_live/lib/modules/live/archive/archive_progress.dart`、`test/live/archive/archive_progress_test.dart` 和两份台账；未新增依赖、持久化键、Provider 产品接口、Slang key 或主题 token。
  - **验证**：进度、回放下载控制器与播放列表三个测试文件 **41/41 All tests passed**；修改文件定向 analyze 无问题，App `dart analyze lib` 无 error/warning（29 条既有 info），仓库根限定路径 `git diff --check` 无空白错误。
  - **多平台与限制**：修复为跨平台共用的进度持久化逻辑，不改变页面布局、响应式断点、控制栏视觉与顺序、直播菜单、设置导航或主题。未构建、未截图、未运行 UI、未提交或推送；真实播放里程碑与离页保存重叠、慢盘写入、多窗口桥接及多平台运行时验收仍未完成。

- 2026-11-30：第一百七十九轮（回放清晰度切换失败状态恢复）⇒
  - **失败状态收口**：SOOP、虎牙、斗鱼切换清晰度失败后，不再把 `_ready` 恢复为 true。失败输入可能已替换或停止原媒体，保持错误态可阻止进度记录和播放控制把失败输入的时钟当成原录像；页面继续显示既有错误提示与重试入口。
  - **重试位置保持**：失败时恢复原清晰度 id，并把待定位置保留为切换前位置，页面重试从该点重新打开，而不是读取失败输入可能已重置的引擎位置。正常切换、暂停、音量与倍速恢复逻辑不变。
  - **文件、配置与验证**：修改 `apps/pure_live/lib/modules/live/archive/soop_archive_controller.dart`、`huya_archive_controller.dart`、`douyu_archive_controller.dart` 和两份台账；未新增依赖、Provider、持久化配置、Slang key 或主题 token。三个聚焦测试文件 **41/41 All tests passed**；修改文件定向 analyze 无问题，App `dart analyze lib` 退出码 0、无 error/warning（29 条既有 info），仓库根限定路径 `git diff --check` 无空白错误。因 media_core 的 `PlayerHandle` 为 final 且 App 层无可替换句柄，本轮未新增控制器级自动化回归。
  - **多平台与限制**：修复为跨平台共用的回放状态逻辑，不改变布局、响应式断点、控制栏视觉与顺序、直播菜单、设置导航或主题。未构建、未截图、未运行 UI、未提交或推送；真实清晰度地址过期、打开失败、失败后重试与原位置续播、离页保存及多平台运行时验收仍未完成。

- 2026-11-30：第一百八十轮（回放首次打开失败与离页静音交接）⇒
  - **显式续播点保持**：`ArchivePlayerPage` 在页面生命周期内保留首次打开显式传入的正续播位置；打开失败或控制器尚未建立时，若引擎位置已归零，重试回退到该位置，而不是从零开始。打开成功且控制器无错误后清除，用户主动拖动、键盘或弹幕列表跳转也清除旧回退点，避免用户明确回到片头后被旧位置覆盖。
  - **迟到静音接管**：首次创建迟到发现页面已销毁、丢弃半成品句柄、悬浮窗交接和页面 dispose 的四处 `silencePlayer` 均显式 `unawaited`，保留先静音再暂停和既有 retirement/release 顺序，不改变控制栏或自动悬浮续播行为。
  - **文件、配置与验证**：修改 `apps/pure_live/lib/modules/live/archive/archive_player_page.dart` 和两份台账；未新增依赖、Provider、持久化配置、Slang key 或主题 token。页面定向 analyze 为 **No issues found**；进度、回放播放列表和回放下载控制器三个聚焦测试文件 **41/41 All tests passed**；App `dart analyze lib` 退出码 0、无 error/warning，25 条其他模块既有 info，页面此前四条 Future info 已消除。只格式化点名页面，仓库根限定路径 `git diff --check` 与 untracked 响应式台账 `--no-index --check` 均无空白错误。
  - **多平台与限制**：修复为跨平台共用的播放页生命周期逻辑，无布局、断点、控制栏、菜单、设置导航或主题变更。未构建、未截图、未运行 UI、未提交或推送；真实首次失败重试、显式续播点、离页与悬浮交接音频、慢速销毁及多平台运行时验收仍未完成。

- 2026-11-30：第一百八十一轮（虎牙/斗鱼 seek 恢复确认与重试位置）⇒
  - **旧时钟不再提前确认**：虎牙、斗鱼收到 transport 快照时，只有媒体不在 loading 且位置进入容差，或明确到达结尾，才清除待定 seek。重开媒体期间旧输入残留的接近位置不会再提前解除恢复握手，避免新来源尚未完成 seek 就失去超时与错误反馈。
  - **恢复失败保留目标**：恢复重新打开失败或恢复后的 seek 超时不再清空 `_pending`；控制器 `position` 继续返回用户目标，页面错误态重试可从该点重新打开，而不是从失败输入可能已重置的零位置开始。generation、seek serial、busy 和 dispose 的迟到回调保护保持不变。
  - **文件、配置与验证**：修改 `apps/pure_live/lib/modules/live/archive/huya_archive_controller.dart`、`douyu_archive_controller.dart` 和两份台账；未新增依赖、Provider、持久化配置、Slang key 或主题 token。两个控制器格式化无变更，定向 analyze 为 **No issues found**；进度、回放播放列表和回放下载控制器三个聚焦测试文件 **41/41 All tests passed**；App `dart analyze lib` 退出码 0、无 error/warning（25 条其他模块既有 info），仓库根限定路径 `git diff --check` 与 untracked 响应式台账 `--no-index --check` 无空白错误。
  - **多平台与限制**：修复为跨平台共用的回放状态逻辑，不改变布局、响应式断点、控制栏视觉与顺序、直播菜单、设置导航或主题。未构建、未截图、未运行 UI、未提交或推送；因 `PlayerHandle` 为 final 且 App 层无可替换句柄，未新增控制器级自动化回归；真实 seek 不回应、恢复失败、暂停续播、斗鱼弹幕同步及多平台运行时验收仍未完成。

- 2026-11-30：第一百八十二轮（斗鱼回放取消令牌贯穿）⇒
  - **真实请求取消**：`DouyuVodApi.detail`、`qualities`、`replaySegments`、`danmaku` 新增可选 `cancelToken` 并传入 GET/POST 请求；`_get` 不再隐式生成新令牌。控制器首次打开、签名续期、分段读取分别使用当前打开令牌，弹幕 fetch 使用 timeline 交给它的页令牌，切集和离页时底层 HTTP 能随令牌停止，而不再只依赖 generation 丢弃迟到结果。
  - **取消噪声与迟到保护**：分段读取遇到主动取消或已过期的 generation 不再写 warning；原有 generation/disposed 检查、错误态和播放可用性保持不变。
  - **文件、配置与验证**：修改 `packages/live_vod/lib/src/douyu_replay.dart`、`apps/pure_live/lib/modules/live/archive/douyu_archive_controller.dart`，新增 `packages/live_vod/test/douyu_replay_test.dart` 和两份台账；未新增依赖、Provider、持久化配置、Slang key 或主题 token。新增回归验证 detail、分段和弹幕把调用方令牌原样交给 transport、取消失败原因继续传播，以及 timeline seek 取消页请求并忽略旧响应。测试曾因 seek 后读取 `single` 及把新响应当旧响应而两次失败，修正夹具后 `live_vod` 全量 **75/75 All tests passed**；App 聚焦测试首次因当前目录停在包目录而加载失败，改用绝对目录重跑后 **41/41 All tests passed**。三个 Dart 文件定向 analyze 无问题，App `dart analyze lib` 退出码 0、无 error/warning（25 条其他模块既有 info），限定路径 `git diff --check` 与新增测试 `--no-index --check` 无空白错误。
  - **多平台与限制**：修复为跨平台共用的网络生命周期逻辑，不改变布局、响应式断点、控制栏视觉与顺序、直播菜单、设置导航或主题。未构建、未截图、未运行 UI、未提交或推送；qualities 的令牌转发经源码核对但未单独构造有效签名描述符做自动化覆盖，真实切集、seek、离页取消、签名续期、弹幕同步及多平台运行时验收仍未完成。

- 2026-11-30：第一百八十三轮（虎牙/SOOP 回放取消契约对齐）⇒
  - **请求可取消**：`HuyaArchiveApi.qualities` 与 `SoopArchiveApi.detail` 新增可选 `cancelToken`，分别传入 GET 与表单请求；SOOP 共用 `_send` 同时覆盖 GET/表单两条构造路径。虎牙与 SOOP 控制器各自持有当前令牌，首次打开前取消上一令牌，清晰度切换与 seek 恢复复用当前令牌，销毁时主动取消，底层 HTTP 不再只靠 generation 丢弃迟到结果。
  - **状态边界保持**：既有 generation、disposed、busy、ready、pending、seek serial 和错误恢复语义不变；本轮不修改 SOOP seek 超时行为，不改变播放、控制栏、菜单或设置。
  - **文件、配置与验证**：修改 `packages/live_vod/lib/src/huya_replay.dart`、`soop_replay.dart`、`packages/live_vod/test/douyu_replay_test.dart`、两个 App 回放控制器和两份台账；未新增依赖、Provider、持久化配置、Slang key 或主题 token。新增回归验证虎牙清晰度与 SOOP 详情把调用方令牌原样交给 transport，并继续传播取消失败原因。仅格式化本轮点名的五个 Dart 文件；三个包文件与两个控制器定向 analyze 均为 **No issues found**，`live_vod` 全量 **76/76 All tests passed**，App 实际存在的回放目录与播放列表聚焦测试 **51/51 All tests passed**。App `dart analyze lib` 退出码 0、无 error/warning（25 条其他模块既有 info），限定路径 `git diff --check` 与 untracked 响应式台账 `--no-index --check` 无空白错误；首次误用不存在的 App 测试目录导致加载失败，未计为通过，发现实际路径后重跑。
  - **多平台与限制**：修复为跨平台共用的网络生命周期逻辑，不改变布局、响应式断点、控制栏视觉与顺序、直播菜单、设置导航或主题。未构建、未截图、未运行 UI、未提交或推送；真实切集、清晰度切换、seek 恢复、离页取消、慢网络及多平台运行时验收仍未完成。

- 2026-11-30：第一百八十四轮（SOOP seek 超时取流恢复）⇒
  - **限时恢复**：SOOP 直接 seek 与恢复后的 seek 均限制在 10 秒；未确认时重新读取分集与清晰度地址，使用当前取消令牌打开新媒体，再 seek 到用户目标，保持音量、倍速和原先暂停状态。generation、seek serial、busy 与 dispose 继续阻止旧操作覆盖新状态。
  - **失败仍可重试**：恢复失败或二次超时保留 `_pending`，页面错误态重试可继续使用目标位置；运输确认容差随倍速扩大，迟到确认会清除旧错误，loading 中的旧时钟不能提前确认。
  - **文件、配置与验证**：仅修改 `apps/pure_live/lib/modules/live/archive/soop_archive_controller.dart` 和两份台账；未新增依赖、Provider、持久化配置、Slang key 或主题 token。点名文件格式化无变更、定向 analyze 为 **No issues found**；`live_vod` 全量 **76/76 All tests passed**，App 回放聚焦测试 **51/51 All tests passed**，App `dart analyze lib` 退出码 0、无 error/warning（25 条其他模块既有 info），限定路径 `git diff --check` 与 untracked 响应式台账 `--no-index --check` 无空白错误。
  - **多平台与限制**：修复为跨平台共用的回放状态逻辑，不改变布局、响应式断点、控制栏视觉与顺序、直播菜单、设置导航或主题。未构建、未截图、未运行 UI、未提交或推送；因 `PlayerHandle` 为 final 且 App 层无可替换句柄，未新增控制器级自动化回归；真实地址过期、seek 不回应、恢复失败、暂停续播及多平台运行时验收仍未完成。

- 2026-11-30：音乐模块酷我参考改版与运行时收口 ⇒
  - **内容优先的发现页**：由搜索优先改为真实内容优先，接入热门搜索、六个功能入口、当前音源精选歌单、最多四个榜单预览与最近播放；空歌单使用明确本地化文案。功能入口、页签和面包屑同步 AppShell 选中态，非 tab 子页不再伪装底部选中项，下载页返回发现页。
  - **共享音乐视觉**：重做歌单卡片、歌曲行、详情头图与常驻底部播放条的层级、间距和响应式预算；全屏播放页修复无界高度、歌词 dispose 后读 ref 和离页读 ref，缓存 presentation driver，托盘注销延后到微任务并在 registry 检查 mounted。搜索、首条结果播放、完整播放页、歌词、全屏进退、我的列表、下载管理和本地音乐已在 Windows Debug 活窗口核对。
  - **LX 脚本错误契约**：`LxScriptRuntime._bridge` 捕获 HTTP 失败并返回既有 `{error}` 结果，finally 清理取消标记；脚本继续走 Lua 回调错误路径，不再让 Dart 异常越过 fjs 桥触发原生线程 panic。新构建实测 `yy.zddyr.top` DNS 失败时未再出现 `Dart throws exception` 或 fjs panic。
  - **本地播放验收**：本地音乐页显示真实下载目录、1 个文件和“善后”；点击该行后进度、暂停态与底部播放条均切换到“善后 / 马师傅”。Windows Debug 构建退出码 0，托盘播放与跨窗作用域测试 **9/9 All tests passed**，Slang 输出已重生成。
  - **文件与验证边界**：修改音乐发现/列表/播放页、共享音乐组件、导航与托盘生命周期、LX runtime、中英文 Slang 和两份台账；未新增依赖或持久化配置。App `dart analyze lib` 退出码 0、无 error/warning，但仍有 **25 条其他模块既有 Future info**，不记作零诊断。仅完成 Windows Debug 的窄窗与放大窗口检查；浅色/深色/自定义主题、大字体、TV、触控、读屏、其他平台、完整前进导航与更多 FLAC 样本仍未验收。启动/切歌取消噪声、seek 取消和 multiview 关闭链 `Future already completed` 仍待进一步定位；未提交或推送。

- 2026-12-01：直播间沉浸边界拆分与桌面工作区重排 ⇒
  - **按设备形态分流**：新增 `RoomSurfaceKind`（handheld / desktop / tv）。只有手机与平板进入全屏舞台；桌面窗口无论多窄都保留 AppBar、安全区和页面内边距，TV 维持焦点聊天列。
  - **移动端层级**：竖屏顶部改为统一渐变上的返回、头像、主播名/房间标题双层身份与呈现工具；底部最近消息上限由 300 收到 220，减少聊天对画面的遮挡。横屏仍保留顶部房间条、画面、消息与唯一输入框。
  - **桌面端工作区**：宽窗（≥840）为圆角舞台 + 右侧独立聊天面板，聊天可折叠；窄窗为舞台 + 底部停靠聊天面板。桌面播放器恢复自身标题/数据顶栏，但不再是全幅沉浸页面。
  - **极矮窗口保护**：桌面窄窗先压缩聊天面板，剩余高度不足 140 时只保留舞台，避免 Column 纵向溢出。
  - **文件与边界**：修改 `room_page.dart`、`room_page_layouts.dart`、`room_layout_guard_test.dart` 和两份设计台账；未改控制栏视觉与按钮顺序、直播菜单、设置导航、播放器内核或录制链路。`dart analyze lib test/live/room_layout_guard_test.dart` 为 **No issues found**；四个布局聚焦测试 **55/55 All tests passed**。Windows Debug 构建退出码 0；启动后窄桌面窗口已实际看到 AppBar 与底部停靠聊天，宽窗右侧聊天和移动端真机仍待后续视觉验收。按用户要求停止进一步构建与运行验证。
