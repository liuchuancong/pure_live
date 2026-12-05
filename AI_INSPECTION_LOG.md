# AI_INSPECTION_LOG.md — UI 巡检轮次记录

> 每 20 分钟一轮、按 A–G 队列循环：A music · B live(popular/favorites/history/areas/search) ·
> C live(multiview/recorder/room)+iptv · D vod+huya · E hongguo+bilimusic ·
> F layouts/settings/公共组件 · G 复检收口。只保留最近有效记录：第六循环与第五循环已各压缩为
> 摘要表（A–G），第四/第三/第二/第一循环均为文末摘要表
> （明细见各自 commit 与 DEVIATIONS.md）。同窗口双执行器的记录按对账如实并档。


## 第七循环摘要（A–G） — 2026-12-05 进行中

| 轮次 | 范围 / commit | 修复要点 |
|---|---|---|
| A | music 第七遍（15 dart + 2 i18n + 2 生成） | P1 窄宽度音量全模块无入口（唯一 setVolume UI 在 bar expanded≥1020 档，与 53-57 行「no width leaves a control unreachable」契约矛盾）→ EQ 快捷面板加音量行（波形钮全档常驻直开该面板，readout 静音/%）+ 拖动越零解除静音（面板与 bar 内联滑杆同口径）+ 契约两注释归实；P1×2 分页器后退死链（playlist_card `_goToPage` `next <= _page` 吞掉 DsPagination 启用的上一页箭头/小页码回调，library_view 搜索宽窗分页同根）→ 改 `next == _page` 早退，在手工页直接 setState 前进后退皆通；P2 下载页「移除记录」失败误报 `previewDeleteFailed`（文件未能删除）改 `settings.downloadRecordRemoveFailed` 对齐 huya/vod 同形动作（hongguo 同型 `_removeRecord` 属 E 轮移交）；P3×5 链接打开歌单导入后本地列表以粘贴串命名（detail 头部动作只传 tracks，create 用 widget 级 info.name）→ 抓取后真实名经 `name:` 参数下传；EQ 滑杆读屏 ×7 缺 `semanticFormatter`（eq_center 前置放大/节点频率/Q/增益 + settings_pane 前置放大/效果强度/声场速度，读屏听 0..1 裸小数）→ 复用既有读数格式补齐；_CompareButton 读屏 tap 走手势语义委托同步 down→up 旁路一帧闪断、注释承诺失效 → Semantics 显式 onTap 真切换 + 焦点丢失即释放旁路（keyup 永不到达场景）；eq_editor 两 painter shouldRepaint 缺 colors 比较（DsColors 无 == 恒等、主题切换后曲线/旋钮旧色滞留至下次拖动）→ 补 `oldDelegate.colors != colors`；歌词偏移标签 ±10ms 显示 "+0.0s"（播放页菜单 ±10/±100ms 微调自产值读作零）→ `musicLyricOffsetLabel` 毫秒分支 + player/pane 两份私有实现合并进 music_widgets；歌词面板失败态吞具体错误（`_failure` 存而不显）→ `lyricLoadFailed` 键加 `{error}` 占位对齐 commentsFailed 先例（maxLines 4 ellipsis 防长错误顶飞重试钮）；换源弹窗单源失败折叠成「没有找到」（onError 折空列表，_failed 仅全失败才真，跨源找替代场景误导判词）→ `_failedSources` 按源记录 + 失败页签给重试钮 + 死字段 `_failed` 删；eqApplyFailed 同句 description+danger 双显 → description 归常态错误只由 danger 行说；死代码×2（heroCoverTrack 全库零引用连 unused import 成对删/MusicSongRow._menu colors+theme 死参数及实参删）；核实不改：队列 sheet 320 下限 clamp 在矮窗（DsPanel maxHeight 0.9h 外钳 + MusicStagePanels 内容 Expanded 吸收挤压，无害）；DEVIATIONS 未动（歌词偏移两界/dislike 视觉态留案维持）。slang 成功（lyricLoadFailed 键形变更双语）；dart format 15 文件 1 changed；dart analyze lib No issues found! |
| B | live 五子模块第七遍（14 dart，无 i18n） | P1×2：areas 栈内两个 AreaRoomsPage 共用全局 `areaRoomsProvider`（房间身份栏「平台·分区」`context.push` 分区 B 重置共享 feed，下方分区 A 标题/网格/心形全变 B 且 initState 不再跑永不恢复）→ `_AreaRoomsPageState` 混入 RouteAware（tv_page_shell 同款 subscribe/didChangeDependencies/unsubscribe 惯例）didPopNext 重跑 `_open`（init 对未污染情形自身 no-op，热重载/普通返回零扰动）；search `room_search_picker` 嵌入面四处调用 `search()` 未钉 target（控制器契约明文要求单 target 嵌入面钉住，唯一照做者是 popular 内联）——搜索页记忆的 anchors/areas tab 让录制/多画面的「搜房间」选择器恒空且 retry 同 target 死锁 → init/换 scope/提交/retry 四入口钉 `LiveSearchTarget.rooms`，`retry` 增对称可选 target 参数。P2×2：favorites `follow_repository` 一行损坏数据 `list()` 即抛 → provider AsyncError 整页错误且 retry 不可恢复（retry 只重开 store 坏行随回），merge/mergeAll/markUnknown 同行同抛 → 对齐 history 先例补 `_roomOf` 逐行容错（list 坏行跳过/_jsonOf 非 Map 归空行/merge·mergeAll 坏行以新读整行替换自愈/markUnknown 跳过）；search `web_search_urls` SOOP 网页搜索 `/?szKeyword=` 缺 `/search` 路径只落首页不搜索（假搜索，hasWebSearch 恒 true）→ 改 `/search?szKeyword=`（本仓 SOOP 适配器 api.php 全系同参数名佐证 + 站点 301 实测首页无搜索）。P3×7：popular `_refresh` 缺 loading 拒绝守卫（与已修 resume 路径同形复制分叉）补同款早退；areas `area_follow_repository` `_refresh` 不校验仓库身份（换库重订阅 unawaited cancel 的旧流在途事件可覆写新镜像）补 identical 门 + onError 同口径；favorites_page 宽屏 `iconOf` 回调内 `ref.watch`（后代 build 中注册订阅越本页 build 记账）改 `ref.read` 对齐 ：374 孪生；search_scope 海外集合漏 kick/sixroom（scope 面板归错「国内」组）补齐；search_page `_AnchorCard` meta 行 offline/followers 文本无 Flexible（窄列×大字号横向溢出，对齐 RoomCard meta 行）补 ellipsis；锚点 scope 全部主播平台被隐藏/排除时 `anchorPlatforms` 带空占位（「主播搜索支持：。」）→ names 空退 `scopeSummary(0)`（复用既有键零 i18n 改动）；web_search_page `_reload` null 分支不可达死防御（两入口均门在 controller）收紧 `_controller!`（同 WebViewWidget bang 不变量）。死代码/清理×4：refresh_settings_providers `HistoryLimitController.min/max/choices` 全仓零引用且与弹窗 presets 两套不一致预设误导 → 删（unlimited/fallback 保留）；history_page `_Header` LayoutBuilder constraints 零读取拆包裹层（narrow/inset 全走 scope InheritedWidget 重建）+ 合并残留重复注释去重；favorites_page 骨架分支 LayoutBuilder 零读取拆掉（CardGrid 自测）；areas_controller 两 `selected` getter 判死码后 avoid_setters_without_getters 触发 → 实为 setter 声明读回契约（第六循环 C 轮 settings 控制器先例）恢复并加注防再判。核实不改：popular 无限列表 loadMore 失败重试走全量重载+回顶（`_refresh` 文档声明有意；错误条不区分 refresh/loadMore 失败来源，续传语义需控制器记录失败种类，超 UI 轮面存档）；web_search_page WebView 失败描述显示宿主原始英文（模块「平台答案保持原样」规则一致）；room_card offersRemove 半分支防御式保留。slang 未执行（无 i18n 改动）；dart format 14 文件 1 changed（history 降级缩进）；dart analyze lib No issues found! |
| B | 旁路巡检（第二执行器，10 dart + 4 i18n + 3 生成） | 主修在途期间本侧不碰同文件走四只读代理逐文件审查 24 个旁路文件（popular 余量/favorites 全族/history 余量/search 余量/areas 余量），在途 14 文件 hunks 逐项对账零分歧（其收口 993f7ad00 与本侧互证：area_follow_repository identical 门与 history 镜像同构本侧随迁）；本侧修复 12 项：P3×6（history 镜像控制器 watch.listen 缺 onError 且重订阅无仓库身份门——旧 store 在途事件可覆写新镜像，对齐主修同轮 area_follow_repository 同型修复补 _subscribed identical 门+onError；live_alert_watch 写队列逐实例失效（_watchFile 每次新建实例）且 clear() 绕队——禁用清除可被在途写复活文件，改 static 进程级队列+clear 入队；follow_tags.remove 写失败不回滚内存列表（add/rename/move 都回滚）→ 对齐自家约定补 previous 恢复+rethrow；area_rooms_controller 三处 await 后裸 state 写缺 ref.mounted 门（Riverpod 3 抛 UnmountedRefException，对齐 areas 镜像先例）补齐；area_rooms_controller loadMore `rooms.isEmpty` 一票拒绝使全隐藏抓取段后无尽流永不续 fetch（rooms 是可见列表，hidden>0 时仍可走）→ 改 hidden==0 才拒；room_card _PlatformMark 无宽度上限——手机两列窄卡上长平台名叠 paint 常驻右上角标行（Stack 不协商 Positioned 子树）→ 对齐底部角标 0.55/0.45/0.3 先例钳 width×0.4）；P3×4（follow_tags_pane _TagMenu 三菜单项无 busy 门——编辑器 _submit 绕 busy 窗直写 controller 并发写 → enabled: !_busy 收口，模态确认下 _run busy 静默分支随之不可达；history_limit_dialog 降上限=即删差额记录但静态描述不带数——补 current 参数+limitDropHint 危险色行按草稿实时计差额（对齐本页 clearConfirmDesc(count:) 先例），save 应用即 trim 是文档化有意设计故不加二次确认；search_capability webOnly 枚举值全仓（lib+packages+test）零构造点死值删+两 switch 臂收紧+native getter 归一句话注释；search.dart barrel 漏 export search_capability 补齐）；favorites 选择器删标钮 tooltip/读屏用问句键 deleteTagTitle → 新键 deleteTagTip 陈述形（双语）；核实不改：alerts 全族（Timer/观察者/去重/Either 序零瑕疵代理逐项核实）、popular_controller 走查竞态/死代码零发现、areas_page insetOf/isNarrow/骨架/空态全套合规格、web_live_urls 32 平台 URL 含 steam/huya 两外网实证、history_repository UTC 往返+trim 语义、room_card 除 _PlatformMark 外全 checklist 干净；DEVIATIONS 未动；slang 成功两新键双语；dart format 11 文件 2 changed；dart analyze lib No issues found! |

## 第六循环摘要（A–G） — 2026-12-05

| 轮次 | 范围 / commit | 修复要点 |
|---|---|---|
| A | music 第六遍（f9a622944 + 8dfaa5259 收口补记） | charts 榜单切换 ValueKey 防滚动残留、搜索 loadMore 错误行缩进归位、榜单前三序号墨色归 text 令牌、EQ 节点行门控+效果行 on=node.enabled、播放页 _leave canPop+go 兜底、_BarProgress 拖动预览一次提交+Semantics、深链词 handoff take、lyric ticker 归一 _syncTicker、传输四钮 DsTooltip、downloads 清空文案如实（downloadClearEndedBody）等 21 项（本会话 6+收编在途 8 文件+第二执行器 7 文件 2 新键）；DEVIATIONS+2（歌词偏移两界不一致/bilimusic _leave 转 E 轮） |
| B | live 五子模块第六遍（9e3f8a830 + 561d62051 收口补记） | 41 项：areas P1×2（follow store 未开抛 StateError 接 toast/可见性收缩钳页码）、history record await future+限栏弹窗 ref 前置、popular resume 守卫+分页条非空门、favorites _observeRefresh 全量化+写失败回滚×3、search _submitSeq 代次令牌+onDispose 闭包+_detectRoom SPA 重识别+零发布 _walk、P3×19；DEVIATIONS+1（setTags/stripTag 不记 LAN 同步日志） |
| C | multiview/recorder/room+iptv（c7be1df3d + 6f3f0828b 收口） | recorder 码率 kbit 分档错 1000 倍 P1、start 失败 claim 释放+finalize probe 锁泄漏、chat_writer openFiles 失败关全部句柄、moveStrandedTakes 逐任务 try、iptv 四控制器订阅重臂+play_page SafeArea(top:false)、room 聊天回放标记恢复 message.replayed、picker 锚点 post-frame 一次、录制红点归 signal；收口补 recorder P2×3+P3×5+页面 P2×1+P3×4+room P3×8；DEVIATIONS+1（聊天面板切 tab 丢草稿） |
| D | vod+huya 第六遍（b597873aa） | huya 下载完成行死播放钮 P1（playable 无 onPlay 遮蔽动词）、season 两路径 isCurrent 复查+选集面板子树按输入缓存（ensureVisible 语义不变）+resumeExplicit、video_page drain read 前置、huya 换一批 setId 双比、seek 迟到 reject 收敛、i18n 孤儿键清理 10 枚；DEVIATIONS+1（clearFinished 侧车竞速窗） |
| E | hongguo+bilimusic 第六遍（45792b932 + b6d015514 对账收口） | bilimusic 下载 worker 身份守卫 P1（pause-resume 连击前任 finally 不杀继任）、enqueue 幽灵行剔除、播放页 PopScope checkpoint+_leave canPop、biliVideoRow <560 compact 溢出钮、账号磁贴 read 位（read 空集不回退本机数）、repeatOne 队尾回 0、删行补 _adjustShuffleForRemove、hongguo 三 shelf 代次守卫+checkUpdates 逐行并入、cast 恒死删、深链裸 pop 族 4 处、official 层 14 项（gorgon 对齐 signer/RFC-1123 cookie/_intOf 15 处/并发注册去重）、死代码×10、孤儿键清理 17 枚；DEVIATIONS+2（feed 登录身份/.part 孤儿复核注记） |
| F | layouts/settings/公共组件 第六遍（632fa6e0e 主修 + 7ddd92743 旁路 + 2ef7f1fba 对账收口） | branch→selection _scheduleBranchSync 微任务对账 P1、recordingTapHandler 路由三件套 P1、background_panes _loadMore generation 门、⋮面板 kTouchSlop 门、wallpaper 三族 _selectShot 卡死+Picture 全路径释放+_paint 分键节流、chatPanelWidth 死链四点删、paged_card_list+测试成对删、sites_display/data_cache catch+danger toast 两新键、network_pane 端口错误残留、github_mirror controller 外持等 P2×9+P3×27+死代码×7；DEVIATIONS+3（全重复页翻页/player_tuning 预设擦除/sites_display 跨窗竞速） |
| G | 复检收口（本 commit） | 6 只读代理逐项核对 A–F 修复（A 15/B 10/C 12/D 11/E 12/F 12 项）全部在位零回退；补修 iptv 四控制器 changes.listen 补 onError（对齐 recorder watch 先例，C 轮收口提交声明与盘上实现的差距）；DEVIATIONS 销案 4：plan/v:version 占位符（对照参考仓库 N3urda/hongguoTV 取源——参考实现同字面量且 producer-works 文档记录 2026-11-11 实测 35 部关联作品解析成功，原「必 404」判词撤销）、红果设备重置确认（E 六轮已补 destructive confirm）、chatPanelWidth 死链（F 六轮代码四点删+本轮孤儿 l10n 键删除+slang）、_sizeOf/_posterOf 每 build 同步 IO（五循环 F 已记忆化，本轮补销案）；台账第六/第五循环压缩为摘要表 |

## 第五循环摘要（A–G） — 2026-12-05

| 轮次 | 范围 / commit | 修复要点 |
|---|---|---|
| A | music 源解析层全文首审 + UI 五遍（1a074b282，24 项） | lyric_decoders 两 P1（TEA 解密 MX 公式移植错致 MRC 逐词歌词全量乱码静默失效/QRC 翻译行 2 位百分秒当毫秒差 405ms 超容差全落选）；tx 广场推荐行缺判空；kw 冷启动无 ensureLoaded 音质钉死；chinese_s2t 九条错映射清理+15 词组校正层；EQ reset 连带清音效与节点改保留；歌词偏移微调钮钳 ±2000 对齐滑杆；tooltip×12；DEVIATIONS+1（s2t 面/只多音字语料决策） |
| B | live 五子模块五遍（6efe01a5c，25 项） | popular 内联搜索未钉 rooms target P1（主播 tab 记忆使内联搜索恒空）；favorites 开播提醒 watch 文件三修（空 covered/空关注不落盘/resume 不 adopt 冻结期已报再报）；history 单删缺重看守卫+上限调低即时 trim+坏行零容错；search 失败横幅不随切换重置+narrow 谓词统一+失败串句化共享映射；areas 平台切换滚动保持（KeyedSubtree）；DEVIATIONS+2（setTags 镜像快照整条覆写/room: 前缀直达未实现） |
| C | multiview/recorder/room+iptv 五遍（ef855b675 主修 45 项 + 0b8a5d989 收口补遗） | iptv 导入 flow commit 重入守卫；iptvPlay NoTransitionPage 稳定 key+换台反转开关生效两 P1；multiview _save 串行队列；recorder finish/setFinalPath 守卫与 begin 对称化 P1；room 礼物双开关接线、快捷键嵌套交换修复（CallbackShortcuts 在 Focus 外全键死）、睡眠定时器换房清场、聊天边界标记改挂持有列表最新行、composer 瞬断保留草稿（AbsorbPointer）、recorderPlatformsOf 去重；iptv groups 控制器补 changes 订阅；DEVIATIONS+19（9 本会话+10 并行执行器合并归档） |
| D | vod+huya 五遍（bfb2af096 ~55 项 + a32c18d14 收口） | 双 P1 两播放器页 dispose 后读 ref（改音量会话必抛 StateError 跳过全拆解、引擎带声泄漏，initState 捕获 controller）；huya selectQuality opened 旗标+busy 门；vod 完播重播/回拖复位倒计时+≤5s 切清晰度保位+三页滚动保持补 PageStorageKey；下载 206 分块 total 未知改写+rename 夹缝按字节清理；新键 4 枚；DEVIATIONS+4（队列 JSON 零容错/uploader 共享 provider/绘制期快照/单位符号） |
| E | hongguo+bilimusic 五遍（43c88258e ~20 项 + fd5080a1c official 补记 14 项） | 相关推荐 build 内 postFrame 每帧互踢 P1（两系列页同 watch 一 provider 无限循环）；播放失败断点差一位 P2（1 基展示序号 vs 0 基 indexWhere 恒不等全从头播）；卡片菜单下载 await 后裸 ref×4 前置；bilimusic EQ/下载 dispose 冲刷改 _lastSnapshot 镜像+sink 排水；hongguo covers 优雅 null 入失败记忆+三 shelf 逐行容错；official 层 gorgon 尾字节对齐 signer、弹幕末窗空窗收尾、Cookie Expires RFC-1123 解析、15 处 as num? 改 _intOf、reserve 19 位越界前置；孤儿键清理 17 枚；DEVIATIONS+3 |
| F | layouts/settings/公共组件 五遍（c97d5b5f0 9 项 + 605eff200 第二执行器 22 项） | data_cache await 后 ref.invalidate P1（改 await 前捕获 containerOf）；DownloadQueueHeader query 一次性种子 P2（DsSearchField 内部 controller 不同步，三下载页一次修复）；cover_preview_player open 中段抛错 handle 孤儿 P2 群组；auto_shutdown 写盘 try+弹窗 _applying 门；network_pane 端口错误残留；danmaku resetAll persistBatch 单事务；_sizeOf/_posterOf 记忆化；图标钮 DsTooltip×16；menuGroupLabels 死链四点删；DEVIATIONS+1（TvDialogLock 嵌套提前释放） |
| G | 复检收口（0ba18df53） | 5 只读代理逐项核对 A–E 五轮修复全部在位（C 轮 33 项中 32 在位+1 归属勘误）；补修 room_controller 三处内核竞态弃开异常经 unawaited 直达 zone（补 try/on Object+appLog(room.player)+isCurrent/planEpoch 门+_reportOpenTiming）+_paidShown 命中 remove..add 刷位再做 500 上限淘汰；错误串句化案复核注记保留；第四循环 A–G 压缩为摘要表 |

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
