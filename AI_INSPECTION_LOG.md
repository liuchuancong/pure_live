# AI_INSPECTION_LOG.md — UI 巡检轮次记录

> 每 20 分钟一轮、按 A–G 队列循环：A music · B live(popular/favorites/history/areas/search) ·
> C live(multiview/recorder/room)+iptv · D vod+huya · E hongguo+bilimusic ·
> F layouts/settings/公共组件 · G 复检收口。只保留最近有效记录：第四循环 A–D 在案，
> 第三循环 A–G 七轮全文在案，第二循环 A–G 均已压缩为文末摘要表；第一循环 A–G 均已压缩为摘要表
> （明细见各自 commit 与 DEVIATIONS.md）。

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

## 轮次 G（第三循环）：复检收口 — 2026-12-05

提交：本条所在 commit（3 文件：1 dart 补修 + DEVIATIONS.md + 本记录）；`dart analyze lib`：**No issues found!**（零残留）；
本轮无 i18n 改动，`dart run slang` 未执行；`dart format` 本轮 1 个 dart 文件 0 changed。
审查方式：3 个并行只读代理对第三循环 A–F 六轮修复逐项核对（A+B 17 项、C+D 17 项、E+F 25 项，共 59 项，
每项引用现行 file:line 与关键代码行）+ 主会话对六轮 commit numstat 横扫（改动面与台账申报一致）+
公共交互组件回归窗口核查（F 轮代码 commit 9ce0e3d06 即 HEAD、自该提交起 lib/shared 与 settings 零改动，
F 轮已对其全量复审，无新增回归面）。

### A–F 复检结果：59/59 在位

- **A（music，6df41df7b，15 dart +364/−193）**：广场 `lastFailed`+失败横幅+失败页重试、`_import` on Object、
  搜索 (tracks 恒等, query) 记忆化、charts 头部 45% 折叠、discover/local/榜单 extent 随字号、EQ 气泡与 4 处
  钉宽读数 FittedBox、歌曲行三钮/最近清空/歌词预览 DsTooltip、`searchTypeGroup`/`songlistTabGroup` 双语在位。
- **B（live，1ac0e7029）**：history `_refreshAll` on Object+danger toast、popular `_showPage` search.error
  早退+重试 `_page=1`、搜索历史 45% ConstrainedBox、popular/areas `_persist` 写侧兜底、WebView2 下载分支
  launchUrl 返回值 toast、stripTag `contains` 复查。
- **C（c36dcdd20）**：room `_with` `error ?? state.error`+六成功点 clearError（实现为 `_with` 的命名参数，
  功能等价）、multiview assign 移动语义、recorder `_editQuality` 按 id 重读、iptv 三 tab 底距、锁定态垂直
  拖动 handler 置 null（等价门禁）、`deferDeactivate` 可取消、autoLowQuality 入状态+toolbar watch、表情面板
  双 Flexible、发送 `_sending` 守卫、留言板失败条、`paneFailureText` 归一。
- **D（c7b627c60）**：两 UP 主页 RouteAware didPopNext 重 open 自己（huya 兼恢复 replay tab）、
  `downloadFailureText` 四接入点、6 处 `VodFailure.message` 入库、exchangeFailed toast（identical 去重）、
  `_starting` 守卫+保活 dispose 释放、近结尾续播归零。
- **E（63aa56d5c+cdaca32eb）**：QR 轮询 done 只停轮询不 pop、弹幕/评论/剧评/相关 generation 守卫四兄弟、
  评论面板 RouteAware didPopNext、feeds 首屏失败写空集/追页失败保留、shuffle 骑现成置换表、removeAt 删当前
  行真切歌、`renditionNone`/`favoritesRemoveDesc`/`downloadEta` 三键双语在位、`hongguoSeriesRowExtentOf`
  恰 7 处、`_searchGen`/`_picksGen`、`kBiliSongRowHeight=56` 单源、fromJson 回读 error。
- **F（9ce0e3d06）**：semanticFormatter 回调参数、hold `reset()`+`_resetAll` 恰十一项、module_playback
  try/on Object、player_kernel/room_card confirm 前预捕获、`_portError` 行内报错、`_packageInfo` 问一次、
  showAppConfirm Slang 默认文案、paged_card_list `_turningPage`、CardList StatefulWidget `_asking`、
  RoomCoverChip `maxLines ?? 1`、bilimusic ETA 包 `downloadEta`、`proxyPortInvalid` 双语在位+13 孤儿键
  两语言零命中（recorder/music 域同名键在用不相干，符合申报）。

### 复检发现并补修（1 项，E 轮引入的回归）

| 位置 | 问题 → 动作 |
|---|---|
| bilimusic_discover_view.dart `_lookupBvid` catch | E 轮给 `_search`/`_loadSearchPage`/`_loadPicks` 加了 `_searchGen` 代次守卫，但 bvid 直查的**错误路径漏了**：success 分支有 `gen != _searchGen` 早退（:173），catch 只有 `!mounted`（:190）——旧 bvid 查询失败撞上新搜索在飞时，把新搜索的 loading footer 洗成旧错误并提前落 `_searching=false` → 对齐姊妹 `_loadSearchPage` catch 口径补 `gen != _searchGen` |

### DEVIATIONS 复核（1 关闭，其余保留）

- 「红果下载页 build 期间同步扫盘」**复核关闭（维持现状）**：录条行号即指纹门控代码本身
  （hongguo_downloads_page.dart:239-246），同步扫盘只在 done 集合/目录指纹变化时发生，实质缓解此前轮次
  已落地；残余的 build 内写缓存字段与 G（第二循环）为 bilimusic 补修并接受关闭的模式完全同型
  （bilimusic_downloads_view.dart:145-153），按同款口径不再单列待办。
- 其余 16 条复核后保留：产品/数据一致性类（superChatIncludesMembership 死置、chatPanelWidth 死置、
  downloadWriteLyric 死设置、红果 .part 遗留、bilimusic rename 占位、代理密码清除无确认、忘记连接码/
  吊销设备/重置设备无确认）待人工决策；视觉/交互取舍类（multiview 色值两处、卡片阴影两派、壁纸失败态
  三形态、GitHub 镜像删除无确认、`_BarProgress` 触控高度、room_bottom_panel 死代码、沉浸顶栏极窄溢出、
  设置域 build 同步 IO 两处、vod 剧集浮层全量构建）待实测确认或属刻意设计。

### 台账维护

AI_INSPECTION_LOG.md 压缩：第二循环 F/G 两节全文压入文末摘要表（第二循环 A–G 齐全），
第三循环 A–G 七轮全文在案。

### 命令结果

- `dart run slang`：未执行（本轮无 i18n 改动）
- `dart format`（本轮 1 个 dart 文件）：0 changed
- `dart analyze lib`：**No issues found!**

未做运行时视觉验证，等用户构建后实测。本轮代码变化仅 1 处守卫补齐（bvid 查询失败不再干扰并发的新搜索），
无可见 UI 变化。

---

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
