# AI_INSPECTION_LOG.md — UI 巡检轮次记录

> 每 20 分钟一轮、按 A–G 队列循环：A music · B live(popular/favorites/history/areas/search) ·
> C live(multiview/recorder/room)+iptv · D vod+huya · E hongguo+bilimusic ·
> F layouts/settings/公共组件 · G 复检收口。只保留最近有效记录。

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
