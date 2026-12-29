import 'package:pure_live/features/settings/surface/settings_sections.dart' show SettingsSection;
import 'package:pure_live/l10n/translations.dart';

/// One searchable row of the settings surface: the section it lives in, its
/// own words, and the words a viewer might type for it. The catalogue is
/// the search's memory of rows — the panes themselves stay widgets, so a
/// row that exists here is a row the viewer can be taken to.
typedef SettingsSearchHit = ({
  SettingsSection section,
  String title,
  String keywords,
  String lowerTitle,
  String lowerKeywords,
});

SettingsSearchHit _hit(SettingsSection section, String title, String keywords) => (
  section: section,
  title: title,
  keywords: keywords,
  // The lowered forms are the match's own currency; lowering once at
  // build spares every keystroke two lowerings per row.
  lowerTitle: title.toLowerCase(),
  lowerKeywords: keywords.toLowerCase(),
);

/// Every row the settings search knows, in section order.
///
/// This is a curated index rather than a reflection of the widgets: a row
/// is added when its control is added, and its keywords carry the words
/// the label itself does not (English names, synonyms, the thing being
/// configured). The search result opens the row's section; the exact-row
/// jump waits for the panes to expose row keys.
Translations? _catalogBuiltFor;
List<SettingsSearchHit>? _catalogCache;

List<SettingsSearchHit> settingsSearchCatalog(Translations t) {
  // One catalogue per Translations instance: a keystroke asks for it
  // again, a locale switch hands a different instance and rebuilds. The
  // fields start empty — a `late` read here would throw before the first
  // catalogue could ever be built.
  final cached = _catalogCache;
  if (cached != null && identical(_catalogBuiltFor, t)) return cached;
  final s = t.settings;
  final catalog = [
    _hit(
      SettingsSection.fontApp,
      s.fontManagerTitle,
      'font family typeface misans free google domestic overseas 字体 字族 免费 谷歌 字体管理',
    ),
    _hit(SettingsSection.fontDanmaku, s.danmakuFont, 'danmaku font typeface family 弹幕 字体 字族 字体管理'),
    // Browsing and window.
    _hit(SettingsSection.browsing, s.crossSpacing, 'column gap spacing grid 列间距 间距 网格 卡片'),
    _hit(SettingsSection.browsing, s.mainSpacing, 'row gap spacing grid 行间距 间距 网格 卡片'),
    _hit(SettingsSection.browsing, s.browseColumns, 'cards per row columns count screen 每行 卡片数 列数 一屏 个数'),
    _hit(
      SettingsSection.browsing,
      s.roomCardVisibleContent,
      'show hide elements switches card list appearance 显示 隐藏 组件 内容 卡片 列表 排版',
    ),
    _hit(SettingsSection.browsing, s.roomCardShowTitle, 'title name heading 标题 名称 卡片'),
    _hit(SettingsSection.browsing, s.roomCardShowCoverTitle, 'area category section overlay 分区 分类 类型 卡片'),
    _hit(SettingsSection.browsing, s.roomCardShowStatus, 'status live offline state 直播 开播 状态 卡片'),
    _hit(SettingsSection.browsing, s.roomCardShowAvatar, 'avatar anchor avatar image 头像 主播 卡片'),
    _hit(SettingsSection.browsing, s.roomCardShowAnchor, 'anchor name streamer 主播 名称 卡片'),
    _hit(SettingsSection.browsing, s.roomCardShowPlatform, 'platform mark badge logo 平台 显示 徽章 角标 卡片'),
    _hit(SettingsSection.browsing, s.roomCardShowAudience, 'heat popularity audience viewers 热度 人气 观众 人数 卡片'),
    _hit(SettingsSection.audience, s.audienceMetric, 'audience viewers metric 观众 在线 热度 累计 人数 口径'),
    _hit(SettingsSection.audience, s.audienceRealOnline, 'real online concurrent viewers prefer 真实在线 同时在线 人数 优先 并发'),
    _hit(
      SettingsSection.audience,
      s.audiencePlatformsGroup,
      'audience platforms switches room list realtime 观众 平台 开关 房间列表 实时消息',
    ),
    _hit(SettingsSection.audience, s.audienceHeatOnlyGroup, 'heat total views platform 热度 累计观看 平台 人数'),
    _hit(SettingsSection.window, s.windowSize, 'window size resolution 1920 1080 窗口 尺寸 分辨率 宽度 高度'),
    _hit(SettingsSection.window, s.roomWindow, 'room window separate multi window 直播 独立 窗口 多窗口'),
    _hit(
      SettingsSection.window,
      s.refreshRateMode,
      'refresh rate hz monitor display high refresh power saving 刷新率 高刷 显示器 节能',
    ),
    _hit(
      SettingsSection.window,
      s.refreshRateMatchVideo,
      'match video frame rate fps hz playback smooth 匹配 视频 帧率 刷新率 播放 流畅',
    ),
    _hit(SettingsSection.startup, s.closeAction, 'close window quit minimise tray 关闭 退出 最小化'),
    _hit(SettingsSection.startup, s.noExitConfirm, 'exit confirm ask close dialog dont ask 不再询问 退出 确认 关闭 对话框'),
    _hit(SettingsSection.about, s.autoCheckUpdate, 'auto update check release new version 自动检查 更新 新版本'),
    _hit(SettingsSection.startup, s.startup, 'start at login launch startup 开机 启动 登录 自启动'),
    _hit(SettingsSection.startup, s.splashAnimation, 'splash startup animation 启动 动画 闪屏'),
    _hit(SettingsSection.startup, s.autoShutdown, 'shutdown timer quit 定时 关机 退出 倒计时'),
    // Appearance.
    _hit(SettingsSection.theme, s.personalizationChooseTheme, 'theme dark light system mode 主题 深色 浅色 跟随系统 模式'),
    _hit(
      SettingsSection.theme,
      s.followBackgroundTone,
      'background brightness tone follow wallpaper theme 背景 明暗 跟随 壁纸 主题',
    ),
    _hit(SettingsSection.theme, s.themeSeed, 'accent seed color custom hex picker palette 主题色 取色 配色 自定义 色盘 十六进制'),
    _hit(
      SettingsSection.theme,
      s.dynamicColor,
      'dynamic color monet material you wallpaper system accent 动态取色 壁纸 系统取色 莫奈',
    ),
    // One row, because the search's results never repeat a destination: the
    // words that named the old second copy (the menu, popover and toolbar
    // glass) travel in this row's keywords.
    _hit(
      SettingsSection.background,
      s.backgroundGlass,
      'glass frosted blur capsule bottom bar transparency liquid glass menu popover panel dialog toast toolbar tooltip '
      'bottom nav selection card list room fill 界面玻璃 液体玻璃 毛玻璃 玻璃 悬浮 底栏 透明 模糊 界面 浮层 面板 填充 卡片 列表 房间 '
      '菜单 弹出层 对话框 提示 工具栏 气泡 文本选择',
    ),
    _hit(SettingsSection.theme, s.corners, 'corner radius round 圆角 直角 胶囊'),
    _hit(SettingsSection.theme, s.contrast, 'contrast border 对比度 边界'),
    _hit(SettingsSection.theme, s.selectionStyle, 'selection highlight 选中 高亮'),
    _hit(SettingsSection.theme, s.autoClash, 'clash danger success 撞色 避让 状态色'),
    _hit(SettingsSection.theme, s.font, 'font typeface manager bundled preview 字体 字型 管理器 预览 内置'),
    _hit(SettingsSection.theme, s.textScale, 'text size scale factor typography accessibility zoom 文本 字号 缩放 大小 倍率'),
    _hit(SettingsSection.theme, s.language, 'language locale 语言 中文 english'),
    _hit(SettingsSection.theme, s.density, 'density compact touch 密度 紧凑 触控'),
    // Background.
    _hit(
      SettingsSection.backgroundImages,
      s.backgroundImagesTitle,
      'wallpaper library image official wallhaven bing deepin 图库 壁纸 在线图片',
    ),
    _hit(
      SettingsSection.backgroundRandom,
      s.navRandomWallpaper,
      'random wallpaper api wuming uapi 360 bing alcy sexy picsum 随机图 图源 必应 360 栗次元 无铭',
    ),
    _hit(SettingsSection.backgroundVideos, s.backgroundVideosTitle, 'video wallpaper itab live 动态壁纸 在线视频'),
    _hit(SettingsSection.backgroundColors, s.backgroundSolid, 'solid color fill palette 纯色 颜色 调色板'),
    _hit(SettingsSection.backgroundColors, s.backgroundGradient, 'gradient 渐变 背景'),
    _hit(SettingsSection.backgroundDevice, s.backgroundImageAddress, 'image url upload local file 图片 地址 上传 本机'),
    _hit(SettingsSection.backgroundDevice, s.backgroundVideoAddress, 'video url upload local file 视频 地址 上传 本机'),
    _hit(
      SettingsSection.backgroundDownloads,
      s.downloadManagerTitle,
      'download manager wallpaper downloads queue pause resume clear 下载 管理 壁纸 队列 暂停 继续 清空',
    ),
    _hit(SettingsSection.background, s.backgroundFit, 'fit fill cover 填充 裁切'),
    _hit(
      SettingsSection.background,
      s.backgroundScrimMode,
      'scrim mode auto custom off contrast readability 蒙层 模式 自动 自定义 关闭 对比度 清晰',
    ),
    _hit(SettingsSection.background, s.backgroundMask, 'mask scrim dim wash 蒙层 遮罩 压暗'),
    _hit(SettingsSection.background, s.backgroundOverlayBlur, 'blur frost background 背景 模糊 磨砂'),
    _hit(SettingsSection.background, s.backgroundClear, 'remove background 清除 背景'),
    // Navigation.
    _hit(SettingsSection.nav, s.navNavigation, 'navigation sidebar drawer bottom bar 导航 侧栏 抽屉 底栏'),
    _hit(SettingsSection.navHomeMenu, s.navHomeMenuTitle, 'home menu show hide order edit draft 首页 菜单 显示 隐藏 排序 编辑顺序'),
    _hit(SettingsSection.navHomeMenu, t.navigation.favorites, 'favorites home menu show hide 关注 首页 菜单 显示 隐藏'),
    _hit(SettingsSection.navHomeMenu, t.navigation.hot, 'popular hot home menu show hide 热门 首页 菜单 显示 隐藏'),
    _hit(SettingsSection.navHomeMenu, t.navigation.zones, 'areas zones home menu show hide 分区 首页 菜单 显示 隐藏'),
    _hit(SettingsSection.navHomeMenu, t.navigation.record, 'record recording home menu show hide 录制 录制中心 首页 菜单 显示 隐藏'),
    _hit(SettingsSection.navToolOrder, s.toolsOrder, 'tool order sidebar 工具 排序 侧栏 编辑顺序'),
    // Refresh.
    _hit(SettingsSection.refresh, s.followsAutoRefresh, 'auto refresh follows 自动刷新 关注'),
    _hit(SettingsSection.refresh, s.autoRoomSwitch, 'auto switch room unwatchable follow next live 自动换房 不可看 下一个 关注 换到'),
    _hit(SettingsSection.refresh, s.liveAlert, 'live alert notification followed room go live 开播 提醒 通知 关注'),
    _hit(SettingsSection.refresh, s.liveAlertTags, 'live alert tags filter follow 开播 提醒 标签 过滤'),
    _hit(SettingsSection.refresh, s.refreshInterval, 'interval 刷新 间隔'),
    _hit(SettingsSection.refresh, s.refreshOnResume, 'resume refresh 返回应用 刷新'),
    _hit(SettingsSection.refresh, s.maxConcurrentRefresh, 'concurrency parallel queue 并发 刷新 队列'),
    _hit(SettingsSection.refresh, s.refreshThumbnails, 'thumbnail cover image cache 封面 图片 缓存 刷新'),
    _hit(SettingsSection.refresh, s.thumbnailRefreshInterval, 'thumbnail interval 封面 间隔'),
    // Network.
    _hit(SettingsSection.network, s.proxy, 'proxy http 代理 网络'),
    _hit(SettingsSection.network, s.proxyHost, 'proxy host 主机 代理'),
    _hit(SettingsSection.network, s.proxyPort, 'proxy port 端口 代理'),
    _hit(SettingsSection.network, s.proxyUsername, 'proxy username account 代理 用户名 认证 账号 密码'),
    _hit(SettingsSection.network, s.proxyPassword, 'proxy password secret credential keychain 代理 密码 凭据 认证 钥匙串'),
    _hit(SettingsSection.network, s.proxySystemRecheck, 'system proxy detect recheck vpn 系统代理 检测 重新 代理客户端'),
    _hit(SettingsSection.network, s.proxyModeSystem, 'follow system proxy automatic 跟随 系统 代理 自动'),
    _hit(SettingsSection.network, s.githubMirrorTitle, 'github mirror acceleration proxy download speed 镜像 加速 代理 下载'),
    _hit(SettingsSection.network, s.githubMirrorMode, 'download route mirror direct custom domain 下载方式 直连 镜像 自定义'),
    _hit(SettingsSection.network, s.githubMirrorList, 'mirror list remote refresh add delete 镜像 列表 远程 更新 添加 删除'),
    // Video.
    _hit(SettingsSection.quality, s.preferredQuality, 'quality resolution 画质 清晰度 分辨率'),
    _hit(SettingsSection.quality, s.preferredQualityCellular, 'cellular mobile data quality 蜂窝 移动网络 流量 画质 清晰度'),
    _hit(SettingsSection.quality, s.defaultMuted, 'mute audio 静音 声音'),
    _hit(SettingsSection.quality, s.defaultVolume, 'volume audio mobile desktop 音量 声音 手机 桌面 默认'),
    _hit(SettingsSection.quality, s.globalMute, 'mute all global audio silence 全局静音 所有 声音'),
    _hit(SettingsSection.quality, s.backgroundPlay, 'background audio keep playing 后台 播放 声音'),
    _hit(SettingsSection.quality, s.pauseOnPipClose, 'pause pip picture in picture close background 画中画 小窗 关闭 暂停 后台'),
    _hit(SettingsSection.quality, s.asmrSleepMode, 'asmr sleep audio only 睡眠 音频模式'),
    // The playback page's rows the catalogue had skipped.
    _hit(SettingsSection.quality, s.volumeWheelStep, 'volume wheel step percent scroll 滚轮 音量 步长 滚动'),
    _hit(SettingsSection.quality, s.backgroundPauseDanmaku, 'background pause danmaku keep 后台 弹幕 暂停 停留'),
    _hit(SettingsSection.quality, s.backgroundAudioOnly, 'background audio only screen off 后台 仅音频 熄屏'),
    // The TV menu row lives on the window page: the hit names that page, not
    // the playback alias it once sat under.
    _hit(SettingsSection.window, s.tvMenuExpanded, 'tv menu expanded sidebar 电视 菜单 展开 侧栏'),
    _hit(SettingsSection.quality, s.asmrSleepTimer, 'asmr sleep timer duration 睡眠 时长 分钟'),
    _hit(
      SettingsSection.picture,
      s.fit,
      'fit aspect ratio crop letterbox stretch scale 画面比例 铺法 黑边 居中裁剪 填充 拉伸 适应高度 适应宽度 等比缩小',
    ),
    _hit(SettingsSection.floatingWindow, s.autoPip, 'picture in picture pip background 画中画 小窗 后台'),
    _hit(SettingsSection.floatingWindow, s.floatPlay, 'floating mini window leave room 悬浮窗 小窗 返回'),
    _hit(SettingsSection.floatingWindow, s.floatWindowSize, 'floating window size small medium large 悬浮窗 小窗 大小 小 中 大'),
    _hit(SettingsSection.floatingWindow, s.windowsPipAlwaysOnTop, 'windows pip topmost always on top 小窗 置顶 画中画'),
    _hit(SettingsSection.floatingWindow, s.rememberPipPosition, 'remember pip position 小窗 位置 记忆'),
    _hit(SettingsSection.floatingWindow, s.videoFloatWindow, 'video pages small window chip 视频页 小窗 角标'),
    _hit(SettingsSection.floatingWindow, s.windowsPipBaseSize, 'windows pip base size 小窗 尺寸 基准'),
    _hit(SettingsSection.floatingWindow, s.windowsPipMinWidth, 'windows pip minimum width min 小窗 最小 宽度'),
    _hit(SettingsSection.floatingWindow, s.windowsPipMinHeight, 'windows pip minimum height min 小窗 最小 高度'),
    _hit(
      SettingsSection.floatingWindow,
      s.windowsPipFreeAspect,
      'windows pip aspect ratio lock free shape 小窗 比例 宽高比 自由 锁定',
    ),
    _hit(SettingsSection.floatingWindow, s.windowsPipResetPosition, 'reset pip position size geometry 小窗 重置 位置 大小 清除'),
    _hit(SettingsSection.picture, s.keepScreenOn, 'keep screen awake wakelock 屏幕常亮 不熄屏'),
    _hit(SettingsSection.picture, s.fullscreenDefault, 'auto fullscreen enter live room play 自动 全屏 进入 直播 播放'),
    _hit(SettingsSection.picture, s.controlsAutoHide, 'controls auto hide timeout toolbar overlay 控制条 自动 隐藏 超时 秒'),
    _hit(
      SettingsSection.picture,
      s.portraitSwipeSwitch,
      'portrait fullscreen swipe up down change switch room gesture 竖屏 全屏 上滑 下滑 换 直播间 手势',
    ),
    // Danmaku: the shield's master switch, then its rows.
    _hit(SettingsSection.shield, t.shield.enabled, 'shield block danmaku filter keyword similarity 屏蔽 弹幕 过滤 关键词 相似'),
    _hit(SettingsSection.shield, t.shield.keywordsTitle, 'keyword block 屏蔽 关键词'),
    _hit(SettingsSection.shield, t.shield.usersTitle, 'user block 屏蔽 用户'),
    _hit(SettingsSection.shield, t.shield.similarityTitle, 'similar duplicate fuzzy danmaku filter 相似 弹幕 过滤 重复'),
    _hit(SettingsSection.shield, t.shield.similarityThreshold, 'similarity threshold percent 相似度 阈值 百分比'),
    _hit(SettingsSection.shield, t.shield.similarityCacheDuration, 'cache duration seconds window 缓存 时间 秒'),
    _hit(SettingsSection.shield, t.shield.similarityMaxCacheSize, 'cache size memory 缓存 数量 内存 上限'),
    _hit(SettingsSection.shield, t.shield.repeatTitle, 'repeat identical collapse duplicate burst 重复 相同 合并 弹幕'),
    _hit(SettingsSection.shield, t.shield.repeatEnabled, 'collapse identical repeated danmaku 合并 相同 重复 弹幕'),
    _hit(SettingsSection.shield, t.shield.repeatWindow, 'repeat window seconds duration 合并 时间 秒 窗口'),
    _hit(
      SettingsSection.backgroundGuide,
      t.settings.navBackgroundGuide,
      'background battery autostart lock 后台 电池 自启动 引导 加锁 后台播放',
    ),
    _hit(SettingsSection.shield, t.shield.contentTitle, 'content block emote long bot 内容 屏蔽 表情 超长 机器人'),
    _hit(SettingsSection.shield, t.shield.blockEmoteOnly, 'emoticon only emoji block 纯表情 表情 屏蔽 弹幕'),
    _hit(SettingsSection.shield, t.shield.blockLong, 'long danmaku length threshold block 超长 字数 屏蔽 弹幕'),
    _hit(SettingsSection.shield, t.shield.blockLongLength, 'length characters threshold 长度 字数 阈值'),
    _hit(SettingsSection.shield, t.shield.douyuSuspected, 'douyu bot suspected automated 斗鱼 机器人 疑似 过滤'),
    _hit(SettingsSection.shield, t.shield.coloredOnly, 'colour colored gray grey danmaku 彩色 灰色 弹幕 只显示'),
    _hit(SettingsSection.shield, t.shield.minUserLevel, 'user level floor minimum 等级 下限 用户 级'),
    _hit(SettingsSection.shield, t.shield.minFansLevel, 'fans badge level floor minimum 粉丝 等级 下限 粉丝牌'),
    // The danmaku group's own landing row, above its pane's rows.
    _hit(SettingsSection.danmaku, s.navDanmaku, 'danmaku settings 弹幕 设置 显示'),
    _hit(
      SettingsSection.danmakuDisplay,
      s.styleTapInteraction,
      'tap click interaction actions copy block 点按 点击 弹幕 操作 复制 屏蔽',
    ),
    _hit(SettingsSection.danmakuDisplay, s.styleLongPressInteraction, 'long press interaction actions 长按 弹幕 操作 复制 屏蔽'),
    _hit(SettingsSection.danmakuDisplay, s.holdDanmakuOnPress, 'hold freeze press danmaku 按住 冻结 弹幕'),
    _hit(SettingsSection.danmakuDisplay, s.danmakuChatGiftLines, 'gift lines chat show 礼物 行 聊天 列 显示'),
    _hit(
      SettingsSection.danmakuDisplay,
      s.danmakuChatGiftsAboveTier,
      'valuable gifts only tier cheap free combo 值钱 贵 礼物 只看 聊天 列',
    ),
    _hit(SettingsSection.danmakuDisplay, s.danmakuFont, 'danmaku font typeface family flying 弹幕 字体 字族 飞行'),
    _hit(SettingsSection.danmakuDisplay, s.styleFontSize, 'font size type size 字体大小 字号 弹幕'),
    _hit(SettingsSection.danmakuDisplay, s.styleFontWeight, 'font weight thickness bold thin 字重 粗细 字体 加粗 弹幕'),
    _hit(SettingsSection.danmakuDisplay, s.styleLetterSpacing, 'letter spacing tracking gap tight loose 文字间距 字距 间距 弹幕'),
    _hit(SettingsSection.danmakuDisplay, s.styleSpeed, 'speed px/s range 速度 弹幕 范围'),
    _hit(SettingsSection.danmakuDisplay, s.styleNoEmoji, 'pure text emoji hide 纯文字 表情 隐藏 弹幕 emoji'),
    _hit(
      SettingsSection.danmakuDisplay,
      s.styleArea,
      'area screen top height ratio percent occupied 显示区域 画面顶部 占用 高度 比例 弹幕',
    ),
    _hit(SettingsSection.danmakuDisplay, s.styleTopMargin, 'top margin inset pixels free space 顶部 留白 边距 弹幕'),
    _hit(
      SettingsSection.danmakuDisplay,
      s.styleBottomMargin,
      'bottom margin inset pixels free space subtitle 底部 留白 边距 字幕 弹幕',
    ),
    _hit(SettingsSection.danmakuDisplay, s.styleOpacity, 'opacity 透明 弹幕'),
    _hit(SettingsSection.danmakuDisplay, s.styleStroke, 'stroke outline bright light contrast 描边 浅色 清晰 弹幕'),
    _hit(SettingsSection.danmakuDisplay, s.styleStrokeWidth, 'stroke width outline border thickness px 描边 宽度 粗细 弹幕'),
    _hit(
      SettingsSection.danmakuDisplay,
      s.styleFpsFollow,
      'frame rate fps refresh display follow auto smooth 帧率 刷新率 跟随 自动 流畅 弹幕',
    ),
    _hit(SettingsSection.danmakuDisplay, s.styleFps, 'frame rate fps manual limit 帧率 手动 上限 弹幕'),
    _hit(
      SettingsSection.danmakuDisplay,
      s.styleMaxVisible,
      'max visible count on screen same time limit density 同屏 最大 数量 条数 上限 弹幕',
    ),
    _hit(SettingsSection.danmakuDisplay, s.styleMassMode, 'mass realtime density 海量 密度 实时 弹幕'),
    _hit(SettingsSection.danmakuDisplay, s.styleItalic, 'italic slanted style text 斜体 倾斜 弹幕'),
    _hit(SettingsSection.danmakuDisplay, s.styleTextColor, 'text color fill ink colour 文字 颜色 填充 弹幕'),
    _hit(SettingsSection.danmakuDisplay, s.styleStrokeColor, 'stroke outline color colour 描边 颜色 弹幕'),
    _hit(SettingsSection.danmakuDisplay, s.styleShadow, 'shadow drop shadow text 阴影 投影 弹幕'),
    _hit(SettingsSection.danmakuDisplay, s.styleShadowColor, 'shadow color colour 阴影 颜色 弹幕'),
    _hit(SettingsSection.danmakuDisplay, s.styleShadowBlur, 'shadow blur radius soft 阴影 模糊 半径 弹幕'),
    _hit(SettingsSection.danmakuDisplay, s.styleShadowOffsetX, 'shadow offset x horizontal 阴影 水平 偏移 弹幕'),
    _hit(SettingsSection.danmakuDisplay, s.styleShadowOffsetY, 'shadow offset y vertical 阴影 垂直 偏移 弹幕'),
    _hit(SettingsSection.danmakuDisplay, s.styleTrackHeight, 'lane track height row line 轨道 高度 行高 弹幕'),
    _hit(SettingsSection.danmakuDisplay, s.styleEmojiSize, 'emoji size picture edge 表情 大小 图片 弹幕'),
    _hit(SettingsSection.danmakuDisplay, s.styleOverlapGap, 'gap clearance overlap safe distance 间距 重叠 安全 距离 弹幕'),
    _hit(SettingsSection.danmakuDisplay, s.styleSafeArea, 'safe area notch inset edge 安全区 刘海 边距 弹幕'),
    _hit(SettingsSection.danmakuDisplay, s.styleMaxPending, 'pending queue limit waiting 队列 上限 等待 弹幕'),
    _hit(SettingsSection.danmakuDisplay, s.styleMaxPendingAge, 'pending age wait timeout stale 队列 等待 超时 弹幕'),
    _hit(SettingsSection.danmakuDisplay, s.styleEmitInterval, 'emit interval dispatch tick throttle 发送 间隔 节流 弹幕'),
    _hit(SettingsSection.danmakuDisplay, s.styleRasterize, 'rasterize bitmap gpu cache render 光栅化 位图 缓存 渲染 弹幕'),
    _hit(SettingsSection.danmakuDisplay, s.styleBarragePool, 'pool recycle object 对象池 复用 弹幕'),
    _hit(SettingsSection.danmakuDisplay, s.stylePictureCache, 'picture image cache 图片 缓存 弹幕'),
    _hit(SettingsSection.danmakuDisplay, s.styleTextCache, 'text paragraph cache 文字 排版 缓存 弹幕'),
    _hit(SettingsSection.danmakuDisplay, s.styleRasterCache, 'raster cache memory budget mb 光栅 缓存 显存 上限 弹幕'),
    _hit(
      SettingsSection.danmakuDisplay,
      s.pipDanmakuScaleAuto,
      'pip compact picture-in-picture small window danmaku scale auto 小窗 画中画 弹幕 比例 自动',
    ),
    _hit(SettingsSection.danmakuDisplay, s.pipDanmakuScale, 'pip compact danmaku scale factor 小窗 画中画 弹幕 比例 缩放'),
    _hit(SettingsSection.danmakuDisplay, s.styleReset, 'reset default 恢复默认 弹幕'),
    _hit(SettingsSection.danmakuDisplay, s.miniDanmakuVisible, 'pip danmaku 小窗 弹幕 画中画'),
    // Kernel.
    _hit(SettingsSection.kernel, s.engineTitle, 'player kernel engine mpv ijk better_player exo 播放内核 引擎 切换播放器'),
    _hit(SettingsSection.kernel, s.hardwareDecoding, 'hardware decoder hwdec gpu 硬件解码'),
    _hit(
      SettingsSection.kernel,
      s.playerPresets,
      'preset standard balanced compat rtx vsr low end latency network stable smooth 预设 标准 均衡 兼容 低配 流畅 弱网 稳定 低延迟 画质',
    ),
    _hit(
      SettingsSection.kernel,
      s.playerOneClick,
      'one click recommended setup restore standard balanced reset 一键 推荐 配置 恢复 标准 均衡 预设',
    ),
    _hit(
      SettingsSection.kernel,
      s.playerCompatFix,
      'glitch green screen compatibility mediacodec android fix 花屏 绿屏 兼容 安卓 修复 硬解',
    ),
    _hit(
      SettingsSection.kernel,
      s.hardwareDecoder,
      'hwdec decoder auto auto-safe auto-unsafe auto-copy d3d11va nvdec videotoolbox vaapi vdpau mediacodec 硬件 解码器 硬解 软解 软件 hw 解码 自定义输出',
    ),
    _hit(SettingsSection.kernelAdvanced, s.customOutput, 'vo ao hwdec decoder custom output 自定义 驱动 硬件加速 输出 解码器'),
    _hit(
      SettingsSection.kernelAdvanced,
      s.videoOutput,
      'vo video output gpu gpu-next libmpv direct3d mediacodec 视频输出 驱动 输出驱动',
    ),
    _hit(
      SettingsSection.kernelAdvanced,
      s.audioOutput,
      'ao audio output wasapi audiotrack aaudio opensles audiounit alsa pipewire 音频输出 驱动 输出驱动',
    ),
    _hit(SettingsSection.kernelAdvanced, s.videoSync, 'video sync 视频同步 音画 display-resample adrop vdrop desync 丢帧 重采样'),
    _hit(SettingsSection.kernelAdvanced, s.interpolation, 'interpolation 插帧 运动插帧 display-resample 重采样'),
    _hit(
      SettingsSection.kernelAdvanced,
      s.scaleKernel,
      'scale scaler kernel lanczos ewa spline catmull mitchell hermite bicubic bilinear nearest 缩放 算法 内核',
    ),
    _hit(SettingsSection.kernelAdvanced, s.deinterlace, 'deinterlace 反交错 隔行 逐行 interlaced 自动 关闭 开启'),
    _hit(SettingsSection.kernelAdvanced, s.hwdecCodecs, 'hwdec codecs h264 hevc vp9 av1 硬解 编码 格式 范围 硬件解码'),
    _hit(SettingsSection.kernelAdvanced, s.audioExclusive, 'audio exclusive --audio-exclusive wasapi 独占 音频 共享模式'),
    _hit(SettingsSection.kernel, s.forceDestroy, 'force destroy player standby session 强制 销毁 播放器 复用 会话'),
    _hit(SettingsSection.kernel, s.mpvReset, 'reset mpv kernel player defaults 恢复 默认 内核 播放器 重置'),
    _hit(SettingsSection.kernelAdvanced, s.mpvDocs, 'mpv manual official docs properties 官方 文档 手册 属性 说明'),
    _hit(
      SettingsSection.playerGuide,
      s.playerGuide,
      'player guide playback glossary presets symptoms concepts audio 播放器 指南 播放搭配 名词 预设 症状 花屏 绿屏 音画 缓冲 延迟 风扇 硬解 声卡',
    ),
    // Recording.
    _hit(SettingsSection.recording, t.recorder.defaultQualityTitle, 'recording quality resolution 录制 画质 清晰度'),
    _hit(SettingsSection.recording, t.recorder.cacheLimitEnabled, 'recording cache limit trim 录制 缓存 上限 清理'),
    _hit(SettingsSection.recording, t.recorder.cacheLimit, 'recording cache cap MB size 录制 缓存 上限 大小 自动 删除 录像'),
    _hit(SettingsSection.recording, t.recorder.cacheSize, 'recording cache size 录制 缓存 大小'),
    _hit(SettingsSection.recording, t.recorder.cacheClear, 'recording cache clear delete 录制 缓存 清理 删除'),
    _hit(
      SettingsSection.recording,
      t.recorder.saveDirTitle,
      'recording folder directory choose change pick 录制 目录 文件夹 选择 更换 更改',
    ),
    _hit(SettingsSection.recording, t.recorder.saveDirResetTitle, 'recording folder reset default 录制 目录 恢复 默认 重置'),
    _hit(SettingsSection.recording, t.recorder.namingTitle, 'recording name template 录制 命名 模板'),
    _hit(SettingsSection.recording, t.recorder.maxSizeTitle, 'recording size cap 录制 大小 上限'),
    _hit(SettingsSection.recording, t.recorder.segmentTitle, 'segment duration 录制 分段 时长'),
    _hit(SettingsSection.recording, t.recorder.readTimeoutTitle, 'read timeout 录制 超时'),
    _hit(SettingsSection.recording, t.recorder.restartTitle, 'retry reconnect 录制 重试 重连'),
    _hit(SettingsSection.recording, t.recorder.backoffTitle, 'retry delay 录制 重试 间隔'),
    _hit(SettingsSection.recording, t.recorder.stallTitle, 'stall 卡流 录制'),
    _hit(SettingsSection.recording, t.recorder.preferBestTitle, 'best stream audio video 录制 首路'),
    _hit(SettingsSection.recording, t.recorder.verifyTitle, 'verify 录制 校验 文件'),
    _hit(SettingsSection.recording, t.recorder.containerTitle, 'container ts mp4 录制 格式'),
    _hit(SettingsSection.recording, t.recorder.combineTitle, 'combine join merge mp4 remux convert 合并 拼接 转封装 转码 录制'),
    _hit(SettingsSection.recording, t.recorder.combineDeleteOriginals, 'delete original segments 删除 原分段 合并'),
    _hit(SettingsSection.recording, t.recorder.transcodeTitle, 'transcode encode h264 x264 转码 重编码 压缩'),
    _hit(SettingsSection.recording, t.recorder.transcodeBitrateTitle, 'bitrate quality 码率 清晰度 大小'),
    _hit(SettingsSection.recording, t.recorder.tlsVerifyTitle, 'tls ssl certificate https 证书 校验 自签名'),
    _hit(
      SettingsSection.recording,
      t.recorder.caCustomTitle,
      'ca bundle certificate root pem trust corporate self-signed 证书 CA 根证书 企业 自签名 信任 内置',
    ),
    _hit(SettingsSection.recording, t.recorder.recordChatTitle, 'record chat danmaku xml bilibili 录制 弹幕 聊天 xml B站'),
    _hit(SettingsSection.recording, t.recorder.recordChatGiftsTitle, 'record gift danmaku chat 录制 礼物 弹幕 打赏'),
    _hit(SettingsSection.recording, t.recorder.keepAliveTitle, 'background keep alive 录制 后台'),
    _hit(SettingsSection.recording, t.recorder.queueTitle, 'queue 录制 队列'),
    _hit(SettingsSection.recording, t.recorder.maxTasksTitle, 'concurrent tasks 录制 并发 任务'),
    _hit(SettingsSection.recording, t.recorder.watermarkTitle, 'disk space 录制 磁盘 余量'),
    // Sites and accounts.
    _hit(
      SettingsSection.sitesDisplay,
      s.sitesDisplay,
      'platform show hide order edit draft 平台 显示 隐藏 排序 编辑顺序 热门 分区 关注 搜索',
    ),
    _hit(SettingsSection.sites, s.preferPlatform, 'preferred platform filter search empty 首选 平台 筛选 搜索 空态'),
    _hit(
      SettingsSection.sitesDisplay,
      s.sitesReset,
      'platform table hide all show all reset default order 平台 表格 全部打开 全部关闭 重置 默认 顺序',
    ),
    // The node probe left the proxy page: it hangs off the sites page now,
    // under the display row whose platforms it measures.
    _hit(SettingsSection.nodes, t.toolbox.toolNetworkTitle, 'platform node probe latency 平台 节点 测速 延迟 网络'),
    _hit(SettingsSection.nodes, t.toolbox.nodeTestAll, 'probe all sweep reachability latency 全部测速 测速 节点 延迟 连通'),
    _hit(SettingsSection.sites, s.showUnplayableTitle, 'unplayable restriction paid locked hidden 不能播放 付费 加锁 隐藏'),
    // The browsing page's rows the catalogue had skipped.
    _hit(SettingsSection.browsing, s.phoneColumns, 'phone columns count mobile grid 手机 列数 网格'),
    _hit(SettingsSection.browsing, s.twitchLanguages, 'twitch language filter channel 频道 语言 筛选'),
    // Two rows once taken for the browsing page's sit on the sites page.
    _hit(SettingsSection.sites, s.preferH264, 'h264 codec decode compatibility 编码 解码 兼容 h264'),
    _hit(SettingsSection.sites, s.youtubeAllChat, 'youtube chat comments all 聊天 评论 弹幕 全部'),
    // One row: the second curated copy's words (the custom-manage set) ride
    // here, since the results never repeat a destination.
    _hit(
      SettingsSection.followTags,
      s.tagManagement,
      'tag tags management group filter follow custom manage 标签 分组 筛选 关注 添加 删除 置顶 自定义',
    ),
    _hit(SettingsSection.followTags, s.tagAdd, 'add tag new label 添加 标签 新建'),
    _hit(SettingsSection.followTags, s.tagEdit, 'rename tag note edit 编辑 重命名 备注 标签'),
    _hit(
      SettingsSection.accounts,
      t.account.pasteCookieEntry,
      'account cookie login third party auth bind 账号 登录 cookie 第三方 授权 认证 绑定',
    ),
    _hit(SettingsSection.accounts, t.account.signOut, 'logout account 退出 登录'),
    // BiliMusic.
    _hit(
      SettingsSection.biliMusic,
      t.bilimusic.settingsDefaultPlayMode,
      'bilimusic play mode repeat shuffle sequential loop 播放模式 顺序 循环 单曲 随机',
    ),
    _hit(
      SettingsSection.biliMusic,
      t.bilimusic.settingsPreferDashAudio,
      'bilimusic dash audio stream quality 音频优先 音轨 码率 无损',
    ),
    _hit(
      SettingsSection.biliMusic,
      t.bilimusic.settingsResumePlayback,
      'bilimusic resume position recent history 断点续播 进度 继续播放 最近播放',
    ),
    _hit(
      SettingsSection.biliMusic,
      t.bilimusic.settingsAutoLoadLyrics,
      'bilimusic subtitle lyrics captions auto 歌词 字幕 自动加载',
    ),
    _hit(
      SettingsSection.biliMusic,
      t.bilimusic.settingsSubtitlePreference,
      'bilimusic subtitle language track human ai 字幕 优先 人工 中文 自动',
    ),
    _hit(
      SettingsSection.biliMusic,
      t.bilimusic.settingsAudioQuality,
      'bilimusic audio quality dolby flac hires 192k 132k 64k 音质 杜比 无损',
    ),
    _hit(
      SettingsSection.biliMusic,
      t.bilimusic.settingsOfflineFirst,
      'bilimusic offline local downloaded file 离线 优先 下载 播放',
    ),
    _hit(
      SettingsSection.biliMusic,
      t.bilimusic.settingsQueueRestore,
      'bilimusic queue restore launch startup 恢复 播放队列 启动',
    ),
    _hit(SettingsSection.biliMusic, t.bilimusic.settingsLyricFallback, 'bilimusic lrclib lyric fallback 歌词 兜底 匹配'),
    _hit(
      SettingsSection.biliMusic,
      t.bilimusic.settingsFollowMusicEq,
      'bilimusic eq equalizer sound effects follow music 音效 均衡器 跟随',
    ),
    _hit(
      SettingsSection.biliMusic,
      t.bilimusic.settingsDownloadQuality,
      'bilimusic download quality flac concurrent lrc 下载 音质 并发 歌词',
    ),
    // Data. The watch history's cap and clearing left for the history
    // page's own dialog; the follows' clipboard round trip left the page.
    _hit(
      SettingsSection.storageFolders,
      s.storageFolders,
      'storage folder location directory path pick 存储位置 目录 文件夹 路径 更换',
    ),
    _hit(SettingsSection.storageFolders, s.storageFolderScreenshots, 'screenshots tray pictures capture 截图 图片 拍摄'),
    _hit(SettingsSection.storageFolders, s.storageFoldersResetAll, 'reset all folders default restore 全部 恢复 默认 重置 还原'),
    // Backup.
    _hit(SettingsSection.backup, t.backup.summaryTitle, 'backup data summary ways 备份 当前数据 方式'),
    _hit(SettingsSection.localBackup, t.backup.createTitle, 'backup create local file 备份 创建 本地 文件'),
    _hit(SettingsSection.localBackup, t.backup.createFollowsTitle, 'follows backup 关注 备份'),
    _hit(SettingsSection.localBackup, t.backup.folderTitle, 'backup folder 备份 文件夹'),
    _hit(SettingsSection.webdavSync, t.backup.webdavAccounts, 'webdav server accounts 服务器 账号 同步'),
    _hit(SettingsSection.webdavSync, t.backup.webdavAddAccount, 'webdav account add more server 账号 添加 多 服务器'),
    _hit(
      SettingsSection.webdavSync,
      t.backup.webdavEnterFolder,
      'webdav folders browse breadcrumb directory 浏览 文件夹 目录 面包屑',
    ),
    _hit(
      SettingsSection.webdavSync,
      t.backup.webdavManageAccounts,
      'webdav accounts rename move download delete 账号 重命名 移动 下载 删除',
    ),
    _hit(SettingsSection.webdavSync, t.backup.webdavUpload, 'webdav upload 上传 备份'),
    _hit(SettingsSection.webdavSync, t.backup.webdavDownloadToLocal, 'webdav download restore 下载 恢复'),
    _hit(
      SettingsSection.webdavAutoBackup,
      s.webdavAutoBackupTitle,
      'webdav scheduled automatic backup interval retention 定时 自动 备份 间隔 保留',
    ),
    _hit(
      SettingsSection.webdavAutoBackup,
      t.backup.webdavAutoRunNow,
      'webdav back up now interval keep folder 自动备份 立即 间隔 保留 文件夹',
    ),
    _hit(
      SettingsSection.cloudBackup,
      s.cloudBackupTitle,
      'cloud backup firebase sign in email github upload download 云端 备份 登录 邮箱 上传 下载',
    ),
    _hit(SettingsSection.cloudBackup, t.backup.cloud.gitHub, 'github sign in oauth 登录 第三方'),
    _hit(
      SettingsSection.cloudAdmin,
      s.cloudAdminTitle,
      'cloud admin accounts manage users permission upload 账号 管理 权限 管理员',
    ),
    _hit(SettingsSection.webdavHelp, s.webdavHelpTitle, 'webdav help jianguoyun app password guide 帮助 坚果云 应用密码 教程'),
    _hit(
      SettingsSection.webdavHelp,
      t.backup.webdavHelp.paramsSection,
      'webdav server address username password 服务器地址 用户名 密码 参数',
    ),
    // One row, because the pane draws one list: paired trusts and unpaired
    // nearby devices share the `lanSyncDevices` header, so the words that named
    // the old split sections travel as keywords of the row that opens it.
    _hit(
      SettingsSection.lanSync,
      s.lanSync,
      'lan sync local network devices pair paired nearby trust grants 局域网 同步 设备 配对 发现 已配对 附近的 授权 信任',
    ),
    _hit(
      SettingsSection.backup,
      t.backup.secretsSwitchTitle,
      'secrets cookies passwords include backup sync 敏感 凭据 cookie 密码 包含',
    ),
    // Cache.
    _hit(SettingsSection.dataCache, s.cacheSize, 'cache size usage hit rate files 缓存 大小 占用 命中率 文件数'),
    _hit(SettingsSection.dataCache, s.cacheClear, 'clear cache cleanup 清除 清理 缓存'),
    _hit(SettingsSection.dataCache, s.cacheLimit, 'cache limit size cap capacity 缓存 上限 容量 大小'),
    _hit(SettingsSection.dataCache, s.cacheFileCount, 'cache files count 缓存 文件数 数量'),
    _hit(SettingsSection.dataCache, s.cacheHitRate, 'cache hit rate 缓存 命中率'),
    _hit(SettingsSection.dataCache, s.cacheApiMemory, 'api memory cache entries 接口 内存 缓存 条目'),
    _hit(SettingsSection.dataCache, s.cacheLastCleanup, 'last cleanup time 最后 清理 时间'),
    _hit(SettingsSection.dataCache, s.cacheCategoryBreakdown, 'cache by type category covers avatars 分类 类型 封面 头像'),
    _hit(SettingsSection.dataCache, s.cacheDiskEnabled, 'disk cache enable images 磁盘 缓存 启用 图片 网络'),
    _hit(SettingsSection.dataCache, s.cacheFreshness, 'cache freshness ttl update save data traffic 缓存 策略 有效期 更新 省流量'),
    _hit(SettingsSection.dataCache, s.cacheAutoClean, 'auto cleanup expired 自动 清理 过期'),
    _hit(SettingsSection.dataCache, s.cacheClearExpired, 'clear expired 清理 过期'),
    _hit(SettingsSection.dataCache, s.cacheClearImages, 'clear images pictures 清理 图片 封面 头像'),
    _hit(SettingsSection.dataCache, s.cacheClearAll, 'clear all cache wipe 清理 全部 缓存'),
    _hit(
      SettingsSection.dataCache,
      s.storageFolders,
      'folders directory path location videos recordings screenshots music wallpapers lyrics updates backgrounds fonts logs 目录 文件夹 路径 位置 视频 录制 截图 音乐 壁纸 视频壁纸 歌词 字体 背景 日志',
    ),
    _hit(SettingsSection.dataCache, s.storageFolderCache, 'cache folder directory path images covers 缓存 目录 文件夹 路径 封面'),
    // Logs.
    _hit(SettingsSection.logs, s.navLogs, 'logs console diagnostics debug trace terminal 日志 控制台 诊断 调试 终端'),
    _hit(SettingsSection.logs, s.logLevel, 'log level verbosity trace debug info warn error 日志 级别 详细 记录'),
    _hit(SettingsSection.logs, s.logFile, 'log file write persist disk 日志 文件 写入 落盘'),
    _hit(SettingsSection.logs, s.logFileMaxBytes, 'log file size limit rotate MB 日志 单文件 大小 上限 轮转 容量'),
    _hit(
      SettingsSection.logs,
      s.logDirectory,
      'log folder directory path location custom default 日志 目录 路径 位置 文件夹 自定义 默认',
    ),
    // IPTV.
    _hit(SettingsSection.iptv, t.iptv.customUserAgent, 'user agent ua header 请求头 自定义'),
    _hit(SettingsSection.iptvBrowse, t.iptv.browseChannelNumber, 'channel number dial 频道号 号码 换台 显示'),
    _hit(SettingsSection.iptvBrowse, t.iptv.browseReverse, 'reverse zap up down 换台 反转 上下键'),
    _hit(SettingsSection.iptvBrowse, t.iptv.browseClock, 'clock time overlay 时间 时钟 显示'),
    _hit(SettingsSection.iptvBrowse, t.iptv.browseProgrammeLine, 'programme epg line 节目 当前 提示'),
    _hit(SettingsSection.iptvGroups, t.settings.navIptvGroups, 'group hide show category 分组 隐藏 显示 频道'),
    _hit(SettingsSection.iptvBrowse, t.iptv.browseReset, 'browse reset defaults channel number clock 浏览 恢复 默认 重置'),
    // VOD.
    _hit(
      SettingsSection.vod,
      t.settings.navVod,
      'bilibili video station account sign in player pages 哔站 bilibili 视频 站点 账号 登录 页面',
    ),
    _hit(SettingsSection.vodPlayback, s.vodQuality, 'bilibili quality 视频 清晰度'),
    _hit(SettingsSection.vodPlayback, t.vod.openingSpeed, 'speed rate opening 倍速 播放 速度'),
    _hit(SettingsSection.vodPlayback, t.vod.finishAction, 'finish end next part exit related 播完 结束 下一集 退出 推荐'),
    _hit(SettingsSection.vodPlayback, t.vod.skipHeadTailSwitch, 'opening ending head tail skip auto 片头 片尾 跳过 自动 正片'),
    _hit(SettingsSection.vodPlayback, t.vod.longPressSpeed, 'hold press rate speed 长按 倍速 按住 速度 松手'),
    _hit(
      SettingsSection.vodPlayback,
      t.vod.seekPreview,
      'seek bar preview frame pointer hover bubble 进度条 预览 悬浮 帧 气泡 指针',
    ),
    _hit(SettingsSection.vodPlayback, t.vod.apiType, 'api interface web app grpc rest 接口 网页 客户端 取流'),
    _hit(SettingsSection.vodPlayback, t.vod.appLogin, 'app tv qr scan sign in login 扫码 登录 账号 电视'),
    _hit(
      SettingsSection.vodDownload,
      t.settings.downloadMaxConcurrent,
      'download queue lanes quality danmaku save folder 下载 队列 同时 画质 弹幕 保存 目录 下载管理',
    ),
    _hit(SettingsSection.vodInterface, t.vod.showDetails, 'details description uploader hide 详情 简介 隐藏'),
    // The card's switches live on the sample page the module's row opens; the
    // hit names that row's page, the way the room card's switches do.
    _hit(SettingsSection.vod, t.vod.cardElements, 'card elements pieces tile information 卡片 显示项 元素 封面'),
    _hit(SettingsSection.vod, t.vod.cardPlays, 'play count views 播放量 播放 次数'),
    _hit(SettingsSection.vod, t.vod.cardDanmaku, 'danmaku comments count 弹幕数 弹幕 数量'),
    _hit(SettingsSection.vod, t.vod.cardDuration, 'length duration time 时长 长度 时间'),
    _hit(SettingsSection.vod, t.vod.cardUploader, 'uploader author name up 主 UP 作者'),
    _hit(SettingsSection.vod, t.vod.cardAvatar, 'uploader face picture avatar 头像 UP 主 照片'),
    _hit(SettingsSection.vod, t.vod.cardSeasonState, 'season update state episode 更新状态 连载 完结 话数'),
    _hit(SettingsSection.vod, t.vod.score, 'season rating score stars 评分 分数 评价'),
    _hit(SettingsSection.vodPlayback, t.vod.playbackReset, 'playback reset defaults speed quality finish 播放 恢复 默认 重置'),
    _hit(SettingsSection.vodDownload, t.player.downloadQuality, 'download rendition resolution mp4 flv 下载 画质 清晰度 档位'),
    _hit(SettingsSection.vodDownload, t.player.downloadDanmaku, 'danmaku comments sidecar file 弹幕 同时 保存 旁挂'),
    _hit(SettingsSection.vodDownload, t.common.downloadRetried, 'failed task try again 重试 失败 任务'),
    _hit(SettingsSection.vodDownload, t.common.downloadRetryDelay, 'retry interval wait seconds 重试 间隔 等待 秒'),
    _hit(
      SettingsSection.vodDownload,
      s.downloadFilterPlayable,
      'missing file gone disk only playable 文件 已删除 只 看 能 打开 筛选',
    ),
    // Music.
    _hit(SettingsSection.music, t.music.defaultSource, 'music source default 音源 默认 自定义'),
    _hit(SettingsSection.music, t.music.quality, 'music quality lossless flac 音质 品质 无损'),
    _hit(SettingsSection.music, t.music.skipOnError, 'music skip error next source 跳过 出错 音源'),
    _hit(SettingsSection.music, t.music.autoplay, 'music autoplay resume 自动 播放 继续'),
    _hit(SettingsSection.music, t.music.audioCacheTitle, 'audio cache limit megabytes clear 音频 缓存 上限 清理'),
    _hit(SettingsSection.music, t.music.audioCacheClear, 'audio cache clear free disk 音频 缓存 清理 释放'),
    _hit(SettingsSection.musicInterface, t.music.addToTop, 'music list top bottom order 列表 顶部 末尾 顺序'),
    _hit(SettingsSection.musicInterface, t.music.showSource, 'music list source tag 列表 音源 标签'),
    _hit(SettingsSection.musicSources, t.music.sourcesImportText, 'music custom source import script js lx 自定义源 导入 脚本'),
    _hit(
      SettingsSection.musicDownload,
      t.music.downloadDirectory,
      'music download folder directory naming tags lyrics 音乐 下载 目录 命名 标签 歌词',
    ),
    _hit(
      SettingsSection.musicLyric,
      t.music.lyricContent,
      'music lyric translation romanization timing alignment 音乐 歌词 翻译 音译 时间 对齐',
    ),
    _hit(
      SettingsSection.musicDesktopLyric,
      t.music.desktopLyrics,
      'music desktop lyric overlay font stroke 音乐 桌面歌词 悬浮 字体 描边',
    ),
    _hit(
      SettingsSection.musicHotkeys,
      t.settings.navMusicHotkeys,
      'music hotkeys global bindings shortcuts 音乐 快捷键 全局 按键',
    ),
    _hit(SettingsSection.musicSync, t.music.syncClient, 'music sync client server open api 音乐 同步 客户端 服务端 接口'),
    _hit(SettingsSection.musicSync, t.music.syncForgetKey, 'sync device pair forget unpair remove 同步 已配对 设备 解除 忘记 配对'),
    _hit(
      SettingsSection.musicDownload,
      t.settings.downloadMaxConcurrent,
      'download concurrent lanes parallel threads 下载 并发 同时 数量 线程',
    ),
    _hit(
      SettingsSection.musicDesktopLyric,
      t.music.desktopLyricAlignment,
      'desktop lyric align left center right 桌面歌词 对齐 居中 靠右',
    ),
    _hit(SettingsSection.musicEq, t.music.eqSection, 'music eq equalizer sound effects effects chain 音乐 均衡器 音效'),
    // The module's own page, row by row: the rate the player is asked for and
    // what that rate does to the key, the queue's habits, the display's two
    // switches, the caches that can be emptied and the two resets.
    _hit(SettingsSection.music, t.music.playbackRate, 'speed rate tempo 倍速 速度 播放 速率'),
    _hit(SettingsSection.music, t.music.preservesPitch, 'pitch key semitone detune 音调 音高 补偿 变调'),
    _hit(SettingsSection.music, t.music.rememberProgress, 'resume position last listened 记住 进度 上次 续播'),
    _hit(SettingsSection.music, t.music.autoCleanPlayedList, 'played list clear automatically 已播 列表 自动 清空'),
    _hit(SettingsSection.music, t.music.audioOutput, 'audio output device speaker headphone 音频 输出 设备 扬声器 耳机'),
    _hit(SettingsSection.musicInterface, t.music.playerMode, 'player page mode default open 播放器 模式 页面 默认'),
    _hit(SettingsSection.musicInterface, t.music.uiBlurredBackdrop, 'backdrop blur frosted artwork 播放页 模糊 背景 磨砂'),
    _hit(SettingsSection.musicInterface, t.music.uiSpectrum, 'spectrum visualiser bars motion 频谱 可视化 动效'),
    _hit(SettingsSection.musicInterface, t.music.uiSpectrumStyle, 'spectrum shape waveform style 频谱 样式 波形'),
    _hit(SettingsSection.musicInterface, t.music.sourceNameType, 'source name platform label 音源 名称 显示 平台'),
    _hit(SettingsSection.musicInterface, t.music.searchHot, 'hot searches trending words 热门 搜索 榜'),
    _hit(SettingsSection.musicStorage, t.music.cacheSwapsClear, 'source swapped songs cache empty 缓存 换源 歌曲 清理'),
    _hit(SettingsSection.musicStorage, t.music.cacheLyricClear, 'lyric cache empty 缓存 歌词 清理'),
    _hit(SettingsSection.musicStorage, t.music.cacheOverrideClear, 'associated lyric override cache 缓存 关联 歌词 覆盖 清理'),
    _hit(SettingsSection.musicInterface, t.music.dislikeSection, 'dislike exclude artist rule list 不喜欢 排除 屏蔽 歌手 规则'),
    _hit(SettingsSection.musicInterface, t.music.uiReset, 'display reset defaults 显示 恢复 默认 重置'),
    _hit(SettingsSection.musicStorage, t.music.playbackReset, 'playback reset defaults 播放 恢复 默认 重置'),
    // The sound effects segment.
    _hit(SettingsSection.musicEq, t.music.eqEnabled, 'sound effects on off 音效 启用 开关'),
    _hit(SettingsSection.musicEq, t.music.eqPreset, 'preset curve rock pop 预设 曲线 风格'),
    _hit(SettingsSection.musicEq, t.music.eqPreamp, 'preamp gain output level 预放 增益 音量'),
    _hit(SettingsSection.musicEq, t.music.eqReset, 'reset flat defaults 音效 重置 平直 恢复'),
    _hit(SettingsSection.musicEq, t.music.eqCenter, 'sound centre editor nodes meters 音效 中心 编辑器 节点 电平表'),
    // The lyric page and the desktop window it carries as its second segment.
    _hit(SettingsSection.musicLyric, t.music.lyricTranslation, 'show translation second line 翻译 显示 副行'),
    _hit(SettingsSection.musicLyric, t.music.lyricRomanization, 'romanization phonetic line 音译 罗马音 注音'),
    _hit(SettingsSection.musicLyric, t.music.lyricSwapSecondary, 'order swap translation romanization 顺序 调换 翻译 音译'),
    _hit(SettingsSection.musicLyric, t.music.lyricTraditionalize, 'simplified traditional chinese 繁体 简体 转换'),
    _hit(SettingsSection.musicLyric, t.music.lyricWordTimed, 'word by word karaoke timing 逐字 歌词 卡拉OK'),
    _hit(SettingsSection.musicLyric, t.music.lyricFontScale, 'lyric text size scale 歌词 字号 大小 缩放'),
    _hit(SettingsSection.musicLyric, t.music.lyricAlignment, 'align centre left right 对齐 居中 靠边'),
    _hit(SettingsSection.musicLyric, t.music.lyricZoomActive, 'enlarge highlight current line 当前行 放大 高亮'),
    _hit(SettingsSection.musicLyric, t.music.lyricProgress, 'progress line percent 进度 显示 指示'),
    _hit(SettingsSection.musicLyric, t.music.lyricDragSeek, 'drag scrub gesture seek 拖拽 歌词 快进 定位'),
    _hit(SettingsSection.musicLyric, t.music.lyricOffset, 'delay offset milliseconds 歌词 延迟 偏移 毫秒'),
    _hit(SettingsSection.musicDesktopLyric, t.music.desktopLyricLock, 'lock pin click through 锁定 置顶 穿透'),
    _hit(SettingsSection.musicDesktopLyric, t.music.desktopLyricFontSize, 'overlay text size 桌面歌词 字号 大小'),
    _hit(SettingsSection.musicDesktopLyric, t.music.desktopLyricOpacity, 'overlay transparency alpha 桌面歌词 透明度 不透明'),
    _hit(SettingsSection.musicDesktopLyric, t.music.desktopLyricTextColor, 'text colour ink 桌面歌词 文字 颜色'),
    _hit(SettingsSection.musicDesktopLyric, t.music.desktopLyricStrokeWidth, 'outline border thickness 桌面歌词 描边 宽度 边框'),
    _hit(SettingsSection.musicDesktopLyric, t.music.desktopLyricStrokeColor, 'outline colour 桌面歌词 描边 颜色'),
    _hit(SettingsSection.musicDesktopLyric, t.music.desktopLyricLineGap, 'spacing between lines 桌面歌词 行距 间距'),
    _hit(
      SettingsSection.musicDesktopLyric,
      t.music.desktopLyricDirection,
      'horizontal vertical direction 桌面歌词 方向 横排 竖排',
    ),
    _hit(SettingsSection.musicDesktopLyric, t.music.desktopLyricBoldLine, 'bold weight main line 桌面歌词 加粗 粗体'),
    _hit(
      SettingsSection.musicDesktopLyric,
      t.music.desktopLyricBoldExtended,
      'bold translation romanization 桌面歌词 加粗 翻译 音译',
    ),
    // The sources page: the script's two verbs.
    _hit(SettingsSection.musicSources, t.music.sourcesImportUrl, 'script link paste address 脚本 链接 导入 地址'),
    _hit(SettingsSection.musicSources, t.music.sourcesReload, 'reload script restart engine refresh 重新加载 脚本 引擎 刷新'),
    // The download page's own switches and naming.
    _hit(SettingsSection.musicDownload, t.music.downloadUseOtherSource, 'switch source fallback 换源 备用 音源 下载'),
    _hit(SettingsSection.musicDownload, t.music.downloadSkipExisting, 'skip already exists duplicate 跳过 已存在 重复 文件'),
    _hit(SettingsSection.musicDownload, t.music.downloadType, 'format mp3 flac m4a 下载 格式 编码 类型'),
    _hit(SettingsSection.musicDownload, t.music.downloadPattern, 'file name template pattern 文件名 命名 模板'),
    _hit(SettingsSection.musicDownload, t.music.downloadGroupByList, 'folder per playlist organise 按歌单 分文件夹 目录 组织'),
    _hit(SettingsSection.musicDownload, t.music.downloadEmbedCover, 'artwork inside file tag 嵌入 封面 标签'),
    _hit(SettingsSection.musicDownload, t.music.downloadEmbedLyric, 'lyric inside file tag 嵌入 歌词 标签'),
    _hit(
      SettingsSection.musicDownload,
      t.music.downloadIncludeTranslation,
      'translation in lyric extra line 歌词 包含 翻译 附带',
    ),
    _hit(
      SettingsSection.musicDownload,
      t.music.downloadIncludeRomanization,
      'romanization in lyric extra line 歌词 包含 音译 罗马音',
    ),
    _hit(SettingsSection.musicDownload, t.music.downloadWriteLyric, 'lrc sidecar file save 歌词 文件 lrc 单独 保存'),
    // The sync page: the client half, the server half and the open api. The
    // server and open-api rows whose labels spell alike share one row, since
    // the results never repeat a destination: the other half's words travel
    // in that row's keywords.
    _hit(SettingsSection.musicSync, t.music.syncHost, 'server address peer connect 同步 服务端 地址 连接'),
    _hit(SettingsSection.musicSync, t.music.syncHistory, 'previous addresses remembered 历史 地址 记录'),
    _hit(SettingsSection.musicSync, t.music.syncServerAuthCode, 'server auth code pair 授权码 配对码 服务端'),
    _hit(SettingsSection.musicSync, t.music.openApiStartFailed, 'open api start failed port restart 接口 启动 失败 端口 重试'),
    _hit(SettingsSection.musicSync, t.music.syncAuthCode, 'pairing code secret server 同步服务 连接码 配对 授权 密钥'),
    _hit(SettingsSection.musicSync, t.music.syncMode, 'mode client server off 同步 模式 客户端 关闭'),
    _hit(SettingsSection.musicSync, t.music.syncServerEnable, 'turn the sync service on 同步服务 启用 开关'),
    _hit(SettingsSection.musicSync, t.music.syncServerPort, 'sync listen port tcp 同步 端口 监听'),
    _hit(SettingsSection.musicSync, t.music.syncServerLan, 'allow local network access api 接口 同步 局域网 允许 访问'),
    _hit(
      SettingsSection.musicSync,
      t.music.syncServerAddress,
      'address shown for a peer api url endpoint 接口 地址 路径 同步 服务地址 显示',
    ),
    _hit(SettingsSection.musicSync, t.music.syncServerDevices, 'paired devices authorised list 已认证 设备 配对 列表'),
    _hit(SettingsSection.musicSync, t.music.openApiEnable, 'http api service third party 开放 接口 api 服务 第三方'),
    _hit(SettingsSection.musicSync, t.music.openApiPort, 'api listen port tcp 接口 端口 监听'),
    // The hotkeys page's two switches and its reset.
    _hit(SettingsSection.musicHotkeys, t.music.hkEnable, 'shortcut keys on off 快捷键 启用 开关'),
    _hit(SettingsSection.musicHotkeys, t.music.hkGlobal, 'global system wide background 全局 快捷键 后台'),
    _hit(SettingsSection.musicHotkeys, t.music.hkReset, 'bindings reset defaults 快捷键 恢复 默认 重置'),
    // Hongguo: the station's rendition and the decoder notes learned on this
    // machine.
    _hit(SettingsSection.hongguo, s.hongguoQuality, 'hongguo quality rendition 红果 清晰度 画质'),
    _hit(SettingsSection.hongguo, t.hongguo.feedSpeedDefaultTitle, 'hongguo default speed rate playback 红果 默认 倍速 速度'),
    _hit(SettingsSection.hongguoInterface, t.hongguo.feedHomeFormTitle, 'hongguo home feed wall immersive 红果 首页 形态 沉浸流 海报墙'),
    _hit(SettingsSection.hongguo, t.hongguo.decoderLessons, 'hongguo decoder codec failure 红果 解码 能力 记录'),
    _hit(SettingsSection.accounts, t.account.webLoginTitle, 'bilibili account login web 账号 登录 网页'),
    _hit(
      SettingsSection.hongguoInterface,
      t.settings.hongguoInterface,
      'hongguo drama card poster elements 红果 卡片 海报 界面 显示',
    ),
    _hit(
      SettingsSection.hongguoDanmaku,
      t.hongguo.danmaku,
      'hongguo danmaku captions font opacity speed density 红果 弹幕 字号 透明度 速度 密度',
    ),
    _hit(SettingsSection.hongguoDevice, t.settings.hongguoDevice, 'hongguo device identity reset 红果 设备 身份 重置'),
    _hit(
      SettingsSection.hongguoInterface,
      s.hongguoCardSettingsTitle,
      'series card poster elements title cover layout 剧集 卡片 海报 封面 版式 显示',
    ),
    _hit(SettingsSection.hongguoDanmaku, t.hongguo.danmakuFontSize, 'comment text size 弹幕 字号 大小'),
    _hit(SettingsSection.hongguoDanmaku, t.hongguo.danmakuOpacity, 'comment transparency alpha 弹幕 透明度 不透明'),
    _hit(SettingsSection.hongguoDanmaku, t.hongguo.danmakuSpeed, 'comment scroll rate 弹幕 速度 滚动'),
    _hit(SettingsSection.hongguoDanmaku, t.hongguo.danmakuDensity, 'comment amount limit 弹幕 密度 条数'),
    _hit(SettingsSection.hongguoDownload, t.hongguo.downloadQuality, 'download rendition resolution 下载 画质 清晰度 档位'),
    _hit(SettingsSection.hongguoDownload, t.common.downloadRetried, 'failed task try again 重试 失败 任务'),
    _hit(SettingsSection.hongguoDownload, t.common.downloadRetryDelay, 'retry interval wait seconds 重试 间隔 等待 秒'),
    _hit(
      SettingsSection.huyaDownload,
      t.settings.huyaDownloadTitle,
      'huya video download queue task pause resume 下载 任务 队列 虎牙 视频 暂停 恢复',
    ),
    _hit(SettingsSection.huyaDownload, t.settings.downloadDirectory, 'download folder path storage 下载 文件夹 存放 路径'),
    _hit(
      SettingsSection.hongguoDownload,
      t.settings.downloadMaxConcurrent,
      'hongguo download queue lanes quality save folder 下载 队列 同时 清晰度 保存 目录 下载管理',
    ),
    // About.
    _hit(SettingsSection.about, s.aboutVersion, 'version build 版本'),
    _hit(SettingsSection.about, s.checkUpdate, 'update latest 更新 检查'),
    _hit(SettingsSection.about, s.releaseHistory, 'release changelog 版本记录 更新内容'),
    _hit(SettingsSection.about, s.downloadTitle, 'download installer build package apk exe msix dmg 下载 安装包 构建 版本 包'),
    _hit(SettingsSection.about, s.configPreview, 'config json backup export 配置 预览 导出 json'),
    _hit(SettingsSection.about, s.aboutProject, 'project github 项目 主页'),
    _hit(SettingsSection.about, s.aboutLicense, 'license open source 开源 许可'),
  ];
  _catalogBuiltFor = t;
  return _catalogCache = catalog;
}

/// Whether every whitespace-separated word in [query] appears in [text].
///
/// Desktop results, phone categories and row matching share this rule so a
/// query cannot change meaning when the window crosses the shell breakpoint.
bool settingsQueryMatches(String query, String text) {
  final words = query.trim().toLowerCase().split(RegExp(r'\s+')).where((word) => word.isNotEmpty);
  if (words.isEmpty) return false;
  final lower = text.toLowerCase();
  return words.every(lower.contains);
}

/// The catalogue's rows whose title or keywords contain [query] (already
/// trimmed and lower case), inside [sections] and its menu order.
List<SettingsSearchHit> settingsSearchHits(Translations t, String query, Iterable<SettingsSection> sections) {
  if (query.trim().isEmpty) return const [];
  final allowed = sections.toSet();
  final seen = <String>{};
  return [
    for (final hit in settingsSearchCatalog(t))
      if (allowed.contains(hit.section) &&
          settingsQueryMatches(query, '${hit.lowerTitle} ${hit.lowerKeywords}') &&
          seen.add('${hit.section.name}\u0000${hit.title}'))
        hit,
  ];
}
