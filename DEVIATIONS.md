# DEVIATIONS.md — 巡检发现但未自动修改的事项

> 规则：涉及金额、权限、数据一致性、数据迁移、业务规则变更的问题只记录、不自动修改；
> 或经判断属刻意设计、改动收益低于风险的事项，留待人工决策。

## 2026-12-07 轮次 B（第十六循环）：follow.tags 文档级损坏读空后下一次写会落盘丢失一条（已补日志，拒写门留记录）

1. **`FollowTagsController._read` 对 `follow.tags` 的文档级损坏（jsonDecode 抛错 / 非 List 外来文档）读作空库并已补 warning 日志，但下一次 `add`/`rename`/`move` 的 `_write()` 仍会把「原标签全集」覆盖为「新单条」——原始标签从磁盘永久丢失（本轮只补了可诊断性日志，拒写保护未自动落地）**
   - 位置：`apps/pure_live/lib/modules/live/favorites/data/follow_tags.dart:62-90`（`_read` 文档级两处回退已带
     `appLog.forCategory('favorites.tags')` warning；写口 `_write` :216-221 无差别覆盖 `_tagsKey`）。
   - 现象：手工编辑或坏恢复把 `follow.tags` 写成不可解码 blob → 标签面板静默空库（现在至少有日志）→
     观众添加一个标签 → `_write` 用单元素列表覆盖原键 → 全部原标签永久丢失，并随下一次多窗口标签同步扩散。
   - 未自动修改的原因：正修=写口在「存储存在但本轮读取不可解码且当前状态等于初始空读」时拒绝覆盖（需要
     在 `_read` 留「读坏」闩并让全部写动词改为显式失败面——新增 toast 文案与 `_write` 返回值契约变更，波及
     add/rename/remove/move 四动词与 pane/picker 两表面的失败路径），属数据一致性写行为/业务规则变更；
     且触发前提是需要外部力量（手编/坏恢复）制造坏 blob，正常路径不可达。留人工裁决是否值得为该边角
     引入写拒绝契约。

## 2026-12-07 轮次 E（第十五循环）：hongguo 账户层非零业务码一律判重登录一条（只记录）

1. **`HongguoAccountClient._json` 对 200 响应的任意非零 `code` 一律抛 `requiresRelogin: true`，唯一消费点收到该旗标即 `signOut()`（清内存态并删除存储凭证）——服务端忙/限流/CDN 软挡返回的非零业务码会把仍有效的登录当会话失效，触发破坏性登出**
   - 位置：`apps/pure_live/lib/modules/hongguo/official/hongguo_account.dart:200-203`（`_json`
     非 0 即 `requiresRelogin: true`）；消费点 `hongguo_account_state.dart:102`（`requiresRelogin`
     → `signOut()`）；受影响读端含 `profile()`/`history()` 的 multi-detail/`favorites`/`reservations`。
   - 现象：模块页初始化（持凭证而 profile 为空）即 `refreshProfile()` → `/reading/user/info/v1/`
     回 200+非零码（服务器忙、限流、CDN 软挡——`hongguo_official.dart:737` 自书 CDN 会间歇软挡）→
     用户被登出、存储凭证被抹，必须重新扫码；瞬时失败换取不可逆后果。
   - 未自动修改的原因：正修=只对平台明确的会话失效码置位（需 passport/bookapi 具体 error_code
     语义表，离线无法核实，猜错会把真失效的会话留在原地形成另一种死循环），或消费端 signOut 前
     用第二次 `profile()` 复核确认（新增网络往返与失败组合语义）。改「何时强制登出」属会话生命周期
     业务规则+凭证数据一致性敏感区，留人工裁决。

## 2026-12-07 轮次 B（第十五循环）：开播提醒正文无名字变体缺一条（只记录）

1. **`liveAlertBodyOf` 的空名字清洗只认 `{name} · `、`{name} `、`{name}` 三种形状——中文模板 `{name} 正在 {platform} 直播` 走 `{name} ` 臂剥出「正在 huya 直播」：主播名未知时通知正文以动词开头、无主语，不成句（标题有 `liveAlertFallbackTitle` 兜底，正文没有对应兜底）**
   - 位置：`apps/pure_live/lib/modules/live/favorites/alerts/live_alert_watch.dart:18-23`
     （`liveAlertBodyOf`；消费点 `contentOf` :76 与应用内海报 `live_alerts.dart:467`）；模板源
     `t.settings.liveAlertNotificationBody`（zh-CN 生成件 :9663 形状 `{name} 正在 {platform} 直播`）。
   - 现象：关注行的 `name` 未知（抓取失败/平台不给）时，开播提醒正文缺主语；英文模板同理剥成
     「is live on huya」。功能不坏，文案破损。
   - 未自动修改的原因：正修=给 `LiveAlertTexts` 增加「无名字正文模板」变体（新 slang 键 zh+en +
     选择逻辑镜像标题的 fallback 路径），但该 typedef 经 `LiveAlertWatch.toJson` 的
     `texts:{body, fallback}` **序列化进跨表面共享的 watch 文件**（`live_alert_watch.json`，应用侧与
     后台检查 isolate 双读双写）——改形状属持久化状态文件 schema 变更，需容错读端（旧文件缺新字段）、
     双写端同步与版本判定，涉数据一致性敏感区，留人工裁决。

## 2026-12-06 轮次 E（第十四循环）：bilimusic 下载文件命名无身份键一条（只记录）

1. **下载文件名 = `UP - 标题`（多 P 加 P 序号），不含 bvid/cid——两个不同稿件的同名词干共享同一路径：后完成的覆盖先完成的成品，且 `offlineFirst` 默认开时 `localPathFor` 按「词干+后缀」匹配把 B 稿的文件静默当成 A 歌播出**
   - 位置：`apps/pure_live/lib/modules/bilimusic/controller/bilimusic_downloads.dart`
     （`BiliDownloadTask._safeName` :141、`filePath` :102、`localPathFor` :218——模块内其余身份键均为
     `BiliSong.key`（bvid/cid 系），唯落盘文件名没有）。
   - 现象：转载/重传稿件同名同 UP 常见 → 文件互相覆盖、离线播放错源，覆盖后两条记录仍都显示 done，
     无任何提示（错歌面里唯一的线索是封面/标题与声音不一致）。
   - 未自动修改的原因：修法=文件名带身份键（或旁落 bvid→路径映射记录），但改命名方案涉存量下载文件的
     迁移口径（旧文件是否改名、双读窗口、记录如何重建），属数据迁移敏感区，留人工裁决。（与在案
     第八循环「多档位共用同一 `.m4a` 词干」同族，本条把「跨稿件身份」维度补全。）

## 2026-12-06 轮次 D（第十四循环）：全仓剪贴板写裸 await 一类（只记录）

1. **用户可见「已复制」动词的 `Clipboard.setData` 全仓裸 await 无网——平台剪贴板被占用时分享动词静默失败且异常落 zone，无失败话音**
   - 位置（agent 实扫 7+ 处同口径）：`apps/pure_live/lib/modules/vod/pages/vod_season_page.dart:2742`（`_share`
     分享链尾部，`unawaited(_share())` 触发）与全仓同类：`webdav_help_page.dart:76`、`lan_sync_pane.dart:74`、
     `config_preview_dialog.dart:55`、`wallpaper_preview_page.dart:1264/1517`、`font_manager_page.dart:22`、
     `data_cache_panes.dart:170`。
   - 补遗（轮次 E 第十四循环实扫，D 轮清单漏列的 hongguo 侧余量，同口径并入本条）：
     `lib/modules/hongguo/pages/hongguo_page.dart:2056`（主页 UID 复制）、
     `lib/modules/hongguo/pages/hongguo_player_page.dart:2648`（播放页 `_shareSeries`）、
     `lib/modules/hongguo/pages/hongguo_series_page.dart:290`（剧集页 `_share` 的剪贴板回退臂——
     前置 `SharePlus.share` 已包网，唯此回退臂裸 await）、
     `lib/modules/hongguo/widgets/hongguo_card_menu.dart:145`（卡片菜单链接复制）。
   - 现象：Windows 下剪贴板被其它进程占用时 `Clipboard.setData` 可抛——成功 toast 永不出现、也无失败话音
     （分享/复制动词静默无响应），异常落 zone 成无主 async 错误。单页修会造成仓内两口径，故按全仓约定
     统一处理才收口。
   - 未自动修改的原因：收口应全仓一并包网（`on Object` 后 toast 改失败话音，`common.copyFailed`
     「复制失败/Could not copy」双语键已在，复用即可零新键，涉 10+ 文件横切面批），属仓级「复制失败
     至少出声」口径决策，照 D13「下载设置 setter 族」先例留人工裁决。
   - **✅ 已于轮次 G（第十四循环）修复销案**：全仓 26 处 `Clipboard.setData` 一次性收口（24 处补网 +
     2 处既有先例 live/toolbox）。销案依据：留案自书的「仓级口径决策」实际已被仓内先例解决——
     `common.copyFailed` 双语键 + toolbox_page.dart:687-693 / direct_link_dialog.dart:171-176 两处
     try/on Object→danger toast 形状早已在案，本批照该形状统一其余 24 处（失败 toast 复用同键零新键、
     成功路径逐字不变、room_user_card 失败臂保持先 pop 对话框再 toast 的原序）。slang 未执行（零新键）。

## 2026-12-06 轮次 E（第十三循环）：bilimusic 备份清单与豁免不变式矛盾一条（只记录）

1. **bilimusic.queue.v1 / bilimusic.playMode.v1 在备份文档里，而播放控制器被刻意豁免于 settings refresh 且无 watch 自愈层——还原后第一次 persist 把还原前的旧队列写回，还原数据被静默抹除**
   - 位置：`apps/pure_live/lib/features/backup/document/backup_settings.dart:476-477`（两键在备份清单）；
     `apps/pure_live/lib/app/providers/settings/settings_refresh.dart:224-232`（注释明言播放控制器与其下载队列
     刻意不进 refresh 列表——避免切断在播音频）；`apps/pure_live/lib/modules/bilimusic/controller/bilimusic_playback.dart`
     （全文无 `StoragePrefs.watch()` 订阅队列键）。
   - 现象：备份还原（或同进程第二窗直写）后磁盘上的队列/播放模式已换，运行中的控制器仍持旧内存队列与
     `_lastQueueSnapshot`，无任何机制重读；下一次 `_persistQueueSoon`（任意播放/seek/入队）把旧队列写回，
     还原进来的队列被静默覆盖。`settings_refresh.dart:183-189` 的豁免前提不变式是「队列键不在备份文档」
     （vod/huya/hongguo/music 各队列键均遵守），bilimusic 两键打破了这条不变式——settings/library/eq 三个
     快照控制器各自有 watch+`_rawSeen` 回声抑制自愈层，唯独 playback 没有。
   - 未自动修改的原因：修法三选一——(a) 把两键移出备份文档（改变备份文档语义，涉数据迁移：旧备份里已
     存在这两键，移出后旧备份还原行为要定口径）；(b) 给播放控制器加 watch+debounce+`_rawSeen` 自愈层
     （涉控制器生命周期改造，队列热写频繁、回声窗口要压）；(c) 进 refresh 列表（会切断在播音频，与豁免
     理由直接冲突）。属备份/迁移数据一致性敏感区，留人工裁决后一并落。

## 2026-12-06 轮次 E（第十二循环）：hongguo / bilimusic 三条（只记录）

1. **bilimusic 播放中的位置从不持久化，队列恢复的「听到哪里」退化为「最后一次 seek」**
   - 位置：`apps/pure_live/lib/modules/bilimusic/controller/bilimusic_playback.dart`
     （`_persistQueueSoon` 全部调用点：seek/play/队列变更；transport tick 与 pause 均不触发）。
   - 现象：不 seek 直接听歌到一半杀进程 → 队列键里 positionMs 仍是开播时存的 0 → 冷启恢复
     以 0 断点重开，且打开时把 0 经 `recordPlay` 回写最近播放，冲掉播放页层
     （`bilimusic_player_page.dart` `_checkpoint`，仅离开播放页时写）记录的更细断点，
     「继续播放 N%」行丢失。music 先例有周期性位置落盘（music_playback.dart
     "How often a running position is written; a seek or pause writes at once"）。
   - 未自动修改的原因：位置持久化频率涉写入策略（每 tick 落盘 vs debounce 档位）与
     recordPlay 回写口径两层配合，属行为设计变更；留人工定档后一并落。
   - **✅ 已于轮次 E（第十五循环）修复销案**：照 music_playback.dart 先例给 transport 监听补
     10s 节流持久化（暂停即写；bilimusic_playback.dart:1430 间隔常量 :359），档位取仓内
     既有 music 先例而非新定档；G 轮（第十五循环）读码复核在位。

2. **hongguo 下载合并 `_sameFileContents` 假设两次 openRead 分块边界一致**
   - 位置：`apps/pure_live/lib/modules/hongguo/controller/hongguo_downloads.dart`
     （逐块 `right.current.length != chunk.length` 即判不匹配）。
   - 现象：两个独立文件流的 chunk 切分无契约保证一致；边界不同会把内容相同的拷贝误判
     不匹配 → merge 误报失败（源文件保留，不丢数据，仅功能误败）。实测同机同文件通常
     同分块，故存疑。
   - 未自动修改的原因：按字节序双指针或全量 hash 重写涉合并热路径性能取舍，收益低
     （仅误败、不损坏），留实测确认误败频率后再定。

3. **hongguo 换 genre 弃置的 `HongguoHomeFeed` 持有 `LiveHttp` 不关闭**
   - 位置：`apps/pure_live/lib/modules/hongguo/controller/hongguo_account_state.dart`
     （`_feed = null` 换类型时旧 feed 无 close；对照 `hongguoDownloadProxyProvider` 有
     `ref.onDispose(proxy.close)`）。
   - 现象：每次换 genre 弃置一个含连接池的 feed 对象，依赖 live_net 空闲连接自愈；
     规模有限（每次换类型一个），存疑。
   - 未自动修改的原因：feed 生命周期归 controller 字段私有，加 close 需把弃置点与
     provider dispose 链打通，改动面与实测收益不成比例，留观察。

## 2026-12-06 轮次 D（第十二循环）：huya 两条（只记录）

1. **huya 下载换清晰度重试同扩展名时 `.part` 跨 rendition 续拼，无完整性闸**
   - 位置：`apps/pure_live/lib/modules/huya/controller/huya_downloads.dart`（`download()` 的
     `sameTarget` 只比扩展名；`_run` 按已写字节发 range 续传）。
   - 现象：失败任务（清晰度 A，mp4）以清晰度 B（mp4）重下时复用旧 `.part`，两种编码字节
     拼接成一个文件。**这精确镜像 vod 队列现行写法**（`vod_downloads.dart` 同型 `sameTarget`
     判定），属全 app 既有取舍而非 huya 独有回归。根治（把 qn 纳入目标身份判断或换画质时清
     `.part`）涉两队列同步改与旧 `.part` 处置策略（丢已下字节还是续拼），数据一致性敏感，
     留人工统一裁决。
   - 未自动修改的原因：需与 vod 队列对称改才不产生模块间行为分叉；单改 huya 侧会让两队列
     语义不一致，属业务规则统一问题。

2. **huya 三个 prefs 托管控制器（followedUploaders / search.history / videoColumnWidth）无 StoragePrefs.watch 自愈层**
   - 位置：`apps/pure_live/lib/modules/huya/controller/huya_video.dart`（三 provider build()
     一次性读，无 watch+debounce+onDispose）。
   - 现状核对：三键均在备份清单（backup_settings.dart:345-347）、四 provider 均在
     `kSettingsProviders`，备份还原与 LAN 同步都经 `refreshSettings` 失效重建，一致性链路成立。
     残余缺口仅「同进程第二窗口不经 refreshSettings 直写这些键」一条路，而 huya 搜索/关注/
     列宽 UI 当前只存在于主窗。对照 bilimusic 先例注释（settings_refresh.dart「each also
     watches its own key」）尚差一层 watch。
   - 未自动修改的原因：照 bilimusic 三快照控制器加 watch 是纯增益，但 watch 层涉控制器生命
     周期改造（debounce/onDispose/_rawSeen），留后续轮次批量处理同类时统一落法，避免单轮膨胀。

## 2026-12-06 轮次 C（第十一循环）：multiview / iptv 两条（存疑，只记录）

1. **multiview 静音墙下对「已选中格」调「设为有声」是 no-op（按钮动词与行为不符）**
   - 位置：`apps/pure_live/lib/modules/live/multiview/multiview_playback.dart`（`select` 入口
     `if (_selected == slot) return;` 早退——选中同一格不再走后续路径）。
   - 现象：墙级静音（wall muted）打开时，点选中格的音量钮或格底希望单独恢复该格出声，因该格
     已是选中格而被早退吞掉，用户须另找工具栏解除整墙静音；`setAudible` 的按钮语义与实际行为
     不符。交互上「select=聚焦、mute-all 是墙级开关」也能自圆其说。
   - 未自动修改的原因：修法（选中已静音格时顺带解除该格/整墙静音）改变墙级静音与格级选中两
     状态的交互语义，属产品交互裁决，留实测后定夺。

2. **iptv `TrayPlaybackBinding` 会话 id 恒为首频道 id（embedded 换台不换路由）**
   - 位置：`apps/pure_live/lib/modules/iptv/pages/iptv_play_page.dart`（约 :3270， embedded
     换台为页内原位替换，`sessionId: 'iptv:${widget.channelId}'` 不随 `_channel` 更新，而
     snapshot 的 title/actions 跟随 `_channel`）。
   - 现象：托盘快照内容是当前频道、会话标识却是首个频道——仅作会话标识用途下通常无害，但若
     app 侧 `TrayPlaybackBinding` 按 sessionId 缓存/去重快照，旧标题可能被钉住。
   - 未自动修改的原因：是否成立取决于 app 侧 tray_playback_binding 的去重语义（本轮未审）；
     盲改 sessionId 生成规则可能破坏托盘动作与会话的配对。留查 app 侧实现后裁决。
   - **✅ 已于轮次 G（第十一循环）复核销案（维持现状，无需代码改动）**：app 侧实现已审——
     `_publish`（tray_playback_binding.dart:57-79）在 id 不变时仅以新快照/新执行器整条
     `register` 覆盖（相等跳过只比对同一 State 实例的上次发布值，无任何按 sessionId 的
     跨换台缓存）；registry 侧 `register`（tray_playback.dart:94-109）按 id 移除旧条目后
     插入新快照并覆写执行器表，托盘会话内容始终跟随当前频道——「旧标题被钉住」前提不成立。
     且 `IptvPlayPage` 全仓仅 iptv_page.dart:303 一处构造（无同 view 下双实例同 id 碰撞面）。
     sessionId 作为「页面实例标识」粒度稳定，正是注册表会话键的预期语义。原案关闭。

## 2026-12-06 轮次 C（第十一循环）第二执行器：三条（只记录）

1. **recorder `recorder.pollingEnabled`/`recorder.autoStartOnBoot` 在备份清单里被声明为 string 种类，而应用侧始终按 bool 读写——两开关自 aaf46e37e 起静默退出备份/还原**
   - 位置：`apps/pure_live/lib/features/backup/document/backup_settings.dart:338-339` 声明
     `BackupPrefKind.string`；`apps/pure_live/lib/modules/live/recorder/data/recording_settings.dart`
     用 `_storedBool`/`_write`→`setBool` 读写（`live_storage` 的 `getString` 对 bool 值返 null，
     导出侧 null 即整个键省略；还原侧 `value is String` 对旧备份里的 bool 同样跳过）。
   - 现象：aaf46e37e（共享密钥库提交）把这两个键的种类从 boolean 翻成 string 且未同步另一侧，
     此后每次导出静默丢掉两键、还原不回填——「轮询等待任务」「开机自动续录」的选则每次还原
     都回落默认值。recorder 其余键全部种类正确。
   - 未自动修改的原因：修法（翻回 `BackupPrefKind.boolean`）改变既有备份文档的还原语义，属
     备份/迁移数据一致性敏感区——翻回后旧备份里残留的 string 形态值行为如何、要不要兼容读取
     一次，属人工裁决。

2. **room_open_timing 各阶段时长取自挂钟（DateTime.difference），NTP 步进可产生负数/失真遥测**
   - 位置：`apps/pure_live/lib/modules/live/room/controller/room_open_timing.dart`（全部 mark
     与 `stages`/`total`/`line` 均为 DateTime 比较与差值；构造器带 `DateTime Function()? now`
     测试缝）。
   - 现象：Android TV/桌面休眠唤醒后的 NTP 校步可让后到的 mark 早于 `started`，产出负
     `detail=`/`total=` 或整段错位——这批数字是「选哪种修法」的决策依据（类文档自书）。
   - 未自动修改的原因：改单调钟（Stopwatch/elapsed 微秒）需整类重写比较与分段逻辑（`_took`
     的 `identical` 身份去重依赖 DateTime 对象身份，整数需改按索引），且 `test/live/room_open_timing_test.dart`
     以固定时钟断言阶段数值，本环境不跑测试无法验证改动等价——记档留人工裁决后连同测试一起改。

3. **睡眠定时器到点只暂停播放，不触及录制任务与悬浮窗（业务规则待裁决）**
   - 位置：`apps/pure_live/lib/modules/live/room/player/sleep_timer.dart`（`onFire_`）接
     `room_page.dart` 的 `roomProvider.pause()`；录制任务按句柄独立于页面存续，悬浮窗亦不受
     触及。
   - 现象：用户「N 分钟后停止」的意图若含「结束本次录制/关掉悬浮窗」，现实现不覆盖；反之
     「录制按设计比页面活得更久」也说得通。
   - 未自动修改的原因：产品语义二选一（到点=只停画面 vs 到点=收尾整间房），动它会改录制
     业务规则，留人工裁决。

## 2026-12-06 轮次 B（第十一循环）：favorites 标签写回竞态一处（只记录）

1. **`setTags`/`stripTag` 以 watch 流镜像快照整行写回，可回滚并发 refresh 刚合并进店的新状态**
   - 位置：`apps/pure_live/lib/modules/live/favorites/data/follow_repository.dart:265-298`
     （`setTags` 取 `state.rooms` 镜像行 `repository.add(updated)` 整行替换；`stripTag` 同型；
     `LiveRoom.mergedWith` 不合并 local 以外的字段）。
   - 现象：自动刷新（`refreshRooms`/开播提醒检查的 `mergeAll`）并发落店、watch 事件尚未送达
     镜像的窗口期内做标签勾选/移除，会把刚合并的「已下播/新标题/新观众数」回滚成快照旧值。
     窗口为单个 watch 事件派发周期，后果是旧角标/旧标题且下一次刷新自愈，不丢数据；第十循环
     已给两条路径补 `contains` 门（防更严重的「取关被快照复活」），此为残留面。
   - 未自动修改的原因：属数据一致性敏感区。若修，最小改动是 `setTags` 先 `store.get(key)`
     解析当前行作为 rebuild 基底（repository 需新暴露单行读取接口），而非换 merge 语义
     （`mergedWith` 的字段优先级会把 tagIds 之外的字段也搅进来）——接口形状变更，留人工裁决
     「单事件窗口的旧角标自愈 vs 新增仓库接口」是否值得动。

## 2026-12-06 轮次 A（第十一循环）：music sync 合并一处（只记录）

1. **`_mergeUserLists` 的 `locationUpdateTime` 比较方向与自书文档/行内注释相悖——歌单排序合并收敛到旧侧且盖旧时间戳**
   - 位置：`apps/pure_live/lib/modules/music/controller/sync/music_sync_data.dart:304-308`
     （`if (targetTime >= _updateTimeOf(sourceList)) continue;` 后注释写「The target moved the
     list more recently: take its position and time」）。
   - 现象：文档（:222「user lists fold by id with the later `locationUpdateTime` winning the
     position」）与行内注释都声明「较新移动方赢位置」，但实现是 `targetTime >= sourceTime` 时
     `continue`（保留 source 位置），只有 `targetTime < sourceTime`（source 较新）时才换到 target
     位置并把 `locationUpdateTime` 盖成**较旧的** targetTime——方向与盖戳双双倒置，错误选择
     随每次同步固化（一侧移动歌单会被弹回另一侧的旧位置且时间戳回退）。
   - 未自动修改的原因：这是跨设备同步合并语义（模块全程锚定 lx-music 桌面端参照实现
     `mergeList`），属数据一致性敏感区；文档注释本身也可能源自对参照 JS 的误读，盲改一行
     `>=`→`<=` 需先对照 lx-music-desktop 真实源码裁决「参照行为 vs 文档意图」孰真。若裁决
     文档为真，修法为 `if (targetTime <= _updateTimeOf(sourceList)) continue;`（此时盖戳
     `targetTime` 恰为较新值，注释自然成立）。留人工对照参照实现后再动。

## 2026-12-06 轮次 E（第十循环）：hongguo 两条（只记录）

1. **`hongguo_downloads._under` 路径前缀比对大小写敏感（Windows 误判 stranded）——与 recorder `_isWithin` 完全同案**
   - 位置：`apps/pure_live/lib/modules/hongguo/controller/hongguo_downloads.dart:821-825`
     （`stranded()`/`mergeStranded` 据此判 done 行是否在 dramas 根目录内）。
   - 现象：与 2026-12-06 轮次 C #2（recorder `_isWithin`）同型：Windows 不区分路径大小写，
     同目录不同大小写的存量路径会把全部 done 行误判 stranded；并入时 `hongguoFreeDownloadFile`
     撞 FS 层已存在同名文件→逐行改名 `_2` 复制一份、重指行、删源——数据不丢但纯噪音改名。
   - 未自动修改的原因：与 recorder 案同口径——按平台做大小写不敏感比对改变 stranded 判定口径，
     涉跨平台路径语义裁决，留人工决策后再动（两案宜同批统一处理）。
   - **✅ 已于轮次 G（第十二循环）修复销案**：照抄 recorder `_isWithin` 先例（十二轮 C 销案
     注记自书「可照抄一行修」）——`_under` 在 Windows 式路径（`\` 分隔符）下两侧 lowercase
     后比较，POSIX 路径保持区分。非新口径：该助手两侧路径本就同源（`appPaths.shortDramas`
     与 `p.join` 落盘的 filePath，同平台同 style），且 `_under` 自身已走 `p.normalize`
     （package:path 平台 style），字符串比对对齐该 style 语义而非引入新判定；消费方仅
     `stranded()`/`mergeStranded` 只读判定，合并动作（改名 `_2` 复制/重指行）零行为变化，
     仅消除大小写拼写差导致的整架误判 stranded。

2. **`HongguoPublicReviews.episode`（公共页「本集评论」）抓取并解析后无任何消费方**
   - 位置：`apps/pure_live/lib/modules/hongguo/official/hongguo_comments.dart`（episode 列）+
     `hongguo_social.dart`（open 链路每次 open 都拉取解析该列）；全仓 grep 无
     `.episode.items` 读者——评论面板只用 `series` 列。
   - 现象：每次打开评论面板白付一份网络请求与 JSON 解析（纯浪费，无正确性影响）。
   - 未自动修改的原因：两条出路均需裁决——(a) 裁掉该列属 official 客户端接口形状变更
     （若未来要做「本集评论」tab 还得加回）；(b) 补 UI 消费是功能新增。留人工决策后再动。

## 2026-12-06 轮次 C（第十二循环）：recorder 预约跨窗口竞态一条（只记录）

1. **预约（waiting 臂）路径无 claim 探针、`repository.save` 无 startedAt 守卫——跨窗口 last-write-wins**
   - 位置：`apps/pure_live/lib/modules/live/recorder/pages/recorder_page.dart`（`_addFromSearch`
     写入分支，状态检查与 `tasks.add` 之间无本窗口 await）+ `recording_repository.dart`
     （`RecordingTasksController.add` → `repository.save` 直通 `store.put`）。
   - 现象：多窗口架构下另一窗口 engine `beginSession` 可落在本窗检查与落盘之间——本写入
     整行替换（含新 `startedAt`），对方 `setRunning` 随即 startedAt 失配失败并把整个 take
     拆掉（engine 'the recording session was replaced' 路径）。窗口毫秒级；同页 `_deleteTask`
     正是为此持 `acquireRecordingClaim`，预约路径没有。
   - 未自动修改的原因：修法是给预约路径接 claim 探针或带 `expectedStartedAt` 的守卫写，
     属跨窗口写协议/数据一致性裁决，按规只记录不自动修改。留人工决策后再动。
   - **补记（2026-12-07 轮次 C 第十六循环第二执行器）**：同族相邻面两处——recorder_page
     `onDeleted` 预览删除的 waiting/failed 臂（:1136-1140，`tasks.add(row.copyWith(...))`
     整行替换、无 startedAt 守卫，其旁 stopped 臂用 `setStopped` 带 `expectedStartedAt`；
     行读自回调入口、窗口已是读→put 最窄窗）与 room_record_tab `toggleRoomAutoRecord`
     的 armed 写（:884，同属 add 整行替换）。同类同裁决：根因是 `add` 原语本身无守卫写，
     接守卫属写协议设计，维持只记录。

## 2026-12-06 轮次 C（第十循环）：recorder 两条（存疑，只记录）

1. **`acquireFinalizeLock` 在 `lock()` 成功后、return 前的写窗抛错会让句柄不关，该 take 的锁在本进程存续期内永久被占**
   - 位置：`apps/pure_live/lib/modules/live/recorder/engine/recording_finalize_lock.dart:22-36`
     （`lock()` 成功后的 `setPosition/truncate/writeString/flush` 四步若抛 FileSystemException，
     外层 catch 返回 null 但不关闭已锁句柄）。
   - 现象：该 take 的 `hasLiveFinalizeLock` 恒 true、后续 `acquire` 恒 null，行卡 postProcessing
     直至应用重启；重试入口被隐藏（`retryFinalize` 首行 busy 门）、取消按钮点了零反馈
     （`_cancelProcessing` 对 false 静默 return），清障只靠启动期一次 `_recoverStaleProcessing`。
     触发需恰好 ENOSPC/EIO 落在这四步（概率低）。姊妹实现 `acquireRecordingClaim`
     （recording_claim.dart:36-43）open 后仅一步锁、无此窗。
   - 未自动修改的原因：修法是失败路径补 close（或先写后锁），属文件锁协议的错误路径设计，
     涉与 `retryFinalize` busy 门、跨窗口锁语义的联动推演；盲改需核对 `hasLiveFinalizeLock`
     两个消费方。留人工决策后再动。连带未动：`_cancelProcessing` 对 false 补 info toast
     （治标——根因是上面的锁永占与跨窗口死锁行）。
   - **✅ 已于轮次 G（第十循环）修复销案**：写窗四步包 try/on Object，失败关句柄归还锁后
     返 null（镜像上方 lock 失败同款 give-up）。两消费方已核对：引擎 null 路径
     （recorder_engine.dart:1407-1413）本就移出 `_finalizing` 并关 target，句柄归还后本进程
     后续 `acquireFinalizeLock` 可再成功（`retryFinalize` 链路恢复可用）、monitor 探针
     （recording_monitor.dart:187）如实报 false 走启动期 stale 清障；marker 内容全仓无消费方
     （三消费方只测可锁性），成功路径零变化。连带项 `_cancelProcessing` info toast 仍留案
     （跨窗口死锁行根因未动）。

2. **`recording_repository._isWithin` 用大小写敏感的前缀比对判断 take 是否在录制根目录内（Windows 误判）**
   - 位置：`apps/pure_live/lib/modules/live/recorder/data/recording_repository.dart:372-388`。
   - 现象：Windows 不区分路径大小写；用户经存储页以不同大小写重选同一根目录（或盘符大小写
     变化）时，全部 settled take 被误判 stranded，「并入」行出现并执行一次同目录改名——数据
     无损（rename 到原位），但计数与行重写是纯噪音。
   - 未自动修改的原因：按平台做大小写不敏感比对（Windows/`equalsIgnore_case` 前缀 + 归一）
     改变 stranded 判定口径，涉跨平台路径语义；macOS/Linux 保留区分大小写。留人工裁决后再动。
   - **✅ 已于轮次 C（第十二循环）修复销案**：`_isWithin` 在 Windows 式路径（`\` 分隔符）下
     两侧 `toLowerCase()` 后比较，POSIX 路径保持区分。非新口径：同一并入流程里 `_moveOneTake`
     防重入守卫与 `taskOwnsFile` 用的 `p.equals`/`p.isWithin`（package:path Windows style）
     本就大小写不敏，此修是把手写前缀比对对齐到已在生效的同流程语义，非引入新判定口径；
     该对助手全仓仅 `strandedTasksOf` 只读消费，无写入面。双案 hongguo `_under`
     （2026-12-06 轮次 E #1）同型，可照抄一行修，留 D 轮范围处理。

3. **room_chat_feed「以下为新消息」边界标记疑似差一行（观察记录，静态无法判定）**
   - 位置：`apps/pure_live/lib/modules/live/room/chat/room_chat_feed.dart:326-348`（reversed
     列表 index 0 是最底部的最新已持有行，标记以 `[mark, line]` 渲染在该行上方——紧贴标记下方
     视觉上是最后一条已读行而非新到消息；对照 Telegram/B 站未读分割线惯例应画在最后已读行之下）。
   - 现象：注释自述「everything below it is exactly what arrived」与渲染不符；缓解因素：标记
     仅在滚回底部过渡瞬间可见（offset≤2 即恢复跟随清掉标记），机制历经多轮巡检未被打扰。
   - 未自动修改的原因：无法静态判定是接缝代理的有意形状还是差一行；改 `[line, mark]` 需运行时
     目验。留实测后再判。

## 2026-12-06 轮次 F（第八循环）：danmaku 一项

1. **`danmakuShowGifts`（礼物飞行动画开关）偏好死链——有 provider、有持久化、有消费方、入备份，但全仓零写入 UI（用户不可达）**
   - 位置：`apps/pure_live/lib/features/settings/danmaku/danmaku_show_gifts_provider.dart`
     （provider 与持久化齐全，默认 `false`）；消费方
     `lib/modules/live/room/controller/room_controller.dart:224/350/1188/2667`
     （礼物飞行门控，永久跟随默认 false = 礼物飞行动画恒关）；
     `lib/features/backup/document/backup_settings.dart:242` 备份携带该键；
     `lib/app/providers/settings/settings_refresh.dart:89` 入刷新清单。
   - 现象：全仓 grep 证实 `.notifier` 零调用、任何 pane/行/弹窗都无该开关
     （danmaku_panes.dart:214-215 的是另一个键 `danmaku.showChatGifts` 聊天礼物开关）。
     唯一能让它变 true 的路径是恢复一份带该键为 true 的备份。与第七循环 F 在案的
     `superChatIncludesMembership` 同病（偏好承诺与行为不符），但是独立键。
   - 未自动修改的原因：两条出路均涉业务行为裁决——(a) 接线（danmaku 面板加开关行 + 文案双语）
     是给礼物飞行动画开放用户可见开关，属产品行为变更（默认关意味着接线后多数用户行为不变，
     但打开会增加渲染负载）；(b) 删除 provider/备份键/刷新清单行是放弃半成品并动备份 schema。
     与 superChat 案同口径留人工决策。

## 2026-12-06 轮次 E（第八循环）：bilimusic 一项

1. **bilimusic 下载文件名多档位共用同一 `.m4a` 词干——一旦出现按档位并发的下载任务将共用 `.part`/目标文件互相覆写（潜伏，现无 UI 路径）**
   - 位置：`apps/pure_live/lib/modules/bilimusic/controller/bilimusic_downloads.dart:100`
     （`filePath` 把 auto/dolby/k192/k132/k64 全部非 FLAC 档映射到同一 `.m4a` 词干）与
     `:219`（任务 id 按档位键控，同曲两档即两个任务）。
   - 现象：所有现行调用点都经 `biliDownloadSongsWithToast` → `enqueueAll` 且不传 `quality`
     （已核实全仓零调用点传参），同曲按 id 去重后单任务，碰撞不可达。但任何未来调用点开始
     按档位并发下载（如「同时要 192K 与 FLAC」），两任务将写同一 `.part` 与同一目标路径，
     字节交错互毁且行状态互相污染。
   - 未自动修改的原因：修法是把档位后缀进词干（`song_k192.m4a`）——这改变既有已下载文件的
     命名口径，`localPathFor` 的 flac→m4a 回落与历史行路径都要随之迁移，属数据迁移/兼容性
     裁决；仅加守卫拒绝并发同 stem 任务则改变下载语义。留人工决策后再动。

## 2026-12-05 轮次 F（第七循环）旁路巡检：一项

1. **superChatIncludesMembership 偏好写盘、入刷新清单、入备份文档，但全仓零消费方（功能接线缺失）**
   - 位置：`apps/pure_live/lib/features/settings/danmaku/super_chat_settings.dart`
     （provider 与持久化齐全）；`lib/app/providers/settings/settings_refresh.dart:85`；
     `lib/features/backup/backup_settings.dart:241`；l10n 键「Memberships as cards」无任何窗格消费。
   - 现象：房间控制器无条件创建舰长会员卡片（`room_controller.dart:2923`）；本应兑现该偏好的
     `room_super_chats.dart:52 removeMembershipCards()` 全仓零调用。备份恢复会把键写回存储，
     provider 重建为无人观察的值；设置里也没有可翻转它的行。
   - 未自动修改的原因：两条出路均涉业务行为裁决——(a) 端到端接线（加设置行 + 房间控制器按偏好
     门控建卡 + 关闭时清卡）是给会员消息可隐藏化，属产品行为变更；(b) 删除 provider/键/译文/死方法
     是放弃半成品。与 RoomBottomPanel 死文件同型取舍，留人工决策。

## 2026-12-05 轮次 F（第六循环）主修收口：移交注记一项

1. **background_panes 壁纸图库翻页遇「整页全重复」永不终止（鲁棒性注记，第二执行器移交）**
   - 位置：`apps/pure_live/lib/features/settings/panes/background_panes.dart`
     `_load` 的 while 循环与 `_loadMore`（`if (items.isEmpty || items.length < source.pageSize) _hasMore = false;`）。
   - 现象：去重按 url 集合进行——某服务器页返回的条目全部已在 buffer 时，`_hasMore` 不置
     false：`_load` 的 while 会继续向后抓页，`_loadMore`（预览走图）每次点按都再抓一页，
     循环只在服务器真正给短页/空页时才终止。
   - 未自动修改的原因：修法是「一页零新增即视为到头」（`added.isEmpty` 并入终止条件），语义
     变更是分页终止判据——部分源 API 可能返回高重叠页但后续页仍有新条目，提前终止会少给内容；
     继续走则浪费请求。两向取舍属数据获取语义裁决（真实 API 罕见此形态），留人工定夺。

## 2026-12-05 轮次 F（第六循环）第二执行器：两项

1. **player_tuning 不可用预设解码即擦除，窗格占位机制成死路（UI 与持久层自相矛盾）**
   - 位置：`apps/pure_live/lib/features/settings/playback/player_tuning.dart`
     `_decodeTuning`（`preset: presetHere ? storedPreset : PlayerPresetId.balanced`）与
     `lib/features/settings/panes/player_kernel_pane.dart:233-236`（`value: active.availableHere
     ? active : null, placeholder: _presetName(t, active)`，注释自称「restored from another
     platform's backup is named but not offered」）。
   - 现象：跨平台备份恢复的 Windows 专享（如 rtxVsr）/Android 专享预设，解码即被改写为
     balanced——窗格为「命名但不可选」准备的占位路径永不可达，存储中的配方名在下一次写入时丢失。
   - 未自动修改的原因：`tuning.preset` 并非纯显示名——`player_tuning.dart:376` 引擎选项直接
     展开 `tuning.preset.extraProperties`，:431 的换档中性化也按 id 比较；若解码保留不可用 id，
     不可用配方的过滤/解码器键会被发给接不住的引擎（正是解码注释声明要防的）。正确修法需把
     「显示 id」与「引擎生效 id」解耦成两个 record 字段并迁移存量键，属存储记录形状变更，
     按数据一致性边界只记录。

2. **sites_display 编辑草稿跨窗竞速可静默落半份（hidden 落、order 丢）**
   - 位置：`apps/pure_live/lib/features/settings/panes/sites_display_pane.dart` `_save`
     （`await order.setOrder(draft.order)` 后 `await display.setHidden(draft.hidden)`）与
     `lib/features/settings/browse/sites_display_provider.dart:194`（`setOrder` 拒绝非「当前
     存储序的全量重排」，静默 no-op）。
   - 现象：多窗同步桥下另一窗在编辑期间改写顺序时，本窗保存的 setOrder 被 no-op、setHidden
     照常成功，窗格报成功并清草稿——顺序改动无信号丢失。单窗使用不受影响。
   - 未自动修改的原因：失败如何呈现（重读合并/报错保草稿/禁止并发编辑）属多窗同步与编辑
     会话的业务规则裁决；且触发依赖多窗同时编辑同一窗格，低置信。主修执行器本轮在同文件
     在途补失败 toast，跨窗静默 no-op 仍不在其修复面内，留人工裁决。

## 2026-12-05 轮次 E（第六循环）：hongguo / bilimusic 两项

1. **红果首页 feed 会话缓存创建时刻的登录身份，登录态变化后「换一批」仍用旧身份走游标**
   - 位置：`apps/pure_live/lib/modules/hongguo/controller/hongguo_account_state.dart`
     （`HongguoHomeController._feed ??= HongguoHomeFeed(..., account: ref.read(hongguoAccountProvider).credentials)`，
     仅 `!keep` 时重建）与 `lib/modules/hongguo/official/hongguo_home_feed.dart`（`_account`
     随每页请求携带 Cookie 头）。
   - 现象：首屏匿名建 feed → 用户登录 → 换一批继续匿名身份走游标（个性化/设备参数整段缺失）；
     登出同理反向残留。genre 切换会重建 feed，唯独登录态变化不会。
   - 未自动修改的原因：按登录身份失效在途游标会话（跨身份的游标页是否可续、续不了要不要
     丢页）属登录态与游标会话的业务规则裁决；把 account 改为 `page()` 调用参数则是 official
     层接口形状变更。留人工定夺。

2. **红果失败任务重下的旧 `.part` 孤儿（第二循环 E-1 留案，本轮控制器审计复核仍在）**
   - 复核注记：`download()` 对 failed 行重入队仍走 `hongguoFreeDownloadFile` 取空闲名，旧
     `.part` 无回收路径、字节不续传——与本轮发现的表述一致，原案维持待人工决策（续传 vs
     换名重下的口径）。
   - **✅ 已于轮次 E（第九循环）修复销案**：`download()` 对 failed 行改 `sameTarget` 判定——
     `existing.fileName == name` 时复用原 `filePath`（`.part` 原地续传已下字节），
     `hongguo_downloads.dart:494-496`；真不同名才取空闲名并先删旧 `.part`（对齐 huya
     sameTarget 先例）。孤儿与弃字节两向同时消除，与下文 2026-12-04 E-1 同案并闭。

## 2026-12-05 轮次 C（第六循环）：room 聊天一项

1. **聊天面板切走 tab 即丢输入草稿（交互设计取舍）**
   - 位置：`apps/pure_live/lib/modules/live/room/chat/room_chat.dart`（danmaku 页签分支内联
     构造 composer，切到 SC/录制/屏蔽页签时 body 整树替换，`_RoomChatComposerState._field`
     连同草稿销毁）。
   - 现状：瞬断保留草稿（AbsorbPointer，第五轮修）与双 composer 场景（showComposer）均有
     处理，唯 tab 切换这条路径没有；列表侧有 RoomChatListMemory 存滚动位置，草稿无对应机制。
   - 未自动修改的原因：轻量修法是把草稿文本提升到面板 State 或内存级 store、composer
     initState 恢复——草稿的所有权与生命周期（换房清不清、多久算过期、悬浮窗与面板两宿主
     是否共享）属交互设计决策，无运行时验证手段，待产品口径定夺。

## 2026-12-05 轮次 B（第六循环）：favorites 一项

1. **`setTags`/`stripTag` 改收藏不记 LAN 同步日志，标签编辑单向丢失且可被远端旧数据覆盖（数据一致性）**
   - 位置：`apps/pure_live/lib/modules/live/favorites/data/follow_repository.dart`
     （`setTags`/`stripTag` 只写存储不调 `recordFavoriteUpsert`；同步日志仅在 `add` 落盘时补记）。
   - 现象：同步 payload 是整房间 JSON（含 `tagIds`），远端按整 JSON 应用——本机标签赋值/批量剥离
     既不外发，还会在远端任意一次旧 upsert 到达时被旧 `tagIds` 整体覆盖；重新关注同一房间才自愈。
   - 未自动修改的原因：修法是两方法落盘后逐房间补 `_recordSyncFavorite`，属同步协议写入语义变更
     （补记量、去重口径、与 `add` 日志的合并规则需一并设计），无运行时验证手段，待人工决策。

## 2026-12-05 轮次 A（第六循环）：music 两项

1. **歌词偏移滑杆 ±2000ms 与 provider 钳制 ±60000ms 两界不一致（存量超界值的 UI 失真）**
   - 位置：`apps/pure_live/lib/modules/music/pages/music_settings_pane.dart`（歌词偏移滑杆
     min/max ±2000，detail 文本随 provider 值显示）与
     `lib/modules/music/controller/lyric/music_lyric_settings.dart`（水合/写入钳制 ±60000）。
   - 现象：第五循环 A 轮已把微调钮钳到 ±2000 与滑杆同界；但 provider 仍放行 ±60000——跨端同步
     或旧数据带来超界存量值时，thumb 钉在端点、detail 数值与滑杆位置不一致，一拖即静默改写为界内值。
   - 未自动修改的原因：水合钳到 ±2000 是一次性静默缩窄用户存量偏移（数据语义变更）；滑杆放开到
     ±60000 则丧失 100ms 微调手感（1200 divisions 摊薄），第五循环 A 轮已否决过该向。两向都是
     口径裁决，留人工定夺后再动。

2. **bilimusic 播放器 `_leave` 同型裸 `context.pop()`（本轮 music 侧已修，bilimusic 属轮次 E 范围）**
   - 位置：`apps/pure_live/lib/modules/bilimusic/pages/bilimusic_player_page.dart:180`
     （`if (mounted) context.pop();`）。
   - 现象：与本轮修掉的 music 播放页同型——`/bilimusic/player` 顶层路由在冷启动深链下成为唯一
     入口时 `pop()` 抛 `GoError`。本轮只修 music（轮次 A 范围），bilimusic 同型点留待本循环
     轮次 E 巡检同口径修复（`canPop()` 门 + `go(RouteNames.popular)` 兜底）。
   - **✅ 已于轮次 E（第六循环）修复**：`_leave` 同口径落位；同族三处随修——now_playing_bar 的
     tray close 分支（对齐 music 同文件先例）、hongguo 播放页 `_leave`、bilimusic 歌单页删除后
     的页面 pop。

## 2026-12-05 轮次 F（第五循环）：TV 弹窗锁的嵌套提前释放（协议缺陷，无现成触发点）

1. **TvDialogLock 是布尔锁，嵌套 TV 模态时先关者会提前放锁**
   - 位置：`apps/pure_live/lib/layouts/tv/tv_dialog.dart:19`（`TvDialogLock` 单 bool）+ `:26-41`
     （取消逻辑只覆盖「上一个弹窗关闭后 350ms 内再开」的顺序场景）。
   - 现象：TV 上所有 AppDialog/AppPanel 都经 appDialogHost 走 showTvDialog。若 A 开着时再开 B
     （栈叠），B 先关闭时 finally 调度的 350ms 解锁会在 A 仍开着时放锁，`tvDialogLockedNow` 失守——
     恰是该锁要防的「select 穿透到被盖卡片」窗口。
   - 未自动修改的原因：已排查全部调用点（bilimusic create→prompt 等嵌套链均为先 pop 再链式打开），
     现无任何现成触发路径；修法是计数锁或 finally 检查模态栈仍有 TV 弹窗则不调度解锁，属锁协议的
     语义改动，盲改需同步核对 tv_dialog_lock 的两个消费方与 claim 重试语义，留人工决策。
   - **✅ 已于轮次 F（第七循环）收口**：`showTvDialog` 补进程级计数 `_tvDialogsOpen`（入场自增、
     finally 递减），350ms 延迟解锁仅在计数归零时放锁——嵌套/栈叠弹窗先关者不再提前释放，
     原案提出的「计数锁」修法照案落地；裸 scope/null 让位语义照旧不误伤（tv_dialog.dart）。

## 2026-12-05 轮次 E（第五循环）补遗：hongguo official 层

1. **【已于轮次 G（第六循环）销案】红果「相关作品/预约」端点是未替换的模板占位符（P1，留案待人工核对参考实现）**
   - 位置：`apps/pure_live/lib/modules/hongguo/official/hongguo_related.dart:78`
     `_signer.sign('https://$host/reading/bookapi/plan/v:version/', values)`。
   - 原判词「字面 `v:version` 必 404、功能自移植以来静默不可用」经对照参考实现**撤销**：
     参考仓库 N3urda/hongguoTV（本轮网络已可达，逐文件取源核实）的
     `kotlin-tv/core/src/main/kotlin/com/hongguotv/core/ContentRepository.kt:814` 使用**完全相同的字面
     `v:version` 路径**调用 plan 端点，其 `Signer.sign`（Signer.kt:484-536）同样只做 `"$base?$query"`
     拼接、无任何路径模板替换；且该仓特性文档 `docs/features/producer-works.md` 记录 2026-11-11 实测：
     公开只读接口样本 `7697459724635098174` 解析出 **35 部关联作品**、`:core:test` 347 项通过——
     即该端点按字面量即可用（服务端网关按任意版本段路由），本仓移植与已验证参考逐字节一致。
   - 处置：无需代码改动，原案关闭。若实测相关作品仍为空，优先排查 host 表/签名参数差异而非 URL 版本段。

2. **X-Gorgon 尾字节与 signer 孪生实现对齐（服务端校验行为无法离线验证，记录观察）**
   - 位置：`hongguo_comments.dart:87`（弹幕流的 gorgon）。
   - 现象：该处原写 `((reversed >>> 24) ^ 0xEB) & 0xFF`，而 `reversed` 由 8 位循环构成恒在 0..255，
     `>>> 24` 恒 0 → 尾部 20 字节恒为常量 0xEB（不是校验和）；同算法的 signer 版（hongguo_signer.dart:433）
     为 `~(reversed ^ 20) & 0xFF`，代数上即数据相关的 `reversed ^ 0xEB`。
   - 已按 signer 对齐改 `(reversed ^ 0xEB) & 0xFF`。若服务端不严格校验 gorgon 则行为无差；若校验，
     常量尾必然全拒（弹幕功能现状即不可用），数据相关形是唯一可能成立者。若实测弹幕请求新增被拒，
     优先回看本条。

3. **bilimusic 远端歌单详情「下载全部/导入到本地」只作用于已加载页（语义口径待裁决）**
   - 位置：`bilimusic_songlists_view.dart:855-865`（hero 动作只取 `_remoteItems`）。
   - 现象：大收藏夹 `hasMore` 时底部还有「加载更多」，hero 的「全部」实际是「全部已加载」，toast 有数量但文案有歧义。
   - 未自动修改的原因：两种修法（动作前自动取完剩余页 vs 文案改「下载已加载」）属产品语义选择；
     改文案最保守但弱化承诺，自动取完在大收藏夹下有请求量代价。留人工裁决。

## 2026-12-05 轮次 D（第五循环）新增

1. **vod/huya 下载队列持久化为整体 JSON 且读回零容错（数据一致性）**
   - 位置：`vod_downloads.dart`/`huya_downloads.dart` `_readTasks`（`jsonDecode` 顶层失败整队
     列返回空，无隔离备份；单条坏形已按 `entry is Map` 跳过）。
   - 现象：一个截断/损坏的顶层值静默丢弃全部行——包括库与预览页依赖的 `done` 记录；无部分
     恢复、无现场保全。
   - 未自动修改的原因：解码失败时把原值写入隔离键（如 `<key>.corrupt`，至少一次）属持久化
     写入路径的新增行为，涉存储设计与恢复语义，待人工定夺后再改。

2. **huya uploader 共享 provider 的跨页接管语义（本会话已消其直接恶果，彻底方案留案）**
   - 位置：`huya_video.dart` `huyaUploaderProvider`（全 app 单实例）与
     `huya_uploader_page.dart` `didPopNext`。
   - 现象：从视频页进入另一 UP 主主页会重置共享 provider；返回时本页此前会无条件 `open(uid)`
     再拉一页——本轮已改为仅在 provider 所持 uid 与本页不同才重开（不再空白回灌、不再丢滚动）。
     但「同 uid 返回时 videos 空且 error 在场仍会 reset+refetch」仍在（open 自身守卫放行），
     且共享实例使两个 uploader 页无法同时保活各自状态。
   - 未自动修改的原因：per-uid family provider 化（`huyaUploaderCardProvider` 先例）涉页面
     保活与内存取舍，属产品决策。

3. **vod `_phases()` 读的是绘制期快照（文档已按现实改写，行为不变）**
   - 位置：`vod_downloads_page.dart` `_VodBlock`。原注释承诺「action 时读」，实为 build 时
     快照；无功能损害（每个 controller 动词自校相位），注释已如实。此条仅存档口径来源。

4. **`'${seconds}s'`/`'${rate}fps'` 单位符号不入翻译（口径存档）**
   - 位置：`vod_downloads_page.dart` 重试延迟选项、`vod_video_page.dart` 规格芯片。
   - 处置：与 recorder `'REC'` 同口径（行业通用单位符号），已各补一行口径注释，不建键。

## 2026-12-05 轮次 C（第五循环）新增

1. **recorder `moveStrandedTakes` 同卷移动 rename 成功后 `setFinalPath` 抛错会让行指向旧路径（数据一致性）**
   - 位置：`recorder_engine.dart` `_moveOneTake`（先 rename 后 repoint）、`_repointTask`（无错误处理）、
     `moveStrandedTakes`（不捕获）。
   - 现象：文件已搬到新位置、行仍指旧路径——该 take 从任务流消失，`strandedTasksOf` 因旧路径
     `existsSync()==false` 永远无法自愈（库树仍列出，任务卡片打不开）。
   - 未自动修改的原因：最小修法是 catch repoint 失败并尝试 rename 回滚，回滚失败仅记日志——但回滚
     本身也是磁盘写操作（搬回失败则两侧路径都不对），属存储敏感区的错误路径设计，待人工定夺。

2. **recorder `beginSession` 在捕获真正开始前就抹掉上一 session 的事实（数据一致性语义）**
   - 位置：`recording_repository.dart:116-136`（构造全新 task，不带 `filePath/bytes/durationMs`）。
   - 现象：随后 `manager.start` 失败时 `setEnded(failed)` 落在被清空的行上，上一成功 take 的路径从
     任务行消失（文件仍在、库树仍列出）。与 `setRunning` 文档"新会话开始时清除上一会话事实"的时点
     语义存在偏差——是否有意为之待确认。
   - 未自动修改的原因：改构造保留旧事实属数据层写入语义变更，涉失败恢复路径的完整推演。

3. **recorder 聊天 XML 侧车的部分写窗口（数据一致性，触发需 IO 故障）**
   - 位置：`recording_chat_writer.dart:163-167`（body 写入与 `</i>` 闭合之间崩溃留无闭合标签的
     XML）；`:149-191`（某格式 append 中途抛错时 `_ends` 已推进而 `_flushed` 未推进，下一次 flush
     对已写格式重写同一批 entry 造成重复行）。
   - 未自动修改的原因：均需磁盘满/IO 故障触发；修法（预写闭合占位、失败回退计数）涉写序设计，
     属存储敏感区。

4. **recorder `_connectChat` 对 `createSession` 加 `.timeout` 后底层仍可能完成创建（低置信泄漏）**
   - 位置：`recorder_engine.dart` `_connectChat`（`:966` 一带的 `.timeout(_kChatTimeout)`）。
   - 现象：超时后若底层最终成功，产生的 `LiveDanmakuSession` 无人 dispose（是否泄漏取决于
     provider 内部实现）。置信度低，无运行时验证手段。

5. **multiview `_paneGlass` 与 `OnVideoColors.paneGlass` 同名双色（视觉取舍）**
   - 位置：`multiview_wall.dart` 局部 `Color(0xAA0C1018)`（蓝灰）vs `on_video_colors.dart:67`
     `Color(0x99000000)`（纯黑）；同一 pane 内顶部渐变用后者、island/标题签/流信息徽标用前者。
   - 未自动修改的原因：两个值都能自圆其说（蓝灰贴 multiview 冷色调、纯黑是 OnVideo 家族标准），
     收敛方向是视觉设计决策，收敛必然改变其一侧的观感，待设计定夺。

6. **iptv 预约列表面板 `showIptvReminders` 全程不可达（整文件死代码/未完成功能）**
   - 位置：`iptv_reminders_panel.dart:17-20`；全仓零调用方。
   - 现象：预约目前只能逐条回到 guide 行取消，无总览/批量管理入口——面板写完了但没接线。
   - 未自动修改的原因：接线（入口放哪）属功能面设计；删除属功能裁剪。两者都超出"保持功能不变的
     UI 克制优化"，待人工确认是补入口还是删文件。

7. **room 竖屏全屏 + 面板开态下按一次返回同时"关面板 + 退竖屏全屏"（嵌套 PopScope 语义）**
   - 位置：`player_surface.dart` PopScope（`canPop: !_panelOpen && !_danmakuSettingsOpen`）与
     `room_page.dart` PopScope（`canPop: !_portraitFullscreen`）：Flutter 的 pop 阻断会把
     `onPopInvokedWithResult(false)` 通知给路由上所有 PopEntry，两层拦截器同时各自剥一层。
   - 未自动修改的原因：修法需要把 surface 的面板开态暴露给 page（notifier/回调一套接线，仿
     controlsLock 模式），跨两个文件的 pop 语义重构；无运行时验证手段，待专项处理。

8. **room TV 折叠聊天列的展开按钮与顶栏右上 cluster/more pill 重叠（TV 布局取舍）**
   - 位置：`room_page_layouts.dart` 折叠分支 `PositionedDirectional(top: s8, end: s8)` vs
     `player_surface` TV 顶栏 `endInset: s12`（右上 cluster + more pill，`keepControls` 恒可见）。
   - 现象：两个可点控件压在同一角落，展开按钮作为后绘兄弟节点盖住 more pill 起始段。
   - 未自动修改的原因：cinemaLandscape 的 `chatToggle` 走 `topTrailingExtra` 融入同一行是现成
     正确做法，但 TV 折叠分支改挂顶栏行涉布局归属重排（按钮高度/边距、与 endInset 的协调），
     属布局设计决策。

9. **room 聊天暂停态 `_unseen` 把 superChat/徽章回声计入未读（计数口径）**
   - 位置：`room_chat_feed.dart` `_onChat`（`arrivals = _chat.added - _seen` 含全部类型）与
     `_toBottom` 清零口径。
   - 现象：礼物卡与徽章回声不算"新消息"却推高「N 条新消息」角标（本项目渲染层已把两类滤出列表）。
   - 未自动修改的原因：修法需 controller 侧区分类型计数（`added` 的口径改动会波及 feed 的
     `_seen` 记账），涉聊天流账本语义；待与边界标记的后续打磨一并处理。

> 以下 10 条系并行执行器同窗口独立审查的留案（其先行提交 ef855b675 的台账），本轮合并归档；
> 两条与本会话留案同性质者已并入上面对应条目，一条已被本会话实际收口。

10. **multiview 墙写并发丢失更新已加串行队列，墙文档外仍有进程级写者未串行化**
   - 位置：`multiview_controller.dart`（并行执行器已把 `_save` 改为进程内串行队列；多窗口场景由
     store 的 watch 流与各自窗口队列承担，跨窗口仍可能交错）。
   - 未自动修改的原因：跨窗口串行化需仓库层文件锁语义（跨进程），属存储层设计决策；单窗口内
     已修复，跨窗口竞争窗口极小，待实测后再议。

11. **recorder 引擎同任务并发 start 竞态（POSIX 下 claim 按进程持有）**
   - 位置：`recorder_engine.dart` start 入口查重与 `_sessions` 插入之间有多个 await；同进程
     第二次 start（双击「立即录制」/monitor tick 与手动并发）会在插入点覆盖第一会话，其
     FFmpeg manager 出表失控、claim 泄漏。
   - 未自动修改的原因：根治需引擎侧可重入 start 或 beginSession 回滚 API，改动面大且无运行时
     验证手段；触发窗口毫秒级，后果是一路失控录制（进程退出即停），待设计配套 API 后一并修。

12. **recorder `_addFromSearch` 等待分支直写任务行，绕过引擎/仓库守卫（跨窗口半缺口）**
   - 位置：`recorder_page.dart`（并行执行器已补 isPostProcessing 拒绝，堵住本窗口卡死）；跨窗口
     claim 在别处时此处 `copyWith(state: waiting, startedAt: now)` 仍会令对方 setProgress/
     setEnded 全部失配，磁盘 take 与行脱节。
   - 未自动修改的原因：需要仓库层带 postProcessing+claim 检查的 armWaiting API（属状态迁移
     一致性/业务规则），按规则只记录。

13. **recorder 卡片 select 因 RecordingTask 无 `==` 而失效（进度写重建全部可见卡片）**
   - 位置：`recorder_page.dart` `_TaskCard` 的 `select((state) => state.tasks.where(...))`。
   - 未自动修改的原因：给核心数据类补 `==`/`hashCode` 是全仓行为面变更；20 张卡片 × 每秒重建
     成本可控，属性能卫生，待实测确认卡顿后再做。

14. **room Escape 在聊天输入框聚焦时仍直接离开房间**
   - 位置：`room_page.dart` leave 不做 NotWhileEditingActivator 豁免（注释自述有意）。
   - 未自动修改的原因：上一轮「快捷键白名单」口径明确有意保留 Escape 的离开通道；改为
     Twitch/斗鱼式「Esc 失焦不退房」属交互决策（桌面端输入弹幕误触 Esc 会整页退出是真实
     体验伤害），待产品口径定夺。

15. **【已收口】room_switcher 卡片封面三停渐变遮罩为裸色**
   - 并行执行器按「裸色换令牌零视觉差才换」既定口径留案；本会话已实际收敛到
     `OnVideoColors.veil/clear/coverMark`（α 差各 2/255，不可感知），同一渐变的三种拼法归一，
     此案以收敛收口，留档说明口径分歧。

16. **multiview_wall 已分配格底 `0xFF0A0C10` 与 OnVideoColors.ground（纯黑）色值不一**
   - 与上文第 5 条 `_paneGlass` 同性质（微蓝黑疑为刻意调校），并入该案待实测统一。picker 直播点
     边框 `0xAA000000` 为「彩色点在任意底色上保持清晰」的物理色手法，按豁免口径不换语义色。

17. **iptv 搜索 `setQuery` 每击键全量重推导无防抖**
   - 位置：`iptv_controller.dart`。大频道表 + TV 盒子有每击键卡顿风险；防抖改变搜索响应感且
     `_slotsOf` 限量涉行为取舍，待实测决定。

18. **shield 面板滑杆逐 tick 写盘无防抖**
   - 位置：`danmaku_filter_settings.dart` `_write`。虽只写变更键，快速拖动仍是高频写盘；await 序
     交错理论上可让早调用晚完成覆盖终值（依赖存储层写序）。属数据一致性敏感区，只记录；
     vod 音量先例为 500ms 防抖+静置值，可对齐。

19. **【已补全】danmaku_filter 类文档 warning 码清单**
   - `recording_task.dart` 的 warning 文档本轮已补全（size-cap/disk-low/canceled/file-deleted），
     此条仅存档说明来源，非未决事项。

## 2026-12-05 轮次 B（第五循环）新增

1. **favorites `setTags`/`stripTag` 用镜像快照整条 `repository.add` 覆写（数据一致性）**
   - 位置：`apps/pure_live/lib/modules/live/favorites/data/follow_repository.dart`（`setTags` 约
     :197-203、`stripTag` 约 :206-223：写标签时以 `state.rooms` 镜像快照为底整条 add）。
   - 现象：镜像经 store watch 流（微任务级）送达；标签写入恰逢一次 `mergeAll` 已提交但镜像未送达的
     窗口时，旧 broadcast/title 整条覆盖刚合并的新数据，自愈于下次刷新。
   - 未自动修改的原因：修法需写前从 repository 现读 stored copy 再合 tagIds，属数据层写入语义变更
     （`stripTag` 的 contains 守卫只防取关复活，不防新鲜度）；无运行时验证手段，待人工决策。

2. **search `room:` 前缀直达未实现（对照参考应用惯例）**
   - 位置：`apps/pure_live/lib/modules/live/search/search_page.dart` `_submit`（只识别 `https?://`
     链接）；`DEVIATIONS.md` 此前亦无记录。
   - 现象：输入 `room:12345` 会当作普通关键词发给全平台，产出噪声结果；参考应用的 `room:` 前缀
     直达未移植。
   - 未自动修改的原因：补前缀分支属功能新增（直达语义、平台归属解析、错误文案一套），非「保持功能
     不变的 UI 克制优化」范围；若是有意裁剪请补充记录，否则在后续功能轮补齐。

## 2026-12-05 轮次 G（第四循环）复检新增

1. **music 歌曲行「不喜欢」视觉态不反映 LX 远端规则 dislike（轮次 A 修复的既定取舍留下的缺口）**
   - 位置：`apps/pure_live/lib/modules/music/widgets/music_widgets.dart:392`（歌曲行视觉态
     `ref.watch(musicDislikesProvider).contains(key)`，provider state 是 `Set<String>` 本地键）与
     `lib/modules/music/controller/library/music_dislikes.dart:45-48`（`contains()` 额外匹配
     `_matchesRemoteRule` 远端 `title@artist` 规则，但 notifier 方法 watch 无法依赖）。
   - 现象：仅经 LX 同步规则（非本地键）dislike 的歌曲，播放会被跳过（判定路径含远端规则），
     但歌曲行不显示已不喜欢态（视觉路径只看本地键）——判定与视觉两套口径。
   - 未自动修改的原因：轮次 A 引入 watch 是为修「dislikes 菜单 watch notifier 不重建」，注释明示
     取舍；根治需把远端规则并入 provider 响应式 state（改公开 `Set<String>` 契约，远端规则写入方
     是同步服务直写存储，触发重建的时机需一并设计），属数据层重构，待人工决策。

## 2026-12-05 轮次 G（第四循环）复核注记

- 「轮次 A（第四循环）#4 sync 失败文案硬编码中文」复核后**保留**：正确修法是错误类型枚举化 +
  面板层 Slang 映射，涉 music_sync/client/server 三文件错误流重构，无运行时验证手段，维持原判。
- 其余在案条目复核后维持原状（产品/数据一致性/视觉取舍类，无新增可安全补修项）。

## 2026-12-05 轮次 C（第四循环：multiview / room 播放器表面）

1. **悬浮小窗与多画面墙不互斥，同房间可双引擎并行**
   - 位置：`apps/pure_live/lib/modules/live/multiview/multiview_page.dart`（`_syncVisibility`→`setActive(true)`、
     `_openSlot` 尾部 `setActive(TickerMode)` 均不检查 `FloatingRoomPlayer.isShowing`）；
     房间页对照面：`lib/modules/live/room/page/room_page.dart` initState `FloatingRoomPlayer.hide()`。
   - 现象：从房间 A 开出悬浮窗后切到多画面墙并把 A 加上墙，格子引擎与浮窗引擎并行播放同一房间，
     audible 格未静音即双声。触发窗口窄（需同房间、跨 tab 操作）。
   - 未自动修改的原因：两条修法都是可见行为变更——进墙时收起浮窗（对齐房间页语义，但用户可能
     想让浮窗继续播）或命中格跳过开流/强制静音（墙行为复杂化，浮窗关闭后的解封时机待定）。
     属交互产品决策，待人工定夺。

2. **room 页面级快捷键在锁定态的白名单口径**
   - 位置：`apps/pure_live/lib/modules/live/room/page/room_page.dart` `shortcutAction`（本轮已改：
     锁定仅放行 leave/help，其余空实现）。
   - 现象：stats（只读浮层）与 screenshot（无副作用读帧）在锁定态也被一并禁用，比「锁只管
     音量/播放/画面调整」的字面契约更严。
   - 未自动修改的原因：白名单放宽是交互口径选择（成熟播放器锁定态一般全禁，仅留解锁路径），
     现行从严口径与空间面（locked 时只有锁钮/顶栏可交互）一致，维持现状待实测后定夺。

## 2026-12-05 轮次 B（第四循环：live 五子模块）

1. **follow_tags 标签列表无跨窗口镜像（与 follows 的 watch 镜像策略不对称）**
   - 位置：`apps/pure_live/lib/modules/live/favorites/data/follow_tags.dart:28-46`（`build` 一次性读
     `StoragePrefs.getString` 快照，未订阅存储变化）。
   - 现象：多窗口场景下，另一窗口新增的标签在本窗口不出现、删除的标签仍残留（点它因 `remove` 的
     `state.any` 检查静默 no-op；卡片标签名因 `?tagNames[id]` 静默缺失）。单窗口使用不受影响。
   - 未自动修改的原因：补存储监听（listenManual 过滤 `_tagsKey` 重建）或改走带 watch 的 JsonStore
     属数据层行为重构；多窗口为小众场景，无运行时验证手段。

## 2026-12-05 轮次 A（第四循环：music 控制器层深查）

1. **music_tag_writer 写盘安全与标签保真（数据一致性敏感区）**
   - 位置：`apps/pure_live/lib/modules/music/controller/library/music_tag_writer.dart:128,244`
     （`_writeMp3`/`_writeFlac` 整文件读出重组后 `writeAsBytes` 原地覆盖，无临时文件+rename、无备份）
     与 `:104-119,227-228`（重建 tag 整块替换：mp3 丢弃 TIT2/TPE1/TALB/USLT/APIC 之外的帧，flac Vorbis
     仅留四字段且改写 vendor——注释已声明 by design）。
   - 现象：写一半 crash/断电即音频文件损坏；编辑标签会丢 genre/track/TXXX 等既有帧。
   - 未自动修改的原因：临时文件+原子替换改变写盘路径行为，帧保留需解析/重组任意 ID3 帧，均属数据层
     重构且无运行时验证手段；另 Windows 文件被播放器占用时的写失败口径（上报 or 重试）待产品决策。
   - **✅ 原子性半边已于轮次 A（第十循环）修复销案**：新增 `_writeAtomically`（temp+rename，
     失败清 tmp 保原文件），`_writeMp3`/`_writeFlac` 两处写入改走该出口，原地覆盖不再存在
     （music_tag_writer.dart:141-149，G 轮复检在位）。帧保留半边维持原判（注释声明 by design
     的有损重建，涉任意 ID3 帧解析重构，留人工）。

2. **music_sync MD5 基线序列化与 lx-music 桌面端不一致**
   - 位置：`apps/pure_live/lib/modules/music/controller/sync/music_sync_data.dart:151`（`musicSyncMd5Of`
     用 Dart `jsonEncode`：键序=插入序、中文不转义；真实 lx-music 桌面端是 JS `JSON.stringify`）。
   - 现象：与本模块客户端互同步无碍；与真实 lx-music 桌面端对接时 md5 比对可能永不匹配，每次连接
     重复 merge（幂等收敛，无损坏，只多一次写）。
   - 未自动修改的原因：改序列化口径需对齐 JS 的键序/转义规则并回归三端，属协议兼容性决策。

3. **music_sync_server 网络健壮性两处**
   - 位置：`apps/pure_live/lib/modules/music/controller/sync/music_sync_server.dart:108-114`
     （pinger 单向发 `'ping'`、客户端不回 pong、服务端不校验 → 半开连接滞留 `_sockets`；
     `:720-723` `_broadcastListOverwrite` 逐个 `await socket.push`（call 超时 120s）→ 一个死连接
     阻塞整条远端写队列）；`:937-939`（`ref.listen(musicRecentProvider…)` 在服务器自身
     `_applyListData` 换 state 时也触发 → 向含发起者的全部客户端回声同一份数据，客户端重复写盘，
     幂等收敛）。
   - 未自动修改的原因：idle 超时时长、单 push 超时缩幅、回放排除发起者的会话标识均属网络行为
     调优，需双端联调实测后定参。

4. **sync 失败文案硬编码中文直达 UI（未走 Slang）**
   - 位置：`music_sync.dart:610`（`throw Exception('同步连接已断开')`，经 `state.message = error.toString()`
     直达面板）、client 侧「认证失败/不是 lx-music 同步服务/同步调用超时/未连接到同步服务」、
     server 侧「端口被占用或不可用」等约 7 处。
   - 未自动修改的原因：正确修法是把领域错误改为枚举/键再在面板层走 Slang（同 vod `downloadFailureText`
     先例），涉及 3 个文件的错误类型与面板映射重构，本轮未动。

5. **music_sync 行为口径三处 + 死链一条**
   - `music_sync.dart:85-94`（copyWith 的 `message:`/`note:` 传 null 即清除 → 无关 copyWith 顺手清提示；
     改显式清除哨兵是状态语义变更）、`:163`（存档 key 认证失败无 code 认证回退，服务器吊销设备后
     只能手动 forgetKey；改回退是凭证流变更）、`music_sync_codec.dart:69-73`（RSA-2048 keygen 在主
     isolate 同步执行，低端机首次 code 认证可卡 UI；`Isolate.run` 需实测收益）、
     `music_sync_client.dart:181`（`_messages` 广播流无订阅方，「已获得服务器授权」提示永不显示；
     接线或拆除都是可见行为变更）。

6. **music open API 无鉴权/配对令牌**
   - 位置：`apps/pure_live/lib/modules/music/controller/playback/music_open_api.dart`（`CORS: *`、
     无 token；LAN 模式下局域网任意设备可完全驱动播放器并读取播放数据）。
   - 未自动修改的原因：加配对机制是协议/业务规则变更（lx-music 参考实现有配对），涉及开关语义与
     兼容性，待产品决策。

## 2026-12-05 轮次 F（第三循环：layouts / settings / 公共组件）

1. **`danmaku.superChatIncludesMembership` 整条链路死置（无 UI 开关 + 零消费 + 配套移除方法是死代码）**
   - 位置：`apps/pure_live/lib/features/settings/danmaku/super_chat_settings.dart:11-34`（provider 可持久化、
     已进 `settings_refresh.dart:86` 的 kSettingsProviders、已进 `backup_settings.dart:241` 备份清单、
     l10n 键 `settings.superChatIncludesMembership`（「会员进醒目留言」）已备）、
     `lib/modules/live/room/chat/room_super_chats.dart:51-57`（`removeMembershipCards()` 全仓零调用，
     是等开关接线的死方法）。
   - 现象：设置无任何 UI 行渲染、无任何读取方；与 DEVIATIONS 已录的 `danmaku.chatPanelWidth`、
     bilimusic `downloadWriteLyric` 同类（设置承诺与行为不符）。
   - 未自动修改的原因：接线（danmaku 面板加开关行 + room_controller 按 off 调 removeMembershipCards）
     是可见行为变更；整体拆除则涉及已持久化存储键与备份 schema 行，与 chatPanelWidth 同口径待产品决策。

2. **设置域两处 build 路径上的同步磁盘 IO**
   - 位置：`apps/pure_live/lib/features/settings/pages/wallpaper_download_manager.dart:1182`（`_posterOf`
     每次 build 对可见行同步 `existsSync()`，传输中任务的进度 tick 高频 rebuild 时重复 stat）+
     `lib/features/settings/panes/background_panes.dart:1323-1329`（`_sizeOf` 每次 build 对导入文件
     `lengthSync()`，单文件量级更小）。
   - 现象：与已修复的 bilimusic「每 tick N 次同步 stat」同型，但规模限于可见行/单文件，卡顿风险有限。
   - 未自动修改的原因：修法需按路径指纹跨 build 缓存并处理失效时机（任务移除、外部改文件），属数据层
     行为重构，无运行时验证手段；照 bilimusic 先例留待实测确认卡顿程度后决定。
   - **✅ 已于轮次 F（第五循环）修复（605eff200），轮次 G（第六循环）复核销案**：`_sizeOf` 走
     `_sizeCache` 命中先行、未命中才 `lengthSync()`（background_panes.dart:1376-1379）；`_posterOf`
     走 `_stillOnDisk` 每路径一问、未命中不缓存（wallpaper_download_manager.dart:1193-1207）。
     G 轮 F 组复检代理确认两处记忆化均在位，原案关闭。

## 2026-12-04 轮次 E（第二循环：hongguo / bilimusic）

1. **红果失败任务重新下载会遗留旧 `.part` 且从零重下**
   - 位置：`apps/pure_live/lib/modules/hongguo/controller/hongguo_downloads.dart:481`（`download()` 对 failed 行重新入队时仍走 `hongguoFreeDownloadFile` 计算新文件名）+ `:1187-1195`（自由名循环跳过已存在的 `.part`）。
   - 现象：失败重下会落到 `X_2.mp4`，旧的 `X.mp4.part` 全仓无回收逻辑，磁盘只漏不收；已下载字节也不续传。
   - 未自动修改的原因：涉及下载重试语义（复用原文件名=续传 vs 换名重下）与文件清理策略，属数据/磁盘一致性口径，待人工决策。
   - **✅ 已于轮次 E（第九循环）修复销案**：failed 行重下改 `sameTarget` 判定——
     `existing.fileName == name` 时复用原 `filePath`（`.part` 原地续传已下字节），
     `hongguo_downloads.dart:494-497`；真不同名才取空闲名并先删旧 `.part`（对齐 huya
     sameTarget 先例）。孤儿与从零重下两向同时消除，与上文 2026-12-05 E 复核注记同案并闭。

2. **红果沉浸顶栏（`_topStrip`）在极窄窗口下按钮簇可横向溢出**
   - 位置：`apps/pure_live/lib/modules/hongguo/pages/hongguo_player_page.dart:3026-3103`。
   - 现象：按钮为纯图标固定方寸（`MediaBarButton`），完整六钮簇（截图/投屏/小窗/mini/锁/更多）+ 首尾 pill 约 390px；标题 Expanded 可缩至 0，宽度 < 约 390px 时 RenderFlex overflow 条纹。手机全屏（>360px）因 mini/投屏条件多数不满足而不触发；触发窗口集中在桌面把 windowFullscreen 窗口压到极窄。vod/huya 同族顶栏形态经两轮巡检同样保留。
   - 未自动修改的原因：修法（宽度预算裁按钮，如 pip chrome 的 `keep(extent)`）改变 chrome 可见行为，且触发窗口极窄；待实测确认后再改。

3. **bilimusic 下载列表每帧对 done 任务同步 stat**
   - 位置：`apps/pure_live/lib/modules/bilimusic/views/bilimusic_downloads_view.dart:132-135`（每次 build 对每个 done 任务 `downloadFilePresent`）。下载 tick 250ms，N 个完成任务 = 每 tick N 次同步磁盘 stat；大库可能卡帧。
   - 未自动修改的原因：需跨 build 缓存（按 done 集合变化重算）或接控制器 recheck 结果，属数据层重构，无运行时验证手段。
   - **✅ 已于轮次 G（第二循环）修复**：缺失表改按 done 集合指纹跨 build 缓存（`_missingFingerprint`/
     `_missingCache`，红果下载页 `_strandedFingerprint` 同款口径）；原只触发 rebuild 的「重新检查」
     按钮（`_recheck++`）同步接为缓存失效条件，按钮从此真实重查磁盘。行为取舍：done 集合不变期间
     外部删文件不再每 tick 被发现，需按「重新检查」或等队列变动——与红果既定口径一致。

4. **bilimusic 在线播放占用的 done 文件重下会在 Windows 上 rename 失败**
   - 位置：`apps/pure_live/lib/modules/bilimusic/controller/bilimusic_downloads.dart:424-427`（`_delete` 静默吞 FileSystemException → `scratch.rename(target.path)` 因目标存在抛错，任务报 failed 而字节已完整）。
   - 未自动修改的原因：触发路径是「正在离线播放同一首时重下」，涉及文件占用与重试口径，属业务规则待人工决策。

5. **bilimusic「下载时保存歌词文件」是死设置项（UI 承诺无实现）**
   - 位置：`apps/pure_live/lib/modules/bilimusic/pages/bilimusic_settings_pane.dart:214`（开关 `settings.downloadWriteLyric`）
     与 `apps/pure_live/lib/modules/bilimusic/controller/bilimusic_settings.dart`（持久化 `setDownloadWriteLyric`）；
     下载器 `bilimusic_downloads.dart` 全文无任何 `lyric/.lrc` 写入路径（grep 零命中）。
   - 现象：开关默认开启、可切换并持久化，但下载流程从不写歌词文件——设置承诺与行为不符（对照 music 模块
     `music_downloads.dart:124` 有真实消费，bilimusic 是独立下载管线，未接同款能力）。
   - 未自动修改的原因：两条路都超出 UI 微修——实现 .lrc 写入属新功能开发（需取词、编码、文件布局决策）；
     移除该行则删除一个用户可见设置项且遗留已持久化的存储键（备份 schema 口径）。属产品决策，待人工定夺。

## 2026-12-04 轮次 C（第二循环：multiview / recorder / room / iptv）

1. **multiview 墙格底色常量与 OnVideoColors.ground 并存且取值不同**
   - 位置：`apps/pure_live/lib/modules/live/multiview/multiview_wall.dart:510`
     （格底 `Color(0xFF0A0C10)`，带蓝调的近黑）与 `lib/shared/player/on_video_colors.dart:11`
     （`ground = Color(0xFF000000)`，注释明示同为“画面后的舞台底”）。
   - 现象：同类用途两套取值；改用语义常量会把墙格底从带蓝调换成纯黑，属可见像素变化。
   - 未自动修改的原因：与本文件「multiview 玻璃色」既有条目同一口径——色温差可能是刻意调校，
     离线无法验证观感，待构建实测后人工决定统一方向。

2. **聊天列宽偏好整条链路死置（provider + 存储键 + 备份行 + 文案键）**
   - 位置：`lib/features/settings/danmaku/chat_display_settings.dart:70-116`
     （`chatPanelWidthProvider`/`ChatPanelWidthController`/常量与存储键 `danmaku.chatPanelWidth`）、
     `lib/features/backup/document/backup_settings.dart:243`（备份清单仍显式携带该键）、
     `lib/l10n` 的 `settings.chatPanelWidth`（栏宽/Panel width，无 UI 消费）。
   - 现象：全仓零消费——`room_page_layouts.dart` 的 `_theaterChatWidth` 恒用固定 360，
     用户没有任何途径调列宽；备份导出/导入仍在搬运一个无人读取的值。
   - 未自动修改的原因：接线（让 `_theaterChatWidth` 读偏好或接 ChatSplitter）是可见布局行为
     变更；删除则涉及备份 schema（用户已导出的备份文件含该键）与迁移口径，两条路都该由
     产品决策，不属 UI 微修。
   - **✅ 已于轮次 F（第六循环）+ 轮次 G 收口**：F 轮第二执行器按「死链成对删」口径删除
     controller/provider/default-key 与备份孤儿键四点（7ddd92743）；G 轮复核确认代码链 lib+test
     零残留后，删除仅存的 l10n 孤儿键 `settings.chatPanelWidth`（zh/en 两枚）并重跑 slang——
     全仓（含生成物）零残留，原案关闭。已持久化的旧存储值成为无人读取的惰性数据，无害。

## 2026-12-04 轮次 F（layouts / settings / 公共组件）

1. **壁纸三处失败态形态不一**
   - 位置：`wallpaper_preview_page.dart:1750+` 手拼 `_FailureView`（重试键 `t.wallpaper.retry`）、
     `background_panes.dart:807` `DsEmptyState`+`t.common.retry`、`wallpaper_video_player.dart:396+`
     仅 icon+retry 无标题。
   - 未自动修改的原因：媒体舞台上的失败态刻意轻量化可辩护；统一到 DsEmptyState 会改变浮层观感，
     无运行时验证手段，方向（统一组件 vs 保留轻量）待人工决策。

2. **GitHub 镜像行删除无确认**
   - 位置：`features/settings/panes/github_mirror_pane.dart:114-126`
   - 现象：内置镜像删后可经「恢复内置」一键找回，自定义镜像重输 URL 即恢复，破坏面小；成熟工具
     对列表项删除通常不二次确认；但同范围「删除字体」有确认，口径可再斟酌。
   - 未自动修改的原因：属交互口径取舍（可逆性充分），从严加确认反而与行业惯例不一致。
   - **✅ 已于轮次 F（第七循环）收口**：行级删除补 `showAppConfirm` destructive 门
     （github_mirror_pane.dart:128，新键 `githubMirrorRemoveTitle`/`githubMirrorRemoveDesc`
     双语）——判词对账：同循环主修在 network_pane 密码清除补确认时自书「A destructive row
     asks first, like every other put-a-stored-value-away row」已自建该惯例且覆盖面更弱
     （密码亦可重输），按其自书惯例从严收口（a463243ab）。

3. **「清除已保存代理密码」无确认**
   - 位置：`features/settings/panes/network_pane.dart:183-190`
   - 现象：密码清空不可恢复，行本身已标 destructive 样式并带描述；主流浏览器/系统代理设置对该类
     单字段清除一般也不确认。
   - 未自动修改的原因：涉及凭证数据（数据一致性敏感区），按规则记录待人工决策。
   - **✅ 已于轮次 F（第七循环）收口**：密码清除行补 destructive `showAppConfirm`
     （network_pane.dart:213-224，其注释即上文自书惯例的出处），原案关闭（e63572b0e）。

## 2026-12-04 轮次 E（hongguo / bilimusic）

1. **红果设置「重置设备」无确认弹窗**
   - 位置：`apps/pure_live/lib/modules/hongguo/pages/hongguo_settings_pane.dart`（HongguoDevicePane）
   - 现象：单击即清除设备身份（`hongguo_device.dart` `reset()` 删存储键），下次使用自动重新注册。
   - 未自动修改的原因：与轮次 A music「吊销设备」同类——属设备/凭证生命周期操作而非数据丢失，
     可自动恢复；同轮已按基线给「解码器教训重置」（缓存类）补了确认，设备类保持与 music 一致的
     豁免口径，待人工决定是否统一加确认。
   - **✅ 已于轮次 E（第六循环）修复**：设备重置行已补 destructive `showAppConfirm`
     （hongguo_settings_pane.dart:247-259，对齐同窗格解码器重置先例），原案关闭。

2. **卡片悬浮阴影两种写法并存**
   - 位置：`hongguo_widgets.dart:317`、`vod_widgets.dart:391,727` 用字面量 `Color(0x28000000)`；
     `bilimusic_playlist_page.dart:121`、`music_detail_hero.dart:110`、`vod_season_page.dart:3427` 用
     `colors.overlay`。两派各 3 处、数值不同。
   - **✅ 注（轮次 D 第六循环核实）**：`vod_season_page.dart:3427` 已不在当前磁盘（该行现为
     `VodEpisode?` 字段声明），overlay 派余下两处不变，留案范围收窄为字面量派 3 处 + overlay 派
     2 处。
   - 未自动修改的原因：改语义色会随主题变值，无法离线验证观感；跨 vod/music/hongguo 三模块的统一
     方向（改值或上收 token）需人工决策。

3. **玻璃模式 tab 页滚动列表固定底边距（跨模块）**
   - 位置：shell（`app_shell.dart:593-599`）在玻璃模式给 tab 页注入 `padding.bottom = safeBottom +
     barOverlap`，但多数列表仍写死 `DsSpace.s24` 底边距。E 轮已修 hongguo/bilimusic 两模块全部
     列表；live（history 等）与 music 部分列表留待 F/G 轮统一扫尾。
   - **✅ 已于轮次 F 修复**：`feedGutter` 默认分支统一并接 MediaQuery bottom（card_grid.dart），
     history/popular/area_rooms 固定底行与 music 两列表单独补齐；本条关闭。

4. **红果下载页 build 期间同步扫盘**
   - 位置：`apps/pure_live/lib/modules/hongguo/pages/hongguo_downloads_page.dart:239-246`
   - 现象：`build` 中写入 `_strandedFingerprint/_strandedCache` 并同步调 `stranded()` 扫盘，
     属 build 副作用反模式，易引回归。
   - 原未自动修改的原因：数据层行为重构，非 UI 微修；无运行时验证手段。
   - **✅ 已于轮次 G（第三循环）复核关闭（维持现状）**：录条时引用的行号（239-242）即指纹门控
     代码本身——同步扫盘只在 done 集合/目录指纹变化时发生，running tick 不再触发 stat，实质
     缓解已在此前轮次落地；残余的「build 内写字段」与 G（第二循环）为 bilimusic 补修后接受关闭
     的模式完全同型（`bilimusic_downloads_view.dart:145-153` 同为 build 内指纹门控写缓存字段），
     按同款口径维持现状，不再单列待办。

## 2026-12-04 轮次 A（music）

1. **同步设置「忘记连接码 / 吊销设备」无确认弹窗**
   - 位置：`apps/pure_live/lib/modules/music/pages/music_settings_pane.dart`（musicSync 区，forgetKey 与 removeDevice 两处）
   - 现象：单击即断开配对/吊销凭证，之后需重新走连接流程。
   - 未自动修改的原因：属连接状态操作而非数据丢失，可随时重新配对恢复；加确认属交互偏好，
     且该区涉及同步服务的凭证生命周期（数据一致性敏感区），按规则记录待人工决策。

2. **播放条 `_BarProgress` 触控高度 20px（视觉 3px）**
   - 位置：`apps/pure_live/lib/modules/music/widgets/music_now_playing_bar.dart`（`_BarProgress`）
   - 现象：低于 desen_ui 44px 触控标准，但代码注释明示是刻意取舍（细线 seek 贴 bar 底缘，
     加高会侵入按钮行）；手机窄屏下它同时是唯一进度手势面。
   - 未自动修改的原因：源码注释表明为有意设计；若要改建议外扩透明手势区而非改变视觉高度，
     需实测手势不误触后再动。

## 2026-12-04 轮次 C（multiview / room）

1. **multiview 墙玻璃底色常量与 OnVideoColors.paneGlass 并存且取值不同**
   - 位置：`apps/pure_live/lib/modules/live/multiview/multiview_wall.dart:4-5`
     （`_paneGlass = Color(0xAA0C1018)`、`_paneGlassEdge = Color(0x28FFFFFF)`）
   - 现象：`OnVideoColors.paneGlass = Color(0x99000000)` 注释明示同为"multi-view pane 玻璃底"，
     本文件另起两个本地字面量，alpha 与色相都不一致；同类用途的配色应一处决定。
   - 未自动修改的原因：两值视觉差异（更蓝、更不透明）可能是刻意调校，无法离线验证改用
     语义常量后的实际观感；待构建实测后人工决定统一方向（改本地值或上收进 OnVideoColors）。

2. **room_bottom_panel.dart 为无引用死代码**
   - 位置：`apps/pure_live/lib/modules/live/room/page/room_bottom_panel.dart`（全库 grep 无 import）
   - 现象：组件完整（拖拽把手 + 底部面板，glass card 形态），但当前无任何页面接线；
     其把手 grip 未居中的潜伏缺陷已就地修复。
   - 未自动修改的原因：接线（哪个宿主该用它）或删除属产品/架构决策，不属 UI 微修范围。
   - **✅ 已于轮次 C（第七循环）收口**：全文件成对删档（lib + test，paged_card_list 先例），
     与下文「轮次 C（第五循环）并行执行器复查遗留 #3」同案一并关闭。

## 2026-12-05 轮次 D（第三循环：vod / huya）

1. **vod 剧集浮层面板全量构建全部行，数百话剧集打开即卡**
   - 位置：`apps/pure_live/lib/modules/vod/pages/vod_season_page.dart:3001-3011`（配合 2980-3016）。
   - 现象：剧集浮层把 `_seasonDetail?.episodes` 每一话都建成 `PlayerPanelOption` 交给
     `PlayerOverlayPanel`（Column + SingleChildScrollView，不溢出但同步构建全部行）；
     500+ 话的 B 站长剧打开面板产生可感 jank。同页 `_EpisodesSection` 架上已按 20 个/组分页
     （`kVodEpisodeGroup`）。
   - 未自动修改的原因：全量构建是 `Scrollable.ensureVisible(_currentEpisodeKey)`（:916-926）
     定位当前集的前提，改懒加载/分组定位会改变面板行为，属布局架构取舍，无运行时验证手段，
     待实测确认卡顿程度后人工决定是否复用架上的分组方案。
   - **✅ 已于轮次 D（第六循环）以行为零变化的方式修复**：选集面板子树按其自身输入（episodes
     列表、当前集、locale）缓存（`_episodesCatalogue`/`_episodesPanelCache`，didChangeDependencies
     失效）；行仍全量急建，`ensureVisible` 语义不变，消除的是播放 tick 期间每帧重建全部行的
     重复成本（打开时的一次性构建保留）。

## 2026-12-05 轮次 D（第四循环：vod / huya）

1. **VodSeekBar 与共享 `_SeekKeyboard` 双重 Semantics/Focus 外壳**
   - 位置：`apps/pure_live/lib/modules/vod/widgets/vod_player_chrome.dart:278-299` 配合
     `lib/shared/widgets/player_seek_layer.dart:288-376`。
   - 现象：四个 vod 调用点经 `PlayerSeekLayer.replay` 时，`_SeekKeyboard` 在 VodSeekBar 自带的
     `Semantics+Focus+onKeyEvent+焦点环` 外再包一层同款外壳；外层 `excludeSemantics: true` 使
     VodSeekBar 更丰富的语义（已播/总长 value、increased/decreasedValue）到不了读屏器，页面传入
     的 `semanticLabel` 成死参数；键盘处理与焦点环绘制各两份。行为可用（内层节点拿焦点、事件内层
     handled），属冗余而非故障。已就地统一焦点环圆角为 `DsRadii.pill`，消除两壳视觉分叉。
   - 未自动修改的原因：根治需给 VodSeekBar 加「宿主已供外壳」开关或改 `_SeekKeyboard` 对
     seekBar 不再包壳，涉共享组件契约变更，无运行时验证手段，待实测键盘 seek 与读屏后人工决定。

2. **vod 收藏控制器不订阅 store watch，跨窗口不同步**
   - 位置：`apps/pure_live/lib/modules/vod/controller/vod_library.dart:119-130`
     （`VodFavouritesController.build()`）。
   - 现象：同文件 `VodHistoryController`/`VodSeasonProgressController` 均订阅
     `StoragePrefs.watch()`（含防抖重读与 tombstone 屏蔽），收藏只在 build 同步读一次；桌面多窗口
     下另一窗口的收藏增删在本窗口永不反映，需重启。
   - 未自动修改的原因：多窗口收藏同步语义属产品决策——收藏是用户策展状态，watch 重读会与
     本窗口乐观更新在途写竞争（需先补 tombstone/合并语义才能安全接入）；待人工决定是否对齐
     history 的订阅模型。
   - **✅ 已于轮次 D（第十循环）修复销案**：照同文件 history/season 模式补
     `StoragePrefs.watch()` 订阅（单键 contains 门 + 800ms debounce 重读 + onDispose 取消，
     vod_library.dart:126-139，G 轮复检在位）；备份恢复写回 vod.favourites 后已建 provider
     不再持旧快照，toggle/removeMany 不再整表覆写冲掉恢复内容。

## 2026-12-05 轮次 E（第四循环：hongguo / bilimusic）

1. **music/bilimusic 视图错误态 description 直出原始异常串**
   - 位置：`bilimusic_charts_view.dart:115`、`bilimusic_discover_view.dart`（picks/search 两处）、
     `bilimusic_radio_view.dart:164`、`bilimusic_songlists_view.dart`（索引/远端详情两处），
     music 模块各视图同款写法。
   - 现象：空态/失败态结构良好（本地化 `loadFailed` 标题 + retry 在位），但 description 直出
     `_error!` 的 toString（`HttpException: HTTP 403` 类英文开发串），与 hongguo/vod 已收口的
     `hongguoFailureText`/`vodFailureText` 句化器口径不一致。
   - 未自动修改的原因：跨模块统一口径决策——单独改 bilimusic 会与 music 不一致，改 music 超出
     本轮范围；需一次全局决策（视图错误串统一走句化器 + 原始串留日志）后一起改。
   - 轮次 G（第五循环）复核注记：已核实 music/bilimusic 的错误链路在 controller 侧即已
     `toString()` String 化（视图持有的 `state.error`/`_error` 均为 String），`networkFailureText`
     的类型化分发对其恒走 `'$error'` 兜底——直接包一层是空操作。真句化需新增字符串模式匹配器
     （`downloadFailureText` 同型：HTTP 状态码/SocketException/TimeoutException 等形态 → 本地化句）
     并接 12 处视图，属新公共组件的口径设计，维持留案待人工决策。

2. **bilimusic 搜索 tab 切走即销毁，切回丢搜索结果并重触发深链搜索**
   - 位置：`bilimusic_page.dart:150-155`（`AnimatedSwitcher + KeyedSubtree(ValueKey(_view))`）。
   - 现象：切走搜索 tab 再切回，`BiliMusicDiscoverView` 重建，搜索结果丢失；深链 `initialSearch`
     每次回来重发一次搜索。
   - 未自动修改的原因：全 app 各模块主页（music/live/iptv 等）均为 `switch (_view)` 直接重建
     同构口径，keepalive/状态提升属跨模块行为决策；music 模块同款，待产品口径统一后一起定。

3. **hongguo 账户页 _LibraryTile 云端货架为空时回退显示本机计数**
   - 位置：`hongguo_page.dart:1906-1917`。
   - 现象：`count: favorites.items.isEmpty ? library.favorites.length : favorites.items.length` ——
     已登录但云端读取失败/为空时，把本机数字标在「收藏/历史」名下。tile 点击打开的恰是本机
     货架视图（数字与目的地自洽），但账户语境下来源可能误导。
   - 未自动修改的原因：行为口径取舍待实测确认（tile 语义是「入口计数」还是「云端状态」），
     无运行时验证手段。
   - **✅ 已于轮次 E（第六循环）修复**：三个账户货架状态增 `read` 位（读已应答一次）并接
     `_generation` 代次令牌（迟到应答不回写），磁贴计数改为 `!read && items.isEmpty` 才回退
     本机数——「尚未问过」回退、「云端已答空/失败」如实说零，数字不再冒充云端状态；账户页
     tab 首看触发改 `!read` 门（已答空集不再每次切回重拉）、三个刷新行补 loading 禁用，同轮
     落地（45792b932）。仍未做运行时视觉验证，数字语义以代码口径为准。

## 2026-12-05 轮次 A（第五循环：music 简繁表词组层残留）

1. **chinese_s2t 单字表与上游全表对齐未完成，面/只等多音字仍系统性转错**
   - 位置：`apps/pure_live/lib/modules/music/controller/sources/chinese_s2t.dart`
     （`kChineseSimplifiedTraditional` + 本轮新增 `kChineseS2TWordOverrides` 词组层）。
   - 现象：本轮已修钟→鐘移植错位、呼/畲/凌/噼/嚯/坂/嵴/碹/鉅 九条错映射并加 15 词组校正
     （頭發→頭髮/幹淨→乾淨/皇後→皇后等）；但上游 `simplify-chinese` 表还含 面→麵、只→隻 等条目，
     本表刻意未加——无词组语料支撑时裸加会把 表面/只是 等更高频的「面/只」本义转错（歌词语境两义并存），
     净收益为负。
   - 未自动修改的原因：根治需对照上游全表补齐缺失键 + 建立成规模的词组表（词组优先于单字），
     属转换语料决策；建议引入上游词组数据或换用成熟 opencc 级方案时一并处理。

## 2026-12-05 轮次 C（第五循环：multiview / recorder / room / iptv）

1. **multiview 墙写并发丢失更新已加串行队列，墙文档外仍有进程级写者未串行化**
   - 位置：`multiview_controller.dart`（本轮 `_save` 已改为进程内串行队列，先写者不再被后写者
     整体覆写；多窗口场景由 store 的 watch 流与各自窗口队列承担，跨窗口仍可能交错）。
   - 未自动修改的原因：跨窗口串行化需仓库层文件锁语义（跨进程），属存储层设计决策；单窗口内
     已修复，跨窗口竞争窗口极小，待实测后再议。

2. **recorder 引擎同任务并发 start 竞态（POSIX 下 claim 按进程持有）**
   - 位置：`recorder_engine.dart` start 入口查重与 `_sessions` 插入之间有多个 await；同进程
     第二次 start（双击「立即录制」/monitor tick 与手动并发）会在插入点覆盖第一会话，其
     FFmpeg manager 出表失控、claim 泄漏。
   - 未自动修改的原因：根治需引擎侧可重入 start 或 beginSession 回滚 API（被拦会话已把行置
     running，回收牵动状态机三处守卫），改动面大且无运行时验证手段；触发窗口毫秒级，后果是
     一路失控录制（进程退出即停），待设计配套 API 后一并修。

3. **recorder `_addFromSearch` 等待分支直写任务行，绕过引擎/仓库守卫（跨窗口半缺口）**
   - 位置：`recorder_page.dart`（本轮已补 isPostProcessing 拒绝，堵住本窗口卡死）；跨窗口
     claim 在别处时此处 `copyWith(state: waiting, startedAt: now)` 仍会令对方 setProgress/
     setEnded 全部失配，磁盘 take 与行脱节。
   - 未自动修改的原因：需要仓库层带 postProcessing+claim 检查的 armWaiting API（属状态迁移
     一致性/业务规则），按规则只记录。

4. **recorder 卡片 select 因 RecordingTask 无 `==` 而失效（进度写重建全部可见卡片）**
   - 位置：`recorder_page.dart` `_TaskCard` 的 `select((state) => state.tasks.where(...))`。
   - 未自动修改的原因：给核心数据类补 `==`/`hashCode` 是全仓行为面变更；select 投影 record 需
     列全卡片关心的十几个字段。20 张卡片 × 10 秒一次的重建成本可控，属性能卫生，待实测确认
     卡顿后再做。

5. **room Escape 在聊天输入框聚焦时仍直接离开房间**
   - 位置：`room_page.dart:805`（leave 不做 NotWhileEditingActivator 豁免，注释自述有意）。
   - 未自动修改的原因：上一轮「快捷键白名单」口径明确有意保留 Escape 的离开通道；改为
     Twitch/斗鱼式「Esc 失焦不退房」属交互决策（桌面端输入弹幕误触 Esc 会整页退出是真实
     体验伤害），待产品口径定夺。

6. **room_switcher 卡片封面三停渐变遮罩为裸色**（`room_switcher.dart:700`
   `[0x28000000, 0x00000000, 0x8A000000]`）：OnVideoColors.shade 工厂是单边缘语义，无法
   零视觉差表达「上下双边缘夹中间透明」形状；按「裸色换令牌零视觉差才换」既定口径留案。

7. **multiview_wall 已分配格底 `0xFF0A0C10` 与 OnVideoColors.ground（纯黑）色值不一**：
   与已记录的 `_paneGlass` 视觉调校案同性质（微蓝黑疑为刻意调校），并入该案待实测统一。
   picker 直播点边框 `0xAA000000` 为「彩色点在任意底色上保持清晰」的物理色手法，按豁免
   口径不换语义色。

8. **iptv 搜索 `setQuery` 每击键全量重推导无防抖**（`iptv_controller.dart`）：大频道表 +
   TV 盒子有每击键卡顿风险；防抖改变搜索响应感且 `_slotsOf` 限量涉行为取舍，待实测决定。

9. **shield 面板滑杆逐 tick 写盘无防抖**（`danmaku_filter_settings.dart` `_write`）：虽只写
   变更键，快速拖动仍是高频写盘；await 序交错理论上可让早调用晚完成覆盖终值（依赖存储层
   写序）。属数据一致性敏感区，只记录；vod 音量先例为 500ms 防抖+静置值，可对齐。

10. **danmaku_filter 类文档只列四种 warning 码之外的出码点**（size-cap/disk-low/canceled/
    file-deleted）：本轮已补全注释（`recording_task.dart`），此条仅存档说明来源。

## 2026-12-05 轮次 C（第五循环）并行执行器复查遗留（room 模块代理报告三项，因文件当时被另一执行器占用未改）

1. **【已于轮次 G（第五循环）收口】`RoomController._startPlayback` 的 `playback.play()` 异常经 unawaited 缝隙零观测逃逸**
   - 位置：`room_controller.dart`（`play()` 交接、`selectLine`、`retry` 同族三处）。
   - 处置：按 ingest 先例补 `try/on Object` + appLog（`room.player` 类别，含 site/room/quality/committed 字段）；
     plan 未被更新者接管（isCurrent / planEpoch 未动）时按既有口径落地——已提交画面走
     `roomHintProvider.show` 提示、无画面走 `state.error`，`_startPlayback` 另做 `_reportOpenTiming(failed: true)`；
     `retry` 只补日志（房间本就处于失败态，引擎流式失败由 onError 自己说话，状态改写会盖掉旧判词）。
     内核竞态弃开异常（'Staged engine was abandoned mid-open.'）不再直达 zone。

2. **【已于轮次 G（第五循环）收口】`_paidShown` 上限淘汰按插入序而非最近使用，长会话仍可能重复卡片**
   - 位置：同文件 RoomDanmakuPipeline 侧。
   - 处置：命中即 `remove(key)..add(key)` 刷位后再做 500 上限淘汰——平台持续轮询的活跃卡片 id
     不再被挤出后以 seen==false 再画一条重复行。

3. **`RoomBottomPanel` 整文件（408 行）为死生产代码，且文档自称是窄房间竖排面板的现行实现**
   - 位置：`apps/pure_live/lib/modules/live/room/page/room_bottom_panel.dart`；唯一构造调用在 `test/live/room_bottom_panel_test.dart`。
   - 现象：现行竖屏沉浸布局（room_page_layouts.dart）自带 strip/composer 覆盖层，不走该类；其文档承诺的 onPortraitFullscreen 句柄行也不存在。属删文件+删测试或重新接线的取舍，非本轮 UI 修正可单方决定。
   - 未自动修改的原因：删除涉及测试与产品意图确认（是未来功能的半成品还是遗留），留人工/后续轮次裁决。
   - **✅ 已于轮次 C（第七循环）收口**：裁决落为删除——全文件与唯一引用它的单测成对删档
     （上文「轮次 C（第二循环）#2」同案一并关闭）。

## 2026-12-05 轮次 D（第五循环：vod / huya）新增

1. **vod 季进度 `remove` 与在飞 checkpoint 写入无串行队列，迟到的 upsert 可复活刚删的记录（数据一致性，低置信）**
   - 位置：`vod_library.dart` `VodSeasonProgressController`：注释（约 :600）声称「still in flight 的 checkpoint 不会把系列放回来」，但墓碑检查只在每次 `save` 开始时做；`remove`（约 :683）与 `save` 的落盘（`StoragePrefs.setString`）之间没有队列。
   - 现象：一个已在飞的 setString 若在 remove 的删除之后落盘，会把刚删的季进度记录复活。窗口几毫秒、需 Drift 对并发写按特定顺序落盘才触发。对比同文件 `VodHistoryController` 的 remove 走 `_enqueue` 与 save 串行（删除必胜），季进度没有等价保障。
   - 未自动修改的原因：给该控制器补 `_enqueue` 串行属存储写序设计变更，涉数据一致性敏感区，按本轮边界只记录。

2. **huya 排行榜 open 的 pending seek 无超时兜底（不确定，取决于内核 seek 必答保证）**
   - 位置：`huya_video_playback.dart` `open`（resume）与 `selectQuality` 设 `_pending` 后仅依赖 `_changed` 容差 ack；同文件 `seek()`/`_recoverSeek` 有 `_seekDeadline` 10s 兜底。
   - 现象：若引擎对初始 seek/换档 seek 不回 ack，`_pending` 永不清、进度保存（`record()` 的 `_pending != null` 门）本会话停摆。
   - 未自动修改的原因：是否可达取决于 media_core 内核对 open 后首次 seek 的必答保证，属跨模块契约核实；盲目加 deadline 可能与引擎慢首帧正常路径冲突，留待内核口径确认。

## 2026-12-05 轮次 D（第六循环：vod / huya）新增

1. **vod `clearFinished` 的侧车等待与摘行之间有一次 rename→注册竞速窗口（数据一致性，低置信）**
   - 位置：`apps/pure_live/lib/modules/vod/controller/vod_downloads.dart`（`clearFinished` 约 :670-689
     与 `_saveDanmaku` 注册 :983-990、`_writeDanmaku` 的 `_isCurrent` 门 :992-1004）。
   - 现象：clear 只等待扫描时刻已在 `_sidecarWrites` 的写；`await Future.wait` 窗口内恰有任务完成
     rename 并注册新弹幕写时，`_generations.remove`/`removeWhere` 仍摘行，其 `_writeDanmaku` 在
     `_isCurrent` 门处静默中止——该行的弹幕侧车不落盘（行是用户刚删的，媒体文件保留）。
   - 未自动修改的原因：再补一轮 gather-await 只收窄不闭合 TOCTOU；「等写完再摘行」改的是删除
     路径时序语义。触发窗口毫秒级、损失仅被删行的弹幕文件，属存储敏感区取舍，留人工裁决。

## 2026-12-05 轮次 D（第八循环：vod / huya）新增

1. **vod 下载分组批量动词逐行 `await _persist()`（写放大，数据持久化敏感区）**
   - 位置：`apps/pure_live/lib/modules/vod/pages/vod_downloads_page.dart` `_VodArchiveHead._apply` 配合 `controller/vod_downloads.dart` `pause`/`resume`（每行 `await _persist()`，页面注释自认「the ids go one after another」）。
   - 现象：对 N 个分 P 批量暂停/继续 = N 次串行全队 JSON 落盘 + N 次队列发布，大批量下菜单点击有可感知卡顿；功能正确（每行动词自带 phase 守卫）。
   - 未自动修改的原因：`_readTasks` 对队文件零容错（见本文件早前在案条目），任何改写持久化时序/合并写帧的方案都动下载存储语义，属数据一致性敏感区，按本轮边界留人工裁决（批量接口 `pauseMany/resumeMany` 收尾一次 persist + 一次 pump 为建议形状）。

## 2026-12-06 轮次 A（第十一循环：music）新增

1. **标签写入只重建 5 种帧，未编辑的 year/trackNumber/流派及其余 ID3/Vorbis 帧被整批销毁（用户音频文件数据一致性）**
   - 位置：`apps/pure_live/lib/modules/music/controller/library/music_tag_writer.dart` mp3 路径（约 :92-96，整体丢弃旧 ID3v2 tag 后仅重建 TIT2/TPE1/TALB/USLT/APIC）与 FLAC 路径 `_vorbisComment`（约 :268-283，仅重建 TITLE/ARTIST/ALBUM/LYRICS，vendor 改写为 `pure_live`）。
   - 现象：改一个歌名，文件里原有的年份、流派、音轨号、备注等其余帧永久丢失；而引擎侧 `AudioTagReader`/`AudioTag`（media_core_audio local/audio_tag.dart）本就建模并读得出 `trackNumber`/`year`，且本应用确实消费（music_songlists_view :463-465 写入本地曲目 metadata）——编辑一次标题后重新扫描，这两项元数据在文件与应用里同时消失。类文档（:27-32）自书「an edit of one line never wipes the rest — the current tags are read back and merged」，合并范围与承诺不符。
   - 未自动修改的原因：向用户音频文件写入的帧保留范围是数据一致性敏感区的产品决策——「把 reader 已建模的 trackNumber/year 纳入 merge」是最小缓解（模型字段现成），「保全全部未知帧」（ID3v2.3/2.4 全帧透写、FLAC 任意 Vorbis 字段）是更大的工程决策。留人工裁决合并范围后实施。
2. **`.lxmc` 导入覆盖既有歌单时，备份缺失 `locationUpdateTime` 会保留本地旧时间戳（LAN sync 合并方向敏感）**
   - 位置：`apps/pure_live/lib/modules/music/controller/library/music_playlists.dart` 约 :713-714 `result[index].copyWith(tracks: tracks, locationUpdateTime: locatedAt)`；`copyWith` 的 null 语义（:133 `locationUpdateTime ?? this.locationUpdateTime`）使 `locatedAt == null` 时保留本地旧值。
   - 现象：旧备份导入覆盖新列表后，LAN sync 按 `locationUpdateTime` 判新旧的合并会把本地旧排序当作更新，覆盖远端较新的排序。
   - 未自动修改的原因：「备份缺字段 = 保留本地」还是「缺字段 = 置零/取 now」是同步业务规则的选择，动它影响所有旧备份的合并行为，属业务规则变更敏感区，留人工裁决。

## 2026-12-06 轮次 C（第十三循环：live room/recorder/multiview + iptv）新增

1. **录制库 `remove`/`setEnabled` 在 repository 未开时静默无操作，解除自动录制路径仍无条件弹成功 toast（数据一致性诚实性，低概率毫秒窗）**
   - 位置：`apps/pure_live/lib/modules/live/recorder/data/recording_repository.dart`（`remove`/`setEnabled` 在 `repository == null` 时静默 return）配合 `apps/pure_live/lib/modules/live/room/chat/room_record_tab.dart` 解除分支 await 后无条件弹 `t.room.autoRecordRemoved`。
   - 现象：task 行能出现在 state 即证明 store 曾开；仅 store 失效重开失败与 tap 之间的毫秒窗会谎报成功。同族 `add`（十二轮）已改为抛 `StateError`，理由正是「静默无操作会谎报成功」——本路径是同一理由的另一半。
   - 未自动修改的原因：改写动词的失败语义（静默→抛出）动数据层契约，属数据一致性敏感区；调用方 toggleRoomAutoRecord 的 try/catch 虽已在位，仍留人工裁决（对齐 add() 抛 StateError 即一行收口）。
2. **共享 `openDownloadedPath` 内 `OpenFile.open` 无 try/on Object（平台抛面需实测，修复点在 F 轮公共组件射程）**
   - 位置：`apps/pure_live/lib/features/settings/pages/wallpaper_download_manager.dart`（约 :1359）。失败 toast 只盖 `result.type != done`；平台通道抛出（未实现平台的 MissingPluginException 等）会逃逸。
   - 现象：三处调用点（room_record_tab take 卡/actions 面板、backup_actions、media_preview）均为 fire-and-forget，抛出即落 zone 零反馈。B 轮已为 launchUrl 补同款网；OpenFile.open 是否实际抛出取决于平台实现，未实测不能断言。
   - 未自动修改的原因：修复点在本轮范围外的共享文件，且需先实测平台抛面；建议 F 轮公共组件巡检时一处包网三点同受益。
   - **✅ 已于轮次 F（第十三循环）收口**：`openDownloadedPath` 内 `OpenFile.open` 包 try/on Object，
     通道抛出与非 done 答复同落既有失败 toast（一处包网三点同受益，launchUrl 同款先例）。
3. **轮次 C 同窗观察（不改，留案备查）**：①multiview_picker 封面直播点描边 `Color(0xAA000000)`（约 :950）——本循环 `_paneGlass` 统一案已落地 wall+toolbar 迁移，此点为视觉近似值差异（最近令牌 scrim 0xB3000000），留原案待实测统一；②floating_room_player `_close` 对 root navigator 栈顶的假设在特定导航路径（房间页被 go() 替换后开悬浮窗）下不成立，需实机导航路径验证；③recorder_page 预约确认弹窗存活期关掉轮询、arm 落地后仍按弹窗前快照重开轮询（微竞态，后果轻）；④iptv_import_preview_pane 失败面板原始诊断串直出（旁有复制详情按钮，有意为之的诊断位）。
   - **✅ ①已于轮次 C（第十五循环）修复销案**：multiview_picker.dart:963 描边改 `OnVideoColors.edge`
     （wall over-video 徽章同 token 唯一脱队者归队，全仓 `0xAA000000` 零命中）；②③④维持留案。

## 2026-12-06 轮次 C（第十三循环）第二执行器新增（只记录）

1. **iptv `attachPlaylistGuide` 自动附指南对同名已存指南无条件 `replace: true`（跨窗口竞态下静默接管他窗指南）**
   - 位置：`apps/pure_live/lib/modules/iptv/controllers/iptv_epg_controller.dart:257`（`commitPreview(preview, name: t.iptv.guideNameOf(name: playlist.name), replace: true)`，force 路径 :248 门只看「已有指南且非 force」）；importer 侧 `_storeGuide(force: true)` 静默接管同名已存指南（iptv_importer.dart:645-647）。
   - 现象：手动导入流程刚补了重名预询+commit 防御弹回（同循环已修），但这条自动路径的提交发生在多个指南地址逐一下载之后（死镜像可达数十秒）——此间另一窗口/并发面若植入同名指南，会被连同数据静默清掉。
   - 未自动修改的原因：修法（attach 提交前重查 `library.guideSources` 仍空/派生名无碰撞，不满足即放弃 attach 返回 null）改变 attach 的完成语义（「试了但没附上」与「附上了」在 Done 页的呈现不同），且触发需跨面时序，属数据一致性裁决；置信度低-中，留实测后定。
2. **recorder monitor `stopAtWindowEnd` 对克隆窗口（clone）正在录的 take 静默失效（跨窗口停止协议缺失）**
   - 位置：`apps/pure_live/lib/modules/live/recorder/engine/recording_monitor.dart:342-343`（`if (!engine.isRecording(task.id)) continue;`——monitor 全进程仅主窗口一份，`engine.isRecording` 只查本窗口 `_sessions`）。
   - 现象：clone 窗口经 claim 协议手动开出的 take（recording_claim.dart:7-9 注释自证跨窗口同录是被支持场景），到窗口末端后主窗口 monitor 因引擎表查不到而跳过，clone 自己又没有 monitor，行上 `stopAtWindowEnd: true` 的承诺无人执行，录制悄悄越过窗口末端。
   - 未自动修改的原因：修法（store/claim 侧 stop-request 标记，monitor 写、持 claim 的引擎在 progress tick 读并执行）是跨窗口写协议扩展，与「claim 探测全闭口」同族敏感区，按规只记录。
3. **recorder `deleteTake` 返回 bool 把「拒绝（录制中/合并中/claim 被占）」与「删除失败」混为一谈**
   - 位置：`apps/pure_live/lib/modules/live/recorder/data/recording_library.dart:173-206`（四个不同失败原因全部 `return false`）；批量侧 recorder_library_pane.dart `if (!await ...) continue;` 静默跳过。
   - 现象：批量删除后用户无从知道哪些没删、为什么没删（占用/失败/跳过三态并成一态）；文件管理器惯例是分栏逐项汇报。
   - 未自动修改的原因：返回判词枚举（recording/busy/failed）是 API 契约变更，波及批量汇总 UI 与两处单删调用，属接口/文案联动改造，留人工定档。
4. **recorder 跨窗口库列表陈旧：树扫描没有跨窗口触发源（文件夹层删除/移动不写任何行）**
   - 位置：`apps/pure_live/lib/modules/live/recorder/data/recording_library.dart:147-159`（build 只 watch `recordingSettledSignalProvider` 行级写入与 `appPathsProvider`）。
   - 现象：窗口 A 在库里删 take（只删文件夹）后，窗口 B 的 keepAlive 库不重扫，继续展示幽灵行直到某次无关行变更或手动刷新——与 repo/settings 已修的「旧快照跨窗口」同类，但发生在文件夹层。
   - 未自动修改的原因：修法（删除/移动时顺带写 store 侧 library-touched 戳，或根目录挂轻量 watcher）与 #2 同属跨窗口信号协议，统一留案。
5. **iptv guide 面板把 EPG 加载失败显示成「节目单为空」，面板内无重试入口**
   - 位置：`apps/pure_live/lib/modules/iptv/views/iptv_guide_panel.dart:124-155`（只读 `library?.schedule(...)`，从不 watch `iptvEpgProvider` 的 `error` 字段）。
   - 现象：EPG 源同步失败/首次拉取失败时，观众看到的是数据事实句「暂无节目单」——故障被说成数据，恢复入口在来源管理→同步两层之外；对照 TiviMate 对 EPG 载入失败显式报错并提供刷新。
   - 未自动修改的原因：面板层是否兜底失败态属产品口径（错误面加在 docked 侧栏与 modal 两个宿主，且「同步中」与「失败」的呈现档位需要实测定夺）；留产品裁决后一并落。
6. **recorder `chatEntries` 计数语义是「已入队」而非「已落盘」（休眠 API，当前无消费者）**
   - 位置：`apps/pure_live/lib/modules/live/recorder/engine/recording_chat_writer.dart:87-88`（`count => _entries.length`，注释却宣称 written）与 recorder_engine.dart:335（"How many chat lines the take has written"）。
   - 现象：flush 失败只按第 1 次/每第 10 次记日志，close 的最终 flush 若抛出条目丢失但计数不减；全仓 grep 确认无页面消费此 API，一旦被卡片采用即成「谎报」。
   - 未自动修改的原因：改暴露 `_flushed` 是 API 语义修正，但无现消费者、无现行危害，留该 API 接入 UI 时一并修正（避免为休眠代码单独开批）。

## 2026-12-06 轮次 D（第十三循环：vod / huya）新增

1. **共享 `detail_hero.dart` 大图 `Image` 无 errorBuilder（封面 URL 失效破图，修复点在共享层）**
   - 位置：`apps/pure_live/lib/shared/widgets/detail_hero.dart:55`（`Image(image: coverImage!, fit: BoxFit.cover)` 无 errorBuilder）。
   - 现象：vod_video_page / vod_season_page 等消费方传入的封面 URL 签名过期或 404 时，大图位抛 FlutterError、背景板空白。模块侧同图（chrome 预览泡）本轮已补同款兜底。
   - 未自动修改的原因：文件在 lib/shared 层，属 F 轮公共组件射程；由共享件内补 `errorBuilder` 返回透明/占位一处修复全部消费方（`DsAvatar` 内置兜底为同族先例）。
   - **✅ 已于轮次 F（第十三循环）收口**：`errorBuilder` 返回 `SizedBox.expand()` 干净退出——该层下
     面已画 `ColoredBox(colors.surface)` 底色、上面有 canvas scrim，破图面不再铺满头部（A 轮 music
     hero 同款口径）。

2. **`archive_player_page.dart` 非 compact 顶条 `PlayerCapsuleHead` 未包弹性（长标题窄带溢出，同病孪生）**
   - 位置：`apps/pure_live/lib/modules/live/archive/pages/archive_player_page.dart:1887`。
   - 现象：与本轮 huya_video_player_page:2061 同型——胶囊自体 ConstrainedBox 420 非 flex 子件，条带宽落 420–cluster 窄带且标题够长时 RenderFlex overflow；本轮已修 huya 侧（Expanded+Align，season 页守卫形）。
   - 未自动修改的原因：文件属 live 模块 C 轮射程，留 C 轮照同款守卫形修。
   - **✅ 已于轮次 G（第十三循环）收口**：非 immersive 顶条 Row 改 `Expanded+Align(centerStart)`
     包 `PlayerCapsuleHead` 并去 `Spacer`（huya_video_player_page:2068 守卫形逐字同款），胶囊在
     窄带先折叠标题，cluster pill 不再被挤出条带。

3. **共享 `inline_filter_bar.dart` 清除钮 DsTooltip 同串缺 `excludeFromSemantics`（读屏双读孪生）**
   - 位置：`apps/pure_live/lib/shared/widgets/inline_filter_bar.dart:74-79`。
   - 现象：与本轮 vod/huya 侧 20 处同型的仓级欠账最后一处共享件实例（全仓 DsTooltip+semanticLabel 同串模式约 151 处、已带标志 62+本轮 20 处）。
   - 未自动修改的原因：文件在 lib/shared 层，属 F 轮公共组件射程；room_card_menu:52 先例一处一行。
   - **✅ 已于轮次 F（第十三循环）收口**：同轮并把 F 射程（layouts/settings/shared）全部同串双读
     实例批量补齐 `excludeFromSemantics: true`（含 chrome_icon_button/layout_toggle 等组件级一处
     收口；复合串 message 与子语义源异串者豁免维持）。modules 侧残余（music ~40 处十三循环 A 轮
     未做同串 tooltip 扫、live/iptv 零星）留各自轮次按同口径收口。

4. **vod+huya 下载设置 setter 族 `catchError((_) => false)` 双吞无日志（十二处低价值偏好静默丢失，观察项）**
   - 位置：`apps/pure_live/lib/modules/vod/controller/vod_downloads.dart`（:246/:286/:317/:354/:388 五处）与 `vod_playback_settings.dart:267-353`（七 setter+reset）；huya 侧同族。
   - 现象：设置项写盘失败只回 false 无日志，用户丢失的只是一个开关偏好；本轮已为更高价值的下载队列 `_persist` 补 appLog（vod+huya 孪生同修）。
   - 未自动修改的原因：逐处补日志是 12+ 个一行的噪音批，价值低；若仓级统一「偏好写盘失败至少出声」口径，建议照 recording_settings._write 的单点 `_write` 形状重构后一处补网，留人工裁决。
