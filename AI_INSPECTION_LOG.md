# AI_INSPECTION_LOG.md — UI 巡检轮次记录

> 每 20 分钟一轮、按 A–G 队列循环：A music · B live(popular/favorites/history/areas/search) ·
> C live(multiview/recorder/room)+iptv · D vod+huya · E hongguo+bilimusic ·
> F layouts/settings/公共组件 · G 复检收口。只保留最近有效记录：第二循环自 2026-12-04
> 轮次 A 起，其记录全文在案；第一循环各轮已压缩为文末摘要表（明细见各自 commit 与 DEVIATIONS.md）。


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

