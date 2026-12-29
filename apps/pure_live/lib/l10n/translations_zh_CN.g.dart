///
/// Generated file. Do not edit.
///
// coverage:ignore-file
// ignore_for_file: type=lint, unused_import
// dart format off

part of 'translations.g.dart';

// Path: <root>
typedef TranslationsZhCn = Translations; // ignore: unused_element
class Translations with BaseTranslations<AppLocale, Translations> {
	/// Returns the current translations of the given [context].
	///
	/// Usage:
	/// final t = Translations.of(context);
	static Translations of(BuildContext context) => InheritedLocaleData.of<AppLocale, Translations>(context).translations;

	/// You can call this constructor and build your own translation instance of this locale.
	/// Constructing via the enum [AppLocale.build] is preferred.
	Translations({Map<String, Node>? overrides, PluralResolver? cardinalResolver, PluralResolver? ordinalResolver, TranslationMetadata<AppLocale, Translations>? meta})
		: assert(overrides == null, 'Set "translation_overrides: true" in order to enable this feature.'),
		  _meta = meta ?? TranslationMetadata(
		    locale: AppLocale.zhCn,
		    overrides: overrides ?? {},
		    cardinalResolver: cardinalResolver,
		    ordinalResolver: ordinalResolver,
		  ) {
		_meta.setFlatMapFunction(_flatMapFunction);
	}

	/// Metadata for the translations of <zh-CN>.
	final TranslationMetadata<AppLocale, Translations> _meta;
	@override TranslationMetadata<AppLocale, Translations> get $meta => _meta;

	/// Access flat map
	dynamic operator[](String key) => _meta.getTranslation(key);

	late final Translations _root = this; // ignore: unused_field

	Translations $copyWith({TranslationMetadata<AppLocale, Translations>? meta}) => Translations(meta: meta ?? this.$meta);

	// Translations
	late final Translations$account$zh_CN account = Translations$account$zh_CN.internal(_root);
	late final Translations$areas$zh_CN areas = Translations$areas$zh_CN.internal(_root);
	late final Translations$backup$zh_CN backup = Translations$backup$zh_CN.internal(_root);
	late final Translations$bilimusic$zh_CN bilimusic = Translations$bilimusic$zh_CN.internal(_root);
	late final Translations$common$zh_CN common = Translations$common$zh_CN.internal(_root);
	late final Translations$favorites$zh_CN favorites = Translations$favorites$zh_CN.internal(_root);
	late final Translations$history$zh_CN history = Translations$history$zh_CN.internal(_root);
	late final Translations$hongguo$zh_CN hongguo = Translations$hongguo$zh_CN.internal(_root);
	late final Translations$huya$zh_CN huya = Translations$huya$zh_CN.internal(_root);
	late final Translations$iptv$zh_CN iptv = Translations$iptv$zh_CN.internal(_root);
	late final Translations$multiview$zh_CN multiview = Translations$multiview$zh_CN.internal(_root);
	late final Translations$music$zh_CN music = Translations$music$zh_CN.internal(_root);
	late final Translations$navigation$zh_CN navigation = Translations$navigation$zh_CN.internal(_root);
	late final Translations$phone$zh_CN phone = Translations$phone$zh_CN.internal(_root);
	late final Translations$player$zh_CN player = Translations$player$zh_CN.internal(_root);
	late final Translations$popular$zh_CN popular = Translations$popular$zh_CN.internal(_root);
	late final Translations$recorder$zh_CN recorder = Translations$recorder$zh_CN.internal(_root);
	late final Translations$room$zh_CN room = Translations$room$zh_CN.internal(_root);
	late final Translations$search$zh_CN search = Translations$search$zh_CN.internal(_root);
	late final Translations$settings$zh_CN settings = Translations$settings$zh_CN.internal(_root);
	late final Translations$shield$zh_CN shield = Translations$shield$zh_CN.internal(_root);
	late final Translations$sites$zh_CN sites = Translations$sites$zh_CN.internal(_root);
	late final Translations$toolbox$zh_CN toolbox = Translations$toolbox$zh_CN.internal(_root);
	late final Translations$vod$zh_CN vod = Translations$vod$zh_CN.internal(_root);
	late final Translations$wallpaper$zh_CN wallpaper = Translations$wallpaper$zh_CN.internal(_root);
}

// Path: account
class Translations$account$zh_CN {
	Translations$account$zh_CN.internal(this._root);

	final Translations _root; // ignore: unused_field

	// Translations

	/// zh-CN: '账号'
	String get title => '账号';

	/// zh-CN: '各平台的登录状态，凭证只存本机。'
	String get description => '各平台的登录状态，凭证只存本机。';

	/// zh-CN: '暂无支持登录的平台'
	String get empty => '暂无支持登录的平台';

	/// zh-CN: '已登录：{name}'
	String signedInAs({required Object name}) => '已登录：${name}';

	/// zh-CN: '扫码登录'
	String get qrLogin => '扫码登录';

	/// zh-CN: '导入 Cookie'
	String get cookieLogin => '导入 Cookie';

	/// zh-CN: '退出登录'
	String get signOut => '退出登录';

	/// zh-CN: '{site} 扫码登录'
	String qrDialogTitle({required Object site}) => '${site} 扫码登录';

	/// zh-CN: '打开{site}的手机客户端，扫描二维码并确认登录。'
	String qrHint({required Object site}) => '打开${site}的手机客户端，扫描二维码并确认登录。';

	/// zh-CN: '二维码已过期'
	String get qrExpired => '二维码已过期';

	/// zh-CN: '重新获取'
	String get qrRetry => '重新获取';

	/// zh-CN: '连接失败，正在重试…'
	String get qrPollingFailed => '连接失败，正在重试…';

	/// zh-CN: '{site} 导入 Cookie'
	String cookieDialogTitle({required Object site}) => '${site} 导入 Cookie';

	/// zh-CN: '粘贴已登录浏览器的 Cookie（形如 name=value; name2=value2）。'
	String get cookieDialogHint => '粘贴已登录浏览器的 Cookie（形如 name=value; name2=value2）。';

	/// zh-CN: '粘贴 Cookie 内容'
	String get cookieFieldHint => '粘贴 Cookie 内容';

	/// zh-CN: '登录成功'
	String get loginSuccess => '登录成功';

	/// zh-CN: '登录失败：{message}'
	String loginFailed({required Object message}) => '登录失败：${message}';

	/// zh-CN: '将清除本机保存的{site}登录凭证。'
	String signOutConfirmDesc({required Object site}) => '将清除本机保存的${site}登录凭证。';

	/// zh-CN: '已退出登录'
	String get signOutSuccess => '已退出登录';

	/// zh-CN: '退出登录失败'
	String get signOutFailed => '退出登录失败';

	/// zh-CN: '国内平台'
	String get groupDomestic => '国内平台';

	/// zh-CN: '海外平台'
	String get groupOverseas => '海外平台';

	/// zh-CN: '未设置'
	String get statusNone => '未设置';

	/// zh-CN: '无法读取，请重新粘贴 Cookie'
	String get statusUnreadable => '无法读取，请重新粘贴 Cookie';

	/// zh-CN: '正在核验…'
	String get verifying => '正在核验…';

	/// zh-CN: '登录已失效，请重新登录或更换 Cookie'
	String get statusRejected => '登录已失效，请重新登录或更换 Cookie';

	/// zh-CN: '已保存，暂时无法核验账号'
	String get statusCheckFailed => '已保存，暂时无法核验账号';

	/// zh-CN: '已保存'
	String get statusSaved => '已保存';

	/// zh-CN: '已保存，暂未用于请求'
	String get statusStoredUnused => '已保存，暂未用于请求';

	/// zh-CN: '预计 {time} 到期'
	String statusDouyuUntil({required Object time}) => '预计 ${time} 到期';

	/// zh-CN: '登录有效，到期前自动续期'
	String get statusDouyuAutoRenew => '登录有效，到期前自动续期';

	/// zh-CN: '登录态已过期，播放时自动续期'
	String get statusDouyuRenewsOnPlay => '登录态已过期，播放时自动续期';

	/// zh-CN: '登录态已失效，点按重新粘贴 Cookie'
	String get statusDouyuRepaste => '登录态已失效，点按重新粘贴 Cookie';

	/// zh-CN: '已清除：没有保存斗鱼登录'
	String get douyuCookieCleared => '已清除：没有保存斗鱼登录';

	/// zh-CN: '游客：Cookie 中没有会话令牌，点按重新粘贴'
	String get douyuCookieGuest => '游客：Cookie 中没有会话令牌，点按重新粘贴';

	/// zh-CN: '已保存续期凭据，还没有登录 Cookie'
	String get douyuPairOnly => '已保存续期凭据，还没有登录 Cookie';

	/// zh-CN: '登录有效'
	String get douyuCookieValidNoExpiry => '登录有效';

	/// zh-CN: '登录有效，凭 LTP0 到期前自动续期（预计 {time}）'
	String douyuCookieValidAutoRenew({required Object time}) => '登录有效，凭 LTP0 到期前自动续期（预计 ${time}）';

	/// zh-CN: '登录有效（预计 {time}），但未保存续期凭据'
	String douyuCookieValidRepaste({required Object time}) => '登录有效（预计 ${time}），但未保存续期凭据';

	/// zh-CN: '登录已过期，可在播放时自动续期（凭据到期于 {time}）'
	String douyuCookieRenewable({required Object time}) => '登录已过期，可在播放时自动续期（凭据到期于 ${time}）';

	/// zh-CN: '登录已失效（{time}），请重新粘贴 Cookie'
	String douyuCookieExpired({required Object time}) => '登录已失效（${time}），请重新粘贴 Cookie';

	/// zh-CN: '续期凭据'
	String get douyuRenewalTitle => '续期凭据';

	/// zh-CN: 'LTP0（长期密钥）'
	String get douyuLtp0Label => 'LTP0（长期密钥）';

	/// zh-CN: '粘贴 passport.douyu.com 请求里的 LTP0'
	String get douyuLtp0Hint => '粘贴 passport.douyu.com 请求里的 LTP0';

	/// zh-CN: 'dy_did（设备号）'
	String get douyuDidLabel => 'dy_did（设备号）';

	/// zh-CN: '登录所属设备的 dy_did'
	String get douyuDidHint => '登录所属设备的 dy_did';

	/// zh-CN: '立即续期'
	String get douyuRenewNow => '立即续期';

	/// zh-CN: '立刻验证续期是否可用。'
	String get douyuRenewNowDesc => '立刻验证续期是否可用。';

	/// zh-CN: '已抽出续期凭据，保留原有登录'
	String get douyuCredentialsAbsorbed => '已抽出续期凭据，保留原有登录';

	/// zh-CN: '已保存续期凭据（斗鱼登录 Cookie 仍需单独粘贴）'
	String get douyuCredentialsOnly => '已保存续期凭据（斗鱼登录 Cookie 仍需单独粘贴）';

	/// zh-CN: '请先填写带登录的 Cookie 再续期'
	String get douyuRenewNoCookie => '请先填写带登录的 Cookie 再续期';

	/// zh-CN: '缺少 LTP0 或 dy_did，无法续期'
	String get douyuRenewNoCredentials => '缺少 LTP0 或 dy_did，无法续期';

	/// zh-CN: '这段 Cookie 里没有会话令牌，无法续期'
	String get douyuRenewNoSession => '这段 Cookie 里没有会话令牌，无法续期';

	/// zh-CN: '续期未返回新会话，登录保持不变'
	String get douyuRenewNoChange => '续期未返回新会话，登录保持不变';

	/// zh-CN: '已续期，预计 {time} 到期'
	String douyuRenewOk({required Object time}) => '已续期，预计 ${time} 到期';

	/// zh-CN: '续期失败，请稍后再试'
	String get douyuRenewFailed => '续期失败，请稍后再试';

	/// zh-CN: '聊天身份：{login}'
	String statusTwitchChat({required Object login}) => '聊天身份：${login}';

	/// zh-CN: '已保存，但 Cookie 里没有聊天身份'
	String get statusTwitchNoChat => '已保存，但 Cookie 里没有聊天身份';

	/// zh-CN: '账号 ID：{uid}'
	String statusHuyaUid({required Object uid}) => '账号 ID：${uid}';

	/// zh-CN: '已保存，但 Cookie 里没有账号 ID'
	String get statusHuyaNoUid => '已保存，但 Cookie 里没有账号 ID';

	/// zh-CN: 'B 站登录已失效，已自动退出登录'
	String get bilibiliLoginExpired => 'B 站登录已失效，已自动退出登录';

	/// zh-CN: '已记住的账号'
	String get savedAccounts => '已记住的账号';

	/// zh-CN: '最多记住 {count} 个，只加密存在本机，删除即清除。'
	String savedAccountsNote({required Object count}) => '最多记住 ${count} 个，只加密存在本机，删除即清除。';

	/// zh-CN: 'UID {uid}'
	String accountUid({required Object uid}) => 'UID ${uid}';

	/// zh-CN: '当前账号'
	String get accountCurrent => '当前账号';

	/// zh-CN: '添加账号'
	String get addAccount => '添加账号';

	/// zh-CN: '扫码登录另一个账号，现在的账号会留在这里'
	String get addAccountHint => '扫码登录另一个账号，现在的账号会留在这里';

	/// zh-CN: '已记住 {count} 个，再添加会删掉最久没用的那个'
	String addAccountFull({required Object count}) => '已记住 ${count} 个，再添加会删掉最久没用的那个';

	/// zh-CN: '已记住 {count} 个账号，再登录会删掉最久没用的。继续？'
	String addFullConfirmDesc({required Object count}) => '已记住 ${count} 个账号，再登录会删掉最久没用的。继续？';

	/// zh-CN: '切换'
	String get switchAccount => '切换';

	/// zh-CN: '切换账号'
	String get switchTitle => '切换账号';

	/// zh-CN: '切换到“{name}”？在看的直播间会重连弹幕。'
	String switchConfirmDesc({required Object name}) => '切换到“${name}”？在看的直播间会重连弹幕。';

	/// zh-CN: '已切换到“{name}”'
	String switchedSuccess({required Object name}) => '已切换到“${name}”';

	/// zh-CN: '删除这个账号'
	String get forgetAccount => '删除这个账号';

	/// zh-CN: '删除账号'
	String get forgetTitle => '删除账号';

	/// zh-CN: '删除本机“{name}”的登录信息？之后需要重新登录。'
	String forgetConfirmDesc({required Object name}) => '删除本机“${name}”的登录信息？之后需要重新登录。';

	/// zh-CN: '已删除“{name}”'
	String forgottenSuccess({required Object name}) => '已删除“${name}”';

	/// zh-CN: '保存失败：本机加密存储出错'
	String get accountsSaveFailed => '保存失败：本机加密存储出错';

	/// zh-CN: '扫不了？'
	String get qrCannotScan => '扫不了？';

	/// zh-CN: '网页登录（短信、密码）'
	String get webLogin => '网页登录（短信、密码）';

	/// zh-CN: '填写 Cookie'
	String get pasteCookieEntry => '填写 Cookie';

	/// zh-CN: '哔哩哔哩 网页登录'
	String get webLoginTitle => '哔哩哔哩 网页登录';

	/// zh-CN: '在页面里登录（短信或密码）'
	String get webLoginSignInOnPage => '在页面里登录（短信或密码）';

	/// zh-CN: '已回到主站，正在读取登录状态…'
	String get webLoginReading => '已回到主站，正在读取登录状态…';

	/// zh-CN: '网页登录未成功'
	String get webLoginFailed => '网页登录未成功';

	/// zh-CN: '这台设备没有可用的内置浏览器'
	String get webLoginUnavailable => '这台设备没有可用的内置浏览器';

	/// zh-CN: '请改用扫码登录，或粘贴浏览器 Cookie。'
	String get webLoginUnavailableDesc => '请改用扫码登录，或粘贴浏览器 Cookie。';

	/// zh-CN: '{site} 暂未接入登录方式'
	String noLoginMethod({required Object site}) => '${site} 暂未接入登录方式';

	/// zh-CN: '{site} Cookie'
	String cookiePageTitle({required Object site}) => '${site} Cookie';

	/// zh-CN: 'Cookie'
	String get cookieSection => 'Cookie';

	/// zh-CN: '如何获取 Cookie'
	String get cookieHowToTitle => '如何获取 Cookie';

	/// zh-CN: '打开 {site} 官网'
	String openSiteWebsite({required Object site}) => '打开 ${site} 官网';

	/// zh-CN: '没有打开系统浏览器'
	String get browserNotOpened => '没有打开系统浏览器';

	/// zh-CN: '粘贴'
	String get paste => '粘贴';

	/// zh-CN: '清空'
	String get clearInput => '清空';

	/// zh-CN: '重新核验'
	String get recheck => '重新核验';

	/// zh-CN: '粘贴的内容不像 Cookie，需要 name=value 的形式'
	String get cookieInvalid => '粘贴的内容不像 Cookie，需要 name=value 的形式';

	/// zh-CN: '这段 Cookie 没有登录或已失效，未保存'
	String get cookieRejected => '这段 Cookie 没有登录或已失效，未保存';

	/// zh-CN: 'Cookie 已保存在本机'
	String get cookieSavedLocal => 'Cookie 已保存在本机';

	/// zh-CN: '已保存，登录为 {name}'
	String cookieSavedAs({required Object name}) => '已保存，登录为 ${name}';

	/// zh-CN: '剪贴板是空的'
	String get clipboardEmpty => '剪贴板是空的';

	/// zh-CN: '舍弃 Cookie 修改？'
	String get discardTitle => '舍弃 Cookie 修改？';

	/// zh-CN: '这些修改还没有保存，离开后会丢失。'
	String get discardDesc => '这些修改还没有保存，离开后会丢失。';

	/// zh-CN: '舍弃'
	String get discard => '舍弃';

	/// zh-CN: '继续编辑'
	String get keepEditing => '继续编辑';

	/// zh-CN: 'Cookie 只加密存在本机，不上传；公用设备请离开前退出。'
	String get cookiePrivacy => 'Cookie 只加密存在本机，不上传；公用设备请离开前退出。';

	/// zh-CN: '保存：Ctrl + S（macOS 为 ⌘ + S）'
	String get cookieSaveShortcut => '保存：Ctrl + S（macOS 为 ⌘ + S）';
}

// Path: areas
class Translations$areas$zh_CN {
	Translations$areas$zh_CN.internal(this._root);

	final Translations _root; // ignore: unused_field

	// Translations

	/// zh-CN: '全部分区'
	String get allAreas => '全部分区';

	/// zh-CN: '该平台没有分区'
	String get noAreas => '该平台没有分区';

	/// zh-CN: '平台分区'
	String get viewPlatform => '平台分区';

	/// zh-CN: '关注分区'
	String get viewFollowed => '关注分区';

	/// zh-CN: '还没有关注的分区'
	String get followedEmpty => '还没有关注的分区';

	/// zh-CN: '在分区卡片上右键或长按，选择关注即可'
	String get followedEmptyHint => '在分区卡片上右键或长按，选择关注即可';

	/// zh-CN: '没有可浏览的平台'
	String get noPlatforms => '没有可浏览的平台';

	/// zh-CN: '取消关注'
	String get unfollow => '取消关注';

	/// zh-CN: '已取消关注分区'
	String get unfollowedDone => '已取消关注分区';

	/// zh-CN: '全部分类'
	String get categoryAll => '全部分类';

	/// zh-CN: '分区分类'
	String get categoriesFilter => '分区分类';

	/// zh-CN: '图标在上'
	String get iconTop => '图标在上';

	/// zh-CN: '图标在左'
	String get iconLeft => '图标在左';

	/// zh-CN: '进入分区'
	String get open => '进入分区';

	/// zh-CN: '关注分区'
	String get follow => '关注分区';

	/// zh-CN: '搜索分区'
	String get searchHint => '搜索分区';

	/// zh-CN: '搜索'
	String get search => '搜索';

	/// zh-CN: '在 {platform} 中搜索分区“{query}”'
	String searchAt({required Object platform, required Object query}) => '在 ${platform} 中搜索分区“${query}”';

	/// zh-CN: '没有匹配的分区'
	String get searchEmpty => '没有匹配的分区';

	/// zh-CN: '这个分区暂时没有直播间'
	String get roomsEmptyTitle => '这个分区暂时没有直播间';

	/// zh-CN: '换个分区，或稍后再来看看。'
	String get roomsEmptyDescription => '换个分区，或稍后再来看看。';

	/// zh-CN: '返回浏览'
	String get backToBrowse => '返回浏览';

	/// zh-CN: '{count: int} 个分区'
	String areaCount({required int count}) => '${count} 个分区';

	/// zh-CN: '已隐藏 {count: int} 个不能播放的直播（付费、加密、仅限 App 等）'
	String hiddenUnplayable({required int count}) => '已隐藏 ${count} 个不能播放的直播（付费、加密、仅限 App 等）';

	/// zh-CN: '分区信息没有送达，返回后重新进入试试。'
	String get openFailedDesc => '分区信息没有送达，返回后重新进入试试。';

	/// zh-CN: '平台已停止服务'
	String get retiredAreaTitle => '平台已停止服务';

	/// zh-CN: '该分区所属平台已停止服务，关注的分区无法再打开。可以从下方取消关注。'
	String get retiredAreaDesc => '该分区所属平台已停止服务，关注的分区无法再打开。可以从下方取消关注。';

	/// zh-CN: '该平台暂不支持分区浏览'
	String get areaNoCapability => '该平台暂不支持分区浏览';

	/// zh-CN: '关注操作失败'
	String get followFailed => '关注操作失败';
}

// Path: backup
class Translations$backup$zh_CN {
	Translations$backup$zh_CN.internal(this._root);

	final Translations _root; // ignore: unused_field

	// Translations

	/// zh-CN: '备份与恢复'
	String get title => '备份与恢复';

	/// zh-CN: '本地备份'
	String get localSection => '本地备份';

	/// zh-CN: '备份位置'
	String get folderSection => '备份位置';

	/// zh-CN: '当前数据'
	String get summaryTitle => '当前数据';

	/// zh-CN: '还没有可备份的数据'
	String get summaryEmpty => '还没有可备份的数据';

	/// zh-CN: '没有可备份的数据'
	String get exportEmpty => '没有可备份的数据';

	/// zh-CN: '导入备份'
	String get importTitle => '导入备份';

	/// zh-CN: '恢复完成；窗口尺寸等少数项重启生效'
	String get importDone => '恢复完成；窗口尺寸等少数项重启生效';

	/// zh-CN: '这不是有效的备份内容'
	String get importBadData => '这不是有效的备份内容';

	/// zh-CN: '导入失败'
	String get importFailed => '导入失败';

	/// zh-CN: '关注 {follows} · 历史 {history} · 分区 {areas} · 录制 {recordings} · 设置 {settings} 项'
	String summary({required Object follows, required Object history, required Object areas, required Object recordings, required Object settings}) => '关注 ${follows} · 历史 ${history} · 分区 ${areas} · 录制 ${recordings} · 设置 ${settings} 项';

	/// zh-CN: 'WebDAV 账号'
	String get webdavAccounts => 'WebDAV 账号';

	/// zh-CN: '添加账号'
	String get webdavAddAccount => '添加账号';

	/// zh-CN: '编辑账号'
	String get webdavEditAccount => '编辑账号';

	/// zh-CN: '账号名称'
	String get webdavAccountName => '账号名称';

	/// zh-CN: '留空则使用服务器主机名'
	String get webdavAccountNameHint => '留空则使用服务器主机名';

	/// zh-CN: '还没有 WebDAV 账号'
	String get webdavNoAccounts => '还没有 WebDAV 账号';

	/// zh-CN: '添加服务器后即可上传备份或恢复。'
	String get webdavNoAccountsDesc => '添加服务器后即可上传备份或恢复。';

	/// zh-CN: '删除“{name}”账号？'
	String webdavAccountDeleteTitle({required Object name}) => '删除“${name}”账号？';

	/// zh-CN: '只删本机的地址与密码，服务器文件不动。'
	String get webdavAccountDeleteDesc => '只删本机的地址与密码，服务器文件不动。';

	/// zh-CN: '账号已删除'
	String get webdavAccountDeleted => '账号已删除';

	/// zh-CN: '刷新'
	String get webdavRefresh => '刷新';

	/// zh-CN: '根目录'
	String get webdavRoot => '根目录';

	/// zh-CN: '新建文件夹'
	String get webdavNewFolder => '新建文件夹';

	/// zh-CN: '文件夹名称'
	String get webdavNewFolderName => '文件夹名称';

	/// zh-CN: '文件夹已创建'
	String get webdavFolderCreated => '文件夹已创建';

	/// zh-CN: '打开文件夹'
	String get webdavEnterFolder => '打开文件夹';

	/// zh-CN: '删除服务器上的这个文件夹及其中的全部内容。'
	String get webdavDeleteFolderDesc => '删除服务器上的这个文件夹及其中的全部内容。';

	/// zh-CN: '填地址与账号；密码只存本机安全存储。'
	String get webdavConfigDescription => '填地址与账号；密码只存本机安全存储。';

	/// zh-CN: '服务器地址'
	String get webdavUrl => '服务器地址';

	/// zh-CN: 'https://dav.jianguoyun.com/dav/'
	String get webdavUrlHint => 'https://dav.jianguoyun.com/dav/';

	/// zh-CN: '用户名'
	String get webdavUser => '用户名';

	/// zh-CN: '账号，可留空'
	String get webdavUserHint => '账号，可留空';

	/// zh-CN: '密码'
	String get webdavPassword => '密码';

	/// zh-CN: '留空则保持不变'
	String get webdavPasswordHint => '留空则保持不变';

	/// zh-CN: '已保存在安全存储'
	String get webdavPasswordKeep => '已保存在安全存储';

	/// zh-CN: '请先填写服务器地址'
	String get webdavUrlMissing => '请先填写服务器地址';

	/// zh-CN: 'WebDAV 配置已保存'
	String get webdavSaved => 'WebDAV 配置已保存';

	/// zh-CN: '测试连接'
	String get webdavTest => '测试连接';

	/// zh-CN: '连接成功'
	String get webdavTestOk => '连接成功';

	/// zh-CN: '上传备份'
	String get webdavUpload => '上传备份';

	/// zh-CN: '已上传 {file}'
	String webdavUploadDone({required Object file}) => '已上传 ${file}';

	/// zh-CN: '认证失败，请检查用户名或密码'
	String get webdavAuthFailed => '认证失败，请检查用户名或密码';

	/// zh-CN: '服务器上还没有备份文件'
	String get webdavNotFound => '服务器上还没有备份文件';

	/// zh-CN: '网络错误，请检查地址或代理'
	String get webdavNetworkFailed => '网络错误，请检查地址或代理';

	/// zh-CN: '服务器返回错误（{status}）'
	String webdavServerFailed({required Object status}) => '服务器返回错误（${status}）';

	/// zh-CN: '操作失败'
	String get webdavFailed => '操作失败';

	/// zh-CN: '另一项操作正在进行'
	String get busy => '另一项操作正在进行';

	/// zh-CN: '选择备份文件夹'
	String get folderPickTitle => '选择备份文件夹';

	/// zh-CN: '备份文件夹'
	String get folderTitle => '备份文件夹';

	/// zh-CN: '默认文件夹'
	String get folderDefault => '默认文件夹';

	/// zh-CN: '正在获取…'
	String get folderLoading => '正在获取…';

	/// zh-CN: '恢复默认文件夹'
	String get folderReset => '恢复默认文件夹';

	/// zh-CN: '打开备份文件夹'
	String get folderOpen => '打开备份文件夹';

	/// zh-CN: '备份文件夹不可写，请换一个'
	String get folderUnwritable => '备份文件夹不可写，请换一个';

	/// zh-CN: '保存备份文件夹失败'
	String get folderSaveFailed => '保存备份文件夹失败';

	/// zh-CN: '无法打开备份文件夹'
	String get openFolderFailed => '无法打开备份文件夹';

	/// zh-CN: '创建备份'
	String get createTitle => '创建备份';

	/// zh-CN: '选择写入备份的内容：关注、历史、分区、录制与设置。'
	String get createDescription => '选择写入备份的内容：关注、历史、分区、录制与设置。';

	/// zh-CN: '创建关注备份'
	String get createFollowsTitle => '创建关注备份';

	/// zh-CN: '只备份关注的房间与分区。'
	String get createFollowsDescription => '只备份关注的房间与分区。';

	/// zh-CN: '已创建 {name: String}'
	String createDone({required String name}) => '已创建 ${name}';

	/// zh-CN: '创建备份失败'
	String get createFailed => '创建备份失败';

	/// zh-CN: '备份文件'
	String get filesSection => '备份文件';

	/// zh-CN: '{count: int} 个备份文件'
	String filesCount({required int count}) => '${count} 个备份文件';

	/// zh-CN: '文件夹里还没有备份文件'
	String get filesEmpty => '文件夹里还没有备份文件';

	/// zh-CN: '读取备份文件夹失败'
	String get filesFailed => '读取备份文件夹失败';

	/// zh-CN: '检查文件夹是否存在且可读，点击重试。'
	String get filesFailedHint => '检查文件夹是否存在且可读，点击重试。';

	/// zh-CN: '{time: String} · {size: String} · {kind: String}'
	String fileMeta({required String time, required String size, required String kind}) => '${time} · ${size} · ${kind}';

	/// zh-CN: '完整备份'
	String get kindFull => '完整备份';

	/// zh-CN: '仅关注'
	String get kindFollows => '仅关注';

	/// zh-CN: '删除备份文件'
	String get fileDelete => '删除备份文件';

	/// zh-CN: '恢复这个备份？'
	String get restoreConfirmTitle => '恢复这个备份？';

	/// zh-CN: '恢复失败'
	String get restoreFailed => '恢复失败';

	/// zh-CN: '这个备份里没有数据'
	String get restoreEmptyDocument => '这个备份里没有数据';

	/// zh-CN: '正在录制或处理结果，先结束再恢复'
	String get restoreRecordingsBusy => '正在录制或处理结果，先结束再恢复';

	/// zh-CN: '已有一个恢复正在进行，请等它完成后再试'
	String get restoreBusy => '已有一个恢复正在进行，请等它完成后再试';

	/// zh-CN: '删除这个备份文件？'
	String get deleteConfirmTitle => '删除这个备份文件？';

	/// zh-CN: '{name: String} 将被永久删除。'
	String deleteConfirmDesc({required String name}) => '${name} 将被永久删除。';

	/// zh-CN: '备份文件已删除'
	String get deleteDone => '备份文件已删除';

	/// zh-CN: '删除备份文件失败'
	String get deleteFileFailed => '删除备份文件失败';

	/// zh-CN: '上一级'
	String get webdavUp => '上一级';

	/// zh-CN: '这个目录没有文件'
	String get webdavEmpty => '这个目录没有文件';

	/// zh-CN: '无法读取服务器目录'
	String get webdavLoadFailed => '无法读取服务器目录';

	/// zh-CN: '恢复'
	String get webdavRestore => '恢复';

	/// zh-CN: '已恢复服务器备份'
	String get webdavRestored => '已恢复服务器备份';

	/// zh-CN: '删除服务器文件“{name: String}”？'
	String webdavDeleteTitle({required String name}) => '删除服务器文件“${name}”？';

	/// zh-CN: '只删除服务器上的这个文件，本机数据不受影响。'
	String get webdavDeleteDesc => '只删除服务器上的这个文件，本机数据不受影响。';

	/// zh-CN: '已删除服务器文件'
	String get webdavDeleted => '已删除服务器文件';

	/// zh-CN: '文件名不能为空'
	String get webdavUploadInvalid => '文件名不能为空';

	/// zh-CN: '切换账号'
	String get webdavSwitchAccount => '切换账号';

	/// zh-CN: '管理账号'
	String get webdavManageAccounts => '管理账号';

	/// zh-CN: '上传文件'
	String get webdavUploadFile => '上传文件';

	/// zh-CN: '已上传 {count: int} 个文件'
	String webdavUploadFilesDone({required int count}) => '已上传 ${count} 个文件';

	/// zh-CN: '上传关注备份'
	String get webdavUploadFollows => '上传关注备份';

	/// zh-CN: '下载到本机'
	String get webdavDownloadToLocal => '下载到本机';

	/// zh-CN: '已保存 {file: String}'
	String webdavSavedToDevice({required String file}) => '已保存 ${file}';

	/// zh-CN: '重命名'
	String get webdavRename => '重命名';

	/// zh-CN: '重命名“{name: String}”'
	String webdavRenameTitle({required String name}) => '重命名“${name}”';

	/// zh-CN: '已重命名'
	String get webdavRenamed => '已重命名';

	/// zh-CN: '移动到…'
	String get webdavMove => '移动到…';

	/// zh-CN: '移动“{name: String}”'
	String webdavMoveTitle({required String name}) => '移动“${name}”';

	/// zh-CN: '移到此处'
	String get webdavMoveHere => '移到此处';

	/// zh-CN: '已移动'
	String get webdavMoved => '已移动';

	/// zh-CN: '不能把文件夹移动到自己里面'
	String get webdavMoveIntoItself => '不能把文件夹移动到自己里面';

	/// zh-CN: '已用 {used: String} · 共 {total: String}'
	String webdavQuota({required String used, required String total}) => '已用 ${used} · 共 ${total}';

	/// zh-CN: '定时自动备份…'
	String get webdavAutoMenu => '定时自动备份…';

	/// zh-CN: '计划'
	String get webdavAutoScheduleSection => '计划';

	/// zh-CN: '内容'
	String get webdavAutoContentSection => '内容';

	/// zh-CN: '状态'
	String get webdavAutoStatusSection => '状态';

	/// zh-CN: '应用运行时自动备份'
	String get webdavAutoEnabled => '应用运行时自动备份';

	/// zh-CN: '仅前台运行时检查并上传。'
	String get webdavAutoEnabledDesc => '仅前台运行时检查并上传。';

	/// zh-CN: '上传到账号'
	String get webdavAutoAccount => '上传到账号';

	/// zh-CN: '始终使用 WebDAV 网盘页当前选中的账号。'
	String get webdavAutoAccountDesc => '始终使用 WebDAV 网盘页当前选中的账号。';

	/// zh-CN: '还没有 WebDAV 账号，先添加一个。'
	String get webdavAutoAccountNone => '还没有 WebDAV 账号，先添加一个。';

	/// zh-CN: '备份间隔'
	String get webdavAutoInterval => '备份间隔';

	/// zh-CN: '每 {hours: int} 小时'
	String webdavAutoIntervalHours({required int hours}) => '每 ${hours} 小时';

	/// zh-CN: '每 {days: int} 天'
	String webdavAutoIntervalDays({required int days}) => '每 ${days} 天';

	/// zh-CN: '远程文件夹'
	String get webdavAutoFolder => '远程文件夹';

	/// zh-CN: '账号根目录下的相对路径，如 backup/pure_live。'
	String get webdavAutoFolderDesc => '账号根目录下的相对路径，如 backup/pure_live。';

	/// zh-CN: '相对路径不能为空，也不能含 . 或 ..'
	String get webdavAutoFolderInvalid => '相对路径不能为空，也不能含 . 或 ..';

	/// zh-CN: '保留份数'
	String get webdavAutoKeep => '保留份数';

	/// zh-CN: '保留最近 {count: int} 份'
	String webdavAutoKeepValue({required int count}) => '保留最近 ${count} 份';

	/// zh-CN: '只清理含 auto 的自动备份，手动上传永不删除。'
	String get webdavAutoKeepDesc => '只清理含 auto 的自动备份，手动上传永不删除。';

	/// zh-CN: '备份内容'
	String get webdavAutoScope => '备份内容';

	/// zh-CN: '全部数据'
	String get webdavAutoScopeAll => '全部数据';

	/// zh-CN: '仅关注'
	String get webdavAutoScopeFollows => '仅关注';

	/// zh-CN: '包含账号凭据'
	String get webdavAutoSecrets => '包含账号凭据';

	/// zh-CN: 'Cookie 与 WebDAV 密码会明文写进上传的文件。'
	String get webdavAutoSecretsDesc => 'Cookie 与 WebDAV 密码会明文写进上传的文件。';

	/// zh-CN: '先在备份首页打开「备份与同步时包含账号凭据」。'
	String get webdavAutoSecretsGated => '先在备份首页打开「备份与同步时包含账号凭据」。';

	/// zh-CN: '仅关注备份不包含账号凭据。'
	String get webdavAutoSecretsFollows => '仅关注备份不包含账号凭据。';

	/// zh-CN: '上次成功'
	String get webdavAutoLastSuccess => '上次成功';

	/// zh-CN: '还没有成功备份过'
	String get webdavAutoNever => '还没有成功备份过';

	/// zh-CN: '下次检查'
	String get webdavAutoNextDue => '下次检查';

	/// zh-CN: '下次前台检查时上传'
	String get webdavAutoDueNow => '下次前台检查时上传';

	/// zh-CN: '已关闭'
	String get webdavAutoOff => '已关闭';

	/// zh-CN: '连续失败 {count: int} 次，{time: String} 后重试'
	String webdavAutoFailures({required int count, required String time}) => '连续失败 ${count} 次，${time} 后重试';

	/// zh-CN: '立即备份'
	String get webdavAutoRunNow => '立即备份';

	/// zh-CN: '不等间隔，马上上传一份到远程文件夹。'
	String get webdavAutoRunNowDesc => '不等间隔，马上上传一份到远程文件夹。';

	/// zh-CN: '正在上传…'
	String get webdavAutoRunning => '正在上传…';

	/// zh-CN: '已自动备份到 WebDAV：{file: String}'
	String webdavAutoUploaded({required String file}) => '已自动备份到 WebDAV：${file}';

	/// zh-CN: 'WebDAV 自动备份失败：{reason: String}'
	String webdavAutoFailed({required String reason}) => 'WebDAV 自动备份失败：${reason}';

	/// zh-CN: '没有可备份的数据，这次没有上传'
	String get webdavAutoNothing => '没有可备份的数据，这次没有上传';

	/// zh-CN: '关注房间'
	String get sectionFollows => '关注房间';

	/// zh-CN: '关注的主播与房间、标签。'
	String get sectionFollowsDesc => '关注的主播与房间、标签。';

	/// zh-CN: '关注分区'
	String get sectionAreaFollows => '关注分区';

	/// zh-CN: '关注的直播分区。'
	String get sectionAreaFollowsDesc => '关注的直播分区。';

	/// zh-CN: '观看历史'
	String get sectionHistory => '观看历史';

	/// zh-CN: '看过的房间与时间。'
	String get sectionHistoryDesc => '看过的房间与时间。';

	/// zh-CN: '录制任务'
	String get sectionRecordings => '录制任务';

	/// zh-CN: '录制任务的设置；进行中的任务恢复后变为等待。'
	String get sectionRecordingsDesc => '录制任务的设置；进行中的任务恢复后变为等待。';

	/// zh-CN: '设置'
	String get sectionSettings => '设置';

	/// zh-CN: '外观、播放、弹幕、导航等偏好。'
	String get sectionSettingsDesc => '外观、播放、弹幕、导航等偏好。';

	/// zh-CN: 'IPTV 设置'
	String get sectionIptv => 'IPTV 设置';

	/// zh-CN: '播放列表、分组、节目单源与频道映射。'
	String get sectionIptvDesc => '播放列表、分组、节目单源与频道映射。';

	/// zh-CN: '多画面布局'
	String get sectionMultiview => '多画面布局';

	/// zh-CN: '多画面的布局与各格子里的房间。'
	String get sectionMultiviewDesc => '多画面的布局与各格子里的房间。';

	/// zh-CN: '账号凭据'
	String get sectionSecrets => '账号凭据';

	/// zh-CN: '平台 Cookie、WebDAV 密码等，明文写入。'
	String get sectionSecretsDesc => '平台 Cookie、WebDAV 密码等，明文写入。';

	/// zh-CN: '{name: String} {count: int}'
	String sectionCount({required String name, required int count}) => '${name} ${count}';

	/// zh-CN: '全选'
	String get pickAll => '全选';

	/// zh-CN: '清空'
	String get pickNone => '清空';

	/// zh-CN: '{count: int} 项'
	String pickCount({required int count}) => '${count} 项';

	/// zh-CN: '选择要备份的内容'
	String get pickCreateTitle => '选择要备份的内容';

	/// zh-CN: '选择要上传的内容'
	String get pickUploadTitle => '选择要上传的内容';

	/// zh-CN: '从 {name: String} 恢复哪些内容'
	String pickRestoreTitle({required String name}) => '从 ${name} 恢复哪些内容';

	/// zh-CN: '勾选项先清空本机再写入；未勾选不动。'
	String get pickRestoreNote => '勾选项先清空本机再写入；未勾选不动。';

	/// zh-CN: '敏感数据'
	String get secretsSection => '敏感数据';

	/// zh-CN: '备份与同步时包含账号凭据'
	String get secretsSwitchTitle => '备份与同步时包含账号凭据';

	/// zh-CN: '关闭时备份、上传与同步都不带 Cookie 与密码。'
	String get secretsSwitchDescription => '关闭时备份、上传与同步都不带 Cookie 与密码。';

	/// zh-CN: '备份方式'
	String get methodsSection => '备份方式';

	/// zh-CN: '帮助与管理'
	String get moreSection => '帮助与管理';

	late final Translations$backup$preview$zh_CN preview = Translations$backup$preview$zh_CN.internal(_root);
	late final Translations$backup$webdavHelp$zh_CN webdavHelp = Translations$backup$webdavHelp$zh_CN.internal(_root);
	late final Translations$backup$cloud$zh_CN cloud = Translations$backup$cloud$zh_CN.internal(_root);

	/// zh-CN: '这里没有子文件夹'
	String get webdavNoFolders => '这里没有子文件夹';
}

// Path: bilimusic
class Translations$bilimusic$zh_CN {
	Translations$bilimusic$zh_CN.internal(this._root);

	final Translations _root; // ignore: unused_field

	// Translations

	/// zh-CN: 'B站音乐'
	String get title => 'B站音乐';

	/// zh-CN: '发现与搜索 Bilibili 音乐视频并按音频优先播放，支持推荐榜单、B 站收藏夹同步、分 P 展开、字幕与 LRCLIB 歌词、音效与离线下载。'
	String get description => '发现与搜索 Bilibili 音乐视频并按音频优先播放，支持推荐榜单、B 站收藏夹同步、分 P 展开、字幕与 LRCLIB 歌词、音效与离线下载。';

	/// zh-CN: '发现'
	String get navSearch => '发现';

	/// zh-CN: '歌单'
	String get navSonglists => '歌单';

	/// zh-CN: '最近播放'
	String get navRecent => '最近播放';

	/// zh-CN: '下载'
	String get navDownloads => '下载';

	/// zh-CN: '本地音乐'
	String get navLocal => '本地音乐';

	/// zh-CN: '搜索 B 站音乐、歌手、合集或 BV 号'
	String get searchHint => '搜索 B 站音乐、歌手、合集或 BV 号';

	/// zh-CN: '搜索历史'
	String get searchHistory => '搜索历史';

	/// zh-CN: '清空'
	String get searchHistoryClear => '清空';

	/// zh-CN: '删除「{word}」'
	String searchHistoryRemove({required Object word}) => '删除「${word}」';

	/// zh-CN: '搜索筛选'
	String get searchFilterTitle => '搜索筛选';

	/// zh-CN: '输入关键词开始搜歌'
	String get searchEmpty => '输入关键词开始搜歌';

	/// zh-CN: '支持搜索 Bilibili 视频、音频合集与多 P 分集，自动按音频流播放。'
	String get searchEmptyDescription => '支持搜索 Bilibili 视频、音频合集与多 P 分集，自动按音频流播放。';

	/// zh-CN: '搜索失败'
	String get searchFailed => '搜索失败';

	/// zh-CN: '加载失败'
	String get loadFailed => '加载失败';

	/// zh-CN: '加载更多'
	String get loadMore => '加载更多';

	/// zh-CN: '收藏到我喜欢的'
	String get collect => '收藏到我喜欢的';

	/// zh-CN: '已取消收藏'
	String get favorited => '已取消收藏';

	/// zh-CN: '已加入我喜欢的'
	String get collected => '已加入我喜欢的';

	/// zh-CN: '已将 {count: int} 个分 P 加入我喜欢的'
	String addedParts({required int count}) => '已将 ${count} 个分 P 加入我喜欢的';

	/// zh-CN: '添加到歌单'
	String get addToPlaylist => '添加到歌单';

	/// zh-CN: '还没有可放入的歌单'
	String get playlistsEmptyTitle => '还没有可放入的歌单';

	/// zh-CN: '已添加 {count: int} 首到歌单'
	String addedTo({required int count}) => '已添加 ${count} 首到歌单';

	/// zh-CN: '歌曲已在该歌单中'
	String get alreadyInList => '歌曲已在该歌单中';

	/// zh-CN: '我喜欢的'
	String get favorite => '我喜欢的';

	/// zh-CN: '歌单名称'
	String get playlistName => '歌单名称';

	/// zh-CN: '新建歌单'
	String get createPlaylist => '新建歌单';

	/// zh-CN: '歌单已创建'
	String get playlistCreated => '歌单已创建';

	/// zh-CN: '同名歌单已存在'
	String get playlistExists => '同名歌单已存在';

	/// zh-CN: '重命名歌单'
	String get renamePlaylist => '重命名歌单';

	/// zh-CN: '删除歌单'
	String get deletePlaylist => '删除歌单';

	/// zh-CN: '删除后无法恢复，歌曲本身不会受影响。'
	String get deletePlaylistDesc => '删除后无法恢复，歌曲本身不会受影响。';

	/// zh-CN: '共 {count: int} 首'
	String songCount({required int count}) => '共 ${count} 首';

	/// zh-CN: '播放全部'
	String get playAll => '播放全部';

	/// zh-CN: '歌单不存在或已被删除'
	String get playlistGone => '歌单不存在或已被删除';

	/// zh-CN: '这个歌单还没有歌曲'
	String get playlistEmpty => '这个歌单还没有歌曲';

	/// zh-CN: '在发现或搜索页点击收藏或添加到歌单即可加入。'
	String get playlistEmptyDescription => '在发现或搜索页点击收藏或添加到歌单即可加入。';

	/// zh-CN: '上移'
	String get moveUp => '上移';

	/// zh-CN: '下移'
	String get moveDown => '下移';

	/// zh-CN: '移出歌单'
	String get removeSong => '移出歌单';

	/// zh-CN: '清空记录'
	String get recentClear => '清空记录';

	/// zh-CN: '清空最近播放？'
	String get recentClearTitle => '清空最近播放？';

	/// zh-CN: '清空后将不再保留播放进度记录。'
	String get recentClearDesc => '清空后将不再保留播放进度记录。';

	/// zh-CN: '还没有播放记录'
	String get recentEmpty => '还没有播放记录';

	/// zh-CN: '播放过的歌曲会按时间记录在这里，点击即可从上次进度继续。'
	String get recentEmptyDescription => '播放过的歌曲会按时间记录在这里，点击即可从上次进度继续。';

	/// zh-CN: '上次听到 {time}'
	String resumeFrom({required Object time}) => '上次听到 ${time}';

	/// zh-CN: '{count: int} 首'
	String songsCount({required int count}) => '${count} 首';

	/// zh-CN: '榜单'
	String get navCharts => '榜单';

	/// zh-CN: '电台'
	String get navRadio => '电台';

	/// zh-CN: '热歌排行'
	String get chartsHeading => '热歌排行';

	/// zh-CN: 'B 站音乐区最热曲目 · 每日更新'
	String get chartsHint => 'B 站音乐区最热曲目 · 每日更新';

	/// zh-CN: '榜单暂时是空的，可刷新重取'
	String get chartsEmpty => '榜单暂时是空的，可刷新重取';

	/// zh-CN: '{count: int} P'
	String parts({required int count}) => '${count} P';

	/// zh-CN: '当前没有正在播放的歌曲'
	String get nothingPlaying => '当前没有正在播放的歌曲';

	/// zh-CN: '播放队列'
	String get queue => '播放队列';

	/// zh-CN: '该字幕轨道暂无内容'
	String get lyricsEmpty => '该字幕轨道暂无内容';

	/// zh-CN: '暂无可用歌词（可在设置中登录 B 站获取更多字幕或开启 LRCLIB 匹配）'
	String get lyricsNone => '暂无可用歌词（可在设置中登录 B 站获取更多字幕或开启 LRCLIB 匹配）';

	/// zh-CN: '该视频没有可用字幕；可在设置里开启 LRCLIB 匹配'
	String get lyricsNoSubtitle => '该视频没有可用字幕；可在设置里开启 LRCLIB 匹配';

	/// zh-CN: '该视频没有可用字幕，LRCLIB 也未匹配到这首歌的歌词'
	String get lyricsNoMatch => '该视频没有可用字幕，LRCLIB 也未匹配到这首歌的歌词';

	/// zh-CN: '播放失败'
	String get errorTitle => '播放失败';

	/// zh-CN: '正在加载音频流…'
	String get opening => '正在加载音频流…';

	/// zh-CN: '上一首'
	String get previous => '上一首';

	/// zh-CN: '下一首'
	String get next => '下一首';

	/// zh-CN: '顺序播放'
	String get modeSequential => '顺序播放';

	/// zh-CN: '列表循环'
	String get modeRepeatAll => '列表循环';

	/// zh-CN: '单曲循环'
	String get modeRepeatOne => '单曲循环';

	/// zh-CN: '随机播放'
	String get modeShuffle => '随机播放';

	/// zh-CN: '播放与音频'
	String get settingsPlaybackSection => '播放与音频';

	/// zh-CN: '播放模式'
	String get settingsDefaultPlayMode => '播放模式';

	/// zh-CN: '控制队列播放完当前曲目后的切歌方式，与播放栏保持同步。'
	String get settingsDefaultPlayModeDesc => '控制队列播放完当前曲目后的切歌方式，与播放栏保持同步。';

	/// zh-CN: '优先 DASH 音频流'
	String get settingsPreferDashAudio => '优先 DASH 音频流';

	/// zh-CN: '优先请求独立音频轨以节省流量；关闭时回退到合流地址。'
	String get settingsPreferDashAudioDesc => '优先请求独立音频轨以节省流量；关闭时回退到合流地址。';

	/// zh-CN: '在线播放音质'
	String get settingsAudioQuality => '在线播放音质';

	/// zh-CN: '偏好音质阶梯；若当前账号无权限或视频未提供该档位将自动降级并如实显示。'
	String get settingsAudioQualityDesc => '偏好音质阶梯；若当前账号无权限或视频未提供该档位将自动降级并如实显示。';

	/// zh-CN: '已下载曲目离线优先'
	String get settingsOfflineFirst => '已下载曲目离线优先';

	/// zh-CN: '播放时若本地存在已完成的下载文件，直接本地播放不消耗流量。'
	String get settingsOfflineFirstDesc => '播放时若本地存在已完成的下载文件，直接本地播放不消耗流量。';

	/// zh-CN: '启动时恢复播放队列'
	String get settingsQueueRestore => '启动时恢复播放队列';

	/// zh-CN: '重新打开应用时静默恢复上次的播放队列与进度位置。'
	String get settingsQueueRestoreDesc => '重新打开应用时静默恢复上次的播放队列与进度位置。';

	/// zh-CN: '断点续播'
	String get settingsResumePlayback => '断点续播';

	/// zh-CN: '从「最近播放」重新点播时，自动从上次停留的位置继续。'
	String get settingsResumePlaybackDesc => '从「最近播放」重新点播时，自动从上次停留的位置继续。';

	/// zh-CN: '字幕与歌词'
	String get settingsLyricsSection => '字幕与歌词';

	/// zh-CN: '自动加载歌词'
	String get settingsAutoLoadLyrics => '自动加载歌词';

	/// zh-CN: '播放时拉取视频关联字幕作为同步歌词显示在播放页与底部迷你栏。'
	String get settingsAutoLoadLyricsDesc => '播放时拉取视频关联字幕作为同步歌词显示在播放页与底部迷你栏。';

	/// zh-CN: '字幕轨道优先策略'
	String get settingsSubtitlePreference => '字幕轨道优先策略';

	/// zh-CN: '同一视频存在多条字幕时优先选用的轨道类型。'
	String get settingsSubtitlePreferenceDesc => '同一视频存在多条字幕时优先选用的轨道类型。';

	/// zh-CN: '无字幕时匹配 LRCLIB 歌词'
	String get settingsLyricFallback => '无字幕时匹配 LRCLIB 歌词';

	/// zh-CN: '当 B 站视频没有字幕时，尝试通过歌曲标题与 UP 主在 LRCLIB 检索同步歌词。'
	String get settingsLyricFallbackDesc => '当 B 站视频没有字幕时，尝试通过歌曲标题与 UP 主在 LRCLIB 检索同步歌词。';

	/// zh-CN: '人工中文字幕优先'
	String get subtitlePrefHumanZh => '人工中文字幕优先';

	/// zh-CN: 'AI 自动中文字幕优先'
	String get subtitlePrefAutoZh => 'AI 自动中文字幕优先';

	/// zh-CN: '使用站点默认首个字幕'
	String get subtitlePrefFirst => '使用站点默认首个字幕';

	/// zh-CN: '音效与均衡器'
	String get settingsEffectsSection => '音效与均衡器';

	/// zh-CN: '跟随 Music 音效配置'
	String get settingsFollowMusicEq => '跟随 Music 音效配置';

	/// zh-CN: '开启后共用 Music 模块的均衡器与效果链；关闭则使用 B 站音乐独立音效配置。'
	String get settingsFollowMusicEqDesc => '开启后共用 Music 模块的均衡器与效果链；关闭则使用 B 站音乐独立音效配置。';

	/// zh-CN: '离线下载'
	String get settingsDownloadSection => '离线下载';

	/// zh-CN: '默认下载音质'
	String get settingsDownloadQuality => '默认下载音质';

	/// zh-CN: '独立于在线播放音质，下载时按此偏好选择音轨（无权限时自动降级）。'
	String get settingsDownloadQualityDesc => '独立于在线播放音质，下载时按此偏好选择音轨（无权限时自动降级）。';

	/// zh-CN: '同时下载任务数'
	String get settingsDownloadConcurrent => '同时下载任务数';

	/// zh-CN: '限制并发下载通道数（1–5），避免触发限流。'
	String get settingsDownloadConcurrentDesc => '限制并发下载通道数（1–5），避免触发限流。';

	/// zh-CN: '下载时附带歌词文件'
	String get settingsDownloadWriteLyric => '下载时附带歌词文件';

	/// zh-CN: '若曲目有可用字幕或歌词，在同目录生成同名 .lrc 文件。'
	String get settingsDownloadWriteLyricDesc => '若曲目有可用字幕或歌词，在同目录生成同名 .lrc 文件。';

	/// zh-CN: '曲库与记录'
	String get settingsLibrarySection => '曲库与记录';

	/// zh-CN: '本地曲库概览'
	String get settingsLibrarySummary => '本地曲库概览';

	/// zh-CN: '共 {playlists: int} 个歌单、{songs: int} 首曲目、{recent: int} 条最近播放记录。'
	String settingsLibrarySummaryDesc({required int playlists, required int songs, required int recent}) => '共 ${playlists} 个歌单、${songs} 首曲目、${recent} 条最近播放记录。';

	/// zh-CN: '曲目'
	String get columnTitle => '曲目';

	/// zh-CN: 'UP 主'
	String get columnUploader => 'UP 主';

	/// zh-CN: '时长'
	String get columnDuration => '时长';

	/// zh-CN: '听见 B 站好音乐'
	String get discoverHeading => '听见 B 站好音乐';

	/// zh-CN: '返回发现'
	String get backToDiscover => '返回发现';

	/// zh-CN: '「{keyword: String}」共找到 {count: int} 条结果'
	String searchResultCount({required String keyword, required int count}) => '「${keyword}」共找到 ${count} 条结果';

	/// zh-CN: '华语金曲'
	String get tagPop => '华语金曲';

	/// zh-CN: '日系 ACG'
	String get tagAcg => '日系 ACG';

	/// zh-CN: '纯音乐'
	String get tagInstrumental => '纯音乐';

	/// zh-CN: '翻唱合集'
	String get tagCover => '翻唱合集';

	/// zh-CN: 'Lo-Fi 助眠'
	String get tagLofi => 'Lo-Fi 助眠';

	/// zh-CN: '现场 Live'
	String get tagLive => '现场 Live';

	/// zh-CN: '音乐区推荐'
	String get discoverRecommended => '音乐区推荐';

	/// zh-CN: '相关音乐电台'
	String get discoverRadio => '相关音乐电台';

	/// zh-CN: '基于「{title: String}」为你延伸'
	String discoverRadioFrom({required String title}) => '基于「${title}」为你延伸';

	/// zh-CN: '先播一首喜欢的歌，电台会自动推荐相似音乐'
	String get discoverRadioEmpty => '先播一首喜欢的歌，电台会自动推荐相似音乐';

	/// zh-CN: '换一批'
	String get discoverRefresh => '换一批';

	/// zh-CN: '综合排序'
	String get orderDefault => '综合排序';

	/// zh-CN: '播放最多'
	String get orderHot => '播放最多';

	/// zh-CN: '最新发布'
	String get orderNew => '最新发布';

	/// zh-CN: '收藏最多'
	String get orderFav => '收藏最多';

	/// zh-CN: '不限时长'
	String get durAll => '不限时长';

	/// zh-CN: '10 分钟内'
	String get durShort => '10 分钟内';

	/// zh-CN: '10–30 分钟'
	String get durMid => '10–30 分钟';

	/// zh-CN: '30–60 分钟'
	String get durLong => '30–60 分钟';

	/// zh-CN: '60 分钟以上'
	String get durExtra => '60 分钟以上';

	/// zh-CN: '下一首播放'
	String get playNext => '下一首播放';

	/// zh-CN: '加入队列末尾'
	String get enqueue => '加入队列末尾';

	/// zh-CN: '已添加到下一首播放'
	String get queuedNext => '已添加到下一首播放';

	/// zh-CN: '已加入播放队列'
	String get queuedTail => '已加入播放队列';

	/// zh-CN: '下载音频'
	String get download => '下载音频';

	/// zh-CN: '下载全部'
	String get downloadAll => '下载全部';

	/// zh-CN: '已加入下载队列'
	String get downloadQueued => '已加入下载队列';

	/// zh-CN: '已将 {count: int} 首加入下载队列'
	String downloadQueuedMany({required int count}) => '已将 ${count} 首加入下载队列';

	/// zh-CN: '所选歌曲已在下载队列'
	String get downloadQueuedNone => '所选歌曲已在下载队列';

	/// zh-CN: '这一分P没有可用的音频轨'
	String get partNoAudioTrack => '这一分P没有可用的音频轨';

	/// zh-CN: '没有拿到可播放的音频地址'
	String get audioUrlMissing => '没有拿到可播放的音频地址';

	/// zh-CN: '部分 B 站内容读取失败，列表可能不全'
	String get biliPartialFailed => '部分 B 站内容读取失败，列表可能不全';

	/// zh-CN: '离线'
	String get downloadedBadge => '离线';

	/// zh-CN: '暂无相关推荐'
	String get noRelated => '暂无相关推荐';

	/// zh-CN: '相关推荐加载失败'
	String get relatedFailed => '相关推荐加载失败';

	/// zh-CN: '本地歌单'
	String get localPlaylists => '本地歌单';

	/// zh-CN: '我的 B 站'
	String get biliCollections => '我的 B 站';

	/// zh-CN: '创建的收藏夹'
	String get biliFavCreated => '创建的收藏夹';

	/// zh-CN: '订阅的收藏夹'
	String get biliFavCollected => '订阅的收藏夹';

	/// zh-CN: '稍后再看'
	String get biliWatchLater => '稍后再看';

	/// zh-CN: '投稿合集'
	String get biliSpaceCollections => '投稿合集';

	/// zh-CN: '登录 B 站账号后，可浏览并导入你的收藏夹、稍后再看与合集'
	String get biliLoginRequired => '登录 B 站账号后，可浏览并导入你的收藏夹、稍后再看与合集';

	/// zh-CN: '前往登录'
	String get biliGoLogin => '前往登录';

	/// zh-CN: '这里还没有内容'
	String get biliRemoteEmpty => '这里还没有内容';

	/// zh-CN: '导入到本地歌单'
	String get importToLocal => '导入到本地歌单';

	/// zh-CN: '已导入 {count: int} 首到本地歌单「{name: String}」'
	String importedToLocal({required int count, required String name}) => '已导入 ${count} 首到本地歌单「${name}」';

	/// zh-CN: '存为歌单'
	String get saveQueueAsPlaylist => '存为歌单';

	/// zh-CN: '已保存 {count: int} 首到歌单「{name: String}」'
	String queueSaved({required int count, required String name}) => '已保存 ${count} 首到歌单「${name}」';

	/// zh-CN: '筛选队列中的曲目…'
	String get queueSearchHint => '筛选队列中的曲目…';

	/// zh-CN: '定位当前'
	String get queueLocate => '定位当前';

	/// zh-CN: '播放中的歌曲被筛选隐藏了'
	String get queueLocateHidden => '播放中的歌曲被筛选隐藏了';

	/// zh-CN: '清除已播'
	String get queueClearPlayed => '清除已播';

	/// zh-CN: '清空队列'
	String get queueClearAll => '清空队列';

	/// zh-CN: '清空播放队列？'
	String get queueClearConfirmTitle => '清空播放队列？';

	/// zh-CN: '当前播放将停止，队列中的所有曲目将被移除。'
	String get queueClearConfirmBody => '当前播放将停止，队列中的所有曲目将被移除。';

	/// zh-CN: '播放队列为空'
	String get queueEmpty => '播放队列为空';

	/// zh-CN: '没有匹配的队列曲目'
	String get queueFilteredEmpty => '没有匹配的队列曲目';

	/// zh-CN: '换个关键词，或清空筛选框查看全部队列。'
	String get queueFilteredEmptyDesc => '换个关键词，或清空筛选框查看全部队列。';

	/// zh-CN: '显示 {shown: int} / {total: int} 首'
	String queueFilteredOf({required int shown, required int total}) => '显示 ${shown} / ${total} 首';

	/// zh-CN: '音质'
	String get qualityLabel => '音质';

	/// zh-CN: '自动最高'
	String get qualityAuto => '自动最高';

	/// zh-CN: '杜比全景声'
	String get qualityDolby => '杜比全景声';

	/// zh-CN: 'Hi-Res 无损'
	String get qualityFlac => 'Hi-Res 无损';

	/// zh-CN: '高品 192K'
	String get quality192 => '高品 192K';

	/// zh-CN: '标准 132K'
	String get quality132 => '标准 132K';

	/// zh-CN: '省流 64K'
	String get quality64 => '省流 64K';

	/// zh-CN: '偏好 {requested: String} · 实际 {served: String}'
	String qualityDowngraded({required String requested, required String served}) => '偏好 ${requested} · 实际 ${served}';

	/// zh-CN: '倍速'
	String get rateLabel => '倍速';

	/// zh-CN: '变速不变调'
	String get preservesPitch => '变速不变调';

	/// zh-CN: '定时关闭'
	String get sleepTimer => '定时关闭';

	/// zh-CN: '关闭定时'
	String get sleepOff => '关闭定时';

	/// zh-CN: '播完本首停止'
	String get sleepAfterCurrent => '播完本首停止';

	/// zh-CN: '{minutes: int} 分钟'
	String sleepMinutes({required int minutes}) => '${minutes} 分钟';

	/// zh-CN: '音效'
	String get effectsTitle => '音效';

	/// zh-CN: '独立音效'
	String get effectsIndependent => '独立音效';

	/// zh-CN: '跟随 Music 音效'
	String get effectsFollowingMusic => '跟随 Music 音效';

	/// zh-CN: '打开音效中心'
	String get openEqCenter => '打开音效中心';

	/// zh-CN: 'B站字幕'
	String get lyricSourceBili => 'B站字幕';

	/// zh-CN: 'LRCLIB'
	String get lyricSourceLrclib => 'LRCLIB';

	/// zh-CN: 'B站音乐下载'
	String get downloadsTitle => 'B站音乐下载';

	/// zh-CN: '还没有下载任务'
	String get downloadsEmpty => '还没有下载任务';

	/// zh-CN: '在发现、搜索或歌单中点击下载，即可将音频保存到本地离线收听。'
	String get downloadsEmptyDesc => '在发现、搜索或歌单中点击下载，即可将音频保存到本地离线收听。';

	/// zh-CN: '搜索已下载或排队曲目…'
	String get downloadsSearchHint => '搜索已下载或排队曲目…';

	/// zh-CN: '歌词'
	String get stageLyrics => '歌词';

	/// zh-CN: '相关推荐'
	String get stageRelated => '相关推荐';

	/// zh-CN: '它可能已被删除或设为私密，稍后再来看看。'
	String get playlistGoneDesc => '它可能已被删除或设为私密，稍后再来看看。';

	/// zh-CN: '喜欢'
	String get likeLocal => '喜欢';

	/// zh-CN: '取消喜欢'
	String get unlikeLocal => '取消喜欢';

	/// zh-CN: '已加入本机「我喜欢的」'
	String get likeLocalAdded => '已加入本机「我喜欢的」';

	/// zh-CN: '已移出本机「我喜欢的」'
	String get likeLocalRemoved => '已移出本机「我喜欢的」';

	/// zh-CN: '收藏到 B站收藏夹'
	String get biliFavFolderAction => '收藏到 B站收藏夹';

	/// zh-CN: '本机喜欢与歌单'
	String get localLibrarySection => '本机喜欢与歌单';

	/// zh-CN: 'B站互动'
	String get biliPlatformActions => 'B站互动';

	/// zh-CN: '登录 Bilibili 账号'
	String get loginGuideTitle => '登录 Bilibili 账号';

	/// zh-CN: '登录后可点赞、投币、收藏到 B站收藏夹、关注 UP 主并发表评论。支持手机扫码登录。'
	String get loginGuideDesc => '登录后可点赞、投币、收藏到 B站收藏夹、关注 UP 主并发表评论。支持手机扫码登录。';

	/// zh-CN: '扫码登录'
	String get loginWithQr => '扫码登录';

	/// zh-CN: '网页登录'
	String get loginWithWeb => '网页登录';

	/// zh-CN: '登录后关注'
	String get loginToFollow => '登录后关注';

	/// zh-CN: '登录后参与讨论'
	String get loginToComment => '登录后参与讨论';

	/// zh-CN: '登录后互动'
	String get loginToInteract => '登录后互动';

	/// zh-CN: '作品详情'
	String get workDetail => '作品详情';

	/// zh-CN: '播放本集'
	String get playThisPart => '播放本集';

	/// zh-CN: '加入当前队列播放本集'
	String get playThisPartHint => '加入当前队列播放本集';

	/// zh-CN: '全部连播'
	String get playAllParts => '全部连播';

	/// zh-CN: '替换当前队列，连播全部分 P'
	String get playAllPartsHint => '替换当前队列，连播全部分 P';

	/// zh-CN: '沉浸播放页'
	String get openStagePlayer => '沉浸播放页';

	/// zh-CN: '查看视频完整播放页'
	String get openFullVideoPage => '查看视频完整播放页';

	/// zh-CN: 'UP 主主页'
	String get uploaderHome => 'UP 主主页';

	/// zh-CN: '简介与章节'
	String get introAndChapters => '简介与章节';

	/// zh-CN: '简介'
	String get introLabel => '简介';

	/// zh-CN: '章节'
	String get chapters => '章节';

	/// zh-CN: '复制链接'
	String get copyLink => '复制链接';

	/// zh-CN: '分享链接已复制'
	String get shareLinkCopied => '分享链接已复制';

	/// zh-CN: '系统分享'
	String get shareNow => '系统分享';

	/// zh-CN: '下载本集'
	String get downloadPart => '下载本集';

	/// zh-CN: '未能读取作品分 P 信息，操作已取消'
	String get downloadFailedDetail => '未能读取作品分 P 信息，操作已取消';

	/// zh-CN: '相关'
	String get relatedShort => '相关';

	/// zh-CN: '从这里播放'
	String get playFromHere => '从这里播放';

	/// zh-CN: '第 {index: int} / {total: int} 首'
	String nowPlayingPart({required int index, required int total}) => '第 ${index} / ${total} 首';

	/// zh-CN: '点击播放本集音频（不跳转播放页）'
	String get playAudioPreviewHint => '点击播放本集音频（不跳转播放页）';

	/// zh-CN: '正在播放本集音频'
	String get inlinePreviewPlaying => '正在播放本集音频';

	/// zh-CN: '第 {page: int}/{pages: int} 页 · 共 {total: int} 条'
	String searchPageSummary({required int page, required int pages, required int total}) => '第 ${page}/${pages} 页 · 共 ${total} 条';

	/// zh-CN: '仅音乐分区'
	String get searchPartitionMusic => '仅音乐分区';

	/// zh-CN: '全部分区'
	String get searchPartitionAll => '全部分区';

	/// zh-CN: '弹幕最多'
	String get orderDm => '弹幕最多';

	/// zh-CN: '继续聆听'
	String get continueListening => '继续聆听';

	/// zh-CN: '字幕与歌词'
	String get subtitleAndLyric => '字幕与歌词';

	/// zh-CN: '纯歌词（不用 B站字幕）'
	String get subtitleOffPure => '纯歌词（不用 B站字幕）';

	/// zh-CN: '关闭歌词显示'
	String get subtitleOffNone => '关闭歌词显示';

	/// zh-CN: '当前歌词源'
	String get lyricSourceCurrent => '当前歌词源';

	/// zh-CN: '重新匹配歌词'
	String get lyricRematch => '重新匹配歌词';

	/// zh-CN: '正在获取字幕 / 匹配歌词…'
	String get lyricLoading => '正在获取字幕 / 匹配歌词…';

	/// zh-CN: '登录 B站解锁更多字幕'
	String get lyricLoginUnlock => '登录 B站解锁更多字幕';

	/// zh-CN: '选择字幕轨'
	String get lyricPickTrack => '选择字幕轨';

	/// zh-CN: '手动匹配歌词'
	String get lyricManualTitle => '手动匹配歌词';

	/// zh-CN: '歌名'
	String get lyricTitleLabel => '歌名';

	/// zh-CN: '歌手'
	String get lyricArtistLabel => '歌手';

	/// zh-CN: '没有找到匹配的歌词，换个歌名或歌手试试'
	String get lyricMatchNotFound => '没有找到匹配的歌词，换个歌名或歌手试试';

	/// zh-CN: '偏移 {ms: int} ms'
	String lyricOffsetValue({required int ms}) => '偏移 ${ms} ms';

	/// zh-CN: '快退 {seconds: int} 秒'
	String rewindSeconds({required int seconds}) => '快退 ${seconds} 秒';

	/// zh-CN: '快进 {seconds: int} 秒'
	String forwardSeconds({required int seconds}) => '快进 ${seconds} 秒';

	/// zh-CN: '正在切换音质…'
	String get qualitySwitching => '正在切换音质…';

	/// zh-CN: '可选档位来自当前分 P 实际返回的音轨'
	String get qualityAvailableHint => '可选档位来自当前分 P 实际返回的音轨';

	/// zh-CN: '本地音乐'
	String get localEngineBadge => '本地音乐';

	/// zh-CN: '整理顺序'
	String get organizeMode => '整理顺序';

	/// zh-CN: '导入已加载 {count: int} 首到歌单'
	String importLoadedToLocal({required int count}) => '导入已加载 ${count} 首到歌单';

	/// zh-CN: '下载已加载 {count: int} 首'
	String downloadLoadedCount({required int count}) => '下载已加载 ${count} 首';

	/// zh-CN: '拉取全部剩余分页'
	String get loadAllRemaining => '拉取全部剩余分页';

	/// zh-CN: '正在拉取剩余分页（已加载 {count: int} 首）…'
	String loadingAllPages({required int count}) => '正在拉取剩余分页（已加载 ${count} 首）…';

	/// zh-CN: '文件夹'
	String get localFoldersTab => '文件夹';

	/// zh-CN: '移除文件夹'
	String get localRemoveFolder => '移除文件夹';

	/// zh-CN: '搜索本地歌曲…'
	String get localSearchHint => '搜索本地歌曲…';

	/// zh-CN: '打开所在文件夹'
	String get localOpenFolder => '打开所在文件夹';

	/// zh-CN: '低频段 (31–500Hz)'
	String get eqBandLow => '低频段 (31–500Hz)';

	/// zh-CN: '高频段 (1k–16kHz)'
	String get eqBandHigh => '高频段 (1k–16kHz)';

	/// zh-CN: '完整均衡器与音效链'
	String get eqFullCurve => '完整均衡器与音效链';

	/// zh-CN: '打开全局音效中心（已开启跟随）'
	String get eqOpenGlobalCenter => '打开全局音效中心（已开启跟随）';

	/// zh-CN: '拖动频点上下调节增益，点下方滑杆精调'
	String get eqBandAdjustHint => '拖动频点上下调节增益，点下方滑杆精调';

	/// zh-CN: '搜索 B 站音乐视频、歌名或 BV 号'
	String get searchVideoHint => '搜索 B 站音乐视频、歌名或 BV 号';

	/// zh-CN: '开启时优先 DASH 独立音轨；关闭时优先合流地址。无音轨时自动改选独立音轨，绝不播放无声视频流。'
	String get settingsPreferDashSafeDesc => '开启时优先 DASH 独立音轨；关闭时优先合流地址。无音轨时自动改选独立音轨，绝不播放无声视频流。';

	/// zh-CN: '播放已加载'
	String get playLoaded => '播放已加载';

	/// zh-CN: '已加载 {count: int} 首（还有更多分页）'
	String loadedPartialCount({required int count}) => '已加载 ${count} 首（还有更多分页）';

	/// zh-CN: '多选'
	String get multiSelect => '多选';

	/// zh-CN: '已选 {count: int} 首'
	String selectedCountLabel({required int count}) => '已选 ${count} 首';

	/// zh-CN: '播放所选'
	String get playSelected => '播放所选';

	/// zh-CN: '并入当前队列播放（不清空原队列）'
	String get playMergeQueueHint => '并入当前队列播放（不清空原队列）';
}

// Path: common
class Translations$common$zh_CN {
	Translations$common$zh_CN.internal(this._root);

	final Translations _root; // ignore: unused_field

	// Translations

	/// zh-CN: 'Pure Live'
	String get appTitle => 'Pure Live';

	/// zh-CN: '{name} — {app}'
	String windowCaption({required Object name, required Object app}) => '${name} — ${app}';

	/// zh-CN: '万'
	String get audienceWan => '万';

	/// zh-CN: '亿'
	String get audienceYi => '亿';

	/// zh-CN: '这里还没有内容'
	String get empty => '这里还没有内容';

	/// zh-CN: '加载中'
	String get loading => '加载中';

	/// zh-CN: '视频信息加载失败'
	String get loadFailed => '视频信息加载失败';

	/// zh-CN: '关闭'
	String get close => '关闭';

	/// zh-CN: '取消'
	String get cancel => '取消';

	/// zh-CN: '撤销'
	String get undo => '撤销';

	/// zh-CN: '只显示含「{word}」的结果'
	String inlineFilterShowing({required Object word}) => '只显示含「${word}」的结果';

	/// zh-CN: '确定'
	String get confirm => '确定';

	/// zh-CN: '最小化'
	String get minimize => '最小化';

	/// zh-CN: '最大化'
	String get maximize => '最大化';

	/// zh-CN: '还原'
	String get restore => '还原';

	/// zh-CN: '切换侧栏'
	String get toggleSidebar => '切换侧栏';

	/// zh-CN: '直播'
	String get moduleLive => '直播';

	/// zh-CN: 'IPTV'
	String get moduleIptv => 'IPTV';

	/// zh-CN: 'Bilibili视频站'
	String get moduleVod => 'Bilibili视频站';

	/// zh-CN: '音乐'
	String get moduleMusic => '音乐';

	/// zh-CN: 'B站音乐'
	String get moduleBiliMusic => 'B站音乐';

	/// zh-CN: '重试'
	String get retry => '重试';

	/// zh-CN: '后退'
	String get back => '后退';

	/// zh-CN: '前进'
	String get forward => '前进';

	/// zh-CN: '搜索房间或主播'
	String get searchHint => '搜索房间或主播';

	/// zh-CN: '切换内容类型'
	String get switchModule => '切换内容类型';

	/// zh-CN: '打开导航'
	String get openNavigation => '打开导航';

	/// zh-CN: '刷新失败'
	String get refreshFailed => '刷新失败';

	/// zh-CN: '刷新'
	String get refresh => '刷新';

	/// zh-CN: '切换排版'
	String get layout => '切换排版';

	/// zh-CN: '排版'
	String get layoutName => '排版';

	/// zh-CN: '筛选'
	String get filter => '筛选';

	/// zh-CN: '筛选当前列表'
	String get filterCurrentList => '筛选当前列表';

	/// zh-CN: '平台'
	String get platformName => '平台';

	/// zh-CN: '切换封面样式'
	String get stageStyleToggle => '切换封面样式';

	/// zh-CN: '卡片排版'
	String get layoutGrid => '卡片排版';

	/// zh-CN: '列表排版'
	String get layoutList => '列表排版';

	/// zh-CN: '{n} 分钟'
	String durationMin({required Object n}) => '${n} 分钟';

	/// zh-CN: '{n} 小时'
	String durationHour({required Object n}) => '${n} 小时';

	/// zh-CN: '更多'
	String get more => '更多';

	/// zh-CN: '切换平台'
	String get switchPlatform => '切换平台';

	/// zh-CN: '删除'
	String get delete => '删除';

	/// zh-CN: '新建窗口'
	String get newWindow => '新建窗口';

	/// zh-CN: '小窗播放'
	String get miniWindow => '小窗播放';

	/// zh-CN: '回到视频'
	String get backToVideo => '回到视频';

	/// zh-CN: '回到顶部'
	String get backToTop => '回到顶部';

	/// zh-CN: '回到底部'
	String get backToBottom => '回到底部';

	/// zh-CN: '显示'
	String get show => '显示';

	/// zh-CN: '保存'
	String get save => '保存';

	/// zh-CN: '已复制'
	String get copied => '已复制';

	/// zh-CN: '复制失败'
	String get copyFailed => '复制失败';

	/// zh-CN: '总速度 {speed}'
	String downloadSpeed({required Object speed}) => '总速度 ${speed}';

	/// zh-CN: '下载详情'
	String get downloadDetails => '下载详情';

	/// zh-CN: '保存位置'
	String get downloadSavePath => '保存位置';

	/// zh-CN: '加入时间'
	String get downloadQueuedAt => '加入时间';

	/// zh-CN: '状态'
	String get downloadStatus => '状态';

	/// zh-CN: '下载失败'
	String get downloadError => '下载失败';

	/// zh-CN: '自动重试'
	String get downloadRetried => '自动重试';

	/// zh-CN: '{count: int} 次'
	String downloadRetriedTimes({required int count}) => '${count} 次';

	/// zh-CN: '约 {delay: int} 秒后自动重试（还剩 {left: int} 次）'
	String downloadRetryPending({required int delay, required int left}) => '约 ${delay} 秒后自动重试（还剩 ${left} 次）';

	/// zh-CN: '下载完成过，但盘上已经找不到这个文件——可能被移动、改名或删除了。打开所在文件夹确认，或把这条记录从列表移除。'
	String get downloadFileMissingBody => '下载完成过，但盘上已经找不到这个文件——可能被移动、改名或删除了。打开所在文件夹确认，或把这条记录从列表移除。';

	/// zh-CN: '从列表移除'
	String get downloadRemoveFromList => '从列表移除';

	/// zh-CN: '当前设备或播放内核无法进入画中画。'
	String get pipUnavailable => '当前设备或播放内核无法进入画中画。';

	/// zh-CN: '当前设备或播放内核无法打开小窗。'
	String get miniWindowUnavailable => '当前设备或播放内核无法打开小窗。';

	/// zh-CN: '红果短剧'
	String get moduleHongguo => '红果短剧';

	/// zh-CN: '虎牙视频'
	String get moduleHuya => '虎牙视频';

	/// zh-CN: '共 {count: int} 项'
	String previewCount({required int count}) => '共 ${count} 项';

	/// zh-CN: '上一项'
	String get previewPrevious => '上一项';

	/// zh-CN: '下一项'
	String get previewNext => '下一项';

	/// zh-CN: '列表'
	String get previewListTitle => '列表';

	/// zh-CN: '回到播放'
	String get previewBackToStage => '回到播放';

	/// zh-CN: '用系统播放器打开'
	String get previewOpenFile => '用系统播放器打开';

	/// zh-CN: '打开文件夹'
	String get previewOpenFolder => '打开文件夹';

	/// zh-CN: '打不开这个文件夹'
	String get previewOpenFolderFailed => '打不开这个文件夹';

	/// zh-CN: '文件不在了'
	String get previewFileMissing => '文件不在了';

	/// zh-CN: '它可能被移动、改名或删除了；打开文件夹看看，或回到列表选另一项。'
	String get previewFileMissingDescription => '它可能被移动、改名或删除了；打开文件夹看看，或回到列表选另一项。';

	/// zh-CN: '没有可预览的条目'
	String get previewEmpty => '没有可预览的条目';

	/// zh-CN: '完成的录像与下载会出现在这里。'
	String get previewEmptyDescription => '完成的录像与下载会出现在这里。';

	/// zh-CN: '这条没有弹幕文件'
	String get previewDanmakuOff => '这条没有弹幕文件';

	/// zh-CN: '弹幕设置'
	String get previewDanmakuSettings => '弹幕设置';

	/// zh-CN: '显示弹幕'
	String get previewDanmakuVisible => '显示弹幕';

	/// zh-CN: '在画面上叠加这条录像或下载的弹幕，样式与其它播放页共用。'
	String get previewDanmakuVisibleDescription => '在画面上叠加这条录像或下载的弹幕，样式与其它播放页共用。';

	/// zh-CN: '显示弹幕'
	String get danmakuOn => '显示弹幕';

	/// zh-CN: '隐藏弹幕'
	String get danmakuOff => '隐藏弹幕';

	/// zh-CN: '正在读取弹幕…'
	String get previewDanmakuLoading => '正在读取弹幕…';

	/// zh-CN: '播完自动下一项'
	String get previewAutoNext => '播完自动下一项';

	/// zh-CN: '删除文件'
	String get previewDeleteFile => '删除文件';

	/// zh-CN: '删除这个文件？'
	String get previewDeleteTitle => '删除这个文件？';

	/// zh-CN: '「{name: String}」会从磁盘删除，无法撤销。原模块的列表会同步标成文件已删除或移除该行。'
	String previewDeleteBody({required String name}) => '「${name}」会从磁盘删除，无法撤销。原模块的列表会同步标成文件已删除或移除该行。';

	/// zh-CN: '文件未能删除'
	String get previewDeleteFailed => '文件未能删除';

	/// zh-CN: '后退 10 秒'
	String get previewSkipBack => '后退 10 秒';

	/// zh-CN: '前进 10 秒'
	String get previewSkipForward => '前进 10 秒';

	/// zh-CN: '循环播放'
	String get previewLoop => '循环播放';

	/// zh-CN: '文件列表'
	String get previewDrawerLabel => '文件列表';

	/// zh-CN: '收起列表'
	String get previewCollapseList => '收起列表';

	/// zh-CN: '展开列表'
	String get previewExpandList => '展开列表';

	/// zh-CN: '文件信息'
	String get previewInfoPane => '文件信息';

	/// zh-CN: '类型'
	String get previewInfoKind => '类型';

	/// zh-CN: '大小'
	String get previewInfoSize => '大小';

	/// zh-CN: '修改时间'
	String get previewInfoModified => '修改时间';

	/// zh-CN: '来源'
	String get previewInfoSource => '来源';

	/// zh-CN: '位置'
	String get previewInfoLocation => '位置';

	/// zh-CN: '弹幕文件'
	String get previewInfoDanmakuFile => '弹幕文件';

	/// zh-CN: '无'
	String get previewInfoNone => '无';

	/// zh-CN: '视频'
	String get previewKindVideo => '视频';

	/// zh-CN: '音频'
	String get previewKindAudio => '音频';

	/// zh-CN: '重命名'
	String get rename => '重命名';

	/// zh-CN: '退出 Pure Live'
	String get exitAppTitle => '退出 Pure Live';

	/// zh-CN: '确认退出应用吗？'
	String get exitAppMessage => '确认退出应用吗？';

	/// zh-CN: '退出'
	String get exitApp => '退出';

	/// zh-CN: '管理'
	String get manage => '管理';

	/// zh-CN: '完成'
	String get manageDone => '完成';

	/// zh-CN: '删除选中（{count: int}）'
	String deleteSelected({required int count}) => '删除选中（${count}）';

	/// zh-CN: '网络请求超时'
	String get networkTimeout => '网络请求超时';

	/// zh-CN: '网络无法连接'
	String get networkUnreachable => '网络无法连接';

	/// zh-CN: '安全连接失败'
	String get networkSecure => '安全连接失败';

	/// zh-CN: '请求过于频繁，请稍后再试'
	String get networkRateLimited => '请求过于频繁，请稍后再试';

	/// zh-CN: '网络请求失败'
	String get networkFailed => '网络请求失败';

	/// zh-CN: '侧栏宽度'
	String get sidebarWidth => '侧栏宽度';

	/// zh-CN: '调整浮窗大小'
	String get resizeWindow => '调整浮窗大小';

	/// zh-CN: '预览分栏宽度'
	String get previewSplitter => '预览分栏宽度';

	/// zh-CN: '清空搜索历史？'
	String get clearSearchHistoryTitle => '清空搜索历史？';

	/// zh-CN: '清除筛选'
	String get inlineFilterClear => '清除筛选';

	/// zh-CN: '将删除全部搜索历史，删除后不可恢复。'
	String get clearSearchHistoryBody => '将删除全部搜索历史，删除后不可恢复。';

	/// zh-CN: '文件'
	String get previewFilesPane => '文件';

	/// zh-CN: '显示弹幕列表'
	String get previewDanmakuListVisible => '显示弹幕列表';

	/// zh-CN: '在侧栏按时间排列这条录像的弹幕记录。'
	String get previewDanmakuListVisibleDescription => '在侧栏按时间排列这条录像的弹幕记录。';

	/// zh-CN: '不重试'
	String get downloadRetryOff => '不重试';

	/// zh-CN: '两次自动重试之间等待的时间。'
	String get downloadRetryDelayDesc => '两次自动重试之间等待的时间。';

	/// zh-CN: '重试间隔'
	String get downloadRetryDelay => '重试间隔';

	/// zh-CN: '失败的下载在后台自动再试，已经下到的字节会接着用。'
	String get downloadRetryDesc => '失败的下载在后台自动再试，已经下到的字节会接着用。';

	/// zh-CN: '展开'
	String get expand => '展开';

	/// zh-CN: '收起'
	String get collapse => '收起';

	/// zh-CN: '写入文件失败，请检查磁盘空间或权限'
	String get downloadFileFailed => '写入文件失败，请检查磁盘空间或权限';

	/// zh-CN: '重新下载'
	String get downloadRedownload => '重新下载';
}

// Path: favorites
class Translations$favorites$zh_CN {
	Translations$favorites$zh_CN.internal(this._root);

	final Translations _root; // ignore: unused_field

	// Translations

	/// zh-CN: '还没有关注的房间'
	String get emptyTitle => '还没有关注的房间';

	/// zh-CN: '在房间里点关注，就会出现在这里。'
	String get emptyDescription => '在房间里点关注，就会出现在这里。';

	/// zh-CN: '取消关注'
	String get unfollow => '取消关注';

	/// zh-CN: '全部'
	String get statusAll => '全部';

	/// zh-CN: '直播中'
	String get statusLive => '直播中';

	/// zh-CN: '刷新'
	String get refresh => '刷新';

	/// zh-CN: '关注列表打不开'
	String get openFailedTitle => '关注列表打不开';

	/// zh-CN: '录播'
	String get statusReplay => '录播';

	/// zh-CN: '搜索直播'
	String get searchLive => '搜索直播';

	/// zh-CN: '当前筛选暂无已开播直播'
	String get emptyLiveTitle => '当前筛选暂无已开播直播';

	/// zh-CN: '当前筛选暂无录播'
	String get emptyReplayTitle => '当前筛选暂无录播';

	/// zh-CN: '当前筛选暂无未开播直播'
	String get emptyOfflineTitle => '当前筛选暂无未开播直播';

	/// zh-CN: '有未开播的关注，切换到「未开播」即可查看。'
	String get emptyOfflineHint => '有未开播的关注，切换到「未开播」即可查看。';

	/// zh-CN: '换个分组或平台，或刷新重新获取状态。'
	String get emptyGroupHint => '换个分组或平台，或刷新重新获取状态。';

	/// zh-CN: '查看未开播'
	String get showOffline => '查看未开播';

	/// zh-CN: '{count: int} 个直播间刷新失败'
	String refreshFailed({required int count}) => '${count} 个直播间刷新失败';

	/// zh-CN: '已关注 {count: int} 个直播间'
	String followCount({required int count}) => '已关注 ${count} 个直播间';

	/// zh-CN: '已开播'
	String get statusLiveNow => '已开播';

	/// zh-CN: '未开播'
	String get statusOfflineNow => '未开播';

	/// zh-CN: '刚刚开播'
	String get justStarted => '刚刚开播';

	/// zh-CN: '已播 {duration}'
	String liveFor({required Object duration}) => '已播 ${duration}';

	/// zh-CN: '{m} 分钟'
	String durationMinutes({required Object m}) => '${m} 分钟';

	/// zh-CN: '{h} 小时 {m} 分'
	String durationHours({required Object h, required Object m}) => '${h} 小时 ${m} 分';

	/// zh-CN: '{d} 天 {h} 小时'
	String durationDays({required Object d, required Object h}) => '${d} 天 ${h} 小时';

	/// zh-CN: '设置标签'
	String get setTags => '设置标签';

	/// zh-CN: '标签'
	String get tagsTitle => '标签';

	/// zh-CN: '标签筛选'
	String get tagsFilter => '标签筛选';

	/// zh-CN: '全部标签'
	String get allTags => '全部标签';

	/// zh-CN: '还没有标签'
	String get tagsEmpty => '还没有标签';

	/// zh-CN: '新建标签'
	String get newTag => '新建标签';

	/// zh-CN: '新标签名称'
	String get tagFieldHint => '新标签名称';

	/// zh-CN: '添加标签'
	String get addTag => '添加标签';

	/// zh-CN: '删除标签“{name: String}”？'
	String deleteTagTitle({required String name}) => '删除标签“${name}”？';

	/// zh-CN: '删除标签“{name: String}”'
	String deleteTagTip({required String name}) => '删除标签“${name}”';

	/// zh-CN: '所有直播间都会移出这个标签，直播间本身不会被取消关注。'
	String get deleteTagBody => '所有直播间都会移出这个标签，直播间本身不会被取消关注。';

	/// zh-CN: '先关注再设置标签'
	String get tagFollowTitle => '先关注再设置标签';

	/// zh-CN: '标签只属于关注的房间。先关注这个直播间，之后可以为它设置任意多个标签。'
	String get tagFollowBody => '标签只属于关注的房间。先关注这个直播间，之后可以为它设置任意多个标签。';

	/// zh-CN: '这个标签已经存在'
	String get tagExists => '这个标签已经存在';

	/// zh-CN: '标签名称不能为空'
	String get tagInvalid => '标签名称不能为空';

	/// zh-CN: '删除'
	String get deleteTag => '删除';

	/// zh-CN: '搜索“{query: String}”：{count: int} 个结果'
	String inlineMatches({required String query, required int count}) => '搜索“${query}”：${count} 个结果';

	/// zh-CN: '清除搜索'
	String get inlineReset => '清除搜索';

	/// zh-CN: '没有匹配的关注'
	String get inlineEmptyTitle => '没有匹配的关注';

	/// zh-CN: '换个关键词试试，或清除搜索查看全部关注。'
	String get inlineEmptyHint => '换个关键词试试，或清除搜索查看全部关注。';

	/// zh-CN: '按标签「{name: String}」筛选：{count: int} 个关注'
	String tagMatches({required String name, required int count}) => '按标签「${name}」筛选：${count} 个关注';

	/// zh-CN: '清除标签筛选'
	String get tagReset => '清除标签筛选';

	/// zh-CN: '该标签下没有关注'
	String get tagEmptyTitle => '该标签下没有关注';

	/// zh-CN: '换一个标签，或清除标签筛选查看全部关注。'
	String get tagEmptyHint => '换一个标签，或清除标签筛选查看全部关注。';

	/// zh-CN: '关注刷新失败，请稍后重试'
	String get refreshPassFailed => '关注刷新失败，请稍后重试';

	/// zh-CN: '关注操作失败'
	String get followFailed => '关注操作失败';
}

// Path: history
class Translations$history$zh_CN {
	Translations$history$zh_CN.internal(this._root);

	final Translations _root; // ignore: unused_field

	// Translations

	/// zh-CN: '还没有观看记录'
	String get emptyTitle => '还没有观看记录';

	/// zh-CN: '看过一场直播后，就会出现在这里。'
	String get emptyDescription => '看过一场直播后，就会出现在这里。';

	/// zh-CN: '去找直播看'
	String get findLive => '去找直播看';

	/// zh-CN: '清空记录'
	String get clear => '清空记录';

	/// zh-CN: '删除这条记录'
	String get remove => '删除这条记录';

	/// zh-CN: '今天'
	String get today => '今天';

	/// zh-CN: '昨天'
	String get yesterday => '昨天';

	/// zh-CN: '更早'
	String get earlier => '更早';

	/// zh-CN: '历史记录打不开'
	String get openFailedTitle => '历史记录打不开';

	/// zh-CN: '已记录 {count: int} / 上限 {limit: int} 条'
	String recordCount({required int count, required int limit}) => '已记录 ${count} / 上限 ${limit} 条';

	/// zh-CN: '已记录 {count: int} 条 · 不设上限'
	String recordCountUnlimited({required int count}) => '已记录 ${count} 条 · 不设上限';

	/// zh-CN: '筛选'
	String get filter => '筛选';

	/// zh-CN: '筛选（{count: int}）'
	String filterWithCount({required int count}) => '筛选（${count}）';

	/// zh-CN: '筛选观看记录'
	String get filterPanelTitle => '筛选观看记录';

	/// zh-CN: '关键词'
	String get filterKeyword => '关键词';

	/// zh-CN: '按标题、主播、房间号或平台筛选'
	String get filterHint => '按标题、主播、房间号或平台筛选';

	/// zh-CN: '开始时间'
	String get filterStart => '开始时间';

	/// zh-CN: '结束时间'
	String get filterEnd => '结束时间';

	/// zh-CN: '不限'
	String get filterAnyDay => '不限';

	/// zh-CN: '完成'
	String get filterDone => '完成';

	/// zh-CN: '{count: int} 条匹配'
	String filterMatches({required int count}) => '${count} 条匹配';

	/// zh-CN: '清除筛选'
	String get filterReset => '清除筛选';

	/// zh-CN: '没有符合条件的观看记录'
	String get filterEmptyTitle => '没有符合条件的观看记录';

	/// zh-CN: '换个关键词，或清除筛选试试。'
	String get filterEmptyDescription => '换个关键词，或清除筛选试试。';

	/// zh-CN: '删除观看记录？'
	String get deleteConfirmTitle => '删除观看记录？';

	/// zh-CN: '要从观看记录中删除“{title: String}”吗？仅删除这一条记录。'
	String deleteConfirmDesc({required String title}) => '要从观看记录中删除“${title}”吗？仅删除这一条记录。';

	/// zh-CN: '删除'
	String get deleteAction => '删除';

	/// zh-CN: '已从观看记录删除'
	String get deleteDone => '已从观看记录删除';

	/// zh-CN: '清空观看记录？'
	String get clearConfirmTitle => '清空观看记录？';

	/// zh-CN: '清空这 {count: int} 条观看记录？不可撤销。'
	String clearConfirmDesc({required int count}) => '清空这 ${count} 条观看记录？不可撤销。';

	/// zh-CN: '删除筛选出的 {count: int} 条观看记录？不可撤销。'
	String clearFilteredConfirmDesc({required int count}) => '删除筛选出的 ${count} 条观看记录？不可撤销。';

	/// zh-CN: '已清空 {count: int} 条观看记录'
	String clearDone({required int count}) => '已清空 ${count} 条观看记录';

	/// zh-CN: '该记录刚被重新观看，已保留'
	String get staleKept => '该记录刚被重新观看，已保留';

	/// zh-CN: '观看记录更改未保存，请重试。'
	String get changeFailed => '观看记录更改未保存，请重试。';

	/// zh-CN: '上限已设为 {limit: int} 条'
	String limitSaved({required int limit}) => '上限已设为 ${limit} 条';

	/// zh-CN: '观看记录已设为不设上限'
	String get limitSavedUnlimited => '观看记录已设为不设上限';

	/// zh-CN: '观看记录保留数量'
	String get limitTitle => '观看记录保留数量';

	/// zh-CN: '超出上限后，最早的记录会被移除；选不设上限则全部保留。'
	String get limitDescription => '超出上限后，最早的记录会被移除；选不设上限则全部保留。';

	/// zh-CN: '保存后，最早的 {count: int} 条记录将被删除。'
	String limitDropHint({required int count}) => '保存后，最早的 ${count} 条记录将被删除。';

	/// zh-CN: '预设数量'
	String get limitPresetsLabel => '预设数量';

	/// zh-CN: '不设上限'
	String get limitUnlimited => '不设上限';

	/// zh-CN: '自定义数量'
	String get limitCustomLabel => '自定义数量';

	/// zh-CN: '任意正整数'
	String get limitCustomHint => '任意正整数';

	/// zh-CN: '请输入大于 0 的整数。'
	String get limitInvalid => '请输入大于 0 的整数。';

	/// zh-CN: '刷新'
	String get refresh => '刷新';

	/// zh-CN: '{count: int} 条记录刷新失败'
	String refreshFailed({required int count}) => '${count} 条记录刷新失败';
}

// Path: hongguo
class Translations$hongguo$zh_CN {
	Translations$hongguo$zh_CN.internal(this._root);

	final Translations _root; // ignore: unused_field

	// Translations

	/// zh-CN: '排行榜'
	String get navRank => '排行榜';

	/// zh-CN: '搜索'
	String get navSearch => '搜索';

	/// zh-CN: '短剧'
	String get genreShortPlay => '短剧';

	/// zh-CN: '漫剧'
	String get genreComicSeries => '漫剧';

	/// zh-CN: 'AI短剧'
	String get genreAiSeries => 'AI短剧';

	/// zh-CN: '全部'
	String get filterAll => '全部';

	/// zh-CN: '搜索短剧'
	String get searchHint => '搜索短剧';

	/// zh-CN: '搜索短剧'
	String get searchIdleTitle => '搜索短剧';

	/// zh-CN: '输入剧名搜索红果的短剧、漫剧和 AI 短剧。'
	String get searchIdleDescription => '输入剧名搜索红果的短剧、漫剧和 AI 短剧。';

	/// zh-CN: '换个条件再试试。'
	String get noResultsDescription => '换个条件再试试。';

	/// zh-CN: '红果接口没有应答；请检查网络后重试。'
	String get serverHint => '红果接口没有应答；请检查网络后重试。';

	/// zh-CN: '剧集'
	String get episodes => '剧集';

	/// zh-CN: '第{index}集'
	String episodeLabel({required Object index}) => '第${index}集';

	/// zh-CN: '{count}集'
	String episodesCount({required Object count}) => '${count}集';

	/// zh-CN: '跳转集数'
	String get episodesJump => '跳转集数';

	/// zh-CN: '播放'
	String get plays => '播放';

	/// zh-CN: '追剧'
	String get followers => '追剧';

	/// zh-CN: '今日'
	String get todayTag => '今日';

	/// zh-CN: '剧集没有加载出来'
	String get loadFailed => '剧集没有加载出来';

	/// zh-CN: '该剧暂无可播放剧集'
	String get playbackEmpty => '该剧暂无可播放剧集';

	/// zh-CN: '正在打开…'
	String get opening => '正在打开…';

	/// zh-CN: '继续观看'
	String get continueWatching => '继续观看';

	/// zh-CN: '2.0x 快进中 · 上滑锁定'
	String get speedHolding => '2.0x 快进中 · 上滑锁定';

	/// zh-CN: '已锁定 2.0x · 长按下滑解除'
	String get speedLocked => '已锁定 2.0x · 长按下滑解除';

	/// zh-CN: '已锁定 2.0 倍速'
	String get speedLockedToast => '已锁定 2.0 倍速';

	/// zh-CN: '倍速已切换到 {rate}'
	String speedSwitched({required Object rate}) => '倍速已切换到 ${rate}';

	/// zh-CN: '已解除倍速'
	String get speedUnlockedToast => '已解除倍速';

	/// zh-CN: '已经是第一集'
	String get firstEpisode => '已经是第一集';

	/// zh-CN: '已经是最后一集'
	String get lastEpisode => '已经是最后一集';

	/// zh-CN: '下一集'
	String get nextEpisode => '下一集';

	/// zh-CN: '{seconds: int} 秒后播放下一集'
	String nextEpisodeIn({required int seconds}) => '${seconds} 秒后播放下一集';

	/// zh-CN: '上一集'
	String get previousEpisode => '上一集';

	/// zh-CN: '展开'
	String get expand => '展开';

	/// zh-CN: '收起'
	String get collapse => '收起';

	/// zh-CN: '综合榜'
	String get boardAll => '综合榜';

	/// zh-CN: '真人剧榜'
	String get boardReal => '真人剧榜';

	/// zh-CN: '漫剧榜'
	String get boardComic => '漫剧榜';

	/// zh-CN: 'AI剧榜'
	String get boardAi => 'AI剧榜';

	/// zh-CN: '首页'
	String get navHome => '首页';

	/// zh-CN: '剧场'
	String get navFind => '剧场';

	/// zh-CN: '新剧'
	String get navLatest => '新剧';

	/// zh-CN: '收藏'
	String get navFavorites => '收藏';

	/// zh-CN: '观看历史'
	String get navHistory => '观看历史';

	/// zh-CN: '账户预约'
	String get navReservations => '账户预约';

	/// zh-CN: '我的'
	String get navAccount => '我的';

	/// zh-CN: '推荐'
	String get homeTabAll => '推荐';

	/// zh-CN: '本机'
	String get localTab => '本机';

	/// zh-CN: '账户'
	String get accountTab => '账户';

	/// zh-CN: '在剧集详情中加入本机收藏，喜欢的剧就会出现在这里'
	String get favoritesLocalEmpty => '在剧集详情中加入本机收藏，喜欢的剧就会出现在这里';

	/// zh-CN: '尚未读取账户收藏'
	String get favoritesAccountEmpty => '尚未读取账户收藏';

	/// zh-CN: '登录红果账号后，在这里同步手机收藏'
	String get favoritesAccountOff => '登录红果账号后，在这里同步手机收藏';

	/// zh-CN: '看过的剧和进度会出现在这里'
	String get historyLocalEmpty => '看过的剧和进度会出现在这里';

	/// zh-CN: '尚未读取账户观看历史'
	String get historyAccountEmpty => '尚未读取账户观看历史';

	/// zh-CN: '登录红果账号后，在这里同步手机观看历史'
	String get historyAccountOff => '登录红果账号后，在这里同步手机观看历史';

	/// zh-CN: '清空历史'
	String get historyClear => '清空历史';

	/// zh-CN: '只清空这台设备的观看进度，账户历史和收藏保留'
	String get historyClearDesc => '只清空这台设备的观看进度，账户历史和收藏保留';

	/// zh-CN: '已清空这台设备的观看记录'
	String get historyCleared => '已清空这台设备的观看记录';

	/// zh-CN: '删除记录'
	String get historyRemove => '删除记录';

	/// zh-CN: '只删除这部剧的观看进度'
	String get historyRemoveDesc => '只删除这部剧的观看进度';

	/// zh-CN: '管理'
	String get historyManage => '管理';

	/// zh-CN: '完成'
	String get historyManageDone => '完成';

	/// zh-CN: '删除选中的记录'
	String get historyManageDelete => '删除选中的记录';

	/// zh-CN: '删除选中（{count}）'
	String historyManageDeleteCount({required Object count}) => '删除选中（${count}）';

	/// zh-CN: '续播'
	String get resumeAt => '续播';

	/// zh-CN: '已看完'
	String get watchedBadge => '已看完';

	/// zh-CN: '已上线'
	String get reservationsOnline => '已上线';

	/// zh-CN: '待上线'
	String get reservationsUpcoming => '待上线';

	/// zh-CN: '当前没有已上线的预约'
	String get reservationsOnlineEmpty => '当前没有已上线的预约';

	/// zh-CN: '当前没有待上线的预约'
	String get reservationsUpcomingEmpty => '当前没有待上线的预约';

	/// zh-CN: '刷新预约'
	String get reservationsRefresh => '刷新预约';

	/// zh-CN: '登录红果账号后，在这里同步手机预约'
	String get reservationsOff => '登录红果账号后，在这里同步手机预约';

	/// zh-CN: '扫码登录红果'
	String get accountSignInTitle => '扫码登录红果';

	/// zh-CN: '用手机红果 App 扫二维码确认登录；账户收藏、历史与预约随账号同步'
	String get accountSignInDesc => '用手机红果 App 扫二维码确认登录；账户收藏、历史与预约随账号同步';

	/// zh-CN: '刷新二维码'
	String get accountQrRefresh => '刷新二维码';

	/// zh-CN: '登录二维码，请用手机扫码'
	String get accountQrLabel => '登录二维码，请用手机扫码';

	/// zh-CN: '已登录'
	String get accountSignedInAs => '已登录';

	/// zh-CN: '退出登录'
	String get accountSignOut => '退出登录';

	/// zh-CN: '只退出红果账号，本机收藏与历史保留'
	String get accountSignOutDesc => '只退出红果账号，本机收藏与历史保留';

	/// zh-CN: '刷新收藏'
	String get accountFavoritesRefresh => '刷新收藏';

	/// zh-CN: '刷新历史'
	String get accountHistoryRefresh => '刷新历史';

	/// zh-CN: '收藏'
	String get favorite => '收藏';

	/// zh-CN: '已收藏'
	String get favorited => '已收藏';

	/// zh-CN: '取消收藏'
	String get unfavorite => '取消收藏';

	/// zh-CN: '点赞'
	String get likes => '点赞';

	/// zh-CN: '点赞数来自红果，本机暂不支持点赞'
	String get likesReadonly => '点赞数来自红果，本机暂不支持点赞';

	/// zh-CN: '已加入本机收藏'
	String get favoriteToggleOn => '已加入本机收藏';

	/// zh-CN: '已取消本机收藏'
	String get favoriteToggleOff => '已取消本机收藏';

	/// zh-CN: '只移除本机收藏，云端收藏不受影响'
	String get favoritesRemoveDesc => '只移除本机收藏，云端收藏不受影响';

	/// zh-CN: '已加入账户收藏'
	String get cloudFavoriteOn => '已加入账户收藏';

	/// zh-CN: '已取消账户收藏'
	String get cloudFavoriteOff => '已取消账户收藏';

	/// zh-CN: '相关作品'
	String get related => '相关作品';

	/// zh-CN: '暂无相关剧集'
	String get relatedNone => '暂无相关剧集';

	/// zh-CN: '没有可用的播放画质档位'
	String get renditionNone => '没有可用的播放画质档位';

	/// zh-CN: '已上线 · 看剧集'
	String get relatedLive => '已上线 · 看剧集';

	/// zh-CN: '预约'
	String get relatedReserve => '预约';

	/// zh-CN: '已预约'
	String get reserved => '已预约';

	/// zh-CN: '预约失败，请稍后再试。'
	String get reserveFailed => '预约失败，请稍后再试。';

	/// zh-CN: '评论'
	String get comments => '评论';

	/// zh-CN: '还没有评论'
	String get commentsEmpty => '还没有评论';

	/// zh-CN: '选择一集后查看该集评论'
	String get commentsPickEpisode => '选择一集后查看该集评论';

	/// zh-CN: '加载更多'
	String get loadMore => '加载更多';

	/// zh-CN: '红果用户'
	String get anonymousUser => '红果用户';

	/// zh-CN: '弹幕'
	String get danmaku => '弹幕';

	/// zh-CN: '在画面上飞行显示本集评论'
	String get danmakuEnabledDesc => '在画面上飞行显示本集评论';

	/// zh-CN: '弹幕字号'
	String get danmakuFontSize => '弹幕字号';

	/// zh-CN: '评论文字的大小'
	String get danmakuFontSizeDesc => '评论文字的大小';

	/// zh-CN: '弹幕不透明度'
	String get danmakuOpacity => '弹幕不透明度';

	/// zh-CN: '文字越亮越不透明'
	String get danmakuOpacityDesc => '文字越亮越不透明';

	/// zh-CN: '弹幕速度'
	String get danmakuSpeed => '弹幕速度';

	/// zh-CN: '评论横穿画面的快慢'
	String get danmakuSpeedDesc => '评论横穿画面的快慢';

	/// zh-CN: '弹幕密度'
	String get danmakuDensity => '弹幕密度';

	/// zh-CN: '同时最多占几行画面'
	String get danmakuDensityDesc => '同时最多占几行画面';

	/// zh-CN: '少'
	String get danmakuDensitySparse => '少';

	/// zh-CN: '中'
	String get danmakuDensityNormal => '中';

	/// zh-CN: '多'
	String get danmakuDensityDense => '多';

	/// zh-CN: '手机号，如 138…（境外 +区号 号码）'
	String get phonePlaceholder => '手机号，如 138…（境外 +区号 号码）';

	/// zh-CN: '发送验证码'
	String get phoneSend => '发送验证码';

	/// zh-CN: '验证码'
	String get phoneCodePlaceholder => '验证码';

	/// zh-CN: '登录'
	String get phoneVerify => '登录';

	/// zh-CN: '验证码已发送到'
	String get phoneSent => '验证码已发送到';

	/// zh-CN: '用手机号登录'
	String get accountPhoneToggle => '用手机号登录';

	/// zh-CN: '扫码登录'
	String get accountQrToggle => '扫码登录';

	/// zh-CN: '全{count}集'
	String allEpisodesCount({required Object count}) => '全${count}集';

	/// zh-CN: '观看完整短剧'
	String get feedWatchFull => '观看完整短剧';

	/// zh-CN: '全屏观看'
	String get feedWatchFullscreen => '全屏观看';

	/// zh-CN: '重置'
	String get filterReset => '重置';

	/// zh-CN: '全部条件'
	String get filterNone => '全部条件';

	/// zh-CN: '红果官网热播榜'
	String get rankSource => '红果官网热播榜';

	/// zh-CN: '榜单题材'
	String get rankFilterTitle => '榜单题材';

	/// zh-CN: '全部题材'
	String get rankTopicAll => '全部题材';

	/// zh-CN: '筛选后仍按原榜名次排列'
	String get rankKeepsPlaces => '筛选后仍按原榜名次排列';

	/// zh-CN: '读取中…'
	String get rankReading => '读取中…';

	/// zh-CN: '本榜暂无符合条件的作品，可切换题材'
	String get rankEmptyTopic => '本榜暂无符合条件的作品，可切换题材';

	/// zh-CN: '{count} 部'
	String rankSeriesCount({required Object count}) => '${count} 部';

	/// zh-CN: '已于 {time} 更新'
	String rankUpdated({required Object time}) => '已于 ${time} 更新';

	/// zh-CN: '刷新'
	String get refresh => '刷新';

	/// zh-CN: '联想暂不可用，可直接按搜索'
	String get suggestOff => '联想暂不可用，可直接按搜索';

	/// zh-CN: '最近搜索'
	String get searchHistory => '最近搜索';

	/// zh-CN: '清空历史'
	String get searchHistoryClear => '清空历史';

	/// zh-CN: '删除「{word}」'
	String searchHistoryRemove({required Object word}) => '删除「${word}」';

	/// zh-CN: '筛选'
	String get filter => '筛选';

	/// zh-CN: '筛选条件'
	String get filterPanelTitle => '筛选条件';

	/// zh-CN: '完成'
	String get filterDone => '完成';

	/// zh-CN: '红果号：{id}'
	String accountIdValue({required Object id}) => '红果号：${id}';

	/// zh-CN: '复制'
	String get copyAccountId => '复制';

	/// zh-CN: '已复制'
	String get copied => '已复制';

	/// zh-CN: '分享'
	String get share => '分享';

	/// zh-CN: '链接已复制'
	String get shareCopied => '链接已复制';

	/// zh-CN: '正在读取…'
	String get accountReading => '正在读取…';

	/// zh-CN: '尚未读取'
	String get accountNotRead => '尚未读取';

	/// zh-CN: '已读取 {count} 部'
	String accountReadCount({required Object count}) => '已读取 ${count} 部';

	/// zh-CN: '已看完'
	String get historyFilterWatched => '已看完';

	/// zh-CN: '未看完'
	String get historyFilterUnwatched => '未看完';

	/// zh-CN: '定时停止'
	String get sleep => '定时停止';

	/// zh-CN: '关闭定时停止'
	String get sleepOff => '关闭定时停止';

	/// zh-CN: '{minutes} 分钟后'
	String sleepAfter({required Object minutes}) => '${minutes} 分钟后';

	/// zh-CN: '{count} 分钟后'
	String sleepMinutes({required Object count}) => '${count} 分钟后';

	/// zh-CN: '本集播完'
	String get sleepThisEpisode => '本集播完';

	/// zh-CN: '再播完 {count} 集'
	String sleepAfterEpisodes({required Object count}) => '再播完 ${count} 集';

	/// zh-CN: '再播完 {count} 集'
	String sleepEpisodes({required Object count}) => '再播完 ${count} 集';

	/// zh-CN: '定时停止已生效 · 观看位置已保存 · 按播放可继续'
	String get sleepStopped => '定时停止已生效 · 观看位置已保存 · 按播放可继续';

	/// zh-CN: '立即重试'
	String get retryNow => '立即重试';

	/// zh-CN: '尝试 {height}P'
	String retryLower({required Object height}) => '尝试 ${height}P';

	/// zh-CN: '返回选集'
	String get backToEpisodes => '返回选集';

	/// zh-CN: '停止自动重试'
	String get stopAutoRetry => '停止自动重试';

	/// zh-CN: '即将重试 {attempt}/3 · {seconds} 秒后'
	String autoRetry({required Object attempt, required Object seconds}) => '即将重试 ${attempt}/3 · ${seconds} 秒后';

	/// zh-CN: '已停止自动重试。可手动重试或切换清晰度。'
	String get autoRetryStopped => '已停止自动重试。可手动重试或切换清晰度。';

	/// zh-CN: '已自动重试 3 次，仍无法播放。可手动重试或切换清晰度。'
	String get retryExhausted => '已自动重试 3 次，仍无法播放。可手动重试或切换清晰度。';

	/// zh-CN: '当前没有网络 · 联网后会自动接着播'
	String get waitingForNetwork => '当前没有网络 · 联网后会自动接着播';

	/// zh-CN: '设备解码记录'
	String get decoderLessons => '设备解码记录';

	/// zh-CN: '已记住 {count} 条解码失败，选流时会跳过它们'
	String decoderLessonsCount({required Object count}) => '已记住 ${count} 条解码失败，选流时会跳过它们';

	/// zh-CN: '还没有解码失败记录，选流按平台声明'
	String get decoderLessonsEmpty => '还没有解码失败记录，选流按平台声明';

	/// zh-CN: '将清除已记住的 {count} 条解码失败记录，选流恢复按平台声明'
	String decoderLessonsResetDesc({required Object count}) => '将清除已记住的 ${count} 条解码失败记录，选流恢复按平台声明';

	/// zh-CN: '已清除 {count} 条设备解码记录'
	String decoderResetDone({required Object count}) => '已清除 ${count} 条设备解码记录';

	/// zh-CN: '检查更新'
	String get favoriteCheck => '检查更新';

	/// zh-CN: '检查更新 {done}/{total}…'
	String favoriteChecking({required Object done, required Object total}) => '检查更新 ${done}/${total}…';

	/// zh-CN: '已检查 {done}/{total} 部 · 检查完成'
	String favoriteChecked({required Object done, required Object total}) => '已检查 ${done}/${total} 部 · 检查完成';

	/// zh-CN: '已检查 {done}/{total} 部 · {failures} 部失败，稍后可重试'
	String favoriteCheckedSome({required Object done, required Object total, required Object failures}) => '已检查 ${done}/${total} 部 · ${failures} 部失败，稍后可重试';

	/// zh-CN: '最近一小时已检查，可手动刷新'
	String get favoriteRecentCheck => '最近一小时已检查，可手动刷新';

	/// zh-CN: '收藏后可检查新集'
	String get favoriteNoFavorites => '收藏后可检查新集';

	/// zh-CN: '新增 {count} 集'
	String favoriteAdded({required Object count}) => '新增 ${count} 集';

	/// zh-CN: '共 {total} 集'
	String favoriteTotal({required Object total}) => '共 ${total} 集';

	/// zh-CN: '共 {total} 集（+{added}）'
	String favoriteTotalAdded({required Object total, required Object added}) => '共 ${total} 集（+${added}）';

	/// zh-CN: '总集数待更新'
	String get favoriteTotalPending => '总集数待更新';

	/// zh-CN: '看到第 {index} 集'
	String favoriteWatchedTo({required Object index}) => '看到第 ${index} 集';

	/// zh-CN: '{count} 部有新集'
	String favoriteBadge({required Object count}) => '${count} 部有新集';

	/// zh-CN: '剧评'
	String get reviews => '剧评';

	/// zh-CN: '本集评论'
	String get reviewsEpisode => '本集评论';

	/// zh-CN: '整剧剧评'
	String get reviewsSeries => '整剧剧评';

	/// zh-CN: '还没有剧评'
	String get reviewsEmpty => '还没有剧评';

	/// zh-CN: '评分 {score}'
	String rating({required Object score}) => '评分 ${score}';

	/// zh-CN: '{count} 人评分'
	String ratingCount({required Object count}) => '${count} 人评分';

	/// zh-CN: '评分'
	String get statRating => '评分';

	/// zh-CN: '热度'
	String get statHot => '热度';

	/// zh-CN: '已完结'
	String get finished => '已完结';

	/// zh-CN: '热度 {value}'
	String hot({required Object value}) => '热度 ${value}';

	/// zh-CN: '默认下载清晰度'
	String get downloadQuality => '默认下载清晰度';

	/// zh-CN: '下载时向平台请求的清晰度档位。'
	String get downloadQualityDesc => '下载时向平台请求的清晰度档位。';

	/// zh-CN: '{held}集/{total}集'
	String downloadHeldOfTotal({required Object held, required Object total}) => '${held}集/${total}集';

	/// zh-CN: '下载预览'
	String get previewTitle => '下载预览';

	/// zh-CN: '这一集还没有下载完成的文件'
	String get previewUnavailable => '这一集还没有下载完成的文件';

	/// zh-CN: '换一个筛选，或先去播放页添加下载。'
	String get downloadFilterEmptyDesc => '换一个筛选，或先去播放页添加下载。';

	/// zh-CN: '还没有下载任务'
	String get downloadEmpty => '还没有下载任务';

	/// zh-CN: '在剧集播放页点「下载」，任务会出现在这里。'
	String get downloadEmptyDesc => '在剧集播放页点「下载」，任务会出现在这里。';

	/// zh-CN: '下载'
	String get download => '下载';

	/// zh-CN: '该集已在下载队列'
	String get downloadDuplicate => '该集已在下载队列';

	/// zh-CN: '已下载'
	String get downloaded => '已下载';

	/// zh-CN: '已下载 {name}'
	String downloadDone({required Object name}) => '已下载 ${name}';

	/// zh-CN: '打开剧集页'
	String get cardOpenSeries => '打开剧集页';

	/// zh-CN: '复制详情页链接'
	String get cardCopyLink => '复制详情页链接';

	/// zh-CN: '这部剧还没有可下载的剧集'
	String get cardNoEpisodes => '这部剧还没有可下载的剧集';

	/// zh-CN: '已选 {count: int} 条'
	String historySelectedCount({required int count}) => '已选 ${count} 条';

	/// zh-CN: '已选 {count: int} 部'
	String favoritesSelectedCount({required int count}) => '已选 ${count} 部';

	/// zh-CN: '{count: int} 部在线'
	String reservationsOnlineCount({required int count}) => '${count} 部在线';

	/// zh-CN: '{count: int} 部待播'
	String reservationsUpcomingCount({required int count}) => '${count} 部待播';

	/// zh-CN: '搜索建议'
	String get searchSuggestions => '搜索建议';

	/// zh-CN: '登录态没有下发，请重试'
	String get loginSessionMissing => '登录态没有下发，请重试';

	/// zh-CN: '上一次登录确认还在进行，请稍候再试'
	String get loginVerifyBusy => '上一次登录确认还在进行，请稍候再试';

	/// zh-CN: '响应格式已变化（{error}）'
	String officialFormatChanged({required Object error}) => '响应格式已变化（${error}）';

	/// zh-CN: '页面没有内容数据'
	String get pageEmpty => '页面没有内容数据';

	/// zh-CN: '页面数据格式错误'
	String get pageDataMalformed => '页面数据格式错误';

	/// zh-CN: '页面数据不完整'
	String get pageDataIncomplete => '页面数据不完整';

	/// zh-CN: '剧集榜单暂不可用'
	String get boardUnavailable => '剧集榜单暂不可用';

	/// zh-CN: '剧集榜单格式已变化'
	String get boardFormatChanged => '剧集榜单格式已变化';

	/// zh-CN: '剧集分页信息缺失'
	String get boardPageMissing => '剧集分页信息缺失';

	/// zh-CN: '榜单页数超出预期'
	String get boardPageOverflow => '榜单页数超出预期';

	/// zh-CN: '榜单未读完整'
	String get boardIncomplete => '榜单未读完整';

	/// zh-CN: '剧集详情暂不可用'
	String get detailUnavailable => '剧集详情暂不可用';

	/// zh-CN: '分集暂不可用'
	String get episodesUnavailable => '分集暂不可用';

	/// zh-CN: '分集数据异常'
	String get episodesDataBad => '分集数据异常';

	/// zh-CN: '搜索联想暂不可用'
	String get suggestUnavailable => '搜索联想暂不可用';

	/// zh-CN: '搜索页码不匹配'
	String get searchPageMismatch => '搜索页码不匹配';

	/// zh-CN: '搜索数据结构已变化'
	String get searchFormatChanged => '搜索数据结构已变化';

	/// zh-CN: '分类服务暂不可用'
	String get categoriesUnavailable => '分类服务暂不可用';

	/// zh-CN: '分类数据缺失'
	String get categoryDataMissing => '分类数据缺失';

	/// zh-CN: '分类剧集列表缺失'
	String get categoryListMissing => '分类剧集列表缺失';

	/// zh-CN: '分类剧集格式异常'
	String get categoryItemsMalformed => '分类剧集格式异常';

	/// zh-CN: '分类筛选条件缺失'
	String get categoryFilterMissing => '分类筛选条件缺失';

	/// zh-CN: '分类续页信息异常'
	String get categoryNextBad => '分类续页信息异常';

	/// zh-CN: '搜索接口暂不可用'
	String get searchUnavailable => '搜索接口暂不可用';

	/// zh-CN: '搜索词过长，请缩短后再试'
	String get searchQueryTooLong => '搜索词过长，请缩短后再试';

	/// zh-CN: '搜索格式异常'
	String get searchItemsMalformed => '搜索格式异常';

	/// zh-CN: '剧集搜索暂不可用'
	String get searchServiceUnavailable => '剧集搜索暂不可用';

	/// zh-CN: '分集编号异常'
	String get episodeIdBad => '分集编号异常';

	/// zh-CN: '播放信息为空'
	String get playInfoEmpty => '播放信息为空';

	/// zh-CN: '播放模型为空'
	String get playModelEmpty => '播放模型为空';

	/// zh-CN: '播放接口暂不可用（错误码 {code}）'
	String playUnavailable({required Object code}) => '播放接口暂不可用（错误码 ${code}）';

	/// zh-CN: '播放地址格式异常'
	String get playUrlMalformed => '播放地址格式异常';

	/// zh-CN: '没有播放资源'
	String get playNoResource => '没有播放资源';

	/// zh-CN: '没有可用清晰度'
	String get playNoQuality => '没有可用清晰度';

	/// zh-CN: '没有可播放的清晰度'
	String get playNoPlayableQuality => '没有可播放的清晰度';

	/// zh-CN: '评论读取失败（HTTP {code}）'
	String commentReadFailed({required Object code}) => '评论读取失败（HTTP ${code}）';

	/// zh-CN: '评论响应格式异常（{error}）'
	String commentFormatChanged({required Object error}) => '评论响应格式异常（${error}）';

	/// zh-CN: '评论响应格式异常'
	String get commentFormatBad => '评论响应格式异常';

	/// zh-CN: '剧集编号无效'
	String get episodeIdInvalid => '剧集编号无效';

	/// zh-CN: '评论游标无效'
	String get commentCursorInvalid => '评论游标无效';

	/// zh-CN: '评论接口未返回成功数据'
	String get commentNoSuccess => '评论接口未返回成功数据';

	/// zh-CN: '评论数据缺失'
	String get commentDataMissing => '评论数据缺失';

	/// zh-CN: '评论列表信息缺失'
	String get commentListMissing => '评论列表信息缺失';

	/// zh-CN: '弹幕时间段无效'
	String get danmakuRangeInvalid => '弹幕时间段无效';

	/// zh-CN: '弹幕接口未返回成功数据'
	String get danmakuNoSuccess => '弹幕接口未返回成功数据';

	/// zh-CN: '弹幕数据缺失'
	String get danmakuDataMissing => '弹幕数据缺失';

	/// zh-CN: '请求失败（HTTP {code}）'
	String httpFailed({required Object code}) => '请求失败（HTTP ${code}）';

	/// zh-CN: '推荐请求失败（HTTP {code}）'
	String feedHttpFailed({required Object code}) => '推荐请求失败（HTTP ${code}）';

	/// zh-CN: '推荐接口返回空响应，请稍后重试'
	String get feedEmptyResponse => '推荐接口返回空响应，请稍后重试';

	/// zh-CN: '推荐数据格式已变化（{error}）'
	String feedFormatChangedDetail({required Object error}) => '推荐数据格式已变化（${error}）';

	/// zh-CN: '推荐数据格式已变化'
	String get feedFormatChanged => '推荐数据格式已变化';

	/// zh-CN: '推荐暂不可用（错误码 {code}），请稍后刷新'
	String feedUnavailable({required Object code}) => '推荐暂不可用（错误码 ${code}），请稍后刷新';

	/// zh-CN: '暂时没有新的推荐，请稍后换一批'
	String get feedNoMoreItems => '暂时没有新的推荐，请稍后换一批';

	/// zh-CN: '推荐分页标记无效'
	String get feedCursorInvalid => '推荐分页标记无效';

	/// zh-CN: '分类推荐列表缺失'
	String get feedCategoryListMissing => '分类推荐列表缺失';

	/// zh-CN: '视频服务器没有报告资源大小'
	String get proxyNoLength => '视频服务器没有报告资源大小';

	/// zh-CN: '视频服务器不支持分段读取（HTTP {code}）'
	String proxyRangeUnsupported({required Object code}) => '视频服务器不支持分段读取（HTTP ${code}）';

	/// zh-CN: '视频分段响应异常'
	String get proxyRangeMalformed => '视频分段响应异常';

	/// zh-CN: '视频分段响应与请求不符'
	String get proxyRangeMismatch => '视频分段响应与请求不符';

	/// zh-CN: '账号接口返回空响应，请稍后重试'
	String get accountEmptyResponse => '账号接口返回空响应，请稍后重试';

	/// zh-CN: '账号接口返回格式异常'
	String get accountFormatBad => '账号接口返回格式异常';

	/// zh-CN: '账号接口不可用（错误码 {code}），请重新登录或稍后重试'
	String accountUnavailable({required Object code}) => '账号接口不可用（错误码 ${code}），请重新登录或稍后重试';

	/// zh-CN: '账号资料为空'
	String get accountProfileEmpty => '账号资料为空';

	/// zh-CN: '登录态未通过账号验证，请重新登录'
	String get accountAuthFailed => '登录态未通过账号验证，请重新登录';

	/// zh-CN: '云端历史数据格式已变化'
	String get cloudHistoryFormatChanged => '云端历史数据格式已变化';

	/// zh-CN: '账户收藏数据格式已变化'
	String get cloudFavoritesFormatChanged => '账户收藏数据格式已变化';

	/// zh-CN: '账户收藏列表格式已变化'
	String get cloudFavoritesListMalformed => '账户收藏列表格式已变化';

	/// zh-CN: '账户收藏条目格式已变化'
	String get cloudFavoritesItemMalformed => '账户收藏条目格式已变化';

	/// zh-CN: '预约数据格式已变化，请稍后重试'
	String get reservationFormatChanged => '预约数据格式已变化，请稍后重试';

	/// zh-CN: '预约列表格式已变化，请稍后重试'
	String get reservationListMalformed => '预约列表格式已变化，请稍后重试';

	/// zh-CN: '播放设备注册失败'
	String get deviceRegisterFailed => '播放设备注册失败';

	/// zh-CN: '无法生成请求签名'
	String get signFailed => '无法生成请求签名';

	/// zh-CN: '连接官网超时，请重试'
	String get loginConnectTimeout => '连接官网超时，请重试';

	/// zh-CN: '官网登录响应超时，请重试'
	String get loginResponseTimeout => '官网登录响应超时，请重试';

	/// zh-CN: '无法连接登录服务，请检查网络后重试'
	String get loginNetworkFailed => '无法连接登录服务，请检查网络后重试';

	/// zh-CN: '官网登录返回格式异常'
	String get loginFormatBad => '官网登录返回格式异常';

	/// zh-CN: '官网登录失败'
	String get loginFailedGeneric => '官网登录失败';

	/// zh-CN: '{message}（错误码 {code}）'
	String loginFailedWithCode({required Object message, required Object code}) => '${message}（错误码 ${code}）';

	/// zh-CN: '二维码数据异常'
	String get qrDataMalformed => '二维码数据异常';

	/// zh-CN: '请先获取二维码'
	String get qrNotReady => '请先获取二维码';

	/// zh-CN: '二维码已过期，请重新获取'
	String get qrExpired => '二维码已过期，请重新获取';

	/// zh-CN: '登录确认跳转到不支持的站点'
	String get loginUnsupportedSite => '登录确认跳转到不支持的站点';

	/// zh-CN: '登录确认地址无效'
	String get loginInvalidConfirmUrl => '登录确认地址无效';

	/// zh-CN: '登录确认失败（HTTP {code}）'
	String loginConfirmHttpFailed({required Object code}) => '登录确认失败（HTTP ${code}）';

	/// zh-CN: '登录确认跳转次数过多'
	String get loginTooManyRedirects => '登录确认跳转次数过多';

	/// zh-CN: '请先发送验证码'
	String get codeNotSent => '请先发送验证码';

	/// zh-CN: '官网尚未下发登录态，请先在手机确认登录'
	String get loginStateNotReady => '官网尚未下发登录态，请先在手机确认登录';

	/// zh-CN: '评论编号异常'
	String get reviewIdBad => '评论编号异常';

	/// zh-CN: '评论分集不匹配'
	String get reviewEpisodeMismatch => '评论分集不匹配';

	/// zh-CN: '剧评剧集不匹配'
	String get reviewSeriesMismatch => '剧评剧集不匹配';

	/// zh-CN: '公开评论格式已变化'
	String get publicCommentsFormatChanged => '公开评论格式已变化';

	/// zh-CN: '公开剧评格式已变化'
	String get publicReviewsFormatChanged => '公开剧评格式已变化';

	/// zh-CN: '公开评论读取失败（HTTP {code}）'
	String publicReviewsHttpFailed({required Object code}) => '公开评论读取失败（HTTP ${code}）';

	/// zh-CN: '公开评论页面过大'
	String get publicReviewsPageTooLarge => '公开评论页面过大';

	/// zh-CN: '相关作品接口暂无响应'
	String get relatedNoResponse => '相关作品接口暂无响应';

	/// zh-CN: '相关作品暂时无法加载'
	String get relatedLoadFailed => '相关作品暂时无法加载';

	/// zh-CN: '只有待上线作品可以预约'
	String get reserveOnlyUpcoming => '只有待上线作品可以预约';

	/// zh-CN: '预约响应格式已变化（{error}）'
	String reserveFormatChangedDetail({required Object error}) => '预约响应格式已变化（${error}）';

	/// zh-CN: '预约未成功（错误码 {code}），请稍后重试'
	String reserveNotAccepted({required Object code}) => '预约未成功（错误码 ${code}），请稍后重试';

	/// zh-CN: '相关作品响应格式已变化（{error}）'
	String relatedFormatChangedDetail({required Object error}) => '相关作品响应格式已变化（${error}）';

	/// zh-CN: '相关作品接口暂不可用'
	String get relatedUnavailable => '相关作品接口暂不可用';

	/// zh-CN: '相关作品数据格式已变化'
	String get relatedFormatChanged => '相关作品数据格式已变化';

	/// zh-CN: '第{index: int}季'
	String seasonLabel({required int index}) => '第${index}季';

	/// zh-CN: '搜索响应格式已变化'
	String get searchResponseFormatChanged => '搜索响应格式已变化';

	/// zh-CN: '播放地址为空'
	String get playUrlEmpty => '播放地址为空';

	/// zh-CN: '类型'
	String get dimGenre => '类型';

	/// zh-CN: '主题'
	String get dimTheme => '主题';

	/// zh-CN: '设定'
	String get dimRole => '设定';

	/// zh-CN: '背景'
	String get dimEpoch => '背景';

	/// zh-CN: '推荐'
	String get dimSort => '推荐';

	/// zh-CN: '受众'
	String get dimGender => '受众';

	/// zh-CN: '时间'
	String get dimTime => '时间';

	/// zh-CN: '状态'
	String get dimStatus => '状态';

	/// zh-CN: '全 {count: int} 集'
	String totalEpisodes({required int count}) => '全 ${count} 集';

	/// zh-CN: '你的手机'
	String get maskedPhoneFallback => '你的手机';

	/// zh-CN: '加入账户收藏失败，请稍后再试'
	String get cloudFavoriteSaveFailed => '加入账户收藏失败，请稍后再试';

	/// zh-CN: '自动最佳（不超过 1080P）'
	String get qualityBestCapped => '自动最佳（不超过 1080P）';

	/// zh-CN: '加入账户收藏'
	String get cloudFavoriteAdd => '加入账户收藏';

	/// zh-CN: '移出账户收藏'
	String get cloudFavoriteRemove => '移出账户收藏';

	/// zh-CN: '已加入账户收藏'
	String get cloudFavoriteAddedDone => '已加入账户收藏';

	/// zh-CN: '已移出账户收藏'
	String get cloudFavoriteRemovedDone => '已移出账户收藏';

	/// zh-CN: '移出账户收藏失败，请稍后再试'
	String get cloudFavoriteRemoveFailed => '移出账户收藏失败，请稍后再试';

	/// zh-CN: '账户收藏'
	String get accountFavoriteMenu => '账户收藏';

	/// zh-CN: '登录红果账户'
	String get loginGateTitle => '登录红果账户';

	/// zh-CN: '立即登录'
	String get signInNow => '立即登录';

	/// zh-CN: '本机收藏'
	String get localFavoritesLabel => '本机收藏';

	/// zh-CN: '本机 {count}'
	String sourceLocalCount({required Object count}) => '本机 ${count}';

	/// zh-CN: '云端 {count}'
	String sourceCloudCount({required Object count}) => '云端 ${count}';

	/// zh-CN: '看到此'
	String get resumeHereMark => '看到此';

	/// zh-CN: '播放中'
	String get playingNowMark => '播放中';

	/// zh-CN: '按最近观看集推算，跳看可能造成中间集标记偏差'
	String get watchedEstimateHint => '按最近观看集推算，跳看可能造成中间集标记偏差';

	/// zh-CN: '继续观看 · 第 {index} 集'
	String continueEpisodeNumber({required Object index}) => '继续观看 · 第 ${index} 集';

	/// zh-CN: '立即播放 · 第 {index} 集'
	String playFirstEpisodeNow({required Object index}) => '立即播放 · 第 ${index} 集';

	/// zh-CN: '从头看本集'
	String get watchFromStartThis => '从头看本集';

	/// zh-CN: '第 {index} 集 · {time}'
	String historyEpisodeClock({required Object index, required Object time}) => '第 ${index} 集 · ${time}';

	/// zh-CN: '续播'
	String get resumePlayVerb => '续播';

	/// zh-CN: '在看'
	String get historyFilterWatching => '在看';

	/// zh-CN: '已看完(整部)'
	String get historyFilterSeriesDone => '已看完(整部)';

	/// zh-CN: '云端还没有观看历史'
	String get accountHistoryEmptyCloud => '云端还没有观看历史';

	/// zh-CN: '账户收藏还是空的'
	String get accountFavoritesEmptyCloud => '账户收藏还是空的';

	/// zh-CN: '还没有本机收藏'
	String get emptyFavoritesTitle => '还没有本机收藏';

	/// zh-CN: '还没有观看历史'
	String get emptyHistoryTitle => '还没有观看历史';

	/// zh-CN: '去找剧'
	String get goFindDrama => '去找剧';

	/// zh-CN: '清除筛选'
	String get clearFilterAction => '清除筛选';

	/// zh-CN: '查看全部 ({count})'
	String viewAllCount({required Object count}) => '查看全部 (${count})';

	/// zh-CN: '本页命中 {count} 条'
	String filterHitCount({required Object count}) => '本页命中 ${count} 条';

	/// zh-CN: '在全部结果中搜索'
	String get onlineSearchHintBar => '在全部结果中搜索';

	/// zh-CN: '已提交预约，待列表确认'
	String get reserveSubmittedPending => '已提交预约，待列表确认';

	/// zh-CN: '登录后可预约'
	String get reserveLoginRequired => '登录后可预约';

	/// zh-CN: '去登录'
	String get reserveLoginAction => '去登录';

	/// zh-CN: '未上线预约条目：可在红果 App 查看上线进度与管理预约'
	String get reservationAppOnlyNote => '未上线预约条目：可在红果 App 查看上线进度与管理预约';

	/// zh-CN: '查看剧集详情'
	String get openSeriesDetailVerb => '查看剧集详情';

	/// zh-CN: '下载第 {index} 集（上次看到）'
	String downloadEpisodeLastSeen({required Object index}) => '下载第 ${index} 集（上次看到）';

	/// zh-CN: '下载第 1 集'
	String get downloadEpisodeFirst => '下载第 1 集';

	/// zh-CN: '下载选中 ({count})'
	String downloadSelectedCount({required Object count}) => '下载选中 (${count})';

	/// zh-CN: '已加入队列 {queued} 集 · 重复 {duplicate} 集 · 失败 {failed} 集'
	String batchDownloadSummary({required Object queued, required Object duplicate, required Object failed}) => '已加入队列 ${queued} 集 · 重复 ${duplicate} 集 · 失败 ${failed} 集';

	/// zh-CN: '选集下载'
	String get episodesDownloadVerb => '选集下载';

	/// zh-CN: '已选 {count} 集'
	String selectedCountSimple({required Object count}) => '已选 ${count} 集';

	/// zh-CN: '正序 / 倒序'
	String get sortOrderToggle => '正序 / 倒序';

	/// zh-CN: '受信息区总开关控制'
	String get metaChildDisabledHint => '受信息区总开关控制';

	/// zh-CN: '桌面悬停试播预览'
	String get hoverPreviewSwitch => '桌面悬停试播预览';

	/// zh-CN: '鼠标在海报卡上停留片刻时静音试播第一集'
	String get hoverPreviewSwitchDesc => '鼠标在海报卡上停留片刻时静音试播第一集';

	/// zh-CN: '预览榜单字段样例'
	String get cardSampleRankMode => '预览榜单字段样例';

	/// zh-CN: '普通列表样例：含剧名、集数与分类；评分、名次、标签仅特定接口下发'
	String get cardSamplePlainCaption => '普通列表样例：含剧名、集数与分类；评分、名次、标签仅特定接口下发';

	/// zh-CN: '榜单字段样例：评分、名次、角标与追剧数仅榜单接口下发，普通页自动隐藏'
	String get cardSampleRankCaption => '榜单字段样例：评分、名次、角标与追剧数仅榜单接口下发，普通页自动隐藏';

	/// zh-CN: '全局排版偏好：同时作用于红果各浏览页'
	String get globalLayoutPrefCaption => '全局排版偏好：同时作用于红果各浏览页';

	/// zh-CN: '已恢复默认设置'
	String get resetDefaultsDone => '已恢复默认设置';

	/// zh-CN: '沉浸流'
	String get homeModeFeed => '沉浸流';

	/// zh-CN: '海报墙'
	String get homeModeWall => '海报墙';

	/// zh-CN: '全屏横屏观看'
	String get feedLandscapeFullscreen => '全屏横屏观看';

	/// zh-CN: '播放第 {index} 集'
	String feedPlayNextEpisode({required Object index}) => '播放第 ${index} 集';

	/// zh-CN: '刚刚'
	String get timeJustNow => '刚刚';

	/// zh-CN: '{count} 分钟前'
	String timeMinutesAgo({required Object count}) => '${count} 分钟前';

	/// zh-CN: '{count} 小时前'
	String timeHoursAgo({required Object count}) => '${count} 小时前';

	/// zh-CN: '{count} 天前'
	String timeDaysAgo({required Object count}) => '${count} 天前';

	/// zh-CN: '赞 {count}'
	String likeCountReadonly({required Object count}) => '赞 ${count}';

	/// zh-CN: '共 {total} 条剧评'
	String reviewTotalText({required Object total}) => '共 ${total} 条剧评';

	/// zh-CN: '源页仅展示前 {shown} 条，按红果公开页排序'
	String reviewFirstPageOnlyNote({required Object shown}) => '源页仅展示前 ${shown} 条，按红果公开页排序';

	/// zh-CN: '红果评论与剧评为只读同步'
	String get reviewsReadonlyNote => '红果评论与剧评为只读同步';

	/// zh-CN: '第 {index} 集评论'
	String episodeCommentsTab({required Object index}) => '第 ${index} 集评论';

	/// zh-CN: '全剧剧评'
	String get seriesReviewsTab => '全剧剧评';

	/// zh-CN: '切换评论剧集'
	String get pickCommentEpisode => '切换评论剧集';

	/// zh-CN: '即将播放第 {index} 集'
	String nextEpisodeCountdownTitle({required Object index}) => '即将播放第 ${index} 集';

	/// zh-CN: '立即播放'
	String get playNowVerb => '立即播放';

	/// zh-CN: '取消连播'
	String get cancelAutoplayVerb => '取消连播';

	/// zh-CN: '自动连播下一集'
	String get autoPlayNextLabel => '自动连播下一集';

	/// zh-CN: '选择剧集'
	String get selectEpisodesPanel => '选择剧集';

	/// zh-CN: '返回详情'
	String get backToDetailVerb => '返回详情';

	/// zh-CN: '重新播放本集？'
	String get replayCurrentEpisodeTitle => '重新播放本集？';

	/// zh-CN: '本集正在播放，将从第 0 秒重新播放。'
	String get replayCurrentEpisodeBody => '本集正在播放，将从第 0 秒重新播放。';

	/// zh-CN: '重播本集'
	String get replayFromStartVerb => '重播本集';

	/// zh-CN: '网站源'
	String get webSourceTier => '网站源';

	/// zh-CN: '网站源（单档）'
	String get webSourceSingleTier => '网站源（单档）';

	/// zh-CN: '仅列出当前流真实下发的档位'
	String get qualityLadderOnlyReal => '仅列出当前流真实下发的档位';

	/// zh-CN: '文件已清理'
	String get downloadFileCleaned => '文件已清理';

	/// zh-CN: '重新下载'
	String get redownloadVerb => '重新下载';

	/// zh-CN: '播放全部'
	String get playAllEpisodesVerb => '播放全部';

	/// zh-CN: '详情与选集'
	String get feedDetailEntry => '详情与选集';

	/// zh-CN: '查看预约预览'
	String get reservationPreviewOpen => '查看预约预览';

	/// zh-CN: '重新加载当前集'
	String get reloadCurrentEpisode => '重新加载当前集';

	/// zh-CN: '{count} 个条件'
	String activeFilterCount({required Object count}) => '${count} 个条件';

	/// zh-CN: '云端'
	String get cloudSourceLabel => '云端';

	/// zh-CN: '正序'
	String get sortAscendingLabel => '正序';

	/// zh-CN: '简介'
	String get introLabel => '简介';

	/// zh-CN: '选集'
	String get feedSelectEpisodes => '选集';

	/// zh-CN: '内容由 AI 生成'
	String get feedAiNotice => '内容由 AI 生成';

	/// zh-CN: '不感兴趣'
	String get feedDislike => '不感兴趣';

	/// zh-CN: '已隐藏《{title}》'
	String feedDislikeDone({required Object title}) => '已隐藏《${title}》';

	/// zh-CN: '撤销'
	String get feedDislikeUndo => '撤销';

	/// zh-CN: '{count} 条评论'
	String feedCommentsCount({required Object count}) => '${count} 条评论';

	/// zh-CN: '默认倍速'
	String get feedSpeedDefaultTitle => '默认倍速';

	/// zh-CN: '新打开的剧集按这个倍速播放。'
	String get feedSpeedDefaultDesc => '新打开的剧集按这个倍速播放。';

	/// zh-CN: '画幅设置'
	String get feedFitTitle => '画幅设置';

	/// zh-CN: '弹幕设置'
	String get feedDanmakuSettingsTitle => '弹幕设置';

	/// zh-CN: '下载本集'
	String get feedDownloadEpisode => '下载本集';

	/// zh-CN: '下载整剧'
	String get feedDownloadSeries => '下载整剧';

	/// zh-CN: '详情页'
	String get feedDetailPage => '详情页';

	/// zh-CN: '首页形态'
	String get feedHomeFormTitle => '首页形态';

	/// zh-CN: '沉浸流一次一部全屏播放；海报墙按网格浏览。'
	String get feedHomeFormDesc => '沉浸流一次一部全屏播放；海报墙按网格浏览。';

	/// zh-CN: '预约'
	String get theaterReservations => '预约';

	/// zh-CN: '点击登录'
	String get mineTapToSignIn => '点击登录';

	/// zh-CN: '历史'
	String get mineHistory => '历史';

	/// zh-CN: '外观'
	String get mineAppearance => '外观';

	/// zh-CN: '红果设置'
	String get mineSettings => '红果设置';

	/// zh-CN: '更新至 {count} 季'
	String detailSeasonsLine({required Object count}) => '更新至 ${count} 季';

	/// zh-CN: '收藏量'
	String get detailCollectCount => '收藏量';

	/// zh-CN: '找剧'
	String get theaterTabFind => '找剧';

	/// zh-CN: '红果热播榜'
	String get theaterRankBannerTitle => '红果热播榜';

	/// zh-CN: '刷新云端'
	String get mineCloudRefresh => '刷新云端';

	/// zh-CN: '检查收藏更新'
	String get mineCheckFavorites => '检查收藏更新';

	/// zh-CN: '登录后同步收藏、历史与预约'
	String get mineSignInHint => '登录后同步收藏、历史与预约';
}

// Path: huya
class Translations$huya$zh_CN {
	Translations$huya$zh_CN.internal(this._root);

	final Translations _root; // ignore: unused_field

	// Translations

	/// zh-CN: '首页'
	String get home => '首页';

	/// zh-CN: '频道'
	String get channels => '频道';

	/// zh-CN: '排行榜'
	String get rank => '排行榜';

	/// zh-CN: '个人'
	String get personal => '个人';

	/// zh-CN: '收藏'
	String get personalFavourites => '收藏';

	/// zh-CN: '关注'
	String get personalFollowing => '关注';

	/// zh-CN: '还没有收藏的视频'
	String get favouritesEmptyTitle => '还没有收藏的视频';

	/// zh-CN: '在视频页点收藏，视频会出现在这里。'
	String get favouritesEmptyDescription => '在视频页点收藏，视频会出现在这里。';

	/// zh-CN: '取消收藏'
	String get favouritesRemove => '取消收藏';

	/// zh-CN: '还没有关注的 UP 主'
	String get followingEmptyTitle => '还没有关注的 UP 主';

	/// zh-CN: '在视频页或 UP 主主页点关注，他们会出现在这里。'
	String get followingEmptyDescription => '在视频页或 UP 主主页点关注，他们会出现在这里。';

	/// zh-CN: '搜索虎牙视频'
	String get searchHint => '搜索虎牙视频';

	/// zh-CN: '最热'
	String get orderHot => '最热';

	/// zh-CN: '最新'
	String get orderNew => '最新';

	/// zh-CN: '最多播放'
	String get orderMost => '最多播放';

	/// zh-CN: '查看全部'
	String get more => '查看全部';

	/// zh-CN: '相关视频'
	String get related => '相关视频';

	/// zh-CN: '暂时没有相关视频'
	String get relatedEmpty => '暂时没有相关视频';

	/// zh-CN: '直播中'
	String get live => '直播中';

	/// zh-CN: '找到 {count: int} 个与“{word: String}”相关的视频'
	String searchResults({required int count, required String word}) => '找到 ${count} 个与“${word}”相关的视频';

	/// zh-CN: '没有找到相关视频'
	String get searchEmpty => '没有找到相关视频';

	/// zh-CN: '搜索历史'
	String get searchHistory => '搜索历史';

	/// zh-CN: '暂无搜索记录'
	String get searchHistoryEmpty => '暂无搜索记录';

	/// zh-CN: '清空'
	String get searchHistoryClear => '清空';

	/// zh-CN: '删除「{word}」'
	String searchHistoryRemove({required Object word}) => '删除「${word}」';

	/// zh-CN: '换个关键词再试试。'
	String get searchEmptyDescription => '换个关键词再试试。';

	/// zh-CN: '更新于 {time: String}'
	String rankUpdated({required String time}) => '更新于 ${time}';

	/// zh-CN: '首页暂时没有内容。'
	String get homeEmpty => '首页暂时没有内容。';

	/// zh-CN: '视频没有加载出来'
	String get errorTitle => '视频没有加载出来';

	/// zh-CN: '播放'
	String get views => '播放';

	/// zh-CN: '视频'
	String get videoCount => '视频';

	/// zh-CN: '粉丝'
	String get fans => '粉丝';

	/// zh-CN: '弹幕'
	String get danmaku => '弹幕';

	/// zh-CN: '{count} 个视频'
	String videos({required Object count}) => '${count} 个视频';

	/// zh-CN: '关注'
	String get followUp => '关注';

	/// zh-CN: '已关注'
	String get followedUp => '已关注';

	/// zh-CN: '排序'
	String get sort => '排序';

	/// zh-CN: '这个频道暂时没有视频。'
	String get emptyDescription => '这个频道暂时没有视频。';

	/// zh-CN: '该榜单暂时没有视频。'
	String get rankEmpty => '该榜单暂时没有视频。';

	/// zh-CN: '视频'
	String get tabVideos => '视频';

	/// zh-CN: '直播录像'
	String get tabReplays => '直播录像';

	/// zh-CN: 'TA 还没有直播回放'
	String get replayEmpty => 'TA 还没有直播回放';

	/// zh-CN: '试试这些'
	String get suggestTitle => '试试这些';

	/// zh-CN: '搜索'
	String get search => '搜索';

	/// zh-CN: '推荐'
	String get recommend => '推荐';

	/// zh-CN: '换一批'
	String get exchange => '换一批';

	/// zh-CN: '主页'
	String get profileHome => '主页';

	/// zh-CN: '热门推荐'
	String get hotRecommend => '热门推荐';

	/// zh-CN: '精彩视频'
	String get greatVideos => '精彩视频';

	/// zh-CN: '{count:int} 个视频'
	String headVideos({required int count}) => '${count} 个视频';

	/// zh-CN: '信息栏'
	String get infoColumn => '信息栏';

	/// zh-CN: '展开信息栏'
	String get infoColumnShow => '展开信息栏';

	/// zh-CN: '在虎牙视频页点「下载」，任务会出现在这里。'
	String get downloadQueueEmptyDesc => '在虎牙视频页点「下载」，任务会出现在这里。';

	/// zh-CN: '该视频没有可下载的清晰度'
	String get downloadNoQuality => '该视频没有可下载的清晰度';

	/// zh-CN: '搜索素材'
	String get materialSearchHint => '搜索素材';

	/// zh-CN: '精选'
	String get materialHot => '精选';

	/// zh-CN: '这里暂时没有素材。'
	String get materialEmpty => '这里暂时没有素材。';

	/// zh-CN: '素材库'
	String get material => '素材库';

	/// zh-CN: '刷新一下，或换个分类逛逛。'
	String get homeEmptyDesc => '刷新一下，或换个分类逛逛。';

	/// zh-CN: '搜过的词会留在这里，方便再次查找。'
	String get searchHistoryEmptyDesc => '搜过的词会留在这里，方便再次查找。';

	/// zh-CN: '还没有投稿视频'
	String get uploaderEmptyTitle => '还没有投稿视频';

	/// zh-CN: 'TA 的视频会出现在这里。'
	String get uploaderEmptyDesc => 'TA 的视频会出现在这里。';

	/// zh-CN: '换一批没有成功'
	String get exchangeFailed => '换一批没有成功';

	/// zh-CN: '专区列表读取失败'
	String get listingFailed => '专区列表读取失败';

	/// zh-CN: '没有匹配的视频'
	String get filterNoMatch => '没有匹配的视频';

	/// zh-CN: 'HLS 直播流不支持离线下载，请选择 MP4 回放'
	String get hlsDownloadUnsupported => 'HLS 直播流不支持离线下载，请选择 MP4 回放';

	/// zh-CN: '评论'
	String get comments => '评论';

	/// zh-CN: '复制链接'
	String get copyLink => '复制链接';

	/// zh-CN: 'UP 主页'
	String get upHome => 'UP 主页';

	/// zh-CN: '个人空间'
	String get personalSpace => '个人空间';

	/// zh-CN: '下载设置'
	String get downloadSettings => '下载设置';

	/// zh-CN: '正在直播，点击进入直播间'
	String get watchLive => '正在直播，点击进入直播间';

	/// zh-CN: '链接已复制'
	String get linkCopied => '链接已复制';

	/// zh-CN: '正在打开视频…'
	String get opening => '正在打开视频…';

	/// zh-CN: '收藏'
	String get saveVideo => '收藏';

	/// zh-CN: '已收藏'
	String get savedVideo => '已收藏';

	/// zh-CN: '已加入收藏'
	String get saveAdded => '已加入收藏';

	/// zh-CN: '已取消收藏'
	String get saveRemoved => '已取消收藏';

	/// zh-CN: '收藏更改未保存，请重试'
	String get saveFailed => '收藏更改未保存，请重试';

	/// zh-CN: '移出失败'
	String get savedRemoveFailed => '移出失败';

	/// zh-CN: '分享'
	String get share => '分享';
}

// Path: iptv
class Translations$iptv$zh_CN {
	Translations$iptv$zh_CN.internal(this._root);

	final Translations _root; // ignore: unused_field

	// Translations

	/// zh-CN: '全部'
	String get tabAll => '全部';

	/// zh-CN: '直播'
	String get live => '直播';

	/// zh-CN: '来源'
	String get sourceLabel => '来源';

	/// zh-CN: '全部来源'
	String get sourceAll => '全部来源';

	/// zh-CN: '频道范围'
	String get scopeLabel => '频道范围';

	/// zh-CN: '全部频道'
	String get scopeAll => '全部频道';

	/// zh-CN: '收藏频道'
	String get scopeFavourites => '收藏频道';

	/// zh-CN: '频道分组'
	String get groupsLabel => '频道分组';

	/// zh-CN: '未分组'
	String get ungrouped => '未分组';

	/// zh-CN: '还没有频道'
	String get emptyTitle => '还没有频道';

	/// zh-CN: '导入 M3U/TXT 播放列表后，频道就会出现在这里。'
	String get emptyDescription => '导入 M3U/TXT 播放列表后，频道就会出现在这里。';

	/// zh-CN: '打开失败'
	String get openFailed => '打开失败';

	/// zh-CN: '频道库打开失败。'
	String get openFailedDescription => '频道库打开失败。';

	/// zh-CN: '还没有收藏的频道'
	String get noFavoritesTitle => '还没有收藏的频道';

	/// zh-CN: '点一下频道卡片上的心形，频道就会留在这里。'
	String get noFavoritesDescription => '点一下频道卡片上的心形，频道就会留在这里。';

	/// zh-CN: '正在播出'
	String get onAir => '正在播出';

	/// zh-CN: '还有 {count} 分钟'
	String remainingMinutes({required Object count}) => '还有 ${count} 分钟';

	/// zh-CN: '接下来'
	String get upNext => '接下来';

	/// zh-CN: '暂无节目单'
	String get noGuide => '暂无节目单';

	/// zh-CN: '收藏频道'
	String get favouriteAction => '收藏频道';

	/// zh-CN: '取消收藏'
	String get unfavouriteAction => '取消收藏';

	/// zh-CN: 'XMLTV 或 JSON 节目单地址'
	String get epgSourceHint => 'XMLTV 或 JSON 节目单地址';

	/// zh-CN: '还没有节目单来源；导入一个后，频道就会显示正在播的节目。'
	String get epgEmpty => '还没有节目单来源；导入一个后，频道就会显示正在播的节目。';

	/// zh-CN: '自动更新'
	String get autoUpdate => '自动更新';

	/// zh-CN: '应用运行期间，已开启自动更新的网络来源会按此间隔刷新。'
	String get autoUpdateHint => '应用运行期间，已开启自动更新的网络来源会按此间隔刷新。';

	/// zh-CN: '订阅源管理'
	String get sourcesTitle => '订阅源管理';

	/// zh-CN: '频道'
	String get channelsTitle => '频道';

	/// zh-CN: '{playlists: int} 个频道源 · {guides: int} 个节目单'
	String sourcesSummary({required int playlists, required int guides}) => '${playlists} 个频道源 · ${guides} 个节目单';

	/// zh-CN: '来源列表'
	String get sourcesSection => '来源列表';

	/// zh-CN: '搜索订阅源…'
	String get sourcesSearch => '搜索订阅源…';

	/// zh-CN: '没有匹配的订阅源'
	String get sourcesNoMatch => '没有匹配的订阅源';

	/// zh-CN: '还没有订阅源'
	String get sourcesEmptyTitle => '还没有订阅源';

	/// zh-CN: '导入频道播放列表或节目单后，可在这里统一管理更新。'
	String get sourcesEmptyDescription => '导入频道播放列表或节目单后，可在这里统一管理更新。';

	/// zh-CN: '更新策略'
	String get sourceUpdatePolicy => '更新策略';

	/// zh-CN: '{total: int} 个网络来源中有 {enabled: int} 个开启自动更新'
	String sourcesAutoSummary({required int total, required int enabled}) => '${total} 个网络来源中有 ${enabled} 个开启自动更新';

	/// zh-CN: '正在更新 {done: int}/{total: int}…'
	String sourcesSyncProgress({required int done, required int total}) => '正在更新 ${done}/${total}…';

	/// zh-CN: '来源类型'
	String get sourceFilter => '来源类型';

	/// zh-CN: '全部来源'
	String get sourceFilterAll => '全部来源';

	/// zh-CN: '更新失败'
	String get sourceFilterFailed => '更新失败';

	/// zh-CN: '网络来源'
	String get sourceRemote => '网络来源';

	/// zh-CN: '本地文件'
	String get sourceLocal => '本地文件';

	/// zh-CN: '尚未更新'
	String get sourceNeverUpdated => '尚未更新';

	/// zh-CN: '使用此节目单'
	String get sourceUseGuide => '使用此节目单';

	/// zh-CN: '更新失败，请重试'
	String get sourceUpdateFailed => '更新失败，请重试';

	/// zh-CN: '删除“{name}”？其中的 {channels: int} 个频道也会一并移除。'
	String sourcesDeletePlaylistDesc({required Object name, required int channels}) => '删除“${name}”？其中的 ${channels} 个频道也会一并移除。';

	/// zh-CN: '其中 {count: int} 个已收藏的频道也会一并移除。'
	String sourcesDeleteFavourites({required int count}) => '其中 ${count} 个已收藏的频道也会一并移除。';

	/// zh-CN: '删除节目单“{name}”？频道和播放列表会保留。'
	String sourcesDeleteGuideDesc({required Object name}) => '删除节目单“${name}”？频道和播放列表会保留。';

	/// zh-CN: 'User-Agent'
	String get customUserAgent => 'User-Agent';

	/// zh-CN: '导入与播放请求使用的 UA；留空用默认，播放列表自带优先。'
	String get customUserAgentDesc => '导入与播放请求使用的 UA；留空用默认，播放列表自带优先。';

	/// zh-CN: '更新间隔'
	String get updateInterval => '更新间隔';

	/// zh-CN: '{hours: int} 小时'
	String updateIntervalHours({required int hours}) => '${hours} 小时';

	/// zh-CN: '{days: int} 天'
	String updateIntervalDays({required int days}) => '${days} 天';

	/// zh-CN: '{count: int} 个节目单会按此间隔自动刷新'
	String autoUpdateStatusOn({required int count}) => '${count} 个节目单会按此间隔自动刷新';

	/// zh-CN: '还没有节目单开启自动更新。'
	String get autoUpdateStatusNone => '还没有节目单开启自动更新。';

	/// zh-CN: '还没有网络节目单'
	String get autoUpdateNoRemote => '还没有网络节目单';

	/// zh-CN: '选择'
	String get select => '选择';

	/// zh-CN: '{count: int} 个频道'
	String channelCount({required int count}) => '${count} 个频道';

	/// zh-CN: '{count: int} 个分组'
	String groupCount({required int count}) => '${count} 个分组';

	/// zh-CN: '删除'
	String get delete => '删除';

	/// zh-CN: '已删除“{name: String}”'
	String deleted({required String name}) => '已删除“${name}”';

	/// zh-CN: '删除失败，请重试'
	String get deleteFailed => '删除失败，请重试';

	/// zh-CN: '节目单名称'
	String get guideName => '节目单名称';

	/// zh-CN: '请输入有效的订阅地址'
	String get importAddressInvalid => '请输入有效的订阅地址';

	/// zh-CN: '请先输入订阅地址'
	String get importAddressRequired => '请先输入订阅地址';

	/// zh-CN: '导入失败'
	String get importFailed => '导入失败';

	/// zh-CN: '不支持的文件格式'
	String get importFormat => '不支持的文件格式';

	/// zh-CN: '从文件'
	String get importFromFile => '从文件';

	/// zh-CN: '粘贴文本'
	String get importFromText => '粘贴文本';

	/// zh-CN: '导入节目单'
	String get importGuide => '导入节目单';

	/// zh-CN: '内容不是有效的播放列表'
	String get importInvalid => '内容不是有效的播放列表';

	/// zh-CN: '网络请求失败，请检查地址或代理'
	String get importNetworkFailed => '网络请求失败，请检查地址或代理';

	/// zh-CN: '导入播放列表'
	String get importPlaylist => '导入播放列表';

	/// zh-CN: '请粘贴播放列表内容'
	String get importTextRequired => '请粘贴播放列表内容';

	/// zh-CN: '已导入“{name: String}”'
	String imported({required String name}) => '已导入“${name}”';

	/// zh-CN: '导入于 {time: String}'
	String importedAt({required String time}) => '导入于 ${time}';

	/// zh-CN: '使用中'
	String get inUse => '使用中';

	/// zh-CN: '更新于 {time: String}'
	String lastRefresh({required String time}) => '更新于 ${time}';

	/// zh-CN: '选择播放列表文件'
	String get pickPlaylistFile => '选择播放列表文件';

	/// zh-CN: '播放列表名称'
	String get playlistName => '播放列表名称';

	/// zh-CN: '留空则按来源自动命名'
	String get playlistNameHint => '留空则按来源自动命名';

	/// zh-CN: '播放列表内容'
	String get playlistText => '播放列表内容';

	/// zh-CN: '粘贴 M3U/M3U8/TXT 内容'
	String get playlistTextHint => '粘贴 M3U/M3U8/TXT 内容';

	/// zh-CN: '订阅地址'
	String get playlistUrl => '订阅地址';

	/// zh-CN: 'https://example.com/playlist.m3u'
	String get playlistUrlHint => 'https://example.com/playlist.m3u';

	/// zh-CN: '订阅源已变化，已更新缓存'
	String get sourceChanged => '订阅源已变化，已更新缓存';

	/// zh-CN: '全部'
	String get filterAll => '全部';

	/// zh-CN: '搜索频道…'
	String get searchChannels => '搜索频道…';

	/// zh-CN: '没有匹配的频道'
	String get noChannelMatch => '没有匹配的频道';

	/// zh-CN: '共 {count: int} 项'
	String sourceCount({required int count}) => '共 ${count} 项';

	/// zh-CN: '操作'
	String get colActions => '操作';

	/// zh-CN: '编辑顺序'
	String get editOrder => '编辑顺序';

	/// zh-CN: '保存顺序'
	String get saveOrder => '保存顺序';

	/// zh-CN: '上移'
	String get moveUp => '上移';

	/// zh-CN: '移到顶部'
	String get moveToTop => '移到顶部';

	/// zh-CN: '下移'
	String get moveDown => '下移';

	/// zh-CN: '移到底部'
	String get moveToBottom => '移到底部';

	/// zh-CN: '播放频道'
	String get openChannel => '播放频道';

	/// zh-CN: '同步'
	String get sync => '同步';

	/// zh-CN: '全部同步'
	String get syncAll => '全部同步';

	/// zh-CN: '已同步 {count: int} 个来源'
	String syncAllDone({required int count}) => '已同步 ${count} 个来源';

	/// zh-CN: '没有可同步的网络来源'
	String get syncAllNone => '没有可同步的网络来源';

	/// zh-CN: '{failed: int} / {count: int} 个来源同步失败'
	String syncAllPartial({required int failed, required int count}) => '${failed} / ${count} 个来源同步失败';

	/// zh-CN: '已同步“{name: String}”'
	String synced({required String name}) => '已同步“${name}”';

	/// zh-CN: '正在打开频道'
	String get playerOpening => '正在打开频道';

	/// zh-CN: '这个频道没有播放地址'
	String get playerNoStream => '这个频道没有播放地址';

	/// zh-CN: '频道不存在或已被删除'
	String get playerChannelMissing => '频道不存在或已被删除';

	/// zh-CN: '选择一个频道开始观看'
	String get playerIdleTitle => '选择一个频道开始观看';

	/// zh-CN: '点左侧列表里的任意频道，画面就在这里播放。'
	String get playerIdleHint => '点左侧列表里的任意频道，画面就在这里播放。';

	/// zh-CN: '频道播放失败'
	String get playerOpenFailed => '频道播放失败';

	/// zh-CN: '无法播放这条线路，可稍后重试或换一条线路。'
	String get playerOpenFailedDetail => '无法播放这条线路，可稍后重试或换一条线路。';

	/// zh-CN: '连接中断，正在重连（{attempt}/{total}）…'
	String reconnectAttempt({required Object attempt, required Object total}) => '连接中断，正在重连（${attempt}/${total}）…';

	/// zh-CN: '节目单'
	String get guideTitle => '节目单';

	/// zh-CN: '展开节目单'
	String get guideExpand => '展开节目单';

	/// zh-CN: '收起节目单'
	String get guideCollapse => '收起节目单';

	/// zh-CN: '查看录像'
	String get viewRecordings => '查看录像';

	/// zh-CN: '这一天没有节目'
	String get guideEmpty => '这一天没有节目';

	/// zh-CN: '今天'
	String get today => '今天';

	/// zh-CN: '昨天'
	String get yesterday => '昨天';

	/// zh-CN: '前一天'
	String get previousDay => '前一天';

	/// zh-CN: '后一天'
	String get nextDay => '后一天';

	/// zh-CN: '回到直播'
	String get backToLive => '回到直播';

	/// zh-CN: '回看'
	String get catchup => '回看';

	/// zh-CN: '不可回看'
	String get catchupUnavailable => '不可回看';

	/// zh-CN: '正在回看'
	String get playingCatchup => '正在回看';

	/// zh-CN: '无法生成这个节目的回看地址'
	String get catchupFailed => '无法生成这个节目的回看地址';

	/// zh-CN: '导入的播放列表'
	String get importDefaultName => '导入的播放列表';

	/// zh-CN: '启动时全自动同步'
	String get autoSyncTitle => '启动时全自动同步';

	/// zh-CN: '应用运行期间在后台检查到期来源并静默更新。'
	String get autoSyncDesc => '应用运行期间在后台检查到期来源并静默更新。';

	/// zh-CN: '换台时显示频道号'
	String get browseChannelNumber => '换台时显示频道号';

	/// zh-CN: '在频道名旁边一起显示它的号码。'
	String get browseChannelNumberDesc => '在频道名旁边一起显示它的号码。';

	/// zh-CN: '换台反转'
	String get browseReverse => '换台反转';

	/// zh-CN: '让上键向下走、下键向上走。'
	String get browseReverseDesc => '让上键向下走、下键向上走。';

	/// zh-CN: '显示时间'
	String get browseClock => '显示时间';

	/// zh-CN: '播放时在标题旁显示当前时间。'
	String get browseClockDesc => '播放时在标题旁显示当前时间。';

	/// zh-CN: '显示当前节目'
	String get browseProgrammeLine => '显示当前节目';

	/// zh-CN: '频道名下方显示当前或下一档节目。'
	String get browseProgrammeLineDesc => '频道名下方显示当前或下一档节目。';

	/// zh-CN: '视频预览'
	String get browseEmbeddedPreview => '视频预览';

	/// zh-CN: '宽窗下频道页内嵌播放器，选中的频道直接在页内播放。关闭后频道页只显示列表，选中的频道进入独立播放页。'
	String get browseEmbeddedPreviewDesc => '宽窗下频道页内嵌播放器，选中的频道直接在页内播放。关闭后频道页只显示列表，选中的频道进入独立播放页。';

	/// zh-CN: '恢复默认'
	String get browseReset => '恢复默认';

	/// zh-CN: '把换台与显示的设置恢复为默认值。'
	String get browseResetDesc => '把换台与显示的设置恢复为默认值。';

	/// zh-CN: '还没有分组：先导入一份播放列表。'
	String get groupsEmpty => '还没有分组：先导入一份播放列表。';

	/// zh-CN: '最近观看'
	String get recentTitle => '最近观看';

	/// zh-CN: '上次观看 {time}'
	String recentWatched({required Object time}) => '上次观看 ${time}';

	/// zh-CN: '从最近观看中移除'
	String get recentRemove => '从最近观看中移除';

	/// zh-CN: '从最近观看中移除？'
	String get recentRemoveTitle => '从最近观看中移除？';

	/// zh-CN: '「{name}」将移出最近观看列表，频道本身不受影响。'
	String recentRemoveDesc({required Object name}) => '「${name}」将移出最近观看列表，频道本身不受影响。';

	/// zh-CN: '清空最近观看'
	String get recentClear => '清空最近观看';

	/// zh-CN: '清空最近观看？'
	String get recentClearTitle => '清空最近观看？';

	/// zh-CN: '只删除本机的观看记录，收藏和频道本身不受影响。'
	String get recentClearDesc => '只删除本机的观看记录，收藏和频道本身不受影响。';

	/// zh-CN: '还没有看过的频道'
	String get recentEmptyTitle => '还没有看过的频道';

	/// zh-CN: '播放过的频道会出现在这里，方便快速回到上次看的内容。'
	String get recentEmptyDescription => '播放过的频道会出现在这里，方便快速回到上次看的内容。';

	/// zh-CN: '更早'
	String get recentEarlier => '更早';

	/// zh-CN: '收藏频道'
	String get favouritesTitle => '收藏频道';

	/// zh-CN: '还没有收藏频道'
	String get favouritesEmptyTitle => '还没有收藏频道';

	/// zh-CN: '在频道列表里点收藏，频道会出现在这里。'
	String get favouritesEmptyDescription => '在频道列表里点收藏，频道会出现在这里。';

	/// zh-CN: '换台'
	String get zapperTitle => '换台';

	/// zh-CN: '打开换台面板'
	String get shortcutOpenZapper => '打开换台面板';

	/// zh-CN: '换台面板'
	String get zapperOpen => '换台面板';

	/// zh-CN: '分组'
	String get zapperGroups => '分组';

	/// zh-CN: '频道'
	String get zapperChannels => '频道';

	/// zh-CN: '节目'
	String get zapperProgrammes => '节目';

	/// zh-CN: '这个分组没有频道'
	String get zapperEmptyGroup => '这个分组没有频道';

	/// zh-CN: '线路 {current}/{total}'
	String lineCount({required Object current, required Object total}) => '线路 ${current}/${total}';

	/// zh-CN: '画面比例'
	String get aspectLabel => '画面比例';

	/// zh-CN: '默认'
	String get aspectAuto => '默认';

	/// zh-CN: '16:9'
	String get aspect16x9 => '16:9';

	/// zh-CN: '4:3'
	String get aspect4x3 => '4:3';

	/// zh-CN: '铺满'
	String get aspectFill => '铺满';

	/// zh-CN: '裁剪'
	String get aspectZoom => '裁剪';

	/// zh-CN: '输入频道号跳转'
	String get digitHint => '输入频道号跳转';

	/// zh-CN: '没有频道号 {number}'
	String digitNoChannel({required Object number}) => '没有频道号 ${number}';

	/// zh-CN: '预约'
	String get reminderAction => '预约';

	/// zh-CN: '取消预约'
	String get reminderCancelAction => '取消预约';

	/// zh-CN: '已预约「{title}」'
	String reminderSet({required Object title}) => '已预约「${title}」';

	/// zh-CN: '已取消预约'
	String get reminderRemoved => '已取消预约';

	/// zh-CN: '预约节目开始：{title}'
	String reminderStarted({required Object title}) => '预约节目开始：${title}';

	/// zh-CN: '频道库'
	String get libraryTitle => '频道库';

	/// zh-CN: '{playlists: int} 个播放列表 · {channels: int} 个频道'
	String librarySummary({required int playlists, required int channels}) => '${playlists} 个播放列表 · ${channels} 个频道';

	/// zh-CN: '{count: int} 条记录'
	String recentRecords({required int count}) => '${count} 条记录';

	/// zh-CN: '上一频道'
	String get previousChannel => '上一频道';

	/// zh-CN: '下一频道'
	String get nextChannel => '下一频道';

	/// zh-CN: '导入来源'
	String get importPageTitle => '导入来源';

	/// zh-CN: '播放列表'
	String get importKindPlaylist => '播放列表';

	/// zh-CN: '节目单'
	String get importKindGuide => '节目单';

	/// zh-CN: '来源'
	String get importStepSource => '来源';

	/// zh-CN: '预览'
	String get importStepPreview => '预览';

	/// zh-CN: '完成'
	String get importStepDone => '完成';

	/// zh-CN: '链接'
	String get importOriginLink => '链接';

	/// zh-CN: '粘贴文本'
	String get importOriginText => '粘贴文本';

	/// zh-CN: '本地文件'
	String get importOriginFile => '本地文件';

	/// zh-CN: '扫码推送'
	String get importOriginScan => '扫码推送';

	/// zh-CN: 'Xtream 账号'
	String get importOriginXtream => 'Xtream 账号';

	/// zh-CN: '剪贴板里有可用的链接或列表内容'
	String get importClipboardFound => '剪贴板里有可用的链接或列表内容';

	/// zh-CN: '一键填入'
	String get importClipboardUse => '一键填入';

	/// zh-CN: '在手机上填写名称和地址，推送后会直接进入预览。'
	String get importScanHint => '在手机上填写名称和地址，推送后会直接进入预览。';

	/// zh-CN: '在手机上填写'
	String get importScanAction => '在手机上填写';

	/// zh-CN: '已收到推送，请检查下面的内容'
	String get importScanReceived => '已收到推送，请检查下面的内容';

	/// zh-CN: '服务器地址'
	String get importXtreamServer => '服务器地址';

	/// zh-CN: 'http://example.tv:8080'
	String get importXtreamServerHint => 'http://example.tv:8080';

	/// zh-CN: '用户名'
	String get importXtreamUser => '用户名';

	/// zh-CN: '密码'
	String get importXtreamPassword => '密码';

	/// zh-CN: '登录后按订阅地址导入直播频道；密码会包含在生成的地址里。'
	String get importXtreamNote => '登录后按订阅地址导入直播频道；密码会包含在生成的地址里。';

	/// zh-CN: '账号有效：到期 {date}，同时播放 {active}/{max}'
	String importXtreamAccountOk({required Object date, required Object active, required Object max}) => '账号有效：到期 ${date}，同时播放 ${active}/${max}';

	/// zh-CN: '订阅已到期（{date}）'
	String importXtreamAccountExpired({required Object date}) => '订阅已到期（${date}）';

	/// zh-CN: '服务器拒绝了这组账号密码'
	String get importXtreamAccountBad => '服务器拒绝了这组账号密码';

	/// zh-CN: '无法连接面板，仍可尝试导入'
	String get importXtreamCheckFailed => '无法连接面板，仍可尝试导入';

	/// zh-CN: '频道'
	String get previewChannels => '频道';

	/// zh-CN: '分组'
	String get previewGroups => '分组';

	/// zh-CN: '多线路'
	String get previewLines => '多线路';

	/// zh-CN: '跳过行'
	String get previewIssues => '跳过行';

	/// zh-CN: '格式'
	String get previewFormat => '格式';

	/// zh-CN: '编码'
	String get previewEncoding => '编码';

	/// zh-CN: '支持回看'
	String get previewCatchup => '支持回看';

	/// zh-CN: '无回看'
	String get previewNoCatchup => '无回看';

	/// zh-CN: '发现节目单：{name}'
	String previewGuideFound({required Object name}) => '发现节目单：${name}';

	/// zh-CN: '同时添加这份节目单'
	String get previewGuideAttach => '同时添加这份节目单';

	/// zh-CN: '选择要显示的分组（不选的导入后隐藏，可随时恢复）'
	String get previewGroupPick => '选择要显示的分组（不选的导入后隐藏，可随时恢复）';

	/// zh-CN: '全选'
	String get previewGroupAll => '全选';

	/// zh-CN: '全不选'
	String get previewGroupNone => '全不选';

	/// zh-CN: '频道样例'
	String get previewSamples => '频道样例';

	/// zh-CN: '跳过的行'
	String get previewIssueList => '跳过的行';

	/// zh-CN: '明细已复制'
	String get previewCopied => '明细已复制';

	/// zh-CN: '{channels: int} 个频道台 · {programmes: int} 条节目'
	String previewGuideChannels({required int channels, required int programmes}) => '${channels} 个频道台 · ${programmes} 条节目';

	/// zh-CN: '覆盖 {start} 至 {end}'
	String previewGuideWindow({required Object start, required Object end}) => '覆盖 ${start} 至 ${end}';

	/// zh-CN: '可匹配本库 {count: int} 个频道'
	String previewGuideMatched({required int count}) => '可匹配本库 ${count} 个频道';

	/// zh-CN: '匹配不到本库的任何频道，建议换一份'
	String get previewGuideNoMatch => '匹配不到本库的任何频道，建议换一份';

	/// zh-CN: '这份节目单已停更：所有节目都停在 {end} 之前，导入后也不会有当前节目'
	String previewGuideStale({required Object end}) => '这份节目单已停更：所有节目都停在 ${end} 之前，导入后也不会有当前节目';

	/// zh-CN: '这个地址已经导入过，将更新“{name}”'
	String previewUrlClash({required Object name}) => '这个地址已经导入过，将更新“${name}”';

	/// zh-CN: '名称“{name}”已被其他来源使用'
	String previewNameTaken({required Object name}) => '名称“${name}”已被其他来源使用';

	/// zh-CN: 'GBK（已自动识别）'
	String get previewEncodingGbk => 'GBK（已自动识别）';

	/// zh-CN: 'UTF-8'
	String get previewEncodingUtf8 => 'UTF-8';

	/// zh-CN: 'UTF-16'
	String get previewEncodingUtf16 => 'UTF-16';

	/// zh-CN: '导入完成'
	String get resultImported => '导入完成';

	/// zh-CN: '共 {count: int} 个频道'
	String resultChannels({required int count}) => '共 ${count} 个频道';

	/// zh-CN: '新增 {count: int}'
	String resultAdded({required int count}) => '新增 ${count}';

	/// zh-CN: '更新 {count: int}'
	String resultUpdated({required int count}) => '更新 ${count}';

	/// zh-CN: '移除 {count: int}'
	String resultRemoved({required int count}) => '移除 ${count}';

	/// zh-CN: '跳过 {count: int} 行'
	String resultSkipped({required int count}) => '跳过 ${count} 行';

	/// zh-CN: '节目单“{name}”已挂接'
	String resultGuideAttached({required Object name}) => '节目单“${name}”已挂接';

	/// zh-CN: '查看频道'
	String get resultOpenChannels => '查看频道';

	/// zh-CN: '继续导入'
	String get resultImportAnother => '继续导入';

	/// zh-CN: '复制详情'
	String get resultCopyDetail => '复制详情';

	/// zh-CN: '服务器返回错误（HTTP {code: int}）'
	String failureHttpStatus({required int code}) => '服务器返回错误（HTTP ${code}）';

	/// zh-CN: '连接超时，服务器没有及时响应'
	String get failureTimeout => '连接超时，服务器没有及时响应';

	/// zh-CN: '无法连接服务器，请检查地址和网络'
	String get failureUnreachable => '无法连接服务器，请检查地址和网络';

	/// zh-CN: '安全连接建立失败'
	String get failureTls => '安全连接建立失败';

	/// zh-CN: '返回的是网页而不是播放列表，请检查链接（GitHub 请用 raw 地址）'
	String get failureWebPage => '返回的是网页而不是播放列表，请检查链接（GitHub 请用 raw 地址）';

	/// zh-CN: '这是节目单文件，请在“节目单”页签导入'
	String get failureGuideFile => '这是节目单文件，请在“节目单”页签导入';

	/// zh-CN: '没有读到任何频道，请确认内容是 M3U/TXT 播放列表'
	String get failureNoChannels => '没有读到任何频道，请确认内容是 M3U/TXT 播放列表';

	/// zh-CN: '内容不完整（下载被截断），请重试'
	String get failureTruncated => '内容不完整（下载被截断），请重试';

	/// zh-CN: '文件无法读取，或不是支持的文本编码'
	String get failureUnreadable => '文件无法读取，或不是支持的文本编码';

	/// zh-CN: '该名称已被其他来源使用'
	String get failureNameTaken => '该名称已被其他来源使用';

	/// zh-CN: '保存失败，请重试'
	String get failureStorage => '保存失败，请重试';

	/// zh-CN: '开始使用 IPTV'
	String get emptyStartTitle => '开始使用 IPTV';

	/// zh-CN: '添加一个推荐源即可开箱即看，或从地址、文件导入你自己的列表。'
	String get emptyStartDescription => '添加一个推荐源即可开箱即看，或从地址、文件导入你自己的列表。';

	/// zh-CN: '导入来源'
	String get emptyStartImportAction => '导入来源';

	/// zh-CN: 'M3U/TXT 订阅地址，可随时同步'
	String get importOriginLinkDesc => 'M3U/TXT 订阅地址，可随时同步';

	/// zh-CN: '直接粘贴列表内容'
	String get importOriginTextDesc => '直接粘贴列表内容';

	/// zh-CN: '选择本机的 m3u/m3u8/txt 文件'
	String get importOriginFileDesc => '选择本机的 m3u/m3u8/txt 文件';

	/// zh-CN: '用手机填写地址并推送到这里'
	String get importOriginScanDesc => '用手机填写地址并推送到这里';

	/// zh-CN: '用面板地址和账号导入直播频道'
	String get importOriginXtreamDesc => '用面板地址和账号导入直播频道';

	/// zh-CN: 'XMLTV/JSON 地址，可自动更新'
	String get importGuideOriginLinkDesc => 'XMLTV/JSON 地址，可自动更新';

	/// zh-CN: '选择本机的 xml/xml.gz/json 文件'
	String get importGuideOriginFileDesc => '选择本机的 xml/xml.gz/json 文件';

	/// zh-CN: 'GitHub 页面链接会自动换成原始文件地址，并走你设置的 GitHub 加速。'
	String get importLinkHint => 'GitHub 页面链接会自动换成原始文件地址，并走你设置的 GitHub 加速。';

	/// zh-CN: '支持 .m3u .m3u8 .txt；UTF-8、GBK、UTF-16 编码自动识别'
	String get importFileFormats => '支持 .m3u .m3u8 .txt；UTF-8、GBK、UTF-16 编码自动识别';

	/// zh-CN: '支持 .xml .xml.gz .json'
	String get importGuideFileFormats => '支持 .xml .xml.gz .json';

	/// zh-CN: '选择文件'
	String get importFileAction => '选择文件';

	/// zh-CN: '预览'
	String get importPreviewAction => '预览';

	/// zh-CN: '导入 {count: int} 个频道'
	String importCommitAction({required int count}) => '导入 ${count} 个频道';

	/// zh-CN: '导入节目单'
	String get importCommitGuideAction => '导入节目单';

	/// zh-CN: '返回修改'
	String get importBackAction => '返回修改';

	/// zh-CN: '重试'
	String get importRetry => '重试';

	/// zh-CN: '完成'
	String get importDone => '完成';

	/// zh-CN: '改为导入节目单'
	String get importSwitchToGuide => '改为导入节目单';

	/// zh-CN: '检查账号'
	String get importXtreamCheck => '检查账号';

	/// zh-CN: '先预览，再导入'
	String get previewIdleTitle => '先预览，再导入';

	/// zh-CN: '选择来源后点“预览”，会先列出将要导入的频道、分组和问题；确认后才写入频道库。'
	String get previewIdleBody => '选择来源后点“预览”，会先列出将要导入的频道、分组和问题；确认后才写入频道库。';

	/// zh-CN: '正在读取来源…'
	String get previewReading => '正在读取来源…';

	/// zh-CN: '正在导入…'
	String get previewWriting => '正在导入…';

	/// zh-CN: '名称'
	String get previewName => '名称';

	/// zh-CN: '{count: int} 条线路'
	String previewLinesCount({required int count}) => '${count} 条线路';

	/// zh-CN: '另有 {count: int} 个频道'
	String previewMore({required int count}) => '另有 ${count} 个频道';

	/// zh-CN: '替换已有的“{name}”'
	String nameClashReplace({required Object name}) => '替换已有的“${name}”';

	/// zh-CN: '另存为“{name}”'
	String nameClashRename({required Object name}) => '另存为“${name}”';

	/// zh-CN: '{name} 节目单'
	String guideNameOf({required Object name}) => '${name} 节目单';

	/// zh-CN: '排序'
	String get sort => '排序';

	/// zh-CN: '默认排序'
	String get sortDefault => '默认排序';

	/// zh-CN: '按名称'
	String get sortByName => '按名称';

	/// zh-CN: '节目提醒'
	String get remindersTitle => '节目提醒';

	/// zh-CN: '还没有节目提醒'
	String get remindersEmpty => '还没有节目提醒';

	/// zh-CN: '在节目单里预订想看的节目，开播前会提醒你。'
	String get remindersEmptyDescription => '在节目单里预订想看的节目，开播前会提醒你。';

	/// zh-CN: '已录 {elapsed}'
	String recordedDuration({required Object elapsed}) => '已录 ${elapsed}';

	/// zh-CN: '已错过「{title}」的预约（应用关闭期间）'
	String reminderMissed({required Object title}) => '已错过「${title}」的预约（应用关闭期间）';

	/// zh-CN: '{count: int} 个预约在应用关闭期间已错过'
	String reminderMissedMany({required int count}) => '${count} 个预约在应用关闭期间已错过';

	/// zh-CN: '节目已开播，不能预约'
	String get reminderAlreadyStarted => '节目已开播，不能预约';

	/// zh-CN: '预约已满，请先清理已播过的预约'
	String get reminderCapReached => '预约已满，请先清理已播过的预约';

	/// zh-CN: '换个关键词，或清除筛选再试。'
	String get noChannelMatchDesc => '换个关键词，或清除筛选再试。';

	/// zh-CN: '还没有频道'
	String get channelsEmptyTitle => '还没有频道';

	/// zh-CN: '导入一个频道源，频道就会出现在这里。'
	String get channelsEmptyDesc => '导入一个频道源，频道就会出现在这里。';
}

// Path: multiview
class Translations$multiview$zh_CN {
	Translations$multiview$zh_CN.internal(this._root);

	final Translations _root; // ignore: unused_field

	// Translations

	/// zh-CN: '布局'
	String get layoutLabel => '布局';

	/// zh-CN: '选择房间'
	String get pickRoom => '选择房间';

	/// zh-CN: '进入直播间'
	String get openRoom => '进入直播间';

	/// zh-CN: '清空这一格'
	String get clearPane => '清空这一格';

	/// zh-CN: '交换格子'
	String get swapPane => '交换格子';

	/// zh-CN: '换到这格'
	String get swapHere => '换到这格';

	/// zh-CN: '这一格无法播放'
	String get paneFailed => '这一格无法播放';

	/// zh-CN: '该站点不支持播放'
	String get paneNoCapability => '该站点不支持播放';

	/// zh-CN: '这个房间没有可播放的内容'
	String get paneNothingToPlay => '这个房间没有可播放的内容';

	/// zh-CN: '重试这一格'
	String get retryPane => '重试这一格';

	/// zh-CN: '为第 {index} 格选择房间'
	String pickerTitle({required Object index}) => '为第 ${index} 格选择房间';

	/// zh-CN: '还没有关注的房间'
	String get pickerEmptyTitle => '还没有关注的房间';

	/// zh-CN: '先到直播间点关注，再回到这里挑选，房间会出现在列表里。'
	String get pickerEmptyHint => '先到直播间点关注，再回到这里挑选，房间会出现在列表里。';

	/// zh-CN: '已在第 {index} 格'
	String alreadyShown({required Object index}) => '已在第 ${index} 格';

	/// zh-CN: '第 {index} 格'
	String shownIn({required Object index}) => '第 ${index} 格';

	/// zh-CN: '已暂停'
	String get panePaused => '已暂停';

	/// zh-CN: '画质'
	String get paneQuality => '画质';

	/// zh-CN: '暂停这一格'
	String get pausePane => '暂停这一格';

	/// zh-CN: '播放这一格'
	String get playPane => '播放这一格';

	/// zh-CN: '全部暂停'
	String get pauseAll => '全部暂停';

	/// zh-CN: '全部继续'
	String get resumeAll => '全部继续';

	/// zh-CN: '全部静音'
	String get muteAll => '全部静音';

	/// zh-CN: '取消全部静音'
	String get unmuteAll => '取消全部静音';

	/// zh-CN: '画质切换失败'
	String get qualityFailed => '画质切换失败';

	/// zh-CN: '搜索关注或历史房间…'
	String get pickerSearch => '搜索关注或历史房间…';

	/// zh-CN: '点直播间放进这一格'
	String get pickerHint => '点直播间放进这一格';

	/// zh-CN: '关注'
	String get pickerTabFollows => '关注';

	/// zh-CN: '历史记录'
	String get pickerTabHistory => '历史记录';

	/// zh-CN: '搜索主播或标题'
	String get pickerSearchShort => '搜索主播或标题';

	/// zh-CN: '正在为这一格选台'
	String get panePicking => '正在为这一格选台';

	/// zh-CN: '无法读取多画面记录'
	String get wallFailed => '无法读取多画面记录';

	/// zh-CN: '没有匹配的房间'
	String get pickerNoMatch => '没有匹配的房间';

	/// zh-CN: '搜索直播间添加到当前格子'
	String get searchHint => '搜索直播间添加到当前格子';

	/// zh-CN: '添加直播间'
	String get addRoom => '添加直播间';

	/// zh-CN: '格子已满，先关闭一格再添加'
	String get wallFull => '格子已满，先关闭一格再添加';

	/// zh-CN: '墙的改动没有保存，请重试'
	String get wallSaveFailed => '墙的改动没有保存，请重试';

	/// zh-CN: '有声格子'
	String get audibleFocus => '有声格子';

	/// zh-CN: '设为有声'
	String get setAudible => '设为有声';

	/// zh-CN: '弹幕显示在有声的格子上'
	String get danmakuHint => '弹幕显示在有声的格子上';

	/// zh-CN: '恢复上次的画面墙？'
	String get restoreAskTitle => '恢复上次的画面墙？';

	/// zh-CN: '保存了 {count} 个画面，现在重新连接。'
	String restoreAskBody({required Object count}) => '保存了 ${count} 个画面，现在重新连接。';

	/// zh-CN: '恢复'
	String get restoreAccept => '恢复';

	/// zh-CN: '空白墙'
	String get restoreDecline => '空白墙';

	/// zh-CN: '智能网格'
	String get layoutAuto => '智能网格';

	/// zh-CN: '1×1'
	String get layoutSingle => '1×1';

	/// zh-CN: '1×2'
	String get layoutDual => '1×2';

	/// zh-CN: '2×2'
	String get layoutQuad => '2×2';

	/// zh-CN: '1+3 主副'
	String get layoutFocus => '1+3 主副';

	/// zh-CN: '2×3 六画'
	String get layoutSix => '2×3 六画';

	/// zh-CN: '1+5 主副'
	String get layoutFocusSix => '1+5 主副';

	/// zh-CN: '3×3 九画'
	String get layoutNine => '3×3 九画';

	/// zh-CN: '1×4 长条'
	String get layoutStrip => '1×4 长条';

	/// zh-CN: '添加直播间'
	String get pickerPanelTitle => '添加直播间';

	/// zh-CN: '点卡片即加入/移出，桌面端可拖拽到指定格或互换'
	String get pickerQuickHint => '点卡片即加入/移出，桌面端可拖拽到指定格或互换';

	/// zh-CN: '热门'
	String get pickerTabPopular => '热门';

	/// zh-CN: '搜索'
	String get pickerTabSearch => '搜索';

	/// zh-CN: '仅看开播'
	String get pickerLiveOnly => '仅看开播';

	/// zh-CN: '一键填满开播关注'
	String get pickerFillLiveFollows => '一键填满开播关注';

	/// zh-CN: '已填入 {count: int} 个开播直播间'
	String pickerFillAdded({required int count}) => '已填入 ${count} 个开播直播间';

	/// zh-CN: '当前没有可填入的开播关注'
	String get pickerNoLiveFollows => '当前没有可填入的开播关注';

	/// zh-CN: '开播关注都已在墙上'
	String get pickerFillAllOnWall => '开播关注都已在墙上';

	/// zh-CN: '刷新关注'
	String get pickerRefreshFollows => '刷新关注';

	/// zh-CN: '搜全平台'
	String get pickerSearchAll => '搜全平台';

	/// zh-CN: '搜主播/标题，或粘贴链接 / 平台:房间号'
	String get pickerSearchPrompt => '搜主播/标题，或粘贴链接 / 平台:房间号';

	/// zh-CN: '直达加入 {target}'
	String pickerDirectAdd({required Object target}) => '直达加入 ${target}';

	/// zh-CN: '已加入 {target}'
	String pickerDirectAdded({required Object target}) => '已加入 ${target}';

	/// zh-CN: '未能识别该链接或平台'
	String get pickerDirectUnsupported => '未能识别该链接或平台';

	/// zh-CN: '已自动扩展为 {panes: int} 格布局'
	String pickerUpgradedLayout({required int panes}) => '已自动扩展为 ${panes} 格布局';

	/// zh-CN: '打开选房栏'
	String get pickerShowPanel => '打开选房栏';

	/// zh-CN: '收起选房栏'
	String get pickerHidePanel => '收起选房栏';

	/// zh-CN: '清空全部'
	String get clearAll => '清空全部';

	/// zh-CN: '清空全部画面？'
	String get clearAllTitle => '清空全部画面？';

	/// zh-CN: '将关闭当前 {count: int} 个画面，可随时重新添加。'
	String clearAllBody({required int count}) => '将关闭当前 ${count} 个画面，可随时重新添加。';

	/// zh-CN: '缩小布局将关闭画面？'
	String get shrinkLayoutTitle => '缩小布局将关闭画面？';

	/// zh-CN: '新布局放不下的 {count: int} 路直播会被关闭，并从保存的画墙中移除。'
	String shrinkLayoutBody({required int count}) => '新布局放不下的 ${count} 路直播会被关闭，并从保存的画墙中移除。';

	/// zh-CN: '缩小并关闭'
	String get shrinkLayoutConfirm => '缩小并关闭';

	/// zh-CN: '重载全部'
	String get retryAll => '重载全部';

	/// zh-CN: '沉浸画墙'
	String get immersiveEnter => '沉浸画墙';

	/// zh-CN: '退出沉浸'
	String get immersiveExit => '退出沉浸';

	/// zh-CN: '多路节能画质'
	String get autoLowQuality => '多路节能画质';

	/// zh-CN: '5 路及以上时非有声格自动降清'
	String get autoLowQualityHint => '5 路及以上时非有声格自动降清';

	/// zh-CN: '替换此格'
	String get replacePane => '替换此格';

	/// zh-CN: '设为主画面'
	String get promotePane => '设为主画面';

	/// zh-CN: '开始组建多画面墙'
	String get emptyWallTitle => '开始组建多画面墙';

	/// zh-CN: '支持最多 9 路同屏观看，一键导入开播关注或搜索直加'
	String get emptyWallSubtitle => '支持最多 9 路同屏观看，一键导入开播关注或搜索直加';

	/// zh-CN: '点击或拖入直播间'
	String get emptySlotDragHint => '点击或拖入直播间';

	/// zh-CN: '{count: int} 位关注正在开播'
	String liveFollowsCount({required int count}) => '${count} 位关注正在开播';

	/// zh-CN: '完成'
	String get donePicking => '完成';
}

// Path: music
class Translations$music$zh_CN {
	Translations$music$zh_CN.internal(this._root);

	final Translations _root; // ignore: unused_field

	// Translations

	/// zh-CN: '音乐'
	String get title => '音乐';

	/// zh-CN: '搜索'
	String get search => '搜索';

	/// zh-CN: '发现好音乐'
	String get discoverTitle => '发现好音乐';

	/// zh-CN: '从热门歌单、权威榜单和你的音乐收藏开始。'
	String get discoverSubtitle => '从热门歌单、权威榜单和你的音乐收藏开始。';

	/// zh-CN: '我喜欢'
	String get discoverFavourites => '我喜欢';

	/// zh-CN: '本地音乐'
	String get discoverLocal => '本地音乐';

	/// zh-CN: '下载管理'
	String get discoverDownloads => '下载管理';

	/// zh-CN: '精选歌单'
	String get discoverSonglists => '精选歌单';

	/// zh-CN: '排行榜'
	String get discoverCharts => '排行榜';

	/// zh-CN: '精选好歌'
	String get discoverPlaylists => '精选好歌';

	/// zh-CN: '当前音源的热门歌单，点开即可查看完整歌曲。'
	String get discoverPlaylistsSubtitle => '当前音源的热门歌单，点开即可查看完整歌曲。';

	/// zh-CN: '当前音源暂无精选歌单。'
	String get discoverPlaylistsEmpty => '当前音源暂无精选歌单。';

	/// zh-CN: '当前音源暂无上榜歌曲。'
	String get discoverChartsEmpty => '当前音源暂无上榜歌曲。';

	/// zh-CN: '一眼掌握正在流行的声音。'
	String get discoverChartsSubtitle => '一眼掌握正在流行的声音。';

	/// zh-CN: '继续聆听'
	String get discoverContinue => '继续聆听';

	/// zh-CN: '回到你最近听过的歌。'
	String get discoverContinueSubtitle => '回到你最近听过的歌。';

	/// zh-CN: '歌单还在路上'
	String get playlistsEmptyTitle => '歌单还在路上';

	/// zh-CN: '整理与收藏的歌单会出现在这里。'
	String get playlistsEmptyDescription => '整理与收藏的歌单会出现在这里。';

	/// zh-CN: '榜单还在路上'
	String get chartsEmptyTitle => '榜单还在路上';

	/// zh-CN: '来自各音乐源的热门榜单会出现在这里。'
	String get chartsEmptyDescription => '来自各音乐源的热门榜单会出现在这里。';

	/// zh-CN: '无法识别的链接'
	String get deeplinkInvalidLink => '无法识别的链接';

	/// zh-CN: '链接里的数据无法识别'
	String get deeplinkBadPayload => '链接里的数据无法识别';

	/// zh-CN: '未知的音乐源：{source}'
	String deeplinkUnknownSource({required Object source}) => '未知的音乐源：${source}';

	/// zh-CN: '没有找到与「{query}」匹配的歌曲'
	String deeplinkNoMatch({required Object query}) => '没有找到与「${query}」匹配的歌曲';

	/// zh-CN: '暂不支持从链接打开歌单页'
	String get deeplinkSonglistOpenUnsupported => '暂不支持从链接打开歌单页';

	/// zh-CN: '该音源不提供歌单'
	String get deeplinkSourceNoSonglists => '该音源不提供歌单';

	/// zh-CN: '这个歌单还没有歌曲'
	String get deeplinkSonglistEmpty => '这个歌单还没有歌曲';

	/// zh-CN: '音源与播放'
	String get settingsPlayback => '音源与播放';

	/// zh-CN: '列表'
	String get settingsList => '列表';

	/// zh-CN: '界面设置'
	String get settingsInterface => '界面设置';

	/// zh-CN: '播放页模糊背景'
	String get uiBlurredBackdrop => '播放页模糊背景';

	/// zh-CN: '播放详情页以当前歌曲的封面放大模糊作为背景'
	String get uiBlurredBackdropDesc => '播放详情页以当前歌曲的封面放大模糊作为背景';

	/// zh-CN: '默认播放器模式'
	String get playerMode => '默认播放器模式';

	/// zh-CN: '播放页打开时舞台的样子：封面卡片，或只让歌词占满舞台；播放页里可以随时切换。'
	String get playerModeDesc => '播放页打开时舞台的样子：封面卡片，或只让歌词占满舞台；播放页里可以随时切换。';

	/// zh-CN: '播放器模式'
	String get playerModeSwitch => '播放器模式';

	/// zh-CN: '标准'
	String get playerModeStandard => '标准';

	/// zh-CN: '封面'
	String get playerModeCover => '封面';

	/// zh-CN: '歌词'
	String get playerModeLyrics => '歌词';

	/// zh-CN: '播放频谱'
	String get uiSpectrum => '播放频谱';

	/// zh-CN: '播放详情页舞台上的实时频谱'
	String get uiSpectrumDesc => '播放详情页舞台上的实时频谱';

	/// zh-CN: '频谱样式'
	String get uiSpectrumStyle => '频谱样式';

	/// zh-CN: '柱状、圆形或波形；暂停、静音或没有声音时静止'
	String get uiSpectrumStyleDesc => '柱状、圆形或波形；暂停、静音或没有声音时静止';

	/// zh-CN: '柱状'
	String get spectrumStyleBars => '柱状';

	/// zh-CN: '圆形'
	String get spectrumStyleCircle => '圆形';

	/// zh-CN: '波形'
	String get spectrumStyleWave => '波形';

	/// zh-CN: '恢复默认显示'
	String get uiReset => '恢复默认显示';

	/// zh-CN: '重新显示上面关闭的全部界面元素'
	String get uiResetDesc => '重新显示上面关闭的全部界面元素';

	/// zh-CN: '搜索类型'
	String get searchTypeGroup => '搜索类型';

	/// zh-CN: '歌曲'
	String get searchTypeSongs => '歌曲';

	/// zh-CN: '专辑'
	String get searchTypeAlbums => '专辑';

	/// zh-CN: '艺人'
	String get searchTypeArtists => '艺人';

	/// zh-CN: '歌单'
	String get searchTypeSonglists => '歌单';

	/// zh-CN: '全部音源'
	String get searchSourceAll => '全部音源';

	/// zh-CN: '音源'
	String get searchSourceMenu => '音源';

	/// zh-CN: '音源名显示'
	String get sourceNameType => '音源名显示';

	/// zh-CN: '列表里的平台叫什么：别名是参考应用的化名，原名是平台自己的名字。'
	String get sourceNameTypeDesc => '列表里的平台叫什么：别名是参考应用的化名，原名是平台自己的名字。';

	/// zh-CN: '别名'
	String get sourceNameTypeAlias => '别名';

	/// zh-CN: '原名'
	String get sourceNameTypeReal => '原名';

	/// zh-CN: '聚合大会'
	String get sourceAliasAll => '聚合大会';

	/// zh-CN: '小蜗音乐'
	String get sourceAliasKw => '小蜗音乐';

	/// zh-CN: '小枸音乐'
	String get sourceAliasKg => '小枸音乐';

	/// zh-CN: '小秋音乐'
	String get sourceAliasTx => '小秋音乐';

	/// zh-CN: '小芸音乐'
	String get sourceAliasWy => '小芸音乐';

	/// zh-CN: '小蜜音乐'
	String get sourceAliasMg => '小蜜音乐';

	/// zh-CN: '热门'
	String get playlistHotTags => '热门';

	/// zh-CN: '排序'
	String get plazaFilterSorts => '排序';

	/// zh-CN: '分类'
	String get plazaFilterGroups => '分类';

	/// zh-CN: '标签'
	String get plazaFilterTags => '标签';

	/// zh-CN: '推荐'
	String get sortRecommend => '推荐';

	/// zh-CN: '最热'
	String get sortHot => '最热';

	/// zh-CN: '最新'
	String get sortNew => '最新';

	/// zh-CN: '热藏'
	String get sortHotCollect => '热藏';

	/// zh-CN: '飙升'
	String get sortRise => '飙升';

	/// zh-CN: '打开歌单'
	String get openPlaylistTitle => '打开歌单';

	/// zh-CN: '歌单链接或 ID'
	String get openPlaylistHint => '歌单链接或 ID';

	/// zh-CN: '仅支持当前音源的链接或 ID；粘贴内容会先解析成歌单 ID 再打开。'
	String get openPlaylistTip => '仅支持当前音源的链接或 ID；粘贴内容会先解析成歌单 ID 再打开。';

	/// zh-CN: '更新在线歌单'
	String get playlistUpdateOnline => '更新在线歌单';

	/// zh-CN: '你之前已收藏过「{name}」，是否拉取最新并覆盖里面的歌曲？'
	String duplicateListTip({required Object name}) => '你之前已收藏过「${name}」，是否拉取最新并覆盖里面的歌曲？';

	/// zh-CN: '已更新「{name}」：{count} 首。'
	String onlineUpdatedToast({required Object name, required Object count}) => '已更新「${name}」：${count} 首。';

	/// zh-CN: '更新失败，请稍后再试。'
	String get onlineUpdateFailed => '更新失败，请稍后再试。';

	/// zh-CN: '收藏榜单'
	String get boardCollect => '收藏榜单';

	/// zh-CN: '调整位置'
	String get selectionReposition => '调整位置';

	/// zh-CN: '将已选的 {count} 首歌曲的位置调整到：'
	String repositionTitle({required Object count}) => '将已选的 ${count} 首歌曲的位置调整到：';

	/// zh-CN: '请输入要调整到第几个位置'
	String get repositionHint => '请输入要调整到第几个位置';

	/// zh-CN: '移动到'
	String get selectionMoveTo => '移动到';

	/// zh-CN: '已移动 {count} 首到「{name}」。'
	String moveDoneCount({required Object count, required Object name}) => '已移动 ${count} 首到「${name}」。';

	/// zh-CN: '暂不支持歌单搜索'
	String get songlistSearchUnsupported => '暂不支持歌单搜索';

	/// zh-CN: '默认音源'
	String get defaultSource => '默认音源';

	/// zh-CN: '歌曲从哪个音源获取；自定义源脚本负责解析播放地址。'
	String get defaultSourceDesc => '歌曲从哪个音源获取；自定义源脚本负责解析播放地址。';

	/// zh-CN: '播放品质'
	String get quality => '播放品质';

	/// zh-CN: '向音源请求的音质；音源没有这一档时会给出它能提供的最高档。'
	String get qualityDesc => '向音源请求的音质；音源没有这一档时会给出它能提供的最高档。';

	/// zh-CN: '本首实际'
	String get qualityServedHere => '本首实际';

	/// zh-CN: '本首降到这档'
	String get qualityDowngraded => '本首降到这档';

	/// zh-CN: '本首没有'
	String get qualityNotInSong => '本首没有';

	/// zh-CN: '换档从下一首起生效。'
	String get qualityNextTip => '换档从下一首起生效。';

	/// zh-CN: '输出设备'
	String get audioOutput => '输出设备';

	/// zh-CN: '选择音乐的播放输出设备。'
	String get audioOutputDesc => '选择音乐的播放输出设备。';

	/// zh-CN: '128K'
	String get qualityStandard => '128K';

	/// zh-CN: '320K'
	String get qualityHigh => '320K';

	/// zh-CN: '无损'
	String get qualityLossless => '无损';

	/// zh-CN: 'Hi-Res 无损'
	String get qualityHiRes => 'Hi-Res 无损';

	/// zh-CN: 'Hi-Res'
	String get badgeHiRes => 'Hi-Res';

	/// zh-CN: '出错自动跳过'
	String get skipOnError => '出错自动跳过';

	/// zh-CN: '某个音源取不到地址时换下一个，而不是停下。'
	String get skipOnErrorDesc => '某个音源取不到地址时换下一个，而不是停下。';

	/// zh-CN: '歌曲无法播放'
	String get playbackFailedTitle => '歌曲无法播放';

	/// zh-CN: '启动时自动续播'
	String get autoplay => '启动时自动续播';

	/// zh-CN: '启动应用后接续上次的播放队列，并从上次进度继续播放。'
	String get autoplayDesc => '启动应用后接续上次的播放队列，并从上次进度继续播放。';

	/// zh-CN: '记住播放进度'
	String get rememberProgress => '记住播放进度';

	/// zh-CN: '再次打开同一首歌时，从上一次停止的位置继续。'
	String get rememberProgressDesc => '再次打开同一首歌时，从上一次停止的位置继续。';

	/// zh-CN: '自动清空已播列表'
	String get autoCleanPlayedList => '自动清空已播列表';

	/// zh-CN: '点击与播放列表相同的列表切歌时清空已播放列表，随机模式下列表内所有歌曲会重新参与随机。'
	String get autoCleanPlayedListDesc => '点击与播放列表相同的列表切歌时清空已播放列表，随机模式下列表内所有歌曲会重新参与随机。';

	/// zh-CN: '新歌加到列表顶部'
	String get addToTop => '新歌加到列表顶部';

	/// zh-CN: '关闭时新歌排在列表末尾。'
	String get addToTopDesc => '关闭时新歌排在列表末尾。';

	/// zh-CN: '列表显示音源'
	String get showSource => '列表显示音源';

	/// zh-CN: '在歌曲行旁标出它来自哪个音源。'
	String get showSourceDesc => '在歌曲行旁标出它来自哪个音源。';

	/// zh-CN: '恢复默认'
	String get playbackReset => '恢复默认';

	/// zh-CN: '自动选源、128K、出错跳过、新歌排在顶部。'
	String get playbackResetDesc => '自动选源、128K、出错跳过、新歌排在顶部。';

	/// zh-CN: '自定义源'
	String get sourcesSection => '自定义源';

	/// zh-CN: '粘贴脚本导入'
	String get sourcesImportText => '粘贴脚本导入';

	/// zh-CN: '把 lx-music 自定义源脚本的全文粘贴进来。'
	String get sourcesImportTextDesc => '把 lx-music 自定义源脚本的全文粘贴进来。';

	/// zh-CN: '从链接导入'
	String get sourcesImportUrl => '从链接导入';

	/// zh-CN: '下载链接指向的 .js 内容并导入。'
	String get sourcesImportUrlDesc => '下载链接指向的 .js 内容并导入。';

	/// zh-CN: '导入自定义源'
	String get importTitle => '导入自定义源';

	/// zh-CN: '在此粘贴脚本全文…'
	String get importScriptHint => '在此粘贴脚本全文…';

	/// zh-CN: 'https://…/source.js'
	String get importUrlHint => 'https://…/source.js';

	/// zh-CN: '先粘贴脚本或填写链接。'
	String get importMissing => '先粘贴脚本或填写链接。';

	/// zh-CN: '这不是有效的 http(s) 链接。'
	String get importUrlInvalid => '这不是有效的 http(s) 链接。';

	/// zh-CN: '这段内容不是 lx-music 自定义源：脚本开头没有带 @name 的头注释。'
	String get importNotASource => '这段内容不是 lx-music 自定义源：脚本开头没有带 @name 的头注释。';

	/// zh-CN: '脚本内容与已导入的音源相同，无需重复导入。'
	String get importDuplicate => '脚本内容与已导入的音源相同，无需重复导入。';

	/// zh-CN: '最多导入 {count} 个自定义源，先移除一个再试。'
	String importLimit({required Object count}) => '最多导入 ${count} 个自定义源，先移除一个再试。';

	/// zh-CN: '脚本下载失败：{error}'
	String importDownloadFailed({required Object error}) => '脚本下载失败：${error}';

	/// zh-CN: '已导入「{name}」'
	String importDone({required Object name}) => '已导入「${name}」';

	/// zh-CN: '已更新「{name}」'
	String importUpdated({required Object name}) => '已更新「${name}」';

	/// zh-CN: '还没有自定义源'
	String get sourcesEmpty => '还没有自定义源';

	/// zh-CN: '导入 lx-music 自定义源脚本后，它会出现在这里。'
	String get sourcesEmptyDesc => '导入 lx-music 自定义源脚本后，它会出现在这里。';

	/// zh-CN: '脚本没有提供说明。'
	String get sourceNoDescription => '脚本没有提供说明。';

	/// zh-CN: '已停用'
	String get sourceDisabled => '已停用';

	/// zh-CN: '移除源'
	String get sourceDelete => '移除源';

	/// zh-CN: '移除「{name}」？'
	String sourceDeleteTitle({required Object name}) => '移除「${name}」？';

	/// zh-CN: '脚本会一并删除；重新导入即可恢复。'
	String get sourceDeleteDesc => '脚本会一并删除；重新导入即可恢复。';

	/// zh-CN: '已移除「{name}」'
	String sourceDeleted({required Object name}) => '已移除「${name}」';

	/// zh-CN: '共导入 {count} 个'
	String sourcesCount({required Object count}) => '共导入 ${count} 个';

	/// zh-CN: '重新加载脚本'
	String get sourcesReload => '重新加载脚本';

	/// zh-CN: '重新初始化所有已导入的 lx 脚本。'
	String get sourcesReloadDesc => '重新初始化所有已导入的 lx 脚本。';

	/// zh-CN: '已加载 {count} 个脚本'
	String sourcesReloaded({required Object count}) => '已加载 ${count} 个脚本';

	/// zh-CN: '有 {count} 个脚本加载失败'
	String sourcesReloadedErrors({required Object count}) => '有 ${count} 个脚本加载失败';

	/// zh-CN: '搜索歌曲、歌手或专辑…'
	String get searchHint => '搜索歌曲、歌手或专辑…';

	/// zh-CN: '搜一首歌'
	String get searchIdleTitle => '搜一首歌';

	/// zh-CN: '输入歌名、歌手或专辑，按回车开始搜索。'
	String get searchIdleDescription => '输入歌名、歌手或专辑，按回车开始搜索。';

	/// zh-CN: '还没有播放的歌曲'
	String get playerIdleTitle => '还没有播放的歌曲';

	/// zh-CN: '从列表或搜索里选一首歌开始。'
	String get playerIdleDescription => '从列表或搜索里选一首歌开始。';

	/// zh-CN: '没有找到歌曲'
	String get noResultsTitle => '没有找到歌曲';

	/// zh-CN: '没有找到专辑'
	String get noResultsAlbumsTitle => '没有找到专辑';

	/// zh-CN: '没有找到艺人'
	String get noResultsArtistsTitle => '没有找到艺人';

	/// zh-CN: '换个关键词试试。'
	String get noResultsDescription => '换个关键词试试。';

	/// zh-CN: '搜索失败'
	String get searchFailed => '搜索失败';

	/// zh-CN: '{count} 首'
	String songsCount({required Object count}) => '${count} 首';

	/// zh-CN: '{count}次播放'
	String playsCount({required Object count}) => '${count}次播放';

	/// zh-CN: '下一首'
	String get next => '下一首';

	/// zh-CN: '上一首'
	String get previous => '上一首';

	/// zh-CN: '顺序播放'
	String get modeList => '顺序播放';

	/// zh-CN: '列表循环'
	String get modeListLoop => '列表循环';

	/// zh-CN: '单曲循环'
	String get modeSingleLoop => '单曲循环';

	/// zh-CN: '随机播放'
	String get modeRandom => '随机播放';

	/// zh-CN: '收藏歌曲'
	String get favourite => '收藏歌曲';

	/// zh-CN: '取消收藏'
	String get unfavourite => '取消收藏';

	/// zh-CN: '收藏'
	String get mineFavourites => '收藏';

	/// zh-CN: '最近播放'
	String get mineRecent => '最近播放';

	/// zh-CN: '还没有歌曲'
	String get mineEmptyTitle => '还没有歌曲';

	/// zh-CN: '收藏或播放过的歌曲会出现在这里。'
	String get mineEmptyDescription => '收藏或播放过的歌曲会出现在这里。';

	/// zh-CN: '移除'
	String get removeSong => '移除';

	/// zh-CN: '榜单加载失败'
	String get chartsFailed => '榜单加载失败';

	/// zh-CN: '队列为空'
	String get queueEmpty => '队列为空';

	/// zh-CN: '播放队列'
	String get queueTitle => '播放队列';

	/// zh-CN: '接下来播放'
	String get queueUpNext => '接下来播放';

	/// zh-CN: '已播放'
	String get queuePlayed => '已播放';

	/// zh-CN: '显示更多（还有 {count} 首）'
	String queueShowMore({required Object count}) => '显示更多（还有 ${count} 首）';

	/// zh-CN: '文件丢失'
	String get queueMissingFile => '文件丢失';

	/// zh-CN: '无法播放'
	String get queueUnplayable => '无法播放';

	/// zh-CN: '正在播放'
	String get nowPlaying => '正在播放';

	/// zh-CN: '播放面板'
	String get stagePanels => '播放面板';

	/// zh-CN: '歌词'
	String get lyrics => '歌词';

	/// zh-CN: '这首歌还没有歌词。'
	String get lyricsEmpty => '这首歌还没有歌词。';

	/// zh-CN: '歌词加载失败：{error}'
	String lyricLoadFailed({required Object error}) => '歌词加载失败：${error}';

	/// zh-CN: '打开播放页'
	String get openPlayer => '打开播放页';

	/// zh-CN: '加载更多'
	String get loadMore => '加载更多';

	/// zh-CN: '清空最近播放'
	String get clearRecent => '清空最近播放';

	/// zh-CN: '还没有播放记录'
	String get recentEmpty => '还没有播放记录';

	/// zh-CN: '去发现页或排行榜找点歌听。'
	String get recentEmptyDescription => '去发现页或排行榜找点歌听。';

	/// zh-CN: '还没有喜欢的歌曲'
	String get favouriteEmptyTitle => '还没有喜欢的歌曲';

	/// zh-CN: '点一首歌旁边的心，它就会出现在这里。'
	String get favouriteEmptyDescription => '点一首歌旁边的心，它就会出现在这里。';

	/// zh-CN: '去发现页'
	String get goDiscover => '去发现页';

	/// zh-CN: '每日推荐'
	String get quickDaily => '每日推荐';

	/// zh-CN: '私人电台'
	String get quickRadio => '私人电台';

	/// zh-CN: '排行榜'
	String get quickToplists => '排行榜';

	/// zh-CN: '新碟上架'
	String get quickNewAlbums => '新碟上架';

	/// zh-CN: '歌单广场'
	String get quickPlaza => '歌单广场';

	/// zh-CN: '{count} 次播放'
	String playCount({required Object count}) => '${count} 次播放';

	/// zh-CN: '查看'
	String get discoverBannerOpen => '查看';

	/// zh-CN: '第 {count} 张'
	String discoverBannerSlide({required Object count}) => '第 ${count} 张';

	/// zh-CN: '更多操作'
	String get moreActions => '更多操作';

	/// zh-CN: '下一首播放'
	String get playNext => '下一首播放';

	/// zh-CN: '加入歌单'
	String get addToPlaylist => '加入歌单';

	/// zh-CN: '下载'
	String get download => '下载';

	/// zh-CN: '歌曲详情'
	String get songDetails => '歌曲详情';

	/// zh-CN: '复制歌名'
	String get copySongName => '复制歌名';

	/// zh-CN: '已复制歌名'
	String get copiedSongName => '已复制歌名';

	/// zh-CN: '标题'
	String get songTableTitle => '标题';

	/// zh-CN: '专辑'
	String get songTableAlbum => '专辑';

	/// zh-CN: '时长'
	String get songTableDuration => '时长';

	/// zh-CN: '未知专辑'
	String get songAlbumUnknown => '未知专辑';

	/// zh-CN: '歌名'
	String get songDetailTitle => '歌名';

	/// zh-CN: '歌手'
	String get songDetailArtist => '歌手';

	/// zh-CN: '专辑'
	String get songDetailAlbum => '专辑';

	/// zh-CN: '时长'
	String get songDetailDuration => '时长';

	/// zh-CN: '可播档位'
	String get songDetailQualities => '可播档位';

	/// zh-CN: '来源'
	String get songDetailSource => '来源';

	/// zh-CN: '文件'
	String get songDetailPath => '文件';

	/// zh-CN: '—'
	String get songDetailEmpty => '—';

	/// zh-CN: '专辑'
	String get albumPageTitle => '专辑';

	/// zh-CN: '歌手'
	String get artistPageTitle => '歌手';

	/// zh-CN: '查看专辑'
	String get viewAlbum => '查看专辑';

	/// zh-CN: '查看歌手'
	String get viewArtist => '查看歌手';

	/// zh-CN: '该来源不支持专辑浏览'
	String get albumUnsupported => '该来源不支持专辑浏览';

	/// zh-CN: '该来源不支持歌手浏览'
	String get artistUnsupported => '该来源不支持歌手浏览';

	/// zh-CN: '「{source}」没有提供这个页面需要的数据。'
	String browseUnsupportedHint({required Object source}) => '「${source}」没有提供这个页面需要的数据。';

	/// zh-CN: '专辑加载失败'
	String get albumLoadFailed => '专辑加载失败';

	/// zh-CN: '歌手加载失败'
	String get artistLoadFailed => '歌手加载失败';

	/// zh-CN: '这张专辑没有可播放的歌曲'
	String get albumEmptyTitle => '这张专辑没有可播放的歌曲';

	/// zh-CN: '平台给出了专辑信息，但没有可播放的曲目。'
	String get albumEmptyDescription => '平台给出了专辑信息，但没有可播放的曲目。';

	/// zh-CN: '没有找到这位歌手'
	String get artistEmptyTitle => '没有找到这位歌手';

	/// zh-CN: '平台没有给出这位歌手的歌曲或专辑。'
	String get artistEmptyDescription => '平台没有给出这位歌手的歌曲或专辑。';

	/// zh-CN: '没有找到这位歌手的歌曲'
	String get artistSongsEmpty => '没有找到这位歌手的歌曲';

	/// zh-CN: '相似歌手'
	String get relatedArtists => '相似歌手';

	/// zh-CN: '相似歌曲'
	String get similarTracks => '相似歌曲';

	/// zh-CN: '相似歌曲'
	String get similarPageTitle => '相似歌曲';

	/// zh-CN: '相似歌曲'
	String get similarListHead => '相似歌曲';

	/// zh-CN: '相似歌曲加载失败'
	String get similarLoadFailed => '相似歌曲加载失败';

	/// zh-CN: '没有找到相似的歌曲'
	String get similarEmptyTitle => '没有找到相似的歌曲';

	/// zh-CN: '平台没有给出与这首相近的歌曲。'
	String get similarEmptyDescription => '平台没有给出与这首相近的歌曲。';

	/// zh-CN: '重复歌曲'
	String get dedupeTitle => '重复歌曲';

	/// zh-CN: '查重'
	String get dedupeEntry => '查重';

	/// zh-CN: '没有发现重复的歌曲'
	String get dedupeEmptyTitle => '没有发现重复的歌曲';

	/// zh-CN: '收藏和歌单里没有同一首歌出现两次。'
	String get dedupeEmptyDescription => '收藏和歌单里没有同一首歌出现两次。';

	/// zh-CN: '移除'
	String get dedupeRemove => '移除';

	/// zh-CN: '保留第一条，移除其余 {count} 首'
	String dedupeKeepFirst({required Object count}) => '保留第一条，移除其余 ${count} 首';

	/// zh-CN: '锁屏'
	String get lockScreenSection => '锁屏';

	/// zh-CN: '锁屏歌词'
	String get lockScreenLyrics => '锁屏歌词';

	/// zh-CN: '在 iPhone 的锁屏与灵动岛上跟随歌词（iOS 16.1+）。'
	String get lockScreenLyricsDesc => '在 iPhone 的锁屏与灵动岛上跟随歌词（iOS 16.1+）。';

	/// zh-CN: '{count} 张专辑'
	String albumsCount({required Object count}) => '${count} 张专辑';

	/// zh-CN: '不喜欢'
	String get dislike => '不喜欢';

	/// zh-CN: '取消不喜欢'
	String get undislike => '取消不喜欢';

	/// zh-CN: '已加入不喜欢规则，以后自动跳过'
	String get disliked => '已加入不喜欢规则，以后自动跳过';

	/// zh-CN: '已取消不喜欢'
	String get undisliked => '已取消不喜欢';

	/// zh-CN: '不喜欢规则 · {count} 条'
	String dislikeRules({required Object count}) => '不喜欢规则 · ${count} 条';

	/// zh-CN: '歌曲屏蔽'
	String get dislikeSection => '歌曲屏蔽';

	/// zh-CN: '重置'
	String get settingsReset => '重置';

	/// zh-CN: '这些歌曲出现在播放队列里时会自动跳过。'
	String get dislikeRulesDesc => '这些歌曲出现在播放队列里时会自动跳过。';

	/// zh-CN: '清除规则'
	String get dislikeRulesClear => '清除规则';

	/// zh-CN: '清空不喜欢规则？'
	String get dislikeRulesClearTitle => '清空不喜欢规则？';

	/// zh-CN: '全部不喜欢规则将被移除，此操作无法撤销。'
	String get dislikeRulesClearBody => '全部不喜欢规则将被移除，此操作无法撤销。';

	/// zh-CN: '已清除不喜欢规则'
	String get dislikeRulesCleared => '已清除不喜欢规则';

	/// zh-CN: '全部下载'
	String get downloadAll => '全部下载';

	/// zh-CN: '已加入 {count} 首到下载队列'
	String downloadAllQueued({required Object count}) => '已加入 ${count} 首到下载队列';

	/// zh-CN: '上移'
	String get moveUp => '上移';

	/// zh-CN: '下移'
	String get moveDown => '下移';

	/// zh-CN: '全部播放'
	String get playAll => '全部播放';

	/// zh-CN: '最近搜索'
	String get searchHistory => '最近搜索';

	/// zh-CN: '清空'
	String get searchHistoryClear => '清空';

	/// zh-CN: '删除这条搜索'
	String get searchHistoryRemove => '删除这条搜索';

	/// zh-CN: '热门搜索'
	String get searchHot => '热门搜索';

	/// zh-CN: '搜索页为空时显示音源提供的热门搜索词。'
	String get searchHotDesc => '搜索页为空时显示音源提供的热门搜索词。';

	/// zh-CN: '新建歌单'
	String get playlistCreate => '新建歌单';

	/// zh-CN: '新建歌单'
	String get playlistCreateTitle => '新建歌单';

	/// zh-CN: '导入歌单'
	String get playlistImportDefaultName => '导入歌单';

	/// zh-CN: '添加本地歌曲'
	String get playlistAddLocal => '添加本地歌曲';

	/// zh-CN: '选择歌曲文件'
	String get playlistAddLocalDesc => '选择歌曲文件';

	/// zh-CN: '已添加 {count} 首歌曲'
	String playlistAddLocalDone({required Object count}) => '已添加 ${count} 首歌曲';

	/// zh-CN: '所选歌曲都已在列表中'
	String get playlistAddLocalNone => '所选歌曲都已在列表中';

	/// zh-CN: '歌单名称'
	String get playlistName => '歌单名称';

	/// zh-CN: '给歌单起个名字'
	String get playlistNameHint => '给歌单起个名字';

	/// zh-CN: '重命名'
	String get playlistRename => '重命名';

	/// zh-CN: '重命名歌单'
	String get playlistRenameTitle => '重命名歌单';

	/// zh-CN: '删除歌单'
	String get playlistDelete => '删除歌单';

	/// zh-CN: '删除「{name}」？'
	String playlistDeleteTitle({required Object name}) => '删除「${name}」？';

	/// zh-CN: '歌单会从列表里移除，歌曲本身不会删除。'
	String get playlistDeleteDesc => '歌单会从列表里移除，歌曲本身不会删除。';

	/// zh-CN: '清空歌单'
	String get playlistClear => '清空歌单';

	/// zh-CN: '歌单还是空的'
	String get playlistEmptyTitle => '歌单还是空的';

	/// zh-CN: '在歌曲行的「更多」里把歌加进来。'
	String get playlistEmptyDescription => '在歌曲行的「更多」里把歌加进来。';

	/// zh-CN: '已加入「{name}」'
	String playlistAdded({required Object name}) => '已加入「${name}」';

	/// zh-CN: '已加入 {count} 首到「{name}」'
	String playlistAddedCount({required Object count, required Object name}) => '已加入 ${count} 首到「${name}」';

	/// zh-CN: '「{name}」里已经有这首歌'
	String playlistAlreadyIn({required Object name}) => '「${name}」里已经有这首歌';

	/// zh-CN: '{count} 个歌单'
	String playlistsCount({required Object count}) => '${count} 个歌单';

	/// zh-CN: '导入歌单'
	String get playlistImport => '导入歌单';

	/// zh-CN: '已导入「{name}」'
	String playlistImportDone({required Object name}) => '已导入「${name}」';

	/// zh-CN: '导入失败：{error}'
	String playlistImportFailed({required Object error}) => '导入失败：${error}';

	/// zh-CN: '备份文件中列表与现有列表 ID 相同时，现有列表内歌曲将会被覆盖，是否要继续？'
	String get playlistImportLxmcConfirm => '备份文件中列表与现有列表 ID 相同时，现有列表内歌曲将会被覆盖，是否要继续？';

	/// zh-CN: '已导入 {lists} 个列表、{songs} 首歌曲'
	String playlistImportLxmcDone({required Object lists, required Object songs}) => '已导入 ${lists} 个列表、${songs} 首歌曲';

	/// zh-CN: '不是可导入的 lx-music 列表备份'
	String get playlistImportLxmcUnsupported => '不是可导入的 lx-music 列表备份';

	/// zh-CN: '导出歌单'
	String get playlistExport => '导出歌单';

	/// zh-CN: '已导出到 {path}'
	String playlistExportDone({required Object path}) => '已导出到 ${path}';

	/// zh-CN: '导出失败：{error}'
	String playlistExportFailed({required Object error}) => '导出失败：${error}';

	/// zh-CN: '排序'
	String get playlistSort => '排序';

	/// zh-CN: '按歌名'
	String get sortByTitle => '按歌名';

	/// zh-CN: '按歌手'
	String get sortByArtist => '按歌手';

	/// zh-CN: '按专辑'
	String get sortByAlbum => '按专辑';

	/// zh-CN: '按时长'
	String get sortByDuration => '按时长';

	/// zh-CN: '随机排序'
	String get sortByShuffle => '随机排序';

	/// zh-CN: '选择'
	String get selectionStart => '选择';

	/// zh-CN: '取消选择'
	String get selectionCancel => '取消选择';

	/// zh-CN: '已选 {count} 首'
	String selectionCount({required Object count}) => '已选 ${count} 首';

	/// zh-CN: '全选'
	String get selectionAll => '全选';

	/// zh-CN: '单选'
	String get selectionSingle => '单选';

	/// zh-CN: '区间'
	String get selectionRange => '区间';

	/// zh-CN: '取消全选'
	String get selectionClear => '取消全选';

	/// zh-CN: '下载'
	String get selectionDownload => '下载';

	/// zh-CN: '移除'
	String get selectionRemove => '移除';

	/// zh-CN: '所选歌曲将从该歌单移除，歌单本身保留。'
	String get selectionRemoveConfirmDesc => '所选歌曲将从该歌单移除，歌单本身保留。';

	/// zh-CN: '移除 {count} 首歌曲？'
	String selectionRemoveConfirmTitle({required Object count}) => '移除 ${count} 首歌曲？';

	/// zh-CN: '已移除 {count} 首'
	String selectionRemoveDone({required Object count}) => '已移除 ${count} 首';

	/// zh-CN: '这一类还没有任务'
	String get downloadFilterEmpty => '这一类还没有任务';

	/// zh-CN: '换一个筛选，或先在歌曲行的「更多」里下载。'
	String get downloadFilterEmptyDesc => '换一个筛选，或先在歌曲行的「更多」里下载。';

	/// zh-CN: '这首歌已经在下载队列里'
	String get downloadDuplicate => '这首歌已经在下载队列里';

	/// zh-CN: '这首歌没有可下载的音源（本地文件或当前音源未覆盖）'
	String get downloadUnsupported => '这首歌没有可下载的音源（本地文件或当前音源未覆盖）';

	/// zh-CN: '下载失败：{error}'
	String downloadFailed({required Object error}) => '下载失败：${error}';

	/// zh-CN: '下载目录'
	String get downloadDirectory => '下载目录';

	/// zh-CN: '下载行为'
	String get downloadBehaviour => '下载行为';

	/// zh-CN: '文件与命名'
	String get downloadNaming => '文件与命名';

	/// zh-CN: '标签与歌词'
	String get downloadTags => '标签与歌词';

	/// zh-CN: '使用默认目录'
	String get downloadDirectoryDefault => '使用默认目录';

	/// zh-CN: '回到应用默认的下载文件夹。'
	String get downloadDirectoryDefaultDesc => '回到应用默认的下载文件夹。';

	/// zh-CN: '下载目录已更新'
	String get downloadDirectoryUpdated => '下载目录已更新';

	/// zh-CN: '无法写入这个目录'
	String get downloadDirectoryFailed => '无法写入这个目录';

	/// zh-CN: '自动换源下载'
	String get downloadUseOtherSource => '自动换源下载';

	/// zh-CN: '当无法从歌曲的原始来源下载时，尝试切换到其他来源下载。注：此功能不 100% 保证换源后的歌曲版本与原版一致。'
	String get downloadUseOtherSourceDesc => '当无法从歌曲的原始来源下载时，尝试切换到其他来源下载。注：此功能不 100% 保证换源后的歌曲版本与原版一致。';

	/// zh-CN: '下载格式'
	String get downloadType => '下载格式';

	/// zh-CN: '原格式会尽量保留音源容器；转码需要 ffmpeg。'
	String get downloadTypeDesc => '原格式会尽量保留音源容器；转码需要 ffmpeg。';

	/// zh-CN: '原格式'
	String get downloadTypeOriginal => '原格式';

	/// zh-CN: 'MP3'
	String get downloadTypeMp3 => 'MP3';

	/// zh-CN: 'M4A'
	String get downloadTypeM4a => 'M4A';

	/// zh-CN: 'FLAC'
	String get downloadTypeFlac => 'FLAC';

	/// zh-CN: 'OGG'
	String get downloadTypeOgg => 'OGG';

	/// zh-CN: 'WAV'
	String get downloadTypeWav => 'WAV';

	/// zh-CN: '文件名格式'
	String get downloadPattern => '文件名格式';

	/// zh-CN: '占位符（花括号）：title、artist、album、quality、source、list、index。'
	String get downloadPatternHint => '占位符（花括号）：title、artist、album、quality、source、list、index。';

	/// zh-CN: '编辑'
	String get downloadPatternEdit => '编辑';

	/// zh-CN: '嵌入封面'
	String get downloadEmbedCover => '嵌入封面';

	/// zh-CN: '把歌曲封面写入音频标签。'
	String get downloadEmbedCoverDesc => '把歌曲封面写入音频标签。';

	/// zh-CN: '嵌入歌词'
	String get downloadEmbedLyric => '嵌入歌词';

	/// zh-CN: '把歌词写入音频标签，随文件一起播放。'
	String get downloadEmbedLyricDesc => '把歌词写入音频标签，随文件一起播放。';

	/// zh-CN: '歌词包含翻译'
	String get downloadIncludeTranslation => '歌词包含翻译';

	/// zh-CN: '下载的歌词文件与内嵌歌词一并写入翻译。'
	String get downloadIncludeTranslationDesc => '下载的歌词文件与内嵌歌词一并写入翻译。';

	/// zh-CN: '歌词包含音译'
	String get downloadIncludeRomanization => '歌词包含音译';

	/// zh-CN: '下载的歌词文件与内嵌歌词一并写入音译。'
	String get downloadIncludeRomanizationDesc => '下载的歌词文件与内嵌歌词一并写入音译。';

	/// zh-CN: '保存歌词文件'
	String get downloadWriteLyric => '保存歌词文件';

	/// zh-CN: '在音频文件旁写一个同名 .lrc。'
	String get downloadWriteLyricDesc => '在音频文件旁写一个同名 .lrc。';

	/// zh-CN: '跳过已存在文件'
	String get downloadSkipExisting => '跳过已存在文件';

	/// zh-CN: '目标文件已存在时不再下载。'
	String get downloadSkipExistingDesc => '目标文件已存在时不再下载。';

	/// zh-CN: '按歌单分文件夹'
	String get downloadGroupByList => '按歌单分文件夹';

	/// zh-CN: '从歌单下载时，文件保存到以歌单命名的子文件夹。'
	String get downloadGroupByListDesc => '从歌单下载时，文件保存到以歌单命名的子文件夹。';

	/// zh-CN: '排队中'
	String get downloadStatusQueued => '排队中';

	/// zh-CN: '写入标签'
	String get downloadStatusProcessing => '写入标签';

	/// zh-CN: '已跳过'
	String get downloadStatusSkipped => '已跳过';

	/// zh-CN: '下载进度'
	String get downloadProgress => '下载进度';

	/// zh-CN: '音频文件会随这条记录一并删除，此操作无法撤销。'
	String get downloadDeleteFileBody => '音频文件会随这条记录一并删除，此操作无法撤销。';

	/// zh-CN: '继续'
	String get downloadResume => '继续';

	/// zh-CN: '暂停'
	String get downloadPause => '暂停';

	/// zh-CN: '在歌曲行的「更多」里下载，文件会出现在这里。'
	String get downloadsEmptyDescription => '在歌曲行的「更多」里下载，文件会出现在这里。';

	/// zh-CN: '添加文件夹'
	String get localAddFolder => '添加文件夹';

	/// zh-CN: '下载的歌会自己扫进来；添加本机音乐文件夹后，它们和在线歌曲一样能播。'
	String get localHint => '下载的歌会自己扫进来；添加本机音乐文件夹后，它们和在线歌曲一样能播。';

	/// zh-CN: '{count} 个文件'
	String localFiles({required Object count}) => '${count} 个文件';

	/// zh-CN: '重新扫描'
	String get localRescan => '重新扫描';

	/// zh-CN: '音乐文件夹'
	String get localFolders => '音乐文件夹';

	/// zh-CN: '移除文件夹'
	String get localRemoveFolder => '移除文件夹';

	/// zh-CN: '将该文件夹从本地音乐中移除？文件夹里的文件不会被删除。'
	String get localRemoveFolderDesc => '将该文件夹从本地音乐中移除？文件夹里的文件不会被删除。';

	/// zh-CN: '扫描失败'
	String get localFailed => '扫描失败';

	/// zh-CN: '还没有本地音乐'
	String get localEmptyTitle => '还没有本地音乐';

	/// zh-CN: '下载的歌会自己进到这个列表；要放本机已有的文件，添加一个存放音频的文件夹。'
	String get localEmptyDescription => '下载的歌会自己进到这个列表；要放本机已有的文件，添加一个存放音频的文件夹。';

	/// zh-CN: '无法添加文件夹：{error}'
	String localFolderFailed({required Object error}) => '无法添加文件夹：${error}';

	/// zh-CN: '播放速度'
	String get playbackRate => '播放速度';

	/// zh-CN: '音调补偿'
	String get preservesPitch => '音调补偿';

	/// zh-CN: '切换淡入淡出'
	String get transitionFade => '切换淡入淡出';

	/// zh-CN: '歌曲切换时旧歌淡出、新歌淡入；暂停与恢复各带一次短促的呼吸。关闭则硬切。'
	String get transitionFadeDesc => '歌曲切换时旧歌淡出、新歌淡入；暂停与恢复各带一次短促的呼吸。关闭则硬切。';

	/// zh-CN: '关闭'
	String get fadeOff => '关闭';

	/// zh-CN: '{count} 秒'
	String fadeSeconds({required Object count}) => '${count} 秒';

	/// zh-CN: '响度归一'
	String get loudnessNormalize => '响度归一';

	/// zh-CN: '自动拉平歌曲之间的响度差异，安静的歌不必手动调大音量。与音效开关相互独立。'
	String get loudnessNormalizeDesc => '自动拉平歌曲之间的响度差异，安静的歌不必手动调大音量。与音效开关相互独立。';

	/// zh-CN: '睡眠定时'
	String get sleepTimer => '睡眠定时';

	/// zh-CN: '关闭'
	String get sleepOff => '关闭';

	/// zh-CN: '{count} 分钟'
	String sleepMinutes({required Object count}) => '${count} 分钟';

	/// zh-CN: '播完当前歌曲'
	String get sleepAfterCurrent => '播完当前歌曲';

	/// zh-CN: '{value} 后暂停'
	String sleepRemaining({required Object value}) => '${value} 后暂停';

	/// zh-CN: '歌词延迟'
	String get lyricOffset => '歌词延迟';

	/// zh-CN: '正值让歌词更晚出现。'
	String get lyricOffsetDesc => '正值让歌词更晚出现。';

	/// zh-CN: '不偏移'
	String get lyricOffsetReset => '不偏移';

	/// zh-CN: '显示翻译'
	String get lyricTranslation => '显示翻译';

	/// zh-CN: '歌词内容'
	String get lyricContent => '歌词内容';

	/// zh-CN: '歌词显示'
	String get lyricDisplay => '歌词显示';

	/// zh-CN: '时间轴'
	String get lyricTiming => '时间轴';

	/// zh-CN: '歌词带翻译时一并显示。'
	String get lyricTranslationDesc => '歌词带翻译时一并显示。';

	/// zh-CN: '显示音译'
	String get lyricRomanization => '显示音译';

	/// zh-CN: '歌词带音译或罗马音时一并显示。'
	String get lyricRomanizationDesc => '歌词带音译或罗马音时一并显示。';

	/// zh-CN: '翻译/音译顺序'
	String get lyricSwapSecondary => '翻译/音译顺序';

	/// zh-CN: '交换翻译与音译在歌词行中的先后顺序。'
	String get lyricSwapSecondaryDesc => '交换翻译与音译在歌词行中的先后顺序。';

	/// zh-CN: '简体转繁体'
	String get lyricTraditionalize => '简体转繁体';

	/// zh-CN: '把歌词文本改写为繁体中文。'
	String get lyricTraditionalizeDesc => '把歌词文本改写为繁体中文。';

	/// zh-CN: '逐字歌词'
	String get lyricWordTimed => '逐字歌词';

	/// zh-CN: '平台提供逐字时间轴时按字高亮演唱。'
	String get lyricWordTimedDesc => '平台提供逐字时间轴时按字高亮演唱。';

	/// zh-CN: '歌词字号'
	String get lyricFontScale => '歌词字号';

	/// zh-CN: '歌词面板的缩放比例（100%–200%）。'
	String get lyricFontScaleDesc => '歌词面板的缩放比例（100%–200%）。';

	/// zh-CN: '示例：下面的改动会立即反映在这三行里。'
	String get lyricPreviewHint => '示例：下面的改动会立即反映在这三行里。';

	/// zh-CN: '夜色漫过窗台'
	String get lyricSampleLine1 => '夜色漫过窗台';

	/// zh-CN: '我把耳机戴好'
	String get lyricSampleLine2 => '我把耳机戴好';

	/// zh-CN: '让这一首歌把世界放慢'
	String get lyricSampleLine3 => '让这一首歌把世界放慢';

	/// zh-CN: '听见风穿过安静的夜'
	String get lyricSampleLine4 => '听见风穿过安静的夜';

	/// zh-CN: 'The night spills over the windowsill'
	String get lyricSampleTranslation1 => 'The night spills over the windowsill';

	/// zh-CN: 'I put my headphones on'
	String get lyricSampleTranslation2 => 'I put my headphones on';

	/// zh-CN: 'Let this song slow down the world'
	String get lyricSampleTranslation3 => 'Let this song slow down the world';

	/// zh-CN: 'Hearing the breeze drift through the quiet night'
	String get lyricSampleTranslation4 => 'Hearing the breeze drift through the quiet night';

	/// zh-CN: 'yè sè màn guò chuāng tái'
	String get lyricSampleRomanization1 => 'yè sè màn guò chuāng tái';

	/// zh-CN: 'wǒ bǎ ěr jī dài hǎo'
	String get lyricSampleRomanization2 => 'wǒ bǎ ěr jī dài hǎo';

	/// zh-CN: 'ràng zhè yī shǒu gē bǎ shì jiè fàng màn'
	String get lyricSampleRomanization3 => 'ràng zhè yī shǒu gē bǎ shì jiè fàng màn';

	/// zh-CN: 'tīng jiàn fēng chuān guò ān jìng de yè'
	String get lyricSampleRomanization4 => 'tīng jiàn fēng chuān guò ān jìng de yè';

	/// zh-CN: '缩小字号'
	String get lyricFontSmaller => '缩小字号';

	/// zh-CN: '放大字号'
	String get lyricFontLarger => '放大字号';

	/// zh-CN: '重置字号'
	String get lyricFontReset => '重置字号';

	/// zh-CN: '歌词对齐'
	String get lyricAlignment => '歌词对齐';

	/// zh-CN: '歌词在面板内的对齐方式。'
	String get lyricAlignmentDesc => '歌词在面板内的对齐方式。';

	/// zh-CN: '放大当前行'
	String get lyricZoomActive => '放大当前行';

	/// zh-CN: '正在唱的一句歌词略大，便于跟唱。'
	String get lyricZoomActiveDesc => '正在唱的一句歌词略大，便于跟唱。';

	/// zh-CN: '显示播放进度'
	String get lyricProgress => '显示播放进度';

	/// zh-CN: '在歌词面板上方显示歌曲的播放进度。'
	String get lyricProgressDesc => '在歌词面板上方显示歌曲的播放进度。';

	/// zh-CN: '拖拽歌词调整进度'
	String get lyricDragSeek => '拖拽歌词调整进度';

	/// zh-CN: '拖动歌词面板选句，三秒无操作回到当前句。'
	String get lyricDragSeekDesc => '拖动歌词面板选句，三秒无操作回到当前句。';

	/// zh-CN: '从此句播放'
	String get lyricScrubPlay => '从此句播放';

	/// zh-CN: '歌词风格'
	String get lyricStyle => '歌词风格';

	/// zh-CN: '切换歌词排版、逐字流光与行切换过渡动效。'
	String get lyricStyleDesc => '切换歌词排版、逐字流光与行切换过渡动效。';

	/// zh-CN: '果味流光'
	String get lyricStyleAppleMusic => '果味流光';

	/// zh-CN: '极光流韵'
	String get lyricStyleAurora => '极光流韵';

	/// zh-CN: '灵动层叠'
	String get lyricStyleCascade => '灵动层叠';

	/// zh-CN: '经典素雅'
	String get lyricStyleMoss => '经典素雅';

	/// zh-CN: '影院字幕'
	String get lyricStyleCinema => '影院字幕';

	/// zh-CN: '歌词景深模糊'
	String get lyricBlur => '歌词景深模糊';

	/// zh-CN: '开启时非当前行按距离柔和虚化；关闭时改为淡出渐隐，每行都保持锐利。'
	String get lyricBlurDesc => '开启时非当前行按距离柔和虚化；关闭时改为淡出渐隐，每行都保持锐利。';

	/// zh-CN: '桌面歌词'
	String get desktopLyrics => '桌面歌词';

	/// zh-CN: '桌面歌词已开启'
	String get desktopLyricsOn => '桌面歌词已开启';

	/// zh-CN: '桌面歌词已关闭'
	String get desktopLyricsOff => '桌面歌词已关闭';

	/// zh-CN: '当前平台没有桌面歌词窗口或未授权'
	String get desktopLyricsUnavailable => '当前平台没有桌面歌词窗口或未授权';

	/// zh-CN: '示例：桌面歌词会按下面的样式显示。'
	String get desktopLyricPreviewHint => '示例：桌面歌词会按下面的样式显示。';

	/// zh-CN: '在桌面上悬浮显示当前歌词；关闭后保留下面的样式。'
	String get desktopLyricEnableDesc => '在桌面上悬浮显示当前歌词；关闭后保留下面的样式。';

	/// zh-CN: '锁定歌词'
	String get desktopLyricLock => '锁定歌词';

	/// zh-CN: '锁定后鼠标点击穿过歌词窗口，不会挡住下面的程序。'
	String get desktopLyricLockDesc => '锁定后鼠标点击穿过歌词窗口，不会挡住下面的程序。';

	/// zh-CN: '样式'
	String get desktopLyricStyleSection => '样式';

	/// zh-CN: '布局'
	String get desktopLyricLayoutSection => '布局';

	/// zh-CN: '显示与锁定'
	String get desktopLyricShow => '显示与锁定';

	/// zh-CN: '字号'
	String get desktopLyricFontSize => '字号';

	/// zh-CN: '桌面歌词的字体大小。'
	String get desktopLyricFontSizeDesc => '桌面歌词的字体大小。';

	/// zh-CN: '不透明度'
	String get desktopLyricOpacity => '不透明度';

	/// zh-CN: '桌面歌词窗口的整体不透明度。'
	String get desktopLyricOpacityDesc => '桌面歌词窗口的整体不透明度。';

	/// zh-CN: '文字颜色'
	String get desktopLyricTextColor => '文字颜色';

	/// zh-CN: '桌面歌词的主文字颜色。'
	String get desktopLyricTextColorDesc => '桌面歌词的主文字颜色。';

	/// zh-CN: '描边颜色'
	String get desktopLyricStrokeColor => '描边颜色';

	/// zh-CN: '文字描边的颜色；描边宽度为 0 时不起作用。'
	String get desktopLyricStrokeColorDesc => '文字描边的颜色；描边宽度为 0 时不起作用。';

	/// zh-CN: '描边宽度'
	String get desktopLyricStrokeWidth => '描边宽度';

	/// zh-CN: '文字描边的粗细，0 表示不描边。'
	String get desktopLyricStrokeWidthDesc => '文字描边的粗细，0 表示不描边。';

	/// zh-CN: '歌词间距'
	String get desktopLyricLineGap => '歌词间距';

	/// zh-CN: '歌词行与行之间的间距大小。'
	String get desktopLyricLineGapDesc => '歌词行与行之间的间距大小。';

	/// zh-CN: '歌词显示方向'
	String get desktopLyricDirection => '歌词显示方向';

	/// zh-CN: '垂直方向按从上到下、从右到左的直排显示。'
	String get desktopLyricDirectionDesc => '垂直方向按从上到下、从右到左的直排显示。';

	/// zh-CN: '水平方向'
	String get desktopLyricDirectionHorizontal => '水平方向';

	/// zh-CN: '垂直方向'
	String get desktopLyricDirectionVertical => '垂直方向';

	/// zh-CN: '加粗逐行歌词'
	String get desktopLyricBoldLine => '加粗逐行歌词';

	/// zh-CN: '主歌词行以粗体绘制。'
	String get desktopLyricBoldLineDesc => '主歌词行以粗体绘制。';

	/// zh-CN: '加粗翻译、罗马音歌词'
	String get desktopLyricBoldExtended => '加粗翻译、罗马音歌词';

	/// zh-CN: '翻译与罗马音副行以粗体绘制。'
	String get desktopLyricBoldExtendedDesc => '翻译与罗马音副行以粗体绘制。';

	/// zh-CN: '无'
	String get desktopLyricStrokeNone => '无';

	/// zh-CN: '黑色'
	String get desktopLyricColorBlack => '黑色';

	/// zh-CN: '灰色'
	String get desktopLyricColorGray => '灰色';

	/// zh-CN: '深灰'
	String get desktopLyricColorSlate => '深灰';

	/// zh-CN: '对齐方式'
	String get desktopLyricAlignment => '对齐方式';

	/// zh-CN: '歌词在窗口内的水平对齐。'
	String get desktopLyricAlignmentDesc => '歌词在窗口内的水平对齐。';

	/// zh-CN: '左对齐'
	String get desktopLyricAlignLeft => '左对齐';

	/// zh-CN: '居中'
	String get desktopLyricAlignCenter => '居中';

	/// zh-CN: '右对齐'
	String get desktopLyricAlignRight => '右对齐';

	/// zh-CN: '气泡皮肤'
	String get desktopLyricBubbleSection => '气泡皮肤';

	/// zh-CN: '关闭气泡'
	String get desktopLyricBubbleOff => '关闭气泡';

	/// zh-CN: '神秘太空'
	String get desktopLyricBubbleSkinSpace => '神秘太空';

	/// zh-CN: '蓝色海洋'
	String get desktopLyricBubbleSkinOcean => '蓝色海洋';

	/// zh-CN: '冬雪纷飞'
	String get desktopLyricBubbleSkinSnow => '冬雪纷飞';

	/// zh-CN: '浪漫爱情'
	String get desktopLyricBubbleSkinRomance => '浪漫爱情';

	/// zh-CN: '森林清晨'
	String get desktopLyricBubbleSkinForest => '森林清晨';

	/// zh-CN: '气泡透明度'
	String get desktopLyricBubbleOpacity => '气泡透明度';

	/// zh-CN: '气泡背景的不透明度，越低越透。'
	String get desktopLyricBubbleOpacityDesc => '气泡背景的不透明度，越低越透。';

	/// zh-CN: '切换单行'
	String get desktopLyricSingleLine => '切换单行';

	/// zh-CN: '只显示当前一行，隐藏下一行歌词。'
	String get desktopLyricSingleLineDesc => '只显示当前一行，隐藏下一行歌词。';

	/// zh-CN: '歌词动效'
	String get desktopLyricEffectSection => '歌词动效';

	/// zh-CN: '主歌词行的动画效果；智能推荐按歌曲挑选。'
	String get desktopLyricEffectDesc => '主歌词行的动画效果；智能推荐按歌曲挑选。';

	/// zh-CN: '智能推荐'
	String get desktopLyricEffectAuto => '智能推荐';

	/// zh-CN: '无'
	String get desktopLyricEffectClassic => '无';

	/// zh-CN: '流光'
	String get desktopLyricEffectShimmer => '流光';

	/// zh-CN: '呼吸'
	String get desktopLyricEffectBreathe => '呼吸';

	/// zh-CN: '星光'
	String get desktopLyricEffectStarlight => '星光';

	/// zh-CN: '弹入'
	String get desktopLyricEffectBounce => '弹入';

	/// zh-CN: '波浪'
	String get desktopLyricEffectWave => '波浪';

	/// zh-CN: '霓虹'
	String get desktopLyricEffectNeon => '霓虹';

	/// zh-CN: '白色'
	String get desktopLyricColorWhite => '白色';

	/// zh-CN: '黄色'
	String get desktopLyricColorYellow => '黄色';

	/// zh-CN: '青色'
	String get desktopLyricColorCyan => '青色';

	/// zh-CN: '粉色'
	String get desktopLyricColorPink => '粉色';

	/// zh-CN: '绿色'
	String get desktopLyricColorGreen => '绿色';

	/// zh-CN: '橙色'
	String get desktopLyricColorOrange => '橙色';

	/// zh-CN: '清空播放队列'
	String get clearQueue => '清空播放队列';

	/// zh-CN: '清空播放队列？'
	String get clearQueueConfirmTitle => '清空播放队列？';

	/// zh-CN: '队列中的所有歌曲都会被移除，此操作无法撤销。'
	String get clearQueueConfirmBody => '队列中的所有歌曲都会被移除，此操作无法撤销。';

	/// zh-CN: '导出歌词'
	String get exportLyric => '导出歌词';

	/// zh-CN: '关联本地歌词'
	String get associateLyric => '关联本地歌词';

	/// zh-CN: '已关联歌词'
	String get associateLyricDone => '已关联歌词';

	/// zh-CN: '关联失败：文件里没有可用的歌词'
	String get associateLyricFailed => '关联失败：文件里没有可用的歌词';

	/// zh-CN: '取消关联歌词'
	String get lyricOverrideRemove => '取消关联歌词';

	/// zh-CN: '在线搜索歌词'
	String get lyricSearch => '在线搜索歌词';

	/// zh-CN: '为「{title}」搜索歌词'
	String lyricSearchFor({required Object title}) => '为「${title}」搜索歌词';

	/// zh-CN: '输入歌名，或「歌手 - 歌名」'
	String get lyricSearchHint => '输入歌名，或「歌手 - 歌名」';

	/// zh-CN: '搜索'
	String get lyricSearchAction => '搜索';

	/// zh-CN: '没有找到匹配的歌曲'
	String get lyricSearchEmpty => '没有找到匹配的歌曲';

	/// zh-CN: '搜索失败：{error}'
	String lyricSearchFailed({required Object error}) => '搜索失败：${error}';

	/// zh-CN: '这首歌没有可用的歌词'
	String get lyricSearchNoLyric => '这首歌没有可用的歌词';

	/// zh-CN: '已应用「{title}」的歌词'
	String lyricSearchApplied({required Object title}) => '已应用「${title}」的歌词';

	/// zh-CN: '评论'
	String get comments => '评论';

	/// zh-CN: '热门'
	String get commentsHot => '热门';

	/// zh-CN: '最新'
	String get commentsNew => '最新';

	/// zh-CN: '还没有评论'
	String get commentsEmpty => '还没有评论';

	/// zh-CN: '评论加载失败：{error}'
	String commentsFailed({required Object error}) => '评论加载失败：${error}';

	/// zh-CN: '{count} 条评论'
	String commentsCount({required Object count}) => '${count} 条评论';

	/// zh-CN: '{count} 条回复'
	String commentsReplies({required Object count}) => '${count} 条回复';

	/// zh-CN: '本地歌曲没有在线评论'
	String get commentsLocalOnly => '本地歌曲没有在线评论';

	/// zh-CN: '歌词已保存到 {path}'
	String exportLyricDone({required Object path}) => '歌词已保存到 ${path}';

	/// zh-CN: '歌词导出失败：{error}'
	String exportLyricFailed({required Object error}) => '歌词导出失败：${error}';

	/// zh-CN: '音效'
	String get eqSection => '音效';

	/// zh-CN: '启用音效'
	String get eqEnabled => '启用音效';

	/// zh-CN: '关闭时音频完全不经过处理，频段参数保持不变。'
	String get eqEnabledDesc => '关闭时音频完全不经过处理，频段参数保持不变。';

	/// zh-CN: '音效预设'
	String get eqPreset => '音效预设';

	/// zh-CN: '预设代表目标听感，不保证不同耳机音箱上效果一致。'
	String get eqPresetDesc => '预设代表目标听感，不保证不同耳机音箱上效果一致。';

	/// zh-CN: '自定义'
	String get eqPresetCustom => '自定义';

	/// zh-CN: '预放增益'
	String get eqPreamp => '预放增益';

	/// zh-CN: '作用于频段之前；曲线削波时先降这里。'
	String get eqPreampDesc => '作用于频段之前；曲线削波时先降这里。';

	/// zh-CN: '启用快捷键'
	String get hkEnable => '启用快捷键';

	/// zh-CN: '应用窗口内的传输与音量快捷键。'
	String get hkEnableDesc => '应用窗口内的传输与音量快捷键。';

	/// zh-CN: '全局快捷键'
	String get hkGlobal => '全局快捷键';

	/// zh-CN: '把同一张组合表注册进系统；窗口未聚焦时也生效。'
	String get hkGlobalDesc => '把同一张组合表注册进系统；窗口未聚焦时也生效。';

	/// zh-CN: '未设置'
	String get hkUnset => '未设置';

	/// zh-CN: '按下新组合，Esc 取消'
	String get hkPressNew => '按下新组合，Esc 取消';

	/// zh-CN: '恢复默认'
	String get hkReset => '恢复默认';

	/// zh-CN: '还原默认组合。'
	String get hkResetDesc => '还原默认组合。';

	/// zh-CN: '重置'
	String get eqReset => '重置';

	/// zh-CN: '组合被其他应用占用时注册失败；全局快捷键在系统范围生效。'
	String get hkNote => '组合被其他应用占用时注册失败；全局快捷键在系统范围生效。';

	/// zh-CN: '播放 / 暂停'
	String get hkTogglePlay => '播放 / 暂停';

	/// zh-CN: '下一首'
	String get hkNext => '下一首';

	/// zh-CN: '上一首'
	String get hkPrev => '上一首';

	/// zh-CN: '快退 5 秒'
	String get hkSeekBackward => '快退 5 秒';

	/// zh-CN: '快进 5 秒'
	String get hkSeekForward => '快进 5 秒';

	/// zh-CN: '音量加'
	String get hkVolumeUp => '音量加';

	/// zh-CN: '音量减'
	String get hkVolumeDown => '音量减';

	/// zh-CN: '静音'
	String get hkVolumeMute => '静音';

	/// zh-CN: '收藏'
	String get hkMusicLove => '收藏';

	/// zh-CN: '取消收藏'
	String get hkMusicUnlove => '取消收藏';

	/// zh-CN: '不喜欢'
	String get hkMusicDislike => '不喜欢';

	/// zh-CN: '所有频段与预放增益归零。'
	String get eqResetDesc => '所有频段与预放增益归零。';

	/// zh-CN: '拖动滑块调整频段；曲线实时更新并即时应用到播放。'
	String get eqHint => '拖动滑块调整频段；曲线实时更新并即时应用到播放。';

	/// zh-CN: '频响曲线为理论预测；实际音频以这组参数生成的 FFmpeg 滤镜链为准。'
	String get eqChainNote => '频响曲线为理论预测；实际音频以这组参数生成的 FFmpeg 滤镜链为准。';

	/// zh-CN: '流行'
	String get eqPresetPop => '流行';

	/// zh-CN: '摇滚'
	String get eqPresetRock => '摇滚';

	/// zh-CN: '古典'
	String get eqPresetClassical => '古典';

	/// zh-CN: '爵士'
	String get eqPresetJazz => '爵士';

	/// zh-CN: '电子'
	String get eqPresetElectronic => '电子';

	/// zh-CN: '重低音'
	String get eqPresetBass => '重低音';

	/// zh-CN: '清晰人声'
	String get eqPresetVocal => '清晰人声';

	/// zh-CN: '现场感'
	String get eqPresetLive => '现场感';

	/// zh-CN: '平直响应'
	String get eqPresetFlat => '平直响应';

	/// zh-CN: '音效中心'
	String get eqCenter => '音效中心';

	/// zh-CN: '自定义你的专属音效风格'
	String get eqCenterSubtitle => '自定义你的专属音效风格';

	/// zh-CN: '已启用'
	String get eqCenterEnabled => '已启用';

	/// zh-CN: '当前音效'
	String get eqCenterNow => '当前音效';

	/// zh-CN: '未启用'
	String get eqCenterDisabled => '未启用';

	/// zh-CN: '推荐音效'
	String get eqCenterRecommended => '推荐音效';

	/// zh-CN: '均衡器'
	String get eqCenterBands => '均衡器';

	/// zh-CN: '10 段 · 自定义'
	String get eqCenterBandsCaption => '10 段 · 自定义';

	/// zh-CN: '音效预设选择'
	String get eqCenterPickTitle => '音效预设选择';

	/// zh-CN: '更多预设'
	String get eqMorePresets => '更多预设';

	/// zh-CN: '使用'
	String get eqUse => '使用';

	/// zh-CN: '当前使用'
	String get eqInUse => '当前使用';

	/// zh-CN: '官方预设'
	String get eqOfficialPresets => '官方预设';

	/// zh-CN: '我的预设'
	String get eqMyPresets => '我的预设';

	/// zh-CN: '保存当前为预设'
	String get eqSavePreset => '保存当前为预设';

	/// zh-CN: '预设名称'
	String get eqPresetNameLabel => '预设名称';

	/// zh-CN: '给当前正在使用的曲线起个名字'
	String get eqPresetNameHint => '给当前正在使用的曲线起个名字';

	/// zh-CN: '还没有自定义预设'
	String get eqMyPresetsEmpty => '还没有自定义预设';

	/// zh-CN: '流行 / 爵士乐'
	String get eqTagPop => '流行 / 爵士乐';

	/// zh-CN: '摇滚 / 硬摇滚'
	String get eqTagRock => '摇滚 / 硬摇滚';

	/// zh-CN: '古典 / 轻音乐'
	String get eqTagClassical => '古典 / 轻音乐';

	/// zh-CN: '爵士 / 蓝调'
	String get eqTagJazz => '爵士 / 蓝调';

	/// zh-CN: '电子 / 舞曲'
	String get eqTagElectronic => '电子 / 舞曲';

	/// zh-CN: '重低音 / 书房'
	String get eqTagBass => '重低音 / 书房';

	/// zh-CN: '直播 / 访谈'
	String get eqTagVocal => '直播 / 访谈';

	/// zh-CN: '现场 / 演出'
	String get eqTagLive => '现场 / 演出';

	/// zh-CN: '原始响应'
	String get eqTagFlat => '原始响应';

	/// zh-CN: '引擎拒绝了当前音效链——声音未经过处理。请先关闭效果再尝试较小的组合。'
	String get eqApplyFailed => '引擎拒绝了当前音效链——声音未经过处理。请先关闭效果再尝试较小的组合。';

	/// zh-CN: '增强音效'
	String get eqFxSection => '增强音效';

	/// zh-CN: '注意：'
	String get eqFxCostPrefix => '注意：';

	/// zh-CN: '增加延迟'
	String get eqFxCostLatency => '增加延迟';

	/// zh-CN: '仅立体声输出有效'
	String get eqFxCostStereo => '仅立体声输出有效';

	/// zh-CN: '音量均衡'
	String get eqFxLoudness => '音量均衡';

	/// zh-CN: 'loudnorm 让不同曲目与来源的响度保持一致。'
	String get eqFxLoudnessDesc => 'loudnorm 让不同曲目与来源的响度保持一致。';

	/// zh-CN: '低音增强'
	String get eqFxBass => '低音增强';

	/// zh-CN: 'bass 低架滤波，105 Hz 以下最多 +8 dB。'
	String get eqFxBassDesc => 'bass 低架滤波，105 Hz 以下最多 +8 dB。';

	/// zh-CN: '人声增强'
	String get eqFxVocal => '人声增强';

	/// zh-CN: '3 kHz 人声凸起，同时收 300 Hz 浑浊段。'
	String get eqFxVocalDesc => '3 kHz 人声凸起，同时收 300 Hz 浑浊段。';

	/// zh-CN: '立体声拓宽'
	String get eqFxWidth => '立体声拓宽';

	/// zh-CN: 'stereotools 抬高侧声道电平，中央声像不动。'
	String get eqFxWidthDesc => 'stereotools 抬高侧声道电平，中央声像不动。';

	/// zh-CN: '环境声场'
	String get eqFxSurround => '环境声场';

	/// zh-CN: 'haas 交叉延迟伪环绕。'
	String get eqFxSurroundDesc => 'haas 交叉延迟伪环绕。';

	/// zh-CN: '动态压缩与限幅'
	String get eqFxDynamics => '动态压缩与限幅';

	/// zh-CN: 'acompressor 平滑峰值，alimiter 守住输出上限。'
	String get eqFxDynamicsDesc => 'acompressor 平滑峰值，alimiter 守住输出上限。';

	/// zh-CN: '混响'
	String get eqFxReverb => '混响';

	/// zh-CN: 'aecho 回声叠加，铺出房间混响尾音。'
	String get eqFxReverbDesc => 'aecho 回声叠加，铺出房间混响尾音。';

	/// zh-CN: '3D 环绕'
	String get eqFxPanner => '3D 环绕';

	/// zh-CN: 'apulsator 声像绕场旋转，模拟现场包围感。'
	String get eqFxPannerDesc => 'apulsator 声像绕场旋转，模拟现场包围感。';

	/// zh-CN: '环绕速度'
	String get eqFxPannerSpeed => '环绕速度';

	/// zh-CN: '升降调'
	String get eqFxPitch => '升降调';

	/// zh-CN: 'asetrate 升降音高，atempo 补回节奏。'
	String get eqFxPitchDesc => 'asetrate 升降音高，atempo 补回节奏。';

	/// zh-CN: '响度电平表'
	String get eqMeterTitle => '响度电平表';

	/// zh-CN: '响度探针'
	String get eqAnalysis => '响度探针';

	/// zh-CN: '响度表（M=400ms 瞬时，S=3s 短期），不是 FFT 频谱——mpv 不提供原始频谱。'
	String get eqMeterNote => '响度表（M=400ms 瞬时，S=3s 短期），不是 FFT 频谱——mpv 不提供原始频谱。';

	/// zh-CN: '瞬时响度'
	String get eqMeterMomentary => '瞬时响度';

	/// zh-CN: '短期响度'
	String get eqMeterShortTerm => '短期响度';

	/// zh-CN: '参数均衡器'
	String get eqNodesTitle => '参数均衡器';

	/// zh-CN: '添加节点'
	String get eqNodesAdd => '添加节点';

	/// zh-CN: '频率'
	String get eqNodeFrequency => '频率';

	/// zh-CN: 'Q 值'
	String get eqNodeQ => 'Q 值';

	/// zh-CN: '启用节点'
	String get eqNodeEnabled => '启用节点';

	/// zh-CN: '增益'
	String get eqNodeGain => '增益';

	/// zh-CN: 'A/B 对比'
	String get eqCompareTitle => 'A/B 对比';

	/// zh-CN: '按住试听原始声音'
	String get eqCompare => '按住试听原始声音';

	/// zh-CN: '正在播放原始声音——松开恢复'
	String get eqCompareHeld => '正在播放原始声音——松开恢复';

	/// zh-CN: '移除该均衡节点'
	String get eqRemoveNode => '移除该均衡节点';

	/// zh-CN: '移除后该节点无法找回，需要重新调出。'
	String get eqRemoveNodeConfirm => '移除后该节点无法找回，需要重新调出。';

	/// zh-CN: '移除该预设'
	String get eqRemovePreset => '移除该预设';

	/// zh-CN: '「{name}」将从我的预设中移除，此操作无法撤销。'
	String eqRemovePresetConfirm({required Object name}) => '「${name}」将从我的预设中移除，此操作无法撤销。';

	/// zh-CN: '所有频段与预放增益将归零，未保存为预设的手调曲线会丢失。'
	String get eqResetConfirm => '所有频段与预放增益将归零，未保存为预设的手调曲线会丢失。';

	/// zh-CN: '歌单范围'
	String get songlistTabGroup => '歌单范围';

	/// zh-CN: '我的歌单'
	String get songlistTabMine => '我的歌单';

	/// zh-CN: '在线歌单'
	String get songlistTabOnline => '在线歌单';

	/// zh-CN: '歌单'
	String get kindPlaylist => '歌单';

	/// zh-CN: '榜单'
	String get kindChart => '榜单';

	/// zh-CN: '当前音乐源不支持在线歌单'
	String get onlineUnsupported => '当前音乐源不支持在线歌单';

	/// zh-CN: '该分类下暂无歌单'
	String get onlineEmpty => '该分类下暂无歌单';

	/// zh-CN: '这个音源没有提供可浏览的标签'
	String get onlineNoTags => '这个音源没有提供可浏览的标签';

	/// zh-CN: '歌单加载失败'
	String get onlineLoadFailed => '歌单加载失败';

	/// zh-CN: '收藏歌单'
	String get onlineCollect => '收藏歌单';

	/// zh-CN: '已导入 {count} 首到「{name}」'
	String onlineImported({required Object count, required Object name}) => '已导入 ${count} 首到「${name}」';

	/// zh-CN: '同步服务端'
	String get syncHost => '同步服务端';

	/// zh-CN: 'lx-music 同步服务地址，例如 http://192.168.1.10:23332'
	String get syncHostHint => 'lx-music 同步服务地址，例如 http://192.168.1.10:23332';

	/// zh-CN: '修改'
	String get syncEdit => '修改';

	/// zh-CN: '历史地址'
	String get syncHistory => '历史地址';

	/// zh-CN: '连接历史'
	String get syncHistoryTitle => '连接历史';

	/// zh-CN: '这里啥也没有😮'
	String get syncHistoryEmpty => '这里啥也没有😮';

	/// zh-CN: '连接过的服务器地址，点击选用。'
	String get syncHistoryDesc => '连接过的服务器地址，点击选用。';

	/// zh-CN: '选择'
	String get syncChoose => '选择';

	/// zh-CN: '连接码'
	String get syncAuthCode => '连接码';

	/// zh-CN: '服务端显示的连接码'
	String get syncAuthCodeHint => '服务端显示的连接码';

	/// zh-CN: '同步模式'
	String get syncMode => '同步模式';

	/// zh-CN: '连接'
	String get syncConnect => '连接';

	/// zh-CN: '断开'
	String get syncDisconnect => '断开';

	/// zh-CN: '移除该设备'
	String get syncRemoveDevice => '移除该设备';

	/// zh-CN: '移除后，该设备再次连接时需要重新输入连接码。'
	String get syncRemoveDeviceDesc => '移除后，该设备再次连接时需要重新输入连接码。';

	/// zh-CN: '移除该历史地址'
	String get syncRemoveHost => '移除该历史地址';

	/// zh-CN: '已连接'
	String get syncStatusConnected => '已连接';

	/// zh-CN: '连接中'
	String get syncStatusConnecting => '连接中';

	/// zh-CN: '连接失败'
	String get syncStatusFailed => '连接失败';

	/// zh-CN: '未连接'
	String get syncStatusIdle => '未连接';

	/// zh-CN: '连接后拉取服务端歌单并推送本地改动。'
	String get syncStatusHint => '连接后拉取服务端歌单并推送本地改动。';

	/// zh-CN: '已获得服务器授权（{name}）'
	String syncAuthorized({required Object name}) => '已获得服务器授权（${name}）';

	/// zh-CN: '不是 lx-music 同步服务'
	String get syncErrorNotSyncService => '不是 lx-music 同步服务';

	/// zh-CN: '未连接到同步服务'
	String get syncErrorNotConnected => '未连接到同步服务';

	/// zh-CN: '端口被占用或不可用'
	String get syncErrorPortBusy => '端口被占用或不可用';

	/// zh-CN: '认证失败'
	String get syncErrorAuth => '认证失败';

	/// zh-CN: '同步服务连接失败'
	String get syncErrorConnect => '同步服务连接失败';

	/// zh-CN: '同步连接已关闭'
	String get syncErrorClosed => '同步连接已关闭';

	/// zh-CN: '同步连接已断开'
	String get syncErrorDisconnected => '同步连接已断开';

	/// zh-CN: '同步调用超时：{name}'
	String syncErrorCallTimeout({required Object name}) => '同步调用超时：${name}';

	/// zh-CN: '已清除服务器授权'
	String get syncForgetCleared => '已清除服务器授权';

	/// zh-CN: '服务器地址不合法'
	String get syncInvalidAddress => '服务器地址不合法';

	/// zh-CN: '清除授权'
	String get syncForgetKey => '清除授权';

	/// zh-CN: '删除已保存的密钥，下次连接用连接码重新授权。'
	String get syncForgetKeyDesc => '删除已保存的密钥，下次连接用连接码重新授权。';

	/// zh-CN: '与 lx-music 桌面端同步：试听、收藏与自建歌单，服务端按所选模式合并。'
	String get syncNote => '与 lx-music 桌面端同步：试听、收藏与自建歌单，服务端按所选模式合并。';

	/// zh-CN: '服务端模式'
	String get syncServer => '服务端模式';

	/// zh-CN: '启用同步服务'
	String get syncServerEnable => '启用同步服务';

	/// zh-CN: '由于数据是明文传输，请在受信任的网络下使用'
	String get syncServerTip => '由于数据是明文传输，请在受信任的网络下使用';

	/// zh-CN: '同步端口设置'
	String get syncServerPort => '同步端口设置';

	/// zh-CN: '请输入同步服务端口号'
	String get syncServerPortHint => '请输入同步服务端口号';

	/// zh-CN: '允许来自局域网的访问'
	String get syncServerLan => '允许来自局域网的访问';

	/// zh-CN: '连接码'
	String get syncServerAuthCode => '连接码';

	/// zh-CN: '客户端首次连接时需要输入此连接码'
	String get syncServerAuthCodeHint => '客户端首次连接时需要输入此连接码';

	/// zh-CN: '刷新连接码'
	String get syncServerRefreshCode => '刷新连接码';

	/// zh-CN: '服务地址'
	String get syncServerAddress => '服务地址';

	/// zh-CN: '复制'
	String get syncServerCopy => '复制';

	/// zh-CN: '端口被占用或不可用'
	String get syncServerErrorPort => '端口被占用或不可用';

	/// zh-CN: '已认证设备'
	String get syncServerDevices => '已认证设备';

	/// zh-CN: '这里啥也没有 ┗( ▔, ▔ )┛'
	String get syncServerDevicesEmpty => '这里啥也没有 ┗( ▔, ▔ )┛';

	/// zh-CN: '查看'
	String get syncServerDevicesView => '查看';

	/// zh-CN: '💡 设备被移除后，再连接时需要重新输入连接码'
	String get syncServerDevicesTip => '💡 设备被移除后，再连接时需要重新输入连接码';

	/// zh-CN: '最后连接时间：'
	String get syncServerLastConnect => '最后连接时间：';

	/// zh-CN: '移动端'
	String get syncServerMobile => '移动端';

	/// zh-CN: '桌面端'
	String get syncServerDesktop => '桌面端';

	/// zh-CN: '缓存清理'
	String get cacheClean => '缓存清理';

	/// zh-CN: '清理'
	String get cacheCleanButton => '清理';

	/// zh-CN: '换源歌曲信息数量：'
	String get cacheSwapsLabel => '换源歌曲信息数量：';

	/// zh-CN: '清理换源歌曲缓存'
	String get cacheSwapsClear => '清理换源歌曲缓存';

	/// zh-CN: '这将清除全部换源记录，歌曲回到各平台的默认结果，是否确认清理？'
	String get cacheSwapsConfirm => '这将清除全部换源记录，歌曲回到各平台的默认结果，是否确认清理？';

	/// zh-CN: '歌词数量：'
	String get cacheLyricLabel => '歌词数量：';

	/// zh-CN: '清理歌词缓存'
	String get cacheLyricClear => '清理歌词缓存';

	/// zh-CN: '关联歌词数量：'
	String get cacheOverrideLabel => '关联歌词数量：';

	/// zh-CN: '清理关联歌词'
	String get cacheOverrideClear => '清理关联歌词';

	/// zh-CN: '这将清理所有歌曲已关联的歌词，是否确认清理？'
	String get cacheOverrideConfirm => '这将清理所有歌曲已关联的歌词，是否确认清理？';

	/// zh-CN: '已清理'
	String get cacheCleared => '已清理';

	/// zh-CN: '清除未能保存，请重试。'
	String get libraryClearFailed => '清除未能保存，请重试。';

	/// zh-CN: '删除未能保存，请重试。'
	String get libraryWriteFailed => '删除未能保存，请重试。';

	/// zh-CN: '更改未能保存，请重试。'
	String get libraryToggleFailed => '更改未能保存，请重试。';

	/// zh-CN: '歌单未能保存，请重试。'
	String get playlistWriteFailed => '歌单未能保存，请重试。';

	/// zh-CN: '将移除所有已结束任务（含失败与已取消）的记录，已下载的文件不受影响。'
	String get downloadClearEndedBody => '将移除所有已结束任务（含失败与已取消）的记录，已下载的文件不受影响。';

	/// zh-CN: '开放 API'
	String get openApi => '开放 API';

	/// zh-CN: '启用开放 API 服务'
	String get openApiEnable => '启用开放 API 服务';

	/// zh-CN: '服务端口'
	String get openApiPort => '服务端口';

	/// zh-CN: '请输入开放 API 服务端口'
	String get openApiPortHint => '请输入开放 API 服务端口';

	/// zh-CN: '端口需在 1 – 65535 之间'
	String get portInvalid => '端口需在 1 – 65535 之间';

	/// zh-CN: '允许来自局域网的访问'
	String get openApiLan => '允许来自局域网的访问';

	/// zh-CN: '服务地址'
	String get openApiAddress => '服务地址';

	/// zh-CN: '复制'
	String get openApiCopy => '复制';

	/// zh-CN: '服务启动失败'
	String get openApiStartFailed => '服务启动失败';

	/// zh-CN: '端口可能被占用，换个端口或点击重试。'
	String get openApiStartFailedDesc => '端口可能被占用，换个端口或点击重试。';

	/// zh-CN: '合并（本地优先）'
	String get syncModeMergeLocalRemote => '合并（本地优先）';

	/// zh-CN: '合并（远端优先）'
	String get syncModeMergeRemoteLocal => '合并（远端优先）';

	/// zh-CN: '以本地覆盖远端'
	String get syncModeOverwriteLocalRemote => '以本地覆盖远端';

	/// zh-CN: '以远端覆盖本地'
	String get syncModeOverwriteRemoteLocal => '以远端覆盖本地';

	/// zh-CN: '仅保留本地'
	String get syncModeOverwriteLocalRemoteFull => '仅保留本地';

	/// zh-CN: '仅保留远端'
	String get syncModeOverwriteRemoteLocalFull => '仅保留远端';

	/// zh-CN: '内置音源库'
	String get catalogSection => '内置音源库';

	/// zh-CN: '导入'
	String get catalogImport => '导入';

	/// zh-CN: '已导入'
	String get catalogImported => '已导入';

	/// zh-CN: '音源脚本下载失败：raw 源与镜像都不可达'
	String get catalogFetchFailed => '音源脚本下载失败：raw 源与镜像都不可达';

	/// zh-CN: '重复歌曲'
	String get duplicateTracks => '重复歌曲';

	/// zh-CN: '发现 {count} 首重复歌曲'
	String duplicatesFound({required Object count}) => '发现 ${count} 首重复歌曲';

	/// zh-CN: '没有发现重复的歌曲'
	String get duplicatesNone => '没有发现重复的歌曲';

	/// zh-CN: '移除重复（保留第一首）'
	String get duplicatesRemoveAll => '移除重复（保留第一首）';

	/// zh-CN: '搜索列表内歌曲'
	String get listSearch => '搜索列表内歌曲';

	/// zh-CN: '没有找到匹配的歌曲'
	String get listSearchEmpty => '没有找到匹配的歌曲';

	/// zh-CN: '歌曲换源'
	String get toggleSource => '歌曲换源';

	/// zh-CN: '已换源，之后都用新源播放这首歌'
	String get toggleSourceDone => '已换源，之后都用新源播放这首歌';

	/// zh-CN: '没有找到候选歌曲'
	String get toggleSourceEmpty => '没有找到候选歌曲';

	/// zh-CN: '候选搜索失败'
	String get toggleSourceFailed => '候选搜索失败';

	/// zh-CN: '编辑标签'
	String get editTags => '编辑标签';

	/// zh-CN: '编辑歌曲标签'
	String get tagEditTitle => '编辑歌曲标签';

	/// zh-CN: '文件名'
	String get tagEditFileName => '文件名';

	/// zh-CN: '歌曲名'
	String get tagEditName => '歌曲名';

	/// zh-CN: '艺术家'
	String get tagEditSinger => '艺术家';

	/// zh-CN: '专辑名'
	String get tagEditAlbum => '专辑名';

	/// zh-CN: 'LRC 歌词'
	String get tagEditLyric => 'LRC 歌词';

	/// zh-CN: '歌曲专辑封面'
	String get tagEditPic => '歌曲专辑封面';

	/// zh-CN: '从文件名解析歌曲名、艺术家'
	String get tagEditParseName => '从文件名解析歌曲名、艺术家';

	/// zh-CN: '歌曲名 - 艺术家'
	String get tagParseNameSinger => '歌曲名 - 艺术家';

	/// zh-CN: '艺术家 - 歌曲名'
	String get tagParseSingerName => '艺术家 - 歌曲名';

	/// zh-CN: '选择图片'
	String get tagEditSelectPic => '选择图片';

	/// zh-CN: '图片读取失败'
	String get tagEditSelectPicFailed => '图片读取失败';

	/// zh-CN: '移除图片'
	String get tagEditRemovePic => '移除图片';

	/// zh-CN: '撤销替换'
	String get tagEditUndoPic => '撤销替换';

	/// zh-CN: '清空'
	String get tagEditClearLyric => '清空';

	/// zh-CN: '在线匹配'
	String get tagEditMatchOnline => '在线匹配';

	/// zh-CN: '歌词匹配成功'
	String get tagEditMatchLyricDone => '歌词匹配成功';

	/// zh-CN: '封面匹配成功'
	String get tagEditMatchPicDone => '封面匹配成功';

	/// zh-CN: '在线歌词匹配失败'
	String get tagEditMatchLyricFailed => '在线歌词匹配失败';

	/// zh-CN: '在线匹配封面失败'
	String get tagEditMatchPicFailed => '在线匹配封面失败';

	/// zh-CN: '保存'
	String get tagEditConfirm => '保存';

	/// zh-CN: '保存成功'
	String get tagEditSaved => '保存成功';

	/// zh-CN: '保存失败：{error}'
	String tagEditFailed({required Object error}) => '保存失败：${error}';

	/// zh-CN: '该格式暂不支持写入标签'
	String get tagEditUnsupportedFormat => '该格式暂不支持写入标签';

	/// zh-CN: '读取文件标签失败'
	String get tagEditReadFailed => '读取文件标签失败';

	/// zh-CN: '客户端模式'
	String get syncClient => '客户端模式';

	/// zh-CN: '按键分配'
	String get hkAssignments => '按键分配';

	/// zh-CN: '已导入的源'
	String get sourcesImported => '已导入的源';

	/// zh-CN: '热门歌曲'
	String get hotSongs => '热门歌曲';

	/// zh-CN: '歌曲 · {count: int}'
	String songsSection({required int count}) => '歌曲 · ${count}';

	/// zh-CN: '约 {count: int} 分钟'
	String albumTotalDuration({required int count}) => '约 ${count} 分钟';

	/// zh-CN: '音乐音频缓存'
	String get audioCacheTitle => '音乐音频缓存';

	/// zh-CN: '听过的歌留在本地，源链接过期也能继续播'
	String get audioCacheDesc => '听过的歌留在本地，源链接过期也能继续播';

	/// zh-CN: '关闭'
	String get audioCacheOff => '关闭';

	/// zh-CN: '清空音频缓存'
	String get audioCacheClear => '清空音频缓存';

	/// zh-CN: '{count} MB'
	String audioCacheMb({required Object count}) => '${count} MB';

	/// zh-CN: '清空'
	String get audioCacheClearAction => '清空';

	/// zh-CN: '清空收藏'
	String get favouritesClear => '清空收藏';

	/// zh-CN: '把整个收藏歌单清空？此操作不可撤销。'
	String get favouritesClearDesc => '把整个收藏歌单清空？此操作不可撤销。';

	/// zh-CN: '歌单已达上限'
	String get playlistLimitReached => '歌单已达上限';

	/// zh-CN: '清空「{name: String}」？'
	String playlistClearTitle({required String name}) => '清空「${name}」？';

	/// zh-CN: '将移除歌单里的全部歌曲，歌曲文件本身不受影响。'
	String get playlistClearDesc => '将移除歌单里的全部歌曲，歌曲文件本身不受影响。';

	/// zh-CN: '已清空「{name: String}」'
	String playlistClearDone({required String name}) => '已清空「${name}」';

	/// zh-CN: '没有可清除的缓存'
	String get audioCacheNothingToClear => '没有可清除的缓存';

	/// zh-CN: '已清除 {size: String} 的缓存'
	String audioCacheFreed({required String size}) => '已清除 ${size} 的缓存';

	/// zh-CN: '同时进行的下载任务数量（1–5），修改后立即生效。'
	String get downloadMaxConcurrentDesc => '同时进行的下载任务数量（1–5），修改后立即生效。';

	/// zh-CN: '速度 {value:int}'
	String eqFxPannerSpeedValue({required int value}) => '速度 ${value}';

	/// zh-CN: '音效快控'
	String get eqQuickTitle => '音效快控';

	/// zh-CN: '定位当前播放'
	String get queueLocate => '定位当前播放';

	/// zh-CN: '播放中的歌曲被筛选隐藏了'
	String get queueLocateHidden => '播放中的歌曲被筛选隐藏了';

	/// zh-CN: '播放中的歌曲不在已加载的队列画面里'
	String get queueLocateOffscreen => '播放中的歌曲不在已加载的队列画面里';

	/// zh-CN: '存为歌单'
	String get queueSaveAsPlaylist => '存为歌单';

	/// zh-CN: '把当前队列的 {count: int} 首歌保存为一个新的本地歌单。'
	String queueSaveAsPlaylistDesc({required int count}) => '把当前队列的 ${count} 首歌保存为一个新的本地歌单。';

	/// zh-CN: '已保存「{name}」（{count: int} 首）'
	String queueSavedAsPlaylist({required Object name, required int count}) => '已保存「${name}」（${count} 首）';

	/// zh-CN: '歌单保存失败，请重试。'
	String get queueSaveFailed => '歌单保存失败，请重试。';

	/// zh-CN: '歌单创建失败（数量已达上限或名称无效）'
	String get playlistCreateFailed => '歌单创建失败（数量已达上限或名称无效）';

	/// zh-CN: '批量清理'
	String get queueCleanup => '批量清理';

	/// zh-CN: '清除已播放（{count: int}）'
	String queueClearPlayed({required int count}) => '清除已播放（${count}）';

	/// zh-CN: '清除失效歌曲（{count: int}）'
	String queueClearUnavailable({required int count}) => '清除失效歌曲（${count}）';

	/// zh-CN: '筛选队列'
	String get queueFilter => '筛选队列';

	/// zh-CN: '按歌名、歌手或专辑筛选队列'
	String get queueFilterHint => '按歌名、歌手或专辑筛选队列';

	/// zh-CN: '没有匹配的歌曲'
	String get queueFilterEmpty => '没有匹配的歌曲';

	/// zh-CN: '换个关键词，或清空筛选框查看全部队列。'
	String get queueFilterEmptyDesc => '换个关键词，或清空筛选框查看全部队列。';

	/// zh-CN: '筛出 {shown: int}/{total: int}'
	String queueFilteredOf({required int shown, required int total}) => '筛出 ${shown}/${total}';

	/// zh-CN: '清空最近播放？'
	String get clearRecentConfirmTitle => '清空最近播放？';

	/// zh-CN: '全部播放记录将被移除，此操作无法撤销。'
	String get clearRecentConfirmBody => '全部播放记录将被移除，此操作无法撤销。';

	/// zh-CN: '同名歌单已存在'
	String get playlistExists => '同名歌单已存在';

	/// zh-CN: '当前的音源没有歌单搜索，换一个音源试试。'
	String get songlistSearchUnsupportedDesc => '当前的音源没有歌单搜索，换一个音源试试。';

	/// zh-CN: '换一个分类，或稍后再来看看。'
	String get onlineEmptyDesc => '换一个分类，或稍后再来看看。';

	/// zh-CN: '换个词，或清空搜索框回到整份歌单。'
	String get listSearchEmptyDesc => '换个词，或清空搜索框回到整份歌单。';

	/// zh-CN: '未知艺人'
	String get songArtistUnknown => '未知艺人';

	/// zh-CN: '歌曲'
	String get localTabSongs => '歌曲';

	/// zh-CN: '专辑'
	String get localTabAlbums => '专辑';

	/// zh-CN: '艺人'
	String get localTabArtists => '艺人';

	/// zh-CN: '流派'
	String get localTabGenres => '流派';

	/// zh-CN: '文件夹'
	String get localTabFolders => '文件夹';

	/// zh-CN: '还没有可归组的专辑'
	String get catalogAlbumsEmptyTitle => '还没有可归组的专辑';

	/// zh-CN: '文件写上专辑标签后，会按专辑归到这里。'
	String get catalogAlbumsEmptyDescription => '文件写上专辑标签后，会按专辑归到这里。';

	/// zh-CN: '还没有可归组的艺人'
	String get catalogArtistsEmptyTitle => '还没有可归组的艺人';

	/// zh-CN: '文件写上艺人标签后，会按艺人归到这里。'
	String get catalogArtistsEmptyDescription => '文件写上艺人标签后，会按艺人归到这里。';

	/// zh-CN: '还没有可归组的流派'
	String get catalogGenresEmptyTitle => '还没有可归组的流派';

	/// zh-CN: '文件写上流派标签后，会按流派归到这里。'
	String get catalogGenresEmptyDescription => '文件写上流派标签后，会按流派归到这里。';

	/// zh-CN: '这个合集不在曲库里了'
	String get collectionMissing => '这个合集不在曲库里了';

	/// zh-CN: '文件被移走或收藏被清空后，对应的分组会随之消失。'
	String get collectionMissingDescription => '文件被移走或收藏被清空后，对应的分组会随之消失。';

	/// zh-CN: '流派'
	String get genrePageTitle => '流派';

	/// zh-CN: '文件夹'
	String get folderPageTitle => '文件夹';

	/// zh-CN: '显示全部 {count} 首'
	String artistHotMore({required Object count}) => '显示全部 ${count} 首';

	/// zh-CN: '只看热门'
	String get artistHotLess => '只看热门';

	/// zh-CN: '智能歌单'
	String get smartPageTitle => '智能歌单';

	/// zh-CN: '智能歌单'
	String get smartCreate => '智能歌单';

	/// zh-CN: '编辑规则'
	String get smartEdit => '编辑规则';

	/// zh-CN: '删除智能歌单'
	String get smartDelete => '删除智能歌单';

	/// zh-CN: '「{name}」只是一组规则，删除不影响任何歌曲文件。'
	String smartDeleteDescription({required Object name}) => '「${name}」只是一组规则，删除不影响任何歌曲文件。';

	/// zh-CN: '智能歌单已删除'
	String get smartDeleteDone => '智能歌单已删除';

	/// zh-CN: '这条智能歌单已被删除'
	String get smartMissing => '这条智能歌单已被删除';

	/// zh-CN: '智能'
	String get smartBadge => '智能';

	/// zh-CN: '歌单的名字'
	String get smartNameHint => '歌单的名字';

	/// zh-CN: '先给歌单起个名字'
	String get smartNameRequired => '先给歌单起个名字';

	/// zh-CN: '至少要有一条完整的规则'
	String get smartRulesRequired => '至少要有一条完整的规则';

	/// zh-CN: '没有保存成功，再试一次'
	String get smartWriteFailed => '没有保存成功，再试一次';

	/// zh-CN: '满足全部'
	String get smartMatchAll => '满足全部';

	/// zh-CN: '满足任一'
	String get smartMatchAny => '满足任一';

	/// zh-CN: '添加规则'
	String get smartAddRule => '添加规则';

	/// zh-CN: '删除这条规则'
	String get smartRemoveRule => '删除这条规则';

	/// zh-CN: '规则类型'
	String get smartKindLabel => '规则类型';

	/// zh-CN: '包含文字'
	String get smartRuleText => '包含文字';

	/// zh-CN: '已收藏'
	String get smartRuleLiked => '已收藏';

	/// zh-CN: '时长范围'
	String get smartRuleDuration => '时长范围';

	/// zh-CN: '来自音源'
	String get smartRuleSource => '来自音源';

	/// zh-CN: '匹配字段'
	String get smartFieldLabel => '匹配字段';

	/// zh-CN: '歌名'
	String get smartFieldTitle => '歌名';

	/// zh-CN: '艺人'
	String get smartFieldArtist => '艺人';

	/// zh-CN: '专辑'
	String get smartFieldAlbum => '专辑';

	/// zh-CN: '流派'
	String get smartFieldGenre => '流派';

	/// zh-CN: '要包含的文字'
	String get smartTextHint => '要包含的文字';

	/// zh-CN: '不限'
	String get smartDurationAny => '不限';

	/// zh-CN: '最短'
	String get smartDurationMin => '最短';

	/// zh-CN: '最长'
	String get smartDurationMax => '最长';

	/// zh-CN: '{count} 分钟'
	String smartMinutes({required Object count}) => '${count} 分钟';

	/// zh-CN: '{match} · {count} 条规则'
	String smartSummary({required Object match, required Object count}) => '${match} · ${count} 条规则';

	/// zh-CN: '{count} 条规则'
	String smartRulesCount({required Object count}) => '${count} 条规则';

	/// zh-CN: '继续播放'
	String get discoverResume => '继续播放';

	/// zh-CN: '回到上次中断的那首歌'
	String get discoverResumeHint => '回到上次中断的那首歌';

	/// zh-CN: '每日推荐'
	String get discoverDaily => '每日推荐';

	/// zh-CN: '由你的收藏与最近常听生成，每天一换'
	String get discoverDailySubtitle => '由你的收藏与最近常听生成，每天一换';

	/// zh-CN: '收藏或试听几首歌，推荐会越来越懂你。'
	String get discoverDailyEmpty => '收藏或试听几首歌，推荐会越来越懂你。';

	/// zh-CN: '新歌速递'
	String get discoverNew => '新歌速递';

	/// zh-CN: '当前音源的新歌榜单，跟上最新发行'
	String get discoverNewSubtitle => '当前音源的新歌榜单，跟上最新发行';

	/// zh-CN: '为你推荐艺人'
	String get discoverArtists => '为你推荐艺人';

	/// zh-CN: '你常听艺人的相似之声'
	String get discoverArtistsSubtitle => '你常听艺人的相似之声';

	/// zh-CN: '所选歌曲将从「{name}」移除。'
	String selectionMineRemoveDesc({required Object name}) => '所选歌曲将从「${name}」移除。';

	/// zh-CN: '已收藏 {count} 首'
	String selectionFavourited({required Object count}) => '已收藏 ${count} 首';

	/// zh-CN: '所选歌曲都已在收藏中'
	String get selectionFavouritedNone => '所选歌曲都已在收藏中';

	/// zh-CN: '全部导出'
	String get exportAllMenu => '全部导出';

	/// zh-CN: '导出歌单为文本'
	String get exportTextAll => '导出歌单为文本';

	/// zh-CN: '导出歌单为 CSV'
	String get exportCsvAll => '导出歌单为 CSV';

	/// zh-CN: '逐歌单导出文本'
	String get exportTextEach => '逐歌单导出文本';

	/// zh-CN: '逐歌单导出 CSV'
	String get exportCsvEach => '逐歌单导出 CSV';

	/// zh-CN: '歌名,歌手,专辑'
	String get exportCsvHeader => '歌名,歌手,专辑';

	/// zh-CN: '每个歌单已各存为一个文件'
	String get playlistExportEachDone => '每个歌单已各存为一个文件';

	/// zh-CN: '相关度'
	String get sortRelevance => '相关度';

	/// zh-CN: '上一级'
	String get folderUp => '上一级';

	/// zh-CN: '{tracks} 首 · {folders} 个文件夹'
	String folderCounts({required Object tracks, required Object folders}) => '${tracks} 首 · ${folders} 个文件夹';

	/// zh-CN: '全部专辑'
	String get allAlbums => '全部专辑';

	/// zh-CN: '未知年份'
	String get yearUnknown => '未知年份';

	/// zh-CN: '专辑加载失败'
	String get albumsLoadFailed => '专辑加载失败';

	/// zh-CN: '已加入下载队列 {count} 首'
	String downloadQueuedBatch({required Object count}) => '已加入下载队列 ${count} 首';

	/// zh-CN: '没有新增下载任务'
	String get downloadNoneQueued => '没有新增下载任务';

	/// zh-CN: '内置平台'
	String get sourcesBuiltin => '内置平台';

	/// zh-CN: '开关平台、拖动调整尝试顺序；停用的平台退出搜索、发现与换源，但不停止歌词补配。'
	String get sourcesBuiltinDesc => '开关平台、拖动调整尝试顺序；停用的平台退出搜索、发现与换源，但不停止歌词补配。';

	/// zh-CN: '测试此源'
	String get sourceProbeRun => '测试此源';

	/// zh-CN: '测试中…'
	String get sourceProbeTesting => '测试中…';

	/// zh-CN: '正常 · {latency}ms'
	String sourceProbeOk({required Object latency}) => '正常 · ${latency}ms';

	/// zh-CN: '失败 · {error}'
	String sourceProbeFailed({required Object error}) => '失败 · ${error}';

	/// zh-CN: '至少保留一个平台'
	String get sourceLastEnabled => '至少保留一个平台';

	/// zh-CN: '新碟速递'
	String get discoverNewAlbums => '新碟速递';

	/// zh-CN: '平台最新发行的专辑'
	String get discoverNewAlbumsSubtitle => '平台最新发行的专辑';

	/// zh-CN: '默认顺序'
	String get sortByDefault => '默认顺序';

	/// zh-CN: '按添加时间'
	String get sortByAdded => '按添加时间';

	/// zh-CN: '筛选本地歌曲…'
	String get localFilterHint => '筛选本地歌曲…';

	/// zh-CN: '搜索'
	String get searchSection => '搜索';

	/// zh-CN: '搜索历史上限'
	String get searchHistoryLimit => '搜索历史上限';

	/// zh-CN: '保留最近搜索的条数；关闭后不再记录新的搜索'
	String get searchHistoryLimitDesc => '保留最近搜索的条数；关闭后不再记录新的搜索';

	/// zh-CN: '关闭'
	String get searchHistoryOff => '关闭';

	/// zh-CN: '每页结果数'
	String get searchPageSize => '每页结果数';

	/// zh-CN: '搜索结果列表每页显示的行数'
	String get searchPageSizeDesc => '搜索结果列表每页显示的行数';

	/// zh-CN: '早上好'
	String get greetingMorning => '早上好';

	/// zh-CN: '下午好'
	String get greetingAfternoon => '下午好';

	/// zh-CN: '晚上好'
	String get greetingEvening => '晚上好';

	/// zh-CN: '夜深了'
	String get greetingNight => '夜深了';

	/// zh-CN: '今日为你推荐'
	String get discoverToday => '今日为你推荐';

	/// zh-CN: '本地音乐'
	String get localSourceName => '本地音乐';

	/// zh-CN: '切换到 {name}'
	String switchToSource({required Object name}) => '切换到 ${name}';

	/// zh-CN: '当前音源不支持此功能，可切换到以下音源继续使用：'
	String get capabilitySwitchHint => '当前音源不支持此功能，可切换到以下音源继续使用：';

	/// zh-CN: '当前音源不支持专辑搜索'
	String get albumSearchUnsupportedTitle => '当前音源不支持专辑搜索';

	/// zh-CN: '当前音源不支持艺人搜索'
	String get artistSearchUnsupportedTitle => '当前音源不支持艺人搜索';

	/// zh-CN: '搜索作品'
	String get artistWorksSearch => '搜索作品';

	/// zh-CN: '{source} 的歌手以作品搜索结果展示'
	String artistWorksSearchHint({required Object source}) => '${source} 的歌手以作品搜索结果展示';

	/// zh-CN: '加入队列末尾'
	String get addToQueueEnd => '加入队列末尾';

	/// zh-CN: '已加入队列末尾'
	String get addedToQueueEnd => '已加入队列末尾';

	/// zh-CN: '所在文件夹'
	String get openFileLocation => '所在文件夹';

	/// zh-CN: '管理不喜欢列表'
	String get dislikesManage => '管理不喜欢列表';

	/// zh-CN: '还没有不喜欢规则'
	String get dislikesListEmpty => '还没有不喜欢规则';

	/// zh-CN: '在歌曲菜单里标记「不喜欢」后会出现在这里，可单条移除。'
	String get dislikesListEmptyDesc => '在歌曲菜单里标记「不喜欢」后会出现在这里，可单条移除。';

	/// zh-CN: '已屏蔽规则 {key}'
	String dislikesLegacyRule({required Object key}) => '已屏蔽规则 ${key}';

	/// zh-CN: '随机打乱播放'
	String get shuffleOnce => '随机打乱播放';

	/// zh-CN: '复制名称'
	String get copyName => '复制名称';

	/// zh-CN: '该音源不支持相似歌曲'
	String get similarUnsupportedTitle => '该音源不支持相似歌曲';

	/// zh-CN: '相似歌曲需要音源提供推荐接口，你可以直接搜索这首歌曲。'
	String get similarUnsupportedDesc => '相似歌曲需要音源提供推荐接口，你可以直接搜索这首歌曲。';

	/// zh-CN: '去搜索该曲'
	String get searchThisSong => '去搜索该曲';

	/// zh-CN: '低频段'
	String get eqBandGroupLow => '低频段';

	/// zh-CN: '高频段'
	String get eqBandGroupHigh => '高频段';

	/// zh-CN: '音效与均衡器作用于本窗口的音乐播放'
	String get eqTargetEngineHint => '音效与均衡器作用于本窗口的音乐播放';

	/// zh-CN: '开启频谱后生效（柱状、圆形或波形）'
	String get uiSpectrumStyleNeedsOn => '开启频谱后生效（柱状、圆形或波形）';

	/// zh-CN: '黑胶'
	String get vinylStyleName => '黑胶';

	/// zh-CN: '{count} 赞'
	String likesCountText({required Object count}) => '${count} 赞';

	/// zh-CN: '收起回复'
	String get collapseReplies => '收起回复';

	/// zh-CN: '打开文件'
	String get localFileOpen => '打开文件';

	/// zh-CN: '导出歌曲 JSON'
	String get exportTrackJson => '导出歌曲 JSON';

	/// zh-CN: '全部'
	String get filterAll => '全部';

	/// zh-CN: '播放热门歌曲'
	String get playHotSongs => '播放热门歌曲';
}

// Path: navigation
class Translations$navigation$zh_CN {
	Translations$navigation$zh_CN.internal(this._root);

	final Translations _root; // ignore: unused_field

	// Translations

	/// zh-CN: '首页'
	String get home => '首页';

	/// zh-CN: '直播'
	String get live => '直播';

	/// zh-CN: '频道'
	String get channels => '频道';

	/// zh-CN: '观看记录'
	String get history => '观看记录';

	/// zh-CN: '多画面'
	String get multiview => '多画面';

	/// zh-CN: '关注'
	String get favorites => '关注';

	/// zh-CN: '热门'
	String get hot => '热门';

	/// zh-CN: '分区'
	String get zones => '分区';

	/// zh-CN: '搜索直播'
	String get search => '搜索直播';

	/// zh-CN: '工具箱'
	String get toolbox => '工具箱';

	/// zh-CN: '录制中心'
	String get record => '录制中心';

	/// zh-CN: '设置'
	String get settings => '设置';

	/// zh-CN: '分区'
	String get vodRegions => '分区';

	/// zh-CN: '下载管理'
	String get vodDownloads => '下载管理';

	/// zh-CN: '发现'
	String get musicDiscover => '发现';

	/// zh-CN: '歌单'
	String get musicSonglist => '歌单';

	/// zh-CN: '排行榜'
	String get musicToplist => '排行榜';

	/// zh-CN: '我的列表'
	String get musicLibrary => '我的列表';

	/// zh-CN: '我喜欢'
	String get musicFavourite => '我喜欢';

	/// zh-CN: '最近播放'
	String get musicRecent => '最近播放';

	/// zh-CN: '本地音乐'
	String get musicLocal => '本地音乐';

	/// zh-CN: '下载管理'
	String get musicDownloads => '下载管理';

	/// zh-CN: '下载管理'
	String get hongguoDownloads => '下载管理';
}

// Path: phone
class Translations$phone$zh_CN {
	Translations$phone$zh_CN.internal(this._root);

	final Translations _root; // ignore: unused_field

	// Translations

	/// zh-CN: '纯粹直播'
	String get htmlTitle => '纯粹直播';

	/// zh-CN: '已发送到电视，可以回到电视上了。'
	String get doneSent => '已发送到电视，可以回到电视上了。';

	/// zh-CN: '用手机扫码（同一网络）'
	String get stepScan => '用手机扫码（同一网络）';

	/// zh-CN: '在手机上填写并发送'
	String get stepFill => '在手机上填写并发送';

	/// zh-CN: '发送后回到电视'
	String get stepDone => '发送后回到电视';

	/// zh-CN: '在手机上阅读'
	String get stepRead => '在手机上阅读';

	/// zh-CN: '等待手机打开…'
	String get running => '等待手机打开…';

	/// zh-CN: '手机已打开'
	String get opened => '手机已打开';

	/// zh-CN: '起不来一次性页面（网络或端口受限）'
	String get failed => '起不来一次性页面（网络或端口受限）';

	/// zh-CN: '正在起页面…'
	String get starting => '正在起页面…';
}

// Path: player
class Translations$player$zh_CN {
	Translations$player$zh_CN.internal(this._root);

	final Translations _root; // ignore: unused_field

	// Translations

	/// zh-CN: '播放'
	String get title => '播放';

	/// zh-CN: '返回'
	String get back => '返回';

	/// zh-CN: '清晰度'
	String get quality => '清晰度';

	/// zh-CN: '线路'
	String get line => '线路';

	/// zh-CN: '全屏'
	String get fullscreen => '全屏';

	/// zh-CN: '弹幕'
	String get danmaku => '弹幕';

	/// zh-CN: '跳转到 {time}'
	String danmakuSeekTo({required Object time}) => '跳转到 ${time}';

	/// zh-CN: '播放'
	String get play => '播放';

	/// zh-CN: '暂停'
	String get pause => '暂停';

	/// zh-CN: '静音'
	String get mute => '静音';

	/// zh-CN: '取消静音'
	String get unmute => '取消静音';

	/// zh-CN: '音量'
	String get volume => '音量';

	/// zh-CN: '截屏'
	String get screenshot => '截屏';

	/// zh-CN: '已保存 {name}'
	String screenshotSaved({required Object name}) => '已保存 ${name}';

	/// zh-CN: '这张画面没能截下来'
	String get screenshotFailed => '这张画面没能截下来';

	/// zh-CN: '定时关闭'
	String get sleep => '定时关闭';

	/// zh-CN: '睡眠定时已到，播放已暂停'
	String get sleepDone => '睡眠定时已到，播放已暂停';

	/// zh-CN: '关闭定时'
	String get sleepOff => '关闭定时';

	/// zh-CN: '统计信息'
	String get statsToggle => '统计信息';

	/// zh-CN: '投屏'
	String get cast => '投屏';

	/// zh-CN: '音频模式'
	String get audioOnlyMode => '音频模式';

	/// zh-CN: '设置'
	String get moreSettings => '设置';

	/// zh-CN: '播放器设置'
	String get playerSettings => '播放器设置';

	/// zh-CN: '恢复视频'
	String get restoreVideo => '恢复视频';

	/// zh-CN: '窗口全屏'
	String get windowFullscreenOn => '窗口全屏';

	/// zh-CN: '退出窗口全屏'
	String get windowFullscreenOff => '退出窗口全屏';

	/// zh-CN: '画中画'
	String get pipOn => '画中画';

	/// zh-CN: '退出画中画'
	String get pipOff => '退出画中画';

	/// zh-CN: '返回应用'
	String get backToApp => '返回应用';

	/// zh-CN: '置顶'
	String get pinOnTop => '置顶';

	/// zh-CN: '取消置顶'
	String get unpin => '取消置顶';

	/// zh-CN: '线路{n}'
	String lineNumber({required Object n}) => '线路${n}';

	/// zh-CN: '倍速'
	String get speed => '倍速';

	/// zh-CN: '播放进度'
	String get progress => '播放进度';

	/// zh-CN: '显示或隐藏播放控制'
	String get controlsToggle => '显示或隐藏播放控制';

	/// zh-CN: '从头播放'
	String get playFromStart => '从头播放';

	/// zh-CN: '退出全屏'
	String get fullscreenOff => '退出全屏';

	/// zh-CN: '投屏到设备'
	String get castTitle => '投屏到设备';

	/// zh-CN: '正在搜索附近的设备'
	String get castSearching => '正在搜索附近的设备';

	/// zh-CN: '请确认电视与电脑在同一局域网。'
	String get castSearchingHint => '请确认电视与电脑在同一局域网。';

	/// zh-CN: '可用设备'
	String get castDevices => '可用设备';

	/// zh-CN: '正在投屏'
	String get casting => '正在投屏';

	/// zh-CN: '停止投屏'
	String get castStop => '停止投屏';

	/// zh-CN: '画面'
	String get statsPicture => '画面';

	/// zh-CN: '码率'
	String get statsBitrate => '码率';

	/// zh-CN: '缓冲'
	String get statsBuffer => '缓冲';

	/// zh-CN: '丢帧'
	String get statsDropped => '丢帧';

	/// zh-CN: '解码'
	String get statsDecoder => '解码';

	/// zh-CN: '内核'
	String get statsBackend => '内核';

	/// zh-CN: '下载视频'
	String get download => '下载视频';

	/// zh-CN: '已下载到 {name: String}'
	String downloadDone({required String name}) => '已下载到 ${name}';

	/// zh-CN: '暂停下载'
	String get downloadPause => '暂停下载';

	/// zh-CN: '已在下载队列'
	String get downloadDuplicate => '已在下载队列';

	/// zh-CN: '下载画质'
	String get downloadQuality => '下载画质';

	/// zh-CN: '下载向源站请求的画质；1080P+ 与 4K 需要登录账号。'
	String get downloadQualityDesc => '下载向源站请求的画质；1080P+ 与 4K 需要登录账号。';

	/// zh-CN: '同时保存弹幕'
	String get downloadDanmaku => '同时保存弹幕';

	/// zh-CN: '下载完成后在视频旁写入所选格式的弹幕文件。'
	String get downloadDanmakuDesc => '下载完成后在视频旁写入所选格式的弹幕文件。';

	/// zh-CN: '这个视频没有可播放的清晰度'
	String get renditionNone => '这个视频没有可播放的清晰度';

	/// zh-CN: '当前清晰度已不再提供，请换一档'
	String get renditionGone => '当前清晰度已不再提供，请换一档';

	/// zh-CN: '进度跳转没有得到回应，请重试'
	String get seekRecoveryStuck => '进度跳转没有得到回应，请重试';

	/// zh-CN: '已经换到别的视频了'
	String get videoReplaced => '已经换到别的视频了';

	/// zh-CN: '后退'
	String get shortcutSeekBack => '后退';

	/// zh-CN: '快进'
	String get shortcutSeekForward => '快进';

	/// zh-CN: '减速播放'
	String get shortcutSpeedDown => '减速播放';

	/// zh-CN: '加速播放'
	String get shortcutSpeedUp => '加速播放';

	/// zh-CN: '窗口全屏'
	String get shortcutWindowFullscreen => '窗口全屏';
}

// Path: popular
class Translations$popular$zh_CN {
	Translations$popular$zh_CN.internal(this._root);

	final Translations _root; // ignore: unused_field

	// Translations

	/// zh-CN: '全部平台'
	String get allPlatforms => '全部平台';

	/// zh-CN: '点一个直接切过去；在「平台显示」里隐藏和排序。'
	String get allPlatformsHint => '点一个直接切过去；在「平台显示」里隐藏和排序。';

	/// zh-CN: '第 {page: int} 页，共 {total: int} 页'
	String page({required int page, required int total}) => '第 ${page} 页，共 ${total} 页';

	/// zh-CN: '下一页'
	String get nextPage => '下一页';

	/// zh-CN: '在 {platform} 中搜索“{query}”'
	String inlineAt({required Object platform, required Object query}) => '在 ${platform} 中搜索“${query}”';

	/// zh-CN: '返回浏览'
	String get backToBrowse => '返回浏览';

	/// zh-CN: '已隐藏 {count: int} 个暂时不能播放的直播（付费、加锁、仅限 App 等）'
	String hiddenUnplayable({required int count}) => '已隐藏 ${count} 个暂时不能播放的直播（付费、加锁、仅限 App 等）';

	/// zh-CN: '还没有启用的直播平台，先去添加一个。'
	String get emptyDescription => '还没有启用的直播平台，先去添加一个。';

	/// zh-CN: '该平台暂不支持热门推荐'
	String get feedNoCapability => '该平台暂不支持热门推荐';
}

// Path: recorder
class Translations$recorder$zh_CN {
	Translations$recorder$zh_CN.internal(this._root);

	final Translations _root; // ignore: unused_field

	// Translations

	/// zh-CN: '清空已完成'
	String get clearFinished => '清空已完成';

	/// zh-CN: '还没有监控的直播间'
	String get emptyTitle => '还没有监控的直播间';

	/// zh-CN: '还没有频道录制'
	String get iptvEmptyTitle => '还没有频道录制';

	/// zh-CN: '在频道播放页点「录制」；完成的录像会按日期和频道出现在这里。'
	String get iptvEmptyDescription => '在频道播放页点「录制」；完成的录像会按日期和频道出现在这里。';

	/// zh-CN: '录制订阅'
	String get tabTasks => '录制订阅';

	/// zh-CN: '录制文件'
	String get tabFiles => '录制文件';

	/// zh-CN: '最近录制'
	String get statLatest => '最近录制';

	/// zh-CN: '排序方式'
	String get sortLabel => '排序方式';

	/// zh-CN: '最新录制'
	String get sortNewest => '最新录制';

	/// zh-CN: '最早录制'
	String get sortOldest => '最早录制';

	/// zh-CN: '文件名'
	String get sortName => '文件名';

	/// zh-CN: '文件大小'
	String get sortSize => '文件大小';

	/// zh-CN: '文件时长'
	String get sortDuration => '文件时长';

	/// zh-CN: '全选'
	String get selectAll => '全选';

	/// zh-CN: '选中本行'
	String get selectRow => '选中本行';

	/// zh-CN: '{count} 个文件 · {size}'
	String groupSummary({required Object count, required Object size}) => '${count} 个文件 · ${size}';

	/// zh-CN: '在直播间的菜单里选「开播自动录」，或点下面的按钮添加一个直播间；它会一直留在这里，开播就录。'
	String get emptyDescription => '在直播间的菜单里选「开播自动录」，或点下面的按钮添加一个直播间；它会一直留在这里，开播就录。';

	/// zh-CN: '最佳画质'
	String get qualityBest => '最佳画质';

	/// zh-CN: '开始于 {time}'
	String startedAt({required Object time}) => '开始于 ${time}';

	/// zh-CN: '录制中'
	String get stateRecording => '录制中';

	/// zh-CN: '已暂停'
	String get stateStopped => '已暂停';

	/// zh-CN: '失败'
	String get stateFailed => '失败';

	/// zh-CN: '录制'
	String get settingsTitle => '录制';

	/// zh-CN: '保存目录'
	String get saveDirTitle => '保存目录';

	/// zh-CN: '恢复默认目录'
	String get saveDirResetTitle => '恢复默认目录';

	/// zh-CN: '恢复默认位置，已有录像不动。'
	String get saveDirResetDesc => '恢复默认位置，已有录像不动。';

	/// zh-CN: '当前就是默认目录。'
	String get saveDirDefaultInUse => '当前就是默认目录。';

	/// zh-CN: '有录制正在进行'
	String get folderInUseTitle => '有录制正在进行';

	/// zh-CN: '正在录制的 {count: int} 个任务会继续写入原目录，完成后文件也留在原目录；新录制才使用新目录，已有文件不会移动。'
	String folderInUseBody({required int count}) => '正在录制的 ${count} 个任务会继续写入原目录，完成后文件也留在原目录；新录制才使用新目录，已有文件不会移动。';

	/// zh-CN: '仍然修改'
	String get folderInUseConfirm => '仍然修改';

	/// zh-CN: '新目录已保存；正在录制的任务仍在原目录'
	String get folderChangedActive => '新目录已保存；正在录制的任务仍在原目录';

	/// zh-CN: '恢复默认设置'
	String get resetAll => '恢复默认设置';

	/// zh-CN: '恢复默认设置？'
	String get resetAllConfirmTitle => '恢复默认设置？';

	/// zh-CN: '画质、命名、分段、各类上限、开播检测与缓存都会回到出厂值；保存目录与弹幕保存格式不受影响。'
	String get resetAllConfirmDesc => '画质、命名、分段、各类上限、开播检测与缓存都会回到出厂值；保存目录与弹幕保存格式不受影响。';

	/// zh-CN: '已恢复默认设置'
	String get resetAllDone => '已恢复默认设置';

	/// zh-CN: '文件命名模板'
	String get namingTitle => '文件命名模板';

	/// zh-CN: '支持日期、平台、标题等占位符。'
	String get namingDescription => '支持日期、平台、标题等占位符。';

	/// zh-CN: '输入录制文件的命名模板'
	String get namingDialogHint => '输入录制文件的命名模板';

	/// zh-CN: '可用字段（点一下插入）：'
	String get namingFieldsCaption => '可用字段（点一下插入）：';

	/// zh-CN: '日期'
	String get namingFieldDate => '日期';

	/// zh-CN: '时间'
	String get namingFieldTime => '时间';

	/// zh-CN: '平台'
	String get namingFieldPlatform => '平台';

	/// zh-CN: '房间号'
	String get namingFieldRoomId => '房间号';

	/// zh-CN: '标题'
	String get namingFieldTitle => '标题';

	/// zh-CN: '单次录制大小上限'
	String get maxSizeTitle => '单次录制大小上限';

	/// zh-CN: '限制单文件大小'
	String get maxSizeLimitTitle => '限制单文件大小';

	/// zh-CN: '关闭后仅按时长切分。'
	String get maxSizeLimitDesc => '关闭后仅按时长切分。';

	/// zh-CN: '达到上限后自动结束并保存。'
	String get maxSizeDescription => '达到上限后自动结束并保存。';

	/// zh-CN: '筛选'
	String get filterLabel => '筛选';

	/// zh-CN: '全部'
	String get filterAll => '全部';

	/// zh-CN: '录制中'
	String get filterRecording => '录制中';

	/// zh-CN: '等待'
	String get filterWaiting => '等待';

	/// zh-CN: '失败'
	String get filterFailed => '失败';

	/// zh-CN: '“{status: String}”里还没有任务'
	String emptyFilterTitle({required String status}) => '“${status}”里还没有任务';

	/// zh-CN: '等待开播'
	String get stateWaiting => '等待开播';

	/// zh-CN: '已保存'
	String get stateSaved => '已保存';

	/// zh-CN: '处理中'
	String get stateProcessing => '处理中';

	/// zh-CN: '合并失败，已保留分段；可打开文件夹检查'
	String get warningJoinFailed => '合并失败，已保留分段；可打开文件夹检查';

	/// zh-CN: '转码失败，已保留未转码的 MP4'
	String get warningTranscodeFailed => '转码失败，已保留未转码的 MP4';

	/// zh-CN: '收尾处理失败，录制文件已保留'
	String get warningFinalizeFailed => '收尾处理失败，录制文件已保留';

	/// zh-CN: '上次合并/转码未完成，请检查任务目录'
	String get warningStaleProcessing => '上次合并/转码未完成，请检查任务目录';

	/// zh-CN: '磁盘余量不足，已停止录制；分段已保留'
	String get warningDiskLow => '磁盘余量不足，已停止录制；分段已保留';

	/// zh-CN: '已取消处理，录制文件已保留'
	String get warningCanceled => '已取消处理，录制文件已保留';

	/// zh-CN: '取消处理'
	String get cancelProcessing => '取消处理';

	/// zh-CN: '正在取消处理…'
	String get cancelProcessingRequested => '正在取消处理…';

	/// zh-CN: '重新合并'
	String get retryJoin => '重新合并';

	/// zh-CN: '正在重新合并这个录像'
	String get retryJoinStarted => '正在重新合并这个录像';

	/// zh-CN: '这个录像正在录制或处理中'
	String get retryJoinBusy => '这个录像正在录制或处理中';

	/// zh-CN: '找不到这个录像的目录'
	String get retryJoinGone => '找不到这个录像的目录';

	/// zh-CN: '目录里没有可合并的分段（可能已经合并过了）'
	String get retryJoinNothing => '目录里没有可合并的分段（可能已经合并过了）';

	/// zh-CN: '无法开始合并：{error}'
	String retryJoinFailed({required Object error}) => '无法开始合并：${error}';

	/// zh-CN: '批量操作'
	String get batchMenu => '批量操作';

	/// zh-CN: '停止录制'
	String get stopRecording => '停止录制';

	/// zh-CN: '停止全部录制'
	String get stopAll => '停止全部录制';

	/// zh-CN: '停止全部录制？'
	String get stopAllTitle => '停止全部录制？';

	/// zh-CN: '{count: int} 个正在录制的房间将结束保存；已写入的分段保留，收尾照常进行。'
	String stopAllBody({required int count}) => '${count} 个正在录制的房间将结束保存；已写入的分段保留，收尾照常进行。';

	/// zh-CN: '已停止 {count: int} 个录制'
	String stopAllDone({required int count}) => '已停止 ${count} 个录制';

	/// zh-CN: '已停止 {count: int} 个，另有失败：{error}'
	String stopAllPartial({required int count, required Object error}) => '已停止 ${count} 个，另有失败：${error}';

	/// zh-CN: '并入当前目录'
	String get merge => '并入当前目录';

	/// zh-CN: '把其他目录的录像并入当前目录？'
	String get mergeTitle => '把其他目录的录像并入当前目录？';

	/// zh-CN: '{count: int} 个录像在其他目录。同一个磁盘内只做改名；跨磁盘先逐文件复制并核对字节数，核对通过才删除源目录。任务记录跟着改到新位置，正在录制与处理中的不受影响。'
	String mergeBody({required int count}) => '${count} 个录像在其他目录。同一个磁盘内只做改名；跨磁盘先逐文件复制并核对字节数，核对通过才删除源目录。任务记录跟着改到新位置，正在录制与处理中的不受影响。';

	/// zh-CN: '另有 {count: int} 个已完成的录像在其他目录，可并入当前目录'
	String mergeDesc({required int count}) => '另有 ${count} 个已完成的录像在其他目录，可并入当前目录';

	/// zh-CN: '正在并入 {done}/{total}：{name}'
	String mergeRunning({required Object done, required Object total, required Object name}) => '正在并入 ${done}/${total}：${name}';

	/// zh-CN: '已并入 {count: int} 个录像'
	String mergeDone({required int count}) => '已并入 ${count} 个录像';

	/// zh-CN: '已并入 {moved: int} 个，{failed: int} 个未完成'
	String mergePartial({required int moved, required int failed}) => '已并入 ${moved} 个，${failed} 个未完成';

	/// zh-CN: '合并中断，未能全部完成'
	String get mergeFailed => '合并中断，未能全部完成';

	/// zh-CN: '自定义 CA 证书'
	String get caCustomTitle => '自定义 CA 证书';

	/// zh-CN: '未设置：使用内置根证书；可选自己的 PEM 证书束。'
	String get caCustomDesc => '未设置：使用内置根证书；可选自己的 PEM 证书束。';

	/// zh-CN: '正在使用：{name}'
	String caCustomPicked({required Object name}) => '正在使用：${name}';

	/// zh-CN: '{name} 已不在原位置，录制会失败；请重新选择或清除'
	String caCustomMissing({required Object name}) => '${name} 已不在原位置，录制会失败；请重新选择或清除';

	/// zh-CN: '这不是 PEM 文本的证书束（应包含 -----BEGIN CERTIFICATE-----）'
	String get caCustomNotPem => '这不是 PEM 文本的证书束（应包含 -----BEGIN CERTIFICATE-----）';

	/// zh-CN: '读取证书文件失败'
	String get caCustomPickFailed => '读取证书文件失败';

	/// zh-CN: '恢复内置'
	String get caCustomClear => '恢复内置';

	/// zh-CN: '已恢复使用内置根证书'
	String get caCustomCleared => '已恢复使用内置根证书';

	/// zh-CN: '另一个窗口正在录制这个房间'
	String get startNowBusyOther => '另一个窗口正在录制这个房间';

	/// zh-CN: '自定义 CA 证书读不到，先重新选择或恢复内置'
	String get startNowCaFailed => '自定义 CA 证书读不到，先重新选择或恢复内置';

	/// zh-CN: '更多操作'
	String get menuMore => '更多操作';

	/// zh-CN: '进入直播间'
	String get openRoom => '进入直播间';

	/// zh-CN: '打开文件夹'
	String get openFolder => '打开文件夹';

	/// zh-CN: '无法打开文件夹'
	String get openFolderFailed => '无法打开文件夹';

	/// zh-CN: '删除'
	String get delete => '删除';

	/// zh-CN: '删除“{name: String}”？'
	String deleteTitle({required String name}) => '删除“${name}”？';

	/// zh-CN: '只删除这条录制任务记录，已保存的视频文件不会被删除。'
	String get deleteBody => '只删除这条录制任务记录，已保存的视频文件不会被删除。';

	/// zh-CN: '删除失败，请重试'
	String get deleteFailed => '删除失败，请重试';

	/// zh-CN: '保存失败，请重试'
	String get saveFailed => '保存失败，请重试';

	/// zh-CN: '进行中'
	String get runningTitle => '进行中';

	/// zh-CN: '录像库'
	String get libraryTitle => '录像库';

	/// zh-CN: '{count: int} 条 · {size: String}'
	String librarySummary({required int count, required String size}) => '${count} 条 · ${size}';

	/// zh-CN: '读不到录像目录'
	String get libraryFailedTitle => '读不到录像目录';

	/// zh-CN: '{error: String}'
	String libraryFailedBody({required String error}) => '${error}';

	/// zh-CN: '还没有录像文件'
	String get emptyLibraryTitle => '还没有录像文件';

	/// zh-CN: '录制完成后，文件按 日期 / 平台 / 直播间 的目录出现在这里。'
	String get emptyLibraryDescription => '录制完成后，文件按 日期 / 平台 / 直播间 的目录出现在这里。';

	/// zh-CN: '没有符合条件的录像'
	String get emptySearchTitle => '没有符合条件的录像';

	/// zh-CN: '换个关键词，或把筛选清掉。'
	String get emptySearchDescription => '换个关键词，或把筛选清掉。';

	/// zh-CN: '清除搜索词'
	String get emptySearchClear => '清除搜索词';

	/// zh-CN: '筛选录像'
	String get filterTitle => '筛选录像';

	/// zh-CN: '平台'
	String get filterPlatformGroup => '平台';

	/// zh-CN: '状态'
	String get columnHeaderStatus => '状态';

	/// zh-CN: '开播检测'
	String get columnHeaderCheck => '开播检测';

	/// zh-CN: '刷新'
	String get refresh => '刷新';

	/// zh-CN: '清空筛选'
	String get reset => '清空筛选';

	/// zh-CN: '已选 {count: int} 项'
	String selectedCount({required int count}) => '已选 ${count} 项';

	/// zh-CN: '删除选中'
	String get deleteSelected => '删除选中';

	/// zh-CN: '删除「{name: String}」？'
	String deleteTakeTitle({required String name}) => '删除「${name}」？';

	/// zh-CN: '删除 {count: int} 个录像：文件与同目录的分段、弹幕一起删掉；录制任务记录保留，会标成文件已删除。'
	String deleteTakeBody({required int count}) => '删除 ${count} 个录像：文件与同目录的分段、弹幕一起删掉；录制任务记录保留，会标成文件已删除。';

	/// zh-CN: '正在录制或合并的录像不能删'
	String get deleteBlocked => '正在录制或合并的录像不能删';

	/// zh-CN: '已删除 {count: int} 个录像'
	String deletedToast({required int count}) => '已删除 ${count} 个录像';

	/// zh-CN: '数量'
	String get columnCount => '数量';

	/// zh-CN: '时长'
	String get columnDuration => '时长';

	/// zh-CN: '码率'
	String get columnBitrate => '码率';

	/// zh-CN: '录制设置'
	String get settingsOpen => '录制设置';

	/// zh-CN: '停止录制'
	String get stop => '停止录制';

	/// zh-CN: '文件与位置'
	String get settingsFiles => '文件与位置';

	/// zh-CN: '文件'
	String get settingsTabFiles => '文件';

	/// zh-CN: '恢复'
	String get settingsTabCapture => '恢复';

	/// zh-CN: '运行'
	String get settingsTabRuntime => '运行';

	/// zh-CN: '分段与恢复'
	String get settingsRecovery => '分段与恢复';

	/// zh-CN: '后台与上限'
	String get settingsRuntime => '后台与上限';

	/// zh-CN: '分段时长'
	String get segmentTitle => '分段时长';

	/// zh-CN: '每段时长，崩溃后仍可播放。'
	String get segmentDescription => '每段时长，崩溃后仍可播放。';

	/// zh-CN: '{count: int} 分钟'
	String segmentMinutes({required int count}) => '${count} 分钟';

	/// zh-CN: '读取超时'
	String get readTimeoutTitle => '读取超时';

	/// zh-CN: '停流后多久判定失败。'
	String get readTimeoutDescription => '停流后多久判定失败。';

	/// zh-CN: '{count: int} 秒'
	String seconds({required int count}) => '${count} 秒';

	/// zh-CN: '输入队列'
	String get queueTitle => '输入队列';

	/// zh-CN: '输入包队列；越大越抗突发丢包。'
	String get queueDescription => '输入包队列；越大越抗突发丢包。';

	/// zh-CN: '只录首路音视频'
	String get preferBestTitle => '只录首路音视频';

	/// zh-CN: '只取首条音视频流，避免多轨。'
	String get preferBestDescription => '只取首条音视频流，避免多轨。';

	/// zh-CN: '后台保持录制'
	String get keepAliveTitle => '后台保持录制';

	/// zh-CN: '录制期间持有后台会话与唤醒锁（Android 前台服务/通知）。'
	String get keepAliveDescription => '录制期间持有后台会话与唤醒锁（Android 前台服务/通知）。';

	/// zh-CN: '结束时校验文件'
	String get verifyTitle => '结束时校验文件';

	/// zh-CN: '结束前检查分段是否可播放。'
	String get verifyDescription => '结束前检查分段是否可播放。';

	/// zh-CN: '校验 HTTPS 证书'
	String get tlsVerifyTitle => '校验 HTTPS 证书';

	/// zh-CN: '关闭后接受自签名证书，有中间人风险。'
	String get tlsVerifyDesc => '关闭后接受自签名证书，有中间人风险。';

	/// zh-CN: '断流重试次数'
	String get restartTitle => '断流重试次数';

	/// zh-CN: '中断后自动重开次数，0 不重试。'
	String get restartDescription => '中断后自动重开次数，0 不重试。';

	/// zh-CN: '{count: int} 次'
	String restartCount({required int count}) => '${count} 次';

	/// zh-CN: '重试间隔'
	String get backoffTitle => '重试间隔';

	/// zh-CN: '两次重开之间的等待。'
	String get backoffDescription => '两次重开之间的等待。';

	/// zh-CN: '卡流判定'
	String get stallTitle => '卡流判定';

	/// zh-CN: '无新数据多久判定卡流。'
	String get stallDescription => '无新数据多久判定卡流。';

	/// zh-CN: '磁盘余量保护'
	String get watermarkTitle => '磁盘余量保护';

	/// zh-CN: '磁盘余量保护'
	String get diskWatermarkLimitTitle => '磁盘余量保护';

	/// zh-CN: '关闭后不按剩余空间停止录制。'
	String get diskWatermarkLimitDesc => '关闭后不按剩余空间停止录制。';

	/// zh-CN: '剩余空间低于该值时停止录制。'
	String get watermarkDescription => '剩余空间低于该值时停止录制。';

	/// zh-CN: '同时录制任务上限'
	String get maxTasksTitle => '同时录制任务上限';

	/// zh-CN: '限制同时录制数'
	String get maxTasksLimitTitle => '限制同时录制数';

	/// zh-CN: '关闭后不限制并发。'
	String get maxTasksLimitDesc => '关闭后不限制并发。';

	/// zh-CN: '达到上限后拒绝新任务。'
	String get maxTasksDescription => '达到上限后拒绝新任务。';

	/// zh-CN: '{count: int} 个'
	String maxTasksCount({required int count}) => '${count} 个';

	/// zh-CN: '分段格式'
	String get containerTitle => '分段格式';

	/// zh-CN: 'TS 更耐中断，MP4 兼容性更好。'
	String get containerDescription => 'TS 更耐中断，MP4 兼容性更好。';

	/// zh-CN: 'MPEG-TS'
	String get containerTs => 'MPEG-TS';

	/// zh-CN: '分段 MP4'
	String get containerMp4 => '分段 MP4';

	/// zh-CN: '结束后合并为 MP4'
	String get combineTitle => '结束后合并为 MP4';

	/// zh-CN: '分段原样拼接为 MP4，不重新编码。'
	String get combineDesc => '分段原样拼接为 MP4，不重新编码。';

	/// zh-CN: '合并后删除原分段'
	String get combineDeleteOriginals => '合并后删除原分段';

	/// zh-CN: '只保留 MP4；关闭时把分段移入 original 文件夹。'
	String get combineDeleteOriginalsDesc => '只保留 MP4；关闭时把分段移入 original 文件夹。';

	/// zh-CN: '合并后转码'
	String get transcodeTitle => '合并后转码';

	/// zh-CN: '重新编码为 H.264，耗时且画质有损。'
	String get transcodeDesc => '重新编码为 H.264，耗时且画质有损。';

	/// zh-CN: '转码码率'
	String get transcodeBitrateTitle => '转码码率';

	/// zh-CN: '越高越清晰，文件越大。'
	String get transcodeBitrateDesc => '越高越清晰，文件越大。';

	/// zh-CN: '播放录像'
	String get playRecording => '播放录像';

	/// zh-CN: '用外部播放器播放'
	String get playExternal => '用外部播放器播放';

	/// zh-CN: '录像预览'
	String get previewTitle => '录像预览';

	/// zh-CN: '这个任务还没有可播放的文件'
	String get previewUnavailable => '这个任务还没有可播放的文件';

	/// zh-CN: '录下礼物消息'
	String get recordChatGiftsTitle => '录下礼物消息';

	/// zh-CN: '把礼物消息按平台给出的文字写进同一条弹幕文件；默认只记聊天。'
	String get recordChatGiftsDesc => '把礼物消息按平台给出的文字写进同一条弹幕文件；默认只记聊天。';

	/// zh-CN: '同时录制弹幕'
	String get recordChatTitle => '同时录制弹幕';

	/// zh-CN: '在录像旁存同名弹幕文件。'
	String get recordChatDescription => '在录像旁存同名弹幕文件。';

	/// zh-CN: '默认录制画质'
	String get defaultQualityTitle => '默认录制画质';

	/// zh-CN: '录制缓存'
	String get cacheTitle => '录制缓存';

	/// zh-CN: '开播检测'
	String get liveCheckGroup => '开播检测';

	/// zh-CN: '限制录制缓存'
	String get cacheLimitEnabled => '限制录制缓存';

	/// zh-CN: '超过上限时自动删除最旧的已完成录制；正在录制的文件不会被删除。'
	String get cacheLimitEnabledDesc => '超过上限时自动删除最旧的已完成录制；正在录制的文件不会被删除。';

	/// zh-CN: '缓存上限'
	String get cacheLimit => '缓存上限';

	/// zh-CN: '超过上限从最旧的已完成录像删起；正在录制的不动。'
	String get cacheLimitDesc => '超过上限从最旧的已完成录像删起；正在录制的不动。';

	/// zh-CN: '当前录制缓存'
	String get cacheSize => '当前录制缓存';

	/// zh-CN: '录制目录中已完成与正在录制的文件总大小。'
	String get cacheSizeDesc => '录制目录中已完成与正在录制的文件总大小。';

	/// zh-CN: '刷新'
	String get cacheRefresh => '刷新';

	/// zh-CN: '清理录制缓存'
	String get cacheClear => '清理录制缓存';

	/// zh-CN: '删除全部已完成的录制文件与弹幕 XML，正在录制的保留。'
	String get cacheClearDesc => '删除全部已完成的录制文件与弹幕 XML，正在录制的保留。';

	/// zh-CN: '清理全部已完成录制？'
	String get cacheClearConfirm => '清理全部已完成录制？';

	/// zh-CN: '删除目录中已完成的视频、分段与弹幕文件，无法恢复；正在录制的跳过。'
	String get cacheClearConfirmDesc => '删除目录中已完成的视频、分段与弹幕文件，无法恢复；正在录制的跳过。';

	/// zh-CN: '录制缓存已清理'
	String get cacheCleared => '录制缓存已清理';

	/// zh-CN: '缓存操作失败，请重试'
	String get cacheFailed => '缓存操作失败，请重试';

	/// zh-CN: '检测间隔（秒）'
	String get liveCheckSecondsTitle => '检测间隔（秒）';

	/// zh-CN: '每个等待开播的任务多久检查一次，10–300 秒。'
	String get liveCheckSecondsDesc => '每个等待开播的任务多久检查一次，10–300 秒。';

	/// zh-CN: '启用指数退避'
	String get checkBackoff => '启用指数退避';

	/// zh-CN: '连续失败越多，下一次检测间隔越长，避免频繁请求平台。'
	String get checkBackoffDesc => '连续失败越多，下一次检测间隔越长，避免频繁请求平台。';

	/// zh-CN: '最大检测间隔（秒）'
	String get maxCheckSecondsTitle => '最大检测间隔（秒）';

	/// zh-CN: '退避后的间隔上限，60–3600 秒。'
	String get maxCheckSecondsDesc => '退避后的间隔上限，60–3600 秒。';

	/// zh-CN: '开机后立即检查监控的直播间'
	String get autoStartOnBoot => '开机后立即检查监控的直播间';

	/// zh-CN: '本窗口没有在写这条：另一个窗口在录时由它负责；若都不是，说明上次中断了，删除任务再重新添加即可。'
	String get stateRecordingElsewhere => '本窗口没有在写这条：另一个窗口在录时由它负责；若都不是，说明上次中断了，删除任务再重新添加即可。';

	/// zh-CN: '只在设定时段检测'
	String get scheduleEnableTitle => '只在设定时段检测';

	/// zh-CN: '窗口外不请求平台；窗口内仍按开播检测启动。停止后到下一个窗口才会再次自动开录。'
	String get scheduleEnableDesc => '窗口外不请求平台；窗口内仍按开播检测启动。停止后到下一个窗口才会再次自动开录。';

	/// zh-CN: '检测星期'
	String get scheduleDaysTitle => '检测星期';

	/// zh-CN: '开始时间'
	String get scheduleStartTitle => '开始时间';

	/// zh-CN: '结束时间'
	String get scheduleEndTitle => '结束时间';

	/// zh-CN: '结束早于开始时按跨午夜处理；开始与结束相同视为全天。'
	String get scheduleOvernightHint => '结束早于开始时按跨午夜处理；开始与结束相同视为全天。';

	/// zh-CN: '窗口结束时停止录制'
	String get scheduleStopAtEnd => '窗口结束时停止录制';

	/// zh-CN: '关闭时，窗口结束仍在录制的任务会继续录到流结束。'
	String get scheduleStopAtEndDesc => '关闭时，窗口结束仍在录制的任务会继续录到流结束。';

	/// zh-CN: '每天'
	String get scheduleEveryDay => '每天';

	/// zh-CN: '工作日'
	String get scheduleWorkdays => '工作日';

	/// zh-CN: '周末'
	String get scheduleWeekend => '周末';

	/// zh-CN: '一'
	String get scheduleDayMon => '一';

	/// zh-CN: '二'
	String get scheduleDayTue => '二';

	/// zh-CN: '三'
	String get scheduleDayWed => '三';

	/// zh-CN: '四'
	String get scheduleDayThu => '四';

	/// zh-CN: '五'
	String get scheduleDayFri => '五';

	/// zh-CN: '六'
	String get scheduleDaySat => '六';

	/// zh-CN: '日'
	String get scheduleDaySun => '日';

	/// zh-CN: '定时窗口已保存'
	String get scheduleSaved => '定时窗口已保存';

	/// zh-CN: '已开始录制'
	String get startNowStarted => '已开始录制';

	/// zh-CN: '直播间未开播'
	String get startNowOffline => '直播间未开播';

	/// zh-CN: '没有可录制的线路'
	String get startNowNoStream => '没有可录制的线路';

	/// zh-CN: '读取直播流超时'
	String get startNowTimeout => '读取直播流超时';

	/// zh-CN: '无法开始录制：{error}'
	String startNowFailed({required Object error}) => '无法开始录制：${error}';

	/// zh-CN: '有录制任务正在进行（可能在另一个窗口），缓存不会被清理或自动裁剪。'
	String get cacheBusy => '有录制任务正在进行（可能在另一个窗口），缓存不会被清理或自动裁剪。';

	/// zh-CN: '另有录制正在旧目录进行；本页的统计、清理与自动裁剪只针对当前目录。'
	String get cacheOtherRoot => '另有录制正在旧目录进行；本页的统计、清理与自动裁剪只针对当前目录。';

	/// zh-CN: '搜索任务与直播间'
	String get searchHint => '搜索任务与直播间';

	/// zh-CN: '添加录制'
	String get addTitle => '添加录制';

	/// zh-CN: '「{title: String}」正在直播，立即开始录制？'
	String addBodyLive({required String title}) => '「${title}」正在直播，立即开始录制？';

	/// zh-CN: '「{title: String}」未开播，加入等待列表，开播后自动开始录制？'
	String addBodyOffline({required String title}) => '「${title}」未开播，加入等待列表，开播后自动开始录制？';

	/// zh-CN: '开始录制'
	String get addStartNow => '开始录制';

	/// zh-CN: '加入等待'
	String get addArm => '加入等待';

	/// zh-CN: '已加入等待，每 {seconds: int} 秒检查一次开播'
	String addArmed({required int seconds}) => '已加入等待，每 ${seconds} 秒检查一次开播';

	/// zh-CN: '这个房间已在录制中'
	String get addAlreadyRecording => '这个房间已在录制中';

	/// zh-CN: '文件已删除'
	String get stateFileDeleted => '文件已删除';

	/// zh-CN: '视频文件已在预览中删除；任务目录里的弹幕与分段仍保留'
	String get warningFileDeleted => '视频文件已在预览中删除；任务目录里的弹幕与分段仍保留';

	/// zh-CN: '已暂停'
	String get filterPaused => '已暂停';

	/// zh-CN: '已暂停'
	String get statePaused => '已暂停';

	/// zh-CN: '上次录制于 {time}'
	String lastRecordingAt({required Object time}) => '上次录制于 ${time}';

	/// zh-CN: '{count} 段'
	String segmentsCount({required Object count}) => '${count} 段';

	/// zh-CN: '列表视图'
	String get listView => '列表视图';

	/// zh-CN: '网格视图'
	String get gridView => '网格视图';

	/// zh-CN: '第 {count} 段 · 每 {minutes} 分钟一段'
	String segmentProgress({required Object count, required Object minutes}) => '第 ${count} 段 · 每 ${minutes} 分钟一段';

	/// zh-CN: '房间设置'
	String get roomSettings => '房间设置';

	/// zh-CN: '启用开播检测'
	String get roomCheckTitle => '启用开播检测';

	/// zh-CN: '开启后按设定的间隔检查这个直播间，开播时自动开始录制。'
	String get roomCheckDesc => '开启后按设定的间隔检查这个直播间，开播时自动开始录制。';

	/// zh-CN: '每 {seconds} 秒'
	String checkEvery({required Object seconds}) => '每 ${seconds} 秒';

	/// zh-CN: '画面规格'
	String get statProfile => '画面规格';

	/// zh-CN: '已保存文件'
	String get statSaved => '已保存文件';

	/// zh-CN: '还没有'
	String get statSavedEmpty => '还没有';

	/// zh-CN: '保存位置'
	String get saveLocation => '保存位置';

	/// zh-CN: '分区'
	String get roomArea => '分区';

	/// zh-CN: '编码'
	String get statCodec => '编码';

	/// zh-CN: '丢帧 {count} 帧'
	String droppedFramesNote({required Object count}) => '丢帧 ${count} 帧';

	/// zh-CN: '详情'
	String get details => '详情';

	/// zh-CN: '录制详情'
	String get detailsTitle => '录制详情';

	/// zh-CN: '录制数据'
	String get detailsMetrics => '录制数据';

	/// zh-CN: '文件'
	String get detailsLocation => '文件';

	/// zh-CN: '开始录制'
	String get startRecording => '开始录制';

	/// zh-CN: '房间已关闭，无法开始录制'
	String get failureGone => '房间已关闭，无法开始录制';

	/// zh-CN: '这个房间已有录制在进行'
	String get failureBusy => '这个房间已有录制在进行';

	/// zh-CN: '没有可以录制的线路'
	String get failureNoLine => '没有可以录制的线路';

	/// zh-CN: '录制库还没有就绪，稍后再试'
	String get failureStoreClosed => '录制库还没有就绪，稍后再试';

	/// zh-CN: '同时录制的任务已达上限'
	String get failureTooMany => '同时录制的任务已达上限';

	/// zh-CN: '自定义证书下无法录制'
	String get failureCustomCa => '自定义证书下无法录制';

	/// zh-CN: '这个房间没有正在进行的录制'
	String get failureNotRecording => '这个房间没有正在进行的录制';

	/// zh-CN: '录制启动失败'
	String get failureStartFailed => '录制启动失败';

	/// zh-CN: '录制停止失败'
	String get failureStopFailed => '录制停止失败';

	/// zh-CN: '录制操作失败'
	String get failureGeneric => '录制操作失败';

	/// zh-CN: '到达单个文件大小上限，这段录制已停止；分段已保留'
	String get warningSizeCap => '到达单个文件大小上限，这段录制已停止；分段已保留';

	/// zh-CN: '未在录制'
	String get stateIdle => '未在录制';
}

// Path: room
class Translations$room$zh_CN {
	Translations$room$zh_CN.internal(this._root);

	final Translations _root; // ignore: unused_field

	// Translations

	/// zh-CN: '正在打开房间'
	String get opening => '正在打开房间';

	/// zh-CN: '关注'
	String get follow => '关注';

	/// zh-CN: '已关注'
	String get unfollow => '已关注';

	/// zh-CN: '不再关注'
	String get unfollowAction => '不再关注';

	/// zh-CN: '不再关注 {name} 的直播间？'
	String unfollowConfirm({required Object name}) => '不再关注 ${name} 的直播间？';

	/// zh-CN: '重新打开房间'
	String get reloadRoom => '重新打开房间';

	/// zh-CN: '画质'
	String get quality => '画质';

	/// zh-CN: '聊天列宽度'
	String get chatColumnWidth => '聊天列宽度';

	/// zh-CN: '还没有弹幕'
	String get noChat => '还没有弹幕';

	/// zh-CN: '正在连接聊天…'
	String get chatConnecting => '正在连接聊天…';

	/// zh-CN: '聊天连接已断开'
	String get chatClosed => '聊天连接已断开';

	/// zh-CN: '这个房间没有实时聊天'
	String get chatUnsupported => '这个房间没有实时聊天';

	/// zh-CN: '聊天没连上'
	String get chatFailedTitle => '聊天没连上';

	/// zh-CN: '系统'
	String get system => '系统';

	/// zh-CN: '已定时 · 剩余 {time}'
	String sleepRemaining({required Object time}) => '已定时 · 剩余 ${time}';

	/// zh-CN: '进入全屏'
	String get fullscreenOn => '进入全屏';

	/// zh-CN: '退出全屏'
	String get fullscreenOff => '退出全屏';

	/// zh-CN: '无法进入全屏'
	String get fullscreenFailed => '无法进入全屏';

	/// zh-CN: '锁定控件'
	String get lockControls => '锁定控件';

	/// zh-CN: '解锁控件'
	String get unlockControls => '解锁控件';

	/// zh-CN: '聊天'
	String get chatTitle => '聊天';

	/// zh-CN: '这个房间只能查看消息'
	String get chatViewOnly => '这个房间只能查看消息';

	/// zh-CN: '已开始投屏'
	String get castStarted => '已开始投屏';

	/// zh-CN: '投屏失败，设备可能无法访问这条线路'
	String get castFailed => '投屏失败，设备可能无法访问这条线路';

	/// zh-CN: '返回直播间'
	String get backToRoom => '返回直播间';

	/// zh-CN: '正在打开房间'
	String get openingRoom => '正在打开房间';

	/// zh-CN: '播放失败'
	String get playbackFailed => '播放失败';

	/// zh-CN: '缓冲中'
	String get buffering => '缓冲中';

	/// zh-CN: '正在连接直播流'
	String get connecting => '正在连接直播流';

	/// zh-CN: '时间有点长，线路可能不稳定'
	String get slowReason => '时间有点长，线路可能不稳定';

	/// zh-CN: '已暂停'
	String get paused => '已暂停';

	/// zh-CN: '回放已结束'
	String get replayEnded => '回放已结束';

	/// zh-CN: '该直播间已被封禁'
	String get banned => '该直播间已被封禁';

	/// zh-CN: '轮播中'
	String get carousel => '轮播中';

	/// zh-CN: '主播暂时不在，平台正在播放轮播内容'
	String get carouselReason => '主播暂时不在，平台正在播放轮播内容';

	/// zh-CN: '主播暂时不在'
	String get offlineTitle => '主播暂时不在';

	/// zh-CN: '开播后这里会看到直播画面'
	String get offlineReason => '开播后这里会看到直播画面';

	/// zh-CN: '房间信息加载失败'
	String get detailFailed => '房间信息加载失败';

	/// zh-CN: '进入直播间'
	String get openRoom => '进入直播间';

	/// zh-CN: '复制昵称'
	String get copyName => '复制昵称';

	/// zh-CN: '复制房间链接'
	String get copyLink => '复制房间链接';

	/// zh-CN: '链接已复制'
	String get linkCopied => '链接已复制';

	/// zh-CN: '录制'
	String get record => '录制';

	/// zh-CN: '开始录制'
	String get startRecording => '开始录制';

	/// zh-CN: '停止录制'
	String get stopRecording => '停止录制';

	/// zh-CN: '开始录制'
	String get recordStarted => '开始录制';

	/// zh-CN: '录制已停止'
	String get recordStopped => '录制已停止';

	/// zh-CN: '录制'
	String get tabRecording => '录制';

	/// zh-CN: '该直播间的录像 · {count}'
	String roomRecordTakes({required Object count}) => '该直播间的录像 · ${count}';

	/// zh-CN: '共 {size}'
	String roomRecordTakesTotalSize({required Object size}) => '共 ${size}';

	/// zh-CN: '{time} 开播'
	String startedAtShort({required Object time}) => '${time} 开播';

	/// zh-CN: '还没有已保存的录像'
	String get roomRecordTakesEmpty => '还没有已保存的录像';

	/// zh-CN: '开播自动录'
	String get autoRecordOn => '开播自动录';

	/// zh-CN: '已打开开播检测（每 {seconds} 秒检查一次）；开播后自动录制'
	String autoRecordArmed({required Object seconds}) => '已打开开播检测（每 ${seconds} 秒检查一次）；开播后自动录制';

	/// zh-CN: '已取消开播自动录制'
	String get autoRecordRemoved => '已取消开播自动录制';

	/// zh-CN: '无法加入开播检测，请稍后重试'
	String get autoRecordFailed => '无法加入开播检测，请稍后重试';

	/// zh-CN: '直播间详情'
	String get details => '直播间详情';

	/// zh-CN: '查看直播间详情'
	String get detailsHint => '查看直播间详情';

	/// zh-CN: '公告'
	String get notice => '公告';

	/// zh-CN: '简介'
	String get introduction => '简介';

	/// zh-CN: '展开'
	String get expand => '展开';

	/// zh-CN: '收起'
	String get collapse => '收起';

	/// zh-CN: '房间号'
	String get roomNumber => '房间号';

	/// zh-CN: '链接'
	String get link => '链接';

	/// zh-CN: '复制'
	String get copy => '复制';

	/// zh-CN: '已复制'
	String get copied => '已复制';

	/// zh-CN: '之前发的'
	String get replayed => '之前发的';

	/// zh-CN: '分享'
	String get share => '分享';

	/// zh-CN: '分享失败'
	String get shareFailed => '分享失败';

	/// zh-CN: '分享口令：{code}'
	String shareCodeLine({required Object code}) => '分享口令：${code}';

	/// zh-CN: '打开APP'
	String get openApp => '打开APP';

	/// zh-CN: '打开网页'
	String get openWeb => '打开网页';

	/// zh-CN: '该平台没有提供可打开的链接'
	String get openUnavailable => '该平台没有提供可打开的链接';

	/// zh-CN: '无法打开链接'
	String get openFailed => '无法打开链接';

	/// zh-CN: '刷新房间信息'
	String get refreshRoom => '刷新房间信息';

	/// zh-CN: '弹幕操作'
	String get messageActions => '弹幕操作';

	/// zh-CN: '主播'
	String get roleAnchor => '主播';

	/// zh-CN: '房管'
	String get roleModerator => '房管';

	/// zh-CN: '官方'
	String get rolePlatform => '官方';

	/// zh-CN: '屏蔽此用户'
	String get blockUser => '屏蔽此用户';

	/// zh-CN: '屏蔽关键词…'
	String get blockKeyword => '屏蔽关键词…';

	/// zh-CN: '输入要屏蔽的关键词'
	String get blockKeywordHint => '输入要屏蔽的关键词';

	/// zh-CN: '已屏蔽该用户'
	String get userBlocked => '已屏蔽该用户';

	/// zh-CN: '等级 {level}'
	String levelBadge({required Object level}) => '等级 ${level}';

	/// zh-CN: '已屏蔽该关键词'
	String get keywordBlocked => '已屏蔽该关键词';

	/// zh-CN: '醒目留言'
	String get superChats => '醒目留言';

	/// zh-CN: '暂无醒目留言'
	String get superChatEmpty => '暂无醒目留言';

	/// zh-CN: '醒目留言加载失败'
	String get superChatFailed => '醒目留言加载失败';

	/// zh-CN: '会员'
	String get superChatCardMembership => '会员';

	/// zh-CN: '订阅'
	String get superChatCardSubscription => '订阅';

	/// zh-CN: '在线'
	String get onlineViewers => '在线';

	/// zh-CN: '热度'
	String get popularity => '热度';

	/// zh-CN: '累计观看'
	String get totalViewers => '累计观看';

	/// zh-CN: '{time} 开播'
	String startedAt({required Object time}) => '${time} 开播';

	/// zh-CN: '弹幕'
	String get danmakuList => '弹幕';

	/// zh-CN: '弹幕列表'
	String get danmakuListTitle => '弹幕列表';

	/// zh-CN: '这条录播还没有弹幕'
	String get danmakuListEmpty => '这条录播还没有弹幕';

	/// zh-CN: '屏蔽'
	String get block => '屏蔽';

	/// zh-CN: '在平台打开'
	String get openExternal => '在平台打开';

	/// zh-CN: '需要登录'
	String get restrictionNeedsLogin => '需要登录';

	/// zh-CN: '需要付费'
	String get restrictionPaid => '需要付费';

	/// zh-CN: '仅限会员'
	String get restrictionSubscribersOnly => '仅限会员';

	/// zh-CN: '私密房间'
	String get restrictionPrivate => '私密房间';

	/// zh-CN: '需要在官方 App 观看'
	String get restrictionAppOnly => '需要在官方 App 观看';

	/// zh-CN: '当前地区不可观看'
	String get restrictionRegionBlocked => '当前地区不可观看';

	/// zh-CN: '需要密码'
	String get restrictionPassword => '需要密码';

	/// zh-CN: '年龄限制'
	String get restrictionAdult => '年龄限制';

	/// zh-CN: '暂时无法播放'
	String get restrictionUnplayable => '暂时无法播放';

	/// zh-CN: '竖屏全屏'
	String get portraitFullscreen => '竖屏全屏';

	/// zh-CN: '上滑或下滑，换到隔壁的直播间'
	String get portraitSwipeHint => '上滑或下滑，换到隔壁的直播间';

	/// zh-CN: '清屏'
	String get cleanScreen => '清屏';

	/// zh-CN: '隐藏聊天浮层，专注看画面'
	String get cleanScreenDesc => '隐藏聊天浮层，专注看画面';

	/// zh-CN: '退出清屏'
	String get cleanScreenExit => '退出清屏';

	/// zh-CN: '送出'
	String get giftLineSent => '送出';

	/// zh-CN: '送给 {name}'
	String giftLineSentTo({required Object name}) => '送给 ${name}';

	/// zh-CN: '赠送'
	String get giftLineGifted => '赠送';

	/// zh-CN: '打赏'
	String get giftLineTipped => '打赏';

	/// zh-CN: '×{count}'
	String giftLineCount({required Object count}) => '×${count}';

	/// zh-CN: '×{count} 个月'
	String giftLineMonths({required Object count}) => '×${count} 个月';

	/// zh-CN: '礼物'
	String get giftLineUnnamed => '礼物';

	/// zh-CN: '礼物 {id}'
	String giftLineNumbered({required Object id}) => '礼物 ${id}';

	/// zh-CN: '{value} 元'
	String giftValueYuan({required Object value}) => '${value} 元';

	/// zh-CN: '{value} 钻石'
	String giftValueDiamond({required Object value}) => '${value} 钻石';

	/// zh-CN: '{value} 红豆'
	String giftValueRedBean({required Object value}) => '${value} 红豆';

	/// zh-CN: '{value} 点'
	String giftValuePoint({required Object value}) => '${value} 点';

	/// zh-CN: '{value} Bits'
	String giftValueBits({required Object value}) => '${value} Bits';

	/// zh-CN: '{value} Kicks'
	String giftValueKicks({required Object value}) => '${value} Kicks';

	/// zh-CN: '{value} 奶酪'
	String giftValueCheese({required Object value}) => '${value} 奶酪';

	/// zh-CN: '{value} 星气球'
	String giftValueStarBalloon({required Object value}) => '${value} 星气球';

	/// zh-CN: '{value} 抖币'
	String giftValueDouyinCoin({required Object value}) => '${value} 抖币';

	/// zh-CN: '{value} 六币'
	String giftValueSixCoin({required Object value}) => '${value} 六币';

	/// zh-CN: '{value} AC币'
	String giftValueAcCoin({required Object value}) => '${value} AC币';

	/// zh-CN: '{value} 星币'
	String giftValueStarCoin({required Object value}) => '${value} 星币';

	/// zh-CN: '{value} 爱心'
	String giftValueHeart({required Object value}) => '${value} 爱心';

	/// zh-CN: '{value} 音符'
	String giftValueNote({required Object value}) => '${value} 音符';

	/// zh-CN: '收起聊天'
	String get collapseChat => '收起聊天';

	/// zh-CN: '展开聊天'
	String get expandChat => '展开聊天';

	/// zh-CN: '剧院模式'
	String get theaterOn => '剧院模式';

	/// zh-CN: '退出剧院模式'
	String get theaterOff => '退出剧院模式';

	/// zh-CN: '渲染'
	String get statsRenderer => '渲染';

	/// zh-CN: '进程'
	String get statsProcess => '进程';

	/// zh-CN: '快捷键'
	String get shortcutsHelp => '快捷键';

	/// zh-CN: '当前画面可用的按键'
	String get shortcutsHint => '当前画面可用的按键';

	/// zh-CN: '播放 / 暂停'
	String get shortcutPlayPause => '播放 / 暂停';

	/// zh-CN: '全屏 / 退出全屏'
	String get shortcutFullscreen => '全屏 / 退出全屏';

	/// zh-CN: '系统全屏'
	String get shortcutSystemFullscreen => '系统全屏';

	/// zh-CN: '退出全屏，或离开房间'
	String get shortcutLeave => '退出全屏，或离开房间';

	/// zh-CN: '增大音量'
	String get shortcutVolumeUp => '增大音量';

	/// zh-CN: '减小音量'
	String get shortcutVolumeDown => '减小音量';

	/// zh-CN: '静音 / 取消静音'
	String get shortcutMute => '静音 / 取消静音';

	/// zh-CN: '空格'
	String get keySpace => '空格';

	/// zh-CN: 'Esc'
	String get keyEscape => 'Esc';

	/// zh-CN: '切换直播间'
	String get switchRoom => '切换直播间';

	/// zh-CN: '关注在播'
	String get switchOnAir => '关注在播';

	/// zh-CN: '来源列表'
	String get switchSource => '来源列表';

	/// zh-CN: '搜索'
	String get switchSearch => '搜索';

	/// zh-CN: '播放统计'
	String get stats => '播放统计';

	/// zh-CN: '观看'
	String get statViewers => '观看';

	/// zh-CN: '停靠：'
	String get panelStops => '停靠：';

	/// zh-CN: '拉穿最低档进竖屏全屏'
	String get panelStopsHint => '拉穿最低档进竖屏全屏';

	/// zh-CN: '已播'
	String get statWatched => '已播';

	/// zh-CN: '开播时间'
	String get startTime => '开播时间';

	/// zh-CN: '标题'
	String get titleLabel => '标题';

	/// zh-CN: '观看时长'
	String get watchDuration => '观看时长';

	/// zh-CN: '没有可切换的直播间'
	String get switchEmpty => '没有可切换的直播间';

	/// zh-CN: '直播中'
	String get switchLive => '直播中';

	/// zh-CN: '粉丝'
	String get followers => '粉丝';

	/// zh-CN: '切换为网格'
	String get switchShowGrid => '切换为网格';

	/// zh-CN: '切换为列表'
	String get switchShowList => '切换为列表';

	/// zh-CN: '刷新关注'
	String get switchRefreshFollows => '刷新关注';

	/// zh-CN: '刷新关注中 {done}/{total}'
	String switchRefreshingFollows({required Object done, required Object total}) => '刷新关注中 ${done}/${total}';

	/// zh-CN: '全平台搜索'
	String get switchSearchAllPlatforms => '全平台搜索';

	/// zh-CN: '筛选列表，或回车搜索全平台直播间'
	String get switchFilterHint => '筛选列表，或回车搜索全平台直播间';

	/// zh-CN: '在全平台搜索「{query}」'
	String switchSearchEmptyAction({required Object query}) => '在全平台搜索「${query}」';

	/// zh-CN: '正在观看 {name} · {title}'
	String switchWatching({required Object name, required Object title}) => '正在观看 ${name} · ${title}';

	/// zh-CN: '平台拒绝了存下的 Cookie，已改为匿名继续；请到账号页重新填写'
	String get cookieRefused => '平台拒绝了存下的 Cookie，已改为匿名继续；请到账号页重新填写';

	/// zh-CN: '当前以访客身份连接，B 站弹幕不会显示完整昵称'
	String get bilibiliGuestNames => '当前以访客身份连接，B 站弹幕不会显示完整昵称';

	/// zh-CN: 'B 站登录似乎已失效：昵称全部被打码，请重新登录'
	String get bilibiliLoginExpired => 'B 站登录似乎已失效：昵称全部被打码，请重新登录';

	/// zh-CN: '弹幕连接失败（{reason}），直播画面不受影响'
	String danmakuConnectFailed({required Object reason}) => '弹幕连接失败（${reason}），直播画面不受影响';

	/// zh-CN: '弹幕连接失败，直播画面不受影响'
	String get danmakuConnectFailedToast => '弹幕连接失败，直播画面不受影响';

	/// zh-CN: '登录用的 Cookie 似乎已失效，弹幕没连上；请到账号页重新填写'
	String get chatCookieExpired => '登录用的 Cookie 似乎已失效，弹幕没连上；请到账号页重新填写';

	/// zh-CN: '当前房间不可看，已自动换到 {name} 的直播间'
	String autoRoomSwitched({required Object name}) => '当前房间不可看，已自动换到 ${name} 的直播间';

	/// zh-CN: '关注列表里没有能自动换的直播间了'
	String get autoRoomSwitchStopped => '关注列表里没有能自动换的直播间了';

	/// zh-CN: '醒目留言'
	String get tabSuperChats => '醒目留言';

	/// zh-CN: '屏蔽'
	String get tabShield => '屏蔽';

	/// zh-CN: '以下为新消息'
	String get newMessagesBelow => '以下为新消息';

	/// zh-CN: '{count} 条新消息'
	String newMessagesCount({required Object count}) => '${count} 条新消息';

	/// zh-CN: '回放打开失败'
	String get replayOpenFailed => '回放打开失败';

	/// zh-CN: '看回放'
	String get replayOpen => '看回放';

	/// zh-CN: '回放目录'
	String get replayCatalog => '回放目录';

	/// zh-CN: '回放合集'
	String get replayCollections => '回放合集';

	/// zh-CN: '还没有回放'
	String get replayEmpty => '还没有回放';

	/// zh-CN: '回放加载失败'
	String get replayFailed => '回放加载失败';

	/// zh-CN: '画质'
	String get replayQuality => '画质';

	/// zh-CN: '分段'
	String get replayParts => '分段';

	/// zh-CN: '收起/展开聊天栏'
	String get shortcutChatColumn => '收起/展开聊天栏';

	/// zh-CN: '弹幕'
	String get danmakuChip => '弹幕';

	/// zh-CN: '弹幕 关'
	String get danmakuChipOff => '弹幕 关';

	/// zh-CN: '切换为滚动弹幕'
	String get danmakuToOverlay => '切换为滚动弹幕';

	/// zh-CN: '切换为列表弹幕'
	String get danmakuToBottom => '切换为列表弹幕';

	/// zh-CN: 'TA 的视频'
	String get anchorVideos => 'TA 的视频';

	/// zh-CN: '所属分区'
	String get areaEntry => '所属分区';

	/// zh-CN: '查看 TA 在本平台的视频'
	String get anchorVideosHint => '查看 TA 在本平台的视频';

	/// zh-CN: '打开该分区的直播间'
	String get areaHint => '打开该分区的直播间';

	/// zh-CN: '该主播暂时没有可看的视频'
	String get anchorVideosUnavailable => '该主播暂时没有可看的视频';

	/// zh-CN: '没能找到这个分类'
	String get areaUnavailable => '没能找到这个分类';

	/// zh-CN: '回放需要登录后才能看到完整内容，可以先去登录。'
	String get replayLoginHint => '回放需要登录后才能看到完整内容，可以先去登录。';

	/// zh-CN: '去登录'
	String get replayLoginAction => '去登录';

	/// zh-CN: '清晰度'
	String get recordLabelQuality => '清晰度';

	/// zh-CN: '每 {seconds} 秒检查一次'
	String recordCheckEvery({required Object seconds}) => '每 ${seconds} 秒检查一次';

	/// zh-CN: '录制文件'
	String get recordFilesPane => '录制文件';

	/// zh-CN: '这条回放的格式暂不支持下载'
	String get replayDownloadUnsupported => '这条回放的格式暂不支持下载';

	/// zh-CN: '该站点没有房间或播放能力'
	String get siteCapabilityMissing => '该站点没有房间或播放能力';

	/// zh-CN: '该房间暂时没有可播放的内容'
	String get roomUnplayable => '该房间暂时没有可播放的内容';
}

// Path: search
class Translations$search$zh_CN {
	Translations$search$zh_CN.internal(this._root);

	final Translations _root; // ignore: unused_field

	// Translations

	/// zh-CN: '搜索'
	String get idleTitle => '搜索';

	/// zh-CN: '输入关键词，搜索房间、主播或分区。'
	String get idleDescription => '输入关键词，搜索房间、主播或分区。';

	/// zh-CN: '搜索建议'
	String get suggestionsTitle => '搜索建议';

	/// zh-CN: '搜索目标'
	String get targetsLabel => '搜索目标';

	/// zh-CN: '房间'
	String get tabRooms => '房间';

	/// zh-CN: '主播'
	String get tabAnchors => '主播';

	/// zh-CN: '分区'
	String get tabAreas => '分区';

	/// zh-CN: '没有找到相关结果'
	String get noResultsTitle => '没有找到相关结果';

	/// zh-CN: '换个关键词，或切换到其他搜索目标。'
	String get noResultsDescription => '换个关键词，或切换到其他搜索目标。';

	/// zh-CN: '换个关键词'
	String get newSearch => '换个关键词';

	/// zh-CN: '没有正在直播的结果'
	String get noLiveResultsTitle => '没有正在直播的结果';

	/// zh-CN: '离线结果已隐藏；可以显示离线直播间。'
	String get noLiveResultsDescription => '离线结果已隐藏；可以显示离线直播间。';

	/// zh-CN: '请输入搜索关键词'
	String get inputRequired => '请输入搜索关键词';

	/// zh-CN: '该平台不支持搜索'
	String get unsupportedTitle => '该平台不支持搜索';

	/// zh-CN: '请切换到其他平台再试。'
	String get unsupportedDescription => '请切换到其他平台再试。';

	/// zh-CN: '直播中'
	String get liveBadge => '直播中';

	/// zh-CN: '未开播'
	String get offlineBadge => '未开播';

	/// zh-CN: '全部'
	String get scopeAll => '全部';

	/// zh-CN: '搜索历史'
	String get historyTitle => '搜索历史';

	/// zh-CN: '清空'
	String get clearHistory => '清空';

	/// zh-CN: '网页搜索'
	String get webSearch => '网页搜索';

	/// zh-CN: '网页搜索'
	String get webSearchTitle => '网页搜索';

	/// zh-CN: '该平台没有网页搜索'
	String get webSearchUnavailable => '该平台没有网页搜索';

	/// zh-CN: '当前平台不支持内嵌网页'
	String get webSearchUnsupportedTitle => '当前平台不支持内嵌网页';

	/// zh-CN: '可以在系统浏览器中打开这个搜索页。'
	String get webSearchUnsupportedDescription => '可以在系统浏览器中打开这个搜索页。';

	/// zh-CN: '在浏览器中打开'
	String get webSearchOpenExternal => '在浏览器中打开';

	/// zh-CN: '无法打开系统浏览器'
	String get webSearchExternalFailed => '无法打开系统浏览器';

	/// zh-CN: '页面加载失败'
	String get webSearchFailed => '页面加载失败';

	/// zh-CN: '搜索失败'
	String get searchFailed => '搜索失败';

	/// zh-CN: '该平台不支持站内搜索'
	String get noCapability => '该平台不支持站内搜索';

	/// zh-CN: '该平台不支持这类搜索结果'
	String get targetUnsupported => '该平台不支持这类搜索结果';

	/// zh-CN: '搜索超时，请稍后重试'
	String get timedOut => '搜索超时，请稍后重试';

	/// zh-CN: '所有平台都搜索失败，请检查网络后重试'
	String get everyPlatformFailed => '所有平台都搜索失败，请检查网络后重试';

	/// zh-CN: '排序'
	String get sort => '排序';

	/// zh-CN: '综合：直播→观众→粉丝'
	String get sortSmart => '综合：直播→观众→粉丝';

	/// zh-CN: '平台优先：按主页顺序'
	String get sortPlatform => '平台优先：按主页顺序';

	/// zh-CN: '观众优先'
	String get sortAudience => '观众优先';

	/// zh-CN: '粉丝优先'
	String get sortFollowers => '粉丝优先';

	/// zh-CN: '包含未开播'
	String get includeOffline => '包含未开播';

	/// zh-CN: '筛选'
	String get filterTitle => '筛选';

	/// zh-CN: '重置'
	String get filterReset => '重置';

	/// zh-CN: '检测到直播间链接'
	String get linkDetected => '检测到直播间链接';

	/// zh-CN: '打开直播间'
	String get linkOpen => '打开直播间';

	/// zh-CN: '没有解析到直播间'
	String get linkFailed => '没有解析到直播间';

	/// zh-CN: '搜索范围'
	String get scopeTitle => '搜索范围';

	/// zh-CN: '“全部”会同时搜索勾选的平台；至少保留一个。'
	String get scopeHint => '“全部”会同时搜索勾选的平台；至少保留一个。';

	/// zh-CN: '国内平台'
	String get scopeDomestic => '国内平台';

	/// zh-CN: '海外平台'
	String get scopeOverseas => '海外平台';

	/// zh-CN: '仅国内'
	String get scopeDomesticOnly => '仅国内';

	/// zh-CN: '全选'
	String get scopeSelectAll => '全选';

	/// zh-CN: '完成'
	String get scopeApply => '完成';

	/// zh-CN: '{site: String}：只能搜到正在直播的房间。'
	String coverageLiveOnly({required String site}) => '${site}：只能搜到正在直播的房间。';

	/// zh-CN: '{site: String}：能搜到直播中和部分未开播的房间，可用“包含未开播”筛选。'
	String coverageLiveAndOffline({required String site}) => '${site}：能搜到直播中和部分未开播的房间，可用“包含未开播”筛选。';

	/// zh-CN: '{site: String}：只能用频道链接或频道号查找，能查到未开播的频道，不支持昵称和关键词。'
	String coverageChannelLookup({required String site}) => '${site}：只能用频道链接或频道号查找，能查到未开播的频道，不支持昵称和关键词。';

	/// zh-CN: '{site: String}：只能用房间号或直播链接查找，不支持昵称搜索。'
	String coverageRoomLookup({required String site}) => '${site}：只能用房间号或直播链接查找，不支持昵称搜索。';

	/// zh-CN: '{site: String}：输入号码或粘贴链接可精确查找；其他关键词只在平台当前推荐的直播里按昵称筛选，搜不到未开播的主播。'
	String coverageShowcaseSnapshot({required String site}) => '${site}：输入号码或粘贴链接可精确查找；其他关键词只在平台当前推荐的直播里按昵称筛选，搜不到未开播的主播。';

	/// zh-CN: '{site: String}：搜索本机已导入的频道。'
	String coverageLocalChannels({required String site}) => '${site}：搜索本机已导入的频道。';

	/// zh-CN: '{site: String}：暂不支持搜索，可从热门、分区进入，或粘贴直播链接。'
	String coverageUnavailable({required String site}) => '${site}：暂不支持搜索，可从热门、分区进入，或粘贴直播链接。';

	/// zh-CN: '部分平台没有返回结果'
	String get partialFailureTitle => '部分平台没有返回结果';

	/// zh-CN: '这些平台可能被网络或代理拦住了：{platforms: String}'
	String partialFailureDescription({required String platforms}) => '这些平台可能被网络或代理拦住了：${platforms}';

	/// zh-CN: '重试'
	String get partialFailureRetry => '重试';

	/// zh-CN: '调整范围'
	String get partialFailureScope => '调整范围';

	/// zh-CN: '缺少内嵌网页组件'
	String get webView2MissingTitle => '缺少内嵌网页组件';

	/// zh-CN: '当前 Windows 没有 WebView2，网页搜索可以改用系统浏览器，或先安装 WebView2。'
	String get webView2MissingBody => '当前 Windows 没有 WebView2，网页搜索可以改用系统浏览器，或先安装 WebView2。';

	/// zh-CN: '下载 WebView2'
	String get webView2Download => '下载 WebView2';

	/// zh-CN: '打开网页版'
	String get webVersion => '打开网页版';

	/// zh-CN: '这里没有内置列表'
	String get webVersionTitle => '这里没有内置列表';

	/// zh-CN: '可以在应用内打开该平台的网页版查看直播间。'
	String get webVersionDescription => '可以在应用内打开该平台的网页版查看直播间。';

	/// zh-CN: '只能搜到正在直播的房间'
	String get coverageShortLiveOnly => '只能搜到正在直播的房间';

	/// zh-CN: '能搜到直播中和部分未开播的房间'
	String get coverageShortLiveAndOffline => '能搜到直播中和部分未开播的房间';

	/// zh-CN: '只能用频道链接或频道号查找'
	String get coverageShortChannelLookup => '只能用频道链接或频道号查找';

	/// zh-CN: '只能用房间号或直播链接查找'
	String get coverageShortRoomLookup => '只能用房间号或直播链接查找';

	/// zh-CN: '只在平台当前推荐的直播里按昵称筛选'
	String get coverageShortShowcase => '只在平台当前推荐的直播里按昵称筛选';

	/// zh-CN: '搜索本机已导入的频道'
	String get coverageShortLocal => '搜索本机已导入的频道';

	/// zh-CN: '暂不支持搜索'
	String get coverageShortUnavailable => '暂不支持搜索';

	/// zh-CN: '快手：游客搜索可能受限；可在平台账号中登录后重试，或粘贴官方分享链接直接打开直播间。'
	String get noteKuaishou => '快手：游客搜索可能受限；可在平台账号中登录后重试，或粘贴官方分享链接直接打开直播间。';

	/// zh-CN: '游客搜索可能受限；支持官方分享短链，可登录后重试'
	String get noteKuaishouShort => '游客搜索可能受限；支持官方分享短链，可登录后重试';

	/// zh-CN: 'AcFun：搜索作者，包含直播中和未开播作者；进入房间时重新确认开播状态，粉丝数不代表在线人数。'
	String get noteAcfun => 'AcFun：搜索作者，包含直播中和未开播作者；进入房间时重新确认开播状态，粉丝数不代表在线人数。';

	/// zh-CN: '能搜到直播中和未开播的作者'
	String get noteAcfunShort => '能搜到直播中和未开播的作者';

	/// zh-CN: 'TwitCasting：关键词只能搜到正在直播的频道；粘贴频道链接可查到未开播的频道。'
	String get noteTwitcasting => 'TwitCasting：关键词只能搜到正在直播的频道；粘贴频道链接可查到未开播的频道。';

	/// zh-CN: '关键词只能搜到正在直播的频道'
	String get noteTwitcastingShort => '关键词只能搜到正在直播的频道';

	/// zh-CN: '克拉克拉：可按昵称搜索主播，也可输入主播 UID 或粘贴主页、直播分享链接；开播状态进入直播间后确认。'
	String get noteKilakila => '克拉克拉：可按昵称搜索主播，也可输入主播 UID 或粘贴主页、直播分享链接；开播状态进入直播间后确认。';

	/// zh-CN: '可按昵称、UID 或链接查找主播'
	String get noteKilakilaShort => '可按昵称、UID 或链接查找主播';

	/// zh-CN: '微博：输入场次号或粘贴直播链接可精确查找；其他关键词只在当前推荐的直播里按昵称筛选，开播状态进入后确认。'
	String get noteWeibo => '微博：输入场次号或粘贴直播链接可精确查找；其他关键词只在当前推荐的直播里按昵称筛选，开播状态进入后确认。';

	/// zh-CN: '只能用场次号或直播链接精确查找'
	String get noteWeiboShort => '只能用场次号或直播链接精确查找';

	/// zh-CN: 'YouTube：关键词只能搜到正在直播的频道；粘贴频道链接、@名称或视频链接可查到未开播的频道。'
	String get noteYoutube => 'YouTube：关键词只能搜到正在直播的频道；粘贴频道链接、@名称或视频链接可查到未开播的频道。';

	/// zh-CN: '关键词只能搜到正在直播的频道'
	String get noteYoutubeShort => '关键词只能搜到正在直播的频道';

	/// zh-CN: '主播'
	String get scopeTagAnchors => '主播';

	/// zh-CN: '网页'
	String get scopeTagWeb => '网页';

	/// zh-CN: '“主播”：能搜主播；“网页”：能打开平台的网页搜索。'
	String get scopeTagsHint => '“主播”：能搜主播；“网页”：能打开平台的网页搜索。';

	/// zh-CN: '同时搜索 {count: String} 个平台，各平台能搜到的范围不同，点此查看。'
	String scopeSummary({required String count}) => '同时搜索 ${count} 个平台，各平台能搜到的范围不同，点此查看。';

	/// zh-CN: '同时搜索 {count: String} 个平台（共 {total: String} 个，已排除 {excluded: String} 个），点此查看或修改。'
	String scopeSummaryExcluded({required String count, required String total, required String excluded}) => '同时搜索 ${count} 个平台（共 ${total} 个，已排除 ${excluded} 个），点此查看或修改。';

	/// zh-CN: '{site: String} 不支持主播搜索，请切换到“直播间”。'
	String anchorUnsupported({required String site}) => '${site} 不支持主播搜索，请切换到“直播间”。';

	/// zh-CN: '主播搜索支持：{sites: String}。'
	String anchorPlatforms({required String sites}) => '主播搜索支持：${sites}。';

	/// zh-CN: '链接无效或站点还没有网页版，稍后再试。'
	String get webSearchUnavailableDesc => '链接无效或站点还没有网页版，稍后再试。';
}

// Path: settings
class Translations$settings$zh_CN {
	Translations$settings$zh_CN.internal(this._root);

	final Translations _root; // ignore: unused_field

	// Translations

	/// zh-CN: '浏览与窗口'
	String get navGeneral => '浏览与窗口';

	/// zh-CN: '个性化'
	String get navPersonalization => '个性化';

	/// zh-CN: '直播'
	String get navLive => '直播';

	/// zh-CN: '直播资源'
	String get navLiveSources => '直播资源';

	/// zh-CN: '播放偏好'
	String get navPlaybackPreferences => '播放偏好';

	/// zh-CN: '系统'
	String get navSystem => '系统';

	/// zh-CN: '数据与缓存'
	String get navDataCache => '数据与缓存';

	/// zh-CN: '外观'
	String get navAppearance => '外观';

	/// zh-CN: '播放'
	String get navPlayback => '播放';

	/// zh-CN: '站点'
	String get navSites => '站点';

	/// zh-CN: '节目单与更新'
	String get navIptv => '节目单与更新';

	/// zh-CN: '账号与清晰度'
	String get navVod => '账号与清晰度';

	/// zh-CN: '观看数据'
	String get navData => '观看数据';

	/// zh-CN: '备份与恢复'
	String get navBackup => '备份与恢复';

	/// zh-CN: '版本与许可'
	String get navAbout => '版本与许可';

	/// zh-CN: '浏览'
	String get navBrowsing => '浏览';

	/// zh-CN: '窗口设置'
	String get navWindow => '窗口设置';

	/// zh-CN: '启动与退出'
	String get navStartup => '启动与退出';

	/// zh-CN: '账号管理'
	String get navAccounts => '账号管理';

	/// zh-CN: '主题与颜色'
	String get navTheme => '主题与颜色';

	/// zh-CN: '字体与字号'
	String get navTypography => '字体与字号';

	/// zh-CN: '画质与声音'
	String get qualityAudioTitle => '画质与声音';

	/// zh-CN: '默认清晰度、音量与后台播放。'
	String get qualityAudioDescription => '默认清晰度、音量与后台播放。';

	/// zh-CN: '内核高级参数'
	String get kernelAdvancedTitle => '内核高级参数';

	/// zh-CN: '输出、同步与解码高级项，仅 mpv。'
	String get kernelAdvancedDescription => '输出、同步与解码高级项，仅 mpv。';

	/// zh-CN: 'Better Player 高级设置'
	String get betterPlayerAdvanced => 'Better Player 高级设置';

	/// zh-CN: '缓冲、缓存与画面旋转，Better Player 内核的选项。'
	String get betterPlayerAdvancedDescription => '缓冲、缓存与画面旋转，Better Player 内核的选项。';

	/// zh-CN: '更改对之后打开的视频生效；画面旋转在重新进入模块后应用。'
	String get betterPlayerAdvancedNote => '更改对之后打开的视频生效；画面旋转在重新进入模块后应用。';

	/// zh-CN: '缓冲策略'
	String get betterPlayerBuffering => '缓冲策略';

	/// zh-CN: '起播与卡顿后预缓冲的时长：低延迟更快出画，大缓冲更抗网络抖动。'
	String get betterPlayerBufferingDesc => '起播与卡顿后预缓冲的时长：低延迟更快出画，大缓冲更抗网络抖动。';

	/// zh-CN: '标准'
	String get betterPlayerBufferingStandard => '标准';

	/// zh-CN: '低延迟'
	String get betterPlayerBufferingLowLatency => '低延迟';

	/// zh-CN: '大缓冲'
	String get betterPlayerBufferingLarge => '大缓冲';

	/// zh-CN: '视频缓存'
	String get betterPlayerCache => '视频缓存';

	/// zh-CN: '缓存看过的在线视频分片，重看与拖回不再重新下载。'
	String get betterPlayerCacheDesc => '缓存看过的在线视频分片，重看与拖回不再重新下载。';

	/// zh-CN: '画面旋转'
	String get betterPlayerRotation => '画面旋转';

	/// zh-CN: '修正画面方向颠倒的源。'
	String get betterPlayerRotationDesc => '修正画面方向颠倒的源。';

	/// zh-CN: 'WebDAV 网盘'
	String get webdavSyncTitle => 'WebDAV 网盘';

	/// zh-CN: '多个 WebDAV 账号的文件管理与备份。'
	String get webdavSyncDescription => '多个 WebDAV 账号的文件管理与备份。';

	/// zh-CN: '关闭与退出'
	String get closeExitGroup => '关闭与退出';

	/// zh-CN: '画质'
	String get navQuality => '画质';

	/// zh-CN: '音频与音量'
	String get navAudio => '音频与音量';

	/// zh-CN: '画面与浮窗'
	String get navPicture => '画面与浮窗';

	/// zh-CN: '小窗与画中画'
	String get navFloatingWindow => '小窗与画中画';

	/// zh-CN: '关于'
	String get groupAbout => '关于';

	/// zh-CN: '浏览、窗口与启动设置。'
	String get generalDescription => '浏览、窗口与启动设置。';

	/// zh-CN: '主题、字体与配色。'
	String get appearanceDescription => '主题、字体与配色。';

	/// zh-CN: '主题、外观、背景与导航。'
	String get personalizationDescription => '主题、外观、背景与导航。';

	/// zh-CN: '直播资源、弹幕与录制。'
	String get liveSettingsDescription => '直播资源、弹幕与录制。';

	/// zh-CN: '平台、账号与自动刷新。'
	String get liveSourcesDescription => '平台、账号与自动刷新。';

	/// zh-CN: '播放偏好与播放器内核。'
	String get playbackSettingsDescription => '播放偏好与播放器内核。';

	/// zh-CN: '浏览、网络、诊断、数据与备份。'
	String get systemDescription => '浏览、网络、诊断、数据与备份。';

	/// zh-CN: '观看数据与封面缓存。'
	String get dataCacheDescription => '观看数据与封面缓存。';

	/// zh-CN: '选择要应用的主题'
	String get personalizationChooseTheme => '选择要应用的主题';

	/// zh-CN: '平台显示、账号、标签与各平台设置。'
	String get sitesDescription => '平台显示、账号、标签与各平台设置。';

	/// zh-CN: '节目单自动更新与来源同步。'
	String get iptvDescription => '节目单自动更新与来源同步。';

	/// zh-CN: 'B 站账号、默认清晰度与站点行为。'
	String get vodDescription => 'B 站账号、默认清晰度与站点行为。';

	/// zh-CN: '直播观看历史与关注数据。'
	String get dataDescription => '直播观看历史与关注数据。';

	/// zh-CN: '本地备份、恢复与 WebDAV 同步。'
	String get backupDescription => '本地备份、恢复与 WebDAV 同步。';

	/// zh-CN: '版本、开源许可与项目链接。'
	String get aboutDescription => '版本、开源许可与项目链接。';

	/// zh-CN: '卡片、列表与观众指标的显示。'
	String get browsingPageDescription => '卡片、列表与观众指标的显示。';

	/// zh-CN: '标题栏、房间窗口、尺寸与刷新率。'
	String get windowPageDescription => '标题栏、房间窗口、尺寸与刷新率。';

	/// zh-CN: '开机启动、启动动画与定时关机。'
	String get startupPageDescription => '开机启动、启动动画与定时关机。';

	/// zh-CN: '各平台账号与授权。'
	String get accountsPageDescription => '各平台账号与授权。';

	/// zh-CN: '主题模式、配色与字体字号。'
	String get themePageDescription => '主题模式、配色与字体字号。';

	/// zh-CN: '字体、文本缩放与各级字号。'
	String get typographyPageDescription => '字体、文本缩放与各级字号。';

	/// zh-CN: '默认音量、静音与后台音频。'
	String get audioPageDescription => '默认音量、静音与后台音频。';

	/// zh-CN: '画面比例、悬浮窗与画中画。'
	String get picturePageDescription => '画面比例、悬浮窗与画中画。';

	/// zh-CN: '播放画面'
	String get sharedPictureEntry => '播放画面';

	/// zh-CN: '本模块播放器会遵守的声音项。'
	String get sharedSoundEntryDesc => '本模块播放器会遵守的声音项。';

	/// zh-CN: '声音与后台'
	String get sharedSoundEntry => '声音与后台';

	/// zh-CN: '本模块播放器会遵守的画面项。'
	String get sharedPictureEntryDesc => '本模块播放器会遵守的画面项。';

	/// zh-CN: '悬浮窗与画中画的大小、位置与置顶。'
	String get floatingWindowPageDescription => '悬浮窗与画中画的大小、位置与置顶。';

	/// zh-CN: '画面显示'
	String get pictureDisplayGroup => '画面显示';

	/// zh-CN: '应用内悬浮窗'
	String get floatWindowGroup => '应用内悬浮窗';

	/// zh-CN: '系统画中画'
	String get pipGroup => '系统画中画';

	/// zh-CN: '外观'
	String get appearance => '外观';

	/// zh-CN: '主题'
	String get themeMode => '主题';

	/// zh-CN: '跟随系统'
	String get themeModeSystem => '跟随系统';

	/// zh-CN: '浅色'
	String get themeModeLight => '浅色';

	/// zh-CN: '深色'
	String get themeModeDark => '深色';

	/// zh-CN: '跟随背景明暗'
	String get followBackgroundTone => '跟随背景明暗';

	/// zh-CN: '有背景时按壁纸明暗自动选深浅色。'
	String get followBackgroundToneDescription => '有背景时按壁纸明暗自动选深浅色。';

	/// zh-CN: '语言'
	String get language => '语言';

	/// zh-CN: '关于'
	String get about => '关于';

	/// zh-CN: '显示'
	String get refreshRateGroup => '显示';

	/// zh-CN: '刷新率'
	String get refreshRateDisplay => '刷新率';

	/// zh-CN: '重新读取刷新率'
	String get refreshRateRefresh => '重新读取刷新率';

	/// zh-CN: '当前 {current} · 最高 {max}'
	String refreshRateCurrentMax({required Object current, required Object max}) => '当前 ${current} · 最高 ${max}';

	/// zh-CN: '未知'
	String get refreshRateUnknown => '未知';

	/// zh-CN: '低电量模式'
	String get refreshRateLowPower => '低电量模式';

	/// zh-CN: '刷新率模式'
	String get refreshRateMode => '刷新率模式';

	/// zh-CN: '节能跟随系统；均衡仅操作时升频；性能始终最高。'
	String get refreshRateModeDesc => '节能跟随系统；均衡仅操作时升频；性能始终最高。';

	/// zh-CN: '节能'
	String get refreshRatePowerSaving => '节能';

	/// zh-CN: '均衡（交互自适应）'
	String get refreshRateBalanced => '均衡（交互自适应）';

	/// zh-CN: '性能（最高刷新率）'
	String get refreshRatePerformance => '性能（最高刷新率）';

	/// zh-CN: '此平台只支持读取刷新率'
	String get refreshRateReadOnly => '此平台只支持读取刷新率';

	/// zh-CN: '系统未开放接口，显示实际值。'
	String get refreshRateReadOnlyDesc => '系统未开放接口，显示实际值。';

	/// zh-CN: '播放时匹配视频帧率'
	String get refreshRateMatchVideo => '播放时匹配视频帧率';

	/// zh-CN: '取帧率的整数倍，画面更匀。'
	String get refreshRateMatchVideoDesc => '取帧率的整数倍，画面更匀。';

	/// zh-CN: '这台设备只有 {rate} Hz，用不上'
	String refreshRateMatchVideoSingle({required Object rate}) => '这台设备只有 ${rate} Hz，用不上';

	/// zh-CN: '此设备的系统接口不支持按视频内容切换刷新率'
	String get refreshRateMatchVideoUnsupported => '此设备的系统接口不支持按视频内容切换刷新率';

	/// zh-CN: '启动时自动检查更新'
	String get autoCheckUpdate => '启动时自动检查更新';

	/// zh-CN: '启动时静默检查一次。'
	String get autoCheckUpdateDesc => '启动时静默检查一次。';

	/// zh-CN: '窗口尺寸'
	String get windowSize => '窗口尺寸';

	/// zh-CN: '启动时的窗口大小。'
	String get windowSizeDesc => '启动时的窗口大小。';

	/// zh-CN: '宽度'
	String get windowWidth => '宽度';

	/// zh-CN: '高度'
	String get windowHeight => '高度';

	/// zh-CN: '宽 400–16384、高 300–16384（逻辑像素）。'
	String get windowSizeRangeHint => '宽 400–16384、高 300–16384（逻辑像素）。';

	/// zh-CN: '尺寸超出范围：宽 400–16384，高 300–16384。'
	String get windowSizeOutOfRange => '尺寸超出范围：宽 400–16384，高 300–16384。';

	/// zh-CN: '窗口尺寸应用失败。'
	String get windowSizeApplyFailed => '窗口尺寸应用失败。';

	/// zh-CN: '窗口尺寸已应用。'
	String get windowSizeApplied => '窗口尺寸已应用。';

	/// zh-CN: '开机启动'
	String get startup => '开机启动';

	/// zh-CN: '登录系统后自动打开应用。'
	String get startupDesc => '登录系统后自动打开应用。';

	/// zh-CN: '开机启动设置失败'
	String get startupFailed => '开机启动设置失败';

	/// zh-CN: '启动动画'
	String get splashAnimation => '启动动画';

	/// zh-CN: '启动时先显示应用标记。'
	String get splashAnimationDesc => '启动时先显示应用标记。';

	/// zh-CN: '配置预览'
	String get configPreview => '配置预览';

	/// zh-CN: '当前配置的只读 JSON。'
	String get configPreviewDesc => '当前配置的只读 JSON。';

	/// zh-CN: '复制'
	String get configPreviewCopy => '复制';

	/// zh-CN: '配置已复制'
	String get configPreviewCopied => '配置已复制';

	/// zh-CN: '定时关机'
	String get autoShutdownGroup => '定时关机';

	/// zh-CN: '启用定时关机'
	String get autoShutdown => '启用定时关机';

	/// zh-CN: '倒计时结束自动退出。'
	String get autoShutdownDesc => '倒计时结束自动退出。';

	/// zh-CN: '关机倒计时'
	String get autoShutdownDuration => '关机倒计时';

	/// zh-CN: '剩余 {time}'
	String autoShutdownRemaining({required Object time}) => '剩余 ${time}';

	/// zh-CN: '{count} 分钟'
	String autoShutdownMinutes({required Object count}) => '${count} 分钟';

	/// zh-CN: '{minutes} 分钟'
	String autoShutdownPreset({required Object minutes}) => '${minutes} 分钟';

	/// zh-CN: '自定义分钟数'
	String get autoShutdownCustom => '自定义分钟数';

	/// zh-CN: '范围 1–525600 分钟。'
	String get autoShutdownRange => '范围 1–525600 分钟。';

	/// zh-CN: '请输入 1–525600 之间的分钟数。'
	String get autoShutdownInvalid => '请输入 1–525600 之间的分钟数。';

	/// zh-CN: '关机时长已设置。'
	String get autoShutdownSaved => '关机时长已设置。';

	/// zh-CN: '刷新率读取失败'
	String get refreshRateFailed => '刷新率读取失败';

	/// zh-CN: '刷新率请求未生效'
	String get refreshRateApplyFailed => '刷新率请求未生效';

	/// zh-CN: '检测到 {count} 台显示器'
	String refreshRateMultiMonitor({required Object count}) => '检测到 ${count} 台显示器';

	/// zh-CN: '刷新率读数来自当前窗口所在的那一台显示器。'
	String get refreshRateMultiMonitorDesc => '刷新率读数来自当前窗口所在的那一台显示器。';

	/// zh-CN: '平台显示'
	String get sitesDisplay => '平台显示';

	/// zh-CN: '关闭的平台从各列表里隐藏。'
	String get sitesDisplayDesc => '关闭的平台从各列表里隐藏。';

	/// zh-CN: '平台'
	String get sitesGroupCore => '平台';

	/// zh-CN: '特殊平台设置'
	String get sitesGroupPlayback => '特殊平台设置';

	/// zh-CN: '全部打开'
	String get sitesShowAll => '全部打开';

	/// zh-CN: '全部关闭'
	String get sitesHideAll => '全部关闭';

	/// zh-CN: '重置'
	String get sitesReset => '重置';

	/// zh-CN: '显示、顺序与首选平台都回到应用自带的默认。'
	String get sitesResetDesc => '显示、顺序与首选平台都回到应用自带的默认。';

	/// zh-CN: '平台'
	String get sitesGroupList => '平台';

	/// zh-CN: '版本'
	String get aboutVersion => '版本';

	/// zh-CN: '项目主页'
	String get aboutProject => '项目主页';

	/// zh-CN: '开源许可'
	String get aboutLicense => '开源许可';

	/// zh-CN: '本应用使用的开源组件。'
	String get aboutLicenseDesc => '本应用使用的开源组件。';

	/// zh-CN: '主题色'
	String get themeSeed => '主题色';

	/// zh-CN: '跟随系统取色'
	String get themeSeedSystem => '跟随系统取色';

	/// zh-CN: '用于按钮、选中态和强调色。'
	String get themeSeedDescription => '用于按钮、选中态和强调色。';

	/// zh-CN: '跟随系统动态取色'
	String get themeSeedDynamic => '跟随系统动态取色';

	/// zh-CN: '开启时由系统取色，关闭可自选。'
	String get themeSeedDynamicDescription => '开启时由系统取色，关闭可自选。';

	/// zh-CN: '动态取色'
	String get dynamicColor => '动态取色';

	/// zh-CN: '用系统壁纸或强调色生成主题。'
	String get dynamicColorDescription => '用系统壁纸或强调色生成主题。';

	/// zh-CN: '主题色'
	String get themeColorTitle => '主题色';

	/// zh-CN: '预设颜色'
	String get themeColorPresets => '预设颜色';

	/// zh-CN: '自定义颜色'
	String get themeColorCustom => '自定义颜色';

	/// zh-CN: '十六进制颜色'
	String get themeColorHex => '十六进制颜色';

	/// zh-CN: '请输入 6 位或 8 位十六进制颜色，例如 #2196F3。'
	String get themeColorHexInvalid => '请输入 6 位或 8 位十六进制颜色，例如 #2196F3。';

	/// zh-CN: '色相'
	String get themeColorHue => '色相';

	/// zh-CN: '饱和度与明度'
	String get themeColorSaturation => '饱和度与明度';

	/// zh-CN: '蓝'
	String get seedBlue => '蓝';

	/// zh-CN: '藏青'
	String get seedNavy => '藏青';

	/// zh-CN: '石墨'
	String get seedGraphite => '石墨';

	/// zh-CN: '绛红'
	String get seedOxblood => '绛红';

	/// zh-CN: '森绿'
	String get seedForest => '森绿';

	/// zh-CN: '靛蓝'
	String get seedIndigo => '靛蓝';

	/// zh-CN: '圆角'
	String get corners => '圆角';

	/// zh-CN: '标准'
	String get cornersStandard => '标准';

	/// zh-CN: '锐利'
	String get cornersSharp => '锐利';

	/// zh-CN: '柔和'
	String get cornersSoft => '柔和';

	/// zh-CN: '胶囊'
	String get cornersPill => '胶囊';

	/// zh-CN: '控件密度'
	String get density => '控件密度';

	/// zh-CN: '跟随平台'
	String get densitySystem => '跟随平台';

	/// zh-CN: '紧凑'
	String get densityCompact => '紧凑';

	/// zh-CN: '触控'
	String get densityTouch => '触控';

	/// zh-CN: '跟随系统'
	String get languageSystem => '跟随系统';

	/// zh-CN: '简体中文'
	String get languageSimplifiedChinese => '简体中文';

	/// zh-CN: 'English'
	String get languageEnglish => 'English';

	/// zh-CN: '刷新'
	String get refreshGroup => '刷新';

	/// zh-CN: '关注自动刷新'
	String get followsAutoRefresh => '关注自动刷新';

	/// zh-CN: '停留在关注页时按间隔刷新关注列表。'
	String get followsAutoRefreshDesc => '停留在关注页时按间隔刷新关注列表。';

	/// zh-CN: '当前房间不可看时自动换到下一个关注'
	String get autoRoomSwitch => '当前房间不可看时自动换到下一个关注';

	/// zh-CN: '下播或播不了时，换下一个在播关注。'
	String get autoRoomSwitchDesc => '下播或播不了时，换下一个在播关注。';

	/// zh-CN: '开播提醒'
	String get liveAlert => '开播提醒';

	/// zh-CN: '关注开播时发系统通知。'
	String get liveAlertDesc => '关注开播时发系统通知。';

	/// zh-CN: '提醒标签'
	String get liveAlertTags => '提醒标签';

	/// zh-CN: '只提醒带所选标签的关注。'
	String get liveAlertTagsDesc => '只提醒带所选标签的关注。';

	/// zh-CN: '全部关注'
	String get liveAlertTagsAll => '全部关注';

	/// zh-CN: '还没有标签；提醒将覆盖全部关注。'
	String get liveAlertTagsNone => '还没有标签；提醒将覆盖全部关注。';

	/// zh-CN: '已选 {selected} 个'
	String liveAlertTagCount({required Object selected}) => '已选 ${selected} 个';

	/// zh-CN: '{platform} 房间 {roomId}'
	String liveAlertFallbackTitle({required Object platform, required Object roomId}) => '${platform} 房间 ${roomId}';

	/// zh-CN: '{name} 正在 {platform} 直播'
	String liveAlertNotificationBody({required Object name, required Object platform}) => '${name} 正在 ${platform} 直播';

	/// zh-CN: '刷新间隔'
	String get refreshInterval => '刷新间隔';

	/// zh-CN: '网络'
	String get navNetwork => '网络';

	/// zh-CN: '应用代理'
	String get proxy => '应用代理';

	/// zh-CN: '主机'
	String get proxyHost => '主机';

	/// zh-CN: '代理服务器地址。'
	String get proxyHostDesc => '代理服务器地址。';

	/// zh-CN: '端口'
	String get proxyPort => '端口';

	/// zh-CN: '代理服务器端口。'
	String get proxyPortDesc => '代理服务器端口。';

	/// zh-CN: '端口需在 1 – 65535 之间。'
	String get proxyPortInvalid => '端口需在 1 – 65535 之间。';

	/// zh-CN: '用户名'
	String get proxyUsername => '用户名';

	/// zh-CN: '代理需要认证时填写。'
	String get proxyUsernameDesc => '代理需要认证时填写。';

	/// zh-CN: '密码'
	String get proxyPassword => '密码';

	/// zh-CN: '存在系统钥匙串，不随备份导出。'
	String get proxyPasswordDesc => '存在系统钥匙串，不随备份导出。';

	/// zh-CN: '已保存'
	String get proxyPasswordSaved => '已保存';

	/// zh-CN: '未设置'
	String get proxyPasswordNone => '未设置';

	/// zh-CN: '输入新密码以替换'
	String get proxyPasswordReplace => '输入新密码以替换';

	/// zh-CN: '清除已保存的密码'
	String get proxyPasswordClear => '清除已保存的密码';

	/// zh-CN: '清除后按无认证方式访问。'
	String get proxyPasswordClearDesc => '清除后按无认证方式访问。';

	/// zh-CN: '不使用代理'
	String get proxyModeOff => '不使用代理';

	/// zh-CN: '点播、节目单与备份的请求都直连。'
	String get proxyModeOffDesc => '点播、节目单与备份的请求都直连。';

	/// zh-CN: '跟随系统代理'
	String get proxyModeSystem => '跟随系统代理';

	/// zh-CN: '跟随系统配置的 HTTP 代理。'
	String get proxyModeSystemDesc => '跟随系统配置的 HTTP 代理。';

	/// zh-CN: '手动代理'
	String get proxyModeManual => '手动代理';

	/// zh-CN: '使用下方填写的主机与端口。'
	String get proxyModeManualDesc => '使用下方填写的主机与端口。';

	/// zh-CN: '正在检测系统代理…'
	String get proxySystemProbing => '正在检测系统代理…';

	/// zh-CN: '系统代理：{host}'
	String proxySystemResolved({required Object host}) => '系统代理：${host}';

	/// zh-CN: '未检测到系统代理，当前直连。'
	String get proxySystemNone => '未检测到系统代理，当前直连。';

	/// zh-CN: '系统代理是 PAC 脚本或非 HTTP 代理，无法自动套用；请改用手动代理。'
	String get proxySystemNotExpressible => '系统代理是 PAC 脚本或非 HTTP 代理，无法自动套用；请改用手动代理。';

	/// zh-CN: '当前平台没有可读的系统代理设置；请改用手动代理。'
	String get proxySystemUnsupported => '当前平台没有可读的系统代理设置；请改用手动代理。';

	/// zh-CN: '系统代理检测失败，当前直连。'
	String get proxySystemFailed => '系统代理检测失败，当前直连。';

	/// zh-CN: '重新检测系统代理'
	String get proxySystemRecheck => '重新检测系统代理';

	/// zh-CN: '不重启应用重新检测。'
	String get proxySystemRecheckDesc => '不重启应用重新检测。';

	/// zh-CN: 'GitHub 加速'
	String get githubMirrorTitle => 'GitHub 加速';

	/// zh-CN: '下载方式'
	String get githubMirrorMode => '下载方式';

	/// zh-CN: 'GitHub 资源的下载地址。'
	String get githubMirrorModeDesc => 'GitHub 资源的下载地址。';

	/// zh-CN: '默认（不加速）'
	String get githubMirrorOff => '默认（不加速）';

	/// zh-CN: '官方源 · 可能较慢'
	String get githubMirrorOfficial => '官方源 · 可能较慢';

	/// zh-CN: '自定义…'
	String get githubMirrorCustom => '自定义…';

	/// zh-CN: '自填镜像域名'
	String get githubMirrorCustomDetail => '自填镜像域名';

	/// zh-CN: '自定义加速域名'
	String get githubMirrorCustomDomain => '自定义加速域名';

	/// zh-CN: '以 https:// 开头，拼在原始地址前。'
	String get githubMirrorCustomDesc => '以 https:// 开头，拼在原始地址前。';

	/// zh-CN: '镜像地址'
	String get githubMirrorList => '镜像地址';

	/// zh-CN: '从远程更新'
	String get githubMirrorRefresh => '从远程更新';

	/// zh-CN: '正在获取远程镜像…'
	String get githubMirrorRefreshing => '正在获取远程镜像…';

	/// zh-CN: '尚未获取远程镜像。'
	String get githubMirrorNever => '尚未获取远程镜像。';

	/// zh-CN: '远程更新于 {time}'
	String githubMirrorUpdated({required Object time}) => '远程更新于 ${time}';

	/// zh-CN: '远程获取失败：{error}'
	String githubMirrorFailed({required Object error}) => '远程获取失败：${error}';

	/// zh-CN: '添加镜像地址'
	String get githubMirrorAdd => '添加镜像地址';

	/// zh-CN: '添加镜像地址'
	String get githubMirrorAddTitle => '添加镜像地址';

	/// zh-CN: '镜像域名，拼在原始地址前。'
	String get githubMirrorAddDesc => '镜像域名，拼在原始地址前。';

	/// zh-CN: '地址无效：需要以 https:// 开头'
	String get githubMirrorAddInvalid => '地址无效：需要以 https:// 开头';

	/// zh-CN: '没有可用的镜像地址。'
	String get githubMirrorEmpty => '没有可用的镜像地址。';

	/// zh-CN: '删除镜像地址'
	String get githubMirrorRemoveTitle => '删除镜像地址';

	/// zh-CN: '把 {url} 从列表移除。内置地址可从「恢复内置镜像」找回，自定义地址需要重新添加。'
	String githubMirrorRemoveDesc({required Object url}) => '把 ${url} 从列表移除。内置地址可从「恢复内置镜像」找回，自定义地址需要重新添加。';

	/// zh-CN: '恢复内置镜像'
	String get githubMirrorRestore => '恢复内置镜像';

	/// zh-CN: '内置'
	String get githubMirrorSourceBuiltin => '内置';

	/// zh-CN: '远程'
	String get githubMirrorSourceRemote => '远程';

	/// zh-CN: '自定义'
	String get githubMirrorSourceCustom => '自定义';

	/// zh-CN: '前缀代理'
	String get githubMirrorStrategyPrefix => '前缀代理';

	/// zh-CN: '替换 Raw 域名'
	String get githubMirrorStrategyRaw => '替换 Raw 域名';

	/// zh-CN: 'jsDelivr 路径'
	String get githubMirrorStrategyJsdelivr => 'jsDelivr 路径';

	/// zh-CN: '工具区排序'
	String get toolsOrder => '工具区排序';

	/// zh-CN: '侧栏分区线下方工具的显示顺序。'
	String get toolsOrderDesc => '侧栏分区线下方工具的显示顺序。';

	/// zh-CN: '上移'
	String get moveUp => '上移';

	/// zh-CN: '下移'
	String get moveDown => '下移';

	/// zh-CN: '弹幕屏蔽'
	String get navShield => '弹幕屏蔽';

	/// zh-CN: '关键词、用户与相似弹幕的过滤。'
	String get shieldDescription => '关键词、用户与相似弹幕的过滤。';

	/// zh-CN: '弹幕列表'
	String get danmakuList => '弹幕列表';

	/// zh-CN: '弹幕交互'
	String get danmakuInteractionGroup => '弹幕交互';

	/// zh-CN: '聊天列表'
	String get danmakuChatListGroup => '聊天列表';

	/// zh-CN: '礼物行'
	String get danmakuChatGiftLines => '礼物行';

	/// zh-CN: '在聊天列显示礼物消息行。'
	String get danmakuChatGiftLinesDesc => '在聊天列显示礼物消息行。';

	/// zh-CN: '只看值钱礼物'
	String get danmakuChatGiftsAboveTier => '只看值钱礼物';

	/// zh-CN: '廉价礼物不进聊天列。'
	String get danmakuChatGiftsAboveTierDesc => '廉价礼物不进聊天列。';

	/// zh-CN: '点按弹幕'
	String get styleTapInteraction => '点按弹幕';

	/// zh-CN: '可复制、屏蔽；关闭后只切换控制条。'
	String get styleTapInteractionDesc => '可复制、屏蔽；关闭后只切换控制条。';

	/// zh-CN: '长按弹幕'
	String get styleLongPressInteraction => '长按弹幕';

	/// zh-CN: '与点按同一菜单；关闭后长按不命中弹幕。'
	String get styleLongPressInteractionDesc => '与点按同一菜单；关闭后长按不命中弹幕。';

	/// zh-CN: '弹幕样式'
	String get danmakuStyleGroup => '弹幕样式';

	/// zh-CN: '聊天列表显示谁、显示什么、怎么排。'
	String get danmakuDisplayDescription => '聊天列表显示谁、显示什么、怎么排。';

	/// zh-CN: '真实引擎按当前设置绘制的样例。'
	String get danmakuPreviewHint => '真实引擎按当前设置绘制的样例。';

	/// zh-CN: '实时样例'
	String get danmakuPreviewSample => '实时样例';

	/// zh-CN: '弹幕样式'
	String get danmakuPreview => '弹幕样式';

	/// zh-CN: '前方高能预警'
	String get danmakuSampleLine1 => '前方高能预警';

	/// zh-CN: '这画面也太好看了吧'
	String get danmakuSampleLine2 => '这画面也太好看了吧';

	/// zh-CN: '主播的声音很治愈啊～'
	String get danmakuSampleLine3 => '主播的声音很治愈啊～';

	/// zh-CN: '233333 名场面来了'
	String get danmakuSampleLine4 => '233333 名场面来了';

	/// zh-CN: '礼物特效好炫！'
	String get danmakuSampleLine5 => '礼物特效好炫！';

	/// zh-CN: '顶上去给后来的人看看，这条比较长一点'
	String get danmakuSampleLine6 => '顶上去给后来的人看看，这条比较长一点';

	/// zh-CN: '这是一条置顶弹幕'
	String get danmakuSamplePinnedTop => '这是一条置顶弹幕';

	/// zh-CN: '这是一条置底弹幕'
	String get danmakuSamplePinnedBottom => '这是一条置底弹幕';

	/// zh-CN: '文字'
	String get danmakuSectionText => '文字';

	/// zh-CN: '效果'
	String get danmakuSectionEffects => '效果';

	/// zh-CN: '布局'
	String get danmakuSectionLayout => '布局';

	/// zh-CN: '性能'
	String get danmakuSectionPerformance => '性能';

	/// zh-CN: '小窗'
	String get danmakuSectionMini => '小窗';

	/// zh-CN: '选择颜色'
	String get danmakuColorTitle => '选择颜色';

	/// zh-CN: '预设颜色'
	String get danmakuColorPresets => '预设颜色';

	/// zh-CN: '十六进制颜色'
	String get danmakuColorHex => '十六进制颜色';

	/// zh-CN: '请输入 6 位或 8 位十六进制颜色，例如 #2196F3。'
	String get danmakuColorHexInvalid => '请输入 6 位或 8 位十六进制颜色，例如 #2196F3。';

	/// zh-CN: '色相'
	String get danmakuColorHue => '色相';

	/// zh-CN: '饱和度与明度'
	String get danmakuColorSaturation => '饱和度与明度';

	/// zh-CN: '固定弹幕'
	String get danmakuFixedGroup => '固定弹幕';

	/// zh-CN: '弹幕字体'
	String get danmakuFont => '弹幕字体';

	/// zh-CN: '仅用于画面弹幕，聊天列表沿用界面字体。'
	String get danmakuFontDescription => '仅用于画面弹幕，聊天列表沿用界面字体。';

	/// zh-CN: 'MiSans 内置，也可换弹幕字体。'
	String get danmakuFontManagerDescription => 'MiSans 内置，也可换弹幕字体。';

	/// zh-CN: '高级设置'
	String get styleAdvanced => '高级设置';

	/// zh-CN: '大小'
	String get styleFontSize => '大小';

	/// zh-CN: '粗细'
	String get styleFontWeight => '粗细';

	/// zh-CN: '文字间距'
	String get styleLetterSpacing => '文字间距';

	/// zh-CN: '极细'
	String get styleWeightThin => '极细';

	/// zh-CN: '很细'
	String get styleWeightExtraLight => '很细';

	/// zh-CN: '偏细'
	String get styleWeightLight => '偏细';

	/// zh-CN: '正常'
	String get styleWeightNormal => '正常';

	/// zh-CN: '稍粗'
	String get styleWeightMedium => '稍粗';

	/// zh-CN: '中粗'
	String get styleWeightSemiBold => '中粗';

	/// zh-CN: '粗体'
	String get styleWeightBold => '粗体';

	/// zh-CN: '很粗'
	String get styleWeightExtraBold => '很粗';

	/// zh-CN: '特粗'
	String get styleWeightBlack => '特粗';

	/// zh-CN: '速度'
	String get styleSpeed => '速度';

	/// zh-CN: '占用高度'
	String get styleArea => '占用高度';

	/// zh-CN: '固定顶部'
	String get fixedTopTitle => '固定顶部';

	/// zh-CN: '固定底部'
	String get fixedBottomTitle => '固定底部';

	/// zh-CN: '停留时长'
	String get fixedDurationTitle => '停留时长';

	/// zh-CN: '不透明度'
	String get styleOpacity => '不透明度';

	/// zh-CN: '描边'
	String get styleStroke => '描边';

	/// zh-CN: '宽度'
	String get styleStrokeWidth => '宽度';

	/// zh-CN: '帧率跟随屏幕'
	String get styleFpsFollow => '帧率跟随屏幕';

	/// zh-CN: '帧率'
	String get styleFps => '帧率';

	/// zh-CN: '{count} FPS'
	String styleFpsValue({required Object count}) => '${count} FPS';

	/// zh-CN: '同屏上限'
	String get styleMaxVisible => '同屏上限';

	/// zh-CN: '{count} 条'
	String styleMaxVisibleValue({required Object count}) => '${count} 条';

	/// zh-CN: '海量模式'
	String get styleMassMode => '海量模式';

	/// zh-CN: '同屏上限提到 1000 条，实时渲染。'
	String get styleMassModeDesc => '同屏上限提到 1000 条，实时渲染。';

	/// zh-CN: '斜体'
	String get styleItalic => '斜体';

	/// zh-CN: '文字颜色'
	String get styleTextColor => '文字颜色';

	/// zh-CN: '描边颜色'
	String get styleStrokeColor => '描边颜色';

	/// zh-CN: '阴影'
	String get styleShadow => '阴影';

	/// zh-CN: '阴影颜色'
	String get styleShadowColor => '阴影颜色';

	/// zh-CN: '模糊'
	String get styleShadowBlur => '模糊';

	/// zh-CN: '水平偏移'
	String get styleShadowOffsetX => '水平偏移';

	/// zh-CN: '垂直偏移'
	String get styleShadowOffsetY => '垂直偏移';

	/// zh-CN: '轨道与安全区'
	String get danmakuLaneGroup => '轨道与安全区';

	/// zh-CN: '轨道高度'
	String get styleTrackHeight => '轨道高度';

	/// zh-CN: '表情大小'
	String get styleEmojiSize => '表情大小';

	/// zh-CN: '安全间距'
	String get styleOverlapGap => '安全间距';

	/// zh-CN: '避开安全区'
	String get styleSafeArea => '避开安全区';

	/// zh-CN: '队列上限'
	String get styleMaxPending => '队列上限';

	/// zh-CN: '队列最长等待'
	String get styleMaxPendingAge => '队列最长等待';

	/// zh-CN: '发送间隔'
	String get styleEmitInterval => '发送间隔';

	/// zh-CN: '文字光栅化'
	String get styleRasterize => '文字光栅化';

	/// zh-CN: '对象池'
	String get styleBarragePool => '对象池';

	/// zh-CN: '图片缓存'
	String get stylePictureCache => '图片缓存';

	/// zh-CN: '文字缓存'
	String get styleTextCache => '文字缓存';

	/// zh-CN: '光栅缓存上限'
	String get styleRasterCache => '光栅缓存上限';

	/// zh-CN: '白色'
	String get danmakuColorWhite => '白色';

	/// zh-CN: '黑色'
	String get danmakuColorBlack => '黑色';

	/// zh-CN: '红色'
	String get danmakuColorRed => '红色';

	/// zh-CN: '橙色'
	String get danmakuColorOrange => '橙色';

	/// zh-CN: '黄色'
	String get danmakuColorYellow => '黄色';

	/// zh-CN: '绿色'
	String get danmakuColorGreen => '绿色';

	/// zh-CN: '青色'
	String get danmakuColorCyan => '青色';

	/// zh-CN: '蓝色'
	String get danmakuColorBlue => '蓝色';

	/// zh-CN: '紫色'
	String get danmakuColorPurple => '紫色';

	/// zh-CN: '粉色'
	String get danmakuColorPink => '粉色';

	/// zh-CN: '弹幕保存格式'
	String get danmakuSaveGroup => '弹幕保存格式';

	/// zh-CN: '保存格式'
	String get danmakuSaveFormats => '保存格式';

	/// zh-CN: '扩展名'
	String get danmakuSaveExtension => '扩展名';

	/// zh-CN: 'XML 弹幕'
	String get danmakuFormatXml => 'XML 弹幕';

	/// zh-CN: 'JSON 弹幕'
	String get danmakuFormatJson => 'JSON 弹幕';

	/// zh-CN: 'ASS 字幕'
	String get danmakuFormatAss => 'ASS 字幕';

	/// zh-CN: 'SRT 字幕'
	String get danmakuFormatSrt => 'SRT 字幕';

	/// zh-CN: '纯文本'
	String get danmakuFormatTxt => '纯文本';

	/// zh-CN: '自动比例'
	String get pipDanmakuScaleAuto => '自动比例';

	/// zh-CN: '手动比例'
	String get pipDanmakuScale => '手动比例';

	/// zh-CN: '恢复默认'
	String get styleReset => '恢复默认';

	/// zh-CN: '将弹幕样式的全部调整（文字、效果、布局、性能、置顶置底与画中画缩放）恢复为默认值。'
	String get styleResetDesc => '将弹幕样式的全部调整（文字、效果、布局、性能、置顶置底与画中画缩放）恢复为默认值。';

	/// zh-CN: '预设'
	String get preset => '预设';

	/// zh-CN: '窗口'
	String get windowGroup => '窗口';

	/// zh-CN: '直播间在独立窗口打开'
	String get roomWindow => '直播间在独立窗口打开';

	/// zh-CN: '每个直播间独立窗口；关闭则主窗口内浏览。仅桌面端。'
	String get roomWindowDesc => '每个直播间独立窗口；关闭则主窗口内浏览。仅桌面端。';

	/// zh-CN: '关闭窗口时'
	String get closeAction => '关闭窗口时';

	/// zh-CN: '隐藏到托盘后仍在运行。'
	String get closeActionDesc => '隐藏到托盘后仍在运行。';

	/// zh-CN: '退出应用'
	String get closeQuit => '退出应用';

	/// zh-CN: '最小化到任务栏'
	String get closeMinimise => '最小化到任务栏';

	/// zh-CN: '隐藏到托盘'
	String get closeHideToTray => '隐藏到托盘';

	/// zh-CN: '退出不再询问'
	String get noExitConfirm => '退出不再询问';

	/// zh-CN: '关闭则每次关闭前先确认。'
	String get noExitConfirmDescription => '关闭则每次关闭前先确认。';

	/// zh-CN: '关闭窗口'
	String get closeWindowTitle => '关闭窗口';

	/// zh-CN: '要退出应用，还是最小化后继续运行？'
	String get closeWindowQuestion => '要退出应用，还是最小化后继续运行？';

	/// zh-CN: '不再询问'
	String get closeDontAskAgain => '不再询问';

	/// zh-CN: '显示主窗口'
	String get trayShow => '显示主窗口';

	/// zh-CN: '隐藏到托盘'
	String get trayHide => '隐藏到托盘';

	/// zh-CN: '截图'
	String get trayScreenshot => '截图';

	/// zh-CN: '打开声音'
	String get traySoundOn => '打开声音';

	/// zh-CN: '关闭声音'
	String get traySoundOff => '关闭声音';

	/// zh-CN: '已保存到 {path}'
	String trayScreenshotSaved({required Object path}) => '已保存到 ${path}';

	/// zh-CN: '截图失败：没有正在播放的房间或引擎不支持'
	String get trayScreenshotFailed => '截图失败：没有正在播放的房间或引擎不支持';

	/// zh-CN: '正在播放'
	String get trayNowPlaying => '正在播放';

	/// zh-CN: '播放中（{count: int}）'
	String trayPlayingCount({required int count}) => '播放中（${count}）';

	/// zh-CN: '打开播放器'
	String get trayOpenPlayer => '打开播放器';

	/// zh-CN: '打开播放队列'
	String get trayOpenQueue => '打开播放队列';

	/// zh-CN: '节目单'
	String get trayOpenGuide => '节目单';

	/// zh-CN: '后退 10 秒'
	String get trayRewind => '后退 10 秒';

	/// zh-CN: '前进 10 秒'
	String get trayForward => '前进 10 秒';

	/// zh-CN: '上一分P'
	String get trayPreviousPart => '上一分P';

	/// zh-CN: '下一分P'
	String get trayNextPart => '下一分P';

	/// zh-CN: '上一集'
	String get trayPreviousEpisode => '上一集';

	/// zh-CN: '下一集'
	String get trayNextEpisode => '下一集';

	/// zh-CN: '开始录制'
	String get trayStartRecording => '开始录制';

	/// zh-CN: '停止录制'
	String get trayStopRecording => '停止录制';

	/// zh-CN: '停止全部录制'
	String get trayStopAllRecordings => '停止全部录制';

	/// zh-CN: '录制中（{count: int}）'
	String trayRecordingCount({required int count}) => '录制中（${count}）';

	/// zh-CN: '下载任务'
	String get trayDownloads => '下载任务';

	/// zh-CN: '全部暂停'
	String get trayPauseAll => '全部暂停';

	/// zh-CN: '全部继续'
	String get trayResumeAll => '全部继续';

	/// zh-CN: '录制中心'
	String get trayRecordingCenter => '录制中心';

	/// zh-CN: '模块主页'
	String get trayModuleHome => '模块主页';

	/// zh-CN: '全部停止播放'
	String get trayStopAllPlayback => '全部停止播放';

	/// zh-CN: '关闭播放器'
	String get trayClosePlayer => '关闭播放器';

	/// zh-CN: '打开聊天'
	String get trayOpenChat => '打开聊天';

	/// zh-CN: '正在录制'
	String get trayRecording => '正在录制';

	/// zh-CN: '停止录制并退出？'
	String get trayQuitRecordingTitle => '停止录制并退出？';

	/// zh-CN: '退出前将停止并保存 {count: int} 个录制任务。'
	String trayQuitRecordingBody({required int count}) => '退出前将停止并保存 ${count} 个录制任务。';

	/// zh-CN: '停止并退出'
	String get trayQuitRecordingConfirm => '停止并退出';

	/// zh-CN: '字体'
	String get font => '字体';

	/// zh-CN: 'MiSans 随应用打包，可更换字体。'
	String get fontDescription => 'MiSans 随应用打包，可更换字体。';

	/// zh-CN: 'MiSans（默认）'
	String get fontDefault => 'MiSans（默认）';

	/// zh-CN: '系统字体'
	String get fontSystemChinese => '系统字体';

	/// zh-CN: '字体管理'
	String get fontManagerTitle => '字体管理';

	/// zh-CN: '选择你喜欢的字体，让界面更符合你的审美。'
	String get fontManagerSubtitle => '选择你喜欢的字体，让界面更符合你的审美。';

	/// zh-CN: '纯粹直播'
	String get fontManagerSample => '纯粹直播';

	/// zh-CN: '本地字体'
	String get fontManagerLocal => '本地字体';

	/// zh-CN: '下载后可预览'
	String get fontManagerPreviewPending => '下载后可预览';

	/// zh-CN: 'Google 字体'
	String get fontManagerGoogle => 'Google 字体';

	/// zh-CN: 'MiSans 内置，也可换界面字体。'
	String get fontManagerDescription => 'MiSans 内置，也可换界面字体。';

	/// zh-CN: '由系统提供，本机使用 {face}。'
	String fontManagerSystemDescription({required Object face}) => '由系统提供，本机使用 ${face}。';

	/// zh-CN: '随应用打包，所有平台默认使用。'
	String get fontManagerBundledNote => '随应用打包，所有平台默认使用。';

	/// zh-CN: '首次选择时从 Google Fonts 获取并缓存在本机，之后离线可用。'
	String get fontManagerGoogleNote => '首次选择时从 Google Fonts 获取并缓存在本机，之后离线可用。';

	/// zh-CN: '来自免费商用字体库，首次使用时下载并保存在本机。'
	String get fontManagerFreeFontNote => '来自免费商用字体库，首次使用时下载并保存在本机。';

	/// zh-CN: '使用中'
	String get fontManagerInUse => '使用中';

	/// zh-CN: '默认'
	String get fontManagerDefaultBadge => '默认';

	/// zh-CN: '恢复默认'
	String get fontManagerReset => '恢复默认';

	/// zh-CN: '全部'
	String get fontManagerFilterAll => '全部';

	/// zh-CN: '分类'
	String get fontManagerCategory => '分类';

	/// zh-CN: '共 {count} 款字体'
	String fontManagerCount({required Object count}) => '共 ${count} 款字体';

	/// zh-CN: '使用'
	String get fontManagerUse => '使用';

	/// zh-CN: '下载中 {percent}%'
	String fontManagerDownloading({required Object percent}) => '下载中 ${percent}%';

	/// zh-CN: '下载失败'
	String get fontManagerDownloadFailed => '下载失败';

	/// zh-CN: '已下载'
	String get fontManagerDownloaded => '已下载';

	/// zh-CN: '未下载'
	String get fontManagerNotDownloaded => '未下载';

	/// zh-CN: '删除已下载的字体'
	String get fontManagerDeleteFont => '删除已下载的字体';

	/// zh-CN: '删除「{name}」在本机的字体文件？之后可再次下载。'
	String fontManagerDeleteQuestion({required Object name}) => '删除「${name}」在本机的字体文件？之后可再次下载。';

	/// zh-CN: '没有找到匹配的字体。'
	String get fontManagerNoResults => '没有找到匹配的字体。';

	/// zh-CN: '筛选字体'
	String get fontManagerFilterLabel => '筛选字体';

	/// zh-CN: '搜索字体名称'
	String get fontManagerSearchPlaceholder => '搜索字体名称';

	/// zh-CN: '字体列表翻页'
	String get fontManagerPageLabel => '字体列表翻页';

	/// zh-CN: '大小'
	String get fontManagerColumnSize => '大小';

	/// zh-CN: '字体'
	String get fontManagerColumnFont => '字体';

	/// zh-CN: '操作'
	String get fontManagerColumnActions => '操作';

	/// zh-CN: '中文字体'
	String get fontManagerScriptChinese => '中文字体';

	/// zh-CN: '复制字体名称'
	String get fontManagerCopyName => '复制字体名称';

	/// zh-CN: '下载'
	String get fontManagerDownload => '下载';

	/// zh-CN: '下载中'
	String get fontManagerDownloadingShort => '下载中';

	/// zh-CN: '显示与设置'
	String get fontManagerDetails => '显示与设置';

	/// zh-CN: '已加载 {shown} / {total}'
	String fontManagerLoadedCount({required Object shown, required Object total}) => '已加载 ${shown} / ${total}';

	/// zh-CN: '正在加载更多…'
	String get fontManagerLoadingMore => '正在加载更多…';

	/// zh-CN: '黑体'
	String get fontCategoryHeiti => '黑体';

	/// zh-CN: '宋体'
	String get fontCategorySongti => '宋体';

	/// zh-CN: '楷体'
	String get fontCategoryKaiti => '楷体';

	/// zh-CN: '艺术体'
	String get fontCategoryArt => '艺术体';

	/// zh-CN: '手绘体'
	String get fontCategoryHandwriting => '手绘体';

	/// zh-CN: '英文'
	String get fontCategoryEnglish => '英文';

	/// zh-CN: '衬线'
	String get fontCategorySerif => '衬线';

	/// zh-CN: '无衬线'
	String get fontCategorySansSerif => '无衬线';

	/// zh-CN: '展示'
	String get fontCategoryDisplay => '展示';

	/// zh-CN: '等宽'
	String get fontCategoryMonospace => '等宽';

	/// zh-CN: '其他'
	String get fontCategoryOther => '其他';

	/// zh-CN: '文本缩放'
	String get textScale => '文本缩放';

	/// zh-CN: '按比例缩放全应用文字；100% 为原始大小。'
	String get textScaleDescription => '按比例缩放全应用文字；100% 为原始大小。';

	/// zh-CN: '返回应用'
	String get backHome => '返回应用';

	/// zh-CN: '缓存'
	String get navCache => '缓存';

	/// zh-CN: '图片按用途分别缓存，容量、策略与清理。'
	String get cacheDescription => '图片按用途分别缓存，容量、策略与清理。';

	/// zh-CN: '当前缓存大小'
	String get cacheSize => '当前缓存大小';

	/// zh-CN: '刷新'
	String get cacheRefresh => '刷新';

	/// zh-CN: '清除缓存'
	String get cacheClear => '清除缓存';

	/// zh-CN: '最大缓存容量'
	String get cacheLimit => '最大缓存容量';

	/// zh-CN: '达到上限时按优先级和最近使用时间清理。'
	String get cacheLimitDesc => '达到上限时按优先级和最近使用时间清理。';

	/// zh-CN: '缓存文件数'
	String get cacheFileCount => '缓存文件数';

	/// zh-CN: '缓存命中率'
	String get cacheHitRate => '缓存命中率';

	/// zh-CN: '接口内存缓存'
	String get cacheApiMemory => '接口内存缓存';

	/// zh-CN: '最后清理'
	String get cacheLastCleanup => '最后清理';

	/// zh-CN: '尚未清理'
	String get cacheNever => '尚未清理';

	/// zh-CN: '缓存目录不可用，当前仅使用内存与网络。'
	String get cacheDiskUnavailable => '缓存目录不可用，当前仅使用内存与网络。';

	/// zh-CN: '读取缓存统计失败'
	String get cacheStatsFailed => '读取缓存统计失败';

	/// zh-CN: '按类型查看'
	String get cacheCategoryBreakdown => '按类型查看';

	/// zh-CN: '封面'
	String get cacheCategoryCover => '封面';

	/// zh-CN: '头像'
	String get cacheCategoryAvatar => '头像';

	/// zh-CN: '图标'
	String get cacheCategoryIcon => '图标';

	/// zh-CN: '表情与徽章'
	String get cacheCategoryEmote => '表情与徽章';

	/// zh-CN: '专辑封面'
	String get cacheCategoryAlbum => '专辑封面';

	/// zh-CN: '壁纸与背景'
	String get cacheCategoryWallpaper => '壁纸与背景';

	/// zh-CN: '预览与搜索缩略图'
	String get cacheCategoryPreview => '预览与搜索缩略图';

	/// zh-CN: '其他'
	String get cacheCategoryOther => '其他';

	/// zh-CN: '图片缓存'
	String get cacheImagesSection => '图片缓存';

	/// zh-CN: '启用图片磁盘缓存'
	String get cacheDiskEnabled => '启用图片磁盘缓存';

	/// zh-CN: '关闭后图片只走内存。'
	String get cacheDiskEnabledDesc => '关闭后图片只走内存。';

	/// zh-CN: '缓存策略'
	String get cacheFreshness => '缓存策略';

	/// zh-CN: '更新优先换新封面，省流量。'
	String get cacheFreshnessDesc => '更新优先换新封面，省流量。';

	/// zh-CN: '更新优先'
	String get cacheFreshnessFresh => '更新优先';

	/// zh-CN: '均衡'
	String get cacheFreshnessBalanced => '均衡';

	/// zh-CN: '省流量'
	String get cacheFreshnessThrifty => '省流量';

	/// zh-CN: '过期缓存自动清理'
	String get cacheAutoClean => '过期缓存自动清理';

	/// zh-CN: '启动与空闲时删除已超过可回退期的缓存。'
	String get cacheAutoCleanDesc => '启动与空闲时删除已超过可回退期的缓存。';

	/// zh-CN: '清理过期缓存'
	String get cacheClearExpired => '清理过期缓存';

	/// zh-CN: '删除已过期的图片；未过期的封面和头像保留。'
	String get cacheClearExpiredDesc => '删除已过期的图片；未过期的封面和头像保留。';

	/// zh-CN: '清理图片缓存'
	String get cacheClearImages => '清理图片缓存';

	/// zh-CN: '删除所有临时图片；不影响下载、录制和收藏。'
	String get cacheClearImagesDesc => '删除所有临时图片；不影响下载、录制和收藏。';

	/// zh-CN: '清理全部缓存'
	String get cacheClearAll => '清理全部缓存';

	/// zh-CN: '清空所有临时缓存；下载与收藏不受影响。'
	String get cacheClearAllDesc => '清空所有临时缓存；下载与收藏不受影响。';

	/// zh-CN: '已释放 {size}'
	String cacheClearDone({required Object size}) => '已释放 ${size}';

	/// zh-CN: '{count} 个文件正在使用，下次清理再试'
	String cacheClearPartial({required Object count}) => '${count} 个文件正在使用，下次清理再试';

	/// zh-CN: '清理失败，请稍后再试'
	String get cacheClearFailed => '清理失败，请稍后再试';

	/// zh-CN: '首选平台'
	String get preferPlatform => '首选平台';

	/// zh-CN: '热门与分区的优先平台。'
	String get preferPlatformDesc => '热门与分区的优先平台。';

	/// zh-CN: '未设置'
	String get preferPlatformNone => '未设置';

	/// zh-CN: '搜索平台'
	String get preferPlatformFilterHint => '搜索平台';

	/// zh-CN: '没有匹配的平台'
	String get preferPlatformFilterEmpty => '没有匹配的平台';

	/// zh-CN: '导航栏'
	String get navNavigation => '导航栏';

	/// zh-CN: '自动刷新'
	String get navRefresh => '自动刷新';

	/// zh-CN: '网络代理'
	String get navProxy => '网络代理';

	/// zh-CN: '电视'
	String get tvGroup => '电视';

	/// zh-CN: '更多设置'
	String get settingsMore => '更多设置';

	/// zh-CN: '菜单顺序'
	String get navMenuOrder => '菜单顺序';

	/// zh-CN: '首页菜单与工具区各自的显示与排序。'
	String get navigationDescription => '首页菜单与工具区各自的显示与排序。';

	/// zh-CN: '关注列表与直播缩略图的自动刷新。'
	String get refreshDescription => '关注列表与直播缩略图的自动刷新。';

	/// zh-CN: '应用级网络代理，所有站点请求都走它。'
	String get proxyDescription => '应用级网络代理，所有站点请求都走它。';

	/// zh-CN: '搜索设置'
	String get searchSettings => '搜索设置';

	/// zh-CN: '没有匹配的设置'
	String get searchNoResults => '没有匹配的设置';

	/// zh-CN: '卡片布局'
	String get browseLayoutGroup => '卡片布局';

	/// zh-CN: '每行卡片数'
	String get browseColumns => '每行卡片数';

	/// zh-CN: '设了具体列数时，更宽的窗口会自动加列，卡片不会跟着变宽。'
	String get browseColumnsHint => '设了具体列数时，更宽的窗口会自动加列，卡片不会跟着变宽。';

	/// zh-CN: '自动'
	String get browseAuto => '自动';

	/// zh-CN: '手机端每行卡片数'
	String get phoneColumns => '手机端每行卡片数';

	/// zh-CN: '列间距'
	String get crossSpacing => '列间距';

	/// zh-CN: '卡片网格里左右两张卡片之间的距离。'
	String get crossSpacingDescription => '卡片网格里左右两张卡片之间的距离。';

	/// zh-CN: '行间距'
	String get mainSpacing => '行间距';

	/// zh-CN: '卡片网格里上下两行之间的距离。'
	String get mainSpacingDescription => '卡片网格里上下两行之间的距离。';

	/// zh-CN: '视频播放'
	String get vodPlayback => '视频播放';

	/// zh-CN: '播放设置'
	String get navVodPlayback => '播放设置';

	/// zh-CN: '界面设置'
	String get navVodInterface => '界面设置';

	/// zh-CN: '视频页显示哪些内容：详情区的开关。'
	String get vodInterfaceDescription => '视频页显示哪些内容：详情区的开关。';

	/// zh-CN: '默认倍速、播完动作与详情显示。'
	String get vodPlaybackDescription => '默认倍速、播完动作与详情显示。';

	/// zh-CN: '音乐'
	String get navMusic => '音乐';

	/// zh-CN: '播放、音效、歌词、音源与下载。'
	String get musicSettingsDescription => '播放、音效、歌词、音源与下载。';

	/// zh-CN: 'B站音乐'
	String get navBiliMusic => 'B站音乐';

	/// zh-CN: 'B 站账号、播放模式与字幕歌词。'
	String get biliMusicSettingsDescription => 'B 站账号、播放模式与字幕歌词。';

	/// zh-CN: '播放'
	String get navMusicPlay => '播放';

	/// zh-CN: '音源、音质与播放行为。'
	String get musicPlaybackDescription => '音源、音质与播放行为。';

	/// zh-CN: '自定义源'
	String get navMusicSources => '自定义源';

	/// zh-CN: '导入并管理 lx 风格的自定义音源脚本。'
	String get musicSourcesDescription => '导入并管理 lx 风格的自定义音源脚本。';

	/// zh-CN: '下载'
	String get navMusicDownload => '下载';

	/// zh-CN: '下载目录、文件格式、命名与标签处理。'
	String get musicDownloadDescription => '下载目录、文件格式、命名与标签处理。';

	/// zh-CN: '歌词'
	String get navMusicLyric => '歌词';

	/// zh-CN: '歌词的翻译、音译与延迟。'
	String get musicLyricDescription => '歌词的翻译、音译与延迟。';

	/// zh-CN: '桌面歌词'
	String get navMusicDesktopLyric => '桌面歌词';

	/// zh-CN: '快捷键'
	String get navMusicHotkeys => '快捷键';

	/// zh-CN: '同步'
	String get navMusicSync => '同步';

	/// zh-CN: '音效'
	String get navMusicEq => '音效';

	/// zh-CN: '播放、音量与收藏的快捷键。'
	String get musicHotkeysDescription => '播放、音量与收藏的快捷键。';

	/// zh-CN: '与 lx-music 桌面端服务端同步歌单。'
	String get musicSyncDescription => '与 lx-music 桌面端服务端同步歌单。';

	/// zh-CN: '音效总开关、预设与均衡器。'
	String get musicEqDescription => '音效总开关、预设与均衡器。';

	/// zh-CN: '悬浮歌词的开关、锁定、字号、颜色与对齐。'
	String get musicDesktopLyricDescription => '悬浮歌词的开关、锁定、字号、颜色与对齐。';

	/// zh-CN: '默认清晰度'
	String get vodQuality => '默认清晰度';

	/// zh-CN: '自动'
	String get vodQualityAuto => '自动';

	/// zh-CN: '打开视频时想要的清晰度；高档位需要登录或大会员。'
	String get vodQualityDesc => '打开视频时想要的清晰度；高档位需要登录或大会员。';

	/// zh-CN: '720P'
	String get vodQuality720 => '720P';

	/// zh-CN: '1080P'
	String get vodQuality1080 => '1080P';

	/// zh-CN: '1080P+'
	String get vodQuality1080Plus => '1080P+';

	/// zh-CN: '4K'
	String get vodQuality4K => '4K';

	/// zh-CN: '8K'
	String get vodQuality8K => '8K';

	/// zh-CN: '杜比视界'
	String get vodQualityDolby => '杜比视界';

	/// zh-CN: 'HDR 真彩'
	String get vodQualityHdr => 'HDR 真彩';

	/// zh-CN: '1080P60'
	String get vodQuality1080P60 => '1080P60';

	/// zh-CN: '视频下载'
	String get vodDownloadTitle => '视频下载';

	/// zh-CN: 'B 站视频的下载任务与保存目录。'
	String get vodDownloadDescription => 'B 站视频的下载任务与保存目录。';

	/// zh-CN: '网络请求'
	String get iptvNetwork => '网络请求';

	/// zh-CN: '换台与分组'
	String get iptvSections => '换台与分组';

	/// zh-CN: '播放与界面'
	String get vodPages => '播放与界面';

	/// zh-CN: '播放'
	String get hongguoPlayback => '播放';

	/// zh-CN: '界面设置'
	String get hongguoInterface => '界面设置';

	/// zh-CN: '设备'
	String get hongguoDevice => '设备';

	/// zh-CN: '换台与显示'
	String get navIptvBrowse => '换台与显示';

	/// zh-CN: '频道号、换台、时钟与节目行显示。'
	String get iptvBrowseDescription => '频道号、换台、时钟与节目行显示。';

	/// zh-CN: '分组显示'
	String get navIptvGroups => '分组显示';

	/// zh-CN: '决定哪些分组出现在频道列表和换台里。'
	String get iptvGroupsDescription => '决定哪些分组出现在频道列表和换台里。';

	/// zh-CN: '弹幕'
	String get navDanmaku => '弹幕';

	/// zh-CN: '小窗弹幕'
	String get navMiniDanmaku => '小窗弹幕';

	/// zh-CN: '播放器内核'
	String get navKernel => '播放器内核';

	/// zh-CN: '录制'
	String get navRecording => '录制';

	/// zh-CN: '画质、音量与画面比例。'
	String get videoDescription => '画质、音量与画面比例。';

	/// zh-CN: '弹幕显示、样式与屏蔽。'
	String get danmakuDescription => '弹幕显示、样式与屏蔽。';

	/// zh-CN: '画中画小窗里的弹幕。'
	String get miniDanmakuDescription => '画中画小窗里的弹幕。';

	/// zh-CN: '内核、硬件解码、预设与画质增强。'
	String get kernelDescription => '内核、硬件解码、预设与画质增强。';

	/// zh-CN: '播放预设'
	String get playerPresets => '播放预设';

	/// zh-CN: '一键推荐配置'
	String get playerOneClick => '一键推荐配置';

	/// zh-CN: '恢复「标准」预设。'
	String get playerOneClickDesc => '恢复「标准」预设。';

	/// zh-CN: '应用推荐配置？'
	String get playerOneClickConfirmTitle => '应用推荐配置？';

	/// zh-CN: '切换到「{preset}」并撤销手动输出与解码器；正在播放的直播会短暂重建。'
	String playerOneClickConfirmBody({required Object preset}) => '切换到「${preset}」并撤销手动输出与解码器；正在播放的直播会短暂重建。';

	/// zh-CN: '已应用「{preset}」'
	String playerOneClickApplied({required Object preset}) => '已应用「${preset}」';

	/// zh-CN: '花屏 / 绿屏修复'
	String get playerCompatFix => '花屏 / 绿屏修复';

	/// zh-CN: '仅 Android；强制硬解直出，音画不同步时先试。'
	String get playerCompatFixDesc => '仅 Android；强制硬解直出，音画不同步时先试。';

	/// zh-CN: '标准（引擎默认）'
	String get presetBalanced => '标准（引擎默认）';

	/// zh-CN: '引擎默认加直播缓冲调优，大多数设备最稳。'
	String get presetBalancedDesc => '引擎默认加直播缓冲调优，大多数设备最稳。';

	/// zh-CN: 'Android 硬解兼容'
	String get presetCompat => 'Android 硬解兼容';

	/// zh-CN: 'Android 专用：直出表面强制硬解，花屏或音画不同步时用。'
	String get presetCompatDesc => 'Android 专用：直出表面强制硬解，花屏或音画不同步时用。';

	/// zh-CN: 'RTX 视频超分辨率'
	String get presetRtxVsr => 'RTX 视频超分辨率';

	/// zh-CN: 'Windows + NVIDIA 专用：硬解叠加 RTX 超分放大。'
	String get presetRtxVsrDesc => 'Windows + NVIDIA 专用：硬解叠加 RTX 超分放大。';

	/// zh-CN: '低配流畅'
	String get presetLowEnd => '低配流畅';

	/// zh-CN: '限软解线程、降采样、小缓冲，老机器用。'
	String get presetLowEndDesc => '限软解线程、降采样、小缓冲，老机器用。';

	/// zh-CN: '弱网稳定'
	String get presetStableNetwork => '弱网稳定';

	/// zh-CN: '加大缓冲与重连退避，用内存换流畅。'
	String get presetStableNetworkDesc => '加大缓冲与重连退避，用内存换流畅。';

	/// zh-CN: '播放场景'
	String get presetScopeRowTitle => '播放场景';

	/// zh-CN: '档位按场景分别记忆：直播间、IPTV、点播、红果。'
	String get presetScopeRowDesc => '档位按场景分别记忆：直播间、IPTV、点播、红果。';

	/// zh-CN: '直播间'
	String get presetScopeLive => '直播间';

	/// zh-CN: 'IPTV'
	String get presetScopeIptv => 'IPTV';

	/// zh-CN: '点播'
	String get presetScopeVod => '点播';

	/// zh-CN: '红果'
	String get presetScopeHongguo => '红果';

	/// zh-CN: '低延迟'
	String get presetLowLatency => '低延迟';

	/// zh-CN: '最小缓冲、双端丢帧，牺牲抗抖动换低延迟。'
	String get presetLowLatencyDesc => '最小缓冲、双端丢帧，牺牲抗抖动换低延迟。';

	/// zh-CN: '已应用预设'
	String get playerPresetApplied => '已应用预设';

	/// zh-CN: '已由当前预设固定'
	String get playerOutputLockedByPreset => '已由当前预设固定';

	/// zh-CN: '硬件解码器 (--hwdec)'
	String get hardwareDecoder => '硬件解码器 (--hwdec)';

	/// zh-CN: 'mpv 的硬解解码器，自定义输出时生效。'
	String get hardwareDecoderDesc => 'mpv 的硬解解码器，自定义输出时生效。';

	/// zh-CN: 'no（软件解码，兼容性最好）'
	String get hardwareDecoderSoftware => 'no（软件解码，兼容性最好）';

	/// zh-CN: 'auto（任意硬解路径，兼容性有风险）'
	String get hardwareDecoderAuto => 'auto（任意硬解路径，兼容性有风险）';

	/// zh-CN: 'auto-safe（白名单内安全硬解，推荐）'
	String get hardwareDecoderAutoSafe => 'auto-safe（白名单内安全硬解，推荐）';

	/// zh-CN: 'auto-unsafe（不做安全校验）'
	String get hardwareDecoderAutoUnsafe => 'auto-unsafe（不做安全校验）';

	/// zh-CN: 'yes（强制硬解，失败即报错）'
	String get hardwareDecoderYes => 'yes（强制硬解，失败即报错）';

	/// zh-CN: 'auto-copy（安全硬解 + 拷回内存，滤镜/截图可用）'
	String get hardwareDecoderAutoCopy => 'auto-copy（安全硬解 + 拷回内存，滤镜/截图可用）';

	/// zh-CN: 'd3d11va（Direct3D 11 直通，Windows 8+）'
	String get hardwareDecoderD3d11va => 'd3d11va（Direct3D 11 直通，Windows 8+）';

	/// zh-CN: 'd3d11va-copy（D3D11 + 拷回内存）'
	String get hardwareDecoderD3d11vaCopy => 'd3d11va-copy（D3D11 + 拷回内存）';

	/// zh-CN: 'nvdec（NVIDIA 直通，低开销）'
	String get hardwareDecoderNvdec => 'nvdec（NVIDIA 直通，低开销）';

	/// zh-CN: 'nvdec-copy（NVIDIA + 拷回内存）'
	String get hardwareDecoderNvdecCopy => 'nvdec-copy（NVIDIA + 拷回内存）';

	/// zh-CN: 'videotoolbox（Apple 直通，推荐）'
	String get hardwareDecoderVideotoolbox => 'videotoolbox（Apple 直通，推荐）';

	/// zh-CN: 'videotoolbox-copy（Apple + 拷回内存）'
	String get hardwareDecoderVideotoolboxCopy => 'videotoolbox-copy（Apple + 拷回内存）';

	/// zh-CN: 'vaapi（Intel/AMD Linux 直通）'
	String get hardwareDecoderVaapi => 'vaapi（Intel/AMD Linux 直通）';

	/// zh-CN: 'vaapi-copy（vaapi + 拷回内存）'
	String get hardwareDecoderVaapiCopy => 'vaapi-copy（vaapi + 拷回内存）';

	/// zh-CN: 'vdpau（NVIDIA Linux 旧接口）'
	String get hardwareDecoderVdpau => 'vdpau（NVIDIA Linux 旧接口）';

	/// zh-CN: 'vdpau-copy（VDPAU + 拷回内存）'
	String get hardwareDecoderVdpauCopy => 'vdpau-copy（VDPAU + 拷回内存）';

	/// zh-CN: 'mediacodec（Android 直通，推荐）'
	String get hardwareDecoderMediacodec => 'mediacodec（Android 直通，推荐）';

	/// zh-CN: 'mediacodec-copy（Android + 拷回内存）'
	String get hardwareDecoderMediacodecCopy => 'mediacodec-copy（Android + 拷回内存）';

	/// zh-CN: '自定义驱动与硬件加速'
	String get customOutput => '自定义驱动与硬件加速';

	/// zh-CN: '用所选输出与解码器替代「硬件解码」。'
	String get customOutputDesc => '用所选输出与解码器替代「硬件解码」。';

	/// zh-CN: '已由「自定义驱动与硬件加速」接管，解码器在下方选择。'
	String get customOutputHardwareTakeover => '已由「自定义驱动与硬件加速」接管，解码器在下方选择。';

	/// zh-CN: '视频输出'
	String get videoOutput => '视频输出';

	/// zh-CN: 'gpu / gpu-next / direct3d 可能另开 mpv 窗口；嵌入画面保持 libmpv 或 auto。'
	String get videoOutputHint => 'gpu / gpu-next / direct3d 可能另开 mpv 窗口；嵌入画面保持 libmpv 或 auto。';

	/// zh-CN: 'auto（跟随 mpv 默认，推荐）'
	String get videoOutputAuto => 'auto（跟随 mpv 默认，推荐）';

	/// zh-CN: 'libmpv（内嵌 Flutter 纹理）'
	String get videoOutputLibmpv => 'libmpv（内嵌 Flutter 纹理）';

	/// zh-CN: 'gpu（独立 mpv 窗口，完整着色器）'
	String get videoOutputGpu => 'gpu（独立 mpv 窗口，完整着色器）';

	/// zh-CN: 'gpu-next（独立窗口，libplacebo 新管线，支持 HDR）'
	String get videoOutputGpuNext => 'gpu-next（独立窗口，libplacebo 新管线，支持 HDR）';

	/// zh-CN: 'direct3d（独立窗口，旧 D3D9 兼容）'
	String get videoOutputDirect3d => 'direct3d（独立窗口，旧 D3D9 兼容）';

	/// zh-CN: 'null（不渲染画面，只有声音）'
	String get videoOutputNull => 'null（不渲染画面，只有声音）';

	/// zh-CN: 'MediaCodec Embed（仅 Android，直通 Surface）'
	String get videoOutputMediacodecEmbed => 'MediaCodec Embed（仅 Android，直通 Surface）';

	/// zh-CN: '音频输出驱动（--ao）'
	String get audioOutput => '音频输出驱动（--ao）';

	/// zh-CN: '自动（引擎按平台挑选，推荐）'
	String get audioOutputAuto => '自动（引擎按平台挑选，推荐）';

	/// zh-CN: 'AudioTrack（Android 系统混音器，推荐）'
	String get audioOutputAudiotrack => 'AudioTrack（Android 系统混音器，推荐）';

	/// zh-CN: 'AAudio（Android 8.0+，低延迟）'
	String get audioOutputAaudio => 'AAudio（Android 8.0+，低延迟）';

	/// zh-CN: 'OpenSL ES（Android 旧通道，兼容用）'
	String get audioOutputOpensles => 'OpenSL ES（Android 旧通道，兼容用）';

	/// zh-CN: 'AudioUnit（iOS / macOS）'
	String get audioOutputAudiounit => 'AudioUnit（iOS / macOS）';

	/// zh-CN: 'WASAPI（Windows 默认通道，推荐）'
	String get audioOutputWasapi => 'WASAPI（Windows 默认通道，推荐）';

	/// zh-CN: 'win32（waveOut 旧通道）'
	String get audioOutputWin32 => 'win32（waveOut 旧通道）';

	/// zh-CN: 'SDL（跨平台兜底）'
	String get audioOutputSdl => 'SDL（跨平台兜底）';

	/// zh-CN: 'PCM（原始数据转储到文件，调试用）'
	String get audioOutputPcm => 'PCM（原始数据转储到文件，调试用）';

	/// zh-CN: 'ALSA（Linux 直通，可能独占声卡）'
	String get audioOutputAlsa => 'ALSA（Linux 直通，可能独占声卡）';

	/// zh-CN: 'PipeWire（Linux 新声音栈）'
	String get audioOutputPipewire => 'PipeWire（Linux 新声音栈）';

	/// zh-CN: 'null（不输出声音，静音调试）'
	String get audioOutputNull => 'null（不输出声音，静音调试）';

	/// zh-CN: '视频同步模式 (--video-sync)'
	String get videoSync => '视频同步模式 (--video-sync)';

	/// zh-CN: '显示重采样最平滑，更吃 GPU。'
	String get videoSyncDesc => '显示重采样最平滑，更吃 GPU。';

	/// zh-CN: '音频时钟（mpv 默认）'
	String get videoSyncAudio => '音频时钟（mpv 默认）';

	/// zh-CN: '显示重采样（最平滑，吃 GPU）'
	String get videoSyncDisplayResample => '显示重采样（最平滑，吃 GPU）';

	/// zh-CN: '显示重采样 + 视频丢帧'
	String get videoSyncDisplayResampleVdrop => '显示重采样 + 视频丢帧';

	/// zh-CN: '显示重采样 + 整帧丢弃'
	String get videoSyncDisplayResampleDrop => '显示重采样 + 整帧丢弃';

	/// zh-CN: '显示时钟 + 音频丢样'
	String get videoSyncDisplayAdrop => '显示时钟 + 音频丢样';

	/// zh-CN: '显示时钟 + 视频丢帧'
	String get videoSyncDisplayVdrop => '显示时钟 + 视频丢帧';

	/// zh-CN: '显示时钟 + 不同步'
	String get videoSyncDisplayDesync => '显示时钟 + 不同步';

	/// zh-CN: '完全不同步（调试）'
	String get videoSyncDesync => '完全不同步（调试）';

	/// zh-CN: '运动插帧'
	String get interpolation => '运动插帧';

	/// zh-CN: '配合显示重采样，画面平移更顺滑。'
	String get interpolationDesc => '配合显示重采样，画面平移更顺滑。';

	/// zh-CN: '缩放算法'
	String get scaleKernel => '缩放算法';

	/// zh-CN: '放大画面时的重采样算法。'
	String get scaleKernelDesc => '放大画面时的重采样算法。';

	/// zh-CN: 'Lanczos（均衡推荐）'
	String get scaleLanczos => 'Lanczos（均衡推荐）';

	/// zh-CN: 'EWA Lanczos Sharp（锐利，吃 GPU）'
	String get scaleEwaLanczosSharp => 'EWA Lanczos Sharp（锐利，吃 GPU）';

	/// zh-CN: 'EWA Lanczos 4 Sharpest（配合插帧）'
	String get scaleEwaLanczos4Sharpest => 'EWA Lanczos 4 Sharpest（配合插帧）';

	/// zh-CN: 'EWA Lanczos'
	String get scaleEwaLanczos => 'EWA Lanczos';

	/// zh-CN: 'Spline36'
	String get scaleSpline36 => 'Spline36';

	/// zh-CN: 'Spline16（快）'
	String get scaleSpline16 => 'Spline16（快）';

	/// zh-CN: 'Catmull-Rom'
	String get scaleCatmullRom => 'Catmull-Rom';

	/// zh-CN: 'Mitchell'
	String get scaleMitchell => 'Mitchell';

	/// zh-CN: 'Hermite（柔和）'
	String get scaleHermite => 'Hermite（柔和）';

	/// zh-CN: 'Bicubic Fast（快）'
	String get scaleBicubicFast => 'Bicubic Fast（快）';

	/// zh-CN: '双线性（最快，最糊）'
	String get scaleBilinear => '双线性（最快，最糊）';

	/// zh-CN: '最近邻（块状）'
	String get scaleNearest => '最近邻（块状）';

	/// zh-CN: '反交错 (--deinterlace)'
	String get deinterlace => '反交错 (--deinterlace)';

	/// zh-CN: '保持自动；仅老电视或采集卡需要。'
	String get deinterlaceDesc => '保持自动；仅老电视或采集卡需要。';

	/// zh-CN: '自动'
	String get deinterlaceAuto => '自动';

	/// zh-CN: '关闭'
	String get deinterlaceOff => '关闭';

	/// zh-CN: '开启（隔行源才需要）'
	String get deinterlaceOn => '开启（隔行源才需要）';

	/// zh-CN: '硬解编码范围'
	String get hwdecCodecs => '硬解编码范围';

	/// zh-CN: '某编码黑屏或花屏时，将它移出列表。'
	String get hwdecCodecsDesc => '某编码黑屏或花屏时，将它移出列表。';

	/// zh-CN: '全部编码格式'
	String get hwdecCodecsAll => '全部编码格式';

	/// zh-CN: 'H264 + HEVC'
	String get hwdecCodecsH264Hevc => 'H264 + HEVC';

	/// zh-CN: 'H264 + HEVC + VP9'
	String get hwdecCodecsH264HevcVp9 => 'H264 + HEVC + VP9';

	/// zh-CN: 'H264 + HEVC + VP9 + AV1'
	String get hwdecCodecsH264HevcVp9Av1 => 'H264 + HEVC + VP9 + AV1';

	/// zh-CN: '音频独占'
	String get audioExclusive => '音频独占';

	/// zh-CN: '独占声卡输出，其他应用无法出声。'
	String get audioExclusiveDesc => '独占声卡输出，其他应用无法出声。';

	/// zh-CN: '播放器强制销毁'
	String get forceDestroy => '播放器强制销毁';

	/// zh-CN: '离开房间即销毁播放器；关闭则保留下次复用。'
	String get forceDestroyDesc => '离开房间即销毁播放器；关闭则保留下次复用。';

	/// zh-CN: 'mpv 高级设置'
	String get mpvAdvanced => 'mpv 高级设置';

	/// zh-CN: '恢复播放内核默认设置'
	String get mpvReset => '恢复播放内核默认设置';

	/// zh-CN: '下面这些恢复默认值： • 开启硬解码：开 • 兼容模式、RTX VSR：关 • 播放器强制销毁：开 • 自定义驱动与硬件加速：关；三个驱动：默认 视频设置里的首选清晰度不变。'
	String get mpvResetConfirm => '下面这些恢复默认值：\n• 开启硬解码：开\n• 兼容模式、RTX VSR：关\n• 播放器强制销毁：开\n• 自定义驱动与硬件加速：关；三个驱动：默认\n视频设置里的首选清晰度不变。';

	/// zh-CN: '已恢复默认设置'
	String get mpvResetDone => '已恢复默认设置';

	/// zh-CN: '打开 mpv 官方文档'
	String get mpvDocs => '打开 mpv 官方文档';

	/// zh-CN: '每个属性的完整说明。'
	String get mpvDocsDesc => '每个属性的完整说明。';

	/// zh-CN: '播放器指南'
	String get playerGuide => '播放器指南';

	/// zh-CN: '预设、调参与常见问题的说明。'
	String get playerGuideDesc => '预设、调参与常见问题的说明。';

	/// zh-CN: '播放手册：mpv 官方文档'
	String get playerGuideManualTitle => '播放手册：mpv 官方文档';

	/// zh-CN: '遇到问题先看「症状对照」；设置含义查「基础概念」。'
	String get playerGuideManualHint => '遇到问题先看「症状对照」；设置含义查「基础概念」。';

	/// zh-CN: '基础概念'
	String get playerGuideChapterConcepts => '基础概念';

	/// zh-CN: '一键播放方案'
	String get playerGuideChapterPresets => '一键播放方案';

	/// zh-CN: '画面与同步'
	String get playerGuideChapterPictureSync => '画面与同步';

	/// zh-CN: '画质增强'
	String get playerGuideChapterQuality => '画质增强';

	/// zh-CN: '声音'
	String get playerGuideChapterAudio => '声音';

	/// zh-CN: '症状对照'
	String get playerGuideChapterSymptoms => '症状对照';

	/// zh-CN: 'hwdec'
	String get playerGuideBadgeHwdec => 'hwdec';

	/// zh-CN: 'vo'
	String get playerGuideBadgeVo => 'vo';

	/// zh-CN: 'ao'
	String get playerGuideBadgeAo => 'ao';

	/// zh-CN: 'Android'
	String get playerGuidePlatformAndroid => 'Android';

	/// zh-CN: 'Windows'
	String get playerGuidePlatformWindows => 'Windows';

	/// zh-CN: '硬解码开关'
	String get playerGuideEntryHardwareSwitchTitle => '硬解码开关';

	/// zh-CN: '让显卡代替 CPU 解码视频。开启后 CPU 占用低、发热小；关闭则走软解，兼容性最好，老机器反而可能更流畅。'
	String get playerGuideEntryHardwareSwitchBody => '让显卡代替 CPU 解码视频。开启后 CPU 占用低、发热小；关闭则走软解，兼容性最好，老机器反而可能更流畅。';

	/// zh-CN: '--hwdec'
	String get playerGuideEntryHwdecTitle => '--hwdec';

	/// zh-CN: '具体用哪种硬解路径。auto 全部尝试（个别机型可能花屏）；auto-safe 只用白名单内的安全路径（推荐）；带 -copy 的变体把解码结果拷回内存，滤镜和截图需要它。'
	String get playerGuideEntryHwdecBody => '具体用哪种硬解路径。auto 全部尝试（个别机型可能花屏）；auto-safe 只用白名单内的安全路径（推荐）；带 -copy 的变体把解码结果拷回内存，滤镜和截图需要它。';

	/// zh-CN: '--vo'
	String get playerGuideEntryVoTitle => '--vo';

	/// zh-CN: 'mpv 把画面画到哪里。libmpv 画进 Flutter 纹理（内嵌播放器，默认）；gpu/gpu-next/direct3d 会打开独立的 mpv 原生窗口（不在应用画面内）；null 不渲染画面。'
	String get playerGuideEntryVoBody => 'mpv 把画面画到哪里。libmpv 画进 Flutter 纹理（内嵌播放器，默认）；gpu/gpu-next/direct3d 会打开独立的 mpv 原生窗口（不在应用画面内）；null 不渲染画面。';

	/// zh-CN: '--ao'
	String get playerGuideEntryAoTitle => '--ao';

	/// zh-CN: 'mpv 把声音送到哪个系统通道。Windows 用 wasapi，Android 用 audiotrack/aaudio/opensles；null 表示静音。'
	String get playerGuideEntryAoBody => 'mpv 把声音送到哪个系统通道。Windows 用 wasapi，Android 用 audiotrack/aaudio/opensles；null 表示静音。';

	/// zh-CN: '均衡（推荐起点）'
	String get playerGuideEntryPresetDefaultTitle => '均衡（推荐起点）';

	/// zh-CN: '清除自定义输出与解码器选择，交给 mpv 自动决定。大多数设备和网络的首选。'
	String get playerGuideEntryPresetDefaultBody => '清除自定义输出与解码器选择，交给 mpv 自动决定。大多数设备和网络的首选。';

	/// zh-CN: 'Android 硬解兼容'
	String get playerGuideEntryPresetAndroidCompatTitle => 'Android 硬解兼容';

	/// zh-CN: '改用 mediacodec_embed 直通表面并强制 mediacodec 硬解，花屏、绿屏或音画不同步时使用。仅 Android 显示。'
	String get playerGuideEntryPresetAndroidCompatBody => '改用 mediacodec_embed 直通表面并强制 mediacodec 硬解，花屏、绿屏或音画不同步时使用。仅 Android 显示。';

	/// zh-CN: 'NVIDIA RTX 视频超分'
	String get playerGuideEntryPresetRtxSrTitle => 'NVIDIA RTX 视频超分';

	/// zh-CN: '使用 d3d11va 硬解并叠加 RTX Video Super Resolution 滤镜，把低清源放大观看；会锁定解码器为 d3d11va。仅 Windows 显示。'
	String get playerGuideEntryPresetRtxSrBody => '使用 d3d11va 硬解并叠加 RTX Video Super Resolution 滤镜，把低清源放大观看；会锁定解码器为 d3d11va。仅 Windows 显示。';

	/// zh-CN: '低配流畅'
	String get playerGuideEntryPresetLowEndTitle => '低配流畅';

	/// zh-CN: '软解 + 线程上限 2 + lowres 降采样 + 小缓冲。把 CPU 让给画面本身，核显或老机器使用。'
	String get playerGuideEntryPresetLowEndBody => '软解 + 线程上限 2 + lowres 降采样 + 小缓冲。把 CPU 让给画面本身，核显或老机器使用。';

	/// zh-CN: '弱网稳定'
	String get playerGuideEntryPresetWeakNetworkTitle => '弱网稳定';

	/// zh-CN: '加大缓冲与预读、开启重连退避。用内存换卡顿，跨网或信号边缘时使用。'
	String get playerGuideEntryPresetWeakNetworkBody => '加大缓冲与预读、开启重连退避。用内存换卡顿，跨网或信号边缘时使用。';

	/// zh-CN: '低延迟'
	String get playerGuideEntryPresetLowLatencyTitle => '低延迟';

	/// zh-CN: '最小缓冲 + 双端丢帧。时效优先，代价是更容易卡。'
	String get playerGuideEntryPresetLowLatencyBody => '最小缓冲 + 双端丢帧。时效优先，代价是更容易卡。';

	/// zh-CN: '--video-sync'
	String get playerGuideEntryVideoSyncTitle => '--video-sync';

	/// zh-CN: '音画时钟对齐方式。audio 是 mpv 默认；display-resample 最平滑但吃 GPU，配合运动插帧使用；带 vdrop/drop 的变体在节奏对不上时丢帧。仅桌面显示。'
	String get playerGuideEntryVideoSyncBody => '音画时钟对齐方式。audio 是 mpv 默认；display-resample 最平滑但吃 GPU，配合运动插帧使用；带 vdrop/drop 的变体在节奏对不上时丢帧。仅桌面显示。';

	/// zh-CN: '--interpolation'
	String get playerGuideEntryInterpolationTitle => '--interpolation';

	/// zh-CN: '运动插帧。平移画面时按帧间计算补帧，显著更顺滑；必须配合 display-resample 同步模式，GPU 消耗明显。仅桌面显示。'
	String get playerGuideEntryInterpolationBody => '运动插帧。平移画面时按帧间计算补帧，显著更顺滑；必须配合 display-resample 同步模式，GPU 消耗明显。仅桌面显示。';

	/// zh-CN: '--scale'
	String get playerGuideEntryScaleTitle => '--scale';

	/// zh-CN: '画面放大算法。lanczos 均衡推荐；ewa_lanczossharp 最锐利；ewa_lanczos4sharpest 专为插帧设计；bilinear/nearest 最快但糊或块状。移动端只提供 lanczos 与 bilinear。'
	String get playerGuideEntryScaleBody => '画面放大算法。lanczos 均衡推荐；ewa_lanczossharp 最锐利；ewa_lanczos4sharpest 专为插帧设计；bilinear/nearest 最快但糊或块状。移动端只提供 lanczos 与 bilinear。';

	/// zh-CN: '--deinterlace'
	String get playerGuideEntryDeinterlaceTitle => '--deinterlace';

	/// zh-CN: '反交错处理。直播源基本都是逐行的，保持自动即可；只有老电视信号或采集卡源才需要开启。'
	String get playerGuideEntryDeinterlaceBody => '反交错处理。直播源基本都是逐行的，保持自动即可；只有老电视信号或采集卡源才需要开启。';

	/// zh-CN: '弹幕较多时减轻负担'
	String get playerGuideEntryDanmakuLoadTitle => '弹幕较多时减轻负担';

	/// zh-CN: '在设置 → 弹幕样式里调低字号、速度或不透明度，或关闭画面飞行弹幕，可显著减轻低配设备的负担。'
	String get playerGuideEntryDanmakuLoadBody => '在设置 → 弹幕样式里调低字号、速度或不透明度，或关闭画面飞行弹幕，可显著减轻低配设备的负担。';

	/// zh-CN: '--hwdec-codecs'
	String get playerGuideEntryHwdecCodecsTitle => '--hwdec-codecs';

	/// zh-CN: '限制哪些编码格式走硬解。默认全部编码格式；某编码黑屏或花屏时，把范围收窄到不含它的档位（回退软解）。'
	String get playerGuideEntryHwdecCodecsBody => '限制哪些编码格式走硬解。默认全部编码格式；某编码黑屏或花屏时，把范围收窄到不含它的档位（回退软解）。';

	/// zh-CN: '--audio-exclusive'
	String get playerGuideEntryAudioExclusiveTitle => '--audio-exclusive';

	/// zh-CN: '仅 Windows。独占 WASAPI 设备，绕过系统混音器，可能有更好的音质；代价是其他应用无法出声。'
	String get playerGuideEntryAudioExclusiveBody => '仅 Windows。独占 WASAPI 设备，绕过系统混音器，可能有更好的音质；代价是其他应用无法出声。';

	/// zh-CN: '--ao 选择建议'
	String get playerGuideEntryAoAdviceTitle => '--ao 选择建议';

	/// zh-CN: '不确定就用 auto。声音断续时 Windows 换 win32，Android 换 opensles；蓝牙耳机延迟大时可尝试不同通道对比。'
	String get playerGuideEntryAoAdviceBody => '不确定就用 auto。声音断续时 Windows 换 win32，Android 换 opensles；蓝牙耳机延迟大时可尝试不同通道对比。';

	/// zh-CN: '花屏 / 绿屏 / 音画不同步'
	String get playerGuideEntrySymGlitchTitle => '花屏 / 绿屏 / 音画不同步';

	/// zh-CN: 'Android：一键方案切「安卓兼容」。其它平台：关闭硬解开关走软解，或在自定义驱动与硬件加速里把解码器改 auto-safe。'
	String get playerGuideEntrySymGlitchBody => 'Android：一键方案切「安卓兼容」。其它平台：关闭硬解开关走软解，或在自定义驱动与硬件加速里把解码器改 auto-safe。';

	/// zh-CN: '低清源在高分屏发糊'
	String get playerGuideEntrySymBlurryTitle => '低清源在高分屏发糊';

	/// zh-CN: 'Windows + NVIDIA：选「RTX VSR」预设；其它 GPU：把放大算法改成 ewa_lanczossharp。'
	String get playerGuideEntrySymBlurryBody => 'Windows + NVIDIA：选「RTX VSR」预设；其它 GPU：把放大算法改成 ewa_lanczossharp。';

	/// zh-CN: '风扇狂转 / 掉帧'
	String get playerGuideEntrySymFanTitle => '风扇狂转 / 掉帧';

	/// zh-CN: '选「低配流畅」方案；仍不行就关闭硬解码开关（老设备软解反而快）。'
	String get playerGuideEntrySymFanBody => '选「低配流畅」方案；仍不行就关闭硬解码开关（老设备软解反而快）。';

	/// zh-CN: '频繁缓冲'
	String get playerGuideEntrySymBufferingTitle => '频繁缓冲';

	/// zh-CN: '选「弱网稳定」；同时检查网络代理设置——代理是直播卡顿的常见来源。'
	String get playerGuideEntrySymBufferingBody => '选「弱网稳定」；同时检查网络代理设置——代理是直播卡顿的常见来源。';

	/// zh-CN: '延迟高（连麦 / 赛事情景）'
	String get playerGuideEntrySymLatencyTitle => '延迟高（连麦 / 赛事情景）';

	/// zh-CN: '选「低延迟」方案，并调低缓冲相关属性。'
	String get playerGuideEntrySymLatencyBody => '选「低延迟」方案，并调低缓冲相关属性。';

	/// zh-CN: '有声音没画面'
	String get playerGuideEntrySymNoVideoTitle => '有声音没画面';

	/// zh-CN: '检查视频输出驱动是否被改过（null = 不渲染画面）；恢复「自动」即可。恢复播放内核默认设置也能解决。'
	String get playerGuideEntrySymNoVideoBody => '检查视频输出驱动是否被改过（null = 不渲染画面）；恢复「自动」即可。恢复播放内核默认设置也能解决。';

	/// zh-CN: '自动'
	String get optionAuto => '自动';

	/// zh-CN: '关闭'
	String get optionOff => '关闭';

	/// zh-CN: '开启'
	String get optionOn => '开启';

	/// zh-CN: '无输出'
	String get optionNoOutput => '无输出';

	/// zh-CN: '这些选项只对 mpv 内核生效。'
	String get playerAdvancedRequiresMpv => '这些选项只对 mpv 内核生效。';

	/// zh-CN: '录制目录、文件命名与容量上限。'
	String get recordingDescription => '录制目录、文件命名与容量上限。';

	/// zh-CN: '首选画质'
	String get preferredQuality => '首选画质';

	/// zh-CN: '进房间的首选清晰度；没有同名档位就近选择。'
	String get preferredQualityDesc => '进房间的首选清晰度；没有同名档位就近选择。';

	/// zh-CN: '蜂窝网络首选画质'
	String get preferredQualityCellular => '蜂窝网络首选画质';

	/// zh-CN: '移动数据下的清晰度。'
	String get preferredQualityCellularDesc => '移动数据下的清晰度。';

	/// zh-CN: '原画'
	String get qualityOriginal => '原画';

	/// zh-CN: '蓝光 8M'
	String get qualityBluRay8M => '蓝光 8M';

	/// zh-CN: '蓝光 4M'
	String get qualityBluRay4M => '蓝光 4M';

	/// zh-CN: '蓝光'
	String get qualityBluRay => '蓝光';

	/// zh-CN: '超清'
	String get qualityUltra => '超清';

	/// zh-CN: '高清'
	String get qualityHigh => '高清';

	/// zh-CN: '标清'
	String get qualityStandard => '标清';

	/// zh-CN: '流畅'
	String get qualitySmooth => '流畅';

	/// zh-CN: '默认静音'
	String get defaultMuted => '默认静音';

	/// zh-CN: '每个新房间打开时保持静音。'
	String get defaultMutedDesc => '每个新房间打开时保持静音。';

	/// zh-CN: '默认音量'
	String get defaultVolume => '默认音量';

	/// zh-CN: '新播放器默认音量：移动端 50%，桌面 100%。'
	String get defaultVolumeDesc => '新播放器默认音量：移动端 50%，桌面 100%。';

	/// zh-CN: '滚轮音量步长'
	String get volumeWheelStep => '滚轮音量步长';

	/// zh-CN: '鼠标滚轮与方向键每次调节的音量幅度。'
	String get volumeWheelStepDesc => '鼠标滚轮与方向键每次调节的音量幅度。';

	/// zh-CN: '{percent: int}%'
	String volumeWheelStepValue({required int percent}) => '${percent}%';

	/// zh-CN: '全局静音'
	String get globalMute => '全局静音';

	/// zh-CN: '静音现在与之后打开的房间、频道和视频。'
	String get globalMuteDesc => '静音现在与之后打开的房间、频道和视频。';

	/// zh-CN: '后台播放'
	String get backgroundPlay => '后台播放';

	/// zh-CN: '离开应用后继续出声。'
	String get backgroundPlayDesc => '离开应用后继续出声。';

	/// zh-CN: 'ASMR 睡眠模式'
	String get asmrSleepMode => 'ASMR 睡眠模式';

	/// zh-CN: '进直播间自动切音频，到时暂停（Android）。'
	String get asmrSleepModeDesc => '进直播间自动切音频，到时暂停（Android）。';

	/// zh-CN: 'ASMR 睡眠时长'
	String get asmrSleepTimer => 'ASMR 睡眠时长';

	/// zh-CN: '音频模式自动停止的分钟数。'
	String get asmrSleepTimerDesc => '音频模式自动停止的分钟数。';

	/// zh-CN: '自定义分钟数'
	String get asmrSleepCustomMinutes => '自定义分钟数';

	/// zh-CN: '15–1440 分钟'
	String get asmrSleepRange => '15–1440 分钟';

	/// zh-CN: '画面比例'
	String get fit => '画面比例';

	/// zh-CN: '画面在播放区域里的铺法。'
	String get fitDesc => '画面在播放区域里的铺法。';

	/// zh-CN: '默认比例'
	String get fitContain => '默认比例';

	/// zh-CN: '居中裁剪'
	String get fitCover => '居中裁剪';

	/// zh-CN: '填充屏幕'
	String get fitFill => '填充屏幕';

	/// zh-CN: '小窗显示弹幕'
	String get miniDanmakuVisible => '小窗显示弹幕';

	/// zh-CN: '弹幕显示方式'
	String get danmakuDisplayMode => '弹幕显示方式';

	/// zh-CN: '滚动覆盖'
	String get danmakuDisplayModeOverlay => '滚动覆盖';

	/// zh-CN: '底部显示'
	String get danmakuDisplayModeBottom => '底部显示';

	/// zh-CN: '播放内核'
	String get engineTitle => '播放内核';

	/// zh-CN: '直播与视频的播放内核，默认 mpv。'
	String get engineDesc => '直播与视频的播放内核，默认 mpv。';

	/// zh-CN: 'mpv 播放器'
	String get playerEngineMpv => 'mpv 播放器';

	/// zh-CN: 'IJK 播放器'
	String get playerEngineIjk => 'IJK 播放器';

	/// zh-CN: 'BetterPlayer'
	String get playerEngineBetterPlayer => 'BetterPlayer';

	/// zh-CN: '硬件解码'
	String get hardwareDecoding => '硬件解码';

	/// zh-CN: '用 GPU 解码视频，关闭则交给 CPU。'
	String get hardwareDecodingDesc => '用 GPU 解码视频，关闭则交给 CPU。';

	/// zh-CN: '返回应用时刷新关注'
	String get refreshOnResume => '返回应用时刷新关注';

	/// zh-CN: '切回应用时刷新一遍关注列表的状态。'
	String get refreshOnResumeDesc => '切回应用时刷新一遍关注列表的状态。';

	/// zh-CN: '最大并发刷新'
	String get maxConcurrentRefresh => '最大并发刷新';

	/// zh-CN: '同时查询的房间数，推荐 4。'
	String get maxConcurrentRefreshDesc => '同时查询的房间数，推荐 4。';

	/// zh-CN: '推荐'
	String get recommended => '推荐';

	/// zh-CN: '自动刷新封面'
	String get refreshThumbnails => '自动刷新封面';

	/// zh-CN: '定期清空图片缓存，封面与头像重新下载。'
	String get refreshThumbnailsDesc => '定期清空图片缓存，封面与头像重新下载。';

	/// zh-CN: '封面刷新间隔'
	String get thumbnailRefreshInterval => '封面刷新间隔';

	/// zh-CN: '首页菜单'
	String get navHomeMenuTitle => '首页菜单';

	/// zh-CN: '侧栏、抽屉与底栏的首页入口顺序。'
	String get navHomeMenuDescription => '侧栏、抽屉与底栏的首页入口顺序。';

	/// zh-CN: '编辑顺序'
	String get editOrder => '编辑顺序';

	/// zh-CN: '保存顺序'
	String get saveOrder => '保存顺序';

	/// zh-CN: '放弃未保存的排序？'
	String get discardOrderTitle => '放弃未保存的排序？';

	/// zh-CN: '退出后这次的排序不会保存。'
	String get discardOrderBody => '退出后这次的排序不会保存。';

	/// zh-CN: '放弃'
	String get discardOrderAction => '放弃';

	/// zh-CN: '继续编辑'
	String get keepEditingOrder => '继续编辑';

	/// zh-CN: '置顶'
	String get moveToTop => '置顶';

	/// zh-CN: '置底'
	String get moveToBottom => '置底';

	/// zh-CN: '至少保留一个菜单'
	String get navMenuKeepOne => '至少保留一个菜单';

	/// zh-CN: '主题'
	String get groupTheme => '主题';

	/// zh-CN: '卡片与列表'
	String get groupCards => '卡片与列表';

	/// zh-CN: '语言'
	String get groupLanguage => '语言';

	/// zh-CN: '对比度'
	String get contrast => '对比度';

	/// zh-CN: '控件边界与文字的对比强度。'
	String get contrastDescription => '控件边界与文字的对比强度。';

	/// zh-CN: '柔和'
	String get contrastSoft => '柔和';

	/// zh-CN: '标准'
	String get contrastStandard => '标准';

	/// zh-CN: '选中样式'
	String get selectionStyle => '选中样式';

	/// zh-CN: '选中行与控件的高亮方式。'
	String get selectionDescription => '选中行与控件的高亮方式。';

	/// zh-CN: '柔和'
	String get selectionSoft => '柔和';

	/// zh-CN: '强烈'
	String get selectionStrong => '强烈';

	/// zh-CN: '自动避让状态色'
	String get autoClash => '自动避让状态色';

	/// zh-CN: '主题色接近危险或成功色时自动调整。'
	String get autoClashDesc => '主题色接近危险或成功色时自动调整。';

	/// zh-CN: '背景'
	String get navBackground => '背景';

	/// zh-CN: '用图片、视频或颜色铺底。'
	String get backgroundDescription => '用图片、视频或颜色铺底。';

	/// zh-CN: '在线图片'
	String get backgroundImagesTitle => '在线图片';

	/// zh-CN: '官方、Wallhaven、Bing 与 deepin 图源。'
	String get backgroundImagesDescription => '官方、Wallhaven、Bing 与 deepin 图源。';

	/// zh-CN: '在线视频'
	String get backgroundVideosTitle => '在线视频';

	/// zh-CN: '随机图源'
	String get navRandomWallpaper => '随机图源';

	/// zh-CN: '公开随机接口取图，预览后再应用。'
	String get randomWallpaperDescription => '公开随机接口取图，预览后再应用。';

	/// zh-CN: 'iTab 动态壁纸，选中后预览再应用。'
	String get backgroundVideosDescription => 'iTab 动态壁纸，选中后预览再应用。';

	/// zh-CN: '纯色与渐变'
	String get backgroundColorsTitle => '纯色与渐变';

	/// zh-CN: '调色板与渐变预设。'
	String get backgroundColorsDescription => '调色板与渐变预设。';

	/// zh-CN: '从设备'
	String get backgroundDeviceTitle => '从设备';

	/// zh-CN: '上传图片或视频，或填写网络地址。'
	String get backgroundDeviceDescription => '上传图片或视频，或填写网络地址。';

	/// zh-CN: '图片与视频'
	String get backgroundPreviewKind => '图片与视频';

	/// zh-CN: '上一张'
	String get backgroundPreviewPrevious => '上一张';

	/// zh-CN: '下一张'
	String get backgroundPreviewNext => '下一张';

	/// zh-CN: '换一张'
	String get backgroundPreviewShuffle => '换一张';

	/// zh-CN: '壁纸预览'
	String get backgroundPreviewTitle => '壁纸预览';

	/// zh-CN: '更换背景'
	String get backgroundChange => '更换背景';

	/// zh-CN: '图片'
	String get backgroundImage => '图片';

	/// zh-CN: '视频'
	String get backgroundVideo => '视频';

	/// zh-CN: '图片地址'
	String get backgroundImageAddress => '图片地址';

	/// zh-CN: '视频地址'
	String get backgroundVideoAddress => '视频地址';

	/// zh-CN: '当前使用'
	String get backgroundAddressInUse => '当前使用';

	/// zh-CN: 'https://…'
	String get backgroundAddressHint => 'https://…';

	/// zh-CN: '应用'
	String get backgroundApply => '应用';

	/// zh-CN: '地址需要是 http(s) 链接'
	String get backgroundInvalidUrl => '地址需要是 http(s) 链接';

	/// zh-CN: '导入失败'
	String get backgroundImportFailed => '导入失败';

	/// zh-CN: '删除导入的文件？'
	String get backgroundRemoveTitle => '删除导入的文件？';

	/// zh-CN: '将从应用中删除该文件的副本，背景回落到主题底色；你选择的原始文件不受影响。'
	String get backgroundRemoveDesc => '将从应用中删除该文件的副本，背景回落到主题底色；你选择的原始文件不受影响。';

	/// zh-CN: '拖入的文件类型不支持'
	String get backgroundDropUnsupported => '拖入的文件类型不支持';

	/// zh-CN: '无法打开文件选择器'
	String get backgroundPickFailed => '无法打开文件选择器';

	/// zh-CN: '正在复制文件…'
	String get backgroundBusy => '正在复制文件…';

	/// zh-CN: '显示'
	String get backgroundDisplay => '显示';

	/// zh-CN: '填充方式'
	String get backgroundFit => '填充方式';

	/// zh-CN: '图片或视频铺满窗口的方式；纯色与渐变不适用。'
	String get backgroundFitDescription => '图片或视频铺满窗口的方式；纯色与渐变不适用。';

	/// zh-CN: '裁切填满'
	String get backgroundFitCover => '裁切填满';

	/// zh-CN: '完整显示'
	String get backgroundFitContain => '完整显示';

	/// zh-CN: '拉伸填满'
	String get backgroundFitFill => '拉伸填满';

	/// zh-CN: '适应宽度'
	String get backgroundFitWidth => '适应宽度';

	/// zh-CN: '适应高度'
	String get backgroundFitHeight => '适应高度';

	/// zh-CN: '原始大小'
	String get backgroundFitNone => '原始大小';

	/// zh-CN: '缩小'
	String get backgroundFitScaleDown => '缩小';

	/// zh-CN: '蒙层浓度'
	String get backgroundMask => '蒙层浓度';

	/// zh-CN: '壁纸上的压暗或提亮蒙层；越浓文字越清楚。'
	String get backgroundMaskDescription => '壁纸上的压暗或提亮蒙层；越浓文字越清楚。';

	/// zh-CN: '蒙层模式'
	String get backgroundScrimMode => '蒙层模式';

	/// zh-CN: '自动按文字清晰度加深蒙层。'
	String get backgroundScrimModeDescription => '自动按文字清晰度加深蒙层。';

	/// zh-CN: '自动'
	String get backgroundScrimAuto => '自动';

	/// zh-CN: '自定义'
	String get backgroundScrimCustom => '自定义';

	/// zh-CN: '关闭'
	String get backgroundScrimOff => '关闭';

	/// zh-CN: '背景模糊'
	String get backgroundOverlayBlur => '背景模糊';

	/// zh-CN: '模糊壁纸本身；0 保持清晰。'
	String get backgroundOverlayBlurDescription => '模糊壁纸本身；0 保持清晰。';

	/// zh-CN: '回到主题底色，已保存的媒体仍保留。'
	String get backgroundClearDescription => '回到主题底色，已保存的媒体仍保留。';

	/// zh-CN: '清除背景'
	String get backgroundClear => '清除背景';

	/// zh-CN: '界面玻璃'
	String get backgroundGlass => '界面玻璃';

	/// zh-CN: '弹窗与浮层、列表与卡片分别调不透明度。'
	String get backgroundGlassDescription => '弹窗与浮层、列表与卡片分别调不透明度。';

	/// zh-CN: '玻璃模式'
	String get backgroundGlassMode => '玻璃模式';

	/// zh-CN: '跟随系统'
	String get backgroundGlassModeSystem => '跟随系统';

	/// zh-CN: '始终开启'
	String get backgroundGlassModeAlways => '始终开启';

	/// zh-CN: '降低玻璃效果'
	String get backgroundGlassModeReduced => '降低玻璃效果';

	/// zh-CN: '关闭玻璃'
	String get backgroundGlassModeOff => '关闭玻璃';

	/// zh-CN: '弹窗与浮层不透明度'
	String get backgroundGlassFloating => '弹窗与浮层不透明度';

	/// zh-CN: '对话框、菜单、提示与底部导航共用。'
	String get backgroundGlassFloatingDescription => '对话框、菜单、提示与底部导航共用。';

	/// zh-CN: '列表与卡片不透明度'
	String get backgroundGlassSurface => '列表与卡片不透明度';

	/// zh-CN: '卡片、列表与输入框底色。'
	String get backgroundGlassSurfaceDescription => '卡片、列表与输入框底色。';

	/// zh-CN: '检查更新'
	String get checkUpdate => '检查更新';

	/// zh-CN: '从发行页读取最新版本。'
	String get checkUpdateDesc => '从发行页读取最新版本。';

	/// zh-CN: '正在检查更新…'
	String get checkingUpdate => '正在检查更新…';

	/// zh-CN: '可更新到 {version}'
	String updateAvailable({required Object version}) => '可更新到 ${version}';

	/// zh-CN: '已是最新版本'
	String get upToDate => '已是最新版本';

	/// zh-CN: '检查更新失败'
	String get updateCheckFailed => '检查更新失败';

	/// zh-CN: '查看更新'
	String get viewUpdate => '查看更新';

	/// zh-CN: '版本更新'
	String get updatePanelTitle => '版本更新';

	/// zh-CN: '构建 {build}'
	String updateBuild({required Object build}) => '构建 ${build}';

	/// zh-CN: '打开下载页'
	String get openDownload => '打开下载页';

	/// zh-CN: '版本记录'
	String get releaseHistory => '版本记录';

	/// zh-CN: '历次发布与更新内容。'
	String get releaseHistoryDesc => '历次发布与更新内容。';

	/// zh-CN: '暂无发布记录'
	String get releaseHistoryEmpty => '暂无发布记录';

	/// zh-CN: '发行记录加载失败'
	String get releaseHistoryFailed => '发行记录加载失败';

	/// zh-CN: '预览版'
	String get prerelease => '预览版';

	/// zh-CN: '稍后再说'
	String get updateLater => '稍后再说';

	/// zh-CN: '下载安装包'
	String get downloadInstaller => '下载安装包';

	/// zh-CN: '其他构建'
	String get downloadOtherBuilds => '其他构建';

	/// zh-CN: '获取安装包'
	String get downloadTitle => '获取安装包';

	/// zh-CN: '最新版本'
	String get downloadLatest => '最新版本';

	/// zh-CN: '选与本机匹配的安装包。'
	String get downloadHint => '选与本机匹配的安装包。';

	/// zh-CN: '下载'
	String get downloadAction => '下载';

	/// zh-CN: '{count} 次下载'
	String downloadCount({required Object count}) => '${count} 次下载';

	/// zh-CN: '无法读取发布文件列表'
	String get downloadFailed => '无法读取发布文件列表';

	/// zh-CN: '这个发布没有可下载的文件'
	String get downloadEmpty => '这个发布没有可下载的文件';

	/// zh-CN: '这个发布没有匹配本机的安装包，已打开发布页。'
	String get downloadNoBuild => '这个发布没有匹配本机的安装包，已打开发布页。';

	/// zh-CN: '{received} / {total}'
	String downloadProgress({required Object received, required Object total}) => '${received} / ${total}';

	/// zh-CN: '已下载 {received}'
	String downloadProgressUnknown({required Object received}) => '已下载 ${received}';

	/// zh-CN: '已保存到 {path}'
	String downloadSavedTo({required Object path}) => '已保存到 ${path}';

	/// zh-CN: '下载已取消，未保留部分文件。'
	String get downloadCancelled => '下载已取消，未保留部分文件。';

	/// zh-CN: '将移除所有已完成任务的记录，已下载的文件不受影响。'
	String get downloadClearFinishedBody => '将移除所有已完成任务的记录，已下载的文件不受影响。';

	/// zh-CN: '打开文件'
	String get downloadOpenFile => '打开文件';

	/// zh-CN: '打开所在文件夹'
	String get downloadOpenFolder => '打开所在文件夹';

	/// zh-CN: '无法打开该文件'
	String get downloadOpenFailed => '无法打开该文件';

	/// zh-CN: '已加入下载：{title}'
	String downloadQueued({required Object title}) => '已加入下载：${title}';

	/// zh-CN: '查看'
	String get downloadManagerView => '查看';

	/// zh-CN: '下载管理'
	String get downloadManagerTitle => '下载管理';

	/// zh-CN: '壁纸的下载任务、记录与保存目录。'
	String get downloadManagerDesc => '壁纸的下载任务、记录与保存目录。';

	/// zh-CN: '还没有下载记录'
	String get downloadManagerEmpty => '还没有下载记录';

	/// zh-CN: '在预览或图库点「下载」，任务会出现在这里。'
	String get downloadManagerEmptyDesc => '在预览或图库点「下载」，任务会出现在这里。';

	/// zh-CN: '下载中'
	String get downloadStatusRunning => '下载中';

	/// zh-CN: '剩余 {time}'
	String downloadEta({required Object time}) => '剩余 ${time}';

	/// zh-CN: '{hours}时{minutes}分'
	String downloadEtaHM({required Object hours, required Object minutes}) => '${hours}时${minutes}分';

	/// zh-CN: '{minutes}分{seconds}秒'
	String downloadEtaMS({required Object minutes, required Object seconds}) => '${minutes}分${seconds}秒';

	/// zh-CN: '{seconds}秒'
	String downloadEtaS({required Object seconds}) => '${seconds}秒';

	/// zh-CN: '下载中…'
	String get downloadPercentUnknown => '下载中…';

	/// zh-CN: '{count: int} 个任务 · {active: int} 个进行中'
	String downloadTaskCount({required int count, required int active}) => '${count} 个任务 · ${active} 个进行中';

	/// zh-CN: '还没有下载任务'
	String get downloadQueueEmpty => '还没有下载任务';

	/// zh-CN: '已完成'
	String get downloadStatusDone => '已完成';

	/// zh-CN: '下载失败'
	String get downloadStatusFailed => '下载失败';

	/// zh-CN: '移除记录'
	String get downloadRemove => '移除记录';

	/// zh-CN: '删除'
	String get downloadDelete => '删除';

	/// zh-CN: '只移除这条记录，不会删除已保存的文件。'
	String get downloadRemoveBody => '只移除这条记录，不会删除已保存的文件。';

	/// zh-CN: '清除已完成'
	String get downloadClearFinished => '清除已完成';

	/// zh-CN: '这个文件正在下载'
	String get downloadDuplicateRunning => '这个文件正在下载';

	/// zh-CN: '这个文件已经下载过了'
	String get downloadDuplicateDone => '这个文件已经下载过了';

	/// zh-CN: '打开文件夹'
	String get downloadManagerOpenFolder => '打开文件夹';

	/// zh-CN: '全部'
	String get downloadFilterAll => '全部';

	/// zh-CN: '没有符合这个状态的记录'
	String get downloadFilterEmpty => '没有符合这个状态的记录';

	/// zh-CN: '换一个筛选，或先去视频页添加下载。'
	String get downloadFilterEmptyDesc => '换一个筛选，或先去视频页添加下载。';

	/// zh-CN: '按类型筛选'
	String get downloadKindFilter => '按类型筛选';

	/// zh-CN: '筛选'
	String get downloadFilterLabel => '筛选';

	/// zh-CN: '只看还能打开的文件'
	String get downloadFilterPlayable => '只看还能打开的文件';

	/// zh-CN: '清空筛选'
	String get downloadFilterReset => '清空筛选';

	/// zh-CN: '重新检查文件'
	String get downloadRecheck => '重新检查文件';

	/// zh-CN: '已重新检查文件'
	String get downloadRecheckDone => '已重新检查文件';

	/// zh-CN: '并入当前目录'
	String get downloadMerge => '并入当前目录';

	/// zh-CN: '另有 {count} 个已完成文件在其他目录'
	String downloadMergeDesc({required Object count}) => '另有 ${count} 个已完成文件在其他目录';

	/// zh-CN: '把其他目录的已完成文件并入当前目录？'
	String get downloadMergeTitle => '把其他目录的已完成文件并入当前目录？';

	/// zh-CN: '{count} 个已完成的文件在其他目录。同一个磁盘内只做改名；跨磁盘先复制、核对字节数，核对通过才删源。任一文件失败都原样留在原目录，记录仍指向它，不会留下断链。没下完的与下载中的不在其列。'
	String downloadMergeBody({required Object count}) => '${count} 个已完成的文件在其他目录。同一个磁盘内只做改名；跨磁盘先复制、核对字节数，核对通过才删源。任一文件失败都原样留在原目录，记录仍指向它，不会留下断链。没下完的与下载中的不在其列。';

	/// zh-CN: '正在并入 {done}/{total}：{name}'
	String downloadMergeRunning({required Object done, required Object total, required Object name}) => '正在并入 ${done}/${total}：${name}';

	/// zh-CN: '已并入 {count} 个文件'
	String downloadMergeDone({required Object count}) => '已并入 ${count} 个文件';

	/// zh-CN: '已并入 {moved} 个，{failed} 个未完成'
	String downloadMergePartial({required Object moved, required Object failed}) => '已并入 ${moved} 个，${failed} 个未完成';

	/// zh-CN: '并入失败：目标目录无法创建，文件未移动'
	String get downloadMergeFailed => '并入失败：目标目录无法创建，文件未移动';

	/// zh-CN: '文件'
	String get downloadColumnFile => '文件';

	/// zh-CN: '大小'
	String get downloadColumnSize => '大小';

	/// zh-CN: '时间'
	String get downloadColumnTime => '时间';

	/// zh-CN: '操作'
	String get downloadColumnActions => '操作';

	/// zh-CN: '搜索下载记录'
	String get downloadSearchPlaceholder => '搜索下载记录';

	/// zh-CN: '下载中 {percent}%'
	String downloadPercent({required Object percent}) => '下载中 ${percent}%';

	/// zh-CN: '已暂停'
	String get downloadStatusPaused => '已暂停';

	/// zh-CN: '已加载 {shown} / {total}'
	String downloadLoadedCount({required Object shown, required Object total}) => '已加载 ${shown} / ${total}';

	/// zh-CN: '正在加载更多…'
	String get downloadLoadingMore => '正在加载更多…';

	/// zh-CN: '下载设置'
	String get downloadSettings => '下载设置';

	/// zh-CN: '点击进入预览'
	String get downloadDetailPreview => '点击进入预览';

	/// zh-CN: '保存路径'
	String get downloadInfoPath => '保存路径';

	/// zh-CN: '文件大小'
	String get downloadInfoSize => '文件大小';

	/// zh-CN: '下载时间'
	String get downloadInfoTime => '下载时间';

	/// zh-CN: '已选 {count} 项'
	String downloadSelectedCount({required Object count}) => '已选 ${count} 项';

	/// zh-CN: '删除所选（{count}）'
	String downloadDeleteSelected({required Object count}) => '删除所选（${count}）';

	/// zh-CN: '全部删除'
	String get downloadDeleteAll => '全部删除';

	/// zh-CN: '暂停'
	String get downloadPause => '暂停';

	/// zh-CN: '继续下载'
	String get downloadResume => '继续下载';

	/// zh-CN: '共 {total} 项'
	String downloadSummary({required Object total}) => '共 ${total} 项';

	/// zh-CN: '共 {total} 个任务 · {running} 个正在下载'
	String downloadSummaryMoving({required Object total, required Object running}) => '共 ${total} 个任务 · ${running} 个正在下载';

	/// zh-CN: '发布页'
	String get openReleasePage => '发布页';

	/// zh-CN: '展开更新内容'
	String get releaseExpand => '展开更新内容';

	/// zh-CN: '收起更新内容'
	String get releaseCollapse => '收起更新内容';

	/// zh-CN: '安卓'
	String get releaseOsAndroid => '安卓';

	/// zh-CN: 'iOS'
	String get releaseOsIos => 'iOS';

	/// zh-CN: 'Windows'
	String get releaseOsWindows => 'Windows';

	/// zh-CN: 'macOS'
	String get releaseOsMacos => 'macOS';

	/// zh-CN: 'Linux'
	String get releaseOsLinux => 'Linux';

	/// zh-CN: '其他平台'
	String get releaseOsOther => '其他平台';

	/// zh-CN: 'APK 安装包'
	String get releaseKindApk => 'APK 安装包';

	/// zh-CN: 'IPA'
	String get releaseKindIpa => 'IPA';

	/// zh-CN: '安装程序'
	String get releaseKindInstaller => '安装程序';

	/// zh-CN: 'DMG 磁盘映像'
	String get releaseKindDmg => 'DMG 磁盘映像';

	/// zh-CN: 'MSIX 应用包'
	String get releaseKindMsix => 'MSIX 应用包';

	/// zh-CN: 'DEB 软件包'
	String get releaseKindDeb => 'DEB 软件包';

	/// zh-CN: 'tar.gz 归档'
	String get releaseKindTarGz => 'tar.gz 归档';

	/// zh-CN: '便携版压缩包'
	String get releaseKindPortable => '便携版压缩包';

	/// zh-CN: '文件'
	String get releaseKindOther => '文件';

	/// zh-CN: '至少保留一个平台'
	String get sitesKeepOne => '至少保留一个平台';

	/// zh-CN: '保存失败，请稍后再试'
	String get sitesSaveFailed => '保存失败，请稍后再试';

	/// zh-CN: '离开应用时自动小窗'
	String get autoPip => '离开应用时自动小窗';

	/// zh-CN: '离开应用时把画面留在系统小窗，需悬浮窗权限。'
	String get autoPipDesc => '离开应用时把画面留在系统小窗，需悬浮窗权限。';

	/// zh-CN: '直播间小窗播放'
	String get floatPlay => '直播间小窗播放';

	/// zh-CN: '离开直播间时接续到小窗。'
	String get floatPlayDesc => '离开直播间时接续到小窗。';

	/// zh-CN: '视频页小窗播放'
	String get videoFloatWindow => '视频页小窗播放';

	/// zh-CN: '显示「小窗」按钮；退出时接续小窗。'
	String get videoFloatWindowDesc => '显示「小窗」按钮；退出时接续小窗。';

	/// zh-CN: '小窗始终置顶'
	String get windowsPipAlwaysOnTop => '小窗始终置顶';

	/// zh-CN: '小窗始终置顶。'
	String get windowsPipAlwaysOnTopDesc => '小窗始终置顶。';

	/// zh-CN: '记住小窗位置'
	String get rememberPipPosition => '记住小窗位置';

	/// zh-CN: '下次回到上次的尺寸、位置和显示器。'
	String get rememberPipPositionDesc => '下次回到上次的尺寸、位置和显示器。';

	/// zh-CN: '小窗基准尺寸'
	String get windowsPipBaseSize => '小窗基准尺寸';

	/// zh-CN: '横向取长边，竖向取高；范围 200–720。'
	String get windowsPipBaseSizeDesc => '横向取长边，竖向取高；范围 200–720。';

	/// zh-CN: '小窗最小宽度'
	String get windowsPipMinWidth => '小窗最小宽度';

	/// zh-CN: '小窗最小宽度，100–320。'
	String get windowsPipMinWidthDesc => '小窗最小宽度，100–320。';

	/// zh-CN: '小窗最小高度'
	String get windowsPipMinHeight => '小窗最小高度';

	/// zh-CN: '小窗最小高度，60–240。'
	String get windowsPipMinHeightDesc => '小窗最小高度，60–240。';

	/// zh-CN: '自动全屏'
	String get fullscreenDefault => '自动全屏';

	/// zh-CN: '当进入直播播放页，自动进入全屏'
	String get fullscreenDefaultDesc => '当进入直播播放页，自动进入全屏';

	/// zh-CN: '竖屏滑动换直播间'
	String get portraitSwipeSwitch => '竖屏滑动换直播间';

	/// zh-CN: '滑动竖屏画面中段切换直播间。'
	String get portraitSwipeSwitchDesc => '滑动竖屏画面中段切换直播间。';

	/// zh-CN: '播放时保持屏幕常亮'
	String get keepScreenOn => '播放时保持屏幕常亮';

	/// zh-CN: '播放时屏幕不休眠，暂停后恢复。'
	String get keepScreenOnDesc => '播放时屏幕不休眠，暂停后恢复。';

	/// zh-CN: '控制条自动隐藏'
	String get controlsAutoHide => '控制条自动隐藏';

	/// zh-CN: '播放时空闲这么久后隐藏控制条。'
	String get controlsAutoHideDesc => '播放时空闲这么久后隐藏控制条。';

	/// zh-CN: '{count: int} 秒'
	String controlsAutoHideValue({required int count}) => '${count} 秒';

	/// zh-CN: '常显'
	String get controlsAutoHideAlways => '常显';

	/// zh-CN: '观众指标'
	String get navAudience => '观众指标';

	/// zh-CN: '卡片人数口径、真实在线优先与平台开关。'
	String get audiencePageDescription => '卡片人数口径、真实在线优先与平台开关。';

	/// zh-CN: '分区'
	String get searchSections => '分区';

	/// zh-CN: '具体设置'
	String get searchRows => '具体设置';

	/// zh-CN: '还有 {count} 条未显示'
	String searchRowsMore({required Object count}) => '还有 ${count} 条未显示';

	/// zh-CN: '观众数显示'
	String get audienceMetric => '观众数显示';

	/// zh-CN: '热门、关注等卡片优先展示的观众指标。'
	String get audienceMetricDesc => '热门、关注等卡片优先展示的观众指标。';

	/// zh-CN: '跟随平台'
	String get audienceAutomatic => '跟随平台';

	/// zh-CN: '在线观众'
	String get audienceOnline => '在线观众';

	/// zh-CN: '热度'
	String get audiencePopularity => '热度';

	/// zh-CN: '累计观看'
	String get audienceTotal => '累计观看';

	/// zh-CN: '卡片显示与排行方式'
	String get audienceDisplayGroup => '卡片显示与排行方式';

	/// zh-CN: '真实在线人数'
	String get audienceRealOnlineGroup => '真实在线人数';

	/// zh-CN: '真实在线人数优先'
	String get audienceRealOnline => '真实在线人数优先';

	/// zh-CN: '跟随平台：有在线数的用它，其余保留热度。'
	String get audienceRealOnlineDesc => '跟随平台：有在线数的用它，其余保留热度。';

	/// zh-CN: '真实在线平台'
	String get audiencePlatformsGroup => '真实在线平台';

	/// zh-CN: '来源：房间列表/详情，可直接排行'
	String get audienceSourceRoomList => '来源：房间列表/详情，可直接排行';

	/// zh-CN: '来源：进入直播间后的实时消息'
	String get audienceSourceRoomRealtime => '来源：进入直播间后的实时消息';

	/// zh-CN: '仅热度或累计观看的平台'
	String get audienceHeatOnlyGroup => '仅热度或累计观看的平台';

	/// zh-CN: '纯色'
	String get backgroundSolid => '纯色';

	/// zh-CN: '渐变'
	String get backgroundGradient => '渐变';

	/// zh-CN: '没有可用的壁纸'
	String get backgroundLibraryEmpty => '没有可用的壁纸';

	/// zh-CN: '图库加载失败'
	String get backgroundLibraryFailed => '图库加载失败';

	/// zh-CN: '已应用为背景'
	String get backgroundLibraryApplied => '已应用为背景';

	/// zh-CN: '官方壁纸'
	String get wallpaperSourceOfficial => '官方壁纸';

	/// zh-CN: 'Wallhaven'
	String get wallpaperSourceWallhaven => 'Wallhaven';

	/// zh-CN: '必应壁纸'
	String get wallpaperSourceBing => '必应壁纸';

	/// zh-CN: 'deepin'
	String get wallpaperSourceDeepin => 'deepin';

	/// zh-CN: '动态壁纸'
	String get wallpaperSourceVideo => '动态壁纸';

	/// zh-CN: '自然'
	String get wallpaperCategoryNature => '自然';

	/// zh-CN: '动漫'
	String get wallpaperCategoryAnime => '动漫';

	/// zh-CN: '艺术'
	String get wallpaperCategoryArt => '艺术';

	/// zh-CN: '建筑'
	String get wallpaperCategoryArchitecture => '建筑';

	/// zh-CN: '生命'
	String get wallpaperCategoryLife => '生命';

	/// zh-CN: '纹理'
	String get wallpaperCategoryTexture => '纹理';

	/// zh-CN: '其他'
	String get wallpaperCategoryOther => '其他';

	/// zh-CN: '热门'
	String get wallpaperCategoryPopular => '热门';

	/// zh-CN: '极简主义'
	String get wallpaperCategoryMinimalism => '极简主义';

	/// zh-CN: '图案'
	String get wallpaperCategoryPatterns => '图案';

	/// zh-CN: '风景'
	String get wallpaperCategoryLandscape => '风景';

	/// zh-CN: 'Cosplay'
	String get wallpaperCategoryCosplay => 'Cosplay';

	/// zh-CN: '蜘蛛侠'
	String get wallpaperCategorySpiderMan => '蜘蛛侠';

	/// zh-CN: '吉卜力'
	String get wallpaperCategoryGhibli => '吉卜力';

	/// zh-CN: '火影忍者'
	String get wallpaperCategoryNaruto => '火影忍者';

	/// zh-CN: '科幻'
	String get wallpaperCategorySciFi => '科幻';

	/// zh-CN: '日漫'
	String get wallpaperCategoryAnimeWallhaven => '日漫';

	/// zh-CN: '动漫女孩'
	String get wallpaperCategoryAnimeGirls => '动漫女孩';

	/// zh-CN: '赛博朋克'
	String get wallpaperCategoryCyberpunk => '赛博朋克';

	/// zh-CN: '像素艺术'
	String get wallpaperCategoryPixelArt => '像素艺术';

	/// zh-CN: '艺术画'
	String get wallpaperCategoryArtwork => '艺术画';

	/// zh-CN: '城市景观'
	String get wallpaperCategoryCityscape => '城市景观';

	/// zh-CN: '数字艺术'
	String get wallpaperCategoryDigitalArt => '数字艺术';

	/// zh-CN: '奇幻艺术'
	String get wallpaperCategoryFantasyArt => '奇幻艺术';

	/// zh-CN: '最终幻想'
	String get wallpaperCategoryFinalFantasy => '最终幻想';

	/// zh-CN: '标签管理'
	String get tagManagement => '标签管理';

	/// zh-CN: '自定义和管理直播间的过滤标签'
	String get tagManagementDesc => '自定义和管理直播间的过滤标签';

	/// zh-CN: '添加标签'
	String get tagAdd => '添加标签';

	/// zh-CN: '编辑标签'
	String get tagEdit => '编辑标签';

	/// zh-CN: '移到最前'
	String get tagPin => '移到最前';

	/// zh-CN: '保存'
	String get tagSaveAction => '保存';

	/// zh-CN: '标签名称'
	String get tagNameLabel => '标签名称';

	/// zh-CN: '例如“常看”“睡前听”'
	String get tagNameHint => '例如“常看”“睡前听”';

	/// zh-CN: '备注描述（可选）'
	String get tagNoteLabel => '备注描述（可选）';

	/// zh-CN: '给这个标签写一句备注'
	String get tagNoteHint => '给这个标签写一句备注';

	/// zh-CN: '标签名称不能为空'
	String get tagNameEmpty => '标签名称不能为空';

	/// zh-CN: '已存在同名标签'
	String get tagNameDuplicate => '已存在同名标签';

	/// zh-CN: '标签更改未保存，请重试'
	String get tagSaveFailed => '标签更改未保存，请重试';

	/// zh-CN: '这个标签已在别处被删除或修改'
	String get tagStale => '这个标签已在别处被删除或修改';

	/// zh-CN: '已添加标签“{name: String}”'
	String tagAddedToast({required String name}) => '已添加标签“${name}”';

	/// zh-CN: '已保存标签“{name: String}”'
	String tagSavedToast({required String name}) => '已保存标签“${name}”';

	/// zh-CN: '已删除标签“{name: String}”'
	String tagDeletedToast({required String name}) => '已删除标签“${name}”';

	/// zh-CN: '确定要永久删除标签“{name: String}”吗？'
	String tagDeleteTitle({required String name}) => '确定要永久删除标签“${name}”吗？';

	/// zh-CN: '{count: int} 个直播间会移出该标签，不会被取消关注。'
	String tagDeleteRoomsHint({required int count}) => '${count} 个直播间会移出该标签，不会被取消关注。';

	/// zh-CN: '该标签还没有直播间在使用。'
	String get tagDeleteBody => '该标签还没有直播间在使用。';

	/// zh-CN: '暂无自定义标签'
	String get tagEmptyTitle => '暂无自定义标签';

	/// zh-CN: '在关注页卡片的菜单里给房间加标签。'
	String get tagEmptyHint => '在关注页卡片的菜单里给房间加标签。';

	/// zh-CN: '拖动左侧把手调整顺序，关注页的标签栏按这个顺序显示。'
	String get tagSortTip => '拖动左侧把手调整顺序，关注页的标签栏按这个顺序显示。';

	/// zh-CN: '{count: int} 个直播间'
	String tagRooms({required int count}) => '${count} 个直播间';

	/// zh-CN: '显示不能直接播放的直播'
	String get showUnplayableTitle => '显示不能直接播放的直播';

	/// zh-CN: '付费、加锁房间也进热门与分区。'
	String get showUnplayableDesc => '付费、加锁房间也进热门与分区。';

	/// zh-CN: '小窗自由比例'
	String get windowsPipFreeAspect => '小窗自由比例';

	/// zh-CN: '可自由压高度或拉宽度；关闭则保持视频形状。'
	String get windowsPipFreeAspectDesc => '可自由压高度或拉宽度；关闭则保持视频形状。';

	/// zh-CN: '重置小窗位置和大小'
	String get windowsPipResetPosition => '重置小窗位置和大小';

	/// zh-CN: '清除记住的尺寸与位置。'
	String get windowsPipResetPositionDesc => '清除记住的尺寸与位置。';

	/// zh-CN: '确定要清除已保存的小窗位置和大小吗？'
	String get windowsPipResetPositionConfirm => '确定要清除已保存的小窗位置和大小吗？';

	/// zh-CN: '重置'
	String get windowsPipResetAction => '重置';

	/// zh-CN: '已清除保存的小窗位置和大小'
	String get windowsPipResetPositionSuccess => '已清除保存的小窗位置和大小';

	/// zh-CN: '清除失败，请稍后再试'
	String get windowsPipResetPositionFailed => '清除失败，请稍后再试';

	/// zh-CN: '适应高度'
	String get fitHeight => '适应高度';

	/// zh-CN: '适应宽度'
	String get fitWidth => '适应宽度';

	/// zh-CN: '等比缩小'
	String get fitScaleDown => '等比缩小';

	/// zh-CN: '隐藏表情'
	String get styleNoEmoji => '隐藏表情';

	/// zh-CN: '顶部留白'
	String get styleTopMargin => '顶部留白';

	/// zh-CN: '底部留白'
	String get styleBottomMargin => '底部留白';

	/// zh-CN: '房间卡片'
	String get roomCardSettingsTitle => '房间卡片';

	/// zh-CN: '选择卡片显示哪些信息，全设备共用。'
	String get roomCardSettingsDescription => '选择卡片显示哪些信息，全设备共用。';

	/// zh-CN: '卡片预览'
	String get roomCardPreview => '卡片预览';

	/// zh-CN: '今晚八点，一起聊聊新番和游戏'
	String get roomCardPreviewTitle => '今晚八点，一起聊聊新番和游戏';

	/// zh-CN: '夜色电台'
	String get roomCardPreviewAnchor => '夜色电台';

	/// zh-CN: '游戏分区'
	String get roomCardPreviewArea => '游戏分区';

	/// zh-CN: '改动会立即反映在这张卡片上。'
	String get roomCardPreviewHint => '改动会立即反映在这张卡片上。';

	/// zh-CN: '显示内容'
	String get roomCardVisibleContent => '显示内容';

	/// zh-CN: '标题'
	String get roomCardShowTitle => '标题';

	/// zh-CN: '房间分区'
	String get roomCardShowCoverTitle => '房间分区';

	/// zh-CN: '直播状态'
	String get roomCardShowStatus => '直播状态';

	/// zh-CN: '主播头像'
	String get roomCardShowAvatar => '主播头像';

	/// zh-CN: '主播名称'
	String get roomCardShowAnchor => '主播名称';

	/// zh-CN: '平台显示'
	String get roomCardShowPlatform => '平台显示';

	/// zh-CN: '热度'
	String get roomCardShowAudience => '热度';

	/// zh-CN: '回放'
	String get roomCardReplay => '回放';

	/// zh-CN: '恢复默认显示'
	String get roomCardResetCurrent => '恢复默认显示';

	/// zh-CN: '恢复默认显示？'
	String get roomCardResetConfirmTitle => '恢复默认显示？';

	/// zh-CN: '所有显示项回到默认，当前选择会丢失。'
	String get roomCardResetConfirmBody => '所有显示项回到默认，当前选择会丢失。';

	/// zh-CN: '预览'
	String get backgroundPreviewMedia => '预览';

	/// zh-CN: '复制色值'
	String get backgroundCopyColor => '复制色值';

	/// zh-CN: '复制渐变'
	String get backgroundCopyGradient => '复制渐变';

	/// zh-CN: '复制地址'
	String get backgroundCopyAddress => '复制地址';

	/// zh-CN: '下载失败'
	String get backgroundDownloadFailed => '下载失败';

	/// zh-CN: '刷新缩略图'
	String get cacheRefreshThumbnails => '刷新缩略图';

	/// zh-CN: '清空封面、头像与图标缓存。'
	String get cacheRefreshThumbnailsDesc => '清空封面、头像与图标缓存。';

	/// zh-CN: '缩略图已刷新'
	String get cacheRefreshThumbnailsDone => '缩略图已刷新';

	/// zh-CN: '默认'
	String get storageFolderDefaultLabel => '默认';

	/// zh-CN: '自定义'
	String get storageFolderCustomLabel => '自定义';

	/// zh-CN: '无法选择下载目录'
	String get storageFolderPickFailed => '无法选择下载目录';

	/// zh-CN: '恢复默认目录失败'
	String get storageFoldersResetFailed => '恢复默认目录失败';

	/// zh-CN: '所选目录无法写入：请授予存储权限，或改用默认目录。'
	String get storageFolderPermissionHint => '所选目录无法写入：请授予存储权限，或改用默认目录。';

	/// zh-CN: 'Twitch 目录语言'
	String get twitchLanguages => 'Twitch 目录语言';

	/// zh-CN: '只显示所选语言的直播；不选则显示全部。'
	String get twitchLanguagesDesc => '只显示所选语言的直播；不选则显示全部。';

	/// zh-CN: '全部语言'
	String get twitchAllLanguages => '全部语言';

	/// zh-CN: '中文 + 韩语'
	String get twitchLegacyLanguages => '中文 + 韩语';

	/// zh-CN: '按主播语言过滤 Twitch 热门与分区目录。'
	String get twitchLanguagesHint => '按主播语言过滤 Twitch 热门与分区目录。';

	/// zh-CN: '中文'
	String get twitchLanguage_zh => '中文';

	/// zh-CN: '英语'
	String get twitchLanguage_en => '英语';

	/// zh-CN: '韩语'
	String get twitchLanguage_ko => '韩语';

	/// zh-CN: '日语'
	String get twitchLanguage_ja => '日语';

	/// zh-CN: '西班牙语'
	String get twitchLanguage_es => '西班牙语';

	/// zh-CN: '葡萄牙语'
	String get twitchLanguage_pt => '葡萄牙语';

	/// zh-CN: '德语'
	String get twitchLanguage_de => '德语';

	/// zh-CN: '法语'
	String get twitchLanguage_fr => '法语';

	/// zh-CN: '俄语'
	String get twitchLanguage_ru => '俄语';

	/// zh-CN: '意大利语'
	String get twitchLanguage_it => '意大利语';

	/// zh-CN: '泰语'
	String get twitchLanguage_th => '泰语';

	/// zh-CN: '越南语'
	String get twitchLanguage_vi => '越南语';

	/// zh-CN: '印度尼西亚语'
	String get twitchLanguage_id => '印度尼西亚语';

	/// zh-CN: '土耳其语'
	String get twitchLanguage_tr => '土耳其语';

	/// zh-CN: '波兰语'
	String get twitchLanguage_pl => '波兰语';

	/// zh-CN: '按住冻结'
	String get holdDanmakuOnPress => '按住冻结';

	/// zh-CN: '按住时暂停，松手继续。'
	String get holdDanmakuOnPressDesc => '按住时暂停，松手继续。';

	/// zh-CN: 'YouTube 显示全部聊天'
	String get youtubeAllChat => 'YouTube 显示全部聊天';

	/// zh-CN: '开启请求全部聊天，关闭仅默认。'
	String get youtubeAllChatDesc => '开启请求全部聊天，关闭仅默认。';

	/// zh-CN: '虎牙优先 H.264'
	String get preferH264 => '虎牙优先 H.264';

	/// zh-CN: '多种编码时优先 H.264，兼容性更好。'
	String get preferH264Desc => '多种编码时优先 H.264，兼容性更好。';

	/// zh-CN: '打开剪贴板中的直播间？'
	String get clipboardRoomTitle => '打开剪贴板中的直播间？';

	/// zh-CN: '从分享口令识别到「{title}」，打开？'
	String clipboardRoomCodeTitle({required Object title}) => '从分享口令识别到「${title}」，打开？';

	/// zh-CN: '检测到 {platform} 直播间 {roomId}，打开？'
	String clipboardRoomDesc({required Object platform, required Object roomId}) => '检测到 ${platform} 直播间 ${roomId}，打开？';

	/// zh-CN: '打开直播间'
	String get clipboardRoomOpen => '打开直播间';

	/// zh-CN: '后台仅音频'
	String get backgroundAudioOnly => '后台仅音频';

	/// zh-CN: '后台只保留声音，回前台恢复画面。'
	String get backgroundAudioOnlyDesc => '后台只保留声音，回前台恢复画面。';

	/// zh-CN: '关闭画中画时暂停'
	String get pauseOnPipClose => '关闭画中画时暂停';

	/// zh-CN: '关小窗即暂停，回应用继续。'
	String get pauseOnPipCloseDesc => '关小窗即暂停，回应用继续。';

	/// zh-CN: '只显示贵重礼物'
	String get chatGiftsAboveTier => '只显示贵重礼物';

	/// zh-CN: '小窗大小'
	String get floatWindowSize => '小窗大小';

	/// zh-CN: '悬浮窗基础大小；拖动缩放按横竖屏分别记住。'
	String get floatWindowSizeDesc => '悬浮窗基础大小；拖动缩放按横竖屏分别记住。';

	/// zh-CN: '小'
	String get floatWindowSmall => '小';

	/// zh-CN: '中'
	String get floatWindowMedium => '中';

	/// zh-CN: '大'
	String get floatWindowLarge => '大';

	/// zh-CN: '后台暂停弹幕连接'
	String get backgroundPauseDanmaku => '后台暂停弹幕连接';

	/// zh-CN: '进后台断开弹幕连接，回来重连。'
	String get backgroundPauseDanmakuDesc => '进后台断开弹幕连接，回来重连。';

	/// zh-CN: '斗鱼每 5 分钟自动续期'
	String get douyuForceRenew => '斗鱼每 5 分钟自动续期';

	/// zh-CN: '定期续期 Cookie，减少掉登录。'
	String get douyuForceRenewDesc => '定期续期 Cookie，减少掉登录。';

	/// zh-CN: 'TV 侧栏始终展开'
	String get tvMenuExpanded => 'TV 侧栏始终展开';

	/// zh-CN: '侧栏常显名称；关闭后用图标轨。'
	String get tvMenuExpandedDesc => '侧栏常显名称；关闭后用图标轨。';

	/// zh-CN: '播放设置'
	String get backgroundPreviewSettingsTitle => '播放设置';

	/// zh-CN: '更多图片'
	String get backgroundMoreImages => '更多图片';

	/// zh-CN: '更多视频'
	String get backgroundMoreVideos => '更多视频';

	/// zh-CN: '更多内容加载失败'
	String get backgroundMoreLoadFailed => '更多内容加载失败';

	/// zh-CN: '自动播放'
	String get backgroundAutoPlay => '自动播放';

	/// zh-CN: '播放间隔'
	String get backgroundPlayInterval => '播放间隔';

	/// zh-CN: '{count} 秒'
	String backgroundIntervalSeconds({required Object count}) => '${count} 秒';

	/// zh-CN: '红果短剧'
	String get navHongguo => '红果短剧';

	/// zh-CN: '卡片与界面'
	String get navHongguoInterface => '卡片与界面';

	/// zh-CN: '弹幕'
	String get navHongguoDanmaku => '弹幕';

	/// zh-CN: '设备与身份'
	String get navHongguoDevice => '设备与身份';

	/// zh-CN: '红果伴侣服务与播放偏好。'
	String get hongguoDescription => '红果伴侣服务与播放偏好。';

	/// zh-CN: '海报卡片上显示哪些信息。'
	String get hongguoInterfaceDesc => '海报卡片上显示哪些信息。';

	/// zh-CN: '弹幕开关与字号、透明度、速度、密度。'
	String get hongguoDanmakuDesc => '弹幕开关与字号、透明度、速度、密度。';

	/// zh-CN: '本机注册的设备身份，可在这里重置。'
	String get hongguoDeviceDesc => '本机注册的设备身份，可在这里重置。';

	/// zh-CN: '默认清晰度'
	String get hongguoQuality => '默认清晰度';

	/// zh-CN: '打开剧集时优先的清晰度。'
	String get hongguoQualityDesc => '打开剧集时优先的清晰度。';

	/// zh-CN: '卡片显示内容'
	String get hongguoCardVisibleContent => '卡片显示内容';

	/// zh-CN: '榜单排名'
	String get hongguoCardRank => '榜单排名';

	/// zh-CN: '来源标签'
	String get hongguoCardTags => '来源标签';

	/// zh-CN: '集数'
	String get hongguoCardEpisodes => '集数';

	/// zh-CN: '今日标记'
	String get hongguoCardToday => '今日标记';

	/// zh-CN: '评分'
	String get hongguoCardScore => '评分';

	/// zh-CN: '收藏标记'
	String get hongguoCardFavorite => '收藏标记';

	/// zh-CN: '封面热度'
	String get hongguoCardHot => '封面热度';

	/// zh-CN: '封面分类'
	String get hongguoCardCategory => '封面分类';

	/// zh-CN: '信息行'
	String get hongguoCardMeta => '信息行';

	/// zh-CN: '剧集卡片'
	String get hongguoCardSettingsTitle => '剧集卡片';

	/// zh-CN: '卡片预览'
	String get hongguoCardPreview => '卡片预览';

	/// zh-CN: '改动会立即反映在这张卡片上。'
	String get hongguoCardPreviewHint => '改动会立即反映在这张卡片上。';

	/// zh-CN: '恢复默认显示'
	String get hongguoCardResetCurrent => '恢复默认显示';

	/// zh-CN: '恢复默认显示？'
	String get hongguoCardResetConfirmTitle => '恢复默认显示？';

	/// zh-CN: '所有显示项回到默认，当前选择会丢失。'
	String get hongguoCardResetConfirmBody => '所有显示项回到默认，当前选择会丢失。';

	/// zh-CN: '重逢在长街尽头'
	String get hongguoCardPreviewTitle => '重逢在长街尽头';

	/// zh-CN: '玄幻 / 逆袭'
	String get hongguoCardPreviewCategory => '玄幻 / 逆袭';

	/// zh-CN: '1.2万人在看'
	String get hongguoCardPreviewHot => '1.2万人在看';

	/// zh-CN: '离家十年的女儿回到小镇，在长街尽头遇见了旧日的邻居。'
	String get hongguoCardPreviewIntro => '离家十年的女儿回到小镇，在长街尽头遇见了旧日的邻居。';

	/// zh-CN: '独播'
	String get hongguoCardPreviewTag => '独播';

	/// zh-CN: '最高'
	String get hongguoQualityBest => '最高';

	/// zh-CN: '1080P'
	String get hongguoQuality1080 => '1080P';

	/// zh-CN: '720P'
	String get hongguoQuality720 => '720P';

	/// zh-CN: '540P'
	String get hongguoQuality540 => '540P';

	/// zh-CN: '480P'
	String get hongguoQuality480 => '480P';

	/// zh-CN: '360P'
	String get hongguoQuality360 => '360P';

	/// zh-CN: '重置设备身份'
	String get hongguoDeviceReset => '重置设备身份';

	/// zh-CN: '忘记匿名设备身份，下次播放重新注册。'
	String get hongguoDeviceResetDesc => '忘记匿名设备身份，下次播放重新注册。';

	/// zh-CN: '设备身份已重置'
	String get hongguoDeviceResetDone => '设备身份已重置';

	/// zh-CN: '日志设置'
	String get navLogs => '日志设置';

	/// zh-CN: '记录级别、文件轮转与存放位置。'
	String get logPageDescription => '记录级别、文件轮转与存放位置。';

	/// zh-CN: '记录级别'
	String get logLevel => '记录级别';

	/// zh-CN: '低于此级别的日志不产生。'
	String get logLevelDesc => '低于此级别的日志不产生。';

	/// zh-CN: '写入日志文件'
	String get logFile => '写入日志文件';

	/// zh-CN: '关闭后只保留内存中的最近日志。'
	String get logFileDesc => '关闭后只保留内存中的最近日志。';

	/// zh-CN: '文件名'
	String get logFileName => '文件名';

	/// zh-CN: '日志文件的基名。'
	String get logFileNameDesc => '日志文件的基名。';

	/// zh-CN: '例如 PureLive'
	String get logFileNameHint => '例如 PureLive';

	/// zh-CN: '保存格式'
	String get logExportFormat => '保存格式';

	/// zh-CN: '「保存到本地」导出日志时使用的文件格式。'
	String get logExportFormatDesc => '「保存到本地」导出日志时使用的文件格式。';

	/// zh-CN: '纯文本 (.txt)'
	String get logExportFormatText => '纯文本 (.txt)';

	/// zh-CN: '日志文件 (.log)'
	String get logExportFormatLog => '日志文件 (.log)';

	/// zh-CN: 'JSON Lines (.jsonl)'
	String get logExportFormatJsonl => 'JSON Lines (.jsonl)';

	/// zh-CN: '单文件上限'
	String get logFileMaxBytes => '单文件上限';

	/// zh-CN: '写满就切到下一个文件。'
	String get logFileMaxBytesDesc => '写满就切到下一个文件。';

	/// zh-CN: '保留文件数'
	String get logFilesKept => '保留文件数';

	/// zh-CN: '轮转后删除超出的旧文件。'
	String get logFilesKeptDesc => '轮转后删除超出的旧文件。';

	/// zh-CN: '不限制'
	String get logFilesKeptUnlimited => '不限制';

	/// zh-CN: '日志目录'
	String get logDirectory => '日志目录';

	/// zh-CN: '恢复默认目录'
	String get logDirectoryResetTitle => '恢复默认目录';

	/// zh-CN: '回到数据目录下的 logs；已保存的日志留在原处。'
	String get logDirectoryResetDesc => '回到数据目录下的 logs；已保存的日志留在原处。';

	/// zh-CN: '复制路径'
	String get logCopyPath => '复制路径';

	/// zh-CN: '无法打开目录'
	String get logOpenFailed => '无法打开目录';

	/// zh-CN: '存储位置'
	String get storageFolders => '存储位置';

	/// zh-CN: '各类文件的保存文件夹，可单独更换。'
	String get storageFoldersDescription => '各类文件的保存文件夹，可单独更换。';

	/// zh-CN: '视频'
	String get storageFolderVideos => '视频';

	/// zh-CN: '短剧'
	String get storageFolderShortDramas => '短剧';

	/// zh-CN: '录制'
	String get storageFolderRecordings => '录制';

	/// zh-CN: '截图'
	String get storageFolderScreenshots => '截图';

	/// zh-CN: '歌曲'
	String get storageFolderMusic => '歌曲';

	/// zh-CN: '壁纸'
	String get storageFolderWallpapers => '壁纸';

	/// zh-CN: '视频壁纸'
	String get storageFolderVideoWallpapers => '视频壁纸';

	/// zh-CN: '歌词'
	String get storageFolderLyrics => '歌词';

	/// zh-CN: '更新包'
	String get storageFolderUpdates => '更新包';

	/// zh-CN: '壁纸素材'
	String get storageFolderBackgrounds => '壁纸素材';

	/// zh-CN: '字体'
	String get storageFolderFonts => '字体';

	/// zh-CN: '日志'
	String get storageFolderLogs => '日志';

	/// zh-CN: '封面缓存'
	String get storageFolderCache => '封面缓存';

	/// zh-CN: '应用数据'
	String get storageFolderData => '应用数据';

	/// zh-CN: '设置、账号与观看记录的数据库，不随设备迁移。'
	String get storageFolderDataDesc => '设置、账号与观看记录的数据库，不随设备迁移。';

	/// zh-CN: '目录已更新'
	String get storageFoldersUpdated => '目录已更新';

	/// zh-CN: '重启应用后生效'
	String get storageFolderRestart => '重启应用后生效';

	/// zh-CN: '选择目录'
	String get storageFolderPick => '选择目录';

	/// zh-CN: '恢复默认'
	String get storageFolderReset => '恢复默认';

	/// zh-CN: '将丢弃该文件夹已存储的自定义位置，恢复为设备默认路径，需重新选择才能找回。'
	String get storageFolderResetDescription => '将丢弃该文件夹已存储的自定义位置，恢复为设备默认路径，需重新选择才能找回。';

	/// zh-CN: '全部恢复默认'
	String get storageFoldersResetAll => '全部恢复默认';

	/// zh-CN: '将丢弃全部文件夹的自定义位置，恢复为默认存储路径。'
	String get storageFoldersResetAllDescription => '将丢弃全部文件夹的自定义位置，恢复为默认存储路径。';

	/// zh-CN: '重置'
	String get resetGroup => '重置';

	/// zh-CN: '房间卡片样式'
	String get roomCardGroup => '房间卡片样式';

	/// zh-CN: '视频下载'
	String get hongguoDownloadTitle => '视频下载';

	/// zh-CN: '下载队列、清晰度与保存目录'
	String get hongguoDownloadDescription => '下载队列、清晰度与保存目录';

	/// zh-CN: '虎牙下载'
	String get huyaDownloadTitle => '虎牙下载';

	/// zh-CN: '虎牙视频的下载任务与存放文件夹'
	String get huyaDownloadDescription => '虎牙视频的下载任务与存放文件夹';

	/// zh-CN: '复制路径'
	String get storageFolderCopyPath => '复制路径';

	/// zh-CN: '本地备份'
	String get localBackupTitle => '本地备份';

	/// zh-CN: '把备份文件写进本机文件夹，并从中恢复。'
	String get localBackupDescription => '把备份文件写进本机文件夹，并从中恢复。';

	/// zh-CN: '云端备份'
	String get cloudBackupTitle => '云端备份';

	/// zh-CN: '备份存到云端，换设备登录即恢复。'
	String get cloudBackupDescription => '备份存到云端，换设备登录即恢复。';

	/// zh-CN: '账号管理'
	String get cloudAdminTitle => '账号管理';

	/// zh-CN: '管理员查看账号、授予或撤销上传权限。'
	String get cloudAdminDescription => '管理员查看账号、授予或撤销上传权限。';

	/// zh-CN: 'WebDAV 帮助'
	String get webdavHelpTitle => 'WebDAV 帮助';

	/// zh-CN: '以坚果云为例的接入指南。'
	String get webdavHelpDescription => '以坚果云为例的接入指南。';

	/// zh-CN: '定时自动备份'
	String get webdavAutoBackupTitle => '定时自动备份';

	/// zh-CN: '按设定间隔自动上传并清理备份。'
	String get webdavAutoBackupDescription => '按设定间隔自动上传并清理备份。';

	/// zh-CN: '局域网同步'
	String get lanSync => '局域网同步';

	/// zh-CN: '与局域网设备按内容勾选同步。'
	String get lanSyncDescription => '与局域网设备按内容勾选同步。';

	/// zh-CN: '启用局域网同步'
	String get lanSyncEnable => '启用局域网同步';

	/// zh-CN: '打开后本机可被发现并配对。'
	String get lanSyncEnableDesc => '打开后本机可被发现并配对。';

	/// zh-CN: '本机'
	String get lanSyncThisDevice => '本机';

	/// zh-CN: '设备'
	String get lanSyncDevices => '设备';

	/// zh-CN: '{count: int} 台已配对'
	String lanSyncPairedCount({required int count}) => '${count} 台已配对';

	/// zh-CN: '已共享 {selected: int}/{total: int} 项'
	String lanSyncSharedCount({required int selected, required int total}) => '已共享 ${selected}/${total} 项';

	/// zh-CN: '冲突处理'
	String get lanSyncConflictSection => '冲突处理';

	/// zh-CN: '同步记录'
	String get lanSyncHistory => '同步记录';

	/// zh-CN: '同步中'
	String get lanSyncSyncing => '同步中';

	/// zh-CN: '已取消'
	String get lanSyncTaskCancelled => '已取消';

	/// zh-CN: '已暂停'
	String get lanSyncTaskPaused => '已暂停';

	/// zh-CN: '本机名称'
	String get lanSyncDeviceName => '本机名称';

	/// zh-CN: '展示给其他设备的名字。'
	String get lanSyncDeviceNameDesc => '展示给其他设备的名字。';

	/// zh-CN: '设备名已更新'
	String get lanSyncDeviceNameSaved => '设备名已更新';

	/// zh-CN: '本机证书指纹'
	String get lanSyncFingerprint => '本机证书指纹';

	/// zh-CN: '指纹已复制'
	String get lanSyncFingerprintCopied => '指纹已复制';

	/// zh-CN: '没有发现设备。两台设备需在同一网络且都打开同步。'
	String get lanSyncNearbyEmpty => '没有发现设备。两台设备需在同一网络且都打开同步。';

	/// zh-CN: '配对'
	String get lanSyncPair => '配对';

	/// zh-CN: '撤销'
	String get lanSyncForget => '撤销';

	/// zh-CN: '立即同步'
	String get lanSyncSyncNow => '立即同步';

	/// zh-CN: '同步完成'
	String get lanSyncSyncDone => '同步完成';

	/// zh-CN: '同步完成，部分内容未同步'
	String get lanSyncSyncPartial => '同步完成，部分内容未同步';

	/// zh-CN: '同步失败'
	String get lanSyncSyncFailed => '同步失败';

	/// zh-CN: '冲突时保留'
	String get lanSyncConflictPolicy => '冲突时保留';

	/// zh-CN: '对方修改'
	String get lanSyncPolicyRemote => '对方修改';

	/// zh-CN: '本机修改'
	String get lanSyncPolicyLocal => '本机修改';

	/// zh-CN: '允许读取'
	String get lanSyncReadAllowed => '允许读取';

	/// zh-CN: '允许修改'
	String get lanSyncWriteAllowed => '允许修改';

	/// zh-CN: '已撤销对该设备的信任'
	String get lanSyncRevoked => '已撤销对该设备的信任';

	/// zh-CN: '等待对方确认…'
	String get lanSyncStateWaiting => '等待对方确认…';

	/// zh-CN: '设备配对'
	String get lanSyncPairTitle => '设备配对';

	/// zh-CN: '请核对两台设备显示的数字是否一致，然后双方都点确认。'
	String get lanSyncPairIntro => '请核对两台设备显示的数字是否一致，然后双方都点确认。';

	/// zh-CN: '来自「{name}」的配对请求'
	String lanSyncPairFrom({required Object name}) => '来自「${name}」的配对请求';

	/// zh-CN: '数字一致，确认'
	String get lanSyncPairConfirm => '数字一致，确认';

	/// zh-CN: '不一致，拒绝'
	String get lanSyncPairReject => '不一致，拒绝';

	/// zh-CN: '已配对'
	String get lanSyncPairAccepted => '已配对';

	/// zh-CN: '已拒绝配对'
	String get lanSyncPairRejected => '已拒绝配对';

	/// zh-CN: '配对请求已过期，请重新发起'
	String get lanSyncPairExpired => '配对请求已过期，请重新发起';

	/// zh-CN: '两台设备密钥不一致，配对已终止。该网络可能存在中间人。'
	String get lanSyncPairMismatch => '两台设备密钥不一致，配对已终止。该网络可能存在中间人。';

	/// zh-CN: '{seconds: int} 秒后过期'
	String lanSyncPairCountdown({required int seconds}) => '${seconds} 秒后过期';

	/// zh-CN: '同步内容'
	String get lanSyncScopes => '同步内容';

	/// zh-CN: '本机共享的数据'
	String get lanSyncScopesTitle => '本机共享的数据';

	/// zh-CN: '勾选的内容与已配对设备互相同步，其余只留本机。'
	String get lanSyncScopesDesc => '勾选的内容与已配对设备互相同步，其余只留本机。';

	/// zh-CN: '关注房间'
	String get lanSyncScopeFavorites => '关注房间';

	/// zh-CN: '关注的主播与房间、标签。'
	String get lanSyncScopeFavoritesDesc => '关注的主播与房间、标签。';

	/// zh-CN: '关注分区'
	String get lanSyncScopeAreaFollows => '关注分区';

	/// zh-CN: '关注的直播分区。'
	String get lanSyncScopeAreaFollowsDesc => '关注的直播分区。';

	/// zh-CN: '观看历史'
	String get lanSyncScopeHistory => '观看历史';

	/// zh-CN: '看过的房间与时间。'
	String get lanSyncScopeHistoryDesc => '看过的房间与时间。';

	/// zh-CN: '录制任务'
	String get lanSyncScopeRecordings => '录制任务';

	/// zh-CN: '录制任务的设置；正在录制的任务不会被对方改动。'
	String get lanSyncScopeRecordingsDesc => '录制任务的设置；正在录制的任务不会被对方改动。';

	/// zh-CN: 'IPTV 设置'
	String get lanSyncScopeIptv => 'IPTV 设置';

	/// zh-CN: '播放列表、分组、节目单源与频道映射。'
	String get lanSyncScopeIptvDesc => '播放列表、分组、节目单源与频道映射。';

	/// zh-CN: '多画面布局'
	String get lanSyncScopeMultiview => '多画面布局';

	/// zh-CN: '多画面的布局与各格子里的房间。'
	String get lanSyncScopeMultiviewDesc => '多画面的布局与各格子里的房间。';

	/// zh-CN: '主题与外观'
	String get lanSyncScopeAppearance => '主题与外观';

	/// zh-CN: '主题、背景、窗口、导航与界面偏好。'
	String get lanSyncScopeAppearanceDesc => '主题、背景、窗口、导航与界面偏好。';

	/// zh-CN: '播放'
	String get lanSyncScopePlayback => '播放';

	/// zh-CN: '播放器与直播间的偏好。'
	String get lanSyncScopePlaybackDesc => '播放器与直播间的偏好。';

	/// zh-CN: '弹幕'
	String get lanSyncScopeDanmaku => '弹幕';

	/// zh-CN: '弹幕显示与过滤的偏好。'
	String get lanSyncScopeDanmakuDesc => '弹幕显示与过滤的偏好。';

	/// zh-CN: '音乐播放器'
	String get lanSyncScopeMusic => '音乐播放器';

	/// zh-CN: '音乐播放器的偏好。'
	String get lanSyncScopeMusicDesc => '音乐播放器的偏好。';

	/// zh-CN: '音乐曲库'
	String get lanSyncScopeMusicLibrary => '音乐曲库';

	/// zh-CN: '歌单、收藏、最近播放、不喜欢规则与关联歌词。'
	String get lanSyncScopeMusicLibraryDesc => '歌单、收藏、最近播放、不喜欢规则与关联歌词。';

	/// zh-CN: '录制'
	String get lanSyncScopeRecorder => '录制';

	/// zh-CN: '录制器的偏好。'
	String get lanSyncScopeRecorderDesc => '录制器的偏好。';

	/// zh-CN: '模块'
	String get lanSyncScopeModules => '模块';

	/// zh-CN: 'IPTV、红果、点播、站点与浏览的偏好。'
	String get lanSyncScopeModulesDesc => 'IPTV、红果、点播、站点与浏览的偏好。';

	/// zh-CN: '账号凭据'
	String get lanSyncScopeSecrets => '账号凭据';

	/// zh-CN: 'Cookie 与密码等，明文传给对方。'
	String get lanSyncScopeSecretsDesc => 'Cookie 与密码等，明文传给对方。';

	/// zh-CN: '要同步凭据，先在「备份与恢复」里打开「包含账号凭据」。'
	String get lanSyncScopeSecretsOff => '要同步凭据，先在「备份与恢复」里打开「包含账号凭据」。';

	/// zh-CN: '同一项两边都改时，保留哪一方。'
	String get lanSyncConflictPolicyDesc => '同一项两边都改时，保留哪一方。';

	/// zh-CN: '授权'
	String get lanSyncGrants => '授权';

	/// zh-CN: '「{name: String}」的授权'
	String lanSyncGrantsTitle({required String name}) => '「${name}」的授权';

	/// zh-CN: '按内容决定这台设备能从本机读取什么、能改动本机的什么。'
	String get lanSyncGrantsIntro => '按内容决定这台设备能从本机读取什么、能改动本机的什么。';

	/// zh-CN: '全部允许'
	String get lanSyncGrantAll => '全部允许';

	/// zh-CN: '全部禁止'
	String get lanSyncGrantNone => '全部禁止';

	/// zh-CN: '授权已更新'
	String get lanSyncGrantsSaved => '授权已更新';

	/// zh-CN: '授权保存失败'
	String get lanSyncGrantsFailed => '授权保存失败';

	/// zh-CN: '可读 {read: int} · 可改 {write: int} · 共 {total: int} 项'
	String lanSyncGrantsSummary({required int read, required int write, required int total}) => '可读 ${read} · 可改 ${write} · 共 ${total} 项';

	/// zh-CN: '{count: int} 个冲突待处理'
	String lanSyncConflicts({required int count}) => '${count} 个冲突待处理';

	/// zh-CN: '保留本机'
	String get lanSyncKeepLocal => '保留本机';

	/// zh-CN: '采用对方'
	String get lanSyncKeepRemote => '采用对方';

	/// zh-CN: '冲突已处理'
	String get lanSyncConflictResolved => '冲突已处理';

	/// zh-CN: '本机数据刚变过，请重新查看后再决定'
	String get lanSyncConflictOutdated => '本机数据刚变过，请重新查看后再决定';

	/// zh-CN: '界面与列表'
	String get navMusicInterface => '界面与列表';

	/// zh-CN: '列表行、来源与不喜欢的显示方式。'
	String get musicInterfaceDescription => '列表行、来源与不喜欢的显示方式。';

	/// zh-CN: '存储与重置'
	String get navMusicStorage => '存储与重置';

	/// zh-CN: '缓存清理与恢复默认。'
	String get musicStorageDescription => '缓存清理与恢复默认。';

	/// zh-CN: '后台播放引导'
	String get navBackgroundGuide => '后台播放引导';

	/// zh-CN: '系统对应用的后台限制与开关。'
	String get backgroundGuideDescription => '系统对应用的后台限制与开关。';

	/// zh-CN: '这台设备没有后台引导可看。'
	String get backgroundGuideUnavailable => '这台设备没有后台引导可看。';

	/// zh-CN: '没有打开任何系统页面'
	String get backgroundGuideOpenFailed => '没有打开任何系统页面';

	/// zh-CN: '未能打开外部链接'
	String get externalLinkOpenFailed => '未能打开外部链接';

	/// zh-CN: '省电模式开着：它可能在后台停掉播放。'
	String get backgroundGuidePowerSave => '省电模式开着：它可能在后台停掉播放。';

	/// zh-CN: '{rom} 不向应用报告这些开关，请在系统里自行确认。'
	String backgroundGuideManualNote({required Object rom}) => '${rom} 不向应用报告这些开关，请在系统里自行确认。';

	/// zh-CN: '正常'
	String get backgroundGuideStateOk => '正常';

	/// zh-CN: '待处理'
	String get backgroundGuideStateTodo => '待处理';

	/// zh-CN: '需自查'
	String get backgroundGuideStateManual => '需自查';

	/// zh-CN: '通知权限'
	String get backgroundGuideNotifications => '通知权限';

	/// zh-CN: '锁屏与后台的播放提醒走通知；关掉后后台可能被系统加码限制。'
	String get backgroundGuideNotificationsHow => '锁屏与后台的播放提醒走通知；关掉后后台可能被系统加码限制。';

	/// zh-CN: '电池优化豁免'
	String get backgroundGuideBattery => '电池优化豁免';

	/// zh-CN: '把本应用设为不优化，后台播放不被省电策略掐断。'
	String get backgroundGuideBatteryHow => '把本应用设为不优化，后台播放不被省电策略掐断。';

	/// zh-CN: '后台受限'
	String get backgroundGuideRestricted => '后台受限';

	/// zh-CN: '系统正在限制本应用的后台活动，去应用信息里解除。'
	String get backgroundGuideRestrictedHow => '系统正在限制本应用的后台活动，去应用信息里解除。';

	/// zh-CN: '流量节省程序'
	String get backgroundGuideDataSaver => '流量节省程序';

	/// zh-CN: '节省程序开着且没放行本应用，后台用不了移动数据。'
	String get backgroundGuideDataSaverHow => '节省程序开着且没放行本应用，后台用不了移动数据。';

	/// zh-CN: '自启动权限'
	String get backgroundGuideXiaomiAutostart => '自启动权限';

	/// zh-CN: 'MIUI/HyperOS 要求允许自启动，后台才稳。'
	String get backgroundGuideXiaomiAutostartHow => 'MIUI/HyperOS 要求允许自启动，后台才稳。';

	/// zh-CN: '自启动权限'
	String get backgroundGuideOppoAutostart => '自启动权限';

	/// zh-CN: 'ColorOS/realme UI 要求允许自启动，后台才稳。'
	String get backgroundGuideOppoAutostartHow => 'ColorOS/realme UI 要求允许自启动，后台才稳。';

	/// zh-CN: '自启动权限'
	String get backgroundGuideVivoAutostart => '自启动权限';

	/// zh-CN: 'OriginOS/Funtouch 要求允许后台弹出与自启动。'
	String get backgroundGuideVivoAutostartHow => 'OriginOS/Funtouch 要求允许后台弹出与自启动。';

	/// zh-CN: '省电策略'
	String get backgroundGuideXiaomiBattery => '省电策略';

	/// zh-CN: '把本应用设为「无限制」，不要「后台超过 10 分钟后关闭」。'
	String get backgroundGuideXiaomiBatteryHow => '把本应用设为「无限制」，不要「后台超过 10 分钟后关闭」。';

	/// zh-CN: '耗电管理'
	String get backgroundGuideOppoBattery => '耗电管理';

	/// zh-CN: '允许后台运行，不要被「智能耗电保护」拦下。'
	String get backgroundGuideOppoBatteryHow => '允许后台运行，不要被「智能耗电保护」拦下。';

	/// zh-CN: '后台高耗电'
	String get backgroundGuideVivoPower => '后台高耗电';

	/// zh-CN: '允许本应用后台高耗电，播放才不会被判成异常。'
	String get backgroundGuideVivoPowerHow => '允许本应用后台高耗电，播放才不会被判成异常。';

	/// zh-CN: '应用启动管理'
	String get backgroundGuideHuaweiLaunch => '应用启动管理';

	/// zh-CN: '关闭自动管理，手动允许自启动/关联启动/后台活动。'
	String get backgroundGuideHuaweiLaunchHow => '关闭自动管理，手动允许自启动/关联启动/后台活动。';

	/// zh-CN: '电池用量'
	String get backgroundGuideSamsungBattery => '电池用量';

	/// zh-CN: '把本应用设为「不受限制」。'
	String get backgroundGuideSamsungBatteryHow => '把本应用设为「不受限制」。';

	/// zh-CN: '休眠应用'
	String get backgroundGuideSamsungSleeping => '休眠应用';

	/// zh-CN: '把本应用从深度休眠/休眠列表里移出。'
	String get backgroundGuideSamsungSleepingHow => '把本应用从深度休眠/休眠列表里移出。';

	/// zh-CN: '后台管理'
	String get backgroundGuideMeizuBackground => '后台管理';

	/// zh-CN: 'Flyme 的后台管控里放行本应用。'
	String get backgroundGuideMeizuBackgroundHow => 'Flyme 的后台管控里放行本应用。';

	/// zh-CN: '最近任务里加锁'
	String get backgroundGuideLockRecents => '最近任务里加锁';

	/// zh-CN: '在最近任务里下拉本应用加锁，清理时不会被杀。'
	String get backgroundGuideLockRecentsHow => '在最近任务里下拉本应用加锁，清理时不会被杀。';

	/// zh-CN: '排队中'
	String get downloadStatusQueued => '排队中';

	/// zh-CN: '整理中'
	String get downloadStatusProcessing => '整理中';

	/// zh-CN: '已取消'
	String get downloadStatusCancelled => '已取消';

	/// zh-CN: '删除文件'
	String get downloadDeleteFile => '删除文件';

	/// zh-CN: '播放'
	String get downloadPlay => '播放';

	/// zh-CN: '同时下载数'
	String get downloadMaxConcurrent => '同时下载数';

	/// zh-CN: '同时进行的下载任务数量，改动即时生效。'
	String get downloadMaxConcurrentDesc => '同时进行的下载任务数量，改动即时生效。';

	/// zh-CN: '回到应用默认的视频目录。'
	String get downloadDirectoryDefaultDesc => '回到应用默认的视频目录。';

	/// zh-CN: '恢复默认目录'
	String get downloadDirectoryDefault => '恢复默认目录';

	/// zh-CN: '保存目录已更新'
	String get downloadDirectoryUpdated => '保存目录已更新';

	/// zh-CN: '已恢复默认目录'
	String get downloadDirectoryResetDone => '已恢复默认目录';

	/// zh-CN: '保存目录未能更新'
	String get downloadDirectoryFailed => '保存目录未能更新';

	/// zh-CN: '保存目录'
	String get downloadDirectory => '保存目录';

	/// zh-CN: '视频文件会被一并删除，此操作无法撤销。'
	String get downloadDeleteFileBody => '视频文件会被一并删除，此操作无法撤销。';

	/// zh-CN: '文件未能删除'
	String get downloadDeleteFailed => '文件未能删除';

	/// zh-CN: '下载记录未能移除'
	String get downloadRecordRemoveFailed => '下载记录未能移除';

	/// zh-CN: '已移除 {removed: int} 项，{failed: int} 项失败'
	String downloadRecordRemovePartial({required int removed, required int failed}) => '已移除 ${removed} 项，${failed} 项失败';

	/// zh-CN: '全部暂停'
	String get downloadPauseAll => '全部暂停';

	/// zh-CN: '全部继续'
	String get downloadResumeAll => '全部继续';

	/// zh-CN: '已加入下载队列'
	String get downloadQueuedNotice => '已加入下载队列';

	/// zh-CN: '重试全部失败'
	String get downloadRetryAllFailed => '重试全部失败';

	/// zh-CN: '后台播放'
	String get backgroundGroup => '后台播放';

	/// zh-CN: '关注页在前台时，按这个间隔自动刷新一次。'
	String get refreshIntervalDesc => '关注页在前台时，按这个间隔自动刷新一次。';

	/// zh-CN: '关闭状态的封面按这个间隔轮询，开播即点亮。'
	String get thumbnailRefreshIntervalDesc => '关闭状态的封面按这个间隔轮询，开播即点亮。';

	/// zh-CN: '窄屏一屏几张卡片。'
	String get phoneColumnsDesc => '窄屏一屏几张卡片。';

	/// zh-CN: '版本'
	String get aboutGroupVersion => '版本';

	/// zh-CN: '发布'
	String get aboutGroupRelease => '发布';

	/// zh-CN: '项目'
	String get aboutGroupProject => '项目';

	/// zh-CN: '检查'
	String get checkNow => '检查';

	/// zh-CN: '页面'
	String get hongguoPagesGroup => '页面';

	/// zh-CN: '账号'
	String get vodAccountGroup => '账号';

	/// zh-CN: '换个词试试，搜索覆盖名称和分组。'
	String get searchNoResultsDesc => '换个词试试，搜索覆盖名称和分组。';
}

// Path: shield
class Translations$shield$zh_CN {
	Translations$shield$zh_CN.internal(this._root);

	final Translations _root; // ignore: unused_field

	// Translations

	/// zh-CN: '弹幕屏蔽'
	String get title => '弹幕屏蔽';

	/// zh-CN: '按关键词、用户与相似度过滤直播间弹幕，规则保存在本机。'
	String get description => '按关键词、用户与相似度过滤直播间弹幕，规则保存在本机。';

	/// zh-CN: '总开关'
	String get masterTitle => '总开关';

	/// zh-CN: '启用屏蔽'
	String get enabled => '启用屏蔽';

	/// zh-CN: '关闭后所有规则暂停。'
	String get enabledDescription => '关闭后所有规则暂停。';

	/// zh-CN: '相似弹幕过滤'
	String get similarityTitle => '相似弹幕过滤';

	/// zh-CN: '相似弹幕过滤'
	String get similarityEnabled => '相似弹幕过滤';

	/// zh-CN: '过滤短时间内高度相似的弹幕。'
	String get similarityEnabledDescription => '过滤短时间内高度相似的弹幕。';

	/// zh-CN: '相似度阈值'
	String get similarityThreshold => '相似度阈值';

	/// zh-CN: '越高越严格。'
	String get similarityThresholdDescription => '越高越严格。';

	/// zh-CN: '缓存时间'
	String get similarityCacheDuration => '缓存时间';

	/// zh-CN: '这段时间内不重复显示。'
	String get similarityCacheDurationDescription => '这段时间内不重复显示。';

	/// zh-CN: '最大缓存数量'
	String get similarityMaxCacheSize => '最大缓存数量';

	/// zh-CN: '缓存占用的内存上限。'
	String get similarityMaxCacheSizeDescription => '缓存占用的内存上限。';

	/// zh-CN: '{seconds} 秒'
	String similaritySeconds({required Object seconds}) => '${seconds} 秒';

	/// zh-CN: '重复弹幕过滤'
	String get repeatTitle => '重复弹幕过滤';

	/// zh-CN: '合并重复弹幕'
	String get repeatEnabled => '合并重复弹幕';

	/// zh-CN: '相同内容只保留第一条。'
	String get repeatEnabledDescription => '相同内容只保留第一条。';

	/// zh-CN: '合并时间'
	String get repeatWindow => '合并时间';

	/// zh-CN: '关键词'
	String get keywordsTitle => '关键词';

	/// zh-CN: '用户'
	String get usersTitle => '用户';

	/// zh-CN: '输入要屏蔽的关键词，/…/ 是正则'
	String get keywordFieldHint => '输入要屏蔽的关键词，/…/ 是正则';

	/// zh-CN: '输入要屏蔽的用户名'
	String get userFieldHint => '输入要屏蔽的用户名';

	/// zh-CN: '添加'
	String get add => '添加';

	/// zh-CN: '还没有屏蔽关键词'
	String get keywordsEmpty => '还没有屏蔽关键词';

	/// zh-CN: '还没有屏蔽的用户'
	String get usersEmpty => '还没有屏蔽的用户';

	/// zh-CN: '清空全部'
	String get clear => '清空全部';

	/// zh-CN: '列表将被清空，需要时再重新添加。'
	String get clearConfirmDesc => '列表将被清空，需要时再重新添加。';

	/// zh-CN: '列表已满，先删掉一些再添加'
	String get listFull => '列表已满，先删掉一些再添加';

	/// zh-CN: '该条目已在屏蔽列表中'
	String get duplicateEntry => '该条目已在屏蔽列表中';

	/// zh-CN: '内容不能为空'
	String get invalidEntry => '内容不能为空';

	/// zh-CN: '已添加屏蔽'
	String get added => '已添加屏蔽';

	/// zh-CN: '已移除'
	String get removed => '已移除';

	/// zh-CN: '还有 {count} 项未显示'
	String moreNotShown({required Object count}) => '还有 ${count} 项未显示';

	/// zh-CN: '已清空'
	String get cleared => '已清空';

	/// zh-CN: '移除这条屏蔽规则'
	String get removeEntry => '移除这条屏蔽规则';

	/// zh-CN: '内容屏蔽'
	String get contentTitle => '内容屏蔽';

	/// zh-CN: '屏蔽纯表情'
	String get blockEmoteOnly => '屏蔽纯表情';

	/// zh-CN: '纯表情弹幕不显示。'
	String get blockEmoteOnlyDescription => '纯表情弹幕不显示。';

	/// zh-CN: '屏蔽超长'
	String get blockLong => '屏蔽超长';

	/// zh-CN: '超过字数的弹幕不显示。'
	String get blockLongDescription => '超过字数的弹幕不显示。';

	/// zh-CN: '字数上限'
	String get blockLongLength => '字数上限';

	/// zh-CN: '10–100 字，表情算一个字。'
	String get blockLongLengthDescription => '10–100 字，表情算一个字。';

	/// zh-CN: '{count: int} 字'
	String blockLongLengthValue({required int count}) => '${count} 字';

	/// zh-CN: '过滤斗鱼机器弹幕'
	String get douyuSuspected => '过滤斗鱼机器弹幕';

	/// zh-CN: '隐藏疑似机器人弹幕，可能误伤普通聊天。'
	String get douyuSuspectedDescription => '隐藏疑似机器人弹幕，可能误伤普通聊天。';

	/// zh-CN: '这条正则太长、写错或跑不动，不能用'
	String get patternRejected => '这条正则太长、写错或跑不动，不能用';

	/// zh-CN: '这条正则逐条匹配太慢，会拖住消息过滤'
	String get patternTooSlow => '这条正则逐条匹配太慢，会拖住消息过滤';

	/// zh-CN: '本场已屏蔽 {count} 条'
	String blockedThisStream({required Object count}) => '本场已屏蔽 ${count} 条';

	/// zh-CN: '只显示彩色弹幕'
	String get coloredOnly => '只显示彩色弹幕';

	/// zh-CN: '灰色弹幕（红绿蓝相等的默认色）不显示。'
	String get coloredOnlyDescription => '灰色弹幕（红绿蓝相等的默认色）不显示。';

	/// zh-CN: '用户等级下限'
	String get minUserLevel => '用户等级下限';

	/// zh-CN: '低于该等级的弹幕不显示；等级未知的永不屏蔽。'
	String get minUserLevelDescription => '低于该等级的弹幕不显示；等级未知的永不屏蔽。';

	/// zh-CN: '粉丝等级下限'
	String get minFansLevel => '粉丝等级下限';

	/// zh-CN: '低于该等级的弹幕不显示；粉丝牌未知的永不屏蔽。'
	String get minFansLevelDescription => '低于该等级的弹幕不显示；粉丝牌未知的永不屏蔽。';

	/// zh-CN: '{count: int} 级'
	String levelValue({required int count}) => '${count} 级';

	/// zh-CN: '关闭'
	String get levelOff => '关闭';

	/// zh-CN: '已暂停'
	String get paused => '已暂停';

	/// zh-CN: '本场已屏蔽'
	String get blockedLabel => '本场已屏蔽';

	/// zh-CN: '启用 {enabled: int}/{total: int} 项'
	String rulesEnabled({required int enabled, required int total}) => '启用 ${enabled}/${total} 项';

	/// zh-CN: '{count: int} 条'
	String entriesCount({required int count}) => '${count} 条';

	/// zh-CN: '{count: int} 人'
	String usersCount({required int count}) => '${count} 人';

	/// zh-CN: '规则'
	String get rulesTab => '规则';

	/// zh-CN: '完整设置'
	String get openSettings => '完整设置';

	/// zh-CN: '筛选已屏蔽条目'
	String get searchHint => '筛选已屏蔽条目';

	/// zh-CN: '没有匹配的条目'
	String get searchEmpty => '没有匹配的条目';

	/// zh-CN: '支持 /正则/ 语法，如 /代练|广告/'
	String get regexHint => '支持 /正则/ 语法，如 /代练|广告/';

	/// zh-CN: '等级门槛'
	String get levelTitle => '等级门槛';

	/// zh-CN: '防刷屏'
	String get antiSpamTitle => '防刷屏';

	/// zh-CN: '规则 {count: int} 项'
	String activeRulesSummary({required int count}) => '规则 ${count} 项';

	/// zh-CN: '已屏蔽 {count: int}'
	String blockedCountBadge({required int count}) => '已屏蔽 ${count}';

	/// zh-CN: '收起'
	String get collapseMore => '收起';
}

// Path: sites
class Translations$sites$zh_CN {
	Translations$sites$zh_CN.internal(this._root);

	final Translations _root; // ignore: unused_field

	// Translations

	/// zh-CN: '站点'
	String get title => '站点';

	/// zh-CN: '直播'
	String get live => '直播';

	/// zh-CN: '搜索'
	String get search => '搜索';

	/// zh-CN: '房间'
	String get rooms => '房间';
}

// Path: toolbox
class Translations$toolbox$zh_CN {
	Translations$toolbox$zh_CN.internal(this._root);

	final Translations _root; // ignore: unused_field

	// Translations

	/// zh-CN: '工具箱'
	String get title => '工具箱';

	/// zh-CN: '数据'
	String get groupData => '数据';

	/// zh-CN: '平台节点'
	String get toolNetworkTitle => '平台节点';

	/// zh-CN: '测试各平台接口的连通性与延迟。'
	String get toolNetworkDescription => '测试各平台接口的连通性与延迟。';

	/// zh-CN: '日志'
	String get toolLogsTitle => '日志';

	/// zh-CN: '返回'
	String get back => '返回';

	/// zh-CN: '确认'
	String get confirm => '确认';

	/// zh-CN: '取消'
	String get cancel => '取消';

	/// zh-CN: '平台链接'
	String get linkFieldLabel => '平台链接';

	/// zh-CN: '粘贴直播间链接或分享文字'
	String get linkFieldHint => '粘贴直播间链接或分享文字';

	/// zh-CN: '打开直播间'
	String get linkOpen => '打开直播间';

	/// zh-CN: '粘贴'
	String get linkPaste => '粘贴';

	/// zh-CN: '清空'
	String get linkClear => '清空';

	/// zh-CN: '识别剪贴板直播间链接'
	String get linkClipboardRooms => '识别剪贴板直播间链接';

	/// zh-CN: '解析结果'
	String get linkResolvedTitle => '解析结果';

	/// zh-CN: '平台'
	String get linkPlatform => '平台';

	/// zh-CN: '房间号'
	String get linkRoom => '房间号';

	/// zh-CN: '请先粘贴链接'
	String get linkEmpty => '请先粘贴链接';

	/// zh-CN: '无法识别该链接，暂不支持此平台。'
	String get linkUnsupported => '无法识别该链接，暂不支持此平台。';

	/// zh-CN: '解析超时，请检查网络后重试。'
	String get linkTimeout => '解析超时，请检查网络后重试。';

	/// zh-CN: '解析失败，请稍后重试。'
	String get linkFailed => '解析失败，请稍后重试。';

	/// zh-CN: '支持解析的平台'
	String get linkSupportTitle => '支持解析的平台';

	/// zh-CN: '以下平台的直播间链接可以直接解析并打开。'
	String get linkSupportHint => '以下平台的直播间链接可以直接解析并打开。';

	/// zh-CN: '占用内存'
	String get cacheSize => '占用内存';

	/// zh-CN: '清理缓存'
	String get cacheClear => '清理缓存';

	/// zh-CN: '释放图片缓存占用的内存，不影响收藏与历史。'
	String get cacheClearDesc => '释放图片缓存占用的内存，不影响收藏与历史。';

	/// zh-CN: '获取直链'
	String get linkDirect => '获取直链';

	/// zh-CN: '直链地址'
	String get linkDirectTitle => '直链地址';

	/// zh-CN: '画质'
	String get linkDirectQuality => '画质';

	/// zh-CN: '播放地址'
	String get linkDirectLines => '播放地址';

	/// zh-CN: '复制'
	String get linkDirectCopy => '复制';

	/// zh-CN: '直链已复制'
	String get linkDirectCopyDone => '直链已复制';

	/// zh-CN: '这个房间暂时没有可用的直链'
	String get linkDirectEmpty => '这个房间暂时没有可用的直链';

	/// zh-CN: '直链读取失败'
	String get linkDirectFailed => '直链读取失败';

	/// zh-CN: '全部测速'
	String get nodeTestAll => '全部测速';

	/// zh-CN: '测速'
	String get nodeTest => '测速';

	/// zh-CN: '测速中'
	String get nodeTesting => '测速中';

	/// zh-CN: '未测速'
	String get nodeUntested => '未测速';

	/// zh-CN: '正常'
	String get nodeReachable => '正常';

	/// zh-CN: '失败'
	String get nodeFailed => '失败';

	/// zh-CN: '没有可测速的平台'
	String get nodeNoSites => '没有可测速的平台';

	/// zh-CN: '点「测速」检查这个平台。'
	String get nodeHint => '点「测速」检查这个平台。';

	/// zh-CN: '返回 {count: int} 个房间'
	String nodeAnswer({required int count}) => '返回 ${count} 个房间';

	/// zh-CN: '推荐接口'
	String get nodeSourceRecommended => '推荐接口';

	/// zh-CN: '热门接口'
	String get nodeSourceHot => '热门接口';

	/// zh-CN: '{ok} / {tested} 可用 · 共 {total} 个平台'
	String nodeSummary({required Object ok, required Object tested, required Object total}) => '${ok} / ${tested} 可用 · 共 ${total} 个平台';

	/// zh-CN: '尚未测速 · 共 {total} 个平台'
	String nodeUntestedSummary({required Object total}) => '尚未测速 · 共 ${total} 个平台';

	/// zh-CN: '日志与诊断'
	String get logsSection => '日志与诊断';

	/// zh-CN: '复制日志'
	String get logsExport => '复制日志';

	/// zh-CN: '清空日志'
	String get logsClear => '清空日志';

	/// zh-CN: '清空内存日志？'
	String get logsClearConfirm => '清空内存日志？';

	/// zh-CN: '内存中的日志会被删除，日志文件不受影响。'
	String get logsClearConfirmDesc => '内存中的日志会被删除，日志文件不受影响。';

	/// zh-CN: '搜索日志…'
	String get logsSearch => '搜索日志…';

	/// zh-CN: '还没有日志'
	String get logsEmptyTitle => '还没有日志';

	/// zh-CN: '应用启动、网络请求与错误会记录在这里。'
	String get logsEmptyDescription => '应用启动、网络请求与错误会记录在这里。';

	/// zh-CN: '自动滚动已开启'
	String get logsAutoOn => '自动滚动已开启';

	/// zh-CN: '自动滚动已关闭（滚动到底部可开启）'
	String get logsAutoOff => '自动滚动已关闭（滚动到底部可开启）';

	/// zh-CN: '{count: int} 行'
	String logsLines({required int count}) => '${count} 行';

	/// zh-CN: '滚动到底部'
	String get logsScrollBottom => '滚动到底部';

	/// zh-CN: '日志已复制'
	String get logsCopied => '日志已复制';

	/// zh-CN: '没有可复制的日志'
	String get logsCopyEmpty => '没有可复制的日志';

	/// zh-CN: '打开所在文件夹'
	String get logsOpenFolder => '打开所在文件夹';

	/// zh-CN: '级别'
	String get logsLevelLabel => '级别';

	/// zh-CN: '保存到本地'
	String get logsSave => '保存到本地';

	/// zh-CN: '日志已保存'
	String get logsSaved => '日志已保存';

	/// zh-CN: '日志保存失败'
	String get logsSaveFailed => '日志保存失败';

	/// zh-CN: '先在站点设置里添加要检测的平台。'
	String get nodeNoSitesDesc => '先在站点设置里添加要检测的平台。';
}

// Path: vod
class Translations$vod$zh_CN {
	Translations$vod$zh_CN.internal(this._root);

	final Translations _root; // ignore: unused_field

	// Translations

	/// zh-CN: '搜索 Bilibili 视频'
	String get searchHint => '搜索 Bilibili 视频';

	/// zh-CN: '下载全部分 P'
	String get downloadAllParts => '下载全部分 P';

	/// zh-CN: '将这个视频的全部 {count} 个分 P 按当前画质加入下载队列。'
	String downloadAllConfirmDesc({required Object count}) => '将这个视频的全部 ${count} 个分 P 按当前画质加入下载队列。';

	/// zh-CN: '已加入下载队列 {count} 个分 P'
	String downloadAllQueued({required Object count}) => '已加入下载队列 ${count} 个分 P';

	/// zh-CN: '{count} 个分 P 未能加入队列'
	String downloadAllFailed({required Object count}) => '${count} 个分 P 未能加入队列';

	/// zh-CN: '搜索建议'
	String get suggestTitle => '搜索建议';

	/// zh-CN: '搜索点播视频'
	String get idleTitle => '搜索点播视频';

	/// zh-CN: '输入关键词搜索 Bilibili 的视频。'
	String get idleDescription => '输入关键词搜索 Bilibili 的视频。';

	/// zh-CN: '没有找到视频'
	String get noResultsTitle => '没有找到视频';

	/// zh-CN: '换个关键词再试试。'
	String get noResultsDescription => '换个关键词再试试。';

	/// zh-CN: '重试'
	String get retry => '重试';

	/// zh-CN: '推荐'
	String get tabRecommend => '推荐';

	/// zh-CN: '热门'
	String get tabPopular => '热门';

	/// zh-CN: '动态'
	String get tabDynamics => '动态';

	/// zh-CN: '登录后查看动态'
	String get dynamicsLoginTitle => '登录后查看动态';

	/// zh-CN: '动态来自你关注的 UP 主，需要一个 Bilibili 登录。'
	String get dynamicsLoginDescription => '动态来自你关注的 UP 主，需要一个 Bilibili 登录。';

	/// zh-CN: '登录 Bilibili'
	String get signIn => '登录 Bilibili';

	/// zh-CN: '动态没有加载出来'
	String get dynamicsFailed => '动态没有加载出来';

	/// zh-CN: '还没有动态'
	String get dynamicsEmptyTitle => '还没有动态';

	/// zh-CN: '关注的 UP 主更新后会出现在这里。'
	String get dynamicsEmptyDescription => '关注的 UP 主更新后会出现在这里。';

	/// zh-CN: '加载更多'
	String get loadMore => '加载更多';

	/// zh-CN: '分区'
	String get regions => '分区';

	/// zh-CN: '动画'
	String get regionAnimation => '动画';

	/// zh-CN: '游戏'
	String get regionGames => '游戏';

	/// zh-CN: '鬼畜'
	String get regionGuichu => '鬼畜';

	/// zh-CN: '音乐'
	String get regionMusic => '音乐';

	/// zh-CN: '舞蹈'
	String get regionDance => '舞蹈';

	/// zh-CN: '影视'
	String get regionFilm => '影视';

	/// zh-CN: '娱乐'
	String get regionEntertainment => '娱乐';

	/// zh-CN: '知识'
	String get regionKnowledge => '知识';

	/// zh-CN: '科技数码'
	String get regionTech => '科技数码';

	/// zh-CN: '资讯'
	String get regionNews => '资讯';

	/// zh-CN: '美食'
	String get regionFood => '美食';

	/// zh-CN: '汽车'
	String get regionAutomotive => '汽车';

	/// zh-CN: '时尚美妆'
	String get regionFashion => '时尚美妆';

	/// zh-CN: '体育运动'
	String get regionSports => '体育运动';

	/// zh-CN: '动物'
	String get regionAnimals => '动物';

	/// zh-CN: '排行榜'
	String get rankings => '排行榜';

	/// zh-CN: '全站'
	String get rankingAll => '全站';

	/// zh-CN: '动画'
	String get rankingAnimation => '动画';

	/// zh-CN: '游戏'
	String get rankingGame => '游戏';

	/// zh-CN: '鬼畜'
	String get rankingGuichu => '鬼畜';

	/// zh-CN: '音乐'
	String get rankingMusic => '音乐';

	/// zh-CN: '舞蹈'
	String get rankingDance => '舞蹈';

	/// zh-CN: '影视'
	String get rankingFilm => '影视';

	/// zh-CN: '知识'
	String get rankingKnowledge => '知识';

	/// zh-CN: '生活'
	String get rankingLife => '生活';

	/// zh-CN: '时尚'
	String get rankingFashion => '时尚';

	/// zh-CN: '娱乐'
	String get rankingEntertainment => '娱乐';

	/// zh-CN: '纪录片'
	String get rankingDocumentary => '纪录片';

	/// zh-CN: '电影'
	String get rankingMovie => '电影';

	/// zh-CN: '电视剧'
	String get rankingTv => '电视剧';

	/// zh-CN: '这个榜单暂时没有视频。'
	String get rankingEmptyDescription => '这个榜单暂时没有视频。';

	/// zh-CN: '合集'
	String get collections => '合集';

	/// zh-CN: '{date: String} 更新'
	String collectionUpdated({required String date}) => '${date} 更新';

	/// zh-CN: '还没有合集'
	String get collectionEmptyTitle => '还没有合集';

	/// zh-CN: 'TA 创建的合集会出现在这里。'
	String get collectionEmptyDescription => 'TA 创建的合集会出现在这里。';

	/// zh-CN: '合集没有加载出来'
	String get collectionFailed => '合集没有加载出来';

	/// zh-CN: '搜索'
	String get search => '搜索';

	/// zh-CN: '主页'
	String get home => '主页';

	/// zh-CN: '个人'
	String get personal => '个人';

	/// zh-CN: '视频'
	String get searchKindVideo => '视频';

	/// zh-CN: '番剧'
	String get searchKindBangumi => '番剧';

	/// zh-CN: '影视'
	String get searchKindCinema => '影视';

	/// zh-CN: '用户'
	String get searchKindUser => '用户';

	/// zh-CN: '筛选'
	String get searchFilterTitle => '筛选';

	/// zh-CN: '排序'
	String get searchConditionSort => '排序';

	/// zh-CN: '时长'
	String get searchConditionDuration => '时长';

	/// zh-CN: '身份'
	String get searchConditionUser => '身份';

	/// zh-CN: '粉丝'
	String get fans => '粉丝';

	/// zh-CN: '视频'
	String get videoCount => '视频';

	/// zh-CN: '刷新'
	String get refresh => '刷新';

	/// zh-CN: '这个分区暂时没有推荐视频。'
	String get regionEmptyDescription => '这个分区暂时没有推荐视频。';

	/// zh-CN: '影视'
	String get pgcTitle => '影视';

	/// zh-CN: '番剧'
	String get pgcAnime => '番剧';

	/// zh-CN: '电影'
	String get pgcMovie => '电影';

	/// zh-CN: '纪录片'
	String get pgcDocumentary => '纪录片';

	/// zh-CN: '国创'
	String get pgcGuochuang => '国创';

	/// zh-CN: '电视剧'
	String get pgcTv => '电视剧';

	/// zh-CN: '综艺'
	String get pgcVariety => '综艺';

	/// zh-CN: '这个分类暂时没有内容。'
	String get pgcEmptyDescription => '这个分类暂时没有内容。';

	/// zh-CN: '这里暂时没有视频，稍后再来看看。'
	String get feedEmptyDescription => '这里暂时没有视频，稍后再来看看。';

	/// zh-CN: '选集'
	String get episodes => '选集';

	/// zh-CN: '已追'
	String get following => '已追';

	/// zh-CN: '仅画面'
	String get pictureOnly => '仅画面';

	/// zh-CN: '排序'
	String get sort => '排序';

	/// zh-CN: '综合'
	String get sortTotalrank => '综合';

	/// zh-CN: '播放多'
	String get sortClick => '播放多';

	/// zh-CN: '最新'
	String get sortPubdate => '最新';

	/// zh-CN: '弹幕多'
	String get sortDm => '弹幕多';

	/// zh-CN: '收藏多'
	String get sortStow => '收藏多';

	/// zh-CN: '时长'
	String get duration => '时长';

	/// zh-CN: '全部时长'
	String get durationAny => '全部时长';

	/// zh-CN: '10 分钟以下'
	String get durationUnder10 => '10 分钟以下';

	/// zh-CN: '10–30 分钟'
	String get duration10to30 => '10–30 分钟';

	/// zh-CN: '30–60 分钟'
	String get duration30to60 => '30–60 分钟';

	/// zh-CN: '60 分钟以上'
	String get durationOver60 => '60 分钟以上';

	/// zh-CN: '相关推荐'
	String get related => '相关推荐';

	/// zh-CN: '没有可连播的相关视频'
	String get relatedEmpty => '没有可连播的相关视频';

	/// zh-CN: '换一换'
	String get changeRelated => '换一换';

	/// zh-CN: '分P'
	String get parts => '分P';

	/// zh-CN: '播放'
	String get views => '播放';

	/// zh-CN: '标签'
	String get tags => '标签';

	/// zh-CN: '评分'
	String get score => '评分';

	/// zh-CN: '弹幕'
	String get danmaku => '弹幕';

	/// zh-CN: '发个友爱的弹幕见证当下'
	String get danmakuInputHint => '发个友爱的弹幕见证当下';

	/// zh-CN: '发送'
	String get danmakuSend => '发送';

	/// zh-CN: '弹幕发送成功'
	String get danmakuSent => '弹幕发送成功';

	/// zh-CN: '弹幕发送失败'
	String get danmakuSendFailed => '弹幕发送失败';

	/// zh-CN: '弹幕礼仪'
	String get danmakuEtiquette => '弹幕礼仪';

	/// zh-CN: '点赞'
	String get likes => '点赞';

	/// zh-CN: '投币'
	String get coins => '投币';

	/// zh-CN: '收藏'
	String get favorites => '收藏';

	/// zh-CN: '点赞失败'
	String get likeFailed => '点赞失败';

	/// zh-CN: '关注'
	String get followUp => '关注';

	/// zh-CN: '已关注'
	String get followedUp => '已关注';

	/// zh-CN: '关注失败'
	String get followFailed => '关注失败';

	/// zh-CN: '不再关注'
	String get followUpConfirmTitle => '不再关注';

	/// zh-CN: '不再关注 {name}？'
	String followUpConfirmDesc({required Object name}) => '不再关注 ${name}？';

	/// zh-CN: '视频详情'
	String get detailsTitle => '视频详情';

	/// zh-CN: 'TA 的视频'
	String get anchorVideosRow => 'TA 的视频';

	/// zh-CN: '追番'
	String get seasonFollow => '追番';

	/// zh-CN: '追番成功'
	String get seasonFollowOn => '追番成功';

	/// zh-CN: '已取消追番'
	String get seasonFollowOff => '已取消追番';

	/// zh-CN: '追番操作失败'
	String get seasonFollowFailed => '追番操作失败';

	/// zh-CN: '这个视频没有简介。'
	String get noDescription => '这个视频没有简介。';

	/// zh-CN: '下一P'
	String get nextPart => '下一P';

	/// zh-CN: '上一P'
	String get previousPart => '上一P';

	/// zh-CN: '已为你续播到 {time}'
	String resumedAt({required Object time}) => '已为你续播到 ${time}';

	/// zh-CN: '{seconds: int} 秒后播放下一 P'
	String nextPartIn({required int seconds}) => '${seconds} 秒后播放下一 P';

	/// zh-CN: '片头还剩 {time}'
	String headRemaining({required Object time}) => '片头还剩 ${time}';

	/// zh-CN: '跳过片头'
	String get skipHead => '跳过片头';

	/// zh-CN: '已进入片尾'
	String get inTail => '已进入片尾';

	/// zh-CN: '跳过片尾'
	String get skipTail => '跳过片尾';

	/// zh-CN: '片头片尾'
	String get skipHeadTail => '片头片尾';

	/// zh-CN: '自动跳过'
	String get autoSkipHeadTail => '自动跳过';

	/// zh-CN: '把这里设为片头点'
	String get setHeadHere => '把这里设为片头点';

	/// zh-CN: '把这里设为片尾点'
	String get setTailHere => '把这里设为片尾点';

	/// zh-CN: '清除标记'
	String get clearSkipPoints => '清除标记';

	/// zh-CN: '清除后需重新标记，确定清掉这部分的片头片尾点吗？'
	String get clearSkipPointsConfirmDesc => '清除后需重新标记，确定清掉这部分的片头片尾点吗？';

	/// zh-CN: '字幕'
	String get subtitles => '字幕';

	/// zh-CN: '关闭字幕'
	String get subtitleOff => '关闭字幕';

	/// zh-CN: '自动生成'
	String get subtitleAuto => '自动生成';

	/// zh-CN: '这个视频没有字幕轨。'
	String get subtitleNone => '这个视频没有字幕轨。';

	/// zh-CN: '登录 B 站后才会有字幕轨。'
	String get subtitleNeedsLogin => '登录 B 站后才会有字幕轨。';

	/// zh-CN: '松手恢复'
	String get gestureSpeedHold => '松手恢复';

	/// zh-CN: '自动跳过片头片尾'
	String get skipHeadTailSwitch => '自动跳过片头片尾';

	/// zh-CN: '片头一到就跳到正片，片尾一到就算播完。'
	String get skipHeadTailSwitchDesc => '片头一到就跳到正片，片尾一到就算播完。';

	/// zh-CN: '长按倍速'
	String get longPressSpeed => '长按倍速';

	/// zh-CN: '按住画面时用的倍速，松手回到原来的速度。'
	String get longPressSpeedDesc => '按住画面时用的倍速，松手回到原来的速度。';

	/// zh-CN: '进度条预览'
	String get seekPreview => '进度条预览';

	/// zh-CN: '指针停在进度条上时，显示那一帧的画面和它的时间。'
	String get seekPreviewDesc => '指针停在进度条上时，显示那一帧的画面和它的时间。';

	/// zh-CN: '这个清晰度只有画面，没有声音；换一个清晰度试试。'
	String get silentNotice => '这个清晰度只有画面，没有声音；换一个清晰度试试。';

	/// zh-CN: '下载预览'
	String get previewTitle => '下载预览';

	/// zh-CN: '当前为试看片段（前 {time}），完整正片需要开通大会员。'
	String previewNotice({required Object time}) => '当前为试看片段（前 ${time}），完整正片需要开通大会员。';

	/// zh-CN: '当前为试看片段，完整正片需要开通大会员。'
	String get previewPlain => '当前为试看片段，完整正片需要开通大会员。';

	/// zh-CN: '试看结束：完整正片需要开通大会员'
	String get previewEnded => '试看结束：完整正片需要开通大会员';

	/// zh-CN: '开通大会员'
	String get previewOpenMember => '开通大会员';

	/// zh-CN: '正在打开视频…'
	String get opening => '正在打开视频…';

	/// zh-CN: '视频打开失败'
	String get openFailed => '视频打开失败';

	/// zh-CN: '该视频为充电专属视频，需要在 B 站为 UP 主充电后观看'
	String get chargingOnly => '该视频为充电专属视频，需要在 B 站为 UP 主充电后观看';

	/// zh-CN: '该内容有地区限制，当前地区无法观看'
	String get areaLimited => '该内容有地区限制，当前地区无法观看';

	/// zh-CN: '站方未提供该视频的播放资源，充电专属或地区限制的内容无法下载'
	String get downloadRefused => '站方未提供该视频的播放资源，充电专属或地区限制的内容无法下载';

	/// zh-CN: '这个稿件没有任何分P'
	String get archiveNoParts => '这个稿件没有任何分P';

	/// zh-CN: 'UP主'
	String get up => 'UP主';

	/// zh-CN: '{count} 个视频'
	String uploaderVideos({required Object count}) => '${count} 个视频';

	/// zh-CN: '默认倍速'
	String get openingSpeed => '默认倍速';

	/// zh-CN: '打开视频时的倍速；播放器菜单只改当前视频。'
	String get openingSpeedDesc => '打开视频时的倍速；播放器菜单只改当前视频。';

	/// zh-CN: '播放结束动作'
	String get finishAction => '播放结束动作';

	/// zh-CN: '一集播完之后做什么。'
	String get finishActionDesc => '一集播完之后做什么。';

	/// zh-CN: '停在最后一帧'
	String get finishPause => '停在最后一帧';

	/// zh-CN: '播放下一分P'
	String get finishNextPart => '播放下一分P';

	/// zh-CN: '退出播放'
	String get finishExit => '退出播放';

	/// zh-CN: '播放相关推荐'
	String get finishRelated => '播放相关推荐';

	/// zh-CN: '显示视频详情'
	String get showDetails => '显示视频详情';

	/// zh-CN: '关闭后隐藏 UP 主、数据和简介。'
	String get showDetailsDesc => '关闭后隐藏 UP 主、数据和简介。';

	/// zh-CN: '信息栏'
	String get infoColumn => '信息栏';

	/// zh-CN: '卡片显示项'
	String get cardElements => '卡片显示项';

	/// zh-CN: '播放量'
	String get cardPlays => '播放量';

	/// zh-CN: '弹幕数'
	String get cardDanmaku => '弹幕数';

	/// zh-CN: '时长'
	String get cardDuration => '时长';

	/// zh-CN: 'UP 主'
	String get cardUploader => 'UP 主';

	/// zh-CN: 'UP 主头像'
	String get cardAvatar => 'UP 主头像';

	/// zh-CN: '更新状态'
	String get cardSeasonState => '更新状态';

	/// zh-CN: '【4K 修复】完整版：这一首循环了整个夏天'
	String get cardPreviewTitle => '【4K 修复】完整版：这一首循环了整个夏天';

	/// zh-CN: '凌晨四点还在剪片的人'
	String get cardPreviewUploader => '凌晨四点还在剪片的人';

	/// zh-CN: '更新至第 12 话'
	String get cardPreviewState => '更新至第 12 话';

	/// zh-CN: '恢复默认播放行为'
	String get playbackReset => '恢复默认播放行为';

	/// zh-CN: '默认倍速、播完下一分P、显示详情。'
	String get playbackResetDesc => '默认倍速、播完下一分P、显示详情。';

	/// zh-CN: '我的视频'
	String get personalTitle => '我的视频';

	/// zh-CN: '稍后再看'
	String get personalToView => '稍后再看';

	/// zh-CN: '历史'
	String get personalHistory => '历史';

	/// zh-CN: '收藏'
	String get personalFavourites => '收藏';

	/// zh-CN: '我的收藏'
	String get personalSavedSource => '我的收藏';

	/// zh-CN: '移出我的收藏'
	String get savedRemove => '移出我的收藏';

	/// zh-CN: '移出失败'
	String get savedRemoveFailed => '移出失败';

	/// zh-CN: '后退'
	String get shortcutSeekBack => '后退';

	/// zh-CN: '快进'
	String get shortcutSeekForward => '快进';

	/// zh-CN: '减速播放'
	String get shortcutSpeedDown => '减速播放';

	/// zh-CN: '加速播放'
	String get shortcutSpeedUp => '加速播放';

	/// zh-CN: '窗口全屏'
	String get shortcutWindowFullscreen => '窗口全屏';

	/// zh-CN: '追番'
	String get personalFollowing => '追番';

	/// zh-CN: '关注的UP主'
	String get personalUploaders => '关注的UP主';

	/// zh-CN: '还没有关注的 UP 主'
	String get uploadersEmptyTitle => '还没有关注的 UP 主';

	/// zh-CN: '在视频页或 UP 主主页点关注，他们会出现在这里。'
	String get uploadersEmptyDescription => '在视频页或 UP 主主页点关注，他们会出现在这里。';

	/// zh-CN: '番剧'
	String get followingBangumi => '番剧';

	/// zh-CN: '影视'
	String get followingCinema => '影视';

	/// zh-CN: '共 {count} 个'
	String personalCount({required Object count}) => '共 ${count} 个';

	/// zh-CN: '登录后可见'
	String get signInNeededTitle => '登录后可见';

	/// zh-CN: '这个列表在你登录的 Bilibili 账号上。'
	String get signInNeededDescription => '这个列表在你登录的 Bilibili 账号上。';

	/// zh-CN: '稍后再看是空的'
	String get toViewEmptyTitle => '稍后再看是空的';

	/// zh-CN: '在 Bilibili 上标记「稍后再看」的视频会出现在这里。'
	String get toViewEmptyDescription => '在 Bilibili 上标记「稍后再看」的视频会出现在这里。';

	/// zh-CN: '从稍后再看移除'
	String get toViewRemove => '从稍后再看移除';

	/// zh-CN: '这一条没有移除，稍后再试'
	String get toViewRemoveFailed => '这一条没有移除，稍后再试';

	/// zh-CN: '稍后再看'
	String get toViewAdd => '稍后再看';

	/// zh-CN: '已加入稍后再看'
	String get toViewAddAdded => '已加入稍后再看';

	/// zh-CN: '加入稍后再看失败，请重试'
	String get toViewAddFailed => '加入稍后再看失败，请重试';

	/// zh-CN: '还没有追番'
	String get followingEmptyTitle => '还没有追番';

	/// zh-CN: '在 Bilibili 上追的番剧和影视会出现在这里。'
	String get followingEmptyDescription => '在 Bilibili 上追的番剧和影视会出现在这里。';

	/// zh-CN: '评论'
	String get comments => '评论';

	/// zh-CN: '最热'
	String get commentsHot => '最热';

	/// zh-CN: '最新'
	String get commentsNew => '最新';

	/// zh-CN: '共 {count:int} 条'
	String commentsCount({required int count}) => '共 ${count} 条';

	/// zh-CN: '还没有评论。'
	String get commentsEmpty => '还没有评论。';

	/// zh-CN: '评论没有加载出来'
	String get commentsFailed => '评论没有加载出来';

	/// zh-CN: '相关视频没有加载出来'
	String get relatedFailed => '相关视频没有加载出来';

	/// zh-CN: '{count} 条回复'
	String commentsReplies({required Object count}) => '${count} 条回复';

	/// zh-CN: '还没有观看记录'
	String get historyEmptyTitle => '还没有观看记录';

	/// zh-CN: '看过的视频会出现在这里，并保留上次的播放位置。'
	String get historyEmptyDescription => '看过的视频会出现在这里，并保留上次的播放位置。';

	/// zh-CN: '从历史中移除'
	String get historyRemove => '从历史中移除';

	/// zh-CN: '删除后不可恢复，确定从观看记录中删除这条记录吗？'
	String get historyRemoveConfirmDesc => '删除后不可恢复，确定从观看记录中删除这条记录吗？';

	/// zh-CN: '今天'
	String get today => '今天';

	/// zh-CN: '昨天'
	String get yesterday => '昨天';

	/// zh-CN: '更早'
	String get earlier => '更早';

	/// zh-CN: '清空历史'
	String get clearHistory => '清空历史';

	/// zh-CN: '清空观看历史？'
	String get clearHistoryTitle => '清空观看历史？';

	/// zh-CN: '只删除本机的观看记录，不影响 Bilibili 上的进度。'
	String get clearHistoryDesc => '只删除本机的观看记录，不影响 Bilibili 上的进度。';

	/// zh-CN: '还没有收藏的视频'
	String get favouritesEmptyTitle => '还没有收藏的视频';

	/// zh-CN: '在视频页点收藏，视频会出现在这里。'
	String get favouritesEmptyDescription => '在视频页点收藏，视频会出现在这里。';

	/// zh-CN: '还没有收藏夹'
	String get favouritesNoFoldersTitle => '还没有收藏夹';

	/// zh-CN: '这个账号还没有创建任何收藏夹，先去 B 站建一个再回来。'
	String get favouritesNoFoldersDescription => '这个账号还没有创建任何收藏夹，先去 B 站建一个再回来。';

	/// zh-CN: '取消收藏'
	String get favouriteRemove => '取消收藏';

	/// zh-CN: '移除后不可恢复，确定不再收藏这个视频吗？'
	String get favouriteRemoveConfirmDesc => '移除后不可恢复，确定不再收藏这个视频吗？';

	/// zh-CN: '收藏'
	String get saveVideo => '收藏';

	/// zh-CN: '已收藏'
	String get savedVideo => '已收藏';

	/// zh-CN: '已加入收藏'
	String get saveAdded => '已加入收藏';

	/// zh-CN: '已取消收藏'
	String get saveRemoved => '已取消收藏';

	/// zh-CN: '收藏更改未保存，请重试'
	String get saveFailed => '收藏更改未保存，请重试';

	/// zh-CN: '删除失败，请重试'
	String get deleteFailed => '删除失败，请重试';

	/// zh-CN: '这个分P还没有下载完成的文件'
	String get previewUnavailable => '这个分P还没有下载完成的文件';

	/// zh-CN: '换一个筛选，或先去视频页添加下载。'
	String get downloadFilterEmptyDesc => '换一个筛选，或先去视频页添加下载。';

	/// zh-CN: '还没有下载任务'
	String get downloadEmpty => '还没有下载任务';

	/// zh-CN: '在视频页点「下载」，任务会出现在这里。'
	String get downloadEmptyDesc => '在视频页点「下载」，任务会出现在这里。';

	/// zh-CN: '跳转分P'
	String get partsJump => '跳转分P';

	/// zh-CN: '请输入 1–{count} 之间的分P或集数'
	String jumpRangeInvalid({required Object count}) => '请输入 1–${count} 之间的分P或集数';

	/// zh-CN: '上一组'
	String get episodesPrevious => '上一组';

	/// zh-CN: '下一组'
	String get episodesNext => '下一组';

	/// zh-CN: '跳转集数'
	String get episodesJump => '跳转集数';

	/// zh-CN: '接口类型'
	String get apiType => '接口类型';

	/// zh-CN: 'Web 用网页取流；App 走官方客户端通道，需要 App 扫码登录才有高画质。'
	String get apiTypeDesc => 'Web 用网页取流；App 走官方客户端通道，需要 App 扫码登录才有高画质。';

	/// zh-CN: 'App 扫码登录'
	String get appLogin => 'App 扫码登录';

	/// zh-CN: '为 App 接口获取 access_key；未登录时 App 接口只给较低画质。'
	String get appLoginDesc => '为 App 接口获取 access_key；未登录时 App 接口只给较低画质。';

	/// zh-CN: 'App 扫码登录'
	String get appLoginTitle => 'App 扫码登录';

	/// zh-CN: '用哔哩哔哩手机客户端扫码'
	String get appLoginHint => '用哔哩哔哩手机客户端扫码';

	/// zh-CN: '已扫码，请在手机上确认'
	String get appLoginScanned => '已扫码，请在手机上确认';

	/// zh-CN: '移除后不可恢复，确定移出所选收藏吗？'
	String get favouritesRemoveDesc => '移除后不可恢复，确定移出所选收藏吗？';

	/// zh-CN: '删除搜索词「{word}」'
	String searchHistoryRemove({required Object word}) => '删除搜索词「${word}」';

	/// zh-CN: '二维码已过期，请重试'
	String get appLoginExpired => '二维码已过期，请重试';

	/// zh-CN: '登录失败：{message}'
	String appLoginFailed({required Object message}) => '登录失败：${message}';

	/// zh-CN: 'App 接口已登录'
	String get appLoginDone => 'App 接口已登录';

	/// zh-CN: '已登录 App 接口（UID {uid}）'
	String appLoggedIn({required Object uid}) => '已登录 App 接口（UID ${uid}）';

	/// zh-CN: '退出 App 登录'
	String get appLogout => '退出 App 登录';

	/// zh-CN: '退出后将清除本机保存的 App 接口登录凭证，可重新扫码登录。'
	String get appLogoutConfirmDesc => '退出后将清除本机保存的 App 接口登录凭证，可重新扫码登录。';

	/// zh-CN: '立即播放'
	String get playNow => '立即播放';

	/// zh-CN: '分享'
	String get share => '分享';

	/// zh-CN: '杜比音轨'
	String get specDolby => '杜比音轨';

	/// zh-CN: 'Hi-Res'
	String get specHiRes => 'Hi-Res';

	/// zh-CN: '链接已复制'
	String get linkCopied => '链接已复制';

	/// zh-CN: '第 {index: String} 话'
	String episodeNo({required String index}) => '第 ${index} 话';

	/// zh-CN: '播放列表'
	String get partsPlaylist => '播放列表';

	/// zh-CN: '投稿视频'
	String get uploads => '投稿视频';

	/// zh-CN: '还没有投稿视频'
	String get uploaderEmptyTitle => '还没有投稿视频';

	/// zh-CN: 'TA 的视频会出现在这里。'
	String get uploaderEmptyDescription => 'TA 的视频会出现在这里。';

	/// zh-CN: '继续观看'
	String get continueWatching => '继续观看';

	/// zh-CN: '第 {index: int} 集，共 {total: int} 集'
	String seasonEpisodeProgress({required int index, required int total}) => '第 ${index} 集，共 ${total} 集';

	/// zh-CN: '搜索历史'
	String get searchHistory => '搜索历史';

	/// zh-CN: '清除搜索历史'
	String get searchHistoryClear => '清除搜索历史';

	/// zh-CN: '还没有剧集'
	String get episodesEmptyTitle => '还没有剧集';

	/// zh-CN: '上线后会出现在这里。'
	String get episodesEmptyDesc => '上线后会出现在这里。';

	/// zh-CN: '播放操作没有完成，请重试'
	String get playerActionFailed => '播放操作没有完成，请重试';

	/// zh-CN: '字幕加载失败'
	String get subtitleFailed => '字幕加载失败';

	/// zh-CN: '该画质为音视频分离的流，暂不支持下载，换一档画质试试'
	String get downloadSourceSeparated => '该画质为音视频分离的流，暂不支持下载，换一档画质试试';

	/// zh-CN: '下载目录'
	String get localDownloadDirectory => '下载目录';

	/// zh-CN: '一键三连'
	String get actionTriple => '一键三连';

	/// zh-CN: '长按一键三连'
	String get tripleHint => '长按一键三连';

	/// zh-CN: '一键三连？'
	String get tripleConfirmTitle => '一键三连？';

	/// zh-CN: '点赞、投 2 枚硬币，并收藏到默认收藏夹。'
	String get tripleConfirmDesc => '点赞、投 2 枚硬币，并收藏到默认收藏夹。';

	/// zh-CN: '三连完成'
	String get tripleDone => '三连完成';

	/// zh-CN: '成功'
	String get triplePartDone => '成功';

	/// zh-CN: '未完成'
	String get triplePartFailed => '未完成';

	/// zh-CN: '投币'
	String get coinTitle => '投币';

	/// zh-CN: '投 1 枚'
	String get coinOne => '投 1 枚';

	/// zh-CN: '投 2 枚'
	String get coinTwo => '投 2 枚';

	/// zh-CN: '同时点赞'
	String get coinAlsoLike => '同时点赞';

	/// zh-CN: '剩余硬币 {count: String}'
	String coinBalance({required String count}) => '剩余硬币 ${count}';

	/// zh-CN: '硬币余额暂不可用'
	String get coinBalanceUnknown => '硬币余额暂不可用';

	/// zh-CN: '已投 {count: int} 枚'
	String coinGiven({required int count}) => '已投 ${count} 枚';

	/// zh-CN: '确认投币'
	String get coinConfirm => '确认投币';

	/// zh-CN: '投币成功'
	String get coinDone => '投币成功';

	/// zh-CN: '投币没有完成'
	String get coinFailed => '投币没有完成';

	/// zh-CN: '这个视频最多投 2 枚，你已经投满了。'
	String get coinLimitReached => '这个视频最多投 2 枚，你已经投满了。';

	/// zh-CN: '硬币不足'
	String get coinNotEnough => '硬币不足';

	/// zh-CN: '不能给自己的视频投币'
	String get coinOwnVideo => '不能给自己的视频投币';

	/// zh-CN: '投币数量不合法'
	String get coinInvalidCount => '投币数量不合法';

	/// zh-CN: '操作太快了，稍后再试'
	String get coinTooFast => '操作太快了，稍后再试';

	/// zh-CN: '今天的投币次数已达上限'
	String get coinDailyLimit => '今天的投币次数已达上限';

	/// zh-CN: '收藏到'
	String get favPickerTitle => '收藏到';

	/// zh-CN: '还没有收藏夹'
	String get favPickerEmpty => '还没有收藏夹';

	/// zh-CN: '先去 B 站创建一个收藏夹，再回来收藏。'
	String get favPickerEmptyDesc => '先去 B 站创建一个收藏夹，再回来收藏。';

	/// zh-CN: '收藏夹没有加载出来'
	String get favPickerFailed => '收藏夹没有加载出来';

	/// zh-CN: '收藏夹没有更新'
	String get favPickerFailedToast => '收藏夹没有更新';

	/// zh-CN: '保存'
	String get favPickerConfirm => '保存';

	/// zh-CN: '收藏夹已更新'
	String get favPickerDone => '收藏夹已更新';

	/// zh-CN: '默认'
	String get favPickerDefault => '默认';

	/// zh-CN: '{count: int} 个内容'
	String favPickerCount({required int count}) => '${count} 个内容';

	/// zh-CN: '收藏夹数量或容量已达上限'
	String get favFolderLimit => '收藏夹数量或容量已达上限';

	/// zh-CN: 'B 站的风险控制拦下了这次操作，请稍后再试'
	String get actionRiskControl => 'B 站的风险控制拦下了这次操作，请稍后再试';

	/// zh-CN: 'B 站登录已失效，请重新登录'
	String get actionNeedLogin => 'B 站登录已失效，请重新登录';

	/// zh-CN: '已在稍后再看'
	String get inWatchLater => '已在稍后再看';

	/// zh-CN: '已从稍后再看移除'
	String get toViewRemoveDone => '已从稍后再看移除';

	/// zh-CN: '登录 Bilibili'
	String get signInToActTitle => '登录 Bilibili';

	/// zh-CN: '登录后才能点赞、投币和收藏到 B 站的收藏夹。'
	String get signInToAct => '登录后才能点赞、投币和收藏到 B 站的收藏夹。';

	/// zh-CN: '评论区已关闭'
	String get commentClosed => '评论区已关闭';

	/// zh-CN: 'B 站要求先完成验证才能评论，请到网页端验证后再试'
	String get commentCaptcha => 'B 站要求先完成验证才能评论，请到网页端验证后再试';

	/// zh-CN: '评论里有不能发表的内容，改一下再试'
	String get commentSensitive => '评论里有不能发表的内容，改一下再试';

	/// zh-CN: '评论最多 1000 字'
	String get commentTooLong => '评论最多 1000 字';

	/// zh-CN: 'UP 主已把你加入黑名单，无法评论'
	String get commentBlacklisted => 'UP 主已把你加入黑名单，无法评论';

	/// zh-CN: '不能重复发表相同的评论'
	String get commentDuplicate => '不能重复发表相同的评论';

	/// zh-CN: '发表得太快了，休息一下再试'
	String get commentTooFrequent => '发表得太快了，休息一下再试';

	/// zh-CN: '购买课程后才能评论'
	String get commentPurchaseRequired => '购买课程后才能评论';

	/// zh-CN: '说点什么吧'
	String get commentInputHint => '说点什么吧';

	/// zh-CN: '回复 {name}'
	String commentReplyTo({required Object name}) => '回复 ${name}';

	/// zh-CN: '发送'
	String get commentSend => '发送';

	/// zh-CN: '评论已发表'
	String get commentPosted => '评论已发表';

	/// zh-CN: '评论没有发表'
	String get commentPostFailed => '评论没有发表';

	/// zh-CN: '评论已删除'
	String get commentDeleted => '评论已删除';

	/// zh-CN: '删除这条评论？'
	String get commentDeleteConfirmTitle => '删除这条评论？';

	/// zh-CN: '删除后不可恢复。'
	String get commentDeleteConfirmDesc => '删除后不可恢复。';

	/// zh-CN: '删除评论'
	String get commentDelete => '删除评论';

	/// zh-CN: '回复'
	String get commentReply => '回复';

	/// zh-CN: '共 {count: int} 条回复'
	String commentReplyCount({required int count}) => '共 ${count} 条回复';

	/// zh-CN: '收起回复'
	String get commentCollapseReplies => '收起回复';

	/// zh-CN: '点赞没有完成'
	String get commentLikeFailed => '点赞没有完成';

	/// zh-CN: '回复没有加载出来'
	String get commentRepliesFailed => '回复没有加载出来';

	/// zh-CN: '还没有回复'
	String get commentRepliesEmpty => '还没有回复';

	/// zh-CN: 'UP主觉得很赞'
	String get commentUpLiked => 'UP主觉得很赞';

	/// zh-CN: '置顶'
	String get commentPinned => '置顶';

	/// zh-CN: '登录后才能发表评论'
	String get commentSignInToPost => '登录后才能发表评论';

	/// zh-CN: '我'
	String get commentMe => '我';

	/// zh-CN: '已取消回复'
	String get commentCancelled => '已取消回复';

	/// zh-CN: '{count: int}/1000'
	String commentCountLeft({required int count}) => '${count}/1000';

	/// zh-CN: '第 {index: int} 张，共 {total: int} 张'
	String pictureNumber({required int index, required int total}) => '第 ${index} 张，共 ${total} 张';

	/// zh-CN: '图片没有加载出来'
	String get pictureFailed => '图片没有加载出来';

	/// zh-CN: '复制图片链接'
	String get copyPictureLink => '复制图片链接';

	/// zh-CN: '视频总结'
	String get aiSummaryTitle => '视频总结';

	/// zh-CN: '提纲 {count: int} 条，展开查看'
	String aiSummaryOutlineCount({required int count}) => '提纲 ${count} 条，展开查看';

	/// zh-CN: '显示视频总结'
	String get showAiSummary => '显示视频总结';

	/// zh-CN: 'B 站为视频生成的总结和提纲，显示在评论上方；需要网页登录。'
	String get showAiSummaryDesc => 'B 站为视频生成的总结和提纲，显示在评论上方；需要网页登录。';

	/// zh-CN: '{count} 人在看'
	String watchingNow({required Object count}) => '${count} 人在看';

	/// zh-CN: '分区'
	String get partitionTitle => '分区';

	/// zh-CN: '全部'
	String get partitionAny => '全部';

	/// zh-CN: '{name} 的二级分区'
	String partitionSubzones({required Object name}) => '${name} 的二级分区';

	/// zh-CN: '整个{name}'
	String partitionWhole({required Object name}) => '整个${name}';

	/// zh-CN: '全部用户'
	String get userTypeAny => '全部用户';

	/// zh-CN: 'UP 主'
	String get userTypeUploader => 'UP 主';

	/// zh-CN: '普通用户'
	String get userTypeMember => '普通用户';

	/// zh-CN: '认证用户'
	String get userTypeVerified => '认证用户';

	/// zh-CN: '默认排序'
	String get userOrderDefault => '默认排序';

	/// zh-CN: '粉丝数从高到低'
	String get userOrderFansDesc => '粉丝数从高到低';

	/// zh-CN: '粉丝数从低到高'
	String get userOrderFansAsc => '粉丝数从低到高';

	/// zh-CN: '等级从高到低'
	String get userOrderLevelDesc => '等级从高到低';

	/// zh-CN: '等级从低到高'
	String get userOrderLevelAsc => '等级从低到高';

	/// zh-CN: 'B 站热搜'
	String get hotSearchTitle => 'B 站热搜';

	/// zh-CN: '重置'
	String get pgcFilterReset => '重置';

	/// zh-CN: '应用'
	String get pgcFilterApply => '应用';

	/// zh-CN: '系列'
	String get seriesTitle => '系列';

	/// zh-CN: '最新发布'
	String get spaceOrderPubdate => '最新发布';

	/// zh-CN: '最多播放'
	String get spaceOrderClick => '最多播放';

	/// zh-CN: '最多收藏'
	String get spaceOrderStow => '最多收藏';

	/// zh-CN: '搜索 TA 的视频'
	String get spaceSearchHint => '搜索 TA 的视频';

	/// zh-CN: 'TA 还没有投稿「{keyword}」相关的视频'
	String spaceSearchEmpty({required Object keyword}) => 'TA 还没有投稿「${keyword}」相关的视频';

	/// zh-CN: '关注'
	String get followingFigure => '关注';

	/// zh-CN: '获赞'
	String get likesFigure => '获赞';

	/// zh-CN: '动画'
	String get p1 => '动画';

	/// zh-CN: 'MAD·AMV'
	String get p24 => 'MAD·AMV';

	/// zh-CN: 'MMD·3D'
	String get p25 => 'MMD·3D';

	/// zh-CN: '同人·手书'
	String get p47 => '同人·手书';

	/// zh-CN: '配音'
	String get p257 => '配音';

	/// zh-CN: '手办·模玩'
	String get p210 => '手办·模玩';

	/// zh-CN: '特摄'
	String get p86 => '特摄';

	/// zh-CN: '动漫杂谈'
	String get p253 => '动漫杂谈';

	/// zh-CN: '综合'
	String get p27 => '综合';

	/// zh-CN: '番剧'
	String get p13 => '番剧';

	/// zh-CN: '资讯'
	String get p51 => '资讯';

	/// zh-CN: '官方延伸'
	String get p152 => '官方延伸';

	/// zh-CN: '完结动画'
	String get p32 => '完结动画';

	/// zh-CN: '连载动画'
	String get p33 => '连载动画';

	/// zh-CN: '国创'
	String get p167 => '国创';

	/// zh-CN: '国产动画'
	String get p153 => '国产动画';

	/// zh-CN: '国产原创相关'
	String get p168 => '国产原创相关';

	/// zh-CN: '布袋戏'
	String get p169 => '布袋戏';

	/// zh-CN: '资讯'
	String get p170 => '资讯';

	/// zh-CN: '动态漫·广播剧'
	String get p195 => '动态漫·广播剧';

	/// zh-CN: '音乐'
	String get p3 => '音乐';

	/// zh-CN: '原创音乐'
	String get p28 => '原创音乐';

	/// zh-CN: '音乐现场'
	String get p29 => '音乐现场';

	/// zh-CN: '翻唱'
	String get p31 => '翻唱';

	/// zh-CN: '演奏'
	String get p59 => '演奏';

	/// zh-CN: '乐评盘点'
	String get p243 => '乐评盘点';

	/// zh-CN: 'VOCALOID·UTAU'
	String get p30 => 'VOCALOID·UTAU';

	/// zh-CN: 'MV'
	String get p193 => 'MV';

	/// zh-CN: '音乐粉丝饭拍'
	String get p266 => '音乐粉丝饭拍';

	/// zh-CN: 'AI音乐'
	String get p265 => 'AI音乐';

	/// zh-CN: '电台'
	String get p267 => '电台';

	/// zh-CN: '音乐教学'
	String get p244 => '音乐教学';

	/// zh-CN: '音乐综合'
	String get p130 => '音乐综合';

	/// zh-CN: '舞蹈'
	String get p129 => '舞蹈';

	/// zh-CN: '宅舞'
	String get p20 => '宅舞';

	/// zh-CN: '街舞'
	String get p198 => '街舞';

	/// zh-CN: '明星舞蹈'
	String get p199 => '明星舞蹈';

	/// zh-CN: '国风舞蹈'
	String get p200 => '国风舞蹈';

	/// zh-CN: '颜值·网红舞'
	String get p255 => '颜值·网红舞';

	/// zh-CN: '舞蹈综合'
	String get p154 => '舞蹈综合';

	/// zh-CN: '舞蹈教程'
	String get p156 => '舞蹈教程';

	/// zh-CN: '游戏'
	String get p4 => '游戏';

	/// zh-CN: '单机游戏'
	String get p17 => '单机游戏';

	/// zh-CN: '电子竞技'
	String get p171 => '电子竞技';

	/// zh-CN: '手机游戏'
	String get p172 => '手机游戏';

	/// zh-CN: '网络游戏'
	String get p65 => '网络游戏';

	/// zh-CN: '桌游棋牌'
	String get p173 => '桌游棋牌';

	/// zh-CN: 'GMV'
	String get p121 => 'GMV';

	/// zh-CN: '音游'
	String get p136 => '音游';

	/// zh-CN: 'Mugen'
	String get p19 => 'Mugen';

	/// zh-CN: '知识'
	String get p36 => '知识';

	/// zh-CN: '科学科普'
	String get p201 => '科学科普';

	/// zh-CN: '社科·法律·心理'
	String get p124 => '社科·法律·心理';

	/// zh-CN: '人文历史'
	String get p228 => '人文历史';

	/// zh-CN: '财经商业'
	String get p207 => '财经商业';

	/// zh-CN: '校园学习'
	String get p208 => '校园学习';

	/// zh-CN: '职业职场'
	String get p209 => '职业职场';

	/// zh-CN: '设计·创意'
	String get p229 => '设计·创意';

	/// zh-CN: '野生技术协会'
	String get p122 => '野生技术协会';

	/// zh-CN: '科技'
	String get p188 => '科技';

	/// zh-CN: '数码'
	String get p95 => '数码';

	/// zh-CN: '软件应用'
	String get p230 => '软件应用';

	/// zh-CN: '计算机技术'
	String get p231 => '计算机技术';

	/// zh-CN: '科工机械'
	String get p232 => '科工机械';

	/// zh-CN: '极客DIY'
	String get p233 => '极客DIY';

	/// zh-CN: '运动'
	String get p234 => '运动';

	/// zh-CN: '篮球'
	String get p235 => '篮球';

	/// zh-CN: '足球'
	String get p249 => '足球';

	/// zh-CN: '健身'
	String get p164 => '健身';

	/// zh-CN: '竞技体育'
	String get p236 => '竞技体育';

	/// zh-CN: '运动文化'
	String get p237 => '运动文化';

	/// zh-CN: '运动综合'
	String get p238 => '运动综合';

	/// zh-CN: '汽车'
	String get p223 => '汽车';

	/// zh-CN: '汽车知识科普'
	String get p258 => '汽车知识科普';

	/// zh-CN: '购车攻略'
	String get p227 => '购车攻略';

	/// zh-CN: '新能源车'
	String get p247 => '新能源车';

	/// zh-CN: '赛车'
	String get p245 => '赛车';

	/// zh-CN: '改装玩车'
	String get p246 => '改装玩车';

	/// zh-CN: '摩托车'
	String get p240 => '摩托车';

	/// zh-CN: '房车'
	String get p248 => '房车';

	/// zh-CN: '汽车生活'
	String get p176 => '汽车生活';

	/// zh-CN: '生活'
	String get p160 => '生活';

	/// zh-CN: '搞笑'
	String get p138 => '搞笑';

	/// zh-CN: '亲子'
	String get p254 => '亲子';

	/// zh-CN: '出行'
	String get p250 => '出行';

	/// zh-CN: '三农'
	String get p251 => '三农';

	/// zh-CN: '家居房产'
	String get p239 => '家居房产';

	/// zh-CN: '手工'
	String get p161 => '手工';

	/// zh-CN: '绘画'
	String get p162 => '绘画';

	/// zh-CN: '日常'
	String get p21 => '日常';

	/// zh-CN: '美食'
	String get p211 => '美食';

	/// zh-CN: '美食制作'
	String get p76 => '美食制作';

	/// zh-CN: '美食侦探'
	String get p212 => '美食侦探';

	/// zh-CN: '美食测评'
	String get p213 => '美食测评';

	/// zh-CN: '田园美食'
	String get p214 => '田园美食';

	/// zh-CN: '美食记录'
	String get p215 => '美食记录';

	/// zh-CN: '动物圈'
	String get p217 => '动物圈';

	/// zh-CN: '喵星人'
	String get p218 => '喵星人';

	/// zh-CN: '汪星人'
	String get p219 => '汪星人';

	/// zh-CN: '小宠异宠'
	String get p222 => '小宠异宠';

	/// zh-CN: '野生动物'
	String get p221 => '野生动物';

	/// zh-CN: '动物二创'
	String get p220 => '动物二创';

	/// zh-CN: '动物综合'
	String get p75 => '动物综合';

	/// zh-CN: '鬼畜'
	String get p119 => '鬼畜';

	/// zh-CN: '鬼畜调教'
	String get p22 => '鬼畜调教';

	/// zh-CN: '音MAD'
	String get p26 => '音MAD';

	/// zh-CN: '人力VOCALOID'
	String get p126 => '人力VOCALOID';

	/// zh-CN: '鬼畜剧场'
	String get p216 => '鬼畜剧场';

	/// zh-CN: '教程演示'
	String get p127 => '教程演示';

	/// zh-CN: '时尚'
	String get p155 => '时尚';

	/// zh-CN: '美妆护肤'
	String get p157 => '美妆护肤';

	/// zh-CN: '仿妆cos'
	String get p252 => '仿妆cos';

	/// zh-CN: '穿搭'
	String get p158 => '穿搭';

	/// zh-CN: '时尚潮流'
	String get p159 => '时尚潮流';

	/// zh-CN: '资讯'
	String get p202 => '资讯';

	/// zh-CN: '热点'
	String get p203 => '热点';

	/// zh-CN: '环球'
	String get p204 => '环球';

	/// zh-CN: '社会'
	String get p205 => '社会';

	/// zh-CN: '综合'
	String get p206 => '综合';

	/// zh-CN: '娱乐'
	String get p5 => '娱乐';

	/// zh-CN: '娱乐杂谈'
	String get p241 => '娱乐杂谈';

	/// zh-CN: 'CP安利'
	String get p262 => 'CP安利';

	/// zh-CN: '颜值安利'
	String get p263 => '颜值安利';

	/// zh-CN: '娱乐粉丝创作'
	String get p242 => '娱乐粉丝创作';

	/// zh-CN: '娱乐资讯'
	String get p264 => '娱乐资讯';

	/// zh-CN: '明星综合'
	String get p137 => '明星综合';

	/// zh-CN: '综艺'
	String get p71 => '综艺';

	/// zh-CN: '影视'
	String get p181 => '影视';

	/// zh-CN: '影视杂谈'
	String get p182 => '影视杂谈';

	/// zh-CN: '影视剪辑'
	String get p183 => '影视剪辑';

	/// zh-CN: '影视整活'
	String get p260 => '影视整活';

	/// zh-CN: 'AI影像'
	String get p259 => 'AI影像';

	/// zh-CN: '预告·资讯'
	String get p184 => '预告·资讯';

	/// zh-CN: '小剧场'
	String get p85 => '小剧场';

	/// zh-CN: '短片'
	String get p256 => '短片';

	/// zh-CN: '影视综合'
	String get p261 => '影视综合';

	/// zh-CN: '纪录片'
	String get p177 => '纪录片';

	/// zh-CN: '人文·历史'
	String get p37 => '人文·历史';

	/// zh-CN: '科学·探索·自然'
	String get p178 => '科学·探索·自然';

	/// zh-CN: '军事'
	String get p179 => '军事';

	/// zh-CN: '社会·美食·旅行'
	String get p180 => '社会·美食·旅行';

	/// zh-CN: '电影'
	String get p23 => '电影';

	/// zh-CN: '华语电影'
	String get p147 => '华语电影';

	/// zh-CN: '欧美电影'
	String get p145 => '欧美电影';

	/// zh-CN: '日本电影'
	String get p146 => '日本电影';

	/// zh-CN: '其他国家'
	String get p83 => '其他国家';

	/// zh-CN: '电视剧'
	String get p11 => '电视剧';

	/// zh-CN: '国产剧'
	String get p185 => '国产剧';

	/// zh-CN: '海外剧'
	String get p187 => '海外剧';

	/// zh-CN: '推荐'
	String get regionWhole => '推荐';

	/// zh-CN: '入站必刷'
	String get preciousTitle => '入站必刷';

	/// zh-CN: '动态详情'
	String get dynamicDetailTitle => '动态详情';

	/// zh-CN: '转发'
	String get dynamicForward => '转发';

	/// zh-CN: '{count: int} 张图片'
	String dynamicPictureCount({required int count}) => '${count} 张图片';

	/// zh-CN: '查看详情'
	String get dynamicOpenTarget => '查看详情';

	/// zh-CN: '筛选'
	String get pgcFilterTitle => '筛选';

	/// zh-CN: '已筛选'
	String get pgcFiltered => '已筛选';

	/// zh-CN: '清除筛选'
	String get pgcFilterClear => '清除筛选';

	/// zh-CN: '索引'
	String get pgcIndexTitle => '索引';

	/// zh-CN: '时间表'
	String get timelineTitle => '时间表';

	/// zh-CN: '版本'
	String get pgcVersionTitle => '版本';

	/// zh-CN: '全部版本'
	String get pgcVersionAny => '全部版本';

	/// zh-CN: '正片'
	String get pgcVersionFeature => '正片';

	/// zh-CN: '电影'
	String get pgcVersionMovie => '电影';

	/// zh-CN: '其他'
	String get pgcVersionOther => '其他';

	/// zh-CN: '地区'
	String get pgcAreaTitle => '地区';

	/// zh-CN: '全部地区'
	String get pgcAreaAny => '全部地区';

	/// zh-CN: '中国大陆'
	String get pgcAreaChinaMainland => '中国大陆';

	/// zh-CN: '日本'
	String get pgcAreaJapan => '日本';

	/// zh-CN: '美国'
	String get pgcAreaUsa => '美国';

	/// zh-CN: '英国'
	String get pgcAreaUk => '英国';

	/// zh-CN: '中国香港'
	String get pgcAreaHongKong => '中国香港';

	/// zh-CN: '中国台湾'
	String get pgcAreaTaiwan => '中国台湾';

	/// zh-CN: '韩国'
	String get pgcAreaKorea => '韩国';

	/// zh-CN: '法国'
	String get pgcAreaFrance => '法国';

	/// zh-CN: '泰国'
	String get pgcAreaThailand => '泰国';

	/// zh-CN: '西班牙'
	String get pgcAreaSpain => '西班牙';

	/// zh-CN: '俄罗斯'
	String get pgcAreaRussia => '俄罗斯';

	/// zh-CN: '德国'
	String get pgcAreaGermany => '德国';

	/// zh-CN: '其他'
	String get pgcAreaOther => '其他';

	/// zh-CN: '印度'
	String get pgcAreaIndia => '印度';

	/// zh-CN: '意大利'
	String get pgcAreaItaly => '意大利';

	/// zh-CN: '澳大利亚'
	String get pgcAreaAustralia => '澳大利亚';

	/// zh-CN: '配音'
	String get pgcLanguageTitle => '配音';

	/// zh-CN: '全部'
	String get pgcLanguageAny => '全部';

	/// zh-CN: '原声'
	String get pgcLanguageOriginal => '原声';

	/// zh-CN: '中文配音'
	String get pgcLanguageChinese => '中文配音';

	/// zh-CN: '完结状态'
	String get pgcFinishTitle => '完结状态';

	/// zh-CN: '全部'
	String get pgcFinishAny => '全部';

	/// zh-CN: '完结'
	String get pgcFinishDone => '完结';

	/// zh-CN: '连载'
	String get pgcFinishAiring => '连载';

	/// zh-CN: '付费'
	String get pgcPayTitle => '付费';

	/// zh-CN: '全部'
	String get pgcPayAny => '全部';

	/// zh-CN: '免费'
	String get pgcPayFree => '免费';

	/// zh-CN: '付费'
	String get pgcPayPaid => '付费';

	/// zh-CN: '大会员'
	String get pgcPayVip => '大会员';

	/// zh-CN: '更新时间'
	String get pgcOrderUpdate => '更新时间';

	/// zh-CN: '弹幕数量'
	String get pgcOrderDanmaku => '弹幕数量';

	/// zh-CN: '播放数量'
	String get pgcOrderPlay => '播放数量';

	/// zh-CN: '追剧人数'
	String get pgcOrderFollow => '追剧人数';

	/// zh-CN: '最高评分'
	String get pgcOrderScore => '最高评分';

	/// zh-CN: '开播时间'
	String get pgcOrderStart => '开播时间';

	/// zh-CN: '上映时间'
	String get pgcOrderRelease => '上映时间';

	/// zh-CN: '排序方向'
	String get pgcSortTitle => '排序方向';

	/// zh-CN: '从高到低'
	String get pgcSortDesc => '从高到低';

	/// zh-CN: '从低到高'
	String get pgcSortAsc => '从低到高';

	/// zh-CN: '没有符合条件的剧集'
	String get pgcIndexEmpty => '没有符合条件的剧集';

	/// zh-CN: '时间表没有加载出来'
	String get timelineFailed => '时间表没有加载出来';

	/// zh-CN: '这个分类没有时间表'
	String get timelineEmpty => '这个分类没有时间表';

	/// zh-CN: '这一天没有更新'
	String get timelineEmptyDay => '这一天没有更新';

	/// zh-CN: '已更新'
	String get timelineAired => '已更新';

	/// zh-CN: '待更新'
	String get timelinePending => '待更新';

	/// zh-CN: '延期'
	String get timelineDelayed => '延期';

	/// zh-CN: '未命名'
	String get timelineUntitled => '未命名';

	/// zh-CN: '{month: int}-{day: int}'
	String timelineDayChip({required int month, required int day}) => '${month}-${day}';

	/// zh-CN: '周一'
	String get weekday1 => '周一';

	/// zh-CN: '周二'
	String get weekday2 => '周二';

	/// zh-CN: '周三'
	String get weekday3 => '周三';

	/// zh-CN: '周四'
	String get weekday4 => '周四';

	/// zh-CN: '周五'
	String get weekday5 => '周五';

	/// zh-CN: '周六'
	String get weekday6 => '周六';

	/// zh-CN: '周日'
	String get weekday7 => '周日';

	/// zh-CN: '演员'
	String get seasonCast => '演员';

	/// zh-CN: '制作信息'
	String get seasonStaff => '制作信息';

	/// zh-CN: '预告 · 花絮'
	String get seasonExtras => '预告 · 花絮';

	/// zh-CN: '下载全部'
	String get downloadAllPartsShort => '下载全部';

	/// zh-CN: '跳转'
	String get partsJumpShort => '跳转';

	/// zh-CN: '大会员专享'
	String get qualityMembersOnly => '大会员专享';

	/// zh-CN: '本机书签'
	String get localBookmark => '本机书签';

	/// zh-CN: '加入本机书签'
	String get localBookmarkAdd => '加入本机书签';

	/// zh-CN: '移出本机书签'
	String get localBookmarkRemove => '移出本机书签';

	/// zh-CN: 'B站收藏夹'
	String get biliFavFolder => 'B站收藏夹';

	/// zh-CN: '网页登录'
	String get signInWeb => '网页登录';

	/// zh-CN: 'App 扫码登录'
	String get signInAppQr => 'App 扫码登录';

	/// zh-CN: '选择一种登录方式，登录后即可使用点赞、投币、收藏与弹幕。'
	String get signInChooseHint => '选择一种登录方式，登录后即可使用点赞、投币、收藏与弹幕。';

	/// zh-CN: '详情·评论'
	String get detailDoor => '详情·评论';

	/// zh-CN: '系列换季'
	String get seriesSwitch => '系列换季';

	/// zh-CN: '本机历史'
	String get localHistory => '本机历史';

	/// zh-CN: '平台历史'
	String get platformHistory => '平台历史';

	/// zh-CN: '清空本机观看历史'
	String get clearHistoryConfirmTitle => '清空本机观看历史';

	/// zh-CN: '将删除本机保存的全部播放进度与历史记录，且不可恢复。确定继续吗？'
	String get clearHistoryConfirmDesc => '将删除本机保存的全部播放进度与历史记录，且不可恢复。确定继续吗？';

	/// zh-CN: '选集下载'
	String get batchDownload => '选集下载';

	/// zh-CN: '已选 {count: int} 项'
	String selectedCount({required int count}) => '已选 ${count} 项';

	/// zh-CN: '下载所选'
	String get downloadSelected => '下载所选';

	/// zh-CN: '筛选 ({count: int})'
	String filterWithCount({required int count}) => '筛选 (${count})';

	/// zh-CN: '重置筛选'
	String get resetFilters => '重置筛选';

	/// zh-CN: 'UP 主空间'
	String get upSpaceTitle => 'UP 主空间';

	/// zh-CN: '复制链接'
	String get copyLink => '复制链接';

	/// zh-CN: 'UP 主页'
	String get upHome => 'UP 主页';

	/// zh-CN: '确定取消关注该 UP 主吗？'
	String get followUpConfirmGeneric => '确定取消关注该 UP 主吗？';

	/// zh-CN: '剧集范围：{scope}'
	String followingScope({required Object scope}) => '剧集范围：${scope}';

	/// zh-CN: '主页'
	String get spaceHome => '主页';

	/// zh-CN: '投稿'
	String get spaceUploads => '投稿';

	/// zh-CN: '合集和系列'
	String get spaceCollectionsSeries => '合集和系列';

	/// zh-CN: '追番追剧'
	String get spaceBangumi => '追番追剧';

	/// zh-CN: '查看全部'
	String get spaceViewAll => '查看全部';

	/// zh-CN: '最近投稿'
	String get spaceRecentUploads => '最近投稿';

	/// zh-CN: '影视'
	String get spaceBangumiCinema => '影视';

	/// zh-CN: 'TA 还没有发布动态'
	String get spaceDynamicsEmptyTitle => 'TA 还没有发布动态';

	/// zh-CN: 'TA 的动态会出现在这里。'
	String get spaceDynamicsEmptyDescription => 'TA 的动态会出现在这里。';

	/// zh-CN: '还没有公开的收藏夹'
	String get spaceFavouritesEmptyTitle => '还没有公开的收藏夹';

	/// zh-CN: 'TA 公开的收藏夹会出现在这里。'
	String get spaceFavouritesEmptyDescription => 'TA 公开的收藏夹会出现在这里。';

	/// zh-CN: '收藏夹没有加载出来'
	String get spaceFavouritesFailed => '收藏夹没有加载出来';

	/// zh-CN: '还没有追番追剧'
	String get spaceBangumiEmptyTitle => '还没有追番追剧';

	/// zh-CN: 'TA 追的番剧和剧会出现在这里。'
	String get spaceBangumiEmptyDescription => 'TA 追的番剧和剧会出现在这里。';

	/// zh-CN: '追番追剧没有加载出来'
	String get spaceBangumiFailed => '追番追剧没有加载出来';
}

// Path: wallpaper
class Translations$wallpaper$zh_CN {
	Translations$wallpaper$zh_CN.internal(this._root);

	final Translations _root; // ignore: unused_field

	// Translations

	/// zh-CN: '随机图源'
	String get title => '随机图源';

	/// zh-CN: '按分组从公开随机接口取图，预览后再应用。'
	String get description => '按分组从公开随机接口取图，预览后再应用。';

	/// zh-CN: '{count} 个来源'
	String sourceCount({required Object count}) => '${count} 个来源';

	/// zh-CN: '换一张'
	String get another => '换一张';

	/// zh-CN: '正在取图…'
	String get fetching => '正在取图…';

	/// zh-CN: '这张图没有取到'
	String get fetchFailed => '这张图没有取到';

	/// zh-CN: '图源返回了无法显示的图片格式'
	String get unsupported => '图源返回了无法显示的图片格式';

	/// zh-CN: '随机图片预览'
	String get previewTitle => '随机图片预览';

	/// zh-CN: '已应用为背景'
	String get applied => '已应用为背景';

	/// zh-CN: '来源'
	String get sourceLabel => '来源';

	/// zh-CN: '重试'
	String get retry => '重试';

	/// zh-CN: '必应壁纸'
	String get groupBing => '必应壁纸';

	/// zh-CN: '必应随机Biturl'
	String get sourceBingBiturl => '必应随机Biturl';

	/// zh-CN: '必应随机Jason Zeng'
	String get sourceBingJasonZeng => '必应随机Jason Zeng';

	/// zh-CN: '必应随机UAPI'
	String get sourceBingUapi => '必应随机UAPI';

	/// zh-CN: '必应随机YingJoy'
	String get sourceBingYingJoy => '必应随机YingJoy';

	/// zh-CN: '必应W3H5'
	String get sourceBingW3h5 => '必应W3H5';

	/// zh-CN: '无铭必应每日壁纸'
	String get sourceBingWumingDaily => '无铭必应每日壁纸';

	/// zh-CN: '栗次元'
	String get groupAlcy => '栗次元';

	/// zh-CN: '栗次元 · 随机'
	String get sourceAlcyRandom => '栗次元 · 随机';

	/// zh-CN: '栗次元 · ycy'
	String get sourceAlcyYcy => '栗次元 · ycy';

	/// zh-CN: '栗次元 · moez'
	String get sourceAlcyMoez => '栗次元 · moez';

	/// zh-CN: '栗次元 · ysz'
	String get sourceAlcyYsz => '栗次元 · ysz';

	/// zh-CN: '栗次元 · ys'
	String get sourceAlcyYs => '栗次元 · ys';

	/// zh-CN: '栗次元 · mp'
	String get sourceAlcyMp => '栗次元 · mp';

	/// zh-CN: '栗次元 · moemp'
	String get sourceAlcyMoemp => '栗次元 · moemp';

	/// zh-CN: '栗次元 · ysmp'
	String get sourceAlcyYsmp => '栗次元 · ysmp';

	/// zh-CN: '栗次元 · tx'
	String get sourceAlcyTx => '栗次元 · tx';

	/// zh-CN: '栗次元 · lai'
	String get sourceAlcyLai => '栗次元 · lai';

	/// zh-CN: '栗次元 · xhl'
	String get sourceAlcyXhl => '栗次元 · xhl';

	/// zh-CN: '栗次元 · bd'
	String get sourceAlcyBd => '栗次元 · bd';

	/// zh-CN: '无铭 API'
	String get groupWuming => '无铭 API';

	/// zh-CN: '无铭随机美囡图片'
	String get sourceWumingGirl => '无铭随机美囡图片';

	/// zh-CN: '无铭随机黑丝图片'
	String get sourceWumingBlackStocking => '无铭随机黑丝图片';

	/// zh-CN: '抖音美女·无铭API'
	String get sourceWumingDouyinGirl => '抖音美女·无铭API';

	/// zh-CN: '无铭随机白丝图片'
	String get sourceWumingWhiteStocking => '无铭随机白丝图片';

	/// zh-CN: '无铭随机抖音美女图片'
	String get sourceWumingDouyinGirlAlt => '无铭随机抖音美女图片';

	/// zh-CN: '无铭半次元cosplay'
	String get sourceWumingBcyCos => '无铭半次元cosplay';

	/// zh-CN: '无铭动漫壁纸'
	String get sourceWumingAnimeWallpaper => '无铭动漫壁纸';

	/// zh-CN: '无铭随机唯美女生图片'
	String get sourceWumingAestheticGirl => '无铭随机唯美女生图片';

	/// zh-CN: 'UAPI 随机图'
	String get groupUapi => 'UAPI 随机图';

	/// zh-CN: 'UAPI全部随机'
	String get sourceUapiAll => 'UAPI全部随机';

	/// zh-CN: 'UAPI二次元动漫'
	String get sourceUapiAcg => 'UAPI二次元动漫';

	/// zh-CN: 'UAPI二次元·电脑'
	String get sourceUapiAcgPc => 'UAPI二次元·电脑';

	/// zh-CN: 'UAPI二次元·手机'
	String get sourceUapiAcgMobile => 'UAPI二次元·手机';

	/// zh-CN: 'UAPI风景图'
	String get sourceUapiLandscape => 'UAPI风景图';

	/// zh-CN: 'UAPI混合动漫'
	String get sourceUapiAnime => 'UAPI混合动漫';

	/// zh-CN: 'UAPI电脑壁纸'
	String get sourceUapiPcWallpaper => 'UAPI电脑壁纸';

	/// zh-CN: 'UAPI手机壁纸'
	String get sourceUapiMobileWallpaper => 'UAPI手机壁纸';

	/// zh-CN: 'UAPI动漫图'
	String get sourceUapiGeneralAnime => 'UAPI动漫图';

	/// zh-CN: 'UAPI福瑞'
	String get sourceUapiFurry => 'UAPI福瑞';

	/// zh-CN: 'UAPI福瑞·z4k'
	String get sourceUapiFurryZ4k => 'UAPI福瑞·z4k';

	/// zh-CN: 'UAPI福瑞·szs8k'
	String get sourceUapiFurrySzs8k => 'UAPI福瑞·szs8k';

	/// zh-CN: 'UAPI福瑞·s4k'
	String get sourceUapiFurryS4k => 'UAPI福瑞·s4k';

	/// zh-CN: 'UAPI福瑞·4k'
	String get sourceUapiFurry4k => 'UAPI福瑞·4k';

	/// zh-CN: '360壁纸'
	String get group360 => '360壁纸';

	/// zh-CN: '360壁纸美女'
	String get source360Beauty => '360壁纸美女';

	/// zh-CN: '360壁纸风景'
	String get source360Landscape => '360壁纸风景';

	/// zh-CN: '360壁纸游戏'
	String get source360Game => '360壁纸游戏';

	/// zh-CN: '360壁纸影视'
	String get source360Movie => '360壁纸影视';

	/// zh-CN: '360壁纸时尚'
	String get source360Fashion => '360壁纸时尚';

	/// zh-CN: '360壁纸明星'
	String get source360Star => '360壁纸明星';

	/// zh-CN: '360壁纸汽车'
	String get source360Car => '360壁纸汽车';

	/// zh-CN: '360壁纸萌宠'
	String get source360Pet => '360壁纸萌宠';

	/// zh-CN: '360壁纸清新'
	String get source360Fresh => '360壁纸清新';

	/// zh-CN: '360壁纸体育'
	String get source360Sport => '360壁纸体育';

	/// zh-CN: '360壁纸萌娃'
	String get source360Child => '360壁纸萌娃';

	/// zh-CN: '360壁纸军事'
	String get source360Military => '360壁纸军事';

	/// zh-CN: '360壁纸动漫'
	String get source360Anime => '360壁纸动漫';

	/// zh-CN: '360壁纸日历'
	String get source360Calendar => '360壁纸日历';

	/// zh-CN: '360壁纸爱情'
	String get source360Love => '360壁纸爱情';

	/// zh-CN: '360壁纸格言'
	String get source360Motto => '360壁纸格言';

	/// zh-CN: '其他图源'
	String get groupMisc => '其他图源';

	/// zh-CN: '小晓API'
	String get sourceXxapi => '小晓API';

	/// zh-CN: 'mtyqx'
	String get sourceMtyqx => 'mtyqx';

	/// zh-CN: 'picsum'
	String get sourcePicsum => 'picsum';

	/// zh-CN: 'dmoe'
	String get sourceDmoe => 'dmoe';

	/// zh-CN: 'loliApi'
	String get sourceLoliapi => 'loliApi';

	/// zh-CN: 'catvod'
	String get sourceCatvod => 'catvod';

	/// zh-CN: '性感美女'
	String get groupSexy => '性感美女';

	/// zh-CN: '随机黑丝·小小API'
	String get sourceSexyBlackStockingXxapi => '随机黑丝·小小API';

	/// zh-CN: '随机白丝·小小API'
	String get sourceSexyWhiteStockingXxapi => '随机白丝·小小API';

	/// zh-CN: '随机JK·小小API'
	String get sourceSexyJkXxapi => '随机JK·小小API';

	/// zh-CN: '随机小姐姐·素颜API'
	String get sourceSexyGirlSuyan => '随机小姐姐·素颜API';

	/// zh-CN: '随机美女·素颜API'
	String get sourceSexyBeautySuyan => '随机美女·素颜API';

	/// zh-CN: '随机妹子·素颜API'
	String get sourceSexyMeiziSuyan => '随机妹子·素颜API';

	/// zh-CN: '随机黑丝·素颜API'
	String get sourceSexyBlackStockingSuyan => '随机黑丝·素颜API';

	/// zh-CN: '随机妹子·小渡API'
	String get sourceSexyMeiziXiaodu => '随机妹子·小渡API';

	/// zh-CN: '随机丝袜·Nonebot'
	String get sourceSexyStockingNonebot => '随机丝袜·Nonebot';

	/// zh-CN: 'PC美女壁纸·Ltywl'
	String get sourceSexyPcLtywl => 'PC美女壁纸·Ltywl';

	/// zh-CN: 'PE美女壁纸·Ltywl'
	String get sourceSexyPeLtywl => 'PE美女壁纸·Ltywl';

	/// zh-CN: '美女壁纸·极数本源'
	String get sourceSexyBeautyApizero => '美女壁纸·极数本源';

	/// zh-CN: '电脑端小姐姐·Nsuuu'
	String get sourceSexyPcNsuuu => '电脑端小姐姐·Nsuuu';

	/// zh-CN: '随机白丝·Nsuuu'
	String get sourceSexyWhiteStockingNsuuu => '随机白丝·Nsuuu';

	/// zh-CN: '随机美女·搏天API'
	String get sourceSexyBeautyBtstu => '随机美女·搏天API';

	/// zh-CN: '随机二次元·搏天API'
	String get sourceSexyAnimeBtstu => '随机二次元·搏天API';

	/// zh-CN: '随机小姐姐·快手'
	String get sourceSexyGirlKuaishou => '随机小姐姐·快手';

	/// zh-CN: '随机Cos·Nonebot'
	String get sourceSexyCosNonebot => '随机Cos·Nonebot';

	/// zh-CN: '随机美女·CZL'
	String get sourceSexyBeautyCzl => '随机美女·CZL';

	/// zh-CN: '随机美女·Mioical'
	String get sourceSexyBeautyMioical => '随机美女·Mioical';
}

// Path: backup.preview
class Translations$backup$preview$zh_CN {
	Translations$backup$preview$zh_CN.internal(this._root);

	final Translations _root; // ignore: unused_field

	// Translations

	/// zh-CN: '恢复后会这样变化'
	String get changes => '恢复后会这样变化';

	/// zh-CN: '这是只含关注的备份：只会恢复关注房间与关注分区。'
	String get followsOnlyFile => '这是只含关注的备份：只会恢复关注房间与关注分区。';

	/// zh-CN: '{current: int} → {incoming: int}'
	String figures({required int current, required int incoming}) => '${current} → ${incoming}';

	/// zh-CN: '新增 {count: int}'
	String added({required int count}) => '新增 ${count}';

	/// zh-CN: '移除 {count: int}'
	String removed({required int count}) => '移除 ${count}';

	/// zh-CN: '无变化'
	String get same => '无变化';

	/// zh-CN: '{count: int} 项'
	String items({required int count}) => '${count} 项';

	/// zh-CN: '其中 {count: int} 项与当前不同'
	String settingsChanged({required int count}) => '其中 ${count} 项与当前不同';

	/// zh-CN: '另有 {count: int} 项为较新版本写入，本次恢复原样保留'
	String settingsUnknown({required int count}) => '另有 ${count} 项为较新版本写入，本次恢复原样保留';

	/// zh-CN: '都与当前相同'
	String get settingsSame => '都与当前相同';

	/// zh-CN: '只写入文件里的这些凭据，本机其他凭据不变'
	String get accounts => '只写入文件里的这些凭据，本机其他凭据不变';

	/// zh-CN: '保持不变：{sections: String}'
	String kept({required String sections}) => '保持不变：${sections}';

	/// zh-CN: '、'
	String get separator => '、';

	/// zh-CN: '{count: int} 项内容无法读取，将跳过'
	String skipped({required int count}) => '${count} 项内容无法读取，将跳过';

	/// zh-CN: '不会新增或移除任何条目，设置也都与当前相同'
	String get nothing => '不会新增或移除任何条目，设置也都与当前相同';

	/// zh-CN: '恢复会替换上面列出的内容，无法撤销；需要时先创建一份备份。'
	String get warning => '恢复会替换上面列出的内容，无法撤销；需要时先创建一份备份。';

	/// zh-CN: '恢复'
	String get confirm => '恢复';
}

// Path: backup.webdavHelp
class Translations$backup$webdavHelp$zh_CN {
	Translations$backup$webdavHelp$zh_CN.internal(this._root);

	final Translations _root; // ignore: unused_field

	// Translations

	/// zh-CN: '开始前说明'
	String get introSection => '开始前说明';

	/// zh-CN: '坚果云支持通过 WebDAV 备份和管理文件。本页以坚果云个人账号为示例。 免费版当前每月上传流量 1 GB、下载流量 3 GB，空间随上传的数据增长。套餐规则可能调整，依赖额度前请查看官方页面。'
	String get introBody => '坚果云支持通过 WebDAV 备份和管理文件。本页以坚果云个人账号为示例。\n免费版当前每月上传流量 1 GB、下载流量 3 GB，空间随上传的数据增长。套餐规则可能调整，依赖额度前请查看官方页面。';

	/// zh-CN: '连接参数'
	String get paramsSection => '连接参数';

	/// zh-CN: 'WebDAV 服务器地址'
	String get serverTitle => 'WebDAV 服务器地址';

	/// zh-CN: '复制服务器地址'
	String get copyServer => '复制服务器地址';

	/// zh-CN: '服务器地址已复制'
	String get serverCopied => '服务器地址已复制';

	/// zh-CN: '用户名'
	String get usernameTitle => '用户名';

	/// zh-CN: '坚果云账号邮箱'
	String get usernameHint => '坚果云账号邮箱';

	/// zh-CN: 'WebDAV 应用密码'
	String get appPasswordTitle => 'WebDAV 应用密码';

	/// zh-CN: '使用独立的应用密码，不是账号登录密码'
	String get appPasswordHint => '使用独立的应用密码，不是账号登录密码';

	/// zh-CN: '注册坚果云账号'
	String get registerSection => '注册坚果云账号';

	/// zh-CN: '1. 在浏览器打开 https://www.jianguoyun.com。 2. 选择注册并使用邮箱创建账号。 3. 按页面提示完成账号验证。'
	String get registerSteps => '1. 在浏览器打开 https://www.jianguoyun.com。\n2. 选择注册并使用邮箱创建账号。\n3. 按页面提示完成账号验证。';

	/// zh-CN: '在注册页面完成要求的账号信息。'
	String get registerForm => '在注册页面完成要求的账号信息。';

	/// zh-CN: '在网页端登录'
	String get loginSection => '在网页端登录';

	/// zh-CN: '1. 应用密码需要在坚果云网页端管理。 2. 使用已注册账号和账号密码登录。'
	String get loginSteps => '1. 应用密码需要在坚果云网页端管理。\n2. 使用已注册账号和账号密码登录。';

	/// zh-CN: '生成独立应用密码'
	String get passwordSection => '生成独立应用密码';

	/// zh-CN: '1. 打开账号菜单并选择“账户信息”。'
	String get accountSteps => '1. 打开账号菜单并选择“账户信息”。';

	/// zh-CN: '2. 打开“安全选项”。'
	String get securitySteps => '2. 打开“安全选项”。';

	/// zh-CN: '3. 找到“第三方应用管理”。 4. 添加应用密码，使用 Pure Live 等易识别名称，然后生成密码。'
	String get generateSteps => '3. 找到“第三方应用管理”。\n4. 添加应用密码，使用 Pure Live 等易识别名称，然后生成密码。';

	/// zh-CN: '5. 立即复制并妥善保存生成的密码；密码丢失或被撤销后重新创建。'
	String get passwordOnce => '5. 立即复制并妥善保存生成的密码；密码丢失或被撤销后重新创建。';

	/// zh-CN: '在 Pure Live 中填写配置'
	String get genericSection => '在 Pure Live 中填写配置';

	/// zh-CN: '名称：用于识别此配置的任意名称 地址：https://dav.jianguoyun.com/dav/ 或已存在的子目录地址 用户名：坚果云账号邮箱 密码：独立的应用密码 使用其他 WebDAV 服务时，请填写对应服务商的目录地址和凭据；Pure Live 会分别保存每项配置。'
	String get genericBody => '名称：用于识别此配置的任意名称\n地址：https://dav.jianguoyun.com/dav/ 或已存在的子目录地址\n用户名：坚果云账号邮箱\n密码：独立的应用密码\n\n使用其他 WebDAV 服务时，请填写对应服务商的目录地址和凭据；Pure Live 会分别保存每项配置。';

	/// zh-CN: '常见问题'
	String get issuesSection => '常见问题';

	/// zh-CN: '1. 服务器拒绝账号或密码'
	String get issueCredentialsQ => '1. 服务器拒绝账号或密码';

	/// zh-CN: '核对账号邮箱并使用独立应用密码；应用密码被撤销后需要重新生成。'
	String get issueCredentialsA => '核对账号邮箱并使用独立应用密码；应用密码被撤销后需要重新生成。';

	/// zh-CN: '2. 浏览器打开地址时显示异常'
	String get issueBrowserQ => '2. 浏览器打开地址时显示异常';

	/// zh-CN: 'WebDAV 地址用于 WebDAV 客户端，普通浏览器可能显示认证提示或错误；请在 Pure Live 内验证。'
	String get issueBrowserA => 'WebDAV 地址用于 WebDAV 客户端，普通浏览器可能显示认证提示或错误；请在 Pure Live 内验证。';

	/// zh-CN: '3. 上传或恢复失败'
	String get issueUploadQ => '3. 上传或恢复失败';

	/// zh-CN: '检查账号额度、目录写入权限、当前网络连接，以及远端文件是否仍然存在。'
	String get issueUploadA => '检查账号额度、目录写入权限、当前网络连接，以及远端文件是否仍然存在。';

	/// zh-CN: '4. 连接超时'
	String get issueTimeoutQ => '4. 连接超时';

	/// zh-CN: '重新核对完整的 HTTPS 目录地址和当前网络或代理路径，再使用页面内的重试操作。'
	String get issueTimeoutA => '重新核对完整的 HTTPS 目录地址和当前网络或代理路径，再使用页面内的重试操作。';

	/// zh-CN: '5. 撤销访问或重置密码'
	String get issueRevokeQ => '5. 撤销访问或重置密码';

	/// zh-CN: '在“第三方应用管理”中删除对应条目，生成新应用密码，并更新 Pure Live 配置。'
	String get issueRevokeA => '在“第三方应用管理”中删除对应条目，生成新应用密码，并更新 Pure Live 配置。';

	/// zh-CN: '当前服务限制'
	String get limitsSection => '当前服务限制';

	/// zh-CN: '坚果云官方 WebDAV 帮助目前列出：默认单文件上传上限 500 MB；免费账号每 30 分钟最多 600 次请求，付费账号 1500 次；单次目录响应最多 750 项。服务规则可能调整，请以最新官方帮助为准。'
	String get limitsBody => '坚果云官方 WebDAV 帮助目前列出：默认单文件上传上限 500 MB；免费账号每 30 分钟最多 600 次请求，付费账号 1500 次；单次目录响应最多 750 项。服务规则可能调整，请以最新官方帮助为准。';

	/// zh-CN: '快速参考'
	String get summarySection => '快速参考';

	/// zh-CN: '地址：https://dav.jianguoyun.com/dav/ 用户名：坚果云账号邮箱 密码：坚果云生成的独立应用密码'
	String get summaryBody => '地址：https://dav.jianguoyun.com/dav/\n用户名：坚果云账号邮箱\n密码：坚果云生成的独立应用密码';

	/// zh-CN: '打开官方 WebDAV 帮助'
	String get openOfficial => '打开官方 WebDAV 帮助';

	/// zh-CN: '设置截图 {number: int}'
	String screenshotLabel({required int number}) => '设置截图 ${number}';

	/// zh-CN: '示例图片加载失败'
	String get imageFailed => '示例图片加载失败';

	/// zh-CN: '关闭'
	String get closeImage => '关闭';
}

// Path: backup.cloud
class Translations$backup$cloud$zh_CN {
	Translations$backup$cloud$zh_CN.internal(this._root);

	final Translations _root; // ignore: unused_field

	// Translations

	/// zh-CN: '云端备份'
	String get title => '云端备份';

	/// zh-CN: '正在检测云端连通性…'
	String get probing => '正在检测云端连通性…';

	/// zh-CN: '先确认本机能访问 Firebase，再加载云端组件。'
	String get probingDesc => '先确认本机能访问 Firebase，再加载云端组件。';

	/// zh-CN: '无法连接云端'
	String get unreachable => '无法连接云端';

	/// zh-CN: '本机当前网络访问不到 Firebase（国内网络通常如此）。本地备份、WebDAV 与局域网同步不受影响。'
	String get unreachableDesc => '本机当前网络访问不到 Firebase（国内网络通常如此）。本地备份、WebDAV 与局域网同步不受影响。';

	/// zh-CN: '重试'
	String get retry => '重试';

	/// zh-CN: '邮箱登录'
	String get signInSection => '邮箱登录';

	/// zh-CN: '邮箱'
	String get emailHint => '邮箱';

	/// zh-CN: '密码（至少 6 位）'
	String get passwordHint => '密码（至少 6 位）';

	/// zh-CN: '登录'
	String get signIn => '登录';

	/// zh-CN: '注册'
	String get signUp => '注册';

	/// zh-CN: '忘记密码'
	String get forgot => '忘记密码';

	/// zh-CN: '重置密码邮件已发送'
	String get resetSent => '重置密码邮件已发送';

	/// zh-CN: '第三方登录'
	String get gitHubSection => '第三方登录';

	/// zh-CN: '使用 GitHub 登录'
	String get gitHub => '使用 GitHub 登录';

	/// zh-CN: '在系统浏览器里授权后自动返回。'
	String get gitHubMobileHint => '在系统浏览器里授权后自动返回。';

	/// zh-CN: '打开浏览器完成授权；回跳链接会自动送回应用，若没有则把页面给出的链接粘贴进来。'
	String get gitHubDesktopHint => '打开浏览器完成授权；回跳链接会自动送回应用，若没有则把页面给出的链接粘贴进来。';

	/// zh-CN: '电视上不便完成网页授权，请用邮箱登录，或在手机/电脑上登录后再同步。'
	String get gitHubTvHint => '电视上不便完成网页授权，请用邮箱登录，或在手机/电脑上登录后再同步。';

	/// zh-CN: '粘贴授权链接'
	String get gitHubPasteTitle => '粘贴授权链接';

	/// zh-CN: '浏览器授权完成后，页面会给出一条以 purelive:// 开头的链接；如果应用没有自动收到，复制它粘贴到这里。'
	String get gitHubPasteBody => '浏览器授权完成后，页面会给出一条以 purelive:// 开头的链接；如果应用没有自动收到，复制它粘贴到这里。';

	/// zh-CN: '账号'
	String get accountSection => '账号';

	/// zh-CN: '邮箱登录'
	String get viaEmail => '邮箱登录';

	/// zh-CN: 'GitHub 登录'
	String get viaGitHub => 'GitHub 登录';

	/// zh-CN: '角色 {role: String}'
	String roleLabel({required String role}) => '角色 ${role}';

	/// zh-CN: '可上传'
	String get uploadAllowed => '可上传';

	/// zh-CN: '不可上传'
	String get uploadRefused => '不可上传';

	/// zh-CN: '退出登录'
	String get signOut => '退出登录';

	/// zh-CN: '云端备份文件'
	String get documentSection => '云端备份文件';

	/// zh-CN: '云端已有备份'
	String get stored => '云端已有备份';

	/// zh-CN: '更新于 {time: String}'
	String storedAt({required String time}) => '更新于 ${time}';

	/// zh-CN: '来自 {version: String}'
	String storedVersion({required String version}) => '来自 ${version}';

	/// zh-CN: '旧版格式'
	String get storedLegacy => '旧版格式';

	/// zh-CN: '云端还没有备份'
	String get nothingStored => '云端还没有备份';

	/// zh-CN: '上传后，其他设备登录同一账号即可下载恢复。'
	String get nothingStoredDesc => '上传后，其他设备登录同一账号即可下载恢复。';

	/// zh-CN: '上传备份'
	String get upload => '上传备份';

	/// zh-CN: '选择要上传的内容，覆盖云端已有的备份文件。'
	String get uploadDesc => '选择要上传的内容，覆盖云端已有的备份文件。';

	/// zh-CN: '云端只保留一份；这次上传会替换之前的。'
	String get uploadNote => '云端只保留一份；这次上传会替换之前的。';

	/// zh-CN: '已上传到云端'
	String get uploadDone => '已上传到云端';

	/// zh-CN: '下载并恢复'
	String get download => '下载并恢复';

	/// zh-CN: '读取云端备份，选择要恢复的内容后覆盖本机。'
	String get downloadDesc => '读取云端备份，选择要恢复的内容后覆盖本机。';

	/// zh-CN: '从云端恢复哪些内容'
	String get pickRestoreTitle => '从云端恢复哪些内容';

	/// zh-CN: '这是旧版应用写的备份：关注、分区、历史与 Cookie 可以恢复；以下旧版内容本版本无法迁移：{skipped: String}。'
	String legacyNote({required String skipped}) => '这是旧版应用写的备份：关注、分区、历史与 Cookie 可以恢复；以下旧版内容本版本无法迁移：${skipped}。';

	/// zh-CN: '删除云端备份'
	String get delete => '删除云端备份';

	/// zh-CN: '只删除云端的备份文件，账号与本机数据不受影响。'
	String get deleteDesc => '只删除云端的备份文件，账号与本机数据不受影响。';

	/// zh-CN: '删除云端备份？'
	String get deleteTitle => '删除云端备份？';

	/// zh-CN: '云端备份已删除'
	String get deleteDone => '云端备份已删除';

	/// zh-CN: '管理'
	String get adminSection => '管理';

	/// zh-CN: '账号管理'
	String get adminTitle => '账号管理';

	/// zh-CN: '先在云端备份页登录。'
	String get adminSignedOut => '先在云端备份页登录。';

	/// zh-CN: '当前账号没有管理权限'
	String get adminNoPower => '当前账号没有管理权限';

	/// zh-CN: '只有管理员或管理者能查看与管理其他账号。'
	String get adminNoPowerDesc => '只有管理员或管理者能查看与管理其他账号。';

	/// zh-CN: '按邮箱开头搜索'
	String get adminSearchHint => '按邮箱开头搜索';

	/// zh-CN: '没有匹配的账号'
	String get adminEmpty => '没有匹配的账号';

	/// zh-CN: '允许上传'
	String get adminAllowUpload => '允许上传';

	/// zh-CN: '禁止上传'
	String get adminRefuseUpload => '禁止上传';

	/// zh-CN: '设为管理者'
	String get adminPromote => '设为管理者';

	/// zh-CN: '撤销管理者'
	String get adminDemote => '撤销管理者';

	/// zh-CN: '删除账号数据'
	String get adminDelete => '删除账号数据';

	/// zh-CN: '删除 {email: String} 的云端数据？'
	String adminDeleteTitle({required String email}) => '删除 ${email} 的云端数据？';

	/// zh-CN: '删除该账号的备份文件与权限记录；登录账号本身需在 Firebase 控制台删除。'
	String get adminDeleteDesc => '删除该账号的备份文件与权限记录；登录账号本身需在 Firebase 控制台删除。';

	/// zh-CN: '已删除'
	String get adminDeleted => '已删除';

	/// zh-CN: '全部账号'
	String get statTotal => '全部账号';

	/// zh-CN: '管理员'
	String get statAdmins => '管理员';

	/// zh-CN: '管理者'
	String get statManagers => '管理者';

	/// zh-CN: '普通用户'
	String get statUsers => '普通用户';

	/// zh-CN: '可上传'
	String get statUploaders => '可上传';

	/// zh-CN: '邮箱'
	String get colEmail => '邮箱';

	/// zh-CN: '角色'
	String get colRole => '角色';

	/// zh-CN: '上传'
	String get colUpload => '上传';

	/// zh-CN: '操作'
	String get colActions => '操作';

	/// zh-CN: '账号分页'
	String get adminPageLabel => '账号分页';

	/// zh-CN: '管理员'
	String get roleAdmin => '管理员';

	/// zh-CN: '管理者'
	String get roleManager => '管理者';

	/// zh-CN: '普通用户'
	String get roleUser => '普通用户';

	/// zh-CN: '请输入有效的邮箱地址'
	String get errInvalidEmail => '请输入有效的邮箱地址';

	/// zh-CN: '邮箱或密码不正确'
	String get errWrongCredentials => '邮箱或密码不正确';

	/// zh-CN: '该邮箱已注册，请直接登录'
	String get errEmailInUse => '该邮箱已注册，请直接登录';

	/// zh-CN: '密码至少 6 位'
	String get errWeakPassword => '密码至少 6 位';

	/// zh-CN: '尝试过于频繁，稍后再试'
	String get errTooMany => '尝试过于频繁，稍后再试';

	/// zh-CN: '网络错误，请检查连接或代理'
	String get errNetwork => '网络错误，请检查连接或代理';

	/// zh-CN: '该账号已被停用'
	String get errDisabled => '该账号已被停用';

	/// zh-CN: '没有权限执行此操作'
	String get errPermission => '没有权限执行此操作';

	/// zh-CN: '该账号未被允许上传，请联系管理员'
	String get errUploadRefused => '该账号未被允许上传，请联系管理员';

	/// zh-CN: '云端还没有备份'
	String get errNothingStored => '云端还没有备份';

	/// zh-CN: '云端数据不是有效的备份'
	String get errNotBackup => '云端数据不是有效的备份';

	/// zh-CN: '链接里没有有效的授权信息'
	String get errCallbackInvalid => '链接里没有有效的授权信息';

	/// zh-CN: '请先登录'
	String get errSignedOut => '请先登录';

	/// zh-CN: '已取消'
	String get errCancelled => '已取消';

	/// zh-CN: '操作失败（{code: String}）'
	String errUnknown({required String code}) => '操作失败（${code}）';
}

/// The flat map containing all translations for locale <zh-CN>.
/// Only for edge cases! For simple maps, use the map function of this library.
///
/// The Dart AOT compiler has issues with very large switch statements,
/// so the map is split into smaller functions (512 entries each).
extension on Translations {
	dynamic _flatMapFunction(String path) {
		return switch (path) {
			'account.title' => '账号',
			'account.description' => '各平台的登录状态，凭证只存本机。',
			'account.empty' => '暂无支持登录的平台',
			'account.signedInAs' => ({required Object name}) => '已登录：${name}',
			'account.qrLogin' => '扫码登录',
			'account.cookieLogin' => '导入 Cookie',
			'account.signOut' => '退出登录',
			'account.qrDialogTitle' => ({required Object site}) => '${site} 扫码登录',
			'account.qrHint' => ({required Object site}) => '打开${site}的手机客户端，扫描二维码并确认登录。',
			'account.qrExpired' => '二维码已过期',
			'account.qrRetry' => '重新获取',
			'account.qrPollingFailed' => '连接失败，正在重试…',
			'account.cookieDialogTitle' => ({required Object site}) => '${site} 导入 Cookie',
			'account.cookieDialogHint' => '粘贴已登录浏览器的 Cookie（形如 name=value; name2=value2）。',
			'account.cookieFieldHint' => '粘贴 Cookie 内容',
			'account.loginSuccess' => '登录成功',
			'account.loginFailed' => ({required Object message}) => '登录失败：${message}',
			'account.signOutConfirmDesc' => ({required Object site}) => '将清除本机保存的${site}登录凭证。',
			'account.signOutSuccess' => '已退出登录',
			'account.signOutFailed' => '退出登录失败',
			'account.groupDomestic' => '国内平台',
			'account.groupOverseas' => '海外平台',
			'account.statusNone' => '未设置',
			'account.statusUnreadable' => '无法读取，请重新粘贴 Cookie',
			'account.verifying' => '正在核验…',
			'account.statusRejected' => '登录已失效，请重新登录或更换 Cookie',
			'account.statusCheckFailed' => '已保存，暂时无法核验账号',
			'account.statusSaved' => '已保存',
			'account.statusStoredUnused' => '已保存，暂未用于请求',
			'account.statusDouyuUntil' => ({required Object time}) => '预计 ${time} 到期',
			'account.statusDouyuAutoRenew' => '登录有效，到期前自动续期',
			'account.statusDouyuRenewsOnPlay' => '登录态已过期，播放时自动续期',
			'account.statusDouyuRepaste' => '登录态已失效，点按重新粘贴 Cookie',
			'account.douyuCookieCleared' => '已清除：没有保存斗鱼登录',
			'account.douyuCookieGuest' => '游客：Cookie 中没有会话令牌，点按重新粘贴',
			'account.douyuPairOnly' => '已保存续期凭据，还没有登录 Cookie',
			'account.douyuCookieValidNoExpiry' => '登录有效',
			'account.douyuCookieValidAutoRenew' => ({required Object time}) => '登录有效，凭 LTP0 到期前自动续期（预计 ${time}）',
			'account.douyuCookieValidRepaste' => ({required Object time}) => '登录有效（预计 ${time}），但未保存续期凭据',
			'account.douyuCookieRenewable' => ({required Object time}) => '登录已过期，可在播放时自动续期（凭据到期于 ${time}）',
			'account.douyuCookieExpired' => ({required Object time}) => '登录已失效（${time}），请重新粘贴 Cookie',
			'account.douyuRenewalTitle' => '续期凭据',
			'account.douyuLtp0Label' => 'LTP0（长期密钥）',
			'account.douyuLtp0Hint' => '粘贴 passport.douyu.com 请求里的 LTP0',
			'account.douyuDidLabel' => 'dy_did（设备号）',
			'account.douyuDidHint' => '登录所属设备的 dy_did',
			'account.douyuRenewNow' => '立即续期',
			'account.douyuRenewNowDesc' => '立刻验证续期是否可用。',
			'account.douyuCredentialsAbsorbed' => '已抽出续期凭据，保留原有登录',
			'account.douyuCredentialsOnly' => '已保存续期凭据（斗鱼登录 Cookie 仍需单独粘贴）',
			'account.douyuRenewNoCookie' => '请先填写带登录的 Cookie 再续期',
			'account.douyuRenewNoCredentials' => '缺少 LTP0 或 dy_did，无法续期',
			'account.douyuRenewNoSession' => '这段 Cookie 里没有会话令牌，无法续期',
			'account.douyuRenewNoChange' => '续期未返回新会话，登录保持不变',
			'account.douyuRenewOk' => ({required Object time}) => '已续期，预计 ${time} 到期',
			'account.douyuRenewFailed' => '续期失败，请稍后再试',
			'account.statusTwitchChat' => ({required Object login}) => '聊天身份：${login}',
			'account.statusTwitchNoChat' => '已保存，但 Cookie 里没有聊天身份',
			'account.statusHuyaUid' => ({required Object uid}) => '账号 ID：${uid}',
			'account.statusHuyaNoUid' => '已保存，但 Cookie 里没有账号 ID',
			'account.bilibiliLoginExpired' => 'B 站登录已失效，已自动退出登录',
			'account.savedAccounts' => '已记住的账号',
			'account.savedAccountsNote' => ({required Object count}) => '最多记住 ${count} 个，只加密存在本机，删除即清除。',
			'account.accountUid' => ({required Object uid}) => 'UID ${uid}',
			'account.accountCurrent' => '当前账号',
			'account.addAccount' => '添加账号',
			'account.addAccountHint' => '扫码登录另一个账号，现在的账号会留在这里',
			'account.addAccountFull' => ({required Object count}) => '已记住 ${count} 个，再添加会删掉最久没用的那个',
			'account.addFullConfirmDesc' => ({required Object count}) => '已记住 ${count} 个账号，再登录会删掉最久没用的。继续？',
			'account.switchAccount' => '切换',
			'account.switchTitle' => '切换账号',
			'account.switchConfirmDesc' => ({required Object name}) => '切换到“${name}”？在看的直播间会重连弹幕。',
			'account.switchedSuccess' => ({required Object name}) => '已切换到“${name}”',
			'account.forgetAccount' => '删除这个账号',
			'account.forgetTitle' => '删除账号',
			'account.forgetConfirmDesc' => ({required Object name}) => '删除本机“${name}”的登录信息？之后需要重新登录。',
			'account.forgottenSuccess' => ({required Object name}) => '已删除“${name}”',
			'account.accountsSaveFailed' => '保存失败：本机加密存储出错',
			'account.qrCannotScan' => '扫不了？',
			'account.webLogin' => '网页登录（短信、密码）',
			'account.pasteCookieEntry' => '填写 Cookie',
			'account.webLoginTitle' => '哔哩哔哩 网页登录',
			'account.webLoginSignInOnPage' => '在页面里登录（短信或密码）',
			'account.webLoginReading' => '已回到主站，正在读取登录状态…',
			'account.webLoginFailed' => '网页登录未成功',
			'account.webLoginUnavailable' => '这台设备没有可用的内置浏览器',
			'account.webLoginUnavailableDesc' => '请改用扫码登录，或粘贴浏览器 Cookie。',
			'account.noLoginMethod' => ({required Object site}) => '${site} 暂未接入登录方式',
			'account.cookiePageTitle' => ({required Object site}) => '${site} Cookie',
			'account.cookieSection' => 'Cookie',
			'account.cookieHowToTitle' => '如何获取 Cookie',
			'account.openSiteWebsite' => ({required Object site}) => '打开 ${site} 官网',
			'account.browserNotOpened' => '没有打开系统浏览器',
			'account.paste' => '粘贴',
			'account.clearInput' => '清空',
			'account.recheck' => '重新核验',
			'account.cookieInvalid' => '粘贴的内容不像 Cookie，需要 name=value 的形式',
			'account.cookieRejected' => '这段 Cookie 没有登录或已失效，未保存',
			'account.cookieSavedLocal' => 'Cookie 已保存在本机',
			'account.cookieSavedAs' => ({required Object name}) => '已保存，登录为 ${name}',
			'account.clipboardEmpty' => '剪贴板是空的',
			'account.discardTitle' => '舍弃 Cookie 修改？',
			'account.discardDesc' => '这些修改还没有保存，离开后会丢失。',
			'account.discard' => '舍弃',
			'account.keepEditing' => '继续编辑',
			'account.cookiePrivacy' => 'Cookie 只加密存在本机，不上传；公用设备请离开前退出。',
			'account.cookieSaveShortcut' => '保存：Ctrl + S（macOS 为 ⌘ + S）',
			'areas.allAreas' => '全部分区',
			'areas.noAreas' => '该平台没有分区',
			'areas.viewPlatform' => '平台分区',
			'areas.viewFollowed' => '关注分区',
			'areas.followedEmpty' => '还没有关注的分区',
			'areas.followedEmptyHint' => '在分区卡片上右键或长按，选择关注即可',
			'areas.noPlatforms' => '没有可浏览的平台',
			'areas.unfollow' => '取消关注',
			'areas.unfollowedDone' => '已取消关注分区',
			'areas.categoryAll' => '全部分类',
			'areas.categoriesFilter' => '分区分类',
			'areas.iconTop' => '图标在上',
			'areas.iconLeft' => '图标在左',
			'areas.open' => '进入分区',
			'areas.follow' => '关注分区',
			'areas.searchHint' => '搜索分区',
			'areas.search' => '搜索',
			'areas.searchAt' => ({required Object platform, required Object query}) => '在 ${platform} 中搜索分区“${query}”',
			'areas.searchEmpty' => '没有匹配的分区',
			'areas.roomsEmptyTitle' => '这个分区暂时没有直播间',
			'areas.roomsEmptyDescription' => '换个分区，或稍后再来看看。',
			'areas.backToBrowse' => '返回浏览',
			'areas.areaCount' => ({required int count}) => '${count} 个分区',
			'areas.hiddenUnplayable' => ({required int count}) => '已隐藏 ${count} 个不能播放的直播（付费、加密、仅限 App 等）',
			'areas.openFailedDesc' => '分区信息没有送达，返回后重新进入试试。',
			'areas.retiredAreaTitle' => '平台已停止服务',
			'areas.retiredAreaDesc' => '该分区所属平台已停止服务，关注的分区无法再打开。可以从下方取消关注。',
			'areas.areaNoCapability' => '该平台暂不支持分区浏览',
			'areas.followFailed' => '关注操作失败',
			'backup.title' => '备份与恢复',
			'backup.localSection' => '本地备份',
			'backup.folderSection' => '备份位置',
			'backup.summaryTitle' => '当前数据',
			'backup.summaryEmpty' => '还没有可备份的数据',
			'backup.exportEmpty' => '没有可备份的数据',
			'backup.importTitle' => '导入备份',
			'backup.importDone' => '恢复完成；窗口尺寸等少数项重启生效',
			'backup.importBadData' => '这不是有效的备份内容',
			'backup.importFailed' => '导入失败',
			'backup.summary' => ({required Object follows, required Object history, required Object areas, required Object recordings, required Object settings}) => '关注 ${follows} · 历史 ${history} · 分区 ${areas} · 录制 ${recordings} · 设置 ${settings} 项',
			'backup.webdavAccounts' => 'WebDAV 账号',
			'backup.webdavAddAccount' => '添加账号',
			'backup.webdavEditAccount' => '编辑账号',
			'backup.webdavAccountName' => '账号名称',
			'backup.webdavAccountNameHint' => '留空则使用服务器主机名',
			'backup.webdavNoAccounts' => '还没有 WebDAV 账号',
			'backup.webdavNoAccountsDesc' => '添加服务器后即可上传备份或恢复。',
			'backup.webdavAccountDeleteTitle' => ({required Object name}) => '删除“${name}”账号？',
			'backup.webdavAccountDeleteDesc' => '只删本机的地址与密码，服务器文件不动。',
			'backup.webdavAccountDeleted' => '账号已删除',
			'backup.webdavRefresh' => '刷新',
			'backup.webdavRoot' => '根目录',
			'backup.webdavNewFolder' => '新建文件夹',
			'backup.webdavNewFolderName' => '文件夹名称',
			'backup.webdavFolderCreated' => '文件夹已创建',
			'backup.webdavEnterFolder' => '打开文件夹',
			'backup.webdavDeleteFolderDesc' => '删除服务器上的这个文件夹及其中的全部内容。',
			'backup.webdavConfigDescription' => '填地址与账号；密码只存本机安全存储。',
			'backup.webdavUrl' => '服务器地址',
			'backup.webdavUrlHint' => 'https://dav.jianguoyun.com/dav/',
			'backup.webdavUser' => '用户名',
			'backup.webdavUserHint' => '账号，可留空',
			'backup.webdavPassword' => '密码',
			'backup.webdavPasswordHint' => '留空则保持不变',
			'backup.webdavPasswordKeep' => '已保存在安全存储',
			'backup.webdavUrlMissing' => '请先填写服务器地址',
			'backup.webdavSaved' => 'WebDAV 配置已保存',
			'backup.webdavTest' => '测试连接',
			'backup.webdavTestOk' => '连接成功',
			'backup.webdavUpload' => '上传备份',
			'backup.webdavUploadDone' => ({required Object file}) => '已上传 ${file}',
			'backup.webdavAuthFailed' => '认证失败，请检查用户名或密码',
			'backup.webdavNotFound' => '服务器上还没有备份文件',
			'backup.webdavNetworkFailed' => '网络错误，请检查地址或代理',
			'backup.webdavServerFailed' => ({required Object status}) => '服务器返回错误（${status}）',
			'backup.webdavFailed' => '操作失败',
			'backup.busy' => '另一项操作正在进行',
			'backup.folderPickTitle' => '选择备份文件夹',
			'backup.folderTitle' => '备份文件夹',
			'backup.folderDefault' => '默认文件夹',
			'backup.folderLoading' => '正在获取…',
			'backup.folderReset' => '恢复默认文件夹',
			'backup.folderOpen' => '打开备份文件夹',
			'backup.folderUnwritable' => '备份文件夹不可写，请换一个',
			'backup.folderSaveFailed' => '保存备份文件夹失败',
			'backup.openFolderFailed' => '无法打开备份文件夹',
			'backup.createTitle' => '创建备份',
			'backup.createDescription' => '选择写入备份的内容：关注、历史、分区、录制与设置。',
			'backup.createFollowsTitle' => '创建关注备份',
			'backup.createFollowsDescription' => '只备份关注的房间与分区。',
			'backup.createDone' => ({required String name}) => '已创建 ${name}',
			'backup.createFailed' => '创建备份失败',
			'backup.filesSection' => '备份文件',
			'backup.filesCount' => ({required int count}) => '${count} 个备份文件',
			'backup.filesEmpty' => '文件夹里还没有备份文件',
			'backup.filesFailed' => '读取备份文件夹失败',
			'backup.filesFailedHint' => '检查文件夹是否存在且可读，点击重试。',
			'backup.fileMeta' => ({required String time, required String size, required String kind}) => '${time} · ${size} · ${kind}',
			'backup.kindFull' => '完整备份',
			'backup.kindFollows' => '仅关注',
			'backup.fileDelete' => '删除备份文件',
			'backup.restoreConfirmTitle' => '恢复这个备份？',
			'backup.restoreFailed' => '恢复失败',
			'backup.restoreEmptyDocument' => '这个备份里没有数据',
			'backup.restoreRecordingsBusy' => '正在录制或处理结果，先结束再恢复',
			'backup.restoreBusy' => '已有一个恢复正在进行，请等它完成后再试',
			'backup.deleteConfirmTitle' => '删除这个备份文件？',
			'backup.deleteConfirmDesc' => ({required String name}) => '${name} 将被永久删除。',
			'backup.deleteDone' => '备份文件已删除',
			'backup.deleteFileFailed' => '删除备份文件失败',
			'backup.webdavUp' => '上一级',
			'backup.webdavEmpty' => '这个目录没有文件',
			'backup.webdavLoadFailed' => '无法读取服务器目录',
			'backup.webdavRestore' => '恢复',
			'backup.webdavRestored' => '已恢复服务器备份',
			'backup.webdavDeleteTitle' => ({required String name}) => '删除服务器文件“${name}”？',
			'backup.webdavDeleteDesc' => '只删除服务器上的这个文件，本机数据不受影响。',
			'backup.webdavDeleted' => '已删除服务器文件',
			'backup.webdavUploadInvalid' => '文件名不能为空',
			'backup.webdavSwitchAccount' => '切换账号',
			'backup.webdavManageAccounts' => '管理账号',
			'backup.webdavUploadFile' => '上传文件',
			'backup.webdavUploadFilesDone' => ({required int count}) => '已上传 ${count} 个文件',
			'backup.webdavUploadFollows' => '上传关注备份',
			'backup.webdavDownloadToLocal' => '下载到本机',
			'backup.webdavSavedToDevice' => ({required String file}) => '已保存 ${file}',
			'backup.webdavRename' => '重命名',
			'backup.webdavRenameTitle' => ({required String name}) => '重命名“${name}”',
			'backup.webdavRenamed' => '已重命名',
			'backup.webdavMove' => '移动到…',
			'backup.webdavMoveTitle' => ({required String name}) => '移动“${name}”',
			'backup.webdavMoveHere' => '移到此处',
			'backup.webdavMoved' => '已移动',
			'backup.webdavMoveIntoItself' => '不能把文件夹移动到自己里面',
			'backup.webdavQuota' => ({required String used, required String total}) => '已用 ${used} · 共 ${total}',
			'backup.webdavAutoMenu' => '定时自动备份…',
			'backup.webdavAutoScheduleSection' => '计划',
			'backup.webdavAutoContentSection' => '内容',
			'backup.webdavAutoStatusSection' => '状态',
			'backup.webdavAutoEnabled' => '应用运行时自动备份',
			'backup.webdavAutoEnabledDesc' => '仅前台运行时检查并上传。',
			'backup.webdavAutoAccount' => '上传到账号',
			'backup.webdavAutoAccountDesc' => '始终使用 WebDAV 网盘页当前选中的账号。',
			'backup.webdavAutoAccountNone' => '还没有 WebDAV 账号，先添加一个。',
			'backup.webdavAutoInterval' => '备份间隔',
			'backup.webdavAutoIntervalHours' => ({required int hours}) => '每 ${hours} 小时',
			'backup.webdavAutoIntervalDays' => ({required int days}) => '每 ${days} 天',
			'backup.webdavAutoFolder' => '远程文件夹',
			'backup.webdavAutoFolderDesc' => '账号根目录下的相对路径，如 backup/pure_live。',
			'backup.webdavAutoFolderInvalid' => '相对路径不能为空，也不能含 . 或 ..',
			'backup.webdavAutoKeep' => '保留份数',
			'backup.webdavAutoKeepValue' => ({required int count}) => '保留最近 ${count} 份',
			'backup.webdavAutoKeepDesc' => '只清理含 auto 的自动备份，手动上传永不删除。',
			'backup.webdavAutoScope' => '备份内容',
			'backup.webdavAutoScopeAll' => '全部数据',
			'backup.webdavAutoScopeFollows' => '仅关注',
			'backup.webdavAutoSecrets' => '包含账号凭据',
			'backup.webdavAutoSecretsDesc' => 'Cookie 与 WebDAV 密码会明文写进上传的文件。',
			'backup.webdavAutoSecretsGated' => '先在备份首页打开「备份与同步时包含账号凭据」。',
			'backup.webdavAutoSecretsFollows' => '仅关注备份不包含账号凭据。',
			'backup.webdavAutoLastSuccess' => '上次成功',
			'backup.webdavAutoNever' => '还没有成功备份过',
			'backup.webdavAutoNextDue' => '下次检查',
			'backup.webdavAutoDueNow' => '下次前台检查时上传',
			'backup.webdavAutoOff' => '已关闭',
			'backup.webdavAutoFailures' => ({required int count, required String time}) => '连续失败 ${count} 次，${time} 后重试',
			'backup.webdavAutoRunNow' => '立即备份',
			'backup.webdavAutoRunNowDesc' => '不等间隔，马上上传一份到远程文件夹。',
			'backup.webdavAutoRunning' => '正在上传…',
			'backup.webdavAutoUploaded' => ({required String file}) => '已自动备份到 WebDAV：${file}',
			'backup.webdavAutoFailed' => ({required String reason}) => 'WebDAV 自动备份失败：${reason}',
			'backup.webdavAutoNothing' => '没有可备份的数据，这次没有上传',
			'backup.sectionFollows' => '关注房间',
			'backup.sectionFollowsDesc' => '关注的主播与房间、标签。',
			'backup.sectionAreaFollows' => '关注分区',
			'backup.sectionAreaFollowsDesc' => '关注的直播分区。',
			'backup.sectionHistory' => '观看历史',
			'backup.sectionHistoryDesc' => '看过的房间与时间。',
			'backup.sectionRecordings' => '录制任务',
			'backup.sectionRecordingsDesc' => '录制任务的设置；进行中的任务恢复后变为等待。',
			'backup.sectionSettings' => '设置',
			'backup.sectionSettingsDesc' => '外观、播放、弹幕、导航等偏好。',
			'backup.sectionIptv' => 'IPTV 设置',
			'backup.sectionIptvDesc' => '播放列表、分组、节目单源与频道映射。',
			'backup.sectionMultiview' => '多画面布局',
			'backup.sectionMultiviewDesc' => '多画面的布局与各格子里的房间。',
			'backup.sectionSecrets' => '账号凭据',
			'backup.sectionSecretsDesc' => '平台 Cookie、WebDAV 密码等，明文写入。',
			'backup.sectionCount' => ({required String name, required int count}) => '${name} ${count}',
			'backup.pickAll' => '全选',
			'backup.pickNone' => '清空',
			'backup.pickCount' => ({required int count}) => '${count} 项',
			'backup.pickCreateTitle' => '选择要备份的内容',
			'backup.pickUploadTitle' => '选择要上传的内容',
			'backup.pickRestoreTitle' => ({required String name}) => '从 ${name} 恢复哪些内容',
			'backup.pickRestoreNote' => '勾选项先清空本机再写入；未勾选不动。',
			'backup.secretsSection' => '敏感数据',
			'backup.secretsSwitchTitle' => '备份与同步时包含账号凭据',
			'backup.secretsSwitchDescription' => '关闭时备份、上传与同步都不带 Cookie 与密码。',
			'backup.methodsSection' => '备份方式',
			'backup.moreSection' => '帮助与管理',
			'backup.preview.changes' => '恢复后会这样变化',
			'backup.preview.followsOnlyFile' => '这是只含关注的备份：只会恢复关注房间与关注分区。',
			'backup.preview.figures' => ({required int current, required int incoming}) => '${current} → ${incoming}',
			'backup.preview.added' => ({required int count}) => '新增 ${count}',
			'backup.preview.removed' => ({required int count}) => '移除 ${count}',
			'backup.preview.same' => '无变化',
			'backup.preview.items' => ({required int count}) => '${count} 项',
			'backup.preview.settingsChanged' => ({required int count}) => '其中 ${count} 项与当前不同',
			'backup.preview.settingsUnknown' => ({required int count}) => '另有 ${count} 项为较新版本写入，本次恢复原样保留',
			'backup.preview.settingsSame' => '都与当前相同',
			'backup.preview.accounts' => '只写入文件里的这些凭据，本机其他凭据不变',
			'backup.preview.kept' => ({required String sections}) => '保持不变：${sections}',
			'backup.preview.separator' => '、',
			'backup.preview.skipped' => ({required int count}) => '${count} 项内容无法读取，将跳过',
			'backup.preview.nothing' => '不会新增或移除任何条目，设置也都与当前相同',
			'backup.preview.warning' => '恢复会替换上面列出的内容，无法撤销；需要时先创建一份备份。',
			'backup.preview.confirm' => '恢复',
			'backup.webdavHelp.introSection' => '开始前说明',
			'backup.webdavHelp.introBody' => '坚果云支持通过 WebDAV 备份和管理文件。本页以坚果云个人账号为示例。\n免费版当前每月上传流量 1 GB、下载流量 3 GB，空间随上传的数据增长。套餐规则可能调整，依赖额度前请查看官方页面。',
			'backup.webdavHelp.paramsSection' => '连接参数',
			'backup.webdavHelp.serverTitle' => 'WebDAV 服务器地址',
			'backup.webdavHelp.copyServer' => '复制服务器地址',
			'backup.webdavHelp.serverCopied' => '服务器地址已复制',
			'backup.webdavHelp.usernameTitle' => '用户名',
			'backup.webdavHelp.usernameHint' => '坚果云账号邮箱',
			'backup.webdavHelp.appPasswordTitle' => 'WebDAV 应用密码',
			'backup.webdavHelp.appPasswordHint' => '使用独立的应用密码，不是账号登录密码',
			'backup.webdavHelp.registerSection' => '注册坚果云账号',
			'backup.webdavHelp.registerSteps' => '1. 在浏览器打开 https://www.jianguoyun.com。\n2. 选择注册并使用邮箱创建账号。\n3. 按页面提示完成账号验证。',
			'backup.webdavHelp.registerForm' => '在注册页面完成要求的账号信息。',
			'backup.webdavHelp.loginSection' => '在网页端登录',
			'backup.webdavHelp.loginSteps' => '1. 应用密码需要在坚果云网页端管理。\n2. 使用已注册账号和账号密码登录。',
			'backup.webdavHelp.passwordSection' => '生成独立应用密码',
			'backup.webdavHelp.accountSteps' => '1. 打开账号菜单并选择“账户信息”。',
			'backup.webdavHelp.securitySteps' => '2. 打开“安全选项”。',
			'backup.webdavHelp.generateSteps' => '3. 找到“第三方应用管理”。\n4. 添加应用密码，使用 Pure Live 等易识别名称，然后生成密码。',
			'backup.webdavHelp.passwordOnce' => '5. 立即复制并妥善保存生成的密码；密码丢失或被撤销后重新创建。',
			'backup.webdavHelp.genericSection' => '在 Pure Live 中填写配置',
			'backup.webdavHelp.genericBody' => '名称：用于识别此配置的任意名称\n地址：https://dav.jianguoyun.com/dav/ 或已存在的子目录地址\n用户名：坚果云账号邮箱\n密码：独立的应用密码\n\n使用其他 WebDAV 服务时，请填写对应服务商的目录地址和凭据；Pure Live 会分别保存每项配置。',
			'backup.webdavHelp.issuesSection' => '常见问题',
			'backup.webdavHelp.issueCredentialsQ' => '1. 服务器拒绝账号或密码',
			'backup.webdavHelp.issueCredentialsA' => '核对账号邮箱并使用独立应用密码；应用密码被撤销后需要重新生成。',
			'backup.webdavHelp.issueBrowserQ' => '2. 浏览器打开地址时显示异常',
			'backup.webdavHelp.issueBrowserA' => 'WebDAV 地址用于 WebDAV 客户端，普通浏览器可能显示认证提示或错误；请在 Pure Live 内验证。',
			'backup.webdavHelp.issueUploadQ' => '3. 上传或恢复失败',
			'backup.webdavHelp.issueUploadA' => '检查账号额度、目录写入权限、当前网络连接，以及远端文件是否仍然存在。',
			'backup.webdavHelp.issueTimeoutQ' => '4. 连接超时',
			'backup.webdavHelp.issueTimeoutA' => '重新核对完整的 HTTPS 目录地址和当前网络或代理路径，再使用页面内的重试操作。',
			'backup.webdavHelp.issueRevokeQ' => '5. 撤销访问或重置密码',
			'backup.webdavHelp.issueRevokeA' => '在“第三方应用管理”中删除对应条目，生成新应用密码，并更新 Pure Live 配置。',
			'backup.webdavHelp.limitsSection' => '当前服务限制',
			'backup.webdavHelp.limitsBody' => '坚果云官方 WebDAV 帮助目前列出：默认单文件上传上限 500 MB；免费账号每 30 分钟最多 600 次请求，付费账号 1500 次；单次目录响应最多 750 项。服务规则可能调整，请以最新官方帮助为准。',
			'backup.webdavHelp.summarySection' => '快速参考',
			'backup.webdavHelp.summaryBody' => '地址：https://dav.jianguoyun.com/dav/\n用户名：坚果云账号邮箱\n密码：坚果云生成的独立应用密码',
			'backup.webdavHelp.openOfficial' => '打开官方 WebDAV 帮助',
			'backup.webdavHelp.screenshotLabel' => ({required int number}) => '设置截图 ${number}',
			'backup.webdavHelp.imageFailed' => '示例图片加载失败',
			'backup.webdavHelp.closeImage' => '关闭',
			'backup.cloud.title' => '云端备份',
			'backup.cloud.probing' => '正在检测云端连通性…',
			'backup.cloud.probingDesc' => '先确认本机能访问 Firebase，再加载云端组件。',
			'backup.cloud.unreachable' => '无法连接云端',
			'backup.cloud.unreachableDesc' => '本机当前网络访问不到 Firebase（国内网络通常如此）。本地备份、WebDAV 与局域网同步不受影响。',
			'backup.cloud.retry' => '重试',
			'backup.cloud.signInSection' => '邮箱登录',
			'backup.cloud.emailHint' => '邮箱',
			'backup.cloud.passwordHint' => '密码（至少 6 位）',
			'backup.cloud.signIn' => '登录',
			'backup.cloud.signUp' => '注册',
			'backup.cloud.forgot' => '忘记密码',
			'backup.cloud.resetSent' => '重置密码邮件已发送',
			'backup.cloud.gitHubSection' => '第三方登录',
			'backup.cloud.gitHub' => '使用 GitHub 登录',
			'backup.cloud.gitHubMobileHint' => '在系统浏览器里授权后自动返回。',
			'backup.cloud.gitHubDesktopHint' => '打开浏览器完成授权；回跳链接会自动送回应用，若没有则把页面给出的链接粘贴进来。',
			'backup.cloud.gitHubTvHint' => '电视上不便完成网页授权，请用邮箱登录，或在手机/电脑上登录后再同步。',
			'backup.cloud.gitHubPasteTitle' => '粘贴授权链接',
			'backup.cloud.gitHubPasteBody' => '浏览器授权完成后，页面会给出一条以 purelive:// 开头的链接；如果应用没有自动收到，复制它粘贴到这里。',
			'backup.cloud.accountSection' => '账号',
			'backup.cloud.viaEmail' => '邮箱登录',
			'backup.cloud.viaGitHub' => 'GitHub 登录',
			'backup.cloud.roleLabel' => ({required String role}) => '角色 ${role}',
			'backup.cloud.uploadAllowed' => '可上传',
			'backup.cloud.uploadRefused' => '不可上传',
			'backup.cloud.signOut' => '退出登录',
			'backup.cloud.documentSection' => '云端备份文件',
			'backup.cloud.stored' => '云端已有备份',
			'backup.cloud.storedAt' => ({required String time}) => '更新于 ${time}',
			'backup.cloud.storedVersion' => ({required String version}) => '来自 ${version}',
			'backup.cloud.storedLegacy' => '旧版格式',
			'backup.cloud.nothingStored' => '云端还没有备份',
			'backup.cloud.nothingStoredDesc' => '上传后，其他设备登录同一账号即可下载恢复。',
			'backup.cloud.upload' => '上传备份',
			'backup.cloud.uploadDesc' => '选择要上传的内容，覆盖云端已有的备份文件。',
			'backup.cloud.uploadNote' => '云端只保留一份；这次上传会替换之前的。',
			'backup.cloud.uploadDone' => '已上传到云端',
			'backup.cloud.download' => '下载并恢复',
			'backup.cloud.downloadDesc' => '读取云端备份，选择要恢复的内容后覆盖本机。',
			'backup.cloud.pickRestoreTitle' => '从云端恢复哪些内容',
			'backup.cloud.legacyNote' => ({required String skipped}) => '这是旧版应用写的备份：关注、分区、历史与 Cookie 可以恢复；以下旧版内容本版本无法迁移：${skipped}。',
			'backup.cloud.delete' => '删除云端备份',
			'backup.cloud.deleteDesc' => '只删除云端的备份文件，账号与本机数据不受影响。',
			'backup.cloud.deleteTitle' => '删除云端备份？',
			'backup.cloud.deleteDone' => '云端备份已删除',
			'backup.cloud.adminSection' => '管理',
			'backup.cloud.adminTitle' => '账号管理',
			'backup.cloud.adminSignedOut' => '先在云端备份页登录。',
			'backup.cloud.adminNoPower' => '当前账号没有管理权限',
			'backup.cloud.adminNoPowerDesc' => '只有管理员或管理者能查看与管理其他账号。',
			'backup.cloud.adminSearchHint' => '按邮箱开头搜索',
			'backup.cloud.adminEmpty' => '没有匹配的账号',
			'backup.cloud.adminAllowUpload' => '允许上传',
			'backup.cloud.adminRefuseUpload' => '禁止上传',
			'backup.cloud.adminPromote' => '设为管理者',
			'backup.cloud.adminDemote' => '撤销管理者',
			'backup.cloud.adminDelete' => '删除账号数据',
			'backup.cloud.adminDeleteTitle' => ({required String email}) => '删除 ${email} 的云端数据？',
			'backup.cloud.adminDeleteDesc' => '删除该账号的备份文件与权限记录；登录账号本身需在 Firebase 控制台删除。',
			'backup.cloud.adminDeleted' => '已删除',
			'backup.cloud.statTotal' => '全部账号',
			'backup.cloud.statAdmins' => '管理员',
			'backup.cloud.statManagers' => '管理者',
			'backup.cloud.statUsers' => '普通用户',
			'backup.cloud.statUploaders' => '可上传',
			'backup.cloud.colEmail' => '邮箱',
			'backup.cloud.colRole' => '角色',
			'backup.cloud.colUpload' => '上传',
			'backup.cloud.colActions' => '操作',
			'backup.cloud.adminPageLabel' => '账号分页',
			'backup.cloud.roleAdmin' => '管理员',
			'backup.cloud.roleManager' => '管理者',
			'backup.cloud.roleUser' => '普通用户',
			'backup.cloud.errInvalidEmail' => '请输入有效的邮箱地址',
			'backup.cloud.errWrongCredentials' => '邮箱或密码不正确',
			'backup.cloud.errEmailInUse' => '该邮箱已注册，请直接登录',
			'backup.cloud.errWeakPassword' => '密码至少 6 位',
			'backup.cloud.errTooMany' => '尝试过于频繁，稍后再试',
			'backup.cloud.errNetwork' => '网络错误，请检查连接或代理',
			'backup.cloud.errDisabled' => '该账号已被停用',
			'backup.cloud.errPermission' => '没有权限执行此操作',
			'backup.cloud.errUploadRefused' => '该账号未被允许上传，请联系管理员',
			'backup.cloud.errNothingStored' => '云端还没有备份',
			'backup.cloud.errNotBackup' => '云端数据不是有效的备份',
			'backup.cloud.errCallbackInvalid' => '链接里没有有效的授权信息',
			'backup.cloud.errSignedOut' => '请先登录',
			'backup.cloud.errCancelled' => '已取消',
			'backup.cloud.errUnknown' => ({required String code}) => '操作失败（${code}）',
			'backup.webdavNoFolders' => '这里没有子文件夹',
			'bilimusic.title' => 'B站音乐',
			'bilimusic.description' => '发现与搜索 Bilibili 音乐视频并按音频优先播放，支持推荐榜单、B 站收藏夹同步、分 P 展开、字幕与 LRCLIB 歌词、音效与离线下载。',
			'bilimusic.navSearch' => '发现',
			'bilimusic.navSonglists' => '歌单',
			'bilimusic.navRecent' => '最近播放',
			'bilimusic.navDownloads' => '下载',
			'bilimusic.navLocal' => '本地音乐',
			'bilimusic.searchHint' => '搜索 B 站音乐、歌手、合集或 BV 号',
			'bilimusic.searchHistory' => '搜索历史',
			'bilimusic.searchHistoryClear' => '清空',
			'bilimusic.searchHistoryRemove' => ({required Object word}) => '删除「${word}」',
			'bilimusic.searchFilterTitle' => '搜索筛选',
			'bilimusic.searchEmpty' => '输入关键词开始搜歌',
			'bilimusic.searchEmptyDescription' => '支持搜索 Bilibili 视频、音频合集与多 P 分集，自动按音频流播放。',
			'bilimusic.searchFailed' => '搜索失败',
			'bilimusic.loadFailed' => '加载失败',
			'bilimusic.loadMore' => '加载更多',
			'bilimusic.collect' => '收藏到我喜欢的',
			'bilimusic.favorited' => '已取消收藏',
			'bilimusic.collected' => '已加入我喜欢的',
			'bilimusic.addedParts' => ({required int count}) => '已将 ${count} 个分 P 加入我喜欢的',
			'bilimusic.addToPlaylist' => '添加到歌单',
			'bilimusic.playlistsEmptyTitle' => '还没有可放入的歌单',
			'bilimusic.addedTo' => ({required int count}) => '已添加 ${count} 首到歌单',
			'bilimusic.alreadyInList' => '歌曲已在该歌单中',
			'bilimusic.favorite' => '我喜欢的',
			'bilimusic.playlistName' => '歌单名称',
			'bilimusic.createPlaylist' => '新建歌单',
			'bilimusic.playlistCreated' => '歌单已创建',
			'bilimusic.playlistExists' => '同名歌单已存在',
			'bilimusic.renamePlaylist' => '重命名歌单',
			'bilimusic.deletePlaylist' => '删除歌单',
			'bilimusic.deletePlaylistDesc' => '删除后无法恢复，歌曲本身不会受影响。',
			'bilimusic.songCount' => ({required int count}) => '共 ${count} 首',
			'bilimusic.playAll' => '播放全部',
			'bilimusic.playlistGone' => '歌单不存在或已被删除',
			'bilimusic.playlistEmpty' => '这个歌单还没有歌曲',
			'bilimusic.playlistEmptyDescription' => '在发现或搜索页点击收藏或添加到歌单即可加入。',
			'bilimusic.moveUp' => '上移',
			'bilimusic.moveDown' => '下移',
			'bilimusic.removeSong' => '移出歌单',
			'bilimusic.recentClear' => '清空记录',
			'bilimusic.recentClearTitle' => '清空最近播放？',
			'bilimusic.recentClearDesc' => '清空后将不再保留播放进度记录。',
			'bilimusic.recentEmpty' => '还没有播放记录',
			'bilimusic.recentEmptyDescription' => '播放过的歌曲会按时间记录在这里，点击即可从上次进度继续。',
			'bilimusic.resumeFrom' => ({required Object time}) => '上次听到 ${time}',
			'bilimusic.songsCount' => ({required int count}) => '${count} 首',
			'bilimusic.navCharts' => '榜单',
			'bilimusic.navRadio' => '电台',
			'bilimusic.chartsHeading' => '热歌排行',
			'bilimusic.chartsHint' => 'B 站音乐区最热曲目 · 每日更新',
			'bilimusic.chartsEmpty' => '榜单暂时是空的，可刷新重取',
			'bilimusic.parts' => ({required int count}) => '${count} P',
			'bilimusic.nothingPlaying' => '当前没有正在播放的歌曲',
			'bilimusic.queue' => '播放队列',
			_ => null,
		} ?? switch (path) {
			'bilimusic.lyricsEmpty' => '该字幕轨道暂无内容',
			'bilimusic.lyricsNone' => '暂无可用歌词（可在设置中登录 B 站获取更多字幕或开启 LRCLIB 匹配）',
			'bilimusic.lyricsNoSubtitle' => '该视频没有可用字幕；可在设置里开启 LRCLIB 匹配',
			'bilimusic.lyricsNoMatch' => '该视频没有可用字幕，LRCLIB 也未匹配到这首歌的歌词',
			'bilimusic.errorTitle' => '播放失败',
			'bilimusic.opening' => '正在加载音频流…',
			'bilimusic.previous' => '上一首',
			'bilimusic.next' => '下一首',
			'bilimusic.modeSequential' => '顺序播放',
			'bilimusic.modeRepeatAll' => '列表循环',
			'bilimusic.modeRepeatOne' => '单曲循环',
			'bilimusic.modeShuffle' => '随机播放',
			'bilimusic.settingsPlaybackSection' => '播放与音频',
			'bilimusic.settingsDefaultPlayMode' => '播放模式',
			'bilimusic.settingsDefaultPlayModeDesc' => '控制队列播放完当前曲目后的切歌方式，与播放栏保持同步。',
			'bilimusic.settingsPreferDashAudio' => '优先 DASH 音频流',
			'bilimusic.settingsPreferDashAudioDesc' => '优先请求独立音频轨以节省流量；关闭时回退到合流地址。',
			'bilimusic.settingsAudioQuality' => '在线播放音质',
			'bilimusic.settingsAudioQualityDesc' => '偏好音质阶梯；若当前账号无权限或视频未提供该档位将自动降级并如实显示。',
			'bilimusic.settingsOfflineFirst' => '已下载曲目离线优先',
			'bilimusic.settingsOfflineFirstDesc' => '播放时若本地存在已完成的下载文件，直接本地播放不消耗流量。',
			'bilimusic.settingsQueueRestore' => '启动时恢复播放队列',
			'bilimusic.settingsQueueRestoreDesc' => '重新打开应用时静默恢复上次的播放队列与进度位置。',
			'bilimusic.settingsResumePlayback' => '断点续播',
			'bilimusic.settingsResumePlaybackDesc' => '从「最近播放」重新点播时，自动从上次停留的位置继续。',
			'bilimusic.settingsLyricsSection' => '字幕与歌词',
			'bilimusic.settingsAutoLoadLyrics' => '自动加载歌词',
			'bilimusic.settingsAutoLoadLyricsDesc' => '播放时拉取视频关联字幕作为同步歌词显示在播放页与底部迷你栏。',
			'bilimusic.settingsSubtitlePreference' => '字幕轨道优先策略',
			'bilimusic.settingsSubtitlePreferenceDesc' => '同一视频存在多条字幕时优先选用的轨道类型。',
			'bilimusic.settingsLyricFallback' => '无字幕时匹配 LRCLIB 歌词',
			'bilimusic.settingsLyricFallbackDesc' => '当 B 站视频没有字幕时，尝试通过歌曲标题与 UP 主在 LRCLIB 检索同步歌词。',
			'bilimusic.subtitlePrefHumanZh' => '人工中文字幕优先',
			'bilimusic.subtitlePrefAutoZh' => 'AI 自动中文字幕优先',
			'bilimusic.subtitlePrefFirst' => '使用站点默认首个字幕',
			'bilimusic.settingsEffectsSection' => '音效与均衡器',
			'bilimusic.settingsFollowMusicEq' => '跟随 Music 音效配置',
			'bilimusic.settingsFollowMusicEqDesc' => '开启后共用 Music 模块的均衡器与效果链；关闭则使用 B 站音乐独立音效配置。',
			'bilimusic.settingsDownloadSection' => '离线下载',
			'bilimusic.settingsDownloadQuality' => '默认下载音质',
			'bilimusic.settingsDownloadQualityDesc' => '独立于在线播放音质，下载时按此偏好选择音轨（无权限时自动降级）。',
			'bilimusic.settingsDownloadConcurrent' => '同时下载任务数',
			'bilimusic.settingsDownloadConcurrentDesc' => '限制并发下载通道数（1–5），避免触发限流。',
			'bilimusic.settingsDownloadWriteLyric' => '下载时附带歌词文件',
			'bilimusic.settingsDownloadWriteLyricDesc' => '若曲目有可用字幕或歌词，在同目录生成同名 .lrc 文件。',
			'bilimusic.settingsLibrarySection' => '曲库与记录',
			'bilimusic.settingsLibrarySummary' => '本地曲库概览',
			'bilimusic.settingsLibrarySummaryDesc' => ({required int playlists, required int songs, required int recent}) => '共 ${playlists} 个歌单、${songs} 首曲目、${recent} 条最近播放记录。',
			'bilimusic.columnTitle' => '曲目',
			'bilimusic.columnUploader' => 'UP 主',
			'bilimusic.columnDuration' => '时长',
			'bilimusic.discoverHeading' => '听见 B 站好音乐',
			'bilimusic.backToDiscover' => '返回发现',
			'bilimusic.searchResultCount' => ({required String keyword, required int count}) => '「${keyword}」共找到 ${count} 条结果',
			'bilimusic.tagPop' => '华语金曲',
			'bilimusic.tagAcg' => '日系 ACG',
			'bilimusic.tagInstrumental' => '纯音乐',
			'bilimusic.tagCover' => '翻唱合集',
			'bilimusic.tagLofi' => 'Lo-Fi 助眠',
			'bilimusic.tagLive' => '现场 Live',
			'bilimusic.discoverRecommended' => '音乐区推荐',
			'bilimusic.discoverRadio' => '相关音乐电台',
			'bilimusic.discoverRadioFrom' => ({required String title}) => '基于「${title}」为你延伸',
			'bilimusic.discoverRadioEmpty' => '先播一首喜欢的歌，电台会自动推荐相似音乐',
			'bilimusic.discoverRefresh' => '换一批',
			'bilimusic.orderDefault' => '综合排序',
			'bilimusic.orderHot' => '播放最多',
			'bilimusic.orderNew' => '最新发布',
			'bilimusic.orderFav' => '收藏最多',
			'bilimusic.durAll' => '不限时长',
			'bilimusic.durShort' => '10 分钟内',
			'bilimusic.durMid' => '10–30 分钟',
			'bilimusic.durLong' => '30–60 分钟',
			'bilimusic.durExtra' => '60 分钟以上',
			'bilimusic.playNext' => '下一首播放',
			'bilimusic.enqueue' => '加入队列末尾',
			'bilimusic.queuedNext' => '已添加到下一首播放',
			'bilimusic.queuedTail' => '已加入播放队列',
			'bilimusic.download' => '下载音频',
			'bilimusic.downloadAll' => '下载全部',
			'bilimusic.downloadQueued' => '已加入下载队列',
			'bilimusic.downloadQueuedMany' => ({required int count}) => '已将 ${count} 首加入下载队列',
			'bilimusic.downloadQueuedNone' => '所选歌曲已在下载队列',
			'bilimusic.partNoAudioTrack' => '这一分P没有可用的音频轨',
			'bilimusic.audioUrlMissing' => '没有拿到可播放的音频地址',
			'bilimusic.biliPartialFailed' => '部分 B 站内容读取失败，列表可能不全',
			'bilimusic.downloadedBadge' => '离线',
			'bilimusic.noRelated' => '暂无相关推荐',
			'bilimusic.relatedFailed' => '相关推荐加载失败',
			'bilimusic.localPlaylists' => '本地歌单',
			'bilimusic.biliCollections' => '我的 B 站',
			'bilimusic.biliFavCreated' => '创建的收藏夹',
			'bilimusic.biliFavCollected' => '订阅的收藏夹',
			'bilimusic.biliWatchLater' => '稍后再看',
			'bilimusic.biliSpaceCollections' => '投稿合集',
			'bilimusic.biliLoginRequired' => '登录 B 站账号后，可浏览并导入你的收藏夹、稍后再看与合集',
			'bilimusic.biliGoLogin' => '前往登录',
			'bilimusic.biliRemoteEmpty' => '这里还没有内容',
			'bilimusic.importToLocal' => '导入到本地歌单',
			'bilimusic.importedToLocal' => ({required int count, required String name}) => '已导入 ${count} 首到本地歌单「${name}」',
			'bilimusic.saveQueueAsPlaylist' => '存为歌单',
			'bilimusic.queueSaved' => ({required int count, required String name}) => '已保存 ${count} 首到歌单「${name}」',
			'bilimusic.queueSearchHint' => '筛选队列中的曲目…',
			'bilimusic.queueLocate' => '定位当前',
			'bilimusic.queueLocateHidden' => '播放中的歌曲被筛选隐藏了',
			'bilimusic.queueClearPlayed' => '清除已播',
			'bilimusic.queueClearAll' => '清空队列',
			'bilimusic.queueClearConfirmTitle' => '清空播放队列？',
			'bilimusic.queueClearConfirmBody' => '当前播放将停止，队列中的所有曲目将被移除。',
			'bilimusic.queueEmpty' => '播放队列为空',
			'bilimusic.queueFilteredEmpty' => '没有匹配的队列曲目',
			'bilimusic.queueFilteredEmptyDesc' => '换个关键词，或清空筛选框查看全部队列。',
			'bilimusic.queueFilteredOf' => ({required int shown, required int total}) => '显示 ${shown} / ${total} 首',
			'bilimusic.qualityLabel' => '音质',
			'bilimusic.qualityAuto' => '自动最高',
			'bilimusic.qualityDolby' => '杜比全景声',
			'bilimusic.qualityFlac' => 'Hi-Res 无损',
			'bilimusic.quality192' => '高品 192K',
			'bilimusic.quality132' => '标准 132K',
			'bilimusic.quality64' => '省流 64K',
			'bilimusic.qualityDowngraded' => ({required String requested, required String served}) => '偏好 ${requested} · 实际 ${served}',
			'bilimusic.rateLabel' => '倍速',
			'bilimusic.preservesPitch' => '变速不变调',
			'bilimusic.sleepTimer' => '定时关闭',
			'bilimusic.sleepOff' => '关闭定时',
			'bilimusic.sleepAfterCurrent' => '播完本首停止',
			'bilimusic.sleepMinutes' => ({required int minutes}) => '${minutes} 分钟',
			'bilimusic.effectsTitle' => '音效',
			'bilimusic.effectsIndependent' => '独立音效',
			'bilimusic.effectsFollowingMusic' => '跟随 Music 音效',
			'bilimusic.openEqCenter' => '打开音效中心',
			'bilimusic.lyricSourceBili' => 'B站字幕',
			'bilimusic.lyricSourceLrclib' => 'LRCLIB',
			'bilimusic.downloadsTitle' => 'B站音乐下载',
			'bilimusic.downloadsEmpty' => '还没有下载任务',
			'bilimusic.downloadsEmptyDesc' => '在发现、搜索或歌单中点击下载，即可将音频保存到本地离线收听。',
			'bilimusic.downloadsSearchHint' => '搜索已下载或排队曲目…',
			'bilimusic.stageLyrics' => '歌词',
			'bilimusic.stageRelated' => '相关推荐',
			'bilimusic.playlistGoneDesc' => '它可能已被删除或设为私密，稍后再来看看。',
			'bilimusic.likeLocal' => '喜欢',
			'bilimusic.unlikeLocal' => '取消喜欢',
			'bilimusic.likeLocalAdded' => '已加入本机「我喜欢的」',
			'bilimusic.likeLocalRemoved' => '已移出本机「我喜欢的」',
			'bilimusic.biliFavFolderAction' => '收藏到 B站收藏夹',
			'bilimusic.localLibrarySection' => '本机喜欢与歌单',
			'bilimusic.biliPlatformActions' => 'B站互动',
			'bilimusic.loginGuideTitle' => '登录 Bilibili 账号',
			'bilimusic.loginGuideDesc' => '登录后可点赞、投币、收藏到 B站收藏夹、关注 UP 主并发表评论。支持手机扫码登录。',
			'bilimusic.loginWithQr' => '扫码登录',
			'bilimusic.loginWithWeb' => '网页登录',
			'bilimusic.loginToFollow' => '登录后关注',
			'bilimusic.loginToComment' => '登录后参与讨论',
			'bilimusic.loginToInteract' => '登录后互动',
			'bilimusic.workDetail' => '作品详情',
			'bilimusic.playThisPart' => '播放本集',
			'bilimusic.playThisPartHint' => '加入当前队列播放本集',
			'bilimusic.playAllParts' => '全部连播',
			'bilimusic.playAllPartsHint' => '替换当前队列，连播全部分 P',
			'bilimusic.openStagePlayer' => '沉浸播放页',
			'bilimusic.openFullVideoPage' => '查看视频完整播放页',
			'bilimusic.uploaderHome' => 'UP 主主页',
			'bilimusic.introAndChapters' => '简介与章节',
			'bilimusic.introLabel' => '简介',
			'bilimusic.chapters' => '章节',
			'bilimusic.copyLink' => '复制链接',
			'bilimusic.shareLinkCopied' => '分享链接已复制',
			'bilimusic.shareNow' => '系统分享',
			'bilimusic.downloadPart' => '下载本集',
			'bilimusic.downloadFailedDetail' => '未能读取作品分 P 信息，操作已取消',
			'bilimusic.relatedShort' => '相关',
			'bilimusic.playFromHere' => '从这里播放',
			'bilimusic.nowPlayingPart' => ({required int index, required int total}) => '第 ${index} / ${total} 首',
			'bilimusic.playAudioPreviewHint' => '点击播放本集音频（不跳转播放页）',
			'bilimusic.inlinePreviewPlaying' => '正在播放本集音频',
			'bilimusic.searchPageSummary' => ({required int page, required int pages, required int total}) => '第 ${page}/${pages} 页 · 共 ${total} 条',
			'bilimusic.searchPartitionMusic' => '仅音乐分区',
			'bilimusic.searchPartitionAll' => '全部分区',
			'bilimusic.orderDm' => '弹幕最多',
			'bilimusic.continueListening' => '继续聆听',
			'bilimusic.subtitleAndLyric' => '字幕与歌词',
			'bilimusic.subtitleOffPure' => '纯歌词（不用 B站字幕）',
			'bilimusic.subtitleOffNone' => '关闭歌词显示',
			'bilimusic.lyricSourceCurrent' => '当前歌词源',
			'bilimusic.lyricRematch' => '重新匹配歌词',
			'bilimusic.lyricLoading' => '正在获取字幕 / 匹配歌词…',
			'bilimusic.lyricLoginUnlock' => '登录 B站解锁更多字幕',
			'bilimusic.lyricPickTrack' => '选择字幕轨',
			'bilimusic.lyricManualTitle' => '手动匹配歌词',
			'bilimusic.lyricTitleLabel' => '歌名',
			'bilimusic.lyricArtistLabel' => '歌手',
			'bilimusic.lyricMatchNotFound' => '没有找到匹配的歌词，换个歌名或歌手试试',
			'bilimusic.lyricOffsetValue' => ({required int ms}) => '偏移 ${ms} ms',
			'bilimusic.rewindSeconds' => ({required int seconds}) => '快退 ${seconds} 秒',
			'bilimusic.forwardSeconds' => ({required int seconds}) => '快进 ${seconds} 秒',
			'bilimusic.qualitySwitching' => '正在切换音质…',
			'bilimusic.qualityAvailableHint' => '可选档位来自当前分 P 实际返回的音轨',
			'bilimusic.localEngineBadge' => '本地音乐',
			'bilimusic.organizeMode' => '整理顺序',
			'bilimusic.importLoadedToLocal' => ({required int count}) => '导入已加载 ${count} 首到歌单',
			'bilimusic.downloadLoadedCount' => ({required int count}) => '下载已加载 ${count} 首',
			'bilimusic.loadAllRemaining' => '拉取全部剩余分页',
			'bilimusic.loadingAllPages' => ({required int count}) => '正在拉取剩余分页（已加载 ${count} 首）…',
			'bilimusic.localFoldersTab' => '文件夹',
			'bilimusic.localRemoveFolder' => '移除文件夹',
			'bilimusic.localSearchHint' => '搜索本地歌曲…',
			'bilimusic.localOpenFolder' => '打开所在文件夹',
			'bilimusic.eqBandLow' => '低频段 (31–500Hz)',
			'bilimusic.eqBandHigh' => '高频段 (1k–16kHz)',
			'bilimusic.eqFullCurve' => '完整均衡器与音效链',
			'bilimusic.eqOpenGlobalCenter' => '打开全局音效中心（已开启跟随）',
			'bilimusic.eqBandAdjustHint' => '拖动频点上下调节增益，点下方滑杆精调',
			'bilimusic.searchVideoHint' => '搜索 B 站音乐视频、歌名或 BV 号',
			'bilimusic.settingsPreferDashSafeDesc' => '开启时优先 DASH 独立音轨；关闭时优先合流地址。无音轨时自动改选独立音轨，绝不播放无声视频流。',
			'bilimusic.playLoaded' => '播放已加载',
			'bilimusic.loadedPartialCount' => ({required int count}) => '已加载 ${count} 首（还有更多分页）',
			'bilimusic.multiSelect' => '多选',
			'bilimusic.selectedCountLabel' => ({required int count}) => '已选 ${count} 首',
			'bilimusic.playSelected' => '播放所选',
			'bilimusic.playMergeQueueHint' => '并入当前队列播放（不清空原队列）',
			'common.appTitle' => 'Pure Live',
			'common.windowCaption' => ({required Object name, required Object app}) => '${name} — ${app}',
			'common.audienceWan' => '万',
			'common.audienceYi' => '亿',
			'common.empty' => '这里还没有内容',
			'common.loading' => '加载中',
			'common.loadFailed' => '视频信息加载失败',
			'common.close' => '关闭',
			'common.cancel' => '取消',
			'common.undo' => '撤销',
			'common.inlineFilterShowing' => ({required Object word}) => '只显示含「${word}」的结果',
			'common.confirm' => '确定',
			'common.minimize' => '最小化',
			'common.maximize' => '最大化',
			'common.restore' => '还原',
			'common.toggleSidebar' => '切换侧栏',
			'common.moduleLive' => '直播',
			'common.moduleIptv' => 'IPTV',
			'common.moduleVod' => 'Bilibili视频站',
			'common.moduleMusic' => '音乐',
			'common.moduleBiliMusic' => 'B站音乐',
			'common.retry' => '重试',
			'common.back' => '后退',
			'common.forward' => '前进',
			'common.searchHint' => '搜索房间或主播',
			'common.switchModule' => '切换内容类型',
			'common.openNavigation' => '打开导航',
			'common.refreshFailed' => '刷新失败',
			'common.refresh' => '刷新',
			'common.layout' => '切换排版',
			'common.layoutName' => '排版',
			'common.filter' => '筛选',
			'common.filterCurrentList' => '筛选当前列表',
			'common.platformName' => '平台',
			'common.stageStyleToggle' => '切换封面样式',
			'common.layoutGrid' => '卡片排版',
			'common.layoutList' => '列表排版',
			'common.durationMin' => ({required Object n}) => '${n} 分钟',
			'common.durationHour' => ({required Object n}) => '${n} 小时',
			'common.more' => '更多',
			'common.switchPlatform' => '切换平台',
			'common.delete' => '删除',
			'common.newWindow' => '新建窗口',
			'common.miniWindow' => '小窗播放',
			'common.backToVideo' => '回到视频',
			'common.backToTop' => '回到顶部',
			'common.backToBottom' => '回到底部',
			'common.show' => '显示',
			'common.save' => '保存',
			'common.copied' => '已复制',
			'common.copyFailed' => '复制失败',
			'common.downloadSpeed' => ({required Object speed}) => '总速度 ${speed}',
			'common.downloadDetails' => '下载详情',
			'common.downloadSavePath' => '保存位置',
			'common.downloadQueuedAt' => '加入时间',
			'common.downloadStatus' => '状态',
			'common.downloadError' => '下载失败',
			'common.downloadRetried' => '自动重试',
			'common.downloadRetriedTimes' => ({required int count}) => '${count} 次',
			'common.downloadRetryPending' => ({required int delay, required int left}) => '约 ${delay} 秒后自动重试（还剩 ${left} 次）',
			'common.downloadFileMissingBody' => '下载完成过，但盘上已经找不到这个文件——可能被移动、改名或删除了。打开所在文件夹确认，或把这条记录从列表移除。',
			'common.downloadRemoveFromList' => '从列表移除',
			'common.pipUnavailable' => '当前设备或播放内核无法进入画中画。',
			'common.miniWindowUnavailable' => '当前设备或播放内核无法打开小窗。',
			'common.moduleHongguo' => '红果短剧',
			'common.moduleHuya' => '虎牙视频',
			'common.previewCount' => ({required int count}) => '共 ${count} 项',
			'common.previewPrevious' => '上一项',
			'common.previewNext' => '下一项',
			'common.previewListTitle' => '列表',
			'common.previewBackToStage' => '回到播放',
			'common.previewOpenFile' => '用系统播放器打开',
			'common.previewOpenFolder' => '打开文件夹',
			'common.previewOpenFolderFailed' => '打不开这个文件夹',
			'common.previewFileMissing' => '文件不在了',
			'common.previewFileMissingDescription' => '它可能被移动、改名或删除了；打开文件夹看看，或回到列表选另一项。',
			'common.previewEmpty' => '没有可预览的条目',
			'common.previewEmptyDescription' => '完成的录像与下载会出现在这里。',
			'common.previewDanmakuOff' => '这条没有弹幕文件',
			'common.previewDanmakuSettings' => '弹幕设置',
			'common.previewDanmakuVisible' => '显示弹幕',
			'common.previewDanmakuVisibleDescription' => '在画面上叠加这条录像或下载的弹幕，样式与其它播放页共用。',
			'common.danmakuOn' => '显示弹幕',
			'common.danmakuOff' => '隐藏弹幕',
			'common.previewDanmakuLoading' => '正在读取弹幕…',
			'common.previewAutoNext' => '播完自动下一项',
			'common.previewDeleteFile' => '删除文件',
			'common.previewDeleteTitle' => '删除这个文件？',
			'common.previewDeleteBody' => ({required String name}) => '「${name}」会从磁盘删除，无法撤销。原模块的列表会同步标成文件已删除或移除该行。',
			'common.previewDeleteFailed' => '文件未能删除',
			'common.previewSkipBack' => '后退 10 秒',
			'common.previewSkipForward' => '前进 10 秒',
			'common.previewLoop' => '循环播放',
			'common.previewDrawerLabel' => '文件列表',
			'common.previewCollapseList' => '收起列表',
			'common.previewExpandList' => '展开列表',
			'common.previewInfoPane' => '文件信息',
			'common.previewInfoKind' => '类型',
			'common.previewInfoSize' => '大小',
			'common.previewInfoModified' => '修改时间',
			'common.previewInfoSource' => '来源',
			'common.previewInfoLocation' => '位置',
			'common.previewInfoDanmakuFile' => '弹幕文件',
			'common.previewInfoNone' => '无',
			'common.previewKindVideo' => '视频',
			'common.previewKindAudio' => '音频',
			'common.rename' => '重命名',
			'common.exitAppTitle' => '退出 Pure Live',
			'common.exitAppMessage' => '确认退出应用吗？',
			'common.exitApp' => '退出',
			'common.manage' => '管理',
			'common.manageDone' => '完成',
			'common.deleteSelected' => ({required int count}) => '删除选中（${count}）',
			'common.networkTimeout' => '网络请求超时',
			'common.networkUnreachable' => '网络无法连接',
			'common.networkSecure' => '安全连接失败',
			'common.networkRateLimited' => '请求过于频繁，请稍后再试',
			'common.networkFailed' => '网络请求失败',
			'common.sidebarWidth' => '侧栏宽度',
			'common.resizeWindow' => '调整浮窗大小',
			'common.previewSplitter' => '预览分栏宽度',
			'common.clearSearchHistoryTitle' => '清空搜索历史？',
			'common.inlineFilterClear' => '清除筛选',
			'common.clearSearchHistoryBody' => '将删除全部搜索历史，删除后不可恢复。',
			'common.previewFilesPane' => '文件',
			'common.previewDanmakuListVisible' => '显示弹幕列表',
			'common.previewDanmakuListVisibleDescription' => '在侧栏按时间排列这条录像的弹幕记录。',
			'common.downloadRetryOff' => '不重试',
			'common.downloadRetryDelayDesc' => '两次自动重试之间等待的时间。',
			'common.downloadRetryDelay' => '重试间隔',
			'common.downloadRetryDesc' => '失败的下载在后台自动再试，已经下到的字节会接着用。',
			'common.expand' => '展开',
			'common.collapse' => '收起',
			'common.downloadFileFailed' => '写入文件失败，请检查磁盘空间或权限',
			'common.downloadRedownload' => '重新下载',
			'favorites.emptyTitle' => '还没有关注的房间',
			'favorites.emptyDescription' => '在房间里点关注，就会出现在这里。',
			'favorites.unfollow' => '取消关注',
			'favorites.statusAll' => '全部',
			'favorites.statusLive' => '直播中',
			'favorites.refresh' => '刷新',
			'favorites.openFailedTitle' => '关注列表打不开',
			'favorites.statusReplay' => '录播',
			'favorites.searchLive' => '搜索直播',
			'favorites.emptyLiveTitle' => '当前筛选暂无已开播直播',
			'favorites.emptyReplayTitle' => '当前筛选暂无录播',
			'favorites.emptyOfflineTitle' => '当前筛选暂无未开播直播',
			'favorites.emptyOfflineHint' => '有未开播的关注，切换到「未开播」即可查看。',
			'favorites.emptyGroupHint' => '换个分组或平台，或刷新重新获取状态。',
			'favorites.showOffline' => '查看未开播',
			'favorites.refreshFailed' => ({required int count}) => '${count} 个直播间刷新失败',
			'favorites.followCount' => ({required int count}) => '已关注 ${count} 个直播间',
			'favorites.statusLiveNow' => '已开播',
			'favorites.statusOfflineNow' => '未开播',
			'favorites.justStarted' => '刚刚开播',
			'favorites.liveFor' => ({required Object duration}) => '已播 ${duration}',
			'favorites.durationMinutes' => ({required Object m}) => '${m} 分钟',
			'favorites.durationHours' => ({required Object h, required Object m}) => '${h} 小时 ${m} 分',
			'favorites.durationDays' => ({required Object d, required Object h}) => '${d} 天 ${h} 小时',
			'favorites.setTags' => '设置标签',
			'favorites.tagsTitle' => '标签',
			'favorites.tagsFilter' => '标签筛选',
			'favorites.allTags' => '全部标签',
			'favorites.tagsEmpty' => '还没有标签',
			'favorites.newTag' => '新建标签',
			'favorites.tagFieldHint' => '新标签名称',
			'favorites.addTag' => '添加标签',
			'favorites.deleteTagTitle' => ({required String name}) => '删除标签“${name}”？',
			'favorites.deleteTagTip' => ({required String name}) => '删除标签“${name}”',
			'favorites.deleteTagBody' => '所有直播间都会移出这个标签，直播间本身不会被取消关注。',
			'favorites.tagFollowTitle' => '先关注再设置标签',
			'favorites.tagFollowBody' => '标签只属于关注的房间。先关注这个直播间，之后可以为它设置任意多个标签。',
			'favorites.tagExists' => '这个标签已经存在',
			'favorites.tagInvalid' => '标签名称不能为空',
			'favorites.deleteTag' => '删除',
			'favorites.inlineMatches' => ({required String query, required int count}) => '搜索“${query}”：${count} 个结果',
			'favorites.inlineReset' => '清除搜索',
			'favorites.inlineEmptyTitle' => '没有匹配的关注',
			'favorites.inlineEmptyHint' => '换个关键词试试，或清除搜索查看全部关注。',
			'favorites.tagMatches' => ({required String name, required int count}) => '按标签「${name}」筛选：${count} 个关注',
			'favorites.tagReset' => '清除标签筛选',
			'favorites.tagEmptyTitle' => '该标签下没有关注',
			'favorites.tagEmptyHint' => '换一个标签，或清除标签筛选查看全部关注。',
			'favorites.refreshPassFailed' => '关注刷新失败，请稍后重试',
			'favorites.followFailed' => '关注操作失败',
			'history.emptyTitle' => '还没有观看记录',
			'history.emptyDescription' => '看过一场直播后，就会出现在这里。',
			'history.findLive' => '去找直播看',
			'history.clear' => '清空记录',
			'history.remove' => '删除这条记录',
			'history.today' => '今天',
			'history.yesterday' => '昨天',
			'history.earlier' => '更早',
			'history.openFailedTitle' => '历史记录打不开',
			'history.recordCount' => ({required int count, required int limit}) => '已记录 ${count} / 上限 ${limit} 条',
			'history.recordCountUnlimited' => ({required int count}) => '已记录 ${count} 条 · 不设上限',
			'history.filter' => '筛选',
			'history.filterWithCount' => ({required int count}) => '筛选（${count}）',
			'history.filterPanelTitle' => '筛选观看记录',
			'history.filterKeyword' => '关键词',
			'history.filterHint' => '按标题、主播、房间号或平台筛选',
			'history.filterStart' => '开始时间',
			'history.filterEnd' => '结束时间',
			'history.filterAnyDay' => '不限',
			'history.filterDone' => '完成',
			'history.filterMatches' => ({required int count}) => '${count} 条匹配',
			'history.filterReset' => '清除筛选',
			'history.filterEmptyTitle' => '没有符合条件的观看记录',
			'history.filterEmptyDescription' => '换个关键词，或清除筛选试试。',
			'history.deleteConfirmTitle' => '删除观看记录？',
			'history.deleteConfirmDesc' => ({required String title}) => '要从观看记录中删除“${title}”吗？仅删除这一条记录。',
			'history.deleteAction' => '删除',
			'history.deleteDone' => '已从观看记录删除',
			'history.clearConfirmTitle' => '清空观看记录？',
			'history.clearConfirmDesc' => ({required int count}) => '清空这 ${count} 条观看记录？不可撤销。',
			'history.clearFilteredConfirmDesc' => ({required int count}) => '删除筛选出的 ${count} 条观看记录？不可撤销。',
			'history.clearDone' => ({required int count}) => '已清空 ${count} 条观看记录',
			'history.staleKept' => '该记录刚被重新观看，已保留',
			'history.changeFailed' => '观看记录更改未保存，请重试。',
			'history.limitSaved' => ({required int limit}) => '上限已设为 ${limit} 条',
			'history.limitSavedUnlimited' => '观看记录已设为不设上限',
			'history.limitTitle' => '观看记录保留数量',
			'history.limitDescription' => '超出上限后，最早的记录会被移除；选不设上限则全部保留。',
			'history.limitDropHint' => ({required int count}) => '保存后，最早的 ${count} 条记录将被删除。',
			'history.limitPresetsLabel' => '预设数量',
			'history.limitUnlimited' => '不设上限',
			'history.limitCustomLabel' => '自定义数量',
			'history.limitCustomHint' => '任意正整数',
			'history.limitInvalid' => '请输入大于 0 的整数。',
			'history.refresh' => '刷新',
			'history.refreshFailed' => ({required int count}) => '${count} 条记录刷新失败',
			'hongguo.navRank' => '排行榜',
			'hongguo.navSearch' => '搜索',
			'hongguo.genreShortPlay' => '短剧',
			'hongguo.genreComicSeries' => '漫剧',
			'hongguo.genreAiSeries' => 'AI短剧',
			'hongguo.filterAll' => '全部',
			'hongguo.searchHint' => '搜索短剧',
			'hongguo.searchIdleTitle' => '搜索短剧',
			'hongguo.searchIdleDescription' => '输入剧名搜索红果的短剧、漫剧和 AI 短剧。',
			'hongguo.noResultsDescription' => '换个条件再试试。',
			'hongguo.serverHint' => '红果接口没有应答；请检查网络后重试。',
			'hongguo.episodes' => '剧集',
			'hongguo.episodeLabel' => ({required Object index}) => '第${index}集',
			'hongguo.episodesCount' => ({required Object count}) => '${count}集',
			'hongguo.episodesJump' => '跳转集数',
			'hongguo.plays' => '播放',
			'hongguo.followers' => '追剧',
			'hongguo.todayTag' => '今日',
			'hongguo.loadFailed' => '剧集没有加载出来',
			'hongguo.playbackEmpty' => '该剧暂无可播放剧集',
			'hongguo.opening' => '正在打开…',
			'hongguo.continueWatching' => '继续观看',
			'hongguo.speedHolding' => '2.0x 快进中 · 上滑锁定',
			'hongguo.speedLocked' => '已锁定 2.0x · 长按下滑解除',
			'hongguo.speedLockedToast' => '已锁定 2.0 倍速',
			'hongguo.speedSwitched' => ({required Object rate}) => '倍速已切换到 ${rate}',
			'hongguo.speedUnlockedToast' => '已解除倍速',
			'hongguo.firstEpisode' => '已经是第一集',
			'hongguo.lastEpisode' => '已经是最后一集',
			'hongguo.nextEpisode' => '下一集',
			'hongguo.nextEpisodeIn' => ({required int seconds}) => '${seconds} 秒后播放下一集',
			'hongguo.previousEpisode' => '上一集',
			'hongguo.expand' => '展开',
			'hongguo.collapse' => '收起',
			'hongguo.boardAll' => '综合榜',
			'hongguo.boardReal' => '真人剧榜',
			'hongguo.boardComic' => '漫剧榜',
			'hongguo.boardAi' => 'AI剧榜',
			'hongguo.navHome' => '首页',
			'hongguo.navFind' => '剧场',
			'hongguo.navLatest' => '新剧',
			'hongguo.navFavorites' => '收藏',
			'hongguo.navHistory' => '观看历史',
			'hongguo.navReservations' => '账户预约',
			'hongguo.navAccount' => '我的',
			'hongguo.homeTabAll' => '推荐',
			'hongguo.localTab' => '本机',
			'hongguo.accountTab' => '账户',
			'hongguo.favoritesLocalEmpty' => '在剧集详情中加入本机收藏，喜欢的剧就会出现在这里',
			'hongguo.favoritesAccountEmpty' => '尚未读取账户收藏',
			'hongguo.favoritesAccountOff' => '登录红果账号后，在这里同步手机收藏',
			'hongguo.historyLocalEmpty' => '看过的剧和进度会出现在这里',
			'hongguo.historyAccountEmpty' => '尚未读取账户观看历史',
			'hongguo.historyAccountOff' => '登录红果账号后，在这里同步手机观看历史',
			'hongguo.historyClear' => '清空历史',
			'hongguo.historyClearDesc' => '只清空这台设备的观看进度，账户历史和收藏保留',
			'hongguo.historyCleared' => '已清空这台设备的观看记录',
			'hongguo.historyRemove' => '删除记录',
			'hongguo.historyRemoveDesc' => '只删除这部剧的观看进度',
			'hongguo.historyManage' => '管理',
			'hongguo.historyManageDone' => '完成',
			_ => null,
		} ?? switch (path) {
			'hongguo.historyManageDelete' => '删除选中的记录',
			'hongguo.historyManageDeleteCount' => ({required Object count}) => '删除选中（${count}）',
			'hongguo.resumeAt' => '续播',
			'hongguo.watchedBadge' => '已看完',
			'hongguo.reservationsOnline' => '已上线',
			'hongguo.reservationsUpcoming' => '待上线',
			'hongguo.reservationsOnlineEmpty' => '当前没有已上线的预约',
			'hongguo.reservationsUpcomingEmpty' => '当前没有待上线的预约',
			'hongguo.reservationsRefresh' => '刷新预约',
			'hongguo.reservationsOff' => '登录红果账号后，在这里同步手机预约',
			'hongguo.accountSignInTitle' => '扫码登录红果',
			'hongguo.accountSignInDesc' => '用手机红果 App 扫二维码确认登录；账户收藏、历史与预约随账号同步',
			'hongguo.accountQrRefresh' => '刷新二维码',
			'hongguo.accountQrLabel' => '登录二维码，请用手机扫码',
			'hongguo.accountSignedInAs' => '已登录',
			'hongguo.accountSignOut' => '退出登录',
			'hongguo.accountSignOutDesc' => '只退出红果账号，本机收藏与历史保留',
			'hongguo.accountFavoritesRefresh' => '刷新收藏',
			'hongguo.accountHistoryRefresh' => '刷新历史',
			'hongguo.favorite' => '收藏',
			'hongguo.favorited' => '已收藏',
			'hongguo.unfavorite' => '取消收藏',
			'hongguo.likes' => '点赞',
			'hongguo.likesReadonly' => '点赞数来自红果，本机暂不支持点赞',
			'hongguo.favoriteToggleOn' => '已加入本机收藏',
			'hongguo.favoriteToggleOff' => '已取消本机收藏',
			'hongguo.favoritesRemoveDesc' => '只移除本机收藏，云端收藏不受影响',
			'hongguo.cloudFavoriteOn' => '已加入账户收藏',
			'hongguo.cloudFavoriteOff' => '已取消账户收藏',
			'hongguo.related' => '相关作品',
			'hongguo.relatedNone' => '暂无相关剧集',
			'hongguo.renditionNone' => '没有可用的播放画质档位',
			'hongguo.relatedLive' => '已上线 · 看剧集',
			'hongguo.relatedReserve' => '预约',
			'hongguo.reserved' => '已预约',
			'hongguo.reserveFailed' => '预约失败，请稍后再试。',
			'hongguo.comments' => '评论',
			'hongguo.commentsEmpty' => '还没有评论',
			'hongguo.commentsPickEpisode' => '选择一集后查看该集评论',
			'hongguo.loadMore' => '加载更多',
			'hongguo.anonymousUser' => '红果用户',
			'hongguo.danmaku' => '弹幕',
			'hongguo.danmakuEnabledDesc' => '在画面上飞行显示本集评论',
			'hongguo.danmakuFontSize' => '弹幕字号',
			'hongguo.danmakuFontSizeDesc' => '评论文字的大小',
			'hongguo.danmakuOpacity' => '弹幕不透明度',
			'hongguo.danmakuOpacityDesc' => '文字越亮越不透明',
			'hongguo.danmakuSpeed' => '弹幕速度',
			'hongguo.danmakuSpeedDesc' => '评论横穿画面的快慢',
			'hongguo.danmakuDensity' => '弹幕密度',
			'hongguo.danmakuDensityDesc' => '同时最多占几行画面',
			'hongguo.danmakuDensitySparse' => '少',
			'hongguo.danmakuDensityNormal' => '中',
			'hongguo.danmakuDensityDense' => '多',
			'hongguo.phonePlaceholder' => '手机号，如 138…（境外 +区号 号码）',
			'hongguo.phoneSend' => '发送验证码',
			'hongguo.phoneCodePlaceholder' => '验证码',
			'hongguo.phoneVerify' => '登录',
			'hongguo.phoneSent' => '验证码已发送到',
			'hongguo.accountPhoneToggle' => '用手机号登录',
			'hongguo.accountQrToggle' => '扫码登录',
			'hongguo.allEpisodesCount' => ({required Object count}) => '全${count}集',
			'hongguo.feedWatchFull' => '观看完整短剧',
			'hongguo.feedWatchFullscreen' => '全屏观看',
			'hongguo.filterReset' => '重置',
			'hongguo.filterNone' => '全部条件',
			'hongguo.rankSource' => '红果官网热播榜',
			'hongguo.rankFilterTitle' => '榜单题材',
			'hongguo.rankTopicAll' => '全部题材',
			'hongguo.rankKeepsPlaces' => '筛选后仍按原榜名次排列',
			'hongguo.rankReading' => '读取中…',
			'hongguo.rankEmptyTopic' => '本榜暂无符合条件的作品，可切换题材',
			'hongguo.rankSeriesCount' => ({required Object count}) => '${count} 部',
			'hongguo.rankUpdated' => ({required Object time}) => '已于 ${time} 更新',
			'hongguo.refresh' => '刷新',
			'hongguo.suggestOff' => '联想暂不可用，可直接按搜索',
			'hongguo.searchHistory' => '最近搜索',
			'hongguo.searchHistoryClear' => '清空历史',
			'hongguo.searchHistoryRemove' => ({required Object word}) => '删除「${word}」',
			'hongguo.filter' => '筛选',
			'hongguo.filterPanelTitle' => '筛选条件',
			'hongguo.filterDone' => '完成',
			'hongguo.accountIdValue' => ({required Object id}) => '红果号：${id}',
			'hongguo.copyAccountId' => '复制',
			'hongguo.copied' => '已复制',
			'hongguo.share' => '分享',
			'hongguo.shareCopied' => '链接已复制',
			'hongguo.accountReading' => '正在读取…',
			'hongguo.accountNotRead' => '尚未读取',
			'hongguo.accountReadCount' => ({required Object count}) => '已读取 ${count} 部',
			'hongguo.historyFilterWatched' => '已看完',
			'hongguo.historyFilterUnwatched' => '未看完',
			'hongguo.sleep' => '定时停止',
			'hongguo.sleepOff' => '关闭定时停止',
			'hongguo.sleepAfter' => ({required Object minutes}) => '${minutes} 分钟后',
			'hongguo.sleepMinutes' => ({required Object count}) => '${count} 分钟后',
			'hongguo.sleepThisEpisode' => '本集播完',
			'hongguo.sleepAfterEpisodes' => ({required Object count}) => '再播完 ${count} 集',
			'hongguo.sleepEpisodes' => ({required Object count}) => '再播完 ${count} 集',
			'hongguo.sleepStopped' => '定时停止已生效 · 观看位置已保存 · 按播放可继续',
			'hongguo.retryNow' => '立即重试',
			'hongguo.retryLower' => ({required Object height}) => '尝试 ${height}P',
			'hongguo.backToEpisodes' => '返回选集',
			'hongguo.stopAutoRetry' => '停止自动重试',
			'hongguo.autoRetry' => ({required Object attempt, required Object seconds}) => '即将重试 ${attempt}/3 · ${seconds} 秒后',
			'hongguo.autoRetryStopped' => '已停止自动重试。可手动重试或切换清晰度。',
			'hongguo.retryExhausted' => '已自动重试 3 次，仍无法播放。可手动重试或切换清晰度。',
			'hongguo.waitingForNetwork' => '当前没有网络 · 联网后会自动接着播',
			'hongguo.decoderLessons' => '设备解码记录',
			'hongguo.decoderLessonsCount' => ({required Object count}) => '已记住 ${count} 条解码失败，选流时会跳过它们',
			'hongguo.decoderLessonsEmpty' => '还没有解码失败记录，选流按平台声明',
			'hongguo.decoderLessonsResetDesc' => ({required Object count}) => '将清除已记住的 ${count} 条解码失败记录，选流恢复按平台声明',
			'hongguo.decoderResetDone' => ({required Object count}) => '已清除 ${count} 条设备解码记录',
			'hongguo.favoriteCheck' => '检查更新',
			'hongguo.favoriteChecking' => ({required Object done, required Object total}) => '检查更新 ${done}/${total}…',
			'hongguo.favoriteChecked' => ({required Object done, required Object total}) => '已检查 ${done}/${total} 部 · 检查完成',
			'hongguo.favoriteCheckedSome' => ({required Object done, required Object total, required Object failures}) => '已检查 ${done}/${total} 部 · ${failures} 部失败，稍后可重试',
			'hongguo.favoriteRecentCheck' => '最近一小时已检查，可手动刷新',
			'hongguo.favoriteNoFavorites' => '收藏后可检查新集',
			'hongguo.favoriteAdded' => ({required Object count}) => '新增 ${count} 集',
			'hongguo.favoriteTotal' => ({required Object total}) => '共 ${total} 集',
			'hongguo.favoriteTotalAdded' => ({required Object total, required Object added}) => '共 ${total} 集（+${added}）',
			'hongguo.favoriteTotalPending' => '总集数待更新',
			'hongguo.favoriteWatchedTo' => ({required Object index}) => '看到第 ${index} 集',
			'hongguo.favoriteBadge' => ({required Object count}) => '${count} 部有新集',
			'hongguo.reviews' => '剧评',
			'hongguo.reviewsEpisode' => '本集评论',
			'hongguo.reviewsSeries' => '整剧剧评',
			'hongguo.reviewsEmpty' => '还没有剧评',
			'hongguo.rating' => ({required Object score}) => '评分 ${score}',
			'hongguo.ratingCount' => ({required Object count}) => '${count} 人评分',
			'hongguo.statRating' => '评分',
			'hongguo.statHot' => '热度',
			'hongguo.finished' => '已完结',
			'hongguo.hot' => ({required Object value}) => '热度 ${value}',
			'hongguo.downloadQuality' => '默认下载清晰度',
			'hongguo.downloadQualityDesc' => '下载时向平台请求的清晰度档位。',
			'hongguo.downloadHeldOfTotal' => ({required Object held, required Object total}) => '${held}集/${total}集',
			'hongguo.previewTitle' => '下载预览',
			'hongguo.previewUnavailable' => '这一集还没有下载完成的文件',
			'hongguo.downloadFilterEmptyDesc' => '换一个筛选，或先去播放页添加下载。',
			'hongguo.downloadEmpty' => '还没有下载任务',
			'hongguo.downloadEmptyDesc' => '在剧集播放页点「下载」，任务会出现在这里。',
			'hongguo.download' => '下载',
			'hongguo.downloadDuplicate' => '该集已在下载队列',
			'hongguo.downloaded' => '已下载',
			'hongguo.downloadDone' => ({required Object name}) => '已下载 ${name}',
			'hongguo.cardOpenSeries' => '打开剧集页',
			'hongguo.cardCopyLink' => '复制详情页链接',
			'hongguo.cardNoEpisodes' => '这部剧还没有可下载的剧集',
			'hongguo.historySelectedCount' => ({required int count}) => '已选 ${count} 条',
			'hongguo.favoritesSelectedCount' => ({required int count}) => '已选 ${count} 部',
			'hongguo.reservationsOnlineCount' => ({required int count}) => '${count} 部在线',
			'hongguo.reservationsUpcomingCount' => ({required int count}) => '${count} 部待播',
			'hongguo.searchSuggestions' => '搜索建议',
			'hongguo.loginSessionMissing' => '登录态没有下发，请重试',
			'hongguo.loginVerifyBusy' => '上一次登录确认还在进行，请稍候再试',
			'hongguo.officialFormatChanged' => ({required Object error}) => '响应格式已变化（${error}）',
			'hongguo.pageEmpty' => '页面没有内容数据',
			'hongguo.pageDataMalformed' => '页面数据格式错误',
			'hongguo.pageDataIncomplete' => '页面数据不完整',
			'hongguo.boardUnavailable' => '剧集榜单暂不可用',
			'hongguo.boardFormatChanged' => '剧集榜单格式已变化',
			'hongguo.boardPageMissing' => '剧集分页信息缺失',
			'hongguo.boardPageOverflow' => '榜单页数超出预期',
			'hongguo.boardIncomplete' => '榜单未读完整',
			'hongguo.detailUnavailable' => '剧集详情暂不可用',
			'hongguo.episodesUnavailable' => '分集暂不可用',
			'hongguo.episodesDataBad' => '分集数据异常',
			'hongguo.suggestUnavailable' => '搜索联想暂不可用',
			'hongguo.searchPageMismatch' => '搜索页码不匹配',
			'hongguo.searchFormatChanged' => '搜索数据结构已变化',
			'hongguo.categoriesUnavailable' => '分类服务暂不可用',
			'hongguo.categoryDataMissing' => '分类数据缺失',
			'hongguo.categoryListMissing' => '分类剧集列表缺失',
			'hongguo.categoryItemsMalformed' => '分类剧集格式异常',
			'hongguo.categoryFilterMissing' => '分类筛选条件缺失',
			'hongguo.categoryNextBad' => '分类续页信息异常',
			'hongguo.searchUnavailable' => '搜索接口暂不可用',
			'hongguo.searchQueryTooLong' => '搜索词过长，请缩短后再试',
			'hongguo.searchItemsMalformed' => '搜索格式异常',
			'hongguo.searchServiceUnavailable' => '剧集搜索暂不可用',
			'hongguo.episodeIdBad' => '分集编号异常',
			'hongguo.playInfoEmpty' => '播放信息为空',
			'hongguo.playModelEmpty' => '播放模型为空',
			'hongguo.playUnavailable' => ({required Object code}) => '播放接口暂不可用（错误码 ${code}）',
			'hongguo.playUrlMalformed' => '播放地址格式异常',
			'hongguo.playNoResource' => '没有播放资源',
			'hongguo.playNoQuality' => '没有可用清晰度',
			'hongguo.playNoPlayableQuality' => '没有可播放的清晰度',
			'hongguo.commentReadFailed' => ({required Object code}) => '评论读取失败（HTTP ${code}）',
			'hongguo.commentFormatChanged' => ({required Object error}) => '评论响应格式异常（${error}）',
			'hongguo.commentFormatBad' => '评论响应格式异常',
			'hongguo.episodeIdInvalid' => '剧集编号无效',
			'hongguo.commentCursorInvalid' => '评论游标无效',
			'hongguo.commentNoSuccess' => '评论接口未返回成功数据',
			'hongguo.commentDataMissing' => '评论数据缺失',
			'hongguo.commentListMissing' => '评论列表信息缺失',
			'hongguo.danmakuRangeInvalid' => '弹幕时间段无效',
			'hongguo.danmakuNoSuccess' => '弹幕接口未返回成功数据',
			'hongguo.danmakuDataMissing' => '弹幕数据缺失',
			'hongguo.httpFailed' => ({required Object code}) => '请求失败（HTTP ${code}）',
			'hongguo.feedHttpFailed' => ({required Object code}) => '推荐请求失败（HTTP ${code}）',
			'hongguo.feedEmptyResponse' => '推荐接口返回空响应，请稍后重试',
			'hongguo.feedFormatChangedDetail' => ({required Object error}) => '推荐数据格式已变化（${error}）',
			'hongguo.feedFormatChanged' => '推荐数据格式已变化',
			'hongguo.feedUnavailable' => ({required Object code}) => '推荐暂不可用（错误码 ${code}），请稍后刷新',
			'hongguo.feedNoMoreItems' => '暂时没有新的推荐，请稍后换一批',
			'hongguo.feedCursorInvalid' => '推荐分页标记无效',
			'hongguo.feedCategoryListMissing' => '分类推荐列表缺失',
			'hongguo.proxyNoLength' => '视频服务器没有报告资源大小',
			'hongguo.proxyRangeUnsupported' => ({required Object code}) => '视频服务器不支持分段读取（HTTP ${code}）',
			'hongguo.proxyRangeMalformed' => '视频分段响应异常',
			'hongguo.proxyRangeMismatch' => '视频分段响应与请求不符',
			'hongguo.accountEmptyResponse' => '账号接口返回空响应，请稍后重试',
			'hongguo.accountFormatBad' => '账号接口返回格式异常',
			'hongguo.accountUnavailable' => ({required Object code}) => '账号接口不可用（错误码 ${code}），请重新登录或稍后重试',
			'hongguo.accountProfileEmpty' => '账号资料为空',
			'hongguo.accountAuthFailed' => '登录态未通过账号验证，请重新登录',
			'hongguo.cloudHistoryFormatChanged' => '云端历史数据格式已变化',
			'hongguo.cloudFavoritesFormatChanged' => '账户收藏数据格式已变化',
			'hongguo.cloudFavoritesListMalformed' => '账户收藏列表格式已变化',
			'hongguo.cloudFavoritesItemMalformed' => '账户收藏条目格式已变化',
			'hongguo.reservationFormatChanged' => '预约数据格式已变化，请稍后重试',
			'hongguo.reservationListMalformed' => '预约列表格式已变化，请稍后重试',
			'hongguo.deviceRegisterFailed' => '播放设备注册失败',
			'hongguo.signFailed' => '无法生成请求签名',
			'hongguo.loginConnectTimeout' => '连接官网超时，请重试',
			'hongguo.loginResponseTimeout' => '官网登录响应超时，请重试',
			'hongguo.loginNetworkFailed' => '无法连接登录服务，请检查网络后重试',
			'hongguo.loginFormatBad' => '官网登录返回格式异常',
			'hongguo.loginFailedGeneric' => '官网登录失败',
			'hongguo.loginFailedWithCode' => ({required Object message, required Object code}) => '${message}（错误码 ${code}）',
			'hongguo.qrDataMalformed' => '二维码数据异常',
			'hongguo.qrNotReady' => '请先获取二维码',
			'hongguo.qrExpired' => '二维码已过期，请重新获取',
			'hongguo.loginUnsupportedSite' => '登录确认跳转到不支持的站点',
			'hongguo.loginInvalidConfirmUrl' => '登录确认地址无效',
			'hongguo.loginConfirmHttpFailed' => ({required Object code}) => '登录确认失败（HTTP ${code}）',
			'hongguo.loginTooManyRedirects' => '登录确认跳转次数过多',
			'hongguo.codeNotSent' => '请先发送验证码',
			'hongguo.loginStateNotReady' => '官网尚未下发登录态，请先在手机确认登录',
			'hongguo.reviewIdBad' => '评论编号异常',
			'hongguo.reviewEpisodeMismatch' => '评论分集不匹配',
			'hongguo.reviewSeriesMismatch' => '剧评剧集不匹配',
			'hongguo.publicCommentsFormatChanged' => '公开评论格式已变化',
			'hongguo.publicReviewsFormatChanged' => '公开剧评格式已变化',
			'hongguo.publicReviewsHttpFailed' => ({required Object code}) => '公开评论读取失败（HTTP ${code}）',
			'hongguo.publicReviewsPageTooLarge' => '公开评论页面过大',
			'hongguo.relatedNoResponse' => '相关作品接口暂无响应',
			'hongguo.relatedLoadFailed' => '相关作品暂时无法加载',
			'hongguo.reserveOnlyUpcoming' => '只有待上线作品可以预约',
			'hongguo.reserveFormatChangedDetail' => ({required Object error}) => '预约响应格式已变化（${error}）',
			'hongguo.reserveNotAccepted' => ({required Object code}) => '预约未成功（错误码 ${code}），请稍后重试',
			'hongguo.relatedFormatChangedDetail' => ({required Object error}) => '相关作品响应格式已变化（${error}）',
			'hongguo.relatedUnavailable' => '相关作品接口暂不可用',
			'hongguo.relatedFormatChanged' => '相关作品数据格式已变化',
			'hongguo.seasonLabel' => ({required int index}) => '第${index}季',
			'hongguo.searchResponseFormatChanged' => '搜索响应格式已变化',
			'hongguo.playUrlEmpty' => '播放地址为空',
			'hongguo.dimGenre' => '类型',
			'hongguo.dimTheme' => '主题',
			'hongguo.dimRole' => '设定',
			'hongguo.dimEpoch' => '背景',
			'hongguo.dimSort' => '推荐',
			'hongguo.dimGender' => '受众',
			'hongguo.dimTime' => '时间',
			'hongguo.dimStatus' => '状态',
			'hongguo.totalEpisodes' => ({required int count}) => '全 ${count} 集',
			'hongguo.maskedPhoneFallback' => '你的手机',
			'hongguo.cloudFavoriteSaveFailed' => '加入账户收藏失败，请稍后再试',
			'hongguo.qualityBestCapped' => '自动最佳（不超过 1080P）',
			'hongguo.cloudFavoriteAdd' => '加入账户收藏',
			'hongguo.cloudFavoriteRemove' => '移出账户收藏',
			'hongguo.cloudFavoriteAddedDone' => '已加入账户收藏',
			'hongguo.cloudFavoriteRemovedDone' => '已移出账户收藏',
			'hongguo.cloudFavoriteRemoveFailed' => '移出账户收藏失败，请稍后再试',
			'hongguo.accountFavoriteMenu' => '账户收藏',
			'hongguo.loginGateTitle' => '登录红果账户',
			'hongguo.signInNow' => '立即登录',
			'hongguo.localFavoritesLabel' => '本机收藏',
			'hongguo.sourceLocalCount' => ({required Object count}) => '本机 ${count}',
			'hongguo.sourceCloudCount' => ({required Object count}) => '云端 ${count}',
			'hongguo.resumeHereMark' => '看到此',
			'hongguo.playingNowMark' => '播放中',
			'hongguo.watchedEstimateHint' => '按最近观看集推算，跳看可能造成中间集标记偏差',
			'hongguo.continueEpisodeNumber' => ({required Object index}) => '继续观看 · 第 ${index} 集',
			'hongguo.playFirstEpisodeNow' => ({required Object index}) => '立即播放 · 第 ${index} 集',
			'hongguo.watchFromStartThis' => '从头看本集',
			'hongguo.historyEpisodeClock' => ({required Object index, required Object time}) => '第 ${index} 集 · ${time}',
			'hongguo.resumePlayVerb' => '续播',
			'hongguo.historyFilterWatching' => '在看',
			'hongguo.historyFilterSeriesDone' => '已看完(整部)',
			'hongguo.accountHistoryEmptyCloud' => '云端还没有观看历史',
			'hongguo.accountFavoritesEmptyCloud' => '账户收藏还是空的',
			'hongguo.emptyFavoritesTitle' => '还没有本机收藏',
			'hongguo.emptyHistoryTitle' => '还没有观看历史',
			'hongguo.goFindDrama' => '去找剧',
			'hongguo.clearFilterAction' => '清除筛选',
			'hongguo.viewAllCount' => ({required Object count}) => '查看全部 (${count})',
			'hongguo.filterHitCount' => ({required Object count}) => '本页命中 ${count} 条',
			'hongguo.onlineSearchHintBar' => '在全部结果中搜索',
			'hongguo.reserveSubmittedPending' => '已提交预约，待列表确认',
			'hongguo.reserveLoginRequired' => '登录后可预约',
			'hongguo.reserveLoginAction' => '去登录',
			'hongguo.reservationAppOnlyNote' => '未上线预约条目：可在红果 App 查看上线进度与管理预约',
			'hongguo.openSeriesDetailVerb' => '查看剧集详情',
			'hongguo.downloadEpisodeLastSeen' => ({required Object index}) => '下载第 ${index} 集（上次看到）',
			'hongguo.downloadEpisodeFirst' => '下载第 1 集',
			'hongguo.downloadSelectedCount' => ({required Object count}) => '下载选中 (${count})',
			'hongguo.batchDownloadSummary' => ({required Object queued, required Object duplicate, required Object failed}) => '已加入队列 ${queued} 集 · 重复 ${duplicate} 集 · 失败 ${failed} 集',
			'hongguo.episodesDownloadVerb' => '选集下载',
			'hongguo.selectedCountSimple' => ({required Object count}) => '已选 ${count} 集',
			'hongguo.sortOrderToggle' => '正序 / 倒序',
			'hongguo.metaChildDisabledHint' => '受信息区总开关控制',
			'hongguo.hoverPreviewSwitch' => '桌面悬停试播预览',
			'hongguo.hoverPreviewSwitchDesc' => '鼠标在海报卡上停留片刻时静音试播第一集',
			'hongguo.cardSampleRankMode' => '预览榜单字段样例',
			'hongguo.cardSamplePlainCaption' => '普通列表样例：含剧名、集数与分类；评分、名次、标签仅特定接口下发',
			'hongguo.cardSampleRankCaption' => '榜单字段样例：评分、名次、角标与追剧数仅榜单接口下发，普通页自动隐藏',
			'hongguo.globalLayoutPrefCaption' => '全局排版偏好：同时作用于红果各浏览页',
			'hongguo.resetDefaultsDone' => '已恢复默认设置',
			'hongguo.homeModeFeed' => '沉浸流',
			'hongguo.homeModeWall' => '海报墙',
			'hongguo.feedLandscapeFullscreen' => '全屏横屏观看',
			'hongguo.feedPlayNextEpisode' => ({required Object index}) => '播放第 ${index} 集',
			'hongguo.timeJustNow' => '刚刚',
			'hongguo.timeMinutesAgo' => ({required Object count}) => '${count} 分钟前',
			'hongguo.timeHoursAgo' => ({required Object count}) => '${count} 小时前',
			'hongguo.timeDaysAgo' => ({required Object count}) => '${count} 天前',
			'hongguo.likeCountReadonly' => ({required Object count}) => '赞 ${count}',
			'hongguo.reviewTotalText' => ({required Object total}) => '共 ${total} 条剧评',
			'hongguo.reviewFirstPageOnlyNote' => ({required Object shown}) => '源页仅展示前 ${shown} 条，按红果公开页排序',
			'hongguo.reviewsReadonlyNote' => '红果评论与剧评为只读同步',
			'hongguo.episodeCommentsTab' => ({required Object index}) => '第 ${index} 集评论',
			'hongguo.seriesReviewsTab' => '全剧剧评',
			'hongguo.pickCommentEpisode' => '切换评论剧集',
			'hongguo.nextEpisodeCountdownTitle' => ({required Object index}) => '即将播放第 ${index} 集',
			'hongguo.playNowVerb' => '立即播放',
			'hongguo.cancelAutoplayVerb' => '取消连播',
			'hongguo.autoPlayNextLabel' => '自动连播下一集',
			'hongguo.selectEpisodesPanel' => '选择剧集',
			'hongguo.backToDetailVerb' => '返回详情',
			'hongguo.replayCurrentEpisodeTitle' => '重新播放本集？',
			'hongguo.replayCurrentEpisodeBody' => '本集正在播放，将从第 0 秒重新播放。',
			'hongguo.replayFromStartVerb' => '重播本集',
			'hongguo.webSourceTier' => '网站源',
			'hongguo.webSourceSingleTier' => '网站源（单档）',
			'hongguo.qualityLadderOnlyReal' => '仅列出当前流真实下发的档位',
			'hongguo.downloadFileCleaned' => '文件已清理',
			'hongguo.redownloadVerb' => '重新下载',
			'hongguo.playAllEpisodesVerb' => '播放全部',
			'hongguo.feedDetailEntry' => '详情与选集',
			'hongguo.reservationPreviewOpen' => '查看预约预览',
			'hongguo.reloadCurrentEpisode' => '重新加载当前集',
			'hongguo.activeFilterCount' => ({required Object count}) => '${count} 个条件',
			'hongguo.cloudSourceLabel' => '云端',
			'hongguo.sortAscendingLabel' => '正序',
			'hongguo.introLabel' => '简介',
			'hongguo.feedSelectEpisodes' => '选集',
			'hongguo.feedAiNotice' => '内容由 AI 生成',
			'hongguo.feedDislike' => '不感兴趣',
			'hongguo.feedDislikeDone' => ({required Object title}) => '已隐藏《${title}》',
			'hongguo.feedDislikeUndo' => '撤销',
			'hongguo.feedCommentsCount' => ({required Object count}) => '${count} 条评论',
			'hongguo.feedSpeedDefaultTitle' => '默认倍速',
			'hongguo.feedSpeedDefaultDesc' => '新打开的剧集按这个倍速播放。',
			'hongguo.feedFitTitle' => '画幅设置',
			'hongguo.feedDanmakuSettingsTitle' => '弹幕设置',
			'hongguo.feedDownloadEpisode' => '下载本集',
			'hongguo.feedDownloadSeries' => '下载整剧',
			'hongguo.feedDetailPage' => '详情页',
			'hongguo.feedHomeFormTitle' => '首页形态',
			'hongguo.feedHomeFormDesc' => '沉浸流一次一部全屏播放；海报墙按网格浏览。',
			'hongguo.theaterReservations' => '预约',
			'hongguo.mineTapToSignIn' => '点击登录',
			'hongguo.mineHistory' => '历史',
			'hongguo.mineAppearance' => '外观',
			'hongguo.mineSettings' => '红果设置',
			'hongguo.detailSeasonsLine' => ({required Object count}) => '更新至 ${count} 季',
			'hongguo.detailCollectCount' => '收藏量',
			'hongguo.theaterTabFind' => '找剧',
			'hongguo.theaterRankBannerTitle' => '红果热播榜',
			'hongguo.mineCloudRefresh' => '刷新云端',
			'hongguo.mineCheckFavorites' => '检查收藏更新',
			'hongguo.mineSignInHint' => '登录后同步收藏、历史与预约',
			'huya.home' => '首页',
			'huya.channels' => '频道',
			'huya.rank' => '排行榜',
			'huya.personal' => '个人',
			'huya.personalFavourites' => '收藏',
			'huya.personalFollowing' => '关注',
			'huya.favouritesEmptyTitle' => '还没有收藏的视频',
			'huya.favouritesEmptyDescription' => '在视频页点收藏，视频会出现在这里。',
			'huya.favouritesRemove' => '取消收藏',
			'huya.followingEmptyTitle' => '还没有关注的 UP 主',
			'huya.followingEmptyDescription' => '在视频页或 UP 主主页点关注，他们会出现在这里。',
			'huya.searchHint' => '搜索虎牙视频',
			'huya.orderHot' => '最热',
			'huya.orderNew' => '最新',
			'huya.orderMost' => '最多播放',
			'huya.more' => '查看全部',
			'huya.related' => '相关视频',
			'huya.relatedEmpty' => '暂时没有相关视频',
			'huya.live' => '直播中',
			'huya.searchResults' => ({required int count, required String word}) => '找到 ${count} 个与“${word}”相关的视频',
			'huya.searchEmpty' => '没有找到相关视频',
			'huya.searchHistory' => '搜索历史',
			'huya.searchHistoryEmpty' => '暂无搜索记录',
			'huya.searchHistoryClear' => '清空',
			'huya.searchHistoryRemove' => ({required Object word}) => '删除「${word}」',
			'huya.searchEmptyDescription' => '换个关键词再试试。',
			'huya.rankUpdated' => ({required String time}) => '更新于 ${time}',
			'huya.homeEmpty' => '首页暂时没有内容。',
			'huya.errorTitle' => '视频没有加载出来',
			'huya.views' => '播放',
			'huya.videoCount' => '视频',
			'huya.fans' => '粉丝',
			'huya.danmaku' => '弹幕',
			'huya.videos' => ({required Object count}) => '${count} 个视频',
			'huya.followUp' => '关注',
			'huya.followedUp' => '已关注',
			'huya.sort' => '排序',
			'huya.emptyDescription' => '这个频道暂时没有视频。',
			'huya.rankEmpty' => '该榜单暂时没有视频。',
			'huya.tabVideos' => '视频',
			'huya.tabReplays' => '直播录像',
			'huya.replayEmpty' => 'TA 还没有直播回放',
			'huya.suggestTitle' => '试试这些',
			'huya.search' => '搜索',
			'huya.recommend' => '推荐',
			'huya.exchange' => '换一批',
			'huya.profileHome' => '主页',
			'huya.hotRecommend' => '热门推荐',
			'huya.greatVideos' => '精彩视频',
			'huya.headVideos' => ({required int count}) => '${count} 个视频',
			'huya.infoColumn' => '信息栏',
			'huya.infoColumnShow' => '展开信息栏',
			'huya.downloadQueueEmptyDesc' => '在虎牙视频页点「下载」，任务会出现在这里。',
			'huya.downloadNoQuality' => '该视频没有可下载的清晰度',
			'huya.materialSearchHint' => '搜索素材',
			'huya.materialHot' => '精选',
			'huya.materialEmpty' => '这里暂时没有素材。',
			'huya.material' => '素材库',
			'huya.homeEmptyDesc' => '刷新一下，或换个分类逛逛。',
			'huya.searchHistoryEmptyDesc' => '搜过的词会留在这里，方便再次查找。',
			'huya.uploaderEmptyTitle' => '还没有投稿视频',
			'huya.uploaderEmptyDesc' => 'TA 的视频会出现在这里。',
			'huya.exchangeFailed' => '换一批没有成功',
			'huya.listingFailed' => '专区列表读取失败',
			'huya.filterNoMatch' => '没有匹配的视频',
			'huya.hlsDownloadUnsupported' => 'HLS 直播流不支持离线下载，请选择 MP4 回放',
			'huya.comments' => '评论',
			'huya.copyLink' => '复制链接',
			'huya.upHome' => 'UP 主页',
			'huya.personalSpace' => '个人空间',
			'huya.downloadSettings' => '下载设置',
			'huya.watchLive' => '正在直播，点击进入直播间',
			'huya.linkCopied' => '链接已复制',
			'huya.opening' => '正在打开视频…',
			'huya.saveVideo' => '收藏',
			'huya.savedVideo' => '已收藏',
			'huya.saveAdded' => '已加入收藏',
			'huya.saveRemoved' => '已取消收藏',
			'huya.saveFailed' => '收藏更改未保存，请重试',
			'huya.savedRemoveFailed' => '移出失败',
			'huya.share' => '分享',
			'iptv.tabAll' => '全部',
			'iptv.live' => '直播',
			'iptv.sourceLabel' => '来源',
			'iptv.sourceAll' => '全部来源',
			'iptv.scopeLabel' => '频道范围',
			'iptv.scopeAll' => '全部频道',
			'iptv.scopeFavourites' => '收藏频道',
			'iptv.groupsLabel' => '频道分组',
			'iptv.ungrouped' => '未分组',
			'iptv.emptyTitle' => '还没有频道',
			'iptv.emptyDescription' => '导入 M3U/TXT 播放列表后，频道就会出现在这里。',
			'iptv.openFailed' => '打开失败',
			'iptv.openFailedDescription' => '频道库打开失败。',
			'iptv.noFavoritesTitle' => '还没有收藏的频道',
			'iptv.noFavoritesDescription' => '点一下频道卡片上的心形，频道就会留在这里。',
			'iptv.onAir' => '正在播出',
			'iptv.remainingMinutes' => ({required Object count}) => '还有 ${count} 分钟',
			'iptv.upNext' => '接下来',
			'iptv.noGuide' => '暂无节目单',
			'iptv.favouriteAction' => '收藏频道',
			'iptv.unfavouriteAction' => '取消收藏',
			'iptv.epgSourceHint' => 'XMLTV 或 JSON 节目单地址',
			'iptv.epgEmpty' => '还没有节目单来源；导入一个后，频道就会显示正在播的节目。',
			'iptv.autoUpdate' => '自动更新',
			'iptv.autoUpdateHint' => '应用运行期间，已开启自动更新的网络来源会按此间隔刷新。',
			'iptv.sourcesTitle' => '订阅源管理',
			'iptv.channelsTitle' => '频道',
			'iptv.sourcesSummary' => ({required int playlists, required int guides}) => '${playlists} 个频道源 · ${guides} 个节目单',
			'iptv.sourcesSection' => '来源列表',
			'iptv.sourcesSearch' => '搜索订阅源…',
			'iptv.sourcesNoMatch' => '没有匹配的订阅源',
			'iptv.sourcesEmptyTitle' => '还没有订阅源',
			'iptv.sourcesEmptyDescription' => '导入频道播放列表或节目单后，可在这里统一管理更新。',
			'iptv.sourceUpdatePolicy' => '更新策略',
			'iptv.sourcesAutoSummary' => ({required int total, required int enabled}) => '${total} 个网络来源中有 ${enabled} 个开启自动更新',
			'iptv.sourcesSyncProgress' => ({required int done, required int total}) => '正在更新 ${done}/${total}…',
			'iptv.sourceFilter' => '来源类型',
			'iptv.sourceFilterAll' => '全部来源',
			'iptv.sourceFilterFailed' => '更新失败',
			'iptv.sourceRemote' => '网络来源',
			'iptv.sourceLocal' => '本地文件',
			'iptv.sourceNeverUpdated' => '尚未更新',
			'iptv.sourceUseGuide' => '使用此节目单',
			'iptv.sourceUpdateFailed' => '更新失败，请重试',
			'iptv.sourcesDeletePlaylistDesc' => ({required Object name, required int channels}) => '删除“${name}”？其中的 ${channels} 个频道也会一并移除。',
			_ => null,
		} ?? switch (path) {
			'iptv.sourcesDeleteFavourites' => ({required int count}) => '其中 ${count} 个已收藏的频道也会一并移除。',
			'iptv.sourcesDeleteGuideDesc' => ({required Object name}) => '删除节目单“${name}”？频道和播放列表会保留。',
			'iptv.customUserAgent' => 'User-Agent',
			'iptv.customUserAgentDesc' => '导入与播放请求使用的 UA；留空用默认，播放列表自带优先。',
			'iptv.updateInterval' => '更新间隔',
			'iptv.updateIntervalHours' => ({required int hours}) => '${hours} 小时',
			'iptv.updateIntervalDays' => ({required int days}) => '${days} 天',
			'iptv.autoUpdateStatusOn' => ({required int count}) => '${count} 个节目单会按此间隔自动刷新',
			'iptv.autoUpdateStatusNone' => '还没有节目单开启自动更新。',
			'iptv.autoUpdateNoRemote' => '还没有网络节目单',
			'iptv.select' => '选择',
			'iptv.channelCount' => ({required int count}) => '${count} 个频道',
			'iptv.groupCount' => ({required int count}) => '${count} 个分组',
			'iptv.delete' => '删除',
			'iptv.deleted' => ({required String name}) => '已删除“${name}”',
			'iptv.deleteFailed' => '删除失败，请重试',
			'iptv.guideName' => '节目单名称',
			'iptv.importAddressInvalid' => '请输入有效的订阅地址',
			'iptv.importAddressRequired' => '请先输入订阅地址',
			'iptv.importFailed' => '导入失败',
			'iptv.importFormat' => '不支持的文件格式',
			'iptv.importFromFile' => '从文件',
			'iptv.importFromText' => '粘贴文本',
			'iptv.importGuide' => '导入节目单',
			'iptv.importInvalid' => '内容不是有效的播放列表',
			'iptv.importNetworkFailed' => '网络请求失败，请检查地址或代理',
			'iptv.importPlaylist' => '导入播放列表',
			'iptv.importTextRequired' => '请粘贴播放列表内容',
			'iptv.imported' => ({required String name}) => '已导入“${name}”',
			'iptv.importedAt' => ({required String time}) => '导入于 ${time}',
			'iptv.inUse' => '使用中',
			'iptv.lastRefresh' => ({required String time}) => '更新于 ${time}',
			'iptv.pickPlaylistFile' => '选择播放列表文件',
			'iptv.playlistName' => '播放列表名称',
			'iptv.playlistNameHint' => '留空则按来源自动命名',
			'iptv.playlistText' => '播放列表内容',
			'iptv.playlistTextHint' => '粘贴 M3U/M3U8/TXT 内容',
			'iptv.playlistUrl' => '订阅地址',
			'iptv.playlistUrlHint' => 'https://example.com/playlist.m3u',
			'iptv.sourceChanged' => '订阅源已变化，已更新缓存',
			'iptv.filterAll' => '全部',
			'iptv.searchChannels' => '搜索频道…',
			'iptv.noChannelMatch' => '没有匹配的频道',
			'iptv.sourceCount' => ({required int count}) => '共 ${count} 项',
			'iptv.colActions' => '操作',
			'iptv.editOrder' => '编辑顺序',
			'iptv.saveOrder' => '保存顺序',
			'iptv.moveUp' => '上移',
			'iptv.moveToTop' => '移到顶部',
			'iptv.moveDown' => '下移',
			'iptv.moveToBottom' => '移到底部',
			'iptv.openChannel' => '播放频道',
			'iptv.sync' => '同步',
			'iptv.syncAll' => '全部同步',
			'iptv.syncAllDone' => ({required int count}) => '已同步 ${count} 个来源',
			'iptv.syncAllNone' => '没有可同步的网络来源',
			'iptv.syncAllPartial' => ({required int failed, required int count}) => '${failed} / ${count} 个来源同步失败',
			'iptv.synced' => ({required String name}) => '已同步“${name}”',
			'iptv.playerOpening' => '正在打开频道',
			'iptv.playerNoStream' => '这个频道没有播放地址',
			'iptv.playerChannelMissing' => '频道不存在或已被删除',
			'iptv.playerIdleTitle' => '选择一个频道开始观看',
			'iptv.playerIdleHint' => '点左侧列表里的任意频道，画面就在这里播放。',
			'iptv.playerOpenFailed' => '频道播放失败',
			'iptv.playerOpenFailedDetail' => '无法播放这条线路，可稍后重试或换一条线路。',
			'iptv.reconnectAttempt' => ({required Object attempt, required Object total}) => '连接中断，正在重连（${attempt}/${total}）…',
			'iptv.guideTitle' => '节目单',
			'iptv.guideExpand' => '展开节目单',
			'iptv.guideCollapse' => '收起节目单',
			'iptv.viewRecordings' => '查看录像',
			'iptv.guideEmpty' => '这一天没有节目',
			'iptv.today' => '今天',
			'iptv.yesterday' => '昨天',
			'iptv.previousDay' => '前一天',
			'iptv.nextDay' => '后一天',
			'iptv.backToLive' => '回到直播',
			'iptv.catchup' => '回看',
			'iptv.catchupUnavailable' => '不可回看',
			'iptv.playingCatchup' => '正在回看',
			'iptv.catchupFailed' => '无法生成这个节目的回看地址',
			'iptv.importDefaultName' => '导入的播放列表',
			'iptv.autoSyncTitle' => '启动时全自动同步',
			'iptv.autoSyncDesc' => '应用运行期间在后台检查到期来源并静默更新。',
			'iptv.browseChannelNumber' => '换台时显示频道号',
			'iptv.browseChannelNumberDesc' => '在频道名旁边一起显示它的号码。',
			'iptv.browseReverse' => '换台反转',
			'iptv.browseReverseDesc' => '让上键向下走、下键向上走。',
			'iptv.browseClock' => '显示时间',
			'iptv.browseClockDesc' => '播放时在标题旁显示当前时间。',
			'iptv.browseProgrammeLine' => '显示当前节目',
			'iptv.browseProgrammeLineDesc' => '频道名下方显示当前或下一档节目。',
			'iptv.browseEmbeddedPreview' => '视频预览',
			'iptv.browseEmbeddedPreviewDesc' => '宽窗下频道页内嵌播放器，选中的频道直接在页内播放。关闭后频道页只显示列表，选中的频道进入独立播放页。',
			'iptv.browseReset' => '恢复默认',
			'iptv.browseResetDesc' => '把换台与显示的设置恢复为默认值。',
			'iptv.groupsEmpty' => '还没有分组：先导入一份播放列表。',
			'iptv.recentTitle' => '最近观看',
			'iptv.recentWatched' => ({required Object time}) => '上次观看 ${time}',
			'iptv.recentRemove' => '从最近观看中移除',
			'iptv.recentRemoveTitle' => '从最近观看中移除？',
			'iptv.recentRemoveDesc' => ({required Object name}) => '「${name}」将移出最近观看列表，频道本身不受影响。',
			'iptv.recentClear' => '清空最近观看',
			'iptv.recentClearTitle' => '清空最近观看？',
			'iptv.recentClearDesc' => '只删除本机的观看记录，收藏和频道本身不受影响。',
			'iptv.recentEmptyTitle' => '还没有看过的频道',
			'iptv.recentEmptyDescription' => '播放过的频道会出现在这里，方便快速回到上次看的内容。',
			'iptv.recentEarlier' => '更早',
			'iptv.favouritesTitle' => '收藏频道',
			'iptv.favouritesEmptyTitle' => '还没有收藏频道',
			'iptv.favouritesEmptyDescription' => '在频道列表里点收藏，频道会出现在这里。',
			'iptv.zapperTitle' => '换台',
			'iptv.shortcutOpenZapper' => '打开换台面板',
			'iptv.zapperOpen' => '换台面板',
			'iptv.zapperGroups' => '分组',
			'iptv.zapperChannels' => '频道',
			'iptv.zapperProgrammes' => '节目',
			'iptv.zapperEmptyGroup' => '这个分组没有频道',
			'iptv.lineCount' => ({required Object current, required Object total}) => '线路 ${current}/${total}',
			'iptv.aspectLabel' => '画面比例',
			'iptv.aspectAuto' => '默认',
			'iptv.aspect16x9' => '16:9',
			'iptv.aspect4x3' => '4:3',
			'iptv.aspectFill' => '铺满',
			'iptv.aspectZoom' => '裁剪',
			'iptv.digitHint' => '输入频道号跳转',
			'iptv.digitNoChannel' => ({required Object number}) => '没有频道号 ${number}',
			'iptv.reminderAction' => '预约',
			'iptv.reminderCancelAction' => '取消预约',
			'iptv.reminderSet' => ({required Object title}) => '已预约「${title}」',
			'iptv.reminderRemoved' => '已取消预约',
			'iptv.reminderStarted' => ({required Object title}) => '预约节目开始：${title}',
			'iptv.libraryTitle' => '频道库',
			'iptv.librarySummary' => ({required int playlists, required int channels}) => '${playlists} 个播放列表 · ${channels} 个频道',
			'iptv.recentRecords' => ({required int count}) => '${count} 条记录',
			'iptv.previousChannel' => '上一频道',
			'iptv.nextChannel' => '下一频道',
			'iptv.importPageTitle' => '导入来源',
			'iptv.importKindPlaylist' => '播放列表',
			'iptv.importKindGuide' => '节目单',
			'iptv.importStepSource' => '来源',
			'iptv.importStepPreview' => '预览',
			'iptv.importStepDone' => '完成',
			'iptv.importOriginLink' => '链接',
			'iptv.importOriginText' => '粘贴文本',
			'iptv.importOriginFile' => '本地文件',
			'iptv.importOriginScan' => '扫码推送',
			'iptv.importOriginXtream' => 'Xtream 账号',
			'iptv.importClipboardFound' => '剪贴板里有可用的链接或列表内容',
			'iptv.importClipboardUse' => '一键填入',
			'iptv.importScanHint' => '在手机上填写名称和地址，推送后会直接进入预览。',
			'iptv.importScanAction' => '在手机上填写',
			'iptv.importScanReceived' => '已收到推送，请检查下面的内容',
			'iptv.importXtreamServer' => '服务器地址',
			'iptv.importXtreamServerHint' => 'http://example.tv:8080',
			'iptv.importXtreamUser' => '用户名',
			'iptv.importXtreamPassword' => '密码',
			'iptv.importXtreamNote' => '登录后按订阅地址导入直播频道；密码会包含在生成的地址里。',
			'iptv.importXtreamAccountOk' => ({required Object date, required Object active, required Object max}) => '账号有效：到期 ${date}，同时播放 ${active}/${max}',
			'iptv.importXtreamAccountExpired' => ({required Object date}) => '订阅已到期（${date}）',
			'iptv.importXtreamAccountBad' => '服务器拒绝了这组账号密码',
			'iptv.importXtreamCheckFailed' => '无法连接面板，仍可尝试导入',
			'iptv.previewChannels' => '频道',
			'iptv.previewGroups' => '分组',
			'iptv.previewLines' => '多线路',
			'iptv.previewIssues' => '跳过行',
			'iptv.previewFormat' => '格式',
			'iptv.previewEncoding' => '编码',
			'iptv.previewCatchup' => '支持回看',
			'iptv.previewNoCatchup' => '无回看',
			'iptv.previewGuideFound' => ({required Object name}) => '发现节目单：${name}',
			'iptv.previewGuideAttach' => '同时添加这份节目单',
			'iptv.previewGroupPick' => '选择要显示的分组（不选的导入后隐藏，可随时恢复）',
			'iptv.previewGroupAll' => '全选',
			'iptv.previewGroupNone' => '全不选',
			'iptv.previewSamples' => '频道样例',
			'iptv.previewIssueList' => '跳过的行',
			'iptv.previewCopied' => '明细已复制',
			'iptv.previewGuideChannels' => ({required int channels, required int programmes}) => '${channels} 个频道台 · ${programmes} 条节目',
			'iptv.previewGuideWindow' => ({required Object start, required Object end}) => '覆盖 ${start} 至 ${end}',
			'iptv.previewGuideMatched' => ({required int count}) => '可匹配本库 ${count} 个频道',
			'iptv.previewGuideNoMatch' => '匹配不到本库的任何频道，建议换一份',
			'iptv.previewGuideStale' => ({required Object end}) => '这份节目单已停更：所有节目都停在 ${end} 之前，导入后也不会有当前节目',
			'iptv.previewUrlClash' => ({required Object name}) => '这个地址已经导入过，将更新“${name}”',
			'iptv.previewNameTaken' => ({required Object name}) => '名称“${name}”已被其他来源使用',
			'iptv.previewEncodingGbk' => 'GBK（已自动识别）',
			'iptv.previewEncodingUtf8' => 'UTF-8',
			'iptv.previewEncodingUtf16' => 'UTF-16',
			'iptv.resultImported' => '导入完成',
			'iptv.resultChannels' => ({required int count}) => '共 ${count} 个频道',
			'iptv.resultAdded' => ({required int count}) => '新增 ${count}',
			'iptv.resultUpdated' => ({required int count}) => '更新 ${count}',
			'iptv.resultRemoved' => ({required int count}) => '移除 ${count}',
			'iptv.resultSkipped' => ({required int count}) => '跳过 ${count} 行',
			'iptv.resultGuideAttached' => ({required Object name}) => '节目单“${name}”已挂接',
			'iptv.resultOpenChannels' => '查看频道',
			'iptv.resultImportAnother' => '继续导入',
			'iptv.resultCopyDetail' => '复制详情',
			'iptv.failureHttpStatus' => ({required int code}) => '服务器返回错误（HTTP ${code}）',
			'iptv.failureTimeout' => '连接超时，服务器没有及时响应',
			'iptv.failureUnreachable' => '无法连接服务器，请检查地址和网络',
			'iptv.failureTls' => '安全连接建立失败',
			'iptv.failureWebPage' => '返回的是网页而不是播放列表，请检查链接（GitHub 请用 raw 地址）',
			'iptv.failureGuideFile' => '这是节目单文件，请在“节目单”页签导入',
			'iptv.failureNoChannels' => '没有读到任何频道，请确认内容是 M3U/TXT 播放列表',
			'iptv.failureTruncated' => '内容不完整（下载被截断），请重试',
			'iptv.failureUnreadable' => '文件无法读取，或不是支持的文本编码',
			'iptv.failureNameTaken' => '该名称已被其他来源使用',
			'iptv.failureStorage' => '保存失败，请重试',
			'iptv.emptyStartTitle' => '开始使用 IPTV',
			'iptv.emptyStartDescription' => '添加一个推荐源即可开箱即看，或从地址、文件导入你自己的列表。',
			'iptv.emptyStartImportAction' => '导入来源',
			'iptv.importOriginLinkDesc' => 'M3U/TXT 订阅地址，可随时同步',
			'iptv.importOriginTextDesc' => '直接粘贴列表内容',
			'iptv.importOriginFileDesc' => '选择本机的 m3u/m3u8/txt 文件',
			'iptv.importOriginScanDesc' => '用手机填写地址并推送到这里',
			'iptv.importOriginXtreamDesc' => '用面板地址和账号导入直播频道',
			'iptv.importGuideOriginLinkDesc' => 'XMLTV/JSON 地址，可自动更新',
			'iptv.importGuideOriginFileDesc' => '选择本机的 xml/xml.gz/json 文件',
			'iptv.importLinkHint' => 'GitHub 页面链接会自动换成原始文件地址，并走你设置的 GitHub 加速。',
			'iptv.importFileFormats' => '支持 .m3u .m3u8 .txt；UTF-8、GBK、UTF-16 编码自动识别',
			'iptv.importGuideFileFormats' => '支持 .xml .xml.gz .json',
			'iptv.importFileAction' => '选择文件',
			'iptv.importPreviewAction' => '预览',
			'iptv.importCommitAction' => ({required int count}) => '导入 ${count} 个频道',
			'iptv.importCommitGuideAction' => '导入节目单',
			'iptv.importBackAction' => '返回修改',
			'iptv.importRetry' => '重试',
			'iptv.importDone' => '完成',
			'iptv.importSwitchToGuide' => '改为导入节目单',
			'iptv.importXtreamCheck' => '检查账号',
			'iptv.previewIdleTitle' => '先预览，再导入',
			'iptv.previewIdleBody' => '选择来源后点“预览”，会先列出将要导入的频道、分组和问题；确认后才写入频道库。',
			'iptv.previewReading' => '正在读取来源…',
			'iptv.previewWriting' => '正在导入…',
			'iptv.previewName' => '名称',
			'iptv.previewLinesCount' => ({required int count}) => '${count} 条线路',
			'iptv.previewMore' => ({required int count}) => '另有 ${count} 个频道',
			'iptv.nameClashReplace' => ({required Object name}) => '替换已有的“${name}”',
			'iptv.nameClashRename' => ({required Object name}) => '另存为“${name}”',
			'iptv.guideNameOf' => ({required Object name}) => '${name} 节目单',
			'iptv.sort' => '排序',
			'iptv.sortDefault' => '默认排序',
			'iptv.sortByName' => '按名称',
			'iptv.remindersTitle' => '节目提醒',
			'iptv.remindersEmpty' => '还没有节目提醒',
			'iptv.remindersEmptyDescription' => '在节目单里预订想看的节目，开播前会提醒你。',
			'iptv.recordedDuration' => ({required Object elapsed}) => '已录 ${elapsed}',
			'iptv.reminderMissed' => ({required Object title}) => '已错过「${title}」的预约（应用关闭期间）',
			'iptv.reminderMissedMany' => ({required int count}) => '${count} 个预约在应用关闭期间已错过',
			'iptv.reminderAlreadyStarted' => '节目已开播，不能预约',
			'iptv.reminderCapReached' => '预约已满，请先清理已播过的预约',
			'iptv.noChannelMatchDesc' => '换个关键词，或清除筛选再试。',
			'iptv.channelsEmptyTitle' => '还没有频道',
			'iptv.channelsEmptyDesc' => '导入一个频道源，频道就会出现在这里。',
			'multiview.layoutLabel' => '布局',
			'multiview.pickRoom' => '选择房间',
			'multiview.openRoom' => '进入直播间',
			'multiview.clearPane' => '清空这一格',
			'multiview.swapPane' => '交换格子',
			'multiview.swapHere' => '换到这格',
			'multiview.paneFailed' => '这一格无法播放',
			'multiview.paneNoCapability' => '该站点不支持播放',
			'multiview.paneNothingToPlay' => '这个房间没有可播放的内容',
			'multiview.retryPane' => '重试这一格',
			'multiview.pickerTitle' => ({required Object index}) => '为第 ${index} 格选择房间',
			'multiview.pickerEmptyTitle' => '还没有关注的房间',
			'multiview.pickerEmptyHint' => '先到直播间点关注，再回到这里挑选，房间会出现在列表里。',
			'multiview.alreadyShown' => ({required Object index}) => '已在第 ${index} 格',
			'multiview.shownIn' => ({required Object index}) => '第 ${index} 格',
			'multiview.panePaused' => '已暂停',
			'multiview.paneQuality' => '画质',
			'multiview.pausePane' => '暂停这一格',
			'multiview.playPane' => '播放这一格',
			'multiview.pauseAll' => '全部暂停',
			'multiview.resumeAll' => '全部继续',
			'multiview.muteAll' => '全部静音',
			'multiview.unmuteAll' => '取消全部静音',
			'multiview.qualityFailed' => '画质切换失败',
			'multiview.pickerSearch' => '搜索关注或历史房间…',
			'multiview.pickerHint' => '点直播间放进这一格',
			'multiview.pickerTabFollows' => '关注',
			'multiview.pickerTabHistory' => '历史记录',
			'multiview.pickerSearchShort' => '搜索主播或标题',
			'multiview.panePicking' => '正在为这一格选台',
			'multiview.wallFailed' => '无法读取多画面记录',
			'multiview.pickerNoMatch' => '没有匹配的房间',
			'multiview.searchHint' => '搜索直播间添加到当前格子',
			'multiview.addRoom' => '添加直播间',
			'multiview.wallFull' => '格子已满，先关闭一格再添加',
			'multiview.wallSaveFailed' => '墙的改动没有保存，请重试',
			'multiview.audibleFocus' => '有声格子',
			'multiview.setAudible' => '设为有声',
			'multiview.danmakuHint' => '弹幕显示在有声的格子上',
			'multiview.restoreAskTitle' => '恢复上次的画面墙？',
			'multiview.restoreAskBody' => ({required Object count}) => '保存了 ${count} 个画面，现在重新连接。',
			'multiview.restoreAccept' => '恢复',
			'multiview.restoreDecline' => '空白墙',
			'multiview.layoutAuto' => '智能网格',
			'multiview.layoutSingle' => '1×1',
			'multiview.layoutDual' => '1×2',
			'multiview.layoutQuad' => '2×2',
			'multiview.layoutFocus' => '1+3 主副',
			'multiview.layoutSix' => '2×3 六画',
			'multiview.layoutFocusSix' => '1+5 主副',
			'multiview.layoutNine' => '3×3 九画',
			'multiview.layoutStrip' => '1×4 长条',
			'multiview.pickerPanelTitle' => '添加直播间',
			'multiview.pickerQuickHint' => '点卡片即加入/移出，桌面端可拖拽到指定格或互换',
			'multiview.pickerTabPopular' => '热门',
			'multiview.pickerTabSearch' => '搜索',
			'multiview.pickerLiveOnly' => '仅看开播',
			'multiview.pickerFillLiveFollows' => '一键填满开播关注',
			'multiview.pickerFillAdded' => ({required int count}) => '已填入 ${count} 个开播直播间',
			'multiview.pickerNoLiveFollows' => '当前没有可填入的开播关注',
			'multiview.pickerFillAllOnWall' => '开播关注都已在墙上',
			'multiview.pickerRefreshFollows' => '刷新关注',
			'multiview.pickerSearchAll' => '搜全平台',
			'multiview.pickerSearchPrompt' => '搜主播/标题，或粘贴链接 / 平台:房间号',
			'multiview.pickerDirectAdd' => ({required Object target}) => '直达加入 ${target}',
			'multiview.pickerDirectAdded' => ({required Object target}) => '已加入 ${target}',
			'multiview.pickerDirectUnsupported' => '未能识别该链接或平台',
			'multiview.pickerUpgradedLayout' => ({required int panes}) => '已自动扩展为 ${panes} 格布局',
			'multiview.pickerShowPanel' => '打开选房栏',
			'multiview.pickerHidePanel' => '收起选房栏',
			'multiview.clearAll' => '清空全部',
			'multiview.clearAllTitle' => '清空全部画面？',
			'multiview.clearAllBody' => ({required int count}) => '将关闭当前 ${count} 个画面，可随时重新添加。',
			'multiview.shrinkLayoutTitle' => '缩小布局将关闭画面？',
			'multiview.shrinkLayoutBody' => ({required int count}) => '新布局放不下的 ${count} 路直播会被关闭，并从保存的画墙中移除。',
			'multiview.shrinkLayoutConfirm' => '缩小并关闭',
			'multiview.retryAll' => '重载全部',
			'multiview.immersiveEnter' => '沉浸画墙',
			'multiview.immersiveExit' => '退出沉浸',
			'multiview.autoLowQuality' => '多路节能画质',
			'multiview.autoLowQualityHint' => '5 路及以上时非有声格自动降清',
			'multiview.replacePane' => '替换此格',
			'multiview.promotePane' => '设为主画面',
			'multiview.emptyWallTitle' => '开始组建多画面墙',
			'multiview.emptyWallSubtitle' => '支持最多 9 路同屏观看，一键导入开播关注或搜索直加',
			'multiview.emptySlotDragHint' => '点击或拖入直播间',
			'multiview.liveFollowsCount' => ({required int count}) => '${count} 位关注正在开播',
			'multiview.donePicking' => '完成',
			'music.title' => '音乐',
			'music.search' => '搜索',
			'music.discoverTitle' => '发现好音乐',
			'music.discoverSubtitle' => '从热门歌单、权威榜单和你的音乐收藏开始。',
			'music.discoverFavourites' => '我喜欢',
			'music.discoverLocal' => '本地音乐',
			'music.discoverDownloads' => '下载管理',
			'music.discoverSonglists' => '精选歌单',
			'music.discoverCharts' => '排行榜',
			'music.discoverPlaylists' => '精选好歌',
			'music.discoverPlaylistsSubtitle' => '当前音源的热门歌单，点开即可查看完整歌曲。',
			'music.discoverPlaylistsEmpty' => '当前音源暂无精选歌单。',
			'music.discoverChartsEmpty' => '当前音源暂无上榜歌曲。',
			'music.discoverChartsSubtitle' => '一眼掌握正在流行的声音。',
			'music.discoverContinue' => '继续聆听',
			'music.discoverContinueSubtitle' => '回到你最近听过的歌。',
			'music.playlistsEmptyTitle' => '歌单还在路上',
			'music.playlistsEmptyDescription' => '整理与收藏的歌单会出现在这里。',
			'music.chartsEmptyTitle' => '榜单还在路上',
			'music.chartsEmptyDescription' => '来自各音乐源的热门榜单会出现在这里。',
			'music.deeplinkInvalidLink' => '无法识别的链接',
			'music.deeplinkBadPayload' => '链接里的数据无法识别',
			'music.deeplinkUnknownSource' => ({required Object source}) => '未知的音乐源：${source}',
			'music.deeplinkNoMatch' => ({required Object query}) => '没有找到与「${query}」匹配的歌曲',
			'music.deeplinkSonglistOpenUnsupported' => '暂不支持从链接打开歌单页',
			'music.deeplinkSourceNoSonglists' => '该音源不提供歌单',
			'music.deeplinkSonglistEmpty' => '这个歌单还没有歌曲',
			'music.settingsPlayback' => '音源与播放',
			'music.settingsList' => '列表',
			'music.settingsInterface' => '界面设置',
			'music.uiBlurredBackdrop' => '播放页模糊背景',
			'music.uiBlurredBackdropDesc' => '播放详情页以当前歌曲的封面放大模糊作为背景',
			'music.playerMode' => '默认播放器模式',
			'music.playerModeDesc' => '播放页打开时舞台的样子：封面卡片，或只让歌词占满舞台；播放页里可以随时切换。',
			'music.playerModeSwitch' => '播放器模式',
			'music.playerModeStandard' => '标准',
			'music.playerModeCover' => '封面',
			'music.playerModeLyrics' => '歌词',
			'music.uiSpectrum' => '播放频谱',
			'music.uiSpectrumDesc' => '播放详情页舞台上的实时频谱',
			'music.uiSpectrumStyle' => '频谱样式',
			'music.uiSpectrumStyleDesc' => '柱状、圆形或波形；暂停、静音或没有声音时静止',
			'music.spectrumStyleBars' => '柱状',
			'music.spectrumStyleCircle' => '圆形',
			'music.spectrumStyleWave' => '波形',
			'music.uiReset' => '恢复默认显示',
			'music.uiResetDesc' => '重新显示上面关闭的全部界面元素',
			'music.searchTypeGroup' => '搜索类型',
			'music.searchTypeSongs' => '歌曲',
			'music.searchTypeAlbums' => '专辑',
			'music.searchTypeArtists' => '艺人',
			'music.searchTypeSonglists' => '歌单',
			'music.searchSourceAll' => '全部音源',
			'music.searchSourceMenu' => '音源',
			'music.sourceNameType' => '音源名显示',
			'music.sourceNameTypeDesc' => '列表里的平台叫什么：别名是参考应用的化名，原名是平台自己的名字。',
			'music.sourceNameTypeAlias' => '别名',
			'music.sourceNameTypeReal' => '原名',
			'music.sourceAliasAll' => '聚合大会',
			'music.sourceAliasKw' => '小蜗音乐',
			'music.sourceAliasKg' => '小枸音乐',
			'music.sourceAliasTx' => '小秋音乐',
			'music.sourceAliasWy' => '小芸音乐',
			'music.sourceAliasMg' => '小蜜音乐',
			'music.playlistHotTags' => '热门',
			'music.plazaFilterSorts' => '排序',
			'music.plazaFilterGroups' => '分类',
			'music.plazaFilterTags' => '标签',
			'music.sortRecommend' => '推荐',
			'music.sortHot' => '最热',
			'music.sortNew' => '最新',
			'music.sortHotCollect' => '热藏',
			'music.sortRise' => '飙升',
			'music.openPlaylistTitle' => '打开歌单',
			'music.openPlaylistHint' => '歌单链接或 ID',
			'music.openPlaylistTip' => '仅支持当前音源的链接或 ID；粘贴内容会先解析成歌单 ID 再打开。',
			'music.playlistUpdateOnline' => '更新在线歌单',
			'music.duplicateListTip' => ({required Object name}) => '你之前已收藏过「${name}」，是否拉取最新并覆盖里面的歌曲？',
			'music.onlineUpdatedToast' => ({required Object name, required Object count}) => '已更新「${name}」：${count} 首。',
			'music.onlineUpdateFailed' => '更新失败，请稍后再试。',
			'music.boardCollect' => '收藏榜单',
			'music.selectionReposition' => '调整位置',
			'music.repositionTitle' => ({required Object count}) => '将已选的 ${count} 首歌曲的位置调整到：',
			'music.repositionHint' => '请输入要调整到第几个位置',
			'music.selectionMoveTo' => '移动到',
			'music.moveDoneCount' => ({required Object count, required Object name}) => '已移动 ${count} 首到「${name}」。',
			'music.songlistSearchUnsupported' => '暂不支持歌单搜索',
			'music.defaultSource' => '默认音源',
			'music.defaultSourceDesc' => '歌曲从哪个音源获取；自定义源脚本负责解析播放地址。',
			'music.quality' => '播放品质',
			'music.qualityDesc' => '向音源请求的音质；音源没有这一档时会给出它能提供的最高档。',
			'music.qualityServedHere' => '本首实际',
			'music.qualityDowngraded' => '本首降到这档',
			'music.qualityNotInSong' => '本首没有',
			'music.qualityNextTip' => '换档从下一首起生效。',
			'music.audioOutput' => '输出设备',
			'music.audioOutputDesc' => '选择音乐的播放输出设备。',
			'music.qualityStandard' => '128K',
			'music.qualityHigh' => '320K',
			'music.qualityLossless' => '无损',
			'music.qualityHiRes' => 'Hi-Res 无损',
			'music.badgeHiRes' => 'Hi-Res',
			'music.skipOnError' => '出错自动跳过',
			'music.skipOnErrorDesc' => '某个音源取不到地址时换下一个，而不是停下。',
			'music.playbackFailedTitle' => '歌曲无法播放',
			'music.autoplay' => '启动时自动续播',
			'music.autoplayDesc' => '启动应用后接续上次的播放队列，并从上次进度继续播放。',
			'music.rememberProgress' => '记住播放进度',
			'music.rememberProgressDesc' => '再次打开同一首歌时，从上一次停止的位置继续。',
			'music.autoCleanPlayedList' => '自动清空已播列表',
			'music.autoCleanPlayedListDesc' => '点击与播放列表相同的列表切歌时清空已播放列表，随机模式下列表内所有歌曲会重新参与随机。',
			'music.addToTop' => '新歌加到列表顶部',
			'music.addToTopDesc' => '关闭时新歌排在列表末尾。',
			'music.showSource' => '列表显示音源',
			'music.showSourceDesc' => '在歌曲行旁标出它来自哪个音源。',
			'music.playbackReset' => '恢复默认',
			'music.playbackResetDesc' => '自动选源、128K、出错跳过、新歌排在顶部。',
			'music.sourcesSection' => '自定义源',
			'music.sourcesImportText' => '粘贴脚本导入',
			'music.sourcesImportTextDesc' => '把 lx-music 自定义源脚本的全文粘贴进来。',
			'music.sourcesImportUrl' => '从链接导入',
			'music.sourcesImportUrlDesc' => '下载链接指向的 .js 内容并导入。',
			'music.importTitle' => '导入自定义源',
			'music.importScriptHint' => '在此粘贴脚本全文…',
			'music.importUrlHint' => 'https://…/source.js',
			'music.importMissing' => '先粘贴脚本或填写链接。',
			'music.importUrlInvalid' => '这不是有效的 http(s) 链接。',
			'music.importNotASource' => '这段内容不是 lx-music 自定义源：脚本开头没有带 @name 的头注释。',
			'music.importDuplicate' => '脚本内容与已导入的音源相同，无需重复导入。',
			'music.importLimit' => ({required Object count}) => '最多导入 ${count} 个自定义源，先移除一个再试。',
			'music.importDownloadFailed' => ({required Object error}) => '脚本下载失败：${error}',
			'music.importDone' => ({required Object name}) => '已导入「${name}」',
			'music.importUpdated' => ({required Object name}) => '已更新「${name}」',
			'music.sourcesEmpty' => '还没有自定义源',
			'music.sourcesEmptyDesc' => '导入 lx-music 自定义源脚本后，它会出现在这里。',
			'music.sourceNoDescription' => '脚本没有提供说明。',
			'music.sourceDisabled' => '已停用',
			'music.sourceDelete' => '移除源',
			'music.sourceDeleteTitle' => ({required Object name}) => '移除「${name}」？',
			'music.sourceDeleteDesc' => '脚本会一并删除；重新导入即可恢复。',
			'music.sourceDeleted' => ({required Object name}) => '已移除「${name}」',
			'music.sourcesCount' => ({required Object count}) => '共导入 ${count} 个',
			'music.sourcesReload' => '重新加载脚本',
			'music.sourcesReloadDesc' => '重新初始化所有已导入的 lx 脚本。',
			'music.sourcesReloaded' => ({required Object count}) => '已加载 ${count} 个脚本',
			'music.sourcesReloadedErrors' => ({required Object count}) => '有 ${count} 个脚本加载失败',
			'music.searchHint' => '搜索歌曲、歌手或专辑…',
			'music.searchIdleTitle' => '搜一首歌',
			'music.searchIdleDescription' => '输入歌名、歌手或专辑，按回车开始搜索。',
			'music.playerIdleTitle' => '还没有播放的歌曲',
			'music.playerIdleDescription' => '从列表或搜索里选一首歌开始。',
			'music.noResultsTitle' => '没有找到歌曲',
			'music.noResultsAlbumsTitle' => '没有找到专辑',
			'music.noResultsArtistsTitle' => '没有找到艺人',
			'music.noResultsDescription' => '换个关键词试试。',
			'music.searchFailed' => '搜索失败',
			'music.songsCount' => ({required Object count}) => '${count} 首',
			'music.playsCount' => ({required Object count}) => '${count}次播放',
			'music.next' => '下一首',
			'music.previous' => '上一首',
			'music.modeList' => '顺序播放',
			'music.modeListLoop' => '列表循环',
			'music.modeSingleLoop' => '单曲循环',
			'music.modeRandom' => '随机播放',
			'music.favourite' => '收藏歌曲',
			'music.unfavourite' => '取消收藏',
			'music.mineFavourites' => '收藏',
			'music.mineRecent' => '最近播放',
			'music.mineEmptyTitle' => '还没有歌曲',
			'music.mineEmptyDescription' => '收藏或播放过的歌曲会出现在这里。',
			_ => null,
		} ?? switch (path) {
			'music.removeSong' => '移除',
			'music.chartsFailed' => '榜单加载失败',
			'music.queueEmpty' => '队列为空',
			'music.queueTitle' => '播放队列',
			'music.queueUpNext' => '接下来播放',
			'music.queuePlayed' => '已播放',
			'music.queueShowMore' => ({required Object count}) => '显示更多（还有 ${count} 首）',
			'music.queueMissingFile' => '文件丢失',
			'music.queueUnplayable' => '无法播放',
			'music.nowPlaying' => '正在播放',
			'music.stagePanels' => '播放面板',
			'music.lyrics' => '歌词',
			'music.lyricsEmpty' => '这首歌还没有歌词。',
			'music.lyricLoadFailed' => ({required Object error}) => '歌词加载失败：${error}',
			'music.openPlayer' => '打开播放页',
			'music.loadMore' => '加载更多',
			'music.clearRecent' => '清空最近播放',
			'music.recentEmpty' => '还没有播放记录',
			'music.recentEmptyDescription' => '去发现页或排行榜找点歌听。',
			'music.favouriteEmptyTitle' => '还没有喜欢的歌曲',
			'music.favouriteEmptyDescription' => '点一首歌旁边的心，它就会出现在这里。',
			'music.goDiscover' => '去发现页',
			'music.quickDaily' => '每日推荐',
			'music.quickRadio' => '私人电台',
			'music.quickToplists' => '排行榜',
			'music.quickNewAlbums' => '新碟上架',
			'music.quickPlaza' => '歌单广场',
			'music.playCount' => ({required Object count}) => '${count} 次播放',
			'music.discoverBannerOpen' => '查看',
			'music.discoverBannerSlide' => ({required Object count}) => '第 ${count} 张',
			'music.moreActions' => '更多操作',
			'music.playNext' => '下一首播放',
			'music.addToPlaylist' => '加入歌单',
			'music.download' => '下载',
			'music.songDetails' => '歌曲详情',
			'music.copySongName' => '复制歌名',
			'music.copiedSongName' => '已复制歌名',
			'music.songTableTitle' => '标题',
			'music.songTableAlbum' => '专辑',
			'music.songTableDuration' => '时长',
			'music.songAlbumUnknown' => '未知专辑',
			'music.songDetailTitle' => '歌名',
			'music.songDetailArtist' => '歌手',
			'music.songDetailAlbum' => '专辑',
			'music.songDetailDuration' => '时长',
			'music.songDetailQualities' => '可播档位',
			'music.songDetailSource' => '来源',
			'music.songDetailPath' => '文件',
			'music.songDetailEmpty' => '—',
			'music.albumPageTitle' => '专辑',
			'music.artistPageTitle' => '歌手',
			'music.viewAlbum' => '查看专辑',
			'music.viewArtist' => '查看歌手',
			'music.albumUnsupported' => '该来源不支持专辑浏览',
			'music.artistUnsupported' => '该来源不支持歌手浏览',
			'music.browseUnsupportedHint' => ({required Object source}) => '「${source}」没有提供这个页面需要的数据。',
			'music.albumLoadFailed' => '专辑加载失败',
			'music.artistLoadFailed' => '歌手加载失败',
			'music.albumEmptyTitle' => '这张专辑没有可播放的歌曲',
			'music.albumEmptyDescription' => '平台给出了专辑信息，但没有可播放的曲目。',
			'music.artistEmptyTitle' => '没有找到这位歌手',
			'music.artistEmptyDescription' => '平台没有给出这位歌手的歌曲或专辑。',
			'music.artistSongsEmpty' => '没有找到这位歌手的歌曲',
			'music.relatedArtists' => '相似歌手',
			'music.similarTracks' => '相似歌曲',
			'music.similarPageTitle' => '相似歌曲',
			'music.similarListHead' => '相似歌曲',
			'music.similarLoadFailed' => '相似歌曲加载失败',
			'music.similarEmptyTitle' => '没有找到相似的歌曲',
			'music.similarEmptyDescription' => '平台没有给出与这首相近的歌曲。',
			'music.dedupeTitle' => '重复歌曲',
			'music.dedupeEntry' => '查重',
			'music.dedupeEmptyTitle' => '没有发现重复的歌曲',
			'music.dedupeEmptyDescription' => '收藏和歌单里没有同一首歌出现两次。',
			'music.dedupeRemove' => '移除',
			'music.dedupeKeepFirst' => ({required Object count}) => '保留第一条，移除其余 ${count} 首',
			'music.lockScreenSection' => '锁屏',
			'music.lockScreenLyrics' => '锁屏歌词',
			'music.lockScreenLyricsDesc' => '在 iPhone 的锁屏与灵动岛上跟随歌词（iOS 16.1+）。',
			'music.albumsCount' => ({required Object count}) => '${count} 张专辑',
			'music.dislike' => '不喜欢',
			'music.undislike' => '取消不喜欢',
			'music.disliked' => '已加入不喜欢规则，以后自动跳过',
			'music.undisliked' => '已取消不喜欢',
			'music.dislikeRules' => ({required Object count}) => '不喜欢规则 · ${count} 条',
			'music.dislikeSection' => '歌曲屏蔽',
			'music.settingsReset' => '重置',
			'music.dislikeRulesDesc' => '这些歌曲出现在播放队列里时会自动跳过。',
			'music.dislikeRulesClear' => '清除规则',
			'music.dislikeRulesClearTitle' => '清空不喜欢规则？',
			'music.dislikeRulesClearBody' => '全部不喜欢规则将被移除，此操作无法撤销。',
			'music.dislikeRulesCleared' => '已清除不喜欢规则',
			'music.downloadAll' => '全部下载',
			'music.downloadAllQueued' => ({required Object count}) => '已加入 ${count} 首到下载队列',
			'music.moveUp' => '上移',
			'music.moveDown' => '下移',
			'music.playAll' => '全部播放',
			'music.searchHistory' => '最近搜索',
			'music.searchHistoryClear' => '清空',
			'music.searchHistoryRemove' => '删除这条搜索',
			'music.searchHot' => '热门搜索',
			'music.searchHotDesc' => '搜索页为空时显示音源提供的热门搜索词。',
			'music.playlistCreate' => '新建歌单',
			'music.playlistCreateTitle' => '新建歌单',
			'music.playlistImportDefaultName' => '导入歌单',
			'music.playlistAddLocal' => '添加本地歌曲',
			'music.playlistAddLocalDesc' => '选择歌曲文件',
			'music.playlistAddLocalDone' => ({required Object count}) => '已添加 ${count} 首歌曲',
			'music.playlistAddLocalNone' => '所选歌曲都已在列表中',
			'music.playlistName' => '歌单名称',
			'music.playlistNameHint' => '给歌单起个名字',
			'music.playlistRename' => '重命名',
			'music.playlistRenameTitle' => '重命名歌单',
			'music.playlistDelete' => '删除歌单',
			'music.playlistDeleteTitle' => ({required Object name}) => '删除「${name}」？',
			'music.playlistDeleteDesc' => '歌单会从列表里移除，歌曲本身不会删除。',
			'music.playlistClear' => '清空歌单',
			'music.playlistEmptyTitle' => '歌单还是空的',
			'music.playlistEmptyDescription' => '在歌曲行的「更多」里把歌加进来。',
			'music.playlistAdded' => ({required Object name}) => '已加入「${name}」',
			'music.playlistAddedCount' => ({required Object count, required Object name}) => '已加入 ${count} 首到「${name}」',
			'music.playlistAlreadyIn' => ({required Object name}) => '「${name}」里已经有这首歌',
			'music.playlistsCount' => ({required Object count}) => '${count} 个歌单',
			'music.playlistImport' => '导入歌单',
			'music.playlistImportDone' => ({required Object name}) => '已导入「${name}」',
			'music.playlistImportFailed' => ({required Object error}) => '导入失败：${error}',
			'music.playlistImportLxmcConfirm' => '备份文件中列表与现有列表 ID 相同时，现有列表内歌曲将会被覆盖，是否要继续？',
			'music.playlistImportLxmcDone' => ({required Object lists, required Object songs}) => '已导入 ${lists} 个列表、${songs} 首歌曲',
			'music.playlistImportLxmcUnsupported' => '不是可导入的 lx-music 列表备份',
			'music.playlistExport' => '导出歌单',
			'music.playlistExportDone' => ({required Object path}) => '已导出到 ${path}',
			'music.playlistExportFailed' => ({required Object error}) => '导出失败：${error}',
			'music.playlistSort' => '排序',
			'music.sortByTitle' => '按歌名',
			'music.sortByArtist' => '按歌手',
			'music.sortByAlbum' => '按专辑',
			'music.sortByDuration' => '按时长',
			'music.sortByShuffle' => '随机排序',
			'music.selectionStart' => '选择',
			'music.selectionCancel' => '取消选择',
			'music.selectionCount' => ({required Object count}) => '已选 ${count} 首',
			'music.selectionAll' => '全选',
			'music.selectionSingle' => '单选',
			'music.selectionRange' => '区间',
			'music.selectionClear' => '取消全选',
			'music.selectionDownload' => '下载',
			'music.selectionRemove' => '移除',
			'music.selectionRemoveConfirmDesc' => '所选歌曲将从该歌单移除，歌单本身保留。',
			'music.selectionRemoveConfirmTitle' => ({required Object count}) => '移除 ${count} 首歌曲？',
			'music.selectionRemoveDone' => ({required Object count}) => '已移除 ${count} 首',
			'music.downloadFilterEmpty' => '这一类还没有任务',
			'music.downloadFilterEmptyDesc' => '换一个筛选，或先在歌曲行的「更多」里下载。',
			'music.downloadDuplicate' => '这首歌已经在下载队列里',
			'music.downloadUnsupported' => '这首歌没有可下载的音源（本地文件或当前音源未覆盖）',
			'music.downloadFailed' => ({required Object error}) => '下载失败：${error}',
			'music.downloadDirectory' => '下载目录',
			'music.downloadBehaviour' => '下载行为',
			'music.downloadNaming' => '文件与命名',
			'music.downloadTags' => '标签与歌词',
			'music.downloadDirectoryDefault' => '使用默认目录',
			'music.downloadDirectoryDefaultDesc' => '回到应用默认的下载文件夹。',
			'music.downloadDirectoryUpdated' => '下载目录已更新',
			'music.downloadDirectoryFailed' => '无法写入这个目录',
			'music.downloadUseOtherSource' => '自动换源下载',
			'music.downloadUseOtherSourceDesc' => '当无法从歌曲的原始来源下载时，尝试切换到其他来源下载。注：此功能不 100% 保证换源后的歌曲版本与原版一致。',
			'music.downloadType' => '下载格式',
			'music.downloadTypeDesc' => '原格式会尽量保留音源容器；转码需要 ffmpeg。',
			'music.downloadTypeOriginal' => '原格式',
			'music.downloadTypeMp3' => 'MP3',
			'music.downloadTypeM4a' => 'M4A',
			'music.downloadTypeFlac' => 'FLAC',
			'music.downloadTypeOgg' => 'OGG',
			'music.downloadTypeWav' => 'WAV',
			'music.downloadPattern' => '文件名格式',
			'music.downloadPatternHint' => '占位符（花括号）：title、artist、album、quality、source、list、index。',
			'music.downloadPatternEdit' => '编辑',
			'music.downloadEmbedCover' => '嵌入封面',
			'music.downloadEmbedCoverDesc' => '把歌曲封面写入音频标签。',
			'music.downloadEmbedLyric' => '嵌入歌词',
			'music.downloadEmbedLyricDesc' => '把歌词写入音频标签，随文件一起播放。',
			'music.downloadIncludeTranslation' => '歌词包含翻译',
			'music.downloadIncludeTranslationDesc' => '下载的歌词文件与内嵌歌词一并写入翻译。',
			'music.downloadIncludeRomanization' => '歌词包含音译',
			'music.downloadIncludeRomanizationDesc' => '下载的歌词文件与内嵌歌词一并写入音译。',
			'music.downloadWriteLyric' => '保存歌词文件',
			'music.downloadWriteLyricDesc' => '在音频文件旁写一个同名 .lrc。',
			'music.downloadSkipExisting' => '跳过已存在文件',
			'music.downloadSkipExistingDesc' => '目标文件已存在时不再下载。',
			'music.downloadGroupByList' => '按歌单分文件夹',
			'music.downloadGroupByListDesc' => '从歌单下载时，文件保存到以歌单命名的子文件夹。',
			'music.downloadStatusQueued' => '排队中',
			'music.downloadStatusProcessing' => '写入标签',
			'music.downloadStatusSkipped' => '已跳过',
			'music.downloadProgress' => '下载进度',
			'music.downloadDeleteFileBody' => '音频文件会随这条记录一并删除，此操作无法撤销。',
			'music.downloadResume' => '继续',
			'music.downloadPause' => '暂停',
			'music.downloadsEmptyDescription' => '在歌曲行的「更多」里下载，文件会出现在这里。',
			'music.localAddFolder' => '添加文件夹',
			'music.localHint' => '下载的歌会自己扫进来；添加本机音乐文件夹后，它们和在线歌曲一样能播。',
			'music.localFiles' => ({required Object count}) => '${count} 个文件',
			'music.localRescan' => '重新扫描',
			'music.localFolders' => '音乐文件夹',
			'music.localRemoveFolder' => '移除文件夹',
			'music.localRemoveFolderDesc' => '将该文件夹从本地音乐中移除？文件夹里的文件不会被删除。',
			'music.localFailed' => '扫描失败',
			'music.localEmptyTitle' => '还没有本地音乐',
			'music.localEmptyDescription' => '下载的歌会自己进到这个列表；要放本机已有的文件，添加一个存放音频的文件夹。',
			'music.localFolderFailed' => ({required Object error}) => '无法添加文件夹：${error}',
			'music.playbackRate' => '播放速度',
			'music.preservesPitch' => '音调补偿',
			'music.transitionFade' => '切换淡入淡出',
			'music.transitionFadeDesc' => '歌曲切换时旧歌淡出、新歌淡入；暂停与恢复各带一次短促的呼吸。关闭则硬切。',
			'music.fadeOff' => '关闭',
			'music.fadeSeconds' => ({required Object count}) => '${count} 秒',
			'music.loudnessNormalize' => '响度归一',
			'music.loudnessNormalizeDesc' => '自动拉平歌曲之间的响度差异，安静的歌不必手动调大音量。与音效开关相互独立。',
			'music.sleepTimer' => '睡眠定时',
			'music.sleepOff' => '关闭',
			'music.sleepMinutes' => ({required Object count}) => '${count} 分钟',
			'music.sleepAfterCurrent' => '播完当前歌曲',
			'music.sleepRemaining' => ({required Object value}) => '${value} 后暂停',
			'music.lyricOffset' => '歌词延迟',
			'music.lyricOffsetDesc' => '正值让歌词更晚出现。',
			'music.lyricOffsetReset' => '不偏移',
			'music.lyricTranslation' => '显示翻译',
			'music.lyricContent' => '歌词内容',
			'music.lyricDisplay' => '歌词显示',
			'music.lyricTiming' => '时间轴',
			'music.lyricTranslationDesc' => '歌词带翻译时一并显示。',
			'music.lyricRomanization' => '显示音译',
			'music.lyricRomanizationDesc' => '歌词带音译或罗马音时一并显示。',
			'music.lyricSwapSecondary' => '翻译/音译顺序',
			'music.lyricSwapSecondaryDesc' => '交换翻译与音译在歌词行中的先后顺序。',
			'music.lyricTraditionalize' => '简体转繁体',
			'music.lyricTraditionalizeDesc' => '把歌词文本改写为繁体中文。',
			'music.lyricWordTimed' => '逐字歌词',
			'music.lyricWordTimedDesc' => '平台提供逐字时间轴时按字高亮演唱。',
			'music.lyricFontScale' => '歌词字号',
			'music.lyricFontScaleDesc' => '歌词面板的缩放比例（100%–200%）。',
			'music.lyricPreviewHint' => '示例：下面的改动会立即反映在这三行里。',
			'music.lyricSampleLine1' => '夜色漫过窗台',
			'music.lyricSampleLine2' => '我把耳机戴好',
			'music.lyricSampleLine3' => '让这一首歌把世界放慢',
			'music.lyricSampleLine4' => '听见风穿过安静的夜',
			'music.lyricSampleTranslation1' => 'The night spills over the windowsill',
			'music.lyricSampleTranslation2' => 'I put my headphones on',
			'music.lyricSampleTranslation3' => 'Let this song slow down the world',
			'music.lyricSampleTranslation4' => 'Hearing the breeze drift through the quiet night',
			'music.lyricSampleRomanization1' => 'yè sè màn guò chuāng tái',
			'music.lyricSampleRomanization2' => 'wǒ bǎ ěr jī dài hǎo',
			'music.lyricSampleRomanization3' => 'ràng zhè yī shǒu gē bǎ shì jiè fàng màn',
			'music.lyricSampleRomanization4' => 'tīng jiàn fēng chuān guò ān jìng de yè',
			'music.lyricFontSmaller' => '缩小字号',
			'music.lyricFontLarger' => '放大字号',
			'music.lyricFontReset' => '重置字号',
			'music.lyricAlignment' => '歌词对齐',
			'music.lyricAlignmentDesc' => '歌词在面板内的对齐方式。',
			'music.lyricZoomActive' => '放大当前行',
			'music.lyricZoomActiveDesc' => '正在唱的一句歌词略大，便于跟唱。',
			'music.lyricProgress' => '显示播放进度',
			'music.lyricProgressDesc' => '在歌词面板上方显示歌曲的播放进度。',
			'music.lyricDragSeek' => '拖拽歌词调整进度',
			'music.lyricDragSeekDesc' => '拖动歌词面板选句，三秒无操作回到当前句。',
			'music.lyricScrubPlay' => '从此句播放',
			'music.lyricStyle' => '歌词风格',
			'music.lyricStyleDesc' => '切换歌词排版、逐字流光与行切换过渡动效。',
			'music.lyricStyleAppleMusic' => '果味流光',
			'music.lyricStyleAurora' => '极光流韵',
			'music.lyricStyleCascade' => '灵动层叠',
			'music.lyricStyleMoss' => '经典素雅',
			'music.lyricStyleCinema' => '影院字幕',
			'music.lyricBlur' => '歌词景深模糊',
			'music.lyricBlurDesc' => '开启时非当前行按距离柔和虚化；关闭时改为淡出渐隐，每行都保持锐利。',
			'music.desktopLyrics' => '桌面歌词',
			'music.desktopLyricsOn' => '桌面歌词已开启',
			'music.desktopLyricsOff' => '桌面歌词已关闭',
			'music.desktopLyricsUnavailable' => '当前平台没有桌面歌词窗口或未授权',
			'music.desktopLyricPreviewHint' => '示例：桌面歌词会按下面的样式显示。',
			'music.desktopLyricEnableDesc' => '在桌面上悬浮显示当前歌词；关闭后保留下面的样式。',
			'music.desktopLyricLock' => '锁定歌词',
			'music.desktopLyricLockDesc' => '锁定后鼠标点击穿过歌词窗口，不会挡住下面的程序。',
			'music.desktopLyricStyleSection' => '样式',
			'music.desktopLyricLayoutSection' => '布局',
			'music.desktopLyricShow' => '显示与锁定',
			'music.desktopLyricFontSize' => '字号',
			'music.desktopLyricFontSizeDesc' => '桌面歌词的字体大小。',
			'music.desktopLyricOpacity' => '不透明度',
			'music.desktopLyricOpacityDesc' => '桌面歌词窗口的整体不透明度。',
			'music.desktopLyricTextColor' => '文字颜色',
			'music.desktopLyricTextColorDesc' => '桌面歌词的主文字颜色。',
			'music.desktopLyricStrokeColor' => '描边颜色',
			'music.desktopLyricStrokeColorDesc' => '文字描边的颜色；描边宽度为 0 时不起作用。',
			'music.desktopLyricStrokeWidth' => '描边宽度',
			'music.desktopLyricStrokeWidthDesc' => '文字描边的粗细，0 表示不描边。',
			'music.desktopLyricLineGap' => '歌词间距',
			'music.desktopLyricLineGapDesc' => '歌词行与行之间的间距大小。',
			'music.desktopLyricDirection' => '歌词显示方向',
			'music.desktopLyricDirectionDesc' => '垂直方向按从上到下、从右到左的直排显示。',
			'music.desktopLyricDirectionHorizontal' => '水平方向',
			'music.desktopLyricDirectionVertical' => '垂直方向',
			'music.desktopLyricBoldLine' => '加粗逐行歌词',
			'music.desktopLyricBoldLineDesc' => '主歌词行以粗体绘制。',
			'music.desktopLyricBoldExtended' => '加粗翻译、罗马音歌词',
			'music.desktopLyricBoldExtendedDesc' => '翻译与罗马音副行以粗体绘制。',
			'music.desktopLyricStrokeNone' => '无',
			'music.desktopLyricColorBlack' => '黑色',
			'music.desktopLyricColorGray' => '灰色',
			'music.desktopLyricColorSlate' => '深灰',
			'music.desktopLyricAlignment' => '对齐方式',
			'music.desktopLyricAlignmentDesc' => '歌词在窗口内的水平对齐。',
			'music.desktopLyricAlignLeft' => '左对齐',
			'music.desktopLyricAlignCenter' => '居中',
			'music.desktopLyricAlignRight' => '右对齐',
			'music.desktopLyricBubbleSection' => '气泡皮肤',
			'music.desktopLyricBubbleOff' => '关闭气泡',
			'music.desktopLyricBubbleSkinSpace' => '神秘太空',
			'music.desktopLyricBubbleSkinOcean' => '蓝色海洋',
			'music.desktopLyricBubbleSkinSnow' => '冬雪纷飞',
			'music.desktopLyricBubbleSkinRomance' => '浪漫爱情',
			'music.desktopLyricBubbleSkinForest' => '森林清晨',
			'music.desktopLyricBubbleOpacity' => '气泡透明度',
			'music.desktopLyricBubbleOpacityDesc' => '气泡背景的不透明度，越低越透。',
			'music.desktopLyricSingleLine' => '切换单行',
			'music.desktopLyricSingleLineDesc' => '只显示当前一行，隐藏下一行歌词。',
			'music.desktopLyricEffectSection' => '歌词动效',
			'music.desktopLyricEffectDesc' => '主歌词行的动画效果；智能推荐按歌曲挑选。',
			'music.desktopLyricEffectAuto' => '智能推荐',
			'music.desktopLyricEffectClassic' => '无',
			'music.desktopLyricEffectShimmer' => '流光',
			'music.desktopLyricEffectBreathe' => '呼吸',
			'music.desktopLyricEffectStarlight' => '星光',
			'music.desktopLyricEffectBounce' => '弹入',
			'music.desktopLyricEffectWave' => '波浪',
			'music.desktopLyricEffectNeon' => '霓虹',
			'music.desktopLyricColorWhite' => '白色',
			'music.desktopLyricColorYellow' => '黄色',
			'music.desktopLyricColorCyan' => '青色',
			'music.desktopLyricColorPink' => '粉色',
			'music.desktopLyricColorGreen' => '绿色',
			'music.desktopLyricColorOrange' => '橙色',
			'music.clearQueue' => '清空播放队列',
			'music.clearQueueConfirmTitle' => '清空播放队列？',
			'music.clearQueueConfirmBody' => '队列中的所有歌曲都会被移除，此操作无法撤销。',
			'music.exportLyric' => '导出歌词',
			'music.associateLyric' => '关联本地歌词',
			'music.associateLyricDone' => '已关联歌词',
			'music.associateLyricFailed' => '关联失败：文件里没有可用的歌词',
			'music.lyricOverrideRemove' => '取消关联歌词',
			'music.lyricSearch' => '在线搜索歌词',
			'music.lyricSearchFor' => ({required Object title}) => '为「${title}」搜索歌词',
			'music.lyricSearchHint' => '输入歌名，或「歌手 - 歌名」',
			'music.lyricSearchAction' => '搜索',
			'music.lyricSearchEmpty' => '没有找到匹配的歌曲',
			'music.lyricSearchFailed' => ({required Object error}) => '搜索失败：${error}',
			'music.lyricSearchNoLyric' => '这首歌没有可用的歌词',
			'music.lyricSearchApplied' => ({required Object title}) => '已应用「${title}」的歌词',
			'music.comments' => '评论',
			'music.commentsHot' => '热门',
			'music.commentsNew' => '最新',
			'music.commentsEmpty' => '还没有评论',
			'music.commentsFailed' => ({required Object error}) => '评论加载失败：${error}',
			'music.commentsCount' => ({required Object count}) => '${count} 条评论',
			'music.commentsReplies' => ({required Object count}) => '${count} 条回复',
			'music.commentsLocalOnly' => '本地歌曲没有在线评论',
			'music.exportLyricDone' => ({required Object path}) => '歌词已保存到 ${path}',
			'music.exportLyricFailed' => ({required Object error}) => '歌词导出失败：${error}',
			'music.eqSection' => '音效',
			'music.eqEnabled' => '启用音效',
			'music.eqEnabledDesc' => '关闭时音频完全不经过处理，频段参数保持不变。',
			'music.eqPreset' => '音效预设',
			'music.eqPresetDesc' => '预设代表目标听感，不保证不同耳机音箱上效果一致。',
			'music.eqPresetCustom' => '自定义',
			'music.eqPreamp' => '预放增益',
			'music.eqPreampDesc' => '作用于频段之前；曲线削波时先降这里。',
			'music.hkEnable' => '启用快捷键',
			'music.hkEnableDesc' => '应用窗口内的传输与音量快捷键。',
			'music.hkGlobal' => '全局快捷键',
			'music.hkGlobalDesc' => '把同一张组合表注册进系统；窗口未聚焦时也生效。',
			'music.hkUnset' => '未设置',
			'music.hkPressNew' => '按下新组合，Esc 取消',
			'music.hkReset' => '恢复默认',
			'music.hkResetDesc' => '还原默认组合。',
			'music.eqReset' => '重置',
			'music.hkNote' => '组合被其他应用占用时注册失败；全局快捷键在系统范围生效。',
			'music.hkTogglePlay' => '播放 / 暂停',
			'music.hkNext' => '下一首',
			'music.hkPrev' => '上一首',
			'music.hkSeekBackward' => '快退 5 秒',
			'music.hkSeekForward' => '快进 5 秒',
			'music.hkVolumeUp' => '音量加',
			'music.hkVolumeDown' => '音量减',
			'music.hkVolumeMute' => '静音',
			'music.hkMusicLove' => '收藏',
			'music.hkMusicUnlove' => '取消收藏',
			'music.hkMusicDislike' => '不喜欢',
			'music.eqResetDesc' => '所有频段与预放增益归零。',
			'music.eqHint' => '拖动滑块调整频段；曲线实时更新并即时应用到播放。',
			'music.eqChainNote' => '频响曲线为理论预测；实际音频以这组参数生成的 FFmpeg 滤镜链为准。',
			'music.eqPresetPop' => '流行',
			'music.eqPresetRock' => '摇滚',
			'music.eqPresetClassical' => '古典',
			'music.eqPresetJazz' => '爵士',
			'music.eqPresetElectronic' => '电子',
			'music.eqPresetBass' => '重低音',
			'music.eqPresetVocal' => '清晰人声',
			'music.eqPresetLive' => '现场感',
			'music.eqPresetFlat' => '平直响应',
			'music.eqCenter' => '音效中心',
			'music.eqCenterSubtitle' => '自定义你的专属音效风格',
			'music.eqCenterEnabled' => '已启用',
			'music.eqCenterNow' => '当前音效',
			'music.eqCenterDisabled' => '未启用',
			'music.eqCenterRecommended' => '推荐音效',
			'music.eqCenterBands' => '均衡器',
			'music.eqCenterBandsCaption' => '10 段 · 自定义',
			'music.eqCenterPickTitle' => '音效预设选择',
			'music.eqMorePresets' => '更多预设',
			'music.eqUse' => '使用',
			'music.eqInUse' => '当前使用',
			'music.eqOfficialPresets' => '官方预设',
			'music.eqMyPresets' => '我的预设',
			'music.eqSavePreset' => '保存当前为预设',
			'music.eqPresetNameLabel' => '预设名称',
			'music.eqPresetNameHint' => '给当前正在使用的曲线起个名字',
			'music.eqMyPresetsEmpty' => '还没有自定义预设',
			'music.eqTagPop' => '流行 / 爵士乐',
			'music.eqTagRock' => '摇滚 / 硬摇滚',
			'music.eqTagClassical' => '古典 / 轻音乐',
			'music.eqTagJazz' => '爵士 / 蓝调',
			'music.eqTagElectronic' => '电子 / 舞曲',
			'music.eqTagBass' => '重低音 / 书房',
			'music.eqTagVocal' => '直播 / 访谈',
			'music.eqTagLive' => '现场 / 演出',
			'music.eqTagFlat' => '原始响应',
			'music.eqApplyFailed' => '引擎拒绝了当前音效链——声音未经过处理。请先关闭效果再尝试较小的组合。',
			'music.eqFxSection' => '增强音效',
			'music.eqFxCostPrefix' => '注意：',
			'music.eqFxCostLatency' => '增加延迟',
			'music.eqFxCostStereo' => '仅立体声输出有效',
			'music.eqFxLoudness' => '音量均衡',
			'music.eqFxLoudnessDesc' => 'loudnorm 让不同曲目与来源的响度保持一致。',
			'music.eqFxBass' => '低音增强',
			'music.eqFxBassDesc' => 'bass 低架滤波，105 Hz 以下最多 +8 dB。',
			'music.eqFxVocal' => '人声增强',
			'music.eqFxVocalDesc' => '3 kHz 人声凸起，同时收 300 Hz 浑浊段。',
			'music.eqFxWidth' => '立体声拓宽',
			'music.eqFxWidthDesc' => 'stereotools 抬高侧声道电平，中央声像不动。',
			'music.eqFxSurround' => '环境声场',
			'music.eqFxSurroundDesc' => 'haas 交叉延迟伪环绕。',
			'music.eqFxDynamics' => '动态压缩与限幅',
			'music.eqFxDynamicsDesc' => 'acompressor 平滑峰值，alimiter 守住输出上限。',
			'music.eqFxReverb' => '混响',
			'music.eqFxReverbDesc' => 'aecho 回声叠加，铺出房间混响尾音。',
			'music.eqFxPanner' => '3D 环绕',
			'music.eqFxPannerDesc' => 'apulsator 声像绕场旋转，模拟现场包围感。',
			'music.eqFxPannerSpeed' => '环绕速度',
			'music.eqFxPitch' => '升降调',
			'music.eqFxPitchDesc' => 'asetrate 升降音高，atempo 补回节奏。',
			'music.eqMeterTitle' => '响度电平表',
			'music.eqAnalysis' => '响度探针',
			'music.eqMeterNote' => '响度表（M=400ms 瞬时，S=3s 短期），不是 FFT 频谱——mpv 不提供原始频谱。',
			'music.eqMeterMomentary' => '瞬时响度',
			'music.eqMeterShortTerm' => '短期响度',
			'music.eqNodesTitle' => '参数均衡器',
			'music.eqNodesAdd' => '添加节点',
			'music.eqNodeFrequency' => '频率',
			'music.eqNodeQ' => 'Q 值',
			'music.eqNodeEnabled' => '启用节点',
			'music.eqNodeGain' => '增益',
			'music.eqCompareTitle' => 'A/B 对比',
			'music.eqCompare' => '按住试听原始声音',
			'music.eqCompareHeld' => '正在播放原始声音——松开恢复',
			'music.eqRemoveNode' => '移除该均衡节点',
			'music.eqRemoveNodeConfirm' => '移除后该节点无法找回，需要重新调出。',
			'music.eqRemovePreset' => '移除该预设',
			'music.eqRemovePresetConfirm' => ({required Object name}) => '「${name}」将从我的预设中移除，此操作无法撤销。',
			'music.eqResetConfirm' => '所有频段与预放增益将归零，未保存为预设的手调曲线会丢失。',
			'music.songlistTabGroup' => '歌单范围',
			'music.songlistTabMine' => '我的歌单',
			'music.songlistTabOnline' => '在线歌单',
			'music.kindPlaylist' => '歌单',
			'music.kindChart' => '榜单',
			'music.onlineUnsupported' => '当前音乐源不支持在线歌单',
			'music.onlineEmpty' => '该分类下暂无歌单',
			'music.onlineNoTags' => '这个音源没有提供可浏览的标签',
			'music.onlineLoadFailed' => '歌单加载失败',
			'music.onlineCollect' => '收藏歌单',
			'music.onlineImported' => ({required Object count, required Object name}) => '已导入 ${count} 首到「${name}」',
			'music.syncHost' => '同步服务端',
			'music.syncHostHint' => 'lx-music 同步服务地址，例如 http://192.168.1.10:23332',
			'music.syncEdit' => '修改',
			'music.syncHistory' => '历史地址',
			'music.syncHistoryTitle' => '连接历史',
			'music.syncHistoryEmpty' => '这里啥也没有😮',
			'music.syncHistoryDesc' => '连接过的服务器地址，点击选用。',
			'music.syncChoose' => '选择',
			'music.syncAuthCode' => '连接码',
			'music.syncAuthCodeHint' => '服务端显示的连接码',
			'music.syncMode' => '同步模式',
			'music.syncConnect' => '连接',
			'music.syncDisconnect' => '断开',
			'music.syncRemoveDevice' => '移除该设备',
			'music.syncRemoveDeviceDesc' => '移除后，该设备再次连接时需要重新输入连接码。',
			'music.syncRemoveHost' => '移除该历史地址',
			'music.syncStatusConnected' => '已连接',
			'music.syncStatusConnecting' => '连接中',
			'music.syncStatusFailed' => '连接失败',
			'music.syncStatusIdle' => '未连接',
			'music.syncStatusHint' => '连接后拉取服务端歌单并推送本地改动。',
			'music.syncAuthorized' => ({required Object name}) => '已获得服务器授权（${name}）',
			'music.syncErrorNotSyncService' => '不是 lx-music 同步服务',
			_ => null,
		} ?? switch (path) {
			'music.syncErrorNotConnected' => '未连接到同步服务',
			'music.syncErrorPortBusy' => '端口被占用或不可用',
			'music.syncErrorAuth' => '认证失败',
			'music.syncErrorConnect' => '同步服务连接失败',
			'music.syncErrorClosed' => '同步连接已关闭',
			'music.syncErrorDisconnected' => '同步连接已断开',
			'music.syncErrorCallTimeout' => ({required Object name}) => '同步调用超时：${name}',
			'music.syncForgetCleared' => '已清除服务器授权',
			'music.syncInvalidAddress' => '服务器地址不合法',
			'music.syncForgetKey' => '清除授权',
			'music.syncForgetKeyDesc' => '删除已保存的密钥，下次连接用连接码重新授权。',
			'music.syncNote' => '与 lx-music 桌面端同步：试听、收藏与自建歌单，服务端按所选模式合并。',
			'music.syncServer' => '服务端模式',
			'music.syncServerEnable' => '启用同步服务',
			'music.syncServerTip' => '由于数据是明文传输，请在受信任的网络下使用',
			'music.syncServerPort' => '同步端口设置',
			'music.syncServerPortHint' => '请输入同步服务端口号',
			'music.syncServerLan' => '允许来自局域网的访问',
			'music.syncServerAuthCode' => '连接码',
			'music.syncServerAuthCodeHint' => '客户端首次连接时需要输入此连接码',
			'music.syncServerRefreshCode' => '刷新连接码',
			'music.syncServerAddress' => '服务地址',
			'music.syncServerCopy' => '复制',
			'music.syncServerErrorPort' => '端口被占用或不可用',
			'music.syncServerDevices' => '已认证设备',
			'music.syncServerDevicesEmpty' => '这里啥也没有 ┗( ▔, ▔ )┛',
			'music.syncServerDevicesView' => '查看',
			'music.syncServerDevicesTip' => '💡 设备被移除后，再连接时需要重新输入连接码',
			'music.syncServerLastConnect' => '最后连接时间：',
			'music.syncServerMobile' => '移动端',
			'music.syncServerDesktop' => '桌面端',
			'music.cacheClean' => '缓存清理',
			'music.cacheCleanButton' => '清理',
			'music.cacheSwapsLabel' => '换源歌曲信息数量：',
			'music.cacheSwapsClear' => '清理换源歌曲缓存',
			'music.cacheSwapsConfirm' => '这将清除全部换源记录，歌曲回到各平台的默认结果，是否确认清理？',
			'music.cacheLyricLabel' => '歌词数量：',
			'music.cacheLyricClear' => '清理歌词缓存',
			'music.cacheOverrideLabel' => '关联歌词数量：',
			'music.cacheOverrideClear' => '清理关联歌词',
			'music.cacheOverrideConfirm' => '这将清理所有歌曲已关联的歌词，是否确认清理？',
			'music.cacheCleared' => '已清理',
			'music.libraryClearFailed' => '清除未能保存，请重试。',
			'music.libraryWriteFailed' => '删除未能保存，请重试。',
			'music.libraryToggleFailed' => '更改未能保存，请重试。',
			'music.playlistWriteFailed' => '歌单未能保存，请重试。',
			'music.downloadClearEndedBody' => '将移除所有已结束任务（含失败与已取消）的记录，已下载的文件不受影响。',
			'music.openApi' => '开放 API',
			'music.openApiEnable' => '启用开放 API 服务',
			'music.openApiPort' => '服务端口',
			'music.openApiPortHint' => '请输入开放 API 服务端口',
			'music.portInvalid' => '端口需在 1 – 65535 之间',
			'music.openApiLan' => '允许来自局域网的访问',
			'music.openApiAddress' => '服务地址',
			'music.openApiCopy' => '复制',
			'music.openApiStartFailed' => '服务启动失败',
			'music.openApiStartFailedDesc' => '端口可能被占用，换个端口或点击重试。',
			'music.syncModeMergeLocalRemote' => '合并（本地优先）',
			'music.syncModeMergeRemoteLocal' => '合并（远端优先）',
			'music.syncModeOverwriteLocalRemote' => '以本地覆盖远端',
			'music.syncModeOverwriteRemoteLocal' => '以远端覆盖本地',
			'music.syncModeOverwriteLocalRemoteFull' => '仅保留本地',
			'music.syncModeOverwriteRemoteLocalFull' => '仅保留远端',
			'music.catalogSection' => '内置音源库',
			'music.catalogImport' => '导入',
			'music.catalogImported' => '已导入',
			'music.catalogFetchFailed' => '音源脚本下载失败：raw 源与镜像都不可达',
			'music.duplicateTracks' => '重复歌曲',
			'music.duplicatesFound' => ({required Object count}) => '发现 ${count} 首重复歌曲',
			'music.duplicatesNone' => '没有发现重复的歌曲',
			'music.duplicatesRemoveAll' => '移除重复（保留第一首）',
			'music.listSearch' => '搜索列表内歌曲',
			'music.listSearchEmpty' => '没有找到匹配的歌曲',
			'music.toggleSource' => '歌曲换源',
			'music.toggleSourceDone' => '已换源，之后都用新源播放这首歌',
			'music.toggleSourceEmpty' => '没有找到候选歌曲',
			'music.toggleSourceFailed' => '候选搜索失败',
			'music.editTags' => '编辑标签',
			'music.tagEditTitle' => '编辑歌曲标签',
			'music.tagEditFileName' => '文件名',
			'music.tagEditName' => '歌曲名',
			'music.tagEditSinger' => '艺术家',
			'music.tagEditAlbum' => '专辑名',
			'music.tagEditLyric' => 'LRC 歌词',
			'music.tagEditPic' => '歌曲专辑封面',
			'music.tagEditParseName' => '从文件名解析歌曲名、艺术家',
			'music.tagParseNameSinger' => '歌曲名 - 艺术家',
			'music.tagParseSingerName' => '艺术家 - 歌曲名',
			'music.tagEditSelectPic' => '选择图片',
			'music.tagEditSelectPicFailed' => '图片读取失败',
			'music.tagEditRemovePic' => '移除图片',
			'music.tagEditUndoPic' => '撤销替换',
			'music.tagEditClearLyric' => '清空',
			'music.tagEditMatchOnline' => '在线匹配',
			'music.tagEditMatchLyricDone' => '歌词匹配成功',
			'music.tagEditMatchPicDone' => '封面匹配成功',
			'music.tagEditMatchLyricFailed' => '在线歌词匹配失败',
			'music.tagEditMatchPicFailed' => '在线匹配封面失败',
			'music.tagEditConfirm' => '保存',
			'music.tagEditSaved' => '保存成功',
			'music.tagEditFailed' => ({required Object error}) => '保存失败：${error}',
			'music.tagEditUnsupportedFormat' => '该格式暂不支持写入标签',
			'music.tagEditReadFailed' => '读取文件标签失败',
			'music.syncClient' => '客户端模式',
			'music.hkAssignments' => '按键分配',
			'music.sourcesImported' => '已导入的源',
			'music.hotSongs' => '热门歌曲',
			'music.songsSection' => ({required int count}) => '歌曲 · ${count}',
			'music.albumTotalDuration' => ({required int count}) => '约 ${count} 分钟',
			'music.audioCacheTitle' => '音乐音频缓存',
			'music.audioCacheDesc' => '听过的歌留在本地，源链接过期也能继续播',
			'music.audioCacheOff' => '关闭',
			'music.audioCacheClear' => '清空音频缓存',
			'music.audioCacheMb' => ({required Object count}) => '${count} MB',
			'music.audioCacheClearAction' => '清空',
			'music.favouritesClear' => '清空收藏',
			'music.favouritesClearDesc' => '把整个收藏歌单清空？此操作不可撤销。',
			'music.playlistLimitReached' => '歌单已达上限',
			'music.playlistClearTitle' => ({required String name}) => '清空「${name}」？',
			'music.playlistClearDesc' => '将移除歌单里的全部歌曲，歌曲文件本身不受影响。',
			'music.playlistClearDone' => ({required String name}) => '已清空「${name}」',
			'music.audioCacheNothingToClear' => '没有可清除的缓存',
			'music.audioCacheFreed' => ({required String size}) => '已清除 ${size} 的缓存',
			'music.downloadMaxConcurrentDesc' => '同时进行的下载任务数量（1–5），修改后立即生效。',
			'music.eqFxPannerSpeedValue' => ({required int value}) => '速度 ${value}',
			'music.eqQuickTitle' => '音效快控',
			'music.queueLocate' => '定位当前播放',
			'music.queueLocateHidden' => '播放中的歌曲被筛选隐藏了',
			'music.queueLocateOffscreen' => '播放中的歌曲不在已加载的队列画面里',
			'music.queueSaveAsPlaylist' => '存为歌单',
			'music.queueSaveAsPlaylistDesc' => ({required int count}) => '把当前队列的 ${count} 首歌保存为一个新的本地歌单。',
			'music.queueSavedAsPlaylist' => ({required Object name, required int count}) => '已保存「${name}」（${count} 首）',
			'music.queueSaveFailed' => '歌单保存失败，请重试。',
			'music.playlistCreateFailed' => '歌单创建失败（数量已达上限或名称无效）',
			'music.queueCleanup' => '批量清理',
			'music.queueClearPlayed' => ({required int count}) => '清除已播放（${count}）',
			'music.queueClearUnavailable' => ({required int count}) => '清除失效歌曲（${count}）',
			'music.queueFilter' => '筛选队列',
			'music.queueFilterHint' => '按歌名、歌手或专辑筛选队列',
			'music.queueFilterEmpty' => '没有匹配的歌曲',
			'music.queueFilterEmptyDesc' => '换个关键词，或清空筛选框查看全部队列。',
			'music.queueFilteredOf' => ({required int shown, required int total}) => '筛出 ${shown}/${total}',
			'music.clearRecentConfirmTitle' => '清空最近播放？',
			'music.clearRecentConfirmBody' => '全部播放记录将被移除，此操作无法撤销。',
			'music.playlistExists' => '同名歌单已存在',
			'music.songlistSearchUnsupportedDesc' => '当前的音源没有歌单搜索，换一个音源试试。',
			'music.onlineEmptyDesc' => '换一个分类，或稍后再来看看。',
			'music.listSearchEmptyDesc' => '换个词，或清空搜索框回到整份歌单。',
			'music.songArtistUnknown' => '未知艺人',
			'music.localTabSongs' => '歌曲',
			'music.localTabAlbums' => '专辑',
			'music.localTabArtists' => '艺人',
			'music.localTabGenres' => '流派',
			'music.localTabFolders' => '文件夹',
			'music.catalogAlbumsEmptyTitle' => '还没有可归组的专辑',
			'music.catalogAlbumsEmptyDescription' => '文件写上专辑标签后，会按专辑归到这里。',
			'music.catalogArtistsEmptyTitle' => '还没有可归组的艺人',
			'music.catalogArtistsEmptyDescription' => '文件写上艺人标签后，会按艺人归到这里。',
			'music.catalogGenresEmptyTitle' => '还没有可归组的流派',
			'music.catalogGenresEmptyDescription' => '文件写上流派标签后，会按流派归到这里。',
			'music.collectionMissing' => '这个合集不在曲库里了',
			'music.collectionMissingDescription' => '文件被移走或收藏被清空后，对应的分组会随之消失。',
			'music.genrePageTitle' => '流派',
			'music.folderPageTitle' => '文件夹',
			'music.artistHotMore' => ({required Object count}) => '显示全部 ${count} 首',
			'music.artistHotLess' => '只看热门',
			'music.smartPageTitle' => '智能歌单',
			'music.smartCreate' => '智能歌单',
			'music.smartEdit' => '编辑规则',
			'music.smartDelete' => '删除智能歌单',
			'music.smartDeleteDescription' => ({required Object name}) => '「${name}」只是一组规则，删除不影响任何歌曲文件。',
			'music.smartDeleteDone' => '智能歌单已删除',
			'music.smartMissing' => '这条智能歌单已被删除',
			'music.smartBadge' => '智能',
			'music.smartNameHint' => '歌单的名字',
			'music.smartNameRequired' => '先给歌单起个名字',
			'music.smartRulesRequired' => '至少要有一条完整的规则',
			'music.smartWriteFailed' => '没有保存成功，再试一次',
			'music.smartMatchAll' => '满足全部',
			'music.smartMatchAny' => '满足任一',
			'music.smartAddRule' => '添加规则',
			'music.smartRemoveRule' => '删除这条规则',
			'music.smartKindLabel' => '规则类型',
			'music.smartRuleText' => '包含文字',
			'music.smartRuleLiked' => '已收藏',
			'music.smartRuleDuration' => '时长范围',
			'music.smartRuleSource' => '来自音源',
			'music.smartFieldLabel' => '匹配字段',
			'music.smartFieldTitle' => '歌名',
			'music.smartFieldArtist' => '艺人',
			'music.smartFieldAlbum' => '专辑',
			'music.smartFieldGenre' => '流派',
			'music.smartTextHint' => '要包含的文字',
			'music.smartDurationAny' => '不限',
			'music.smartDurationMin' => '最短',
			'music.smartDurationMax' => '最长',
			'music.smartMinutes' => ({required Object count}) => '${count} 分钟',
			'music.smartSummary' => ({required Object match, required Object count}) => '${match} · ${count} 条规则',
			'music.smartRulesCount' => ({required Object count}) => '${count} 条规则',
			'music.discoverResume' => '继续播放',
			'music.discoverResumeHint' => '回到上次中断的那首歌',
			'music.discoverDaily' => '每日推荐',
			'music.discoverDailySubtitle' => '由你的收藏与最近常听生成，每天一换',
			'music.discoverDailyEmpty' => '收藏或试听几首歌，推荐会越来越懂你。',
			'music.discoverNew' => '新歌速递',
			'music.discoverNewSubtitle' => '当前音源的新歌榜单，跟上最新发行',
			'music.discoverArtists' => '为你推荐艺人',
			'music.discoverArtistsSubtitle' => '你常听艺人的相似之声',
			'music.selectionMineRemoveDesc' => ({required Object name}) => '所选歌曲将从「${name}」移除。',
			'music.selectionFavourited' => ({required Object count}) => '已收藏 ${count} 首',
			'music.selectionFavouritedNone' => '所选歌曲都已在收藏中',
			'music.exportAllMenu' => '全部导出',
			'music.exportTextAll' => '导出歌单为文本',
			'music.exportCsvAll' => '导出歌单为 CSV',
			'music.exportTextEach' => '逐歌单导出文本',
			'music.exportCsvEach' => '逐歌单导出 CSV',
			'music.exportCsvHeader' => '歌名,歌手,专辑',
			'music.playlistExportEachDone' => '每个歌单已各存为一个文件',
			'music.sortRelevance' => '相关度',
			'music.folderUp' => '上一级',
			'music.folderCounts' => ({required Object tracks, required Object folders}) => '${tracks} 首 · ${folders} 个文件夹',
			'music.allAlbums' => '全部专辑',
			'music.yearUnknown' => '未知年份',
			'music.albumsLoadFailed' => '专辑加载失败',
			'music.downloadQueuedBatch' => ({required Object count}) => '已加入下载队列 ${count} 首',
			'music.downloadNoneQueued' => '没有新增下载任务',
			'music.sourcesBuiltin' => '内置平台',
			'music.sourcesBuiltinDesc' => '开关平台、拖动调整尝试顺序；停用的平台退出搜索、发现与换源，但不停止歌词补配。',
			'music.sourceProbeRun' => '测试此源',
			'music.sourceProbeTesting' => '测试中…',
			'music.sourceProbeOk' => ({required Object latency}) => '正常 · ${latency}ms',
			'music.sourceProbeFailed' => ({required Object error}) => '失败 · ${error}',
			'music.sourceLastEnabled' => '至少保留一个平台',
			'music.discoverNewAlbums' => '新碟速递',
			'music.discoverNewAlbumsSubtitle' => '平台最新发行的专辑',
			'music.sortByDefault' => '默认顺序',
			'music.sortByAdded' => '按添加时间',
			'music.localFilterHint' => '筛选本地歌曲…',
			'music.searchSection' => '搜索',
			'music.searchHistoryLimit' => '搜索历史上限',
			'music.searchHistoryLimitDesc' => '保留最近搜索的条数；关闭后不再记录新的搜索',
			'music.searchHistoryOff' => '关闭',
			'music.searchPageSize' => '每页结果数',
			'music.searchPageSizeDesc' => '搜索结果列表每页显示的行数',
			'music.greetingMorning' => '早上好',
			'music.greetingAfternoon' => '下午好',
			'music.greetingEvening' => '晚上好',
			'music.greetingNight' => '夜深了',
			'music.discoverToday' => '今日为你推荐',
			'music.localSourceName' => '本地音乐',
			'music.switchToSource' => ({required Object name}) => '切换到 ${name}',
			'music.capabilitySwitchHint' => '当前音源不支持此功能，可切换到以下音源继续使用：',
			'music.albumSearchUnsupportedTitle' => '当前音源不支持专辑搜索',
			'music.artistSearchUnsupportedTitle' => '当前音源不支持艺人搜索',
			'music.artistWorksSearch' => '搜索作品',
			'music.artistWorksSearchHint' => ({required Object source}) => '${source} 的歌手以作品搜索结果展示',
			'music.addToQueueEnd' => '加入队列末尾',
			'music.addedToQueueEnd' => '已加入队列末尾',
			'music.openFileLocation' => '所在文件夹',
			'music.dislikesManage' => '管理不喜欢列表',
			'music.dislikesListEmpty' => '还没有不喜欢规则',
			'music.dislikesListEmptyDesc' => '在歌曲菜单里标记「不喜欢」后会出现在这里，可单条移除。',
			'music.dislikesLegacyRule' => ({required Object key}) => '已屏蔽规则 ${key}',
			'music.shuffleOnce' => '随机打乱播放',
			'music.copyName' => '复制名称',
			'music.similarUnsupportedTitle' => '该音源不支持相似歌曲',
			'music.similarUnsupportedDesc' => '相似歌曲需要音源提供推荐接口，你可以直接搜索这首歌曲。',
			'music.searchThisSong' => '去搜索该曲',
			'music.eqBandGroupLow' => '低频段',
			'music.eqBandGroupHigh' => '高频段',
			'music.eqTargetEngineHint' => '音效与均衡器作用于本窗口的音乐播放',
			'music.uiSpectrumStyleNeedsOn' => '开启频谱后生效（柱状、圆形或波形）',
			'music.vinylStyleName' => '黑胶',
			'music.likesCountText' => ({required Object count}) => '${count} 赞',
			'music.collapseReplies' => '收起回复',
			'music.localFileOpen' => '打开文件',
			'music.exportTrackJson' => '导出歌曲 JSON',
			'music.filterAll' => '全部',
			'music.playHotSongs' => '播放热门歌曲',
			'navigation.home' => '首页',
			'navigation.live' => '直播',
			'navigation.channels' => '频道',
			'navigation.history' => '观看记录',
			'navigation.multiview' => '多画面',
			'navigation.favorites' => '关注',
			'navigation.hot' => '热门',
			'navigation.zones' => '分区',
			'navigation.search' => '搜索直播',
			'navigation.toolbox' => '工具箱',
			'navigation.record' => '录制中心',
			'navigation.settings' => '设置',
			'navigation.vodRegions' => '分区',
			'navigation.vodDownloads' => '下载管理',
			'navigation.musicDiscover' => '发现',
			'navigation.musicSonglist' => '歌单',
			'navigation.musicToplist' => '排行榜',
			'navigation.musicLibrary' => '我的列表',
			'navigation.musicFavourite' => '我喜欢',
			'navigation.musicRecent' => '最近播放',
			'navigation.musicLocal' => '本地音乐',
			'navigation.musicDownloads' => '下载管理',
			'navigation.hongguoDownloads' => '下载管理',
			'phone.htmlTitle' => '纯粹直播',
			'phone.doneSent' => '已发送到电视，可以回到电视上了。',
			'phone.stepScan' => '用手机扫码（同一网络）',
			'phone.stepFill' => '在手机上填写并发送',
			'phone.stepDone' => '发送后回到电视',
			'phone.stepRead' => '在手机上阅读',
			'phone.running' => '等待手机打开…',
			'phone.opened' => '手机已打开',
			'phone.failed' => '起不来一次性页面（网络或端口受限）',
			'phone.starting' => '正在起页面…',
			'player.title' => '播放',
			'player.back' => '返回',
			'player.quality' => '清晰度',
			'player.line' => '线路',
			'player.fullscreen' => '全屏',
			'player.danmaku' => '弹幕',
			'player.danmakuSeekTo' => ({required Object time}) => '跳转到 ${time}',
			'player.play' => '播放',
			'player.pause' => '暂停',
			'player.mute' => '静音',
			'player.unmute' => '取消静音',
			'player.volume' => '音量',
			'player.screenshot' => '截屏',
			'player.screenshotSaved' => ({required Object name}) => '已保存 ${name}',
			'player.screenshotFailed' => '这张画面没能截下来',
			'player.sleep' => '定时关闭',
			'player.sleepDone' => '睡眠定时已到，播放已暂停',
			'player.sleepOff' => '关闭定时',
			'player.statsToggle' => '统计信息',
			'player.cast' => '投屏',
			'player.audioOnlyMode' => '音频模式',
			'player.moreSettings' => '设置',
			'player.playerSettings' => '播放器设置',
			'player.restoreVideo' => '恢复视频',
			'player.windowFullscreenOn' => '窗口全屏',
			'player.windowFullscreenOff' => '退出窗口全屏',
			'player.pipOn' => '画中画',
			'player.pipOff' => '退出画中画',
			'player.backToApp' => '返回应用',
			'player.pinOnTop' => '置顶',
			'player.unpin' => '取消置顶',
			'player.lineNumber' => ({required Object n}) => '线路${n}',
			'player.speed' => '倍速',
			'player.progress' => '播放进度',
			'player.controlsToggle' => '显示或隐藏播放控制',
			'player.playFromStart' => '从头播放',
			'player.fullscreenOff' => '退出全屏',
			'player.castTitle' => '投屏到设备',
			'player.castSearching' => '正在搜索附近的设备',
			'player.castSearchingHint' => '请确认电视与电脑在同一局域网。',
			'player.castDevices' => '可用设备',
			'player.casting' => '正在投屏',
			'player.castStop' => '停止投屏',
			'player.statsPicture' => '画面',
			'player.statsBitrate' => '码率',
			'player.statsBuffer' => '缓冲',
			'player.statsDropped' => '丢帧',
			'player.statsDecoder' => '解码',
			'player.statsBackend' => '内核',
			'player.download' => '下载视频',
			'player.downloadDone' => ({required String name}) => '已下载到 ${name}',
			'player.downloadPause' => '暂停下载',
			'player.downloadDuplicate' => '已在下载队列',
			'player.downloadQuality' => '下载画质',
			'player.downloadQualityDesc' => '下载向源站请求的画质；1080P+ 与 4K 需要登录账号。',
			'player.downloadDanmaku' => '同时保存弹幕',
			'player.downloadDanmakuDesc' => '下载完成后在视频旁写入所选格式的弹幕文件。',
			'player.renditionNone' => '这个视频没有可播放的清晰度',
			'player.renditionGone' => '当前清晰度已不再提供，请换一档',
			'player.seekRecoveryStuck' => '进度跳转没有得到回应，请重试',
			'player.videoReplaced' => '已经换到别的视频了',
			'player.shortcutSeekBack' => '后退',
			'player.shortcutSeekForward' => '快进',
			'player.shortcutSpeedDown' => '减速播放',
			'player.shortcutSpeedUp' => '加速播放',
			'player.shortcutWindowFullscreen' => '窗口全屏',
			'popular.allPlatforms' => '全部平台',
			'popular.allPlatformsHint' => '点一个直接切过去；在「平台显示」里隐藏和排序。',
			'popular.page' => ({required int page, required int total}) => '第 ${page} 页，共 ${total} 页',
			'popular.nextPage' => '下一页',
			'popular.inlineAt' => ({required Object platform, required Object query}) => '在 ${platform} 中搜索“${query}”',
			'popular.backToBrowse' => '返回浏览',
			'popular.hiddenUnplayable' => ({required int count}) => '已隐藏 ${count} 个暂时不能播放的直播（付费、加锁、仅限 App 等）',
			'popular.emptyDescription' => '还没有启用的直播平台，先去添加一个。',
			'popular.feedNoCapability' => '该平台暂不支持热门推荐',
			'recorder.clearFinished' => '清空已完成',
			'recorder.emptyTitle' => '还没有监控的直播间',
			'recorder.iptvEmptyTitle' => '还没有频道录制',
			'recorder.iptvEmptyDescription' => '在频道播放页点「录制」；完成的录像会按日期和频道出现在这里。',
			'recorder.tabTasks' => '录制订阅',
			'recorder.tabFiles' => '录制文件',
			'recorder.statLatest' => '最近录制',
			'recorder.sortLabel' => '排序方式',
			'recorder.sortNewest' => '最新录制',
			'recorder.sortOldest' => '最早录制',
			'recorder.sortName' => '文件名',
			'recorder.sortSize' => '文件大小',
			'recorder.sortDuration' => '文件时长',
			'recorder.selectAll' => '全选',
			'recorder.selectRow' => '选中本行',
			'recorder.groupSummary' => ({required Object count, required Object size}) => '${count} 个文件 · ${size}',
			'recorder.emptyDescription' => '在直播间的菜单里选「开播自动录」，或点下面的按钮添加一个直播间；它会一直留在这里，开播就录。',
			'recorder.qualityBest' => '最佳画质',
			'recorder.startedAt' => ({required Object time}) => '开始于 ${time}',
			'recorder.stateRecording' => '录制中',
			'recorder.stateStopped' => '已暂停',
			'recorder.stateFailed' => '失败',
			'recorder.settingsTitle' => '录制',
			'recorder.saveDirTitle' => '保存目录',
			'recorder.saveDirResetTitle' => '恢复默认目录',
			'recorder.saveDirResetDesc' => '恢复默认位置，已有录像不动。',
			'recorder.saveDirDefaultInUse' => '当前就是默认目录。',
			'recorder.folderInUseTitle' => '有录制正在进行',
			'recorder.folderInUseBody' => ({required int count}) => '正在录制的 ${count} 个任务会继续写入原目录，完成后文件也留在原目录；新录制才使用新目录，已有文件不会移动。',
			'recorder.folderInUseConfirm' => '仍然修改',
			'recorder.folderChangedActive' => '新目录已保存；正在录制的任务仍在原目录',
			'recorder.resetAll' => '恢复默认设置',
			'recorder.resetAllConfirmTitle' => '恢复默认设置？',
			'recorder.resetAllConfirmDesc' => '画质、命名、分段、各类上限、开播检测与缓存都会回到出厂值；保存目录与弹幕保存格式不受影响。',
			'recorder.resetAllDone' => '已恢复默认设置',
			'recorder.namingTitle' => '文件命名模板',
			'recorder.namingDescription' => '支持日期、平台、标题等占位符。',
			'recorder.namingDialogHint' => '输入录制文件的命名模板',
			'recorder.namingFieldsCaption' => '可用字段（点一下插入）：',
			'recorder.namingFieldDate' => '日期',
			'recorder.namingFieldTime' => '时间',
			'recorder.namingFieldPlatform' => '平台',
			'recorder.namingFieldRoomId' => '房间号',
			'recorder.namingFieldTitle' => '标题',
			'recorder.maxSizeTitle' => '单次录制大小上限',
			'recorder.maxSizeLimitTitle' => '限制单文件大小',
			'recorder.maxSizeLimitDesc' => '关闭后仅按时长切分。',
			'recorder.maxSizeDescription' => '达到上限后自动结束并保存。',
			'recorder.filterLabel' => '筛选',
			'recorder.filterAll' => '全部',
			'recorder.filterRecording' => '录制中',
			'recorder.filterWaiting' => '等待',
			'recorder.filterFailed' => '失败',
			'recorder.emptyFilterTitle' => ({required String status}) => '“${status}”里还没有任务',
			'recorder.stateWaiting' => '等待开播',
			'recorder.stateSaved' => '已保存',
			'recorder.stateProcessing' => '处理中',
			'recorder.warningJoinFailed' => '合并失败，已保留分段；可打开文件夹检查',
			'recorder.warningTranscodeFailed' => '转码失败，已保留未转码的 MP4',
			'recorder.warningFinalizeFailed' => '收尾处理失败，录制文件已保留',
			'recorder.warningStaleProcessing' => '上次合并/转码未完成，请检查任务目录',
			'recorder.warningDiskLow' => '磁盘余量不足，已停止录制；分段已保留',
			'recorder.warningCanceled' => '已取消处理，录制文件已保留',
			'recorder.cancelProcessing' => '取消处理',
			'recorder.cancelProcessingRequested' => '正在取消处理…',
			'recorder.retryJoin' => '重新合并',
			'recorder.retryJoinStarted' => '正在重新合并这个录像',
			'recorder.retryJoinBusy' => '这个录像正在录制或处理中',
			'recorder.retryJoinGone' => '找不到这个录像的目录',
			'recorder.retryJoinNothing' => '目录里没有可合并的分段（可能已经合并过了）',
			'recorder.retryJoinFailed' => ({required Object error}) => '无法开始合并：${error}',
			'recorder.batchMenu' => '批量操作',
			'recorder.stopRecording' => '停止录制',
			'recorder.stopAll' => '停止全部录制',
			'recorder.stopAllTitle' => '停止全部录制？',
			'recorder.stopAllBody' => ({required int count}) => '${count} 个正在录制的房间将结束保存；已写入的分段保留，收尾照常进行。',
			'recorder.stopAllDone' => ({required int count}) => '已停止 ${count} 个录制',
			'recorder.stopAllPartial' => ({required int count, required Object error}) => '已停止 ${count} 个，另有失败：${error}',
			'recorder.merge' => '并入当前目录',
			'recorder.mergeTitle' => '把其他目录的录像并入当前目录？',
			'recorder.mergeBody' => ({required int count}) => '${count} 个录像在其他目录。同一个磁盘内只做改名；跨磁盘先逐文件复制并核对字节数，核对通过才删除源目录。任务记录跟着改到新位置，正在录制与处理中的不受影响。',
			'recorder.mergeDesc' => ({required int count}) => '另有 ${count} 个已完成的录像在其他目录，可并入当前目录',
			'recorder.mergeRunning' => ({required Object done, required Object total, required Object name}) => '正在并入 ${done}/${total}：${name}',
			'recorder.mergeDone' => ({required int count}) => '已并入 ${count} 个录像',
			'recorder.mergePartial' => ({required int moved, required int failed}) => '已并入 ${moved} 个，${failed} 个未完成',
			'recorder.mergeFailed' => '合并中断，未能全部完成',
			'recorder.caCustomTitle' => '自定义 CA 证书',
			'recorder.caCustomDesc' => '未设置：使用内置根证书；可选自己的 PEM 证书束。',
			'recorder.caCustomPicked' => ({required Object name}) => '正在使用：${name}',
			'recorder.caCustomMissing' => ({required Object name}) => '${name} 已不在原位置，录制会失败；请重新选择或清除',
			'recorder.caCustomNotPem' => '这不是 PEM 文本的证书束（应包含 -----BEGIN CERTIFICATE-----）',
			'recorder.caCustomPickFailed' => '读取证书文件失败',
			'recorder.caCustomClear' => '恢复内置',
			'recorder.caCustomCleared' => '已恢复使用内置根证书',
			'recorder.startNowBusyOther' => '另一个窗口正在录制这个房间',
			'recorder.startNowCaFailed' => '自定义 CA 证书读不到，先重新选择或恢复内置',
			'recorder.menuMore' => '更多操作',
			'recorder.openRoom' => '进入直播间',
			'recorder.openFolder' => '打开文件夹',
			'recorder.openFolderFailed' => '无法打开文件夹',
			'recorder.delete' => '删除',
			'recorder.deleteTitle' => ({required String name}) => '删除“${name}”？',
			'recorder.deleteBody' => '只删除这条录制任务记录，已保存的视频文件不会被删除。',
			'recorder.deleteFailed' => '删除失败，请重试',
			'recorder.saveFailed' => '保存失败，请重试',
			'recorder.runningTitle' => '进行中',
			'recorder.libraryTitle' => '录像库',
			'recorder.librarySummary' => ({required int count, required String size}) => '${count} 条 · ${size}',
			'recorder.libraryFailedTitle' => '读不到录像目录',
			'recorder.libraryFailedBody' => ({required String error}) => '${error}',
			'recorder.emptyLibraryTitle' => '还没有录像文件',
			'recorder.emptyLibraryDescription' => '录制完成后，文件按 日期 / 平台 / 直播间 的目录出现在这里。',
			'recorder.emptySearchTitle' => '没有符合条件的录像',
			'recorder.emptySearchDescription' => '换个关键词，或把筛选清掉。',
			'recorder.emptySearchClear' => '清除搜索词',
			'recorder.filterTitle' => '筛选录像',
			'recorder.filterPlatformGroup' => '平台',
			'recorder.columnHeaderStatus' => '状态',
			'recorder.columnHeaderCheck' => '开播检测',
			'recorder.refresh' => '刷新',
			'recorder.reset' => '清空筛选',
			'recorder.selectedCount' => ({required int count}) => '已选 ${count} 项',
			'recorder.deleteSelected' => '删除选中',
			'recorder.deleteTakeTitle' => ({required String name}) => '删除「${name}」？',
			'recorder.deleteTakeBody' => ({required int count}) => '删除 ${count} 个录像：文件与同目录的分段、弹幕一起删掉；录制任务记录保留，会标成文件已删除。',
			_ => null,
		} ?? switch (path) {
			'recorder.deleteBlocked' => '正在录制或合并的录像不能删',
			'recorder.deletedToast' => ({required int count}) => '已删除 ${count} 个录像',
			'recorder.columnCount' => '数量',
			'recorder.columnDuration' => '时长',
			'recorder.columnBitrate' => '码率',
			'recorder.settingsOpen' => '录制设置',
			'recorder.stop' => '停止录制',
			'recorder.settingsFiles' => '文件与位置',
			'recorder.settingsTabFiles' => '文件',
			'recorder.settingsTabCapture' => '恢复',
			'recorder.settingsTabRuntime' => '运行',
			'recorder.settingsRecovery' => '分段与恢复',
			'recorder.settingsRuntime' => '后台与上限',
			'recorder.segmentTitle' => '分段时长',
			'recorder.segmentDescription' => '每段时长，崩溃后仍可播放。',
			'recorder.segmentMinutes' => ({required int count}) => '${count} 分钟',
			'recorder.readTimeoutTitle' => '读取超时',
			'recorder.readTimeoutDescription' => '停流后多久判定失败。',
			'recorder.seconds' => ({required int count}) => '${count} 秒',
			'recorder.queueTitle' => '输入队列',
			'recorder.queueDescription' => '输入包队列；越大越抗突发丢包。',
			'recorder.preferBestTitle' => '只录首路音视频',
			'recorder.preferBestDescription' => '只取首条音视频流，避免多轨。',
			'recorder.keepAliveTitle' => '后台保持录制',
			'recorder.keepAliveDescription' => '录制期间持有后台会话与唤醒锁（Android 前台服务/通知）。',
			'recorder.verifyTitle' => '结束时校验文件',
			'recorder.verifyDescription' => '结束前检查分段是否可播放。',
			'recorder.tlsVerifyTitle' => '校验 HTTPS 证书',
			'recorder.tlsVerifyDesc' => '关闭后接受自签名证书，有中间人风险。',
			'recorder.restartTitle' => '断流重试次数',
			'recorder.restartDescription' => '中断后自动重开次数，0 不重试。',
			'recorder.restartCount' => ({required int count}) => '${count} 次',
			'recorder.backoffTitle' => '重试间隔',
			'recorder.backoffDescription' => '两次重开之间的等待。',
			'recorder.stallTitle' => '卡流判定',
			'recorder.stallDescription' => '无新数据多久判定卡流。',
			'recorder.watermarkTitle' => '磁盘余量保护',
			'recorder.diskWatermarkLimitTitle' => '磁盘余量保护',
			'recorder.diskWatermarkLimitDesc' => '关闭后不按剩余空间停止录制。',
			'recorder.watermarkDescription' => '剩余空间低于该值时停止录制。',
			'recorder.maxTasksTitle' => '同时录制任务上限',
			'recorder.maxTasksLimitTitle' => '限制同时录制数',
			'recorder.maxTasksLimitDesc' => '关闭后不限制并发。',
			'recorder.maxTasksDescription' => '达到上限后拒绝新任务。',
			'recorder.maxTasksCount' => ({required int count}) => '${count} 个',
			'recorder.containerTitle' => '分段格式',
			'recorder.containerDescription' => 'TS 更耐中断，MP4 兼容性更好。',
			'recorder.containerTs' => 'MPEG-TS',
			'recorder.containerMp4' => '分段 MP4',
			'recorder.combineTitle' => '结束后合并为 MP4',
			'recorder.combineDesc' => '分段原样拼接为 MP4，不重新编码。',
			'recorder.combineDeleteOriginals' => '合并后删除原分段',
			'recorder.combineDeleteOriginalsDesc' => '只保留 MP4；关闭时把分段移入 original 文件夹。',
			'recorder.transcodeTitle' => '合并后转码',
			'recorder.transcodeDesc' => '重新编码为 H.264，耗时且画质有损。',
			'recorder.transcodeBitrateTitle' => '转码码率',
			'recorder.transcodeBitrateDesc' => '越高越清晰，文件越大。',
			'recorder.playRecording' => '播放录像',
			'recorder.playExternal' => '用外部播放器播放',
			'recorder.previewTitle' => '录像预览',
			'recorder.previewUnavailable' => '这个任务还没有可播放的文件',
			'recorder.recordChatGiftsTitle' => '录下礼物消息',
			'recorder.recordChatGiftsDesc' => '把礼物消息按平台给出的文字写进同一条弹幕文件；默认只记聊天。',
			'recorder.recordChatTitle' => '同时录制弹幕',
			'recorder.recordChatDescription' => '在录像旁存同名弹幕文件。',
			'recorder.defaultQualityTitle' => '默认录制画质',
			'recorder.cacheTitle' => '录制缓存',
			'recorder.liveCheckGroup' => '开播检测',
			'recorder.cacheLimitEnabled' => '限制录制缓存',
			'recorder.cacheLimitEnabledDesc' => '超过上限时自动删除最旧的已完成录制；正在录制的文件不会被删除。',
			'recorder.cacheLimit' => '缓存上限',
			'recorder.cacheLimitDesc' => '超过上限从最旧的已完成录像删起；正在录制的不动。',
			'recorder.cacheSize' => '当前录制缓存',
			'recorder.cacheSizeDesc' => '录制目录中已完成与正在录制的文件总大小。',
			'recorder.cacheRefresh' => '刷新',
			'recorder.cacheClear' => '清理录制缓存',
			'recorder.cacheClearDesc' => '删除全部已完成的录制文件与弹幕 XML，正在录制的保留。',
			'recorder.cacheClearConfirm' => '清理全部已完成录制？',
			'recorder.cacheClearConfirmDesc' => '删除目录中已完成的视频、分段与弹幕文件，无法恢复；正在录制的跳过。',
			'recorder.cacheCleared' => '录制缓存已清理',
			'recorder.cacheFailed' => '缓存操作失败，请重试',
			'recorder.liveCheckSecondsTitle' => '检测间隔（秒）',
			'recorder.liveCheckSecondsDesc' => '每个等待开播的任务多久检查一次，10–300 秒。',
			'recorder.checkBackoff' => '启用指数退避',
			'recorder.checkBackoffDesc' => '连续失败越多，下一次检测间隔越长，避免频繁请求平台。',
			'recorder.maxCheckSecondsTitle' => '最大检测间隔（秒）',
			'recorder.maxCheckSecondsDesc' => '退避后的间隔上限，60–3600 秒。',
			'recorder.autoStartOnBoot' => '开机后立即检查监控的直播间',
			'recorder.stateRecordingElsewhere' => '本窗口没有在写这条：另一个窗口在录时由它负责；若都不是，说明上次中断了，删除任务再重新添加即可。',
			'recorder.scheduleEnableTitle' => '只在设定时段检测',
			'recorder.scheduleEnableDesc' => '窗口外不请求平台；窗口内仍按开播检测启动。停止后到下一个窗口才会再次自动开录。',
			'recorder.scheduleDaysTitle' => '检测星期',
			'recorder.scheduleStartTitle' => '开始时间',
			'recorder.scheduleEndTitle' => '结束时间',
			'recorder.scheduleOvernightHint' => '结束早于开始时按跨午夜处理；开始与结束相同视为全天。',
			'recorder.scheduleStopAtEnd' => '窗口结束时停止录制',
			'recorder.scheduleStopAtEndDesc' => '关闭时，窗口结束仍在录制的任务会继续录到流结束。',
			'recorder.scheduleEveryDay' => '每天',
			'recorder.scheduleWorkdays' => '工作日',
			'recorder.scheduleWeekend' => '周末',
			'recorder.scheduleDayMon' => '一',
			'recorder.scheduleDayTue' => '二',
			'recorder.scheduleDayWed' => '三',
			'recorder.scheduleDayThu' => '四',
			'recorder.scheduleDayFri' => '五',
			'recorder.scheduleDaySat' => '六',
			'recorder.scheduleDaySun' => '日',
			'recorder.scheduleSaved' => '定时窗口已保存',
			'recorder.startNowStarted' => '已开始录制',
			'recorder.startNowOffline' => '直播间未开播',
			'recorder.startNowNoStream' => '没有可录制的线路',
			'recorder.startNowTimeout' => '读取直播流超时',
			'recorder.startNowFailed' => ({required Object error}) => '无法开始录制：${error}',
			'recorder.cacheBusy' => '有录制任务正在进行（可能在另一个窗口），缓存不会被清理或自动裁剪。',
			'recorder.cacheOtherRoot' => '另有录制正在旧目录进行；本页的统计、清理与自动裁剪只针对当前目录。',
			'recorder.searchHint' => '搜索任务与直播间',
			'recorder.addTitle' => '添加录制',
			'recorder.addBodyLive' => ({required String title}) => '「${title}」正在直播，立即开始录制？',
			'recorder.addBodyOffline' => ({required String title}) => '「${title}」未开播，加入等待列表，开播后自动开始录制？',
			'recorder.addStartNow' => '开始录制',
			'recorder.addArm' => '加入等待',
			'recorder.addArmed' => ({required int seconds}) => '已加入等待，每 ${seconds} 秒检查一次开播',
			'recorder.addAlreadyRecording' => '这个房间已在录制中',
			'recorder.stateFileDeleted' => '文件已删除',
			'recorder.warningFileDeleted' => '视频文件已在预览中删除；任务目录里的弹幕与分段仍保留',
			'recorder.filterPaused' => '已暂停',
			'recorder.statePaused' => '已暂停',
			'recorder.lastRecordingAt' => ({required Object time}) => '上次录制于 ${time}',
			'recorder.segmentsCount' => ({required Object count}) => '${count} 段',
			'recorder.listView' => '列表视图',
			'recorder.gridView' => '网格视图',
			'recorder.segmentProgress' => ({required Object count, required Object minutes}) => '第 ${count} 段 · 每 ${minutes} 分钟一段',
			'recorder.roomSettings' => '房间设置',
			'recorder.roomCheckTitle' => '启用开播检测',
			'recorder.roomCheckDesc' => '开启后按设定的间隔检查这个直播间，开播时自动开始录制。',
			'recorder.checkEvery' => ({required Object seconds}) => '每 ${seconds} 秒',
			'recorder.statProfile' => '画面规格',
			'recorder.statSaved' => '已保存文件',
			'recorder.statSavedEmpty' => '还没有',
			'recorder.saveLocation' => '保存位置',
			'recorder.roomArea' => '分区',
			'recorder.statCodec' => '编码',
			'recorder.droppedFramesNote' => ({required Object count}) => '丢帧 ${count} 帧',
			'recorder.details' => '详情',
			'recorder.detailsTitle' => '录制详情',
			'recorder.detailsMetrics' => '录制数据',
			'recorder.detailsLocation' => '文件',
			'recorder.startRecording' => '开始录制',
			'recorder.failureGone' => '房间已关闭，无法开始录制',
			'recorder.failureBusy' => '这个房间已有录制在进行',
			'recorder.failureNoLine' => '没有可以录制的线路',
			'recorder.failureStoreClosed' => '录制库还没有就绪，稍后再试',
			'recorder.failureTooMany' => '同时录制的任务已达上限',
			'recorder.failureCustomCa' => '自定义证书下无法录制',
			'recorder.failureNotRecording' => '这个房间没有正在进行的录制',
			'recorder.failureStartFailed' => '录制启动失败',
			'recorder.failureStopFailed' => '录制停止失败',
			'recorder.failureGeneric' => '录制操作失败',
			'recorder.warningSizeCap' => '到达单个文件大小上限，这段录制已停止；分段已保留',
			'recorder.stateIdle' => '未在录制',
			'room.opening' => '正在打开房间',
			'room.follow' => '关注',
			'room.unfollow' => '已关注',
			'room.unfollowAction' => '不再关注',
			'room.unfollowConfirm' => ({required Object name}) => '不再关注 ${name} 的直播间？',
			'room.reloadRoom' => '重新打开房间',
			'room.quality' => '画质',
			'room.chatColumnWidth' => '聊天列宽度',
			'room.noChat' => '还没有弹幕',
			'room.chatConnecting' => '正在连接聊天…',
			'room.chatClosed' => '聊天连接已断开',
			'room.chatUnsupported' => '这个房间没有实时聊天',
			'room.chatFailedTitle' => '聊天没连上',
			'room.system' => '系统',
			'room.sleepRemaining' => ({required Object time}) => '已定时 · 剩余 ${time}',
			'room.fullscreenOn' => '进入全屏',
			'room.fullscreenOff' => '退出全屏',
			'room.fullscreenFailed' => '无法进入全屏',
			'room.lockControls' => '锁定控件',
			'room.unlockControls' => '解锁控件',
			'room.chatTitle' => '聊天',
			'room.chatViewOnly' => '这个房间只能查看消息',
			'room.castStarted' => '已开始投屏',
			'room.castFailed' => '投屏失败，设备可能无法访问这条线路',
			'room.backToRoom' => '返回直播间',
			'room.openingRoom' => '正在打开房间',
			'room.playbackFailed' => '播放失败',
			'room.buffering' => '缓冲中',
			'room.connecting' => '正在连接直播流',
			'room.slowReason' => '时间有点长，线路可能不稳定',
			'room.paused' => '已暂停',
			'room.replayEnded' => '回放已结束',
			'room.banned' => '该直播间已被封禁',
			'room.carousel' => '轮播中',
			'room.carouselReason' => '主播暂时不在，平台正在播放轮播内容',
			'room.offlineTitle' => '主播暂时不在',
			'room.offlineReason' => '开播后这里会看到直播画面',
			'room.detailFailed' => '房间信息加载失败',
			'room.openRoom' => '进入直播间',
			'room.copyName' => '复制昵称',
			'room.copyLink' => '复制房间链接',
			'room.linkCopied' => '链接已复制',
			'room.record' => '录制',
			'room.startRecording' => '开始录制',
			'room.stopRecording' => '停止录制',
			'room.recordStarted' => '开始录制',
			'room.recordStopped' => '录制已停止',
			'room.tabRecording' => '录制',
			'room.roomRecordTakes' => ({required Object count}) => '该直播间的录像 · ${count}',
			'room.roomRecordTakesTotalSize' => ({required Object size}) => '共 ${size}',
			'room.startedAtShort' => ({required Object time}) => '${time} 开播',
			'room.roomRecordTakesEmpty' => '还没有已保存的录像',
			'room.autoRecordOn' => '开播自动录',
			'room.autoRecordArmed' => ({required Object seconds}) => '已打开开播检测（每 ${seconds} 秒检查一次）；开播后自动录制',
			'room.autoRecordRemoved' => '已取消开播自动录制',
			'room.autoRecordFailed' => '无法加入开播检测，请稍后重试',
			'room.details' => '直播间详情',
			'room.detailsHint' => '查看直播间详情',
			'room.notice' => '公告',
			'room.introduction' => '简介',
			'room.expand' => '展开',
			'room.collapse' => '收起',
			'room.roomNumber' => '房间号',
			'room.link' => '链接',
			'room.copy' => '复制',
			'room.copied' => '已复制',
			'room.replayed' => '之前发的',
			'room.share' => '分享',
			'room.shareFailed' => '分享失败',
			'room.shareCodeLine' => ({required Object code}) => '分享口令：${code}',
			'room.openApp' => '打开APP',
			'room.openWeb' => '打开网页',
			'room.openUnavailable' => '该平台没有提供可打开的链接',
			'room.openFailed' => '无法打开链接',
			'room.refreshRoom' => '刷新房间信息',
			'room.messageActions' => '弹幕操作',
			'room.roleAnchor' => '主播',
			'room.roleModerator' => '房管',
			'room.rolePlatform' => '官方',
			'room.blockUser' => '屏蔽此用户',
			'room.blockKeyword' => '屏蔽关键词…',
			'room.blockKeywordHint' => '输入要屏蔽的关键词',
			'room.userBlocked' => '已屏蔽该用户',
			'room.levelBadge' => ({required Object level}) => '等级 ${level}',
			'room.keywordBlocked' => '已屏蔽该关键词',
			'room.superChats' => '醒目留言',
			'room.superChatEmpty' => '暂无醒目留言',
			'room.superChatFailed' => '醒目留言加载失败',
			'room.superChatCardMembership' => '会员',
			'room.superChatCardSubscription' => '订阅',
			'room.onlineViewers' => '在线',
			'room.popularity' => '热度',
			'room.totalViewers' => '累计观看',
			'room.startedAt' => ({required Object time}) => '${time} 开播',
			'room.danmakuList' => '弹幕',
			'room.danmakuListTitle' => '弹幕列表',
			'room.danmakuListEmpty' => '这条录播还没有弹幕',
			'room.block' => '屏蔽',
			'room.openExternal' => '在平台打开',
			'room.restrictionNeedsLogin' => '需要登录',
			'room.restrictionPaid' => '需要付费',
			'room.restrictionSubscribersOnly' => '仅限会员',
			'room.restrictionPrivate' => '私密房间',
			'room.restrictionAppOnly' => '需要在官方 App 观看',
			'room.restrictionRegionBlocked' => '当前地区不可观看',
			'room.restrictionPassword' => '需要密码',
			'room.restrictionAdult' => '年龄限制',
			'room.restrictionUnplayable' => '暂时无法播放',
			'room.portraitFullscreen' => '竖屏全屏',
			'room.portraitSwipeHint' => '上滑或下滑，换到隔壁的直播间',
			'room.cleanScreen' => '清屏',
			'room.cleanScreenDesc' => '隐藏聊天浮层，专注看画面',
			'room.cleanScreenExit' => '退出清屏',
			'room.giftLineSent' => '送出',
			'room.giftLineSentTo' => ({required Object name}) => '送给 ${name}',
			'room.giftLineGifted' => '赠送',
			'room.giftLineTipped' => '打赏',
			'room.giftLineCount' => ({required Object count}) => '×${count}',
			'room.giftLineMonths' => ({required Object count}) => '×${count} 个月',
			'room.giftLineUnnamed' => '礼物',
			'room.giftLineNumbered' => ({required Object id}) => '礼物 ${id}',
			'room.giftValueYuan' => ({required Object value}) => '${value} 元',
			'room.giftValueDiamond' => ({required Object value}) => '${value} 钻石',
			'room.giftValueRedBean' => ({required Object value}) => '${value} 红豆',
			'room.giftValuePoint' => ({required Object value}) => '${value} 点',
			'room.giftValueBits' => ({required Object value}) => '${value} Bits',
			'room.giftValueKicks' => ({required Object value}) => '${value} Kicks',
			'room.giftValueCheese' => ({required Object value}) => '${value} 奶酪',
			'room.giftValueStarBalloon' => ({required Object value}) => '${value} 星气球',
			'room.giftValueDouyinCoin' => ({required Object value}) => '${value} 抖币',
			'room.giftValueSixCoin' => ({required Object value}) => '${value} 六币',
			'room.giftValueAcCoin' => ({required Object value}) => '${value} AC币',
			'room.giftValueStarCoin' => ({required Object value}) => '${value} 星币',
			'room.giftValueHeart' => ({required Object value}) => '${value} 爱心',
			'room.giftValueNote' => ({required Object value}) => '${value} 音符',
			'room.collapseChat' => '收起聊天',
			'room.expandChat' => '展开聊天',
			'room.theaterOn' => '剧院模式',
			'room.theaterOff' => '退出剧院模式',
			'room.statsRenderer' => '渲染',
			'room.statsProcess' => '进程',
			'room.shortcutsHelp' => '快捷键',
			'room.shortcutsHint' => '当前画面可用的按键',
			'room.shortcutPlayPause' => '播放 / 暂停',
			'room.shortcutFullscreen' => '全屏 / 退出全屏',
			'room.shortcutSystemFullscreen' => '系统全屏',
			'room.shortcutLeave' => '退出全屏，或离开房间',
			'room.shortcutVolumeUp' => '增大音量',
			'room.shortcutVolumeDown' => '减小音量',
			'room.shortcutMute' => '静音 / 取消静音',
			'room.keySpace' => '空格',
			'room.keyEscape' => 'Esc',
			'room.switchRoom' => '切换直播间',
			'room.switchOnAir' => '关注在播',
			'room.switchSource' => '来源列表',
			'room.switchSearch' => '搜索',
			'room.stats' => '播放统计',
			'room.statViewers' => '观看',
			'room.panelStops' => '停靠：',
			'room.panelStopsHint' => '拉穿最低档进竖屏全屏',
			'room.statWatched' => '已播',
			'room.startTime' => '开播时间',
			'room.titleLabel' => '标题',
			'room.watchDuration' => '观看时长',
			'room.switchEmpty' => '没有可切换的直播间',
			'room.switchLive' => '直播中',
			'room.followers' => '粉丝',
			'room.switchShowGrid' => '切换为网格',
			'room.switchShowList' => '切换为列表',
			'room.switchRefreshFollows' => '刷新关注',
			'room.switchRefreshingFollows' => ({required Object done, required Object total}) => '刷新关注中 ${done}/${total}',
			'room.switchSearchAllPlatforms' => '全平台搜索',
			'room.switchFilterHint' => '筛选列表，或回车搜索全平台直播间',
			'room.switchSearchEmptyAction' => ({required Object query}) => '在全平台搜索「${query}」',
			'room.switchWatching' => ({required Object name, required Object title}) => '正在观看 ${name} · ${title}',
			'room.cookieRefused' => '平台拒绝了存下的 Cookie，已改为匿名继续；请到账号页重新填写',
			'room.bilibiliGuestNames' => '当前以访客身份连接，B 站弹幕不会显示完整昵称',
			'room.bilibiliLoginExpired' => 'B 站登录似乎已失效：昵称全部被打码，请重新登录',
			'room.danmakuConnectFailed' => ({required Object reason}) => '弹幕连接失败（${reason}），直播画面不受影响',
			'room.danmakuConnectFailedToast' => '弹幕连接失败，直播画面不受影响',
			'room.chatCookieExpired' => '登录用的 Cookie 似乎已失效，弹幕没连上；请到账号页重新填写',
			'room.autoRoomSwitched' => ({required Object name}) => '当前房间不可看，已自动换到 ${name} 的直播间',
			'room.autoRoomSwitchStopped' => '关注列表里没有能自动换的直播间了',
			'room.tabSuperChats' => '醒目留言',
			'room.tabShield' => '屏蔽',
			'room.newMessagesBelow' => '以下为新消息',
			'room.newMessagesCount' => ({required Object count}) => '${count} 条新消息',
			'room.replayOpenFailed' => '回放打开失败',
			'room.replayOpen' => '看回放',
			'room.replayCatalog' => '回放目录',
			'room.replayCollections' => '回放合集',
			'room.replayEmpty' => '还没有回放',
			'room.replayFailed' => '回放加载失败',
			'room.replayQuality' => '画质',
			'room.replayParts' => '分段',
			'room.shortcutChatColumn' => '收起/展开聊天栏',
			'room.danmakuChip' => '弹幕',
			'room.danmakuChipOff' => '弹幕 关',
			'room.danmakuToOverlay' => '切换为滚动弹幕',
			'room.danmakuToBottom' => '切换为列表弹幕',
			'room.anchorVideos' => 'TA 的视频',
			'room.areaEntry' => '所属分区',
			'room.anchorVideosHint' => '查看 TA 在本平台的视频',
			'room.areaHint' => '打开该分区的直播间',
			'room.anchorVideosUnavailable' => '该主播暂时没有可看的视频',
			'room.areaUnavailable' => '没能找到这个分类',
			'room.replayLoginHint' => '回放需要登录后才能看到完整内容，可以先去登录。',
			'room.replayLoginAction' => '去登录',
			'room.recordLabelQuality' => '清晰度',
			'room.recordCheckEvery' => ({required Object seconds}) => '每 ${seconds} 秒检查一次',
			'room.recordFilesPane' => '录制文件',
			'room.replayDownloadUnsupported' => '这条回放的格式暂不支持下载',
			'room.siteCapabilityMissing' => '该站点没有房间或播放能力',
			'room.roomUnplayable' => '该房间暂时没有可播放的内容',
			'search.idleTitle' => '搜索',
			'search.idleDescription' => '输入关键词，搜索房间、主播或分区。',
			'search.suggestionsTitle' => '搜索建议',
			'search.targetsLabel' => '搜索目标',
			'search.tabRooms' => '房间',
			'search.tabAnchors' => '主播',
			'search.tabAreas' => '分区',
			'search.noResultsTitle' => '没有找到相关结果',
			'search.noResultsDescription' => '换个关键词，或切换到其他搜索目标。',
			'search.newSearch' => '换个关键词',
			'search.noLiveResultsTitle' => '没有正在直播的结果',
			'search.noLiveResultsDescription' => '离线结果已隐藏；可以显示离线直播间。',
			'search.inputRequired' => '请输入搜索关键词',
			'search.unsupportedTitle' => '该平台不支持搜索',
			'search.unsupportedDescription' => '请切换到其他平台再试。',
			'search.liveBadge' => '直播中',
			'search.offlineBadge' => '未开播',
			'search.scopeAll' => '全部',
			'search.historyTitle' => '搜索历史',
			'search.clearHistory' => '清空',
			'search.webSearch' => '网页搜索',
			'search.webSearchTitle' => '网页搜索',
			'search.webSearchUnavailable' => '该平台没有网页搜索',
			'search.webSearchUnsupportedTitle' => '当前平台不支持内嵌网页',
			'search.webSearchUnsupportedDescription' => '可以在系统浏览器中打开这个搜索页。',
			'search.webSearchOpenExternal' => '在浏览器中打开',
			'search.webSearchExternalFailed' => '无法打开系统浏览器',
			'search.webSearchFailed' => '页面加载失败',
			'search.searchFailed' => '搜索失败',
			'search.noCapability' => '该平台不支持站内搜索',
			'search.targetUnsupported' => '该平台不支持这类搜索结果',
			'search.timedOut' => '搜索超时，请稍后重试',
			'search.everyPlatformFailed' => '所有平台都搜索失败，请检查网络后重试',
			'search.sort' => '排序',
			'search.sortSmart' => '综合：直播→观众→粉丝',
			'search.sortPlatform' => '平台优先：按主页顺序',
			'search.sortAudience' => '观众优先',
			'search.sortFollowers' => '粉丝优先',
			'search.includeOffline' => '包含未开播',
			'search.filterTitle' => '筛选',
			'search.filterReset' => '重置',
			'search.linkDetected' => '检测到直播间链接',
			'search.linkOpen' => '打开直播间',
			'search.linkFailed' => '没有解析到直播间',
			'search.scopeTitle' => '搜索范围',
			'search.scopeHint' => '“全部”会同时搜索勾选的平台；至少保留一个。',
			'search.scopeDomestic' => '国内平台',
			'search.scopeOverseas' => '海外平台',
			'search.scopeDomesticOnly' => '仅国内',
			'search.scopeSelectAll' => '全选',
			'search.scopeApply' => '完成',
			'search.coverageLiveOnly' => ({required String site}) => '${site}：只能搜到正在直播的房间。',
			'search.coverageLiveAndOffline' => ({required String site}) => '${site}：能搜到直播中和部分未开播的房间，可用“包含未开播”筛选。',
			'search.coverageChannelLookup' => ({required String site}) => '${site}：只能用频道链接或频道号查找，能查到未开播的频道，不支持昵称和关键词。',
			'search.coverageRoomLookup' => ({required String site}) => '${site}：只能用房间号或直播链接查找，不支持昵称搜索。',
			'search.coverageShowcaseSnapshot' => ({required String site}) => '${site}：输入号码或粘贴链接可精确查找；其他关键词只在平台当前推荐的直播里按昵称筛选，搜不到未开播的主播。',
			'search.coverageLocalChannels' => ({required String site}) => '${site}：搜索本机已导入的频道。',
			'search.coverageUnavailable' => ({required String site}) => '${site}：暂不支持搜索，可从热门、分区进入，或粘贴直播链接。',
			'search.partialFailureTitle' => '部分平台没有返回结果',
			'search.partialFailureDescription' => ({required String platforms}) => '这些平台可能被网络或代理拦住了：${platforms}',
			'search.partialFailureRetry' => '重试',
			'search.partialFailureScope' => '调整范围',
			'search.webView2MissingTitle' => '缺少内嵌网页组件',
			'search.webView2MissingBody' => '当前 Windows 没有 WebView2，网页搜索可以改用系统浏览器，或先安装 WebView2。',
			'search.webView2Download' => '下载 WebView2',
			'search.webVersion' => '打开网页版',
			'search.webVersionTitle' => '这里没有内置列表',
			'search.webVersionDescription' => '可以在应用内打开该平台的网页版查看直播间。',
			'search.coverageShortLiveOnly' => '只能搜到正在直播的房间',
			'search.coverageShortLiveAndOffline' => '能搜到直播中和部分未开播的房间',
			'search.coverageShortChannelLookup' => '只能用频道链接或频道号查找',
			'search.coverageShortRoomLookup' => '只能用房间号或直播链接查找',
			'search.coverageShortShowcase' => '只在平台当前推荐的直播里按昵称筛选',
			'search.coverageShortLocal' => '搜索本机已导入的频道',
			'search.coverageShortUnavailable' => '暂不支持搜索',
			'search.noteKuaishou' => '快手：游客搜索可能受限；可在平台账号中登录后重试，或粘贴官方分享链接直接打开直播间。',
			'search.noteKuaishouShort' => '游客搜索可能受限；支持官方分享短链，可登录后重试',
			'search.noteAcfun' => 'AcFun：搜索作者，包含直播中和未开播作者；进入房间时重新确认开播状态，粉丝数不代表在线人数。',
			'search.noteAcfunShort' => '能搜到直播中和未开播的作者',
			'search.noteTwitcasting' => 'TwitCasting：关键词只能搜到正在直播的频道；粘贴频道链接可查到未开播的频道。',
			'search.noteTwitcastingShort' => '关键词只能搜到正在直播的频道',
			'search.noteKilakila' => '克拉克拉：可按昵称搜索主播，也可输入主播 UID 或粘贴主页、直播分享链接；开播状态进入直播间后确认。',
			'search.noteKilakilaShort' => '可按昵称、UID 或链接查找主播',
			'search.noteWeibo' => '微博：输入场次号或粘贴直播链接可精确查找；其他关键词只在当前推荐的直播里按昵称筛选，开播状态进入后确认。',
			'search.noteWeiboShort' => '只能用场次号或直播链接精确查找',
			'search.noteYoutube' => 'YouTube：关键词只能搜到正在直播的频道；粘贴频道链接、@名称或视频链接可查到未开播的频道。',
			'search.noteYoutubeShort' => '关键词只能搜到正在直播的频道',
			'search.scopeTagAnchors' => '主播',
			'search.scopeTagWeb' => '网页',
			'search.scopeTagsHint' => '“主播”：能搜主播；“网页”：能打开平台的网页搜索。',
			'search.scopeSummary' => ({required String count}) => '同时搜索 ${count} 个平台，各平台能搜到的范围不同，点此查看。',
			'search.scopeSummaryExcluded' => ({required String count, required String total, required String excluded}) => '同时搜索 ${count} 个平台（共 ${total} 个，已排除 ${excluded} 个），点此查看或修改。',
			'search.anchorUnsupported' => ({required String site}) => '${site} 不支持主播搜索，请切换到“直播间”。',
			'search.anchorPlatforms' => ({required String sites}) => '主播搜索支持：${sites}。',
			'search.webSearchUnavailableDesc' => '链接无效或站点还没有网页版，稍后再试。',
			'settings.navGeneral' => '浏览与窗口',
			'settings.navPersonalization' => '个性化',
			'settings.navLive' => '直播',
			'settings.navLiveSources' => '直播资源',
			'settings.navPlaybackPreferences' => '播放偏好',
			'settings.navSystem' => '系统',
			'settings.navDataCache' => '数据与缓存',
			'settings.navAppearance' => '外观',
			'settings.navPlayback' => '播放',
			'settings.navSites' => '站点',
			'settings.navIptv' => '节目单与更新',
			'settings.navVod' => '账号与清晰度',
			'settings.navData' => '观看数据',
			'settings.navBackup' => '备份与恢复',
			'settings.navAbout' => '版本与许可',
			'settings.navBrowsing' => '浏览',
			'settings.navWindow' => '窗口设置',
			'settings.navStartup' => '启动与退出',
			'settings.navAccounts' => '账号管理',
			'settings.navTheme' => '主题与颜色',
			'settings.navTypography' => '字体与字号',
			'settings.qualityAudioTitle' => '画质与声音',
			'settings.qualityAudioDescription' => '默认清晰度、音量与后台播放。',
			'settings.kernelAdvancedTitle' => '内核高级参数',
			'settings.kernelAdvancedDescription' => '输出、同步与解码高级项，仅 mpv。',
			'settings.betterPlayerAdvanced' => 'Better Player 高级设置',
			'settings.betterPlayerAdvancedDescription' => '缓冲、缓存与画面旋转，Better Player 内核的选项。',
			'settings.betterPlayerAdvancedNote' => '更改对之后打开的视频生效；画面旋转在重新进入模块后应用。',
			'settings.betterPlayerBuffering' => '缓冲策略',
			'settings.betterPlayerBufferingDesc' => '起播与卡顿后预缓冲的时长：低延迟更快出画，大缓冲更抗网络抖动。',
			'settings.betterPlayerBufferingStandard' => '标准',
			'settings.betterPlayerBufferingLowLatency' => '低延迟',
			'settings.betterPlayerBufferingLarge' => '大缓冲',
			'settings.betterPlayerCache' => '视频缓存',
			'settings.betterPlayerCacheDesc' => '缓存看过的在线视频分片，重看与拖回不再重新下载。',
			'settings.betterPlayerRotation' => '画面旋转',
			'settings.betterPlayerRotationDesc' => '修正画面方向颠倒的源。',
			'settings.webdavSyncTitle' => 'WebDAV 网盘',
			'settings.webdavSyncDescription' => '多个 WebDAV 账号的文件管理与备份。',
			'settings.closeExitGroup' => '关闭与退出',
			'settings.navQuality' => '画质',
			'settings.navAudio' => '音频与音量',
			'settings.navPicture' => '画面与浮窗',
			_ => null,
		} ?? switch (path) {
			'settings.navFloatingWindow' => '小窗与画中画',
			'settings.groupAbout' => '关于',
			'settings.generalDescription' => '浏览、窗口与启动设置。',
			'settings.appearanceDescription' => '主题、字体与配色。',
			'settings.personalizationDescription' => '主题、外观、背景与导航。',
			'settings.liveSettingsDescription' => '直播资源、弹幕与录制。',
			'settings.liveSourcesDescription' => '平台、账号与自动刷新。',
			'settings.playbackSettingsDescription' => '播放偏好与播放器内核。',
			'settings.systemDescription' => '浏览、网络、诊断、数据与备份。',
			'settings.dataCacheDescription' => '观看数据与封面缓存。',
			'settings.personalizationChooseTheme' => '选择要应用的主题',
			'settings.sitesDescription' => '平台显示、账号、标签与各平台设置。',
			'settings.iptvDescription' => '节目单自动更新与来源同步。',
			'settings.vodDescription' => 'B 站账号、默认清晰度与站点行为。',
			'settings.dataDescription' => '直播观看历史与关注数据。',
			'settings.backupDescription' => '本地备份、恢复与 WebDAV 同步。',
			'settings.aboutDescription' => '版本、开源许可与项目链接。',
			'settings.browsingPageDescription' => '卡片、列表与观众指标的显示。',
			'settings.windowPageDescription' => '标题栏、房间窗口、尺寸与刷新率。',
			'settings.startupPageDescription' => '开机启动、启动动画与定时关机。',
			'settings.accountsPageDescription' => '各平台账号与授权。',
			'settings.themePageDescription' => '主题模式、配色与字体字号。',
			'settings.typographyPageDescription' => '字体、文本缩放与各级字号。',
			'settings.audioPageDescription' => '默认音量、静音与后台音频。',
			'settings.picturePageDescription' => '画面比例、悬浮窗与画中画。',
			'settings.sharedPictureEntry' => '播放画面',
			'settings.sharedSoundEntryDesc' => '本模块播放器会遵守的声音项。',
			'settings.sharedSoundEntry' => '声音与后台',
			'settings.sharedPictureEntryDesc' => '本模块播放器会遵守的画面项。',
			'settings.floatingWindowPageDescription' => '悬浮窗与画中画的大小、位置与置顶。',
			'settings.pictureDisplayGroup' => '画面显示',
			'settings.floatWindowGroup' => '应用内悬浮窗',
			'settings.pipGroup' => '系统画中画',
			'settings.appearance' => '外观',
			'settings.themeMode' => '主题',
			'settings.themeModeSystem' => '跟随系统',
			'settings.themeModeLight' => '浅色',
			'settings.themeModeDark' => '深色',
			'settings.followBackgroundTone' => '跟随背景明暗',
			'settings.followBackgroundToneDescription' => '有背景时按壁纸明暗自动选深浅色。',
			'settings.language' => '语言',
			'settings.about' => '关于',
			'settings.refreshRateGroup' => '显示',
			'settings.refreshRateDisplay' => '刷新率',
			'settings.refreshRateRefresh' => '重新读取刷新率',
			'settings.refreshRateCurrentMax' => ({required Object current, required Object max}) => '当前 ${current} · 最高 ${max}',
			'settings.refreshRateUnknown' => '未知',
			'settings.refreshRateLowPower' => '低电量模式',
			'settings.refreshRateMode' => '刷新率模式',
			'settings.refreshRateModeDesc' => '节能跟随系统；均衡仅操作时升频；性能始终最高。',
			'settings.refreshRatePowerSaving' => '节能',
			'settings.refreshRateBalanced' => '均衡（交互自适应）',
			'settings.refreshRatePerformance' => '性能（最高刷新率）',
			'settings.refreshRateReadOnly' => '此平台只支持读取刷新率',
			'settings.refreshRateReadOnlyDesc' => '系统未开放接口，显示实际值。',
			'settings.refreshRateMatchVideo' => '播放时匹配视频帧率',
			'settings.refreshRateMatchVideoDesc' => '取帧率的整数倍，画面更匀。',
			'settings.refreshRateMatchVideoSingle' => ({required Object rate}) => '这台设备只有 ${rate} Hz，用不上',
			'settings.refreshRateMatchVideoUnsupported' => '此设备的系统接口不支持按视频内容切换刷新率',
			'settings.autoCheckUpdate' => '启动时自动检查更新',
			'settings.autoCheckUpdateDesc' => '启动时静默检查一次。',
			'settings.windowSize' => '窗口尺寸',
			'settings.windowSizeDesc' => '启动时的窗口大小。',
			'settings.windowWidth' => '宽度',
			'settings.windowHeight' => '高度',
			'settings.windowSizeRangeHint' => '宽 400–16384、高 300–16384（逻辑像素）。',
			'settings.windowSizeOutOfRange' => '尺寸超出范围：宽 400–16384，高 300–16384。',
			'settings.windowSizeApplyFailed' => '窗口尺寸应用失败。',
			'settings.windowSizeApplied' => '窗口尺寸已应用。',
			'settings.startup' => '开机启动',
			'settings.startupDesc' => '登录系统后自动打开应用。',
			'settings.startupFailed' => '开机启动设置失败',
			'settings.splashAnimation' => '启动动画',
			'settings.splashAnimationDesc' => '启动时先显示应用标记。',
			'settings.configPreview' => '配置预览',
			'settings.configPreviewDesc' => '当前配置的只读 JSON。',
			'settings.configPreviewCopy' => '复制',
			'settings.configPreviewCopied' => '配置已复制',
			'settings.autoShutdownGroup' => '定时关机',
			'settings.autoShutdown' => '启用定时关机',
			'settings.autoShutdownDesc' => '倒计时结束自动退出。',
			'settings.autoShutdownDuration' => '关机倒计时',
			'settings.autoShutdownRemaining' => ({required Object time}) => '剩余 ${time}',
			'settings.autoShutdownMinutes' => ({required Object count}) => '${count} 分钟',
			'settings.autoShutdownPreset' => ({required Object minutes}) => '${minutes} 分钟',
			'settings.autoShutdownCustom' => '自定义分钟数',
			'settings.autoShutdownRange' => '范围 1–525600 分钟。',
			'settings.autoShutdownInvalid' => '请输入 1–525600 之间的分钟数。',
			'settings.autoShutdownSaved' => '关机时长已设置。',
			'settings.refreshRateFailed' => '刷新率读取失败',
			'settings.refreshRateApplyFailed' => '刷新率请求未生效',
			'settings.refreshRateMultiMonitor' => ({required Object count}) => '检测到 ${count} 台显示器',
			'settings.refreshRateMultiMonitorDesc' => '刷新率读数来自当前窗口所在的那一台显示器。',
			'settings.sitesDisplay' => '平台显示',
			'settings.sitesDisplayDesc' => '关闭的平台从各列表里隐藏。',
			'settings.sitesGroupCore' => '平台',
			'settings.sitesGroupPlayback' => '特殊平台设置',
			'settings.sitesShowAll' => '全部打开',
			'settings.sitesHideAll' => '全部关闭',
			'settings.sitesReset' => '重置',
			'settings.sitesResetDesc' => '显示、顺序与首选平台都回到应用自带的默认。',
			'settings.sitesGroupList' => '平台',
			'settings.aboutVersion' => '版本',
			'settings.aboutProject' => '项目主页',
			'settings.aboutLicense' => '开源许可',
			'settings.aboutLicenseDesc' => '本应用使用的开源组件。',
			'settings.themeSeed' => '主题色',
			'settings.themeSeedSystem' => '跟随系统取色',
			'settings.themeSeedDescription' => '用于按钮、选中态和强调色。',
			'settings.themeSeedDynamic' => '跟随系统动态取色',
			'settings.themeSeedDynamicDescription' => '开启时由系统取色，关闭可自选。',
			'settings.dynamicColor' => '动态取色',
			'settings.dynamicColorDescription' => '用系统壁纸或强调色生成主题。',
			'settings.themeColorTitle' => '主题色',
			'settings.themeColorPresets' => '预设颜色',
			'settings.themeColorCustom' => '自定义颜色',
			'settings.themeColorHex' => '十六进制颜色',
			'settings.themeColorHexInvalid' => '请输入 6 位或 8 位十六进制颜色，例如 #2196F3。',
			'settings.themeColorHue' => '色相',
			'settings.themeColorSaturation' => '饱和度与明度',
			'settings.seedBlue' => '蓝',
			'settings.seedNavy' => '藏青',
			'settings.seedGraphite' => '石墨',
			'settings.seedOxblood' => '绛红',
			'settings.seedForest' => '森绿',
			'settings.seedIndigo' => '靛蓝',
			'settings.corners' => '圆角',
			'settings.cornersStandard' => '标准',
			'settings.cornersSharp' => '锐利',
			'settings.cornersSoft' => '柔和',
			'settings.cornersPill' => '胶囊',
			'settings.density' => '控件密度',
			'settings.densitySystem' => '跟随平台',
			'settings.densityCompact' => '紧凑',
			'settings.densityTouch' => '触控',
			'settings.languageSystem' => '跟随系统',
			'settings.languageSimplifiedChinese' => '简体中文',
			'settings.languageEnglish' => 'English',
			'settings.refreshGroup' => '刷新',
			'settings.followsAutoRefresh' => '关注自动刷新',
			'settings.followsAutoRefreshDesc' => '停留在关注页时按间隔刷新关注列表。',
			'settings.autoRoomSwitch' => '当前房间不可看时自动换到下一个关注',
			'settings.autoRoomSwitchDesc' => '下播或播不了时，换下一个在播关注。',
			'settings.liveAlert' => '开播提醒',
			'settings.liveAlertDesc' => '关注开播时发系统通知。',
			'settings.liveAlertTags' => '提醒标签',
			'settings.liveAlertTagsDesc' => '只提醒带所选标签的关注。',
			'settings.liveAlertTagsAll' => '全部关注',
			'settings.liveAlertTagsNone' => '还没有标签；提醒将覆盖全部关注。',
			'settings.liveAlertTagCount' => ({required Object selected}) => '已选 ${selected} 个',
			'settings.liveAlertFallbackTitle' => ({required Object platform, required Object roomId}) => '${platform} 房间 ${roomId}',
			'settings.liveAlertNotificationBody' => ({required Object name, required Object platform}) => '${name} 正在 ${platform} 直播',
			'settings.refreshInterval' => '刷新间隔',
			'settings.navNetwork' => '网络',
			'settings.proxy' => '应用代理',
			'settings.proxyHost' => '主机',
			'settings.proxyHostDesc' => '代理服务器地址。',
			'settings.proxyPort' => '端口',
			'settings.proxyPortDesc' => '代理服务器端口。',
			'settings.proxyPortInvalid' => '端口需在 1 – 65535 之间。',
			'settings.proxyUsername' => '用户名',
			'settings.proxyUsernameDesc' => '代理需要认证时填写。',
			'settings.proxyPassword' => '密码',
			'settings.proxyPasswordDesc' => '存在系统钥匙串，不随备份导出。',
			'settings.proxyPasswordSaved' => '已保存',
			'settings.proxyPasswordNone' => '未设置',
			'settings.proxyPasswordReplace' => '输入新密码以替换',
			'settings.proxyPasswordClear' => '清除已保存的密码',
			'settings.proxyPasswordClearDesc' => '清除后按无认证方式访问。',
			'settings.proxyModeOff' => '不使用代理',
			'settings.proxyModeOffDesc' => '点播、节目单与备份的请求都直连。',
			'settings.proxyModeSystem' => '跟随系统代理',
			'settings.proxyModeSystemDesc' => '跟随系统配置的 HTTP 代理。',
			'settings.proxyModeManual' => '手动代理',
			'settings.proxyModeManualDesc' => '使用下方填写的主机与端口。',
			'settings.proxySystemProbing' => '正在检测系统代理…',
			'settings.proxySystemResolved' => ({required Object host}) => '系统代理：${host}',
			'settings.proxySystemNone' => '未检测到系统代理，当前直连。',
			'settings.proxySystemNotExpressible' => '系统代理是 PAC 脚本或非 HTTP 代理，无法自动套用；请改用手动代理。',
			'settings.proxySystemUnsupported' => '当前平台没有可读的系统代理设置；请改用手动代理。',
			'settings.proxySystemFailed' => '系统代理检测失败，当前直连。',
			'settings.proxySystemRecheck' => '重新检测系统代理',
			'settings.proxySystemRecheckDesc' => '不重启应用重新检测。',
			'settings.githubMirrorTitle' => 'GitHub 加速',
			'settings.githubMirrorMode' => '下载方式',
			'settings.githubMirrorModeDesc' => 'GitHub 资源的下载地址。',
			'settings.githubMirrorOff' => '默认（不加速）',
			'settings.githubMirrorOfficial' => '官方源 · 可能较慢',
			'settings.githubMirrorCustom' => '自定义…',
			'settings.githubMirrorCustomDetail' => '自填镜像域名',
			'settings.githubMirrorCustomDomain' => '自定义加速域名',
			'settings.githubMirrorCustomDesc' => '以 https:// 开头，拼在原始地址前。',
			'settings.githubMirrorList' => '镜像地址',
			'settings.githubMirrorRefresh' => '从远程更新',
			'settings.githubMirrorRefreshing' => '正在获取远程镜像…',
			'settings.githubMirrorNever' => '尚未获取远程镜像。',
			'settings.githubMirrorUpdated' => ({required Object time}) => '远程更新于 ${time}',
			'settings.githubMirrorFailed' => ({required Object error}) => '远程获取失败：${error}',
			'settings.githubMirrorAdd' => '添加镜像地址',
			'settings.githubMirrorAddTitle' => '添加镜像地址',
			'settings.githubMirrorAddDesc' => '镜像域名，拼在原始地址前。',
			'settings.githubMirrorAddInvalid' => '地址无效：需要以 https:// 开头',
			'settings.githubMirrorEmpty' => '没有可用的镜像地址。',
			'settings.githubMirrorRemoveTitle' => '删除镜像地址',
			'settings.githubMirrorRemoveDesc' => ({required Object url}) => '把 ${url} 从列表移除。内置地址可从「恢复内置镜像」找回，自定义地址需要重新添加。',
			'settings.githubMirrorRestore' => '恢复内置镜像',
			'settings.githubMirrorSourceBuiltin' => '内置',
			'settings.githubMirrorSourceRemote' => '远程',
			'settings.githubMirrorSourceCustom' => '自定义',
			'settings.githubMirrorStrategyPrefix' => '前缀代理',
			'settings.githubMirrorStrategyRaw' => '替换 Raw 域名',
			'settings.githubMirrorStrategyJsdelivr' => 'jsDelivr 路径',
			'settings.toolsOrder' => '工具区排序',
			'settings.toolsOrderDesc' => '侧栏分区线下方工具的显示顺序。',
			'settings.moveUp' => '上移',
			'settings.moveDown' => '下移',
			'settings.navShield' => '弹幕屏蔽',
			'settings.shieldDescription' => '关键词、用户与相似弹幕的过滤。',
			'settings.danmakuList' => '弹幕列表',
			'settings.danmakuInteractionGroup' => '弹幕交互',
			'settings.danmakuChatListGroup' => '聊天列表',
			'settings.danmakuChatGiftLines' => '礼物行',
			'settings.danmakuChatGiftLinesDesc' => '在聊天列显示礼物消息行。',
			'settings.danmakuChatGiftsAboveTier' => '只看值钱礼物',
			'settings.danmakuChatGiftsAboveTierDesc' => '廉价礼物不进聊天列。',
			'settings.styleTapInteraction' => '点按弹幕',
			'settings.styleTapInteractionDesc' => '可复制、屏蔽；关闭后只切换控制条。',
			'settings.styleLongPressInteraction' => '长按弹幕',
			'settings.styleLongPressInteractionDesc' => '与点按同一菜单；关闭后长按不命中弹幕。',
			'settings.danmakuStyleGroup' => '弹幕样式',
			'settings.danmakuDisplayDescription' => '聊天列表显示谁、显示什么、怎么排。',
			'settings.danmakuPreviewHint' => '真实引擎按当前设置绘制的样例。',
			'settings.danmakuPreviewSample' => '实时样例',
			'settings.danmakuPreview' => '弹幕样式',
			'settings.danmakuSampleLine1' => '前方高能预警',
			'settings.danmakuSampleLine2' => '这画面也太好看了吧',
			'settings.danmakuSampleLine3' => '主播的声音很治愈啊～',
			'settings.danmakuSampleLine4' => '233333 名场面来了',
			'settings.danmakuSampleLine5' => '礼物特效好炫！',
			'settings.danmakuSampleLine6' => '顶上去给后来的人看看，这条比较长一点',
			'settings.danmakuSamplePinnedTop' => '这是一条置顶弹幕',
			'settings.danmakuSamplePinnedBottom' => '这是一条置底弹幕',
			'settings.danmakuSectionText' => '文字',
			'settings.danmakuSectionEffects' => '效果',
			'settings.danmakuSectionLayout' => '布局',
			'settings.danmakuSectionPerformance' => '性能',
			'settings.danmakuSectionMini' => '小窗',
			'settings.danmakuColorTitle' => '选择颜色',
			'settings.danmakuColorPresets' => '预设颜色',
			'settings.danmakuColorHex' => '十六进制颜色',
			'settings.danmakuColorHexInvalid' => '请输入 6 位或 8 位十六进制颜色，例如 #2196F3。',
			'settings.danmakuColorHue' => '色相',
			'settings.danmakuColorSaturation' => '饱和度与明度',
			'settings.danmakuFixedGroup' => '固定弹幕',
			'settings.danmakuFont' => '弹幕字体',
			'settings.danmakuFontDescription' => '仅用于画面弹幕，聊天列表沿用界面字体。',
			'settings.danmakuFontManagerDescription' => 'MiSans 内置，也可换弹幕字体。',
			'settings.styleAdvanced' => '高级设置',
			'settings.styleFontSize' => '大小',
			'settings.styleFontWeight' => '粗细',
			'settings.styleLetterSpacing' => '文字间距',
			'settings.styleWeightThin' => '极细',
			'settings.styleWeightExtraLight' => '很细',
			'settings.styleWeightLight' => '偏细',
			'settings.styleWeightNormal' => '正常',
			'settings.styleWeightMedium' => '稍粗',
			'settings.styleWeightSemiBold' => '中粗',
			'settings.styleWeightBold' => '粗体',
			'settings.styleWeightExtraBold' => '很粗',
			'settings.styleWeightBlack' => '特粗',
			'settings.styleSpeed' => '速度',
			'settings.styleArea' => '占用高度',
			'settings.fixedTopTitle' => '固定顶部',
			'settings.fixedBottomTitle' => '固定底部',
			'settings.fixedDurationTitle' => '停留时长',
			'settings.styleOpacity' => '不透明度',
			'settings.styleStroke' => '描边',
			'settings.styleStrokeWidth' => '宽度',
			'settings.styleFpsFollow' => '帧率跟随屏幕',
			'settings.styleFps' => '帧率',
			'settings.styleFpsValue' => ({required Object count}) => '${count} FPS',
			'settings.styleMaxVisible' => '同屏上限',
			'settings.styleMaxVisibleValue' => ({required Object count}) => '${count} 条',
			'settings.styleMassMode' => '海量模式',
			'settings.styleMassModeDesc' => '同屏上限提到 1000 条，实时渲染。',
			'settings.styleItalic' => '斜体',
			'settings.styleTextColor' => '文字颜色',
			'settings.styleStrokeColor' => '描边颜色',
			'settings.styleShadow' => '阴影',
			'settings.styleShadowColor' => '阴影颜色',
			'settings.styleShadowBlur' => '模糊',
			'settings.styleShadowOffsetX' => '水平偏移',
			'settings.styleShadowOffsetY' => '垂直偏移',
			'settings.danmakuLaneGroup' => '轨道与安全区',
			'settings.styleTrackHeight' => '轨道高度',
			'settings.styleEmojiSize' => '表情大小',
			'settings.styleOverlapGap' => '安全间距',
			'settings.styleSafeArea' => '避开安全区',
			'settings.styleMaxPending' => '队列上限',
			'settings.styleMaxPendingAge' => '队列最长等待',
			'settings.styleEmitInterval' => '发送间隔',
			'settings.styleRasterize' => '文字光栅化',
			'settings.styleBarragePool' => '对象池',
			'settings.stylePictureCache' => '图片缓存',
			'settings.styleTextCache' => '文字缓存',
			'settings.styleRasterCache' => '光栅缓存上限',
			'settings.danmakuColorWhite' => '白色',
			'settings.danmakuColorBlack' => '黑色',
			'settings.danmakuColorRed' => '红色',
			'settings.danmakuColorOrange' => '橙色',
			'settings.danmakuColorYellow' => '黄色',
			'settings.danmakuColorGreen' => '绿色',
			'settings.danmakuColorCyan' => '青色',
			'settings.danmakuColorBlue' => '蓝色',
			'settings.danmakuColorPurple' => '紫色',
			'settings.danmakuColorPink' => '粉色',
			'settings.danmakuSaveGroup' => '弹幕保存格式',
			'settings.danmakuSaveFormats' => '保存格式',
			'settings.danmakuSaveExtension' => '扩展名',
			'settings.danmakuFormatXml' => 'XML 弹幕',
			'settings.danmakuFormatJson' => 'JSON 弹幕',
			'settings.danmakuFormatAss' => 'ASS 字幕',
			'settings.danmakuFormatSrt' => 'SRT 字幕',
			'settings.danmakuFormatTxt' => '纯文本',
			'settings.pipDanmakuScaleAuto' => '自动比例',
			'settings.pipDanmakuScale' => '手动比例',
			'settings.styleReset' => '恢复默认',
			'settings.styleResetDesc' => '将弹幕样式的全部调整（文字、效果、布局、性能、置顶置底与画中画缩放）恢复为默认值。',
			'settings.preset' => '预设',
			'settings.windowGroup' => '窗口',
			'settings.roomWindow' => '直播间在独立窗口打开',
			'settings.roomWindowDesc' => '每个直播间独立窗口；关闭则主窗口内浏览。仅桌面端。',
			'settings.closeAction' => '关闭窗口时',
			'settings.closeActionDesc' => '隐藏到托盘后仍在运行。',
			'settings.closeQuit' => '退出应用',
			'settings.closeMinimise' => '最小化到任务栏',
			'settings.closeHideToTray' => '隐藏到托盘',
			'settings.noExitConfirm' => '退出不再询问',
			'settings.noExitConfirmDescription' => '关闭则每次关闭前先确认。',
			'settings.closeWindowTitle' => '关闭窗口',
			'settings.closeWindowQuestion' => '要退出应用，还是最小化后继续运行？',
			'settings.closeDontAskAgain' => '不再询问',
			'settings.trayShow' => '显示主窗口',
			'settings.trayHide' => '隐藏到托盘',
			'settings.trayScreenshot' => '截图',
			'settings.traySoundOn' => '打开声音',
			'settings.traySoundOff' => '关闭声音',
			'settings.trayScreenshotSaved' => ({required Object path}) => '已保存到 ${path}',
			'settings.trayScreenshotFailed' => '截图失败：没有正在播放的房间或引擎不支持',
			'settings.trayNowPlaying' => '正在播放',
			'settings.trayPlayingCount' => ({required int count}) => '播放中（${count}）',
			'settings.trayOpenPlayer' => '打开播放器',
			'settings.trayOpenQueue' => '打开播放队列',
			'settings.trayOpenGuide' => '节目单',
			'settings.trayRewind' => '后退 10 秒',
			'settings.trayForward' => '前进 10 秒',
			'settings.trayPreviousPart' => '上一分P',
			'settings.trayNextPart' => '下一分P',
			'settings.trayPreviousEpisode' => '上一集',
			'settings.trayNextEpisode' => '下一集',
			'settings.trayStartRecording' => '开始录制',
			'settings.trayStopRecording' => '停止录制',
			'settings.trayStopAllRecordings' => '停止全部录制',
			'settings.trayRecordingCount' => ({required int count}) => '录制中（${count}）',
			'settings.trayDownloads' => '下载任务',
			'settings.trayPauseAll' => '全部暂停',
			'settings.trayResumeAll' => '全部继续',
			'settings.trayRecordingCenter' => '录制中心',
			'settings.trayModuleHome' => '模块主页',
			'settings.trayStopAllPlayback' => '全部停止播放',
			'settings.trayClosePlayer' => '关闭播放器',
			'settings.trayOpenChat' => '打开聊天',
			'settings.trayRecording' => '正在录制',
			'settings.trayQuitRecordingTitle' => '停止录制并退出？',
			'settings.trayQuitRecordingBody' => ({required int count}) => '退出前将停止并保存 ${count} 个录制任务。',
			'settings.trayQuitRecordingConfirm' => '停止并退出',
			'settings.font' => '字体',
			'settings.fontDescription' => 'MiSans 随应用打包，可更换字体。',
			'settings.fontDefault' => 'MiSans（默认）',
			'settings.fontSystemChinese' => '系统字体',
			'settings.fontManagerTitle' => '字体管理',
			'settings.fontManagerSubtitle' => '选择你喜欢的字体，让界面更符合你的审美。',
			'settings.fontManagerSample' => '纯粹直播',
			'settings.fontManagerLocal' => '本地字体',
			'settings.fontManagerPreviewPending' => '下载后可预览',
			'settings.fontManagerGoogle' => 'Google 字体',
			'settings.fontManagerDescription' => 'MiSans 内置，也可换界面字体。',
			'settings.fontManagerSystemDescription' => ({required Object face}) => '由系统提供，本机使用 ${face}。',
			'settings.fontManagerBundledNote' => '随应用打包，所有平台默认使用。',
			'settings.fontManagerGoogleNote' => '首次选择时从 Google Fonts 获取并缓存在本机，之后离线可用。',
			'settings.fontManagerFreeFontNote' => '来自免费商用字体库，首次使用时下载并保存在本机。',
			'settings.fontManagerInUse' => '使用中',
			'settings.fontManagerDefaultBadge' => '默认',
			'settings.fontManagerReset' => '恢复默认',
			'settings.fontManagerFilterAll' => '全部',
			'settings.fontManagerCategory' => '分类',
			'settings.fontManagerCount' => ({required Object count}) => '共 ${count} 款字体',
			'settings.fontManagerUse' => '使用',
			'settings.fontManagerDownloading' => ({required Object percent}) => '下载中 ${percent}%',
			'settings.fontManagerDownloadFailed' => '下载失败',
			'settings.fontManagerDownloaded' => '已下载',
			'settings.fontManagerNotDownloaded' => '未下载',
			'settings.fontManagerDeleteFont' => '删除已下载的字体',
			'settings.fontManagerDeleteQuestion' => ({required Object name}) => '删除「${name}」在本机的字体文件？之后可再次下载。',
			'settings.fontManagerNoResults' => '没有找到匹配的字体。',
			'settings.fontManagerFilterLabel' => '筛选字体',
			'settings.fontManagerSearchPlaceholder' => '搜索字体名称',
			'settings.fontManagerPageLabel' => '字体列表翻页',
			'settings.fontManagerColumnSize' => '大小',
			'settings.fontManagerColumnFont' => '字体',
			'settings.fontManagerColumnActions' => '操作',
			'settings.fontManagerScriptChinese' => '中文字体',
			'settings.fontManagerCopyName' => '复制字体名称',
			'settings.fontManagerDownload' => '下载',
			'settings.fontManagerDownloadingShort' => '下载中',
			'settings.fontManagerDetails' => '显示与设置',
			'settings.fontManagerLoadedCount' => ({required Object shown, required Object total}) => '已加载 ${shown} / ${total}',
			'settings.fontManagerLoadingMore' => '正在加载更多…',
			'settings.fontCategoryHeiti' => '黑体',
			'settings.fontCategorySongti' => '宋体',
			'settings.fontCategoryKaiti' => '楷体',
			'settings.fontCategoryArt' => '艺术体',
			'settings.fontCategoryHandwriting' => '手绘体',
			'settings.fontCategoryEnglish' => '英文',
			'settings.fontCategorySerif' => '衬线',
			'settings.fontCategorySansSerif' => '无衬线',
			'settings.fontCategoryDisplay' => '展示',
			'settings.fontCategoryMonospace' => '等宽',
			'settings.fontCategoryOther' => '其他',
			'settings.textScale' => '文本缩放',
			'settings.textScaleDescription' => '按比例缩放全应用文字；100% 为原始大小。',
			'settings.backHome' => '返回应用',
			'settings.navCache' => '缓存',
			'settings.cacheDescription' => '图片按用途分别缓存，容量、策略与清理。',
			'settings.cacheSize' => '当前缓存大小',
			'settings.cacheRefresh' => '刷新',
			'settings.cacheClear' => '清除缓存',
			'settings.cacheLimit' => '最大缓存容量',
			'settings.cacheLimitDesc' => '达到上限时按优先级和最近使用时间清理。',
			'settings.cacheFileCount' => '缓存文件数',
			'settings.cacheHitRate' => '缓存命中率',
			'settings.cacheApiMemory' => '接口内存缓存',
			'settings.cacheLastCleanup' => '最后清理',
			'settings.cacheNever' => '尚未清理',
			'settings.cacheDiskUnavailable' => '缓存目录不可用，当前仅使用内存与网络。',
			'settings.cacheStatsFailed' => '读取缓存统计失败',
			'settings.cacheCategoryBreakdown' => '按类型查看',
			'settings.cacheCategoryCover' => '封面',
			'settings.cacheCategoryAvatar' => '头像',
			'settings.cacheCategoryIcon' => '图标',
			'settings.cacheCategoryEmote' => '表情与徽章',
			'settings.cacheCategoryAlbum' => '专辑封面',
			'settings.cacheCategoryWallpaper' => '壁纸与背景',
			'settings.cacheCategoryPreview' => '预览与搜索缩略图',
			'settings.cacheCategoryOther' => '其他',
			'settings.cacheImagesSection' => '图片缓存',
			'settings.cacheDiskEnabled' => '启用图片磁盘缓存',
			'settings.cacheDiskEnabledDesc' => '关闭后图片只走内存。',
			'settings.cacheFreshness' => '缓存策略',
			'settings.cacheFreshnessDesc' => '更新优先换新封面，省流量。',
			'settings.cacheFreshnessFresh' => '更新优先',
			'settings.cacheFreshnessBalanced' => '均衡',
			'settings.cacheFreshnessThrifty' => '省流量',
			'settings.cacheAutoClean' => '过期缓存自动清理',
			'settings.cacheAutoCleanDesc' => '启动与空闲时删除已超过可回退期的缓存。',
			'settings.cacheClearExpired' => '清理过期缓存',
			'settings.cacheClearExpiredDesc' => '删除已过期的图片；未过期的封面和头像保留。',
			'settings.cacheClearImages' => '清理图片缓存',
			'settings.cacheClearImagesDesc' => '删除所有临时图片；不影响下载、录制和收藏。',
			'settings.cacheClearAll' => '清理全部缓存',
			'settings.cacheClearAllDesc' => '清空所有临时缓存；下载与收藏不受影响。',
			'settings.cacheClearDone' => ({required Object size}) => '已释放 ${size}',
			'settings.cacheClearPartial' => ({required Object count}) => '${count} 个文件正在使用，下次清理再试',
			'settings.cacheClearFailed' => '清理失败，请稍后再试',
			'settings.preferPlatform' => '首选平台',
			'settings.preferPlatformDesc' => '热门与分区的优先平台。',
			'settings.preferPlatformNone' => '未设置',
			'settings.preferPlatformFilterHint' => '搜索平台',
			'settings.preferPlatformFilterEmpty' => '没有匹配的平台',
			'settings.navNavigation' => '导航栏',
			'settings.navRefresh' => '自动刷新',
			'settings.navProxy' => '网络代理',
			'settings.tvGroup' => '电视',
			'settings.settingsMore' => '更多设置',
			'settings.navMenuOrder' => '菜单顺序',
			'settings.navigationDescription' => '首页菜单与工具区各自的显示与排序。',
			'settings.refreshDescription' => '关注列表与直播缩略图的自动刷新。',
			'settings.proxyDescription' => '应用级网络代理，所有站点请求都走它。',
			'settings.searchSettings' => '搜索设置',
			'settings.searchNoResults' => '没有匹配的设置',
			'settings.browseLayoutGroup' => '卡片布局',
			'settings.browseColumns' => '每行卡片数',
			'settings.browseColumnsHint' => '设了具体列数时，更宽的窗口会自动加列，卡片不会跟着变宽。',
			'settings.browseAuto' => '自动',
			'settings.phoneColumns' => '手机端每行卡片数',
			'settings.crossSpacing' => '列间距',
			'settings.crossSpacingDescription' => '卡片网格里左右两张卡片之间的距离。',
			'settings.mainSpacing' => '行间距',
			'settings.mainSpacingDescription' => '卡片网格里上下两行之间的距离。',
			'settings.vodPlayback' => '视频播放',
			'settings.navVodPlayback' => '播放设置',
			'settings.navVodInterface' => '界面设置',
			'settings.vodInterfaceDescription' => '视频页显示哪些内容：详情区的开关。',
			'settings.vodPlaybackDescription' => '默认倍速、播完动作与详情显示。',
			'settings.navMusic' => '音乐',
			'settings.musicSettingsDescription' => '播放、音效、歌词、音源与下载。',
			'settings.navBiliMusic' => 'B站音乐',
			'settings.biliMusicSettingsDescription' => 'B 站账号、播放模式与字幕歌词。',
			'settings.navMusicPlay' => '播放',
			'settings.musicPlaybackDescription' => '音源、音质与播放行为。',
			'settings.navMusicSources' => '自定义源',
			'settings.musicSourcesDescription' => '导入并管理 lx 风格的自定义音源脚本。',
			_ => null,
		} ?? switch (path) {
			'settings.navMusicDownload' => '下载',
			'settings.musicDownloadDescription' => '下载目录、文件格式、命名与标签处理。',
			'settings.navMusicLyric' => '歌词',
			'settings.musicLyricDescription' => '歌词的翻译、音译与延迟。',
			'settings.navMusicDesktopLyric' => '桌面歌词',
			'settings.navMusicHotkeys' => '快捷键',
			'settings.navMusicSync' => '同步',
			'settings.navMusicEq' => '音效',
			'settings.musicHotkeysDescription' => '播放、音量与收藏的快捷键。',
			'settings.musicSyncDescription' => '与 lx-music 桌面端服务端同步歌单。',
			'settings.musicEqDescription' => '音效总开关、预设与均衡器。',
			'settings.musicDesktopLyricDescription' => '悬浮歌词的开关、锁定、字号、颜色与对齐。',
			'settings.vodQuality' => '默认清晰度',
			'settings.vodQualityAuto' => '自动',
			'settings.vodQualityDesc' => '打开视频时想要的清晰度；高档位需要登录或大会员。',
			'settings.vodQuality720' => '720P',
			'settings.vodQuality1080' => '1080P',
			'settings.vodQuality1080Plus' => '1080P+',
			'settings.vodQuality4K' => '4K',
			'settings.vodQuality8K' => '8K',
			'settings.vodQualityDolby' => '杜比视界',
			'settings.vodQualityHdr' => 'HDR 真彩',
			'settings.vodQuality1080P60' => '1080P60',
			'settings.vodDownloadTitle' => '视频下载',
			'settings.vodDownloadDescription' => 'B 站视频的下载任务与保存目录。',
			'settings.iptvNetwork' => '网络请求',
			'settings.iptvSections' => '换台与分组',
			'settings.vodPages' => '播放与界面',
			'settings.hongguoPlayback' => '播放',
			'settings.hongguoInterface' => '界面设置',
			'settings.hongguoDevice' => '设备',
			'settings.navIptvBrowse' => '换台与显示',
			'settings.iptvBrowseDescription' => '频道号、换台、时钟与节目行显示。',
			'settings.navIptvGroups' => '分组显示',
			'settings.iptvGroupsDescription' => '决定哪些分组出现在频道列表和换台里。',
			'settings.navDanmaku' => '弹幕',
			'settings.navMiniDanmaku' => '小窗弹幕',
			'settings.navKernel' => '播放器内核',
			'settings.navRecording' => '录制',
			'settings.videoDescription' => '画质、音量与画面比例。',
			'settings.danmakuDescription' => '弹幕显示、样式与屏蔽。',
			'settings.miniDanmakuDescription' => '画中画小窗里的弹幕。',
			'settings.kernelDescription' => '内核、硬件解码、预设与画质增强。',
			'settings.playerPresets' => '播放预设',
			'settings.playerOneClick' => '一键推荐配置',
			'settings.playerOneClickDesc' => '恢复「标准」预设。',
			'settings.playerOneClickConfirmTitle' => '应用推荐配置？',
			'settings.playerOneClickConfirmBody' => ({required Object preset}) => '切换到「${preset}」并撤销手动输出与解码器；正在播放的直播会短暂重建。',
			'settings.playerOneClickApplied' => ({required Object preset}) => '已应用「${preset}」',
			'settings.playerCompatFix' => '花屏 / 绿屏修复',
			'settings.playerCompatFixDesc' => '仅 Android；强制硬解直出，音画不同步时先试。',
			'settings.presetBalanced' => '标准（引擎默认）',
			'settings.presetBalancedDesc' => '引擎默认加直播缓冲调优，大多数设备最稳。',
			'settings.presetCompat' => 'Android 硬解兼容',
			'settings.presetCompatDesc' => 'Android 专用：直出表面强制硬解，花屏或音画不同步时用。',
			'settings.presetRtxVsr' => 'RTX 视频超分辨率',
			'settings.presetRtxVsrDesc' => 'Windows + NVIDIA 专用：硬解叠加 RTX 超分放大。',
			'settings.presetLowEnd' => '低配流畅',
			'settings.presetLowEndDesc' => '限软解线程、降采样、小缓冲，老机器用。',
			'settings.presetStableNetwork' => '弱网稳定',
			'settings.presetStableNetworkDesc' => '加大缓冲与重连退避，用内存换流畅。',
			'settings.presetScopeRowTitle' => '播放场景',
			'settings.presetScopeRowDesc' => '档位按场景分别记忆：直播间、IPTV、点播、红果。',
			'settings.presetScopeLive' => '直播间',
			'settings.presetScopeIptv' => 'IPTV',
			'settings.presetScopeVod' => '点播',
			'settings.presetScopeHongguo' => '红果',
			'settings.presetLowLatency' => '低延迟',
			'settings.presetLowLatencyDesc' => '最小缓冲、双端丢帧，牺牲抗抖动换低延迟。',
			'settings.playerPresetApplied' => '已应用预设',
			'settings.playerOutputLockedByPreset' => '已由当前预设固定',
			'settings.hardwareDecoder' => '硬件解码器 (--hwdec)',
			'settings.hardwareDecoderDesc' => 'mpv 的硬解解码器，自定义输出时生效。',
			'settings.hardwareDecoderSoftware' => 'no（软件解码，兼容性最好）',
			'settings.hardwareDecoderAuto' => 'auto（任意硬解路径，兼容性有风险）',
			'settings.hardwareDecoderAutoSafe' => 'auto-safe（白名单内安全硬解，推荐）',
			'settings.hardwareDecoderAutoUnsafe' => 'auto-unsafe（不做安全校验）',
			'settings.hardwareDecoderYes' => 'yes（强制硬解，失败即报错）',
			'settings.hardwareDecoderAutoCopy' => 'auto-copy（安全硬解 + 拷回内存，滤镜/截图可用）',
			'settings.hardwareDecoderD3d11va' => 'd3d11va（Direct3D 11 直通，Windows 8+）',
			'settings.hardwareDecoderD3d11vaCopy' => 'd3d11va-copy（D3D11 + 拷回内存）',
			'settings.hardwareDecoderNvdec' => 'nvdec（NVIDIA 直通，低开销）',
			'settings.hardwareDecoderNvdecCopy' => 'nvdec-copy（NVIDIA + 拷回内存）',
			'settings.hardwareDecoderVideotoolbox' => 'videotoolbox（Apple 直通，推荐）',
			'settings.hardwareDecoderVideotoolboxCopy' => 'videotoolbox-copy（Apple + 拷回内存）',
			'settings.hardwareDecoderVaapi' => 'vaapi（Intel/AMD Linux 直通）',
			'settings.hardwareDecoderVaapiCopy' => 'vaapi-copy（vaapi + 拷回内存）',
			'settings.hardwareDecoderVdpau' => 'vdpau（NVIDIA Linux 旧接口）',
			'settings.hardwareDecoderVdpauCopy' => 'vdpau-copy（VDPAU + 拷回内存）',
			'settings.hardwareDecoderMediacodec' => 'mediacodec（Android 直通，推荐）',
			'settings.hardwareDecoderMediacodecCopy' => 'mediacodec-copy（Android + 拷回内存）',
			'settings.customOutput' => '自定义驱动与硬件加速',
			'settings.customOutputDesc' => '用所选输出与解码器替代「硬件解码」。',
			'settings.customOutputHardwareTakeover' => '已由「自定义驱动与硬件加速」接管，解码器在下方选择。',
			'settings.videoOutput' => '视频输出',
			'settings.videoOutputHint' => 'gpu / gpu-next / direct3d 可能另开 mpv 窗口；嵌入画面保持 libmpv 或 auto。',
			'settings.videoOutputAuto' => 'auto（跟随 mpv 默认，推荐）',
			'settings.videoOutputLibmpv' => 'libmpv（内嵌 Flutter 纹理）',
			'settings.videoOutputGpu' => 'gpu（独立 mpv 窗口，完整着色器）',
			'settings.videoOutputGpuNext' => 'gpu-next（独立窗口，libplacebo 新管线，支持 HDR）',
			'settings.videoOutputDirect3d' => 'direct3d（独立窗口，旧 D3D9 兼容）',
			'settings.videoOutputNull' => 'null（不渲染画面，只有声音）',
			'settings.videoOutputMediacodecEmbed' => 'MediaCodec Embed（仅 Android，直通 Surface）',
			'settings.audioOutput' => '音频输出驱动（--ao）',
			'settings.audioOutputAuto' => '自动（引擎按平台挑选，推荐）',
			'settings.audioOutputAudiotrack' => 'AudioTrack（Android 系统混音器，推荐）',
			'settings.audioOutputAaudio' => 'AAudio（Android 8.0+，低延迟）',
			'settings.audioOutputOpensles' => 'OpenSL ES（Android 旧通道，兼容用）',
			'settings.audioOutputAudiounit' => 'AudioUnit（iOS / macOS）',
			'settings.audioOutputWasapi' => 'WASAPI（Windows 默认通道，推荐）',
			'settings.audioOutputWin32' => 'win32（waveOut 旧通道）',
			'settings.audioOutputSdl' => 'SDL（跨平台兜底）',
			'settings.audioOutputPcm' => 'PCM（原始数据转储到文件，调试用）',
			'settings.audioOutputAlsa' => 'ALSA（Linux 直通，可能独占声卡）',
			'settings.audioOutputPipewire' => 'PipeWire（Linux 新声音栈）',
			'settings.audioOutputNull' => 'null（不输出声音，静音调试）',
			'settings.videoSync' => '视频同步模式 (--video-sync)',
			'settings.videoSyncDesc' => '显示重采样最平滑，更吃 GPU。',
			'settings.videoSyncAudio' => '音频时钟（mpv 默认）',
			'settings.videoSyncDisplayResample' => '显示重采样（最平滑，吃 GPU）',
			'settings.videoSyncDisplayResampleVdrop' => '显示重采样 + 视频丢帧',
			'settings.videoSyncDisplayResampleDrop' => '显示重采样 + 整帧丢弃',
			'settings.videoSyncDisplayAdrop' => '显示时钟 + 音频丢样',
			'settings.videoSyncDisplayVdrop' => '显示时钟 + 视频丢帧',
			'settings.videoSyncDisplayDesync' => '显示时钟 + 不同步',
			'settings.videoSyncDesync' => '完全不同步（调试）',
			'settings.interpolation' => '运动插帧',
			'settings.interpolationDesc' => '配合显示重采样，画面平移更顺滑。',
			'settings.scaleKernel' => '缩放算法',
			'settings.scaleKernelDesc' => '放大画面时的重采样算法。',
			'settings.scaleLanczos' => 'Lanczos（均衡推荐）',
			'settings.scaleEwaLanczosSharp' => 'EWA Lanczos Sharp（锐利，吃 GPU）',
			'settings.scaleEwaLanczos4Sharpest' => 'EWA Lanczos 4 Sharpest（配合插帧）',
			'settings.scaleEwaLanczos' => 'EWA Lanczos',
			'settings.scaleSpline36' => 'Spline36',
			'settings.scaleSpline16' => 'Spline16（快）',
			'settings.scaleCatmullRom' => 'Catmull-Rom',
			'settings.scaleMitchell' => 'Mitchell',
			'settings.scaleHermite' => 'Hermite（柔和）',
			'settings.scaleBicubicFast' => 'Bicubic Fast（快）',
			'settings.scaleBilinear' => '双线性（最快，最糊）',
			'settings.scaleNearest' => '最近邻（块状）',
			'settings.deinterlace' => '反交错 (--deinterlace)',
			'settings.deinterlaceDesc' => '保持自动；仅老电视或采集卡需要。',
			'settings.deinterlaceAuto' => '自动',
			'settings.deinterlaceOff' => '关闭',
			'settings.deinterlaceOn' => '开启（隔行源才需要）',
			'settings.hwdecCodecs' => '硬解编码范围',
			'settings.hwdecCodecsDesc' => '某编码黑屏或花屏时，将它移出列表。',
			'settings.hwdecCodecsAll' => '全部编码格式',
			'settings.hwdecCodecsH264Hevc' => 'H264 + HEVC',
			'settings.hwdecCodecsH264HevcVp9' => 'H264 + HEVC + VP9',
			'settings.hwdecCodecsH264HevcVp9Av1' => 'H264 + HEVC + VP9 + AV1',
			'settings.audioExclusive' => '音频独占',
			'settings.audioExclusiveDesc' => '独占声卡输出，其他应用无法出声。',
			'settings.forceDestroy' => '播放器强制销毁',
			'settings.forceDestroyDesc' => '离开房间即销毁播放器；关闭则保留下次复用。',
			'settings.mpvAdvanced' => 'mpv 高级设置',
			'settings.mpvReset' => '恢复播放内核默认设置',
			'settings.mpvResetConfirm' => '下面这些恢复默认值：\n• 开启硬解码：开\n• 兼容模式、RTX VSR：关\n• 播放器强制销毁：开\n• 自定义驱动与硬件加速：关；三个驱动：默认\n视频设置里的首选清晰度不变。',
			'settings.mpvResetDone' => '已恢复默认设置',
			'settings.mpvDocs' => '打开 mpv 官方文档',
			'settings.mpvDocsDesc' => '每个属性的完整说明。',
			'settings.playerGuide' => '播放器指南',
			'settings.playerGuideDesc' => '预设、调参与常见问题的说明。',
			'settings.playerGuideManualTitle' => '播放手册：mpv 官方文档',
			'settings.playerGuideManualHint' => '遇到问题先看「症状对照」；设置含义查「基础概念」。',
			'settings.playerGuideChapterConcepts' => '基础概念',
			'settings.playerGuideChapterPresets' => '一键播放方案',
			'settings.playerGuideChapterPictureSync' => '画面与同步',
			'settings.playerGuideChapterQuality' => '画质增强',
			'settings.playerGuideChapterAudio' => '声音',
			'settings.playerGuideChapterSymptoms' => '症状对照',
			'settings.playerGuideBadgeHwdec' => 'hwdec',
			'settings.playerGuideBadgeVo' => 'vo',
			'settings.playerGuideBadgeAo' => 'ao',
			'settings.playerGuidePlatformAndroid' => 'Android',
			'settings.playerGuidePlatformWindows' => 'Windows',
			'settings.playerGuideEntryHardwareSwitchTitle' => '硬解码开关',
			'settings.playerGuideEntryHardwareSwitchBody' => '让显卡代替 CPU 解码视频。开启后 CPU 占用低、发热小；关闭则走软解，兼容性最好，老机器反而可能更流畅。',
			'settings.playerGuideEntryHwdecTitle' => '--hwdec',
			'settings.playerGuideEntryHwdecBody' => '具体用哪种硬解路径。auto 全部尝试（个别机型可能花屏）；auto-safe 只用白名单内的安全路径（推荐）；带 -copy 的变体把解码结果拷回内存，滤镜和截图需要它。',
			'settings.playerGuideEntryVoTitle' => '--vo',
			'settings.playerGuideEntryVoBody' => 'mpv 把画面画到哪里。libmpv 画进 Flutter 纹理（内嵌播放器，默认）；gpu/gpu-next/direct3d 会打开独立的 mpv 原生窗口（不在应用画面内）；null 不渲染画面。',
			'settings.playerGuideEntryAoTitle' => '--ao',
			'settings.playerGuideEntryAoBody' => 'mpv 把声音送到哪个系统通道。Windows 用 wasapi，Android 用 audiotrack/aaudio/opensles；null 表示静音。',
			'settings.playerGuideEntryPresetDefaultTitle' => '均衡（推荐起点）',
			'settings.playerGuideEntryPresetDefaultBody' => '清除自定义输出与解码器选择，交给 mpv 自动决定。大多数设备和网络的首选。',
			'settings.playerGuideEntryPresetAndroidCompatTitle' => 'Android 硬解兼容',
			'settings.playerGuideEntryPresetAndroidCompatBody' => '改用 mediacodec_embed 直通表面并强制 mediacodec 硬解，花屏、绿屏或音画不同步时使用。仅 Android 显示。',
			'settings.playerGuideEntryPresetRtxSrTitle' => 'NVIDIA RTX 视频超分',
			'settings.playerGuideEntryPresetRtxSrBody' => '使用 d3d11va 硬解并叠加 RTX Video Super Resolution 滤镜，把低清源放大观看；会锁定解码器为 d3d11va。仅 Windows 显示。',
			'settings.playerGuideEntryPresetLowEndTitle' => '低配流畅',
			'settings.playerGuideEntryPresetLowEndBody' => '软解 + 线程上限 2 + lowres 降采样 + 小缓冲。把 CPU 让给画面本身，核显或老机器使用。',
			'settings.playerGuideEntryPresetWeakNetworkTitle' => '弱网稳定',
			'settings.playerGuideEntryPresetWeakNetworkBody' => '加大缓冲与预读、开启重连退避。用内存换卡顿，跨网或信号边缘时使用。',
			'settings.playerGuideEntryPresetLowLatencyTitle' => '低延迟',
			'settings.playerGuideEntryPresetLowLatencyBody' => '最小缓冲 + 双端丢帧。时效优先，代价是更容易卡。',
			'settings.playerGuideEntryVideoSyncTitle' => '--video-sync',
			'settings.playerGuideEntryVideoSyncBody' => '音画时钟对齐方式。audio 是 mpv 默认；display-resample 最平滑但吃 GPU，配合运动插帧使用；带 vdrop/drop 的变体在节奏对不上时丢帧。仅桌面显示。',
			'settings.playerGuideEntryInterpolationTitle' => '--interpolation',
			'settings.playerGuideEntryInterpolationBody' => '运动插帧。平移画面时按帧间计算补帧，显著更顺滑；必须配合 display-resample 同步模式，GPU 消耗明显。仅桌面显示。',
			'settings.playerGuideEntryScaleTitle' => '--scale',
			'settings.playerGuideEntryScaleBody' => '画面放大算法。lanczos 均衡推荐；ewa_lanczossharp 最锐利；ewa_lanczos4sharpest 专为插帧设计；bilinear/nearest 最快但糊或块状。移动端只提供 lanczos 与 bilinear。',
			'settings.playerGuideEntryDeinterlaceTitle' => '--deinterlace',
			'settings.playerGuideEntryDeinterlaceBody' => '反交错处理。直播源基本都是逐行的，保持自动即可；只有老电视信号或采集卡源才需要开启。',
			'settings.playerGuideEntryDanmakuLoadTitle' => '弹幕较多时减轻负担',
			'settings.playerGuideEntryDanmakuLoadBody' => '在设置 → 弹幕样式里调低字号、速度或不透明度，或关闭画面飞行弹幕，可显著减轻低配设备的负担。',
			'settings.playerGuideEntryHwdecCodecsTitle' => '--hwdec-codecs',
			'settings.playerGuideEntryHwdecCodecsBody' => '限制哪些编码格式走硬解。默认全部编码格式；某编码黑屏或花屏时，把范围收窄到不含它的档位（回退软解）。',
			'settings.playerGuideEntryAudioExclusiveTitle' => '--audio-exclusive',
			'settings.playerGuideEntryAudioExclusiveBody' => '仅 Windows。独占 WASAPI 设备，绕过系统混音器，可能有更好的音质；代价是其他应用无法出声。',
			'settings.playerGuideEntryAoAdviceTitle' => '--ao 选择建议',
			'settings.playerGuideEntryAoAdviceBody' => '不确定就用 auto。声音断续时 Windows 换 win32，Android 换 opensles；蓝牙耳机延迟大时可尝试不同通道对比。',
			'settings.playerGuideEntrySymGlitchTitle' => '花屏 / 绿屏 / 音画不同步',
			'settings.playerGuideEntrySymGlitchBody' => 'Android：一键方案切「安卓兼容」。其它平台：关闭硬解开关走软解，或在自定义驱动与硬件加速里把解码器改 auto-safe。',
			'settings.playerGuideEntrySymBlurryTitle' => '低清源在高分屏发糊',
			'settings.playerGuideEntrySymBlurryBody' => 'Windows + NVIDIA：选「RTX VSR」预设；其它 GPU：把放大算法改成 ewa_lanczossharp。',
			'settings.playerGuideEntrySymFanTitle' => '风扇狂转 / 掉帧',
			'settings.playerGuideEntrySymFanBody' => '选「低配流畅」方案；仍不行就关闭硬解码开关（老设备软解反而快）。',
			'settings.playerGuideEntrySymBufferingTitle' => '频繁缓冲',
			'settings.playerGuideEntrySymBufferingBody' => '选「弱网稳定」；同时检查网络代理设置——代理是直播卡顿的常见来源。',
			'settings.playerGuideEntrySymLatencyTitle' => '延迟高（连麦 / 赛事情景）',
			'settings.playerGuideEntrySymLatencyBody' => '选「低延迟」方案，并调低缓冲相关属性。',
			'settings.playerGuideEntrySymNoVideoTitle' => '有声音没画面',
			'settings.playerGuideEntrySymNoVideoBody' => '检查视频输出驱动是否被改过（null = 不渲染画面）；恢复「自动」即可。恢复播放内核默认设置也能解决。',
			'settings.optionAuto' => '自动',
			'settings.optionOff' => '关闭',
			'settings.optionOn' => '开启',
			'settings.optionNoOutput' => '无输出',
			'settings.playerAdvancedRequiresMpv' => '这些选项只对 mpv 内核生效。',
			'settings.recordingDescription' => '录制目录、文件命名与容量上限。',
			'settings.preferredQuality' => '首选画质',
			'settings.preferredQualityDesc' => '进房间的首选清晰度；没有同名档位就近选择。',
			'settings.preferredQualityCellular' => '蜂窝网络首选画质',
			'settings.preferredQualityCellularDesc' => '移动数据下的清晰度。',
			'settings.qualityOriginal' => '原画',
			'settings.qualityBluRay8M' => '蓝光 8M',
			'settings.qualityBluRay4M' => '蓝光 4M',
			'settings.qualityBluRay' => '蓝光',
			'settings.qualityUltra' => '超清',
			'settings.qualityHigh' => '高清',
			'settings.qualityStandard' => '标清',
			'settings.qualitySmooth' => '流畅',
			'settings.defaultMuted' => '默认静音',
			'settings.defaultMutedDesc' => '每个新房间打开时保持静音。',
			'settings.defaultVolume' => '默认音量',
			'settings.defaultVolumeDesc' => '新播放器默认音量：移动端 50%，桌面 100%。',
			'settings.volumeWheelStep' => '滚轮音量步长',
			'settings.volumeWheelStepDesc' => '鼠标滚轮与方向键每次调节的音量幅度。',
			'settings.volumeWheelStepValue' => ({required int percent}) => '${percent}%',
			'settings.globalMute' => '全局静音',
			'settings.globalMuteDesc' => '静音现在与之后打开的房间、频道和视频。',
			'settings.backgroundPlay' => '后台播放',
			'settings.backgroundPlayDesc' => '离开应用后继续出声。',
			'settings.asmrSleepMode' => 'ASMR 睡眠模式',
			'settings.asmrSleepModeDesc' => '进直播间自动切音频，到时暂停（Android）。',
			'settings.asmrSleepTimer' => 'ASMR 睡眠时长',
			'settings.asmrSleepTimerDesc' => '音频模式自动停止的分钟数。',
			'settings.asmrSleepCustomMinutes' => '自定义分钟数',
			'settings.asmrSleepRange' => '15–1440 分钟',
			'settings.fit' => '画面比例',
			'settings.fitDesc' => '画面在播放区域里的铺法。',
			'settings.fitContain' => '默认比例',
			'settings.fitCover' => '居中裁剪',
			'settings.fitFill' => '填充屏幕',
			'settings.miniDanmakuVisible' => '小窗显示弹幕',
			'settings.danmakuDisplayMode' => '弹幕显示方式',
			'settings.danmakuDisplayModeOverlay' => '滚动覆盖',
			'settings.danmakuDisplayModeBottom' => '底部显示',
			'settings.engineTitle' => '播放内核',
			'settings.engineDesc' => '直播与视频的播放内核，默认 mpv。',
			'settings.playerEngineMpv' => 'mpv 播放器',
			'settings.playerEngineIjk' => 'IJK 播放器',
			'settings.playerEngineBetterPlayer' => 'BetterPlayer',
			'settings.hardwareDecoding' => '硬件解码',
			'settings.hardwareDecodingDesc' => '用 GPU 解码视频，关闭则交给 CPU。',
			'settings.refreshOnResume' => '返回应用时刷新关注',
			'settings.refreshOnResumeDesc' => '切回应用时刷新一遍关注列表的状态。',
			'settings.maxConcurrentRefresh' => '最大并发刷新',
			'settings.maxConcurrentRefreshDesc' => '同时查询的房间数，推荐 4。',
			'settings.recommended' => '推荐',
			'settings.refreshThumbnails' => '自动刷新封面',
			'settings.refreshThumbnailsDesc' => '定期清空图片缓存，封面与头像重新下载。',
			'settings.thumbnailRefreshInterval' => '封面刷新间隔',
			'settings.navHomeMenuTitle' => '首页菜单',
			'settings.navHomeMenuDescription' => '侧栏、抽屉与底栏的首页入口顺序。',
			'settings.editOrder' => '编辑顺序',
			'settings.saveOrder' => '保存顺序',
			'settings.discardOrderTitle' => '放弃未保存的排序？',
			'settings.discardOrderBody' => '退出后这次的排序不会保存。',
			'settings.discardOrderAction' => '放弃',
			'settings.keepEditingOrder' => '继续编辑',
			'settings.moveToTop' => '置顶',
			'settings.moveToBottom' => '置底',
			'settings.navMenuKeepOne' => '至少保留一个菜单',
			'settings.groupTheme' => '主题',
			'settings.groupCards' => '卡片与列表',
			'settings.groupLanguage' => '语言',
			'settings.contrast' => '对比度',
			'settings.contrastDescription' => '控件边界与文字的对比强度。',
			'settings.contrastSoft' => '柔和',
			'settings.contrastStandard' => '标准',
			'settings.selectionStyle' => '选中样式',
			'settings.selectionDescription' => '选中行与控件的高亮方式。',
			'settings.selectionSoft' => '柔和',
			'settings.selectionStrong' => '强烈',
			'settings.autoClash' => '自动避让状态色',
			'settings.autoClashDesc' => '主题色接近危险或成功色时自动调整。',
			'settings.navBackground' => '背景',
			'settings.backgroundDescription' => '用图片、视频或颜色铺底。',
			'settings.backgroundImagesTitle' => '在线图片',
			'settings.backgroundImagesDescription' => '官方、Wallhaven、Bing 与 deepin 图源。',
			'settings.backgroundVideosTitle' => '在线视频',
			'settings.navRandomWallpaper' => '随机图源',
			'settings.randomWallpaperDescription' => '公开随机接口取图，预览后再应用。',
			'settings.backgroundVideosDescription' => 'iTab 动态壁纸，选中后预览再应用。',
			'settings.backgroundColorsTitle' => '纯色与渐变',
			'settings.backgroundColorsDescription' => '调色板与渐变预设。',
			'settings.backgroundDeviceTitle' => '从设备',
			'settings.backgroundDeviceDescription' => '上传图片或视频，或填写网络地址。',
			'settings.backgroundPreviewKind' => '图片与视频',
			'settings.backgroundPreviewPrevious' => '上一张',
			'settings.backgroundPreviewNext' => '下一张',
			'settings.backgroundPreviewShuffle' => '换一张',
			'settings.backgroundPreviewTitle' => '壁纸预览',
			'settings.backgroundChange' => '更换背景',
			'settings.backgroundImage' => '图片',
			'settings.backgroundVideo' => '视频',
			'settings.backgroundImageAddress' => '图片地址',
			'settings.backgroundVideoAddress' => '视频地址',
			'settings.backgroundAddressInUse' => '当前使用',
			'settings.backgroundAddressHint' => 'https://…',
			'settings.backgroundApply' => '应用',
			'settings.backgroundInvalidUrl' => '地址需要是 http(s) 链接',
			'settings.backgroundImportFailed' => '导入失败',
			'settings.backgroundRemoveTitle' => '删除导入的文件？',
			'settings.backgroundRemoveDesc' => '将从应用中删除该文件的副本，背景回落到主题底色；你选择的原始文件不受影响。',
			'settings.backgroundDropUnsupported' => '拖入的文件类型不支持',
			'settings.backgroundPickFailed' => '无法打开文件选择器',
			'settings.backgroundBusy' => '正在复制文件…',
			'settings.backgroundDisplay' => '显示',
			'settings.backgroundFit' => '填充方式',
			'settings.backgroundFitDescription' => '图片或视频铺满窗口的方式；纯色与渐变不适用。',
			'settings.backgroundFitCover' => '裁切填满',
			'settings.backgroundFitContain' => '完整显示',
			'settings.backgroundFitFill' => '拉伸填满',
			'settings.backgroundFitWidth' => '适应宽度',
			'settings.backgroundFitHeight' => '适应高度',
			'settings.backgroundFitNone' => '原始大小',
			'settings.backgroundFitScaleDown' => '缩小',
			'settings.backgroundMask' => '蒙层浓度',
			'settings.backgroundMaskDescription' => '壁纸上的压暗或提亮蒙层；越浓文字越清楚。',
			'settings.backgroundScrimMode' => '蒙层模式',
			'settings.backgroundScrimModeDescription' => '自动按文字清晰度加深蒙层。',
			'settings.backgroundScrimAuto' => '自动',
			'settings.backgroundScrimCustom' => '自定义',
			'settings.backgroundScrimOff' => '关闭',
			'settings.backgroundOverlayBlur' => '背景模糊',
			'settings.backgroundOverlayBlurDescription' => '模糊壁纸本身；0 保持清晰。',
			'settings.backgroundClearDescription' => '回到主题底色，已保存的媒体仍保留。',
			'settings.backgroundClear' => '清除背景',
			'settings.backgroundGlass' => '界面玻璃',
			'settings.backgroundGlassDescription' => '弹窗与浮层、列表与卡片分别调不透明度。',
			'settings.backgroundGlassMode' => '玻璃模式',
			'settings.backgroundGlassModeSystem' => '跟随系统',
			'settings.backgroundGlassModeAlways' => '始终开启',
			'settings.backgroundGlassModeReduced' => '降低玻璃效果',
			'settings.backgroundGlassModeOff' => '关闭玻璃',
			'settings.backgroundGlassFloating' => '弹窗与浮层不透明度',
			'settings.backgroundGlassFloatingDescription' => '对话框、菜单、提示与底部导航共用。',
			'settings.backgroundGlassSurface' => '列表与卡片不透明度',
			'settings.backgroundGlassSurfaceDescription' => '卡片、列表与输入框底色。',
			'settings.checkUpdate' => '检查更新',
			'settings.checkUpdateDesc' => '从发行页读取最新版本。',
			'settings.checkingUpdate' => '正在检查更新…',
			'settings.updateAvailable' => ({required Object version}) => '可更新到 ${version}',
			'settings.upToDate' => '已是最新版本',
			'settings.updateCheckFailed' => '检查更新失败',
			'settings.viewUpdate' => '查看更新',
			'settings.updatePanelTitle' => '版本更新',
			'settings.updateBuild' => ({required Object build}) => '构建 ${build}',
			'settings.openDownload' => '打开下载页',
			'settings.releaseHistory' => '版本记录',
			'settings.releaseHistoryDesc' => '历次发布与更新内容。',
			'settings.releaseHistoryEmpty' => '暂无发布记录',
			'settings.releaseHistoryFailed' => '发行记录加载失败',
			'settings.prerelease' => '预览版',
			'settings.updateLater' => '稍后再说',
			'settings.downloadInstaller' => '下载安装包',
			'settings.downloadOtherBuilds' => '其他构建',
			'settings.downloadTitle' => '获取安装包',
			'settings.downloadLatest' => '最新版本',
			'settings.downloadHint' => '选与本机匹配的安装包。',
			'settings.downloadAction' => '下载',
			'settings.downloadCount' => ({required Object count}) => '${count} 次下载',
			'settings.downloadFailed' => '无法读取发布文件列表',
			'settings.downloadEmpty' => '这个发布没有可下载的文件',
			'settings.downloadNoBuild' => '这个发布没有匹配本机的安装包，已打开发布页。',
			'settings.downloadProgress' => ({required Object received, required Object total}) => '${received} / ${total}',
			'settings.downloadProgressUnknown' => ({required Object received}) => '已下载 ${received}',
			'settings.downloadSavedTo' => ({required Object path}) => '已保存到 ${path}',
			'settings.downloadCancelled' => '下载已取消，未保留部分文件。',
			'settings.downloadClearFinishedBody' => '将移除所有已完成任务的记录，已下载的文件不受影响。',
			'settings.downloadOpenFile' => '打开文件',
			'settings.downloadOpenFolder' => '打开所在文件夹',
			'settings.downloadOpenFailed' => '无法打开该文件',
			'settings.downloadQueued' => ({required Object title}) => '已加入下载：${title}',
			'settings.downloadManagerView' => '查看',
			'settings.downloadManagerTitle' => '下载管理',
			'settings.downloadManagerDesc' => '壁纸的下载任务、记录与保存目录。',
			'settings.downloadManagerEmpty' => '还没有下载记录',
			'settings.downloadManagerEmptyDesc' => '在预览或图库点「下载」，任务会出现在这里。',
			'settings.downloadStatusRunning' => '下载中',
			'settings.downloadEta' => ({required Object time}) => '剩余 ${time}',
			'settings.downloadEtaHM' => ({required Object hours, required Object minutes}) => '${hours}时${minutes}分',
			'settings.downloadEtaMS' => ({required Object minutes, required Object seconds}) => '${minutes}分${seconds}秒',
			'settings.downloadEtaS' => ({required Object seconds}) => '${seconds}秒',
			'settings.downloadPercentUnknown' => '下载中…',
			'settings.downloadTaskCount' => ({required int count, required int active}) => '${count} 个任务 · ${active} 个进行中',
			'settings.downloadQueueEmpty' => '还没有下载任务',
			'settings.downloadStatusDone' => '已完成',
			'settings.downloadStatusFailed' => '下载失败',
			'settings.downloadRemove' => '移除记录',
			'settings.downloadDelete' => '删除',
			'settings.downloadRemoveBody' => '只移除这条记录，不会删除已保存的文件。',
			'settings.downloadClearFinished' => '清除已完成',
			'settings.downloadDuplicateRunning' => '这个文件正在下载',
			'settings.downloadDuplicateDone' => '这个文件已经下载过了',
			'settings.downloadManagerOpenFolder' => '打开文件夹',
			'settings.downloadFilterAll' => '全部',
			'settings.downloadFilterEmpty' => '没有符合这个状态的记录',
			'settings.downloadFilterEmptyDesc' => '换一个筛选，或先去视频页添加下载。',
			'settings.downloadKindFilter' => '按类型筛选',
			'settings.downloadFilterLabel' => '筛选',
			'settings.downloadFilterPlayable' => '只看还能打开的文件',
			'settings.downloadFilterReset' => '清空筛选',
			'settings.downloadRecheck' => '重新检查文件',
			'settings.downloadRecheckDone' => '已重新检查文件',
			'settings.downloadMerge' => '并入当前目录',
			'settings.downloadMergeDesc' => ({required Object count}) => '另有 ${count} 个已完成文件在其他目录',
			'settings.downloadMergeTitle' => '把其他目录的已完成文件并入当前目录？',
			'settings.downloadMergeBody' => ({required Object count}) => '${count} 个已完成的文件在其他目录。同一个磁盘内只做改名；跨磁盘先复制、核对字节数，核对通过才删源。任一文件失败都原样留在原目录，记录仍指向它，不会留下断链。没下完的与下载中的不在其列。',
			'settings.downloadMergeRunning' => ({required Object done, required Object total, required Object name}) => '正在并入 ${done}/${total}：${name}',
			'settings.downloadMergeDone' => ({required Object count}) => '已并入 ${count} 个文件',
			'settings.downloadMergePartial' => ({required Object moved, required Object failed}) => '已并入 ${moved} 个，${failed} 个未完成',
			'settings.downloadMergeFailed' => '并入失败：目标目录无法创建，文件未移动',
			'settings.downloadColumnFile' => '文件',
			'settings.downloadColumnSize' => '大小',
			'settings.downloadColumnTime' => '时间',
			'settings.downloadColumnActions' => '操作',
			'settings.downloadSearchPlaceholder' => '搜索下载记录',
			'settings.downloadPercent' => ({required Object percent}) => '下载中 ${percent}%',
			'settings.downloadStatusPaused' => '已暂停',
			'settings.downloadLoadedCount' => ({required Object shown, required Object total}) => '已加载 ${shown} / ${total}',
			'settings.downloadLoadingMore' => '正在加载更多…',
			'settings.downloadSettings' => '下载设置',
			'settings.downloadDetailPreview' => '点击进入预览',
			'settings.downloadInfoPath' => '保存路径',
			'settings.downloadInfoSize' => '文件大小',
			'settings.downloadInfoTime' => '下载时间',
			'settings.downloadSelectedCount' => ({required Object count}) => '已选 ${count} 项',
			'settings.downloadDeleteSelected' => ({required Object count}) => '删除所选（${count}）',
			'settings.downloadDeleteAll' => '全部删除',
			'settings.downloadPause' => '暂停',
			'settings.downloadResume' => '继续下载',
			'settings.downloadSummary' => ({required Object total}) => '共 ${total} 项',
			'settings.downloadSummaryMoving' => ({required Object total, required Object running}) => '共 ${total} 个任务 · ${running} 个正在下载',
			'settings.openReleasePage' => '发布页',
			'settings.releaseExpand' => '展开更新内容',
			'settings.releaseCollapse' => '收起更新内容',
			'settings.releaseOsAndroid' => '安卓',
			'settings.releaseOsIos' => 'iOS',
			'settings.releaseOsWindows' => 'Windows',
			'settings.releaseOsMacos' => 'macOS',
			'settings.releaseOsLinux' => 'Linux',
			'settings.releaseOsOther' => '其他平台',
			'settings.releaseKindApk' => 'APK 安装包',
			'settings.releaseKindIpa' => 'IPA',
			'settings.releaseKindInstaller' => '安装程序',
			'settings.releaseKindDmg' => 'DMG 磁盘映像',
			'settings.releaseKindMsix' => 'MSIX 应用包',
			'settings.releaseKindDeb' => 'DEB 软件包',
			'settings.releaseKindTarGz' => 'tar.gz 归档',
			'settings.releaseKindPortable' => '便携版压缩包',
			'settings.releaseKindOther' => '文件',
			'settings.sitesKeepOne' => '至少保留一个平台',
			'settings.sitesSaveFailed' => '保存失败，请稍后再试',
			'settings.autoPip' => '离开应用时自动小窗',
			'settings.autoPipDesc' => '离开应用时把画面留在系统小窗，需悬浮窗权限。',
			'settings.floatPlay' => '直播间小窗播放',
			'settings.floatPlayDesc' => '离开直播间时接续到小窗。',
			'settings.videoFloatWindow' => '视频页小窗播放',
			'settings.videoFloatWindowDesc' => '显示「小窗」按钮；退出时接续小窗。',
			'settings.windowsPipAlwaysOnTop' => '小窗始终置顶',
			'settings.windowsPipAlwaysOnTopDesc' => '小窗始终置顶。',
			'settings.rememberPipPosition' => '记住小窗位置',
			'settings.rememberPipPositionDesc' => '下次回到上次的尺寸、位置和显示器。',
			'settings.windowsPipBaseSize' => '小窗基准尺寸',
			'settings.windowsPipBaseSizeDesc' => '横向取长边，竖向取高；范围 200–720。',
			'settings.windowsPipMinWidth' => '小窗最小宽度',
			'settings.windowsPipMinWidthDesc' => '小窗最小宽度，100–320。',
			'settings.windowsPipMinHeight' => '小窗最小高度',
			'settings.windowsPipMinHeightDesc' => '小窗最小高度，60–240。',
			'settings.fullscreenDefault' => '自动全屏',
			'settings.fullscreenDefaultDesc' => '当进入直播播放页，自动进入全屏',
			'settings.portraitSwipeSwitch' => '竖屏滑动换直播间',
			'settings.portraitSwipeSwitchDesc' => '滑动竖屏画面中段切换直播间。',
			'settings.keepScreenOn' => '播放时保持屏幕常亮',
			'settings.keepScreenOnDesc' => '播放时屏幕不休眠，暂停后恢复。',
			'settings.controlsAutoHide' => '控制条自动隐藏',
			'settings.controlsAutoHideDesc' => '播放时空闲这么久后隐藏控制条。',
			_ => null,
		} ?? switch (path) {
			'settings.controlsAutoHideValue' => ({required int count}) => '${count} 秒',
			'settings.controlsAutoHideAlways' => '常显',
			'settings.navAudience' => '观众指标',
			'settings.audiencePageDescription' => '卡片人数口径、真实在线优先与平台开关。',
			'settings.searchSections' => '分区',
			'settings.searchRows' => '具体设置',
			'settings.searchRowsMore' => ({required Object count}) => '还有 ${count} 条未显示',
			'settings.audienceMetric' => '观众数显示',
			'settings.audienceMetricDesc' => '热门、关注等卡片优先展示的观众指标。',
			'settings.audienceAutomatic' => '跟随平台',
			'settings.audienceOnline' => '在线观众',
			'settings.audiencePopularity' => '热度',
			'settings.audienceTotal' => '累计观看',
			'settings.audienceDisplayGroup' => '卡片显示与排行方式',
			'settings.audienceRealOnlineGroup' => '真实在线人数',
			'settings.audienceRealOnline' => '真实在线人数优先',
			'settings.audienceRealOnlineDesc' => '跟随平台：有在线数的用它，其余保留热度。',
			'settings.audiencePlatformsGroup' => '真实在线平台',
			'settings.audienceSourceRoomList' => '来源：房间列表/详情，可直接排行',
			'settings.audienceSourceRoomRealtime' => '来源：进入直播间后的实时消息',
			'settings.audienceHeatOnlyGroup' => '仅热度或累计观看的平台',
			'settings.backgroundSolid' => '纯色',
			'settings.backgroundGradient' => '渐变',
			'settings.backgroundLibraryEmpty' => '没有可用的壁纸',
			'settings.backgroundLibraryFailed' => '图库加载失败',
			'settings.backgroundLibraryApplied' => '已应用为背景',
			'settings.wallpaperSourceOfficial' => '官方壁纸',
			'settings.wallpaperSourceWallhaven' => 'Wallhaven',
			'settings.wallpaperSourceBing' => '必应壁纸',
			'settings.wallpaperSourceDeepin' => 'deepin',
			'settings.wallpaperSourceVideo' => '动态壁纸',
			'settings.wallpaperCategoryNature' => '自然',
			'settings.wallpaperCategoryAnime' => '动漫',
			'settings.wallpaperCategoryArt' => '艺术',
			'settings.wallpaperCategoryArchitecture' => '建筑',
			'settings.wallpaperCategoryLife' => '生命',
			'settings.wallpaperCategoryTexture' => '纹理',
			'settings.wallpaperCategoryOther' => '其他',
			'settings.wallpaperCategoryPopular' => '热门',
			'settings.wallpaperCategoryMinimalism' => '极简主义',
			'settings.wallpaperCategoryPatterns' => '图案',
			'settings.wallpaperCategoryLandscape' => '风景',
			'settings.wallpaperCategoryCosplay' => 'Cosplay',
			'settings.wallpaperCategorySpiderMan' => '蜘蛛侠',
			'settings.wallpaperCategoryGhibli' => '吉卜力',
			'settings.wallpaperCategoryNaruto' => '火影忍者',
			'settings.wallpaperCategorySciFi' => '科幻',
			'settings.wallpaperCategoryAnimeWallhaven' => '日漫',
			'settings.wallpaperCategoryAnimeGirls' => '动漫女孩',
			'settings.wallpaperCategoryCyberpunk' => '赛博朋克',
			'settings.wallpaperCategoryPixelArt' => '像素艺术',
			'settings.wallpaperCategoryArtwork' => '艺术画',
			'settings.wallpaperCategoryCityscape' => '城市景观',
			'settings.wallpaperCategoryDigitalArt' => '数字艺术',
			'settings.wallpaperCategoryFantasyArt' => '奇幻艺术',
			'settings.wallpaperCategoryFinalFantasy' => '最终幻想',
			'settings.tagManagement' => '标签管理',
			'settings.tagManagementDesc' => '自定义和管理直播间的过滤标签',
			'settings.tagAdd' => '添加标签',
			'settings.tagEdit' => '编辑标签',
			'settings.tagPin' => '移到最前',
			'settings.tagSaveAction' => '保存',
			'settings.tagNameLabel' => '标签名称',
			'settings.tagNameHint' => '例如“常看”“睡前听”',
			'settings.tagNoteLabel' => '备注描述（可选）',
			'settings.tagNoteHint' => '给这个标签写一句备注',
			'settings.tagNameEmpty' => '标签名称不能为空',
			'settings.tagNameDuplicate' => '已存在同名标签',
			'settings.tagSaveFailed' => '标签更改未保存，请重试',
			'settings.tagStale' => '这个标签已在别处被删除或修改',
			'settings.tagAddedToast' => ({required String name}) => '已添加标签“${name}”',
			'settings.tagSavedToast' => ({required String name}) => '已保存标签“${name}”',
			'settings.tagDeletedToast' => ({required String name}) => '已删除标签“${name}”',
			'settings.tagDeleteTitle' => ({required String name}) => '确定要永久删除标签“${name}”吗？',
			'settings.tagDeleteRoomsHint' => ({required int count}) => '${count} 个直播间会移出该标签，不会被取消关注。',
			'settings.tagDeleteBody' => '该标签还没有直播间在使用。',
			'settings.tagEmptyTitle' => '暂无自定义标签',
			'settings.tagEmptyHint' => '在关注页卡片的菜单里给房间加标签。',
			'settings.tagSortTip' => '拖动左侧把手调整顺序，关注页的标签栏按这个顺序显示。',
			'settings.tagRooms' => ({required int count}) => '${count} 个直播间',
			'settings.showUnplayableTitle' => '显示不能直接播放的直播',
			'settings.showUnplayableDesc' => '付费、加锁房间也进热门与分区。',
			'settings.windowsPipFreeAspect' => '小窗自由比例',
			'settings.windowsPipFreeAspectDesc' => '可自由压高度或拉宽度；关闭则保持视频形状。',
			'settings.windowsPipResetPosition' => '重置小窗位置和大小',
			'settings.windowsPipResetPositionDesc' => '清除记住的尺寸与位置。',
			'settings.windowsPipResetPositionConfirm' => '确定要清除已保存的小窗位置和大小吗？',
			'settings.windowsPipResetAction' => '重置',
			'settings.windowsPipResetPositionSuccess' => '已清除保存的小窗位置和大小',
			'settings.windowsPipResetPositionFailed' => '清除失败，请稍后再试',
			'settings.fitHeight' => '适应高度',
			'settings.fitWidth' => '适应宽度',
			'settings.fitScaleDown' => '等比缩小',
			'settings.styleNoEmoji' => '隐藏表情',
			'settings.styleTopMargin' => '顶部留白',
			'settings.styleBottomMargin' => '底部留白',
			'settings.roomCardSettingsTitle' => '房间卡片',
			'settings.roomCardSettingsDescription' => '选择卡片显示哪些信息，全设备共用。',
			'settings.roomCardPreview' => '卡片预览',
			'settings.roomCardPreviewTitle' => '今晚八点，一起聊聊新番和游戏',
			'settings.roomCardPreviewAnchor' => '夜色电台',
			'settings.roomCardPreviewArea' => '游戏分区',
			'settings.roomCardPreviewHint' => '改动会立即反映在这张卡片上。',
			'settings.roomCardVisibleContent' => '显示内容',
			'settings.roomCardShowTitle' => '标题',
			'settings.roomCardShowCoverTitle' => '房间分区',
			'settings.roomCardShowStatus' => '直播状态',
			'settings.roomCardShowAvatar' => '主播头像',
			'settings.roomCardShowAnchor' => '主播名称',
			'settings.roomCardShowPlatform' => '平台显示',
			'settings.roomCardShowAudience' => '热度',
			'settings.roomCardReplay' => '回放',
			'settings.roomCardResetCurrent' => '恢复默认显示',
			'settings.roomCardResetConfirmTitle' => '恢复默认显示？',
			'settings.roomCardResetConfirmBody' => '所有显示项回到默认，当前选择会丢失。',
			'settings.backgroundPreviewMedia' => '预览',
			'settings.backgroundCopyColor' => '复制色值',
			'settings.backgroundCopyGradient' => '复制渐变',
			'settings.backgroundCopyAddress' => '复制地址',
			'settings.backgroundDownloadFailed' => '下载失败',
			'settings.cacheRefreshThumbnails' => '刷新缩略图',
			'settings.cacheRefreshThumbnailsDesc' => '清空封面、头像与图标缓存。',
			'settings.cacheRefreshThumbnailsDone' => '缩略图已刷新',
			'settings.storageFolderDefaultLabel' => '默认',
			'settings.storageFolderCustomLabel' => '自定义',
			'settings.storageFolderPickFailed' => '无法选择下载目录',
			'settings.storageFoldersResetFailed' => '恢复默认目录失败',
			'settings.storageFolderPermissionHint' => '所选目录无法写入：请授予存储权限，或改用默认目录。',
			'settings.twitchLanguages' => 'Twitch 目录语言',
			'settings.twitchLanguagesDesc' => '只显示所选语言的直播；不选则显示全部。',
			'settings.twitchAllLanguages' => '全部语言',
			'settings.twitchLegacyLanguages' => '中文 + 韩语',
			'settings.twitchLanguagesHint' => '按主播语言过滤 Twitch 热门与分区目录。',
			'settings.twitchLanguage_zh' => '中文',
			'settings.twitchLanguage_en' => '英语',
			'settings.twitchLanguage_ko' => '韩语',
			'settings.twitchLanguage_ja' => '日语',
			'settings.twitchLanguage_es' => '西班牙语',
			'settings.twitchLanguage_pt' => '葡萄牙语',
			'settings.twitchLanguage_de' => '德语',
			'settings.twitchLanguage_fr' => '法语',
			'settings.twitchLanguage_ru' => '俄语',
			'settings.twitchLanguage_it' => '意大利语',
			'settings.twitchLanguage_th' => '泰语',
			'settings.twitchLanguage_vi' => '越南语',
			'settings.twitchLanguage_id' => '印度尼西亚语',
			'settings.twitchLanguage_tr' => '土耳其语',
			'settings.twitchLanguage_pl' => '波兰语',
			'settings.holdDanmakuOnPress' => '按住冻结',
			'settings.holdDanmakuOnPressDesc' => '按住时暂停，松手继续。',
			'settings.youtubeAllChat' => 'YouTube 显示全部聊天',
			'settings.youtubeAllChatDesc' => '开启请求全部聊天，关闭仅默认。',
			'settings.preferH264' => '虎牙优先 H.264',
			'settings.preferH264Desc' => '多种编码时优先 H.264，兼容性更好。',
			'settings.clipboardRoomTitle' => '打开剪贴板中的直播间？',
			'settings.clipboardRoomCodeTitle' => ({required Object title}) => '从分享口令识别到「${title}」，打开？',
			'settings.clipboardRoomDesc' => ({required Object platform, required Object roomId}) => '检测到 ${platform} 直播间 ${roomId}，打开？',
			'settings.clipboardRoomOpen' => '打开直播间',
			'settings.backgroundAudioOnly' => '后台仅音频',
			'settings.backgroundAudioOnlyDesc' => '后台只保留声音，回前台恢复画面。',
			'settings.pauseOnPipClose' => '关闭画中画时暂停',
			'settings.pauseOnPipCloseDesc' => '关小窗即暂停，回应用继续。',
			'settings.chatGiftsAboveTier' => '只显示贵重礼物',
			'settings.floatWindowSize' => '小窗大小',
			'settings.floatWindowSizeDesc' => '悬浮窗基础大小；拖动缩放按横竖屏分别记住。',
			'settings.floatWindowSmall' => '小',
			'settings.floatWindowMedium' => '中',
			'settings.floatWindowLarge' => '大',
			'settings.backgroundPauseDanmaku' => '后台暂停弹幕连接',
			'settings.backgroundPauseDanmakuDesc' => '进后台断开弹幕连接，回来重连。',
			'settings.douyuForceRenew' => '斗鱼每 5 分钟自动续期',
			'settings.douyuForceRenewDesc' => '定期续期 Cookie，减少掉登录。',
			'settings.tvMenuExpanded' => 'TV 侧栏始终展开',
			'settings.tvMenuExpandedDesc' => '侧栏常显名称；关闭后用图标轨。',
			'settings.backgroundPreviewSettingsTitle' => '播放设置',
			'settings.backgroundMoreImages' => '更多图片',
			'settings.backgroundMoreVideos' => '更多视频',
			'settings.backgroundMoreLoadFailed' => '更多内容加载失败',
			'settings.backgroundAutoPlay' => '自动播放',
			'settings.backgroundPlayInterval' => '播放间隔',
			'settings.backgroundIntervalSeconds' => ({required Object count}) => '${count} 秒',
			'settings.navHongguo' => '红果短剧',
			'settings.navHongguoInterface' => '卡片与界面',
			'settings.navHongguoDanmaku' => '弹幕',
			'settings.navHongguoDevice' => '设备与身份',
			'settings.hongguoDescription' => '红果伴侣服务与播放偏好。',
			'settings.hongguoInterfaceDesc' => '海报卡片上显示哪些信息。',
			'settings.hongguoDanmakuDesc' => '弹幕开关与字号、透明度、速度、密度。',
			'settings.hongguoDeviceDesc' => '本机注册的设备身份，可在这里重置。',
			'settings.hongguoQuality' => '默认清晰度',
			'settings.hongguoQualityDesc' => '打开剧集时优先的清晰度。',
			'settings.hongguoCardVisibleContent' => '卡片显示内容',
			'settings.hongguoCardRank' => '榜单排名',
			'settings.hongguoCardTags' => '来源标签',
			'settings.hongguoCardEpisodes' => '集数',
			'settings.hongguoCardToday' => '今日标记',
			'settings.hongguoCardScore' => '评分',
			'settings.hongguoCardFavorite' => '收藏标记',
			'settings.hongguoCardHot' => '封面热度',
			'settings.hongguoCardCategory' => '封面分类',
			'settings.hongguoCardMeta' => '信息行',
			'settings.hongguoCardSettingsTitle' => '剧集卡片',
			'settings.hongguoCardPreview' => '卡片预览',
			'settings.hongguoCardPreviewHint' => '改动会立即反映在这张卡片上。',
			'settings.hongguoCardResetCurrent' => '恢复默认显示',
			'settings.hongguoCardResetConfirmTitle' => '恢复默认显示？',
			'settings.hongguoCardResetConfirmBody' => '所有显示项回到默认，当前选择会丢失。',
			'settings.hongguoCardPreviewTitle' => '重逢在长街尽头',
			'settings.hongguoCardPreviewCategory' => '玄幻 / 逆袭',
			'settings.hongguoCardPreviewHot' => '1.2万人在看',
			'settings.hongguoCardPreviewIntro' => '离家十年的女儿回到小镇，在长街尽头遇见了旧日的邻居。',
			'settings.hongguoCardPreviewTag' => '独播',
			'settings.hongguoQualityBest' => '最高',
			'settings.hongguoQuality1080' => '1080P',
			'settings.hongguoQuality720' => '720P',
			'settings.hongguoQuality540' => '540P',
			'settings.hongguoQuality480' => '480P',
			'settings.hongguoQuality360' => '360P',
			'settings.hongguoDeviceReset' => '重置设备身份',
			'settings.hongguoDeviceResetDesc' => '忘记匿名设备身份，下次播放重新注册。',
			'settings.hongguoDeviceResetDone' => '设备身份已重置',
			'settings.navLogs' => '日志设置',
			'settings.logPageDescription' => '记录级别、文件轮转与存放位置。',
			'settings.logLevel' => '记录级别',
			'settings.logLevelDesc' => '低于此级别的日志不产生。',
			'settings.logFile' => '写入日志文件',
			'settings.logFileDesc' => '关闭后只保留内存中的最近日志。',
			'settings.logFileName' => '文件名',
			'settings.logFileNameDesc' => '日志文件的基名。',
			'settings.logFileNameHint' => '例如 PureLive',
			'settings.logExportFormat' => '保存格式',
			'settings.logExportFormatDesc' => '「保存到本地」导出日志时使用的文件格式。',
			'settings.logExportFormatText' => '纯文本 (.txt)',
			'settings.logExportFormatLog' => '日志文件 (.log)',
			'settings.logExportFormatJsonl' => 'JSON Lines (.jsonl)',
			'settings.logFileMaxBytes' => '单文件上限',
			'settings.logFileMaxBytesDesc' => '写满就切到下一个文件。',
			'settings.logFilesKept' => '保留文件数',
			'settings.logFilesKeptDesc' => '轮转后删除超出的旧文件。',
			'settings.logFilesKeptUnlimited' => '不限制',
			'settings.logDirectory' => '日志目录',
			'settings.logDirectoryResetTitle' => '恢复默认目录',
			'settings.logDirectoryResetDesc' => '回到数据目录下的 logs；已保存的日志留在原处。',
			'settings.logCopyPath' => '复制路径',
			'settings.logOpenFailed' => '无法打开目录',
			'settings.storageFolders' => '存储位置',
			'settings.storageFoldersDescription' => '各类文件的保存文件夹，可单独更换。',
			'settings.storageFolderVideos' => '视频',
			'settings.storageFolderShortDramas' => '短剧',
			'settings.storageFolderRecordings' => '录制',
			'settings.storageFolderScreenshots' => '截图',
			'settings.storageFolderMusic' => '歌曲',
			'settings.storageFolderWallpapers' => '壁纸',
			'settings.storageFolderVideoWallpapers' => '视频壁纸',
			'settings.storageFolderLyrics' => '歌词',
			'settings.storageFolderUpdates' => '更新包',
			'settings.storageFolderBackgrounds' => '壁纸素材',
			'settings.storageFolderFonts' => '字体',
			'settings.storageFolderLogs' => '日志',
			'settings.storageFolderCache' => '封面缓存',
			'settings.storageFolderData' => '应用数据',
			'settings.storageFolderDataDesc' => '设置、账号与观看记录的数据库，不随设备迁移。',
			'settings.storageFoldersUpdated' => '目录已更新',
			'settings.storageFolderRestart' => '重启应用后生效',
			'settings.storageFolderPick' => '选择目录',
			'settings.storageFolderReset' => '恢复默认',
			'settings.storageFolderResetDescription' => '将丢弃该文件夹已存储的自定义位置，恢复为设备默认路径，需重新选择才能找回。',
			'settings.storageFoldersResetAll' => '全部恢复默认',
			'settings.storageFoldersResetAllDescription' => '将丢弃全部文件夹的自定义位置，恢复为默认存储路径。',
			'settings.resetGroup' => '重置',
			'settings.roomCardGroup' => '房间卡片样式',
			'settings.hongguoDownloadTitle' => '视频下载',
			'settings.hongguoDownloadDescription' => '下载队列、清晰度与保存目录',
			'settings.huyaDownloadTitle' => '虎牙下载',
			'settings.huyaDownloadDescription' => '虎牙视频的下载任务与存放文件夹',
			'settings.storageFolderCopyPath' => '复制路径',
			'settings.localBackupTitle' => '本地备份',
			'settings.localBackupDescription' => '把备份文件写进本机文件夹，并从中恢复。',
			'settings.cloudBackupTitle' => '云端备份',
			'settings.cloudBackupDescription' => '备份存到云端，换设备登录即恢复。',
			'settings.cloudAdminTitle' => '账号管理',
			'settings.cloudAdminDescription' => '管理员查看账号、授予或撤销上传权限。',
			'settings.webdavHelpTitle' => 'WebDAV 帮助',
			'settings.webdavHelpDescription' => '以坚果云为例的接入指南。',
			'settings.webdavAutoBackupTitle' => '定时自动备份',
			'settings.webdavAutoBackupDescription' => '按设定间隔自动上传并清理备份。',
			'settings.lanSync' => '局域网同步',
			'settings.lanSyncDescription' => '与局域网设备按内容勾选同步。',
			'settings.lanSyncEnable' => '启用局域网同步',
			'settings.lanSyncEnableDesc' => '打开后本机可被发现并配对。',
			'settings.lanSyncThisDevice' => '本机',
			'settings.lanSyncDevices' => '设备',
			'settings.lanSyncPairedCount' => ({required int count}) => '${count} 台已配对',
			'settings.lanSyncSharedCount' => ({required int selected, required int total}) => '已共享 ${selected}/${total} 项',
			'settings.lanSyncConflictSection' => '冲突处理',
			'settings.lanSyncHistory' => '同步记录',
			'settings.lanSyncSyncing' => '同步中',
			'settings.lanSyncTaskCancelled' => '已取消',
			'settings.lanSyncTaskPaused' => '已暂停',
			'settings.lanSyncDeviceName' => '本机名称',
			'settings.lanSyncDeviceNameDesc' => '展示给其他设备的名字。',
			'settings.lanSyncDeviceNameSaved' => '设备名已更新',
			'settings.lanSyncFingerprint' => '本机证书指纹',
			'settings.lanSyncFingerprintCopied' => '指纹已复制',
			'settings.lanSyncNearbyEmpty' => '没有发现设备。两台设备需在同一网络且都打开同步。',
			'settings.lanSyncPair' => '配对',
			'settings.lanSyncForget' => '撤销',
			'settings.lanSyncSyncNow' => '立即同步',
			'settings.lanSyncSyncDone' => '同步完成',
			'settings.lanSyncSyncPartial' => '同步完成，部分内容未同步',
			'settings.lanSyncSyncFailed' => '同步失败',
			'settings.lanSyncConflictPolicy' => '冲突时保留',
			'settings.lanSyncPolicyRemote' => '对方修改',
			'settings.lanSyncPolicyLocal' => '本机修改',
			'settings.lanSyncReadAllowed' => '允许读取',
			'settings.lanSyncWriteAllowed' => '允许修改',
			'settings.lanSyncRevoked' => '已撤销对该设备的信任',
			'settings.lanSyncStateWaiting' => '等待对方确认…',
			'settings.lanSyncPairTitle' => '设备配对',
			'settings.lanSyncPairIntro' => '请核对两台设备显示的数字是否一致，然后双方都点确认。',
			'settings.lanSyncPairFrom' => ({required Object name}) => '来自「${name}」的配对请求',
			'settings.lanSyncPairConfirm' => '数字一致，确认',
			'settings.lanSyncPairReject' => '不一致，拒绝',
			'settings.lanSyncPairAccepted' => '已配对',
			'settings.lanSyncPairRejected' => '已拒绝配对',
			'settings.lanSyncPairExpired' => '配对请求已过期，请重新发起',
			'settings.lanSyncPairMismatch' => '两台设备密钥不一致，配对已终止。该网络可能存在中间人。',
			'settings.lanSyncPairCountdown' => ({required int seconds}) => '${seconds} 秒后过期',
			'settings.lanSyncScopes' => '同步内容',
			'settings.lanSyncScopesTitle' => '本机共享的数据',
			'settings.lanSyncScopesDesc' => '勾选的内容与已配对设备互相同步，其余只留本机。',
			'settings.lanSyncScopeFavorites' => '关注房间',
			'settings.lanSyncScopeFavoritesDesc' => '关注的主播与房间、标签。',
			'settings.lanSyncScopeAreaFollows' => '关注分区',
			'settings.lanSyncScopeAreaFollowsDesc' => '关注的直播分区。',
			'settings.lanSyncScopeHistory' => '观看历史',
			'settings.lanSyncScopeHistoryDesc' => '看过的房间与时间。',
			'settings.lanSyncScopeRecordings' => '录制任务',
			'settings.lanSyncScopeRecordingsDesc' => '录制任务的设置；正在录制的任务不会被对方改动。',
			'settings.lanSyncScopeIptv' => 'IPTV 设置',
			'settings.lanSyncScopeIptvDesc' => '播放列表、分组、节目单源与频道映射。',
			'settings.lanSyncScopeMultiview' => '多画面布局',
			'settings.lanSyncScopeMultiviewDesc' => '多画面的布局与各格子里的房间。',
			'settings.lanSyncScopeAppearance' => '主题与外观',
			'settings.lanSyncScopeAppearanceDesc' => '主题、背景、窗口、导航与界面偏好。',
			'settings.lanSyncScopePlayback' => '播放',
			'settings.lanSyncScopePlaybackDesc' => '播放器与直播间的偏好。',
			'settings.lanSyncScopeDanmaku' => '弹幕',
			'settings.lanSyncScopeDanmakuDesc' => '弹幕显示与过滤的偏好。',
			'settings.lanSyncScopeMusic' => '音乐播放器',
			'settings.lanSyncScopeMusicDesc' => '音乐播放器的偏好。',
			'settings.lanSyncScopeMusicLibrary' => '音乐曲库',
			'settings.lanSyncScopeMusicLibraryDesc' => '歌单、收藏、最近播放、不喜欢规则与关联歌词。',
			'settings.lanSyncScopeRecorder' => '录制',
			'settings.lanSyncScopeRecorderDesc' => '录制器的偏好。',
			'settings.lanSyncScopeModules' => '模块',
			'settings.lanSyncScopeModulesDesc' => 'IPTV、红果、点播、站点与浏览的偏好。',
			'settings.lanSyncScopeSecrets' => '账号凭据',
			'settings.lanSyncScopeSecretsDesc' => 'Cookie 与密码等，明文传给对方。',
			'settings.lanSyncScopeSecretsOff' => '要同步凭据，先在「备份与恢复」里打开「包含账号凭据」。',
			'settings.lanSyncConflictPolicyDesc' => '同一项两边都改时，保留哪一方。',
			'settings.lanSyncGrants' => '授权',
			'settings.lanSyncGrantsTitle' => ({required String name}) => '「${name}」的授权',
			'settings.lanSyncGrantsIntro' => '按内容决定这台设备能从本机读取什么、能改动本机的什么。',
			'settings.lanSyncGrantAll' => '全部允许',
			'settings.lanSyncGrantNone' => '全部禁止',
			'settings.lanSyncGrantsSaved' => '授权已更新',
			'settings.lanSyncGrantsFailed' => '授权保存失败',
			'settings.lanSyncGrantsSummary' => ({required int read, required int write, required int total}) => '可读 ${read} · 可改 ${write} · 共 ${total} 项',
			'settings.lanSyncConflicts' => ({required int count}) => '${count} 个冲突待处理',
			'settings.lanSyncKeepLocal' => '保留本机',
			'settings.lanSyncKeepRemote' => '采用对方',
			'settings.lanSyncConflictResolved' => '冲突已处理',
			'settings.lanSyncConflictOutdated' => '本机数据刚变过，请重新查看后再决定',
			'settings.navMusicInterface' => '界面与列表',
			'settings.musicInterfaceDescription' => '列表行、来源与不喜欢的显示方式。',
			'settings.navMusicStorage' => '存储与重置',
			'settings.musicStorageDescription' => '缓存清理与恢复默认。',
			'settings.navBackgroundGuide' => '后台播放引导',
			'settings.backgroundGuideDescription' => '系统对应用的后台限制与开关。',
			'settings.backgroundGuideUnavailable' => '这台设备没有后台引导可看。',
			'settings.backgroundGuideOpenFailed' => '没有打开任何系统页面',
			'settings.externalLinkOpenFailed' => '未能打开外部链接',
			'settings.backgroundGuidePowerSave' => '省电模式开着：它可能在后台停掉播放。',
			'settings.backgroundGuideManualNote' => ({required Object rom}) => '${rom} 不向应用报告这些开关，请在系统里自行确认。',
			'settings.backgroundGuideStateOk' => '正常',
			'settings.backgroundGuideStateTodo' => '待处理',
			'settings.backgroundGuideStateManual' => '需自查',
			'settings.backgroundGuideNotifications' => '通知权限',
			'settings.backgroundGuideNotificationsHow' => '锁屏与后台的播放提醒走通知；关掉后后台可能被系统加码限制。',
			'settings.backgroundGuideBattery' => '电池优化豁免',
			'settings.backgroundGuideBatteryHow' => '把本应用设为不优化，后台播放不被省电策略掐断。',
			'settings.backgroundGuideRestricted' => '后台受限',
			'settings.backgroundGuideRestrictedHow' => '系统正在限制本应用的后台活动，去应用信息里解除。',
			'settings.backgroundGuideDataSaver' => '流量节省程序',
			'settings.backgroundGuideDataSaverHow' => '节省程序开着且没放行本应用，后台用不了移动数据。',
			'settings.backgroundGuideXiaomiAutostart' => '自启动权限',
			'settings.backgroundGuideXiaomiAutostartHow' => 'MIUI/HyperOS 要求允许自启动，后台才稳。',
			'settings.backgroundGuideOppoAutostart' => '自启动权限',
			'settings.backgroundGuideOppoAutostartHow' => 'ColorOS/realme UI 要求允许自启动，后台才稳。',
			'settings.backgroundGuideVivoAutostart' => '自启动权限',
			'settings.backgroundGuideVivoAutostartHow' => 'OriginOS/Funtouch 要求允许后台弹出与自启动。',
			'settings.backgroundGuideXiaomiBattery' => '省电策略',
			'settings.backgroundGuideXiaomiBatteryHow' => '把本应用设为「无限制」，不要「后台超过 10 分钟后关闭」。',
			'settings.backgroundGuideOppoBattery' => '耗电管理',
			'settings.backgroundGuideOppoBatteryHow' => '允许后台运行，不要被「智能耗电保护」拦下。',
			'settings.backgroundGuideVivoPower' => '后台高耗电',
			'settings.backgroundGuideVivoPowerHow' => '允许本应用后台高耗电，播放才不会被判成异常。',
			'settings.backgroundGuideHuaweiLaunch' => '应用启动管理',
			'settings.backgroundGuideHuaweiLaunchHow' => '关闭自动管理，手动允许自启动/关联启动/后台活动。',
			'settings.backgroundGuideSamsungBattery' => '电池用量',
			'settings.backgroundGuideSamsungBatteryHow' => '把本应用设为「不受限制」。',
			'settings.backgroundGuideSamsungSleeping' => '休眠应用',
			'settings.backgroundGuideSamsungSleepingHow' => '把本应用从深度休眠/休眠列表里移出。',
			'settings.backgroundGuideMeizuBackground' => '后台管理',
			'settings.backgroundGuideMeizuBackgroundHow' => 'Flyme 的后台管控里放行本应用。',
			'settings.backgroundGuideLockRecents' => '最近任务里加锁',
			'settings.backgroundGuideLockRecentsHow' => '在最近任务里下拉本应用加锁，清理时不会被杀。',
			'settings.downloadStatusQueued' => '排队中',
			'settings.downloadStatusProcessing' => '整理中',
			'settings.downloadStatusCancelled' => '已取消',
			'settings.downloadDeleteFile' => '删除文件',
			'settings.downloadPlay' => '播放',
			'settings.downloadMaxConcurrent' => '同时下载数',
			'settings.downloadMaxConcurrentDesc' => '同时进行的下载任务数量，改动即时生效。',
			'settings.downloadDirectoryDefaultDesc' => '回到应用默认的视频目录。',
			'settings.downloadDirectoryDefault' => '恢复默认目录',
			'settings.downloadDirectoryUpdated' => '保存目录已更新',
			'settings.downloadDirectoryResetDone' => '已恢复默认目录',
			'settings.downloadDirectoryFailed' => '保存目录未能更新',
			'settings.downloadDirectory' => '保存目录',
			'settings.downloadDeleteFileBody' => '视频文件会被一并删除，此操作无法撤销。',
			'settings.downloadDeleteFailed' => '文件未能删除',
			'settings.downloadRecordRemoveFailed' => '下载记录未能移除',
			'settings.downloadRecordRemovePartial' => ({required int removed, required int failed}) => '已移除 ${removed} 项，${failed} 项失败',
			'settings.downloadPauseAll' => '全部暂停',
			'settings.downloadResumeAll' => '全部继续',
			'settings.downloadQueuedNotice' => '已加入下载队列',
			'settings.downloadRetryAllFailed' => '重试全部失败',
			'settings.backgroundGroup' => '后台播放',
			'settings.refreshIntervalDesc' => '关注页在前台时，按这个间隔自动刷新一次。',
			'settings.thumbnailRefreshIntervalDesc' => '关闭状态的封面按这个间隔轮询，开播即点亮。',
			'settings.phoneColumnsDesc' => '窄屏一屏几张卡片。',
			'settings.aboutGroupVersion' => '版本',
			'settings.aboutGroupRelease' => '发布',
			'settings.aboutGroupProject' => '项目',
			'settings.checkNow' => '检查',
			'settings.hongguoPagesGroup' => '页面',
			'settings.vodAccountGroup' => '账号',
			'settings.searchNoResultsDesc' => '换个词试试，搜索覆盖名称和分组。',
			'shield.title' => '弹幕屏蔽',
			'shield.description' => '按关键词、用户与相似度过滤直播间弹幕，规则保存在本机。',
			'shield.masterTitle' => '总开关',
			'shield.enabled' => '启用屏蔽',
			'shield.enabledDescription' => '关闭后所有规则暂停。',
			'shield.similarityTitle' => '相似弹幕过滤',
			'shield.similarityEnabled' => '相似弹幕过滤',
			'shield.similarityEnabledDescription' => '过滤短时间内高度相似的弹幕。',
			'shield.similarityThreshold' => '相似度阈值',
			'shield.similarityThresholdDescription' => '越高越严格。',
			'shield.similarityCacheDuration' => '缓存时间',
			'shield.similarityCacheDurationDescription' => '这段时间内不重复显示。',
			'shield.similarityMaxCacheSize' => '最大缓存数量',
			'shield.similarityMaxCacheSizeDescription' => '缓存占用的内存上限。',
			'shield.similaritySeconds' => ({required Object seconds}) => '${seconds} 秒',
			'shield.repeatTitle' => '重复弹幕过滤',
			'shield.repeatEnabled' => '合并重复弹幕',
			'shield.repeatEnabledDescription' => '相同内容只保留第一条。',
			'shield.repeatWindow' => '合并时间',
			'shield.keywordsTitle' => '关键词',
			'shield.usersTitle' => '用户',
			'shield.keywordFieldHint' => '输入要屏蔽的关键词，/…/ 是正则',
			'shield.userFieldHint' => '输入要屏蔽的用户名',
			'shield.add' => '添加',
			'shield.keywordsEmpty' => '还没有屏蔽关键词',
			'shield.usersEmpty' => '还没有屏蔽的用户',
			'shield.clear' => '清空全部',
			'shield.clearConfirmDesc' => '列表将被清空，需要时再重新添加。',
			'shield.listFull' => '列表已满，先删掉一些再添加',
			'shield.duplicateEntry' => '该条目已在屏蔽列表中',
			'shield.invalidEntry' => '内容不能为空',
			'shield.added' => '已添加屏蔽',
			'shield.removed' => '已移除',
			'shield.moreNotShown' => ({required Object count}) => '还有 ${count} 项未显示',
			'shield.cleared' => '已清空',
			'shield.removeEntry' => '移除这条屏蔽规则',
			'shield.contentTitle' => '内容屏蔽',
			'shield.blockEmoteOnly' => '屏蔽纯表情',
			'shield.blockEmoteOnlyDescription' => '纯表情弹幕不显示。',
			'shield.blockLong' => '屏蔽超长',
			'shield.blockLongDescription' => '超过字数的弹幕不显示。',
			'shield.blockLongLength' => '字数上限',
			'shield.blockLongLengthDescription' => '10–100 字，表情算一个字。',
			'shield.blockLongLengthValue' => ({required int count}) => '${count} 字',
			'shield.douyuSuspected' => '过滤斗鱼机器弹幕',
			'shield.douyuSuspectedDescription' => '隐藏疑似机器人弹幕，可能误伤普通聊天。',
			'shield.patternRejected' => '这条正则太长、写错或跑不动，不能用',
			'shield.patternTooSlow' => '这条正则逐条匹配太慢，会拖住消息过滤',
			'shield.blockedThisStream' => ({required Object count}) => '本场已屏蔽 ${count} 条',
			'shield.coloredOnly' => '只显示彩色弹幕',
			'shield.coloredOnlyDescription' => '灰色弹幕（红绿蓝相等的默认色）不显示。',
			'shield.minUserLevel' => '用户等级下限',
			'shield.minUserLevelDescription' => '低于该等级的弹幕不显示；等级未知的永不屏蔽。',
			'shield.minFansLevel' => '粉丝等级下限',
			'shield.minFansLevelDescription' => '低于该等级的弹幕不显示；粉丝牌未知的永不屏蔽。',
			'shield.levelValue' => ({required int count}) => '${count} 级',
			'shield.levelOff' => '关闭',
			'shield.paused' => '已暂停',
			'shield.blockedLabel' => '本场已屏蔽',
			'shield.rulesEnabled' => ({required int enabled, required int total}) => '启用 ${enabled}/${total} 项',
			'shield.entriesCount' => ({required int count}) => '${count} 条',
			'shield.usersCount' => ({required int count}) => '${count} 人',
			_ => null,
		} ?? switch (path) {
			'shield.rulesTab' => '规则',
			'shield.openSettings' => '完整设置',
			'shield.searchHint' => '筛选已屏蔽条目',
			'shield.searchEmpty' => '没有匹配的条目',
			'shield.regexHint' => '支持 /正则/ 语法，如 /代练|广告/',
			'shield.levelTitle' => '等级门槛',
			'shield.antiSpamTitle' => '防刷屏',
			'shield.activeRulesSummary' => ({required int count}) => '规则 ${count} 项',
			'shield.blockedCountBadge' => ({required int count}) => '已屏蔽 ${count}',
			'shield.collapseMore' => '收起',
			'sites.title' => '站点',
			'sites.live' => '直播',
			'sites.search' => '搜索',
			'sites.rooms' => '房间',
			'toolbox.title' => '工具箱',
			'toolbox.groupData' => '数据',
			'toolbox.toolNetworkTitle' => '平台节点',
			'toolbox.toolNetworkDescription' => '测试各平台接口的连通性与延迟。',
			'toolbox.toolLogsTitle' => '日志',
			'toolbox.back' => '返回',
			'toolbox.confirm' => '确认',
			'toolbox.cancel' => '取消',
			'toolbox.linkFieldLabel' => '平台链接',
			'toolbox.linkFieldHint' => '粘贴直播间链接或分享文字',
			'toolbox.linkOpen' => '打开直播间',
			'toolbox.linkPaste' => '粘贴',
			'toolbox.linkClear' => '清空',
			'toolbox.linkClipboardRooms' => '识别剪贴板直播间链接',
			'toolbox.linkResolvedTitle' => '解析结果',
			'toolbox.linkPlatform' => '平台',
			'toolbox.linkRoom' => '房间号',
			'toolbox.linkEmpty' => '请先粘贴链接',
			'toolbox.linkUnsupported' => '无法识别该链接，暂不支持此平台。',
			'toolbox.linkTimeout' => '解析超时，请检查网络后重试。',
			'toolbox.linkFailed' => '解析失败，请稍后重试。',
			'toolbox.linkSupportTitle' => '支持解析的平台',
			'toolbox.linkSupportHint' => '以下平台的直播间链接可以直接解析并打开。',
			'toolbox.cacheSize' => '占用内存',
			'toolbox.cacheClear' => '清理缓存',
			'toolbox.cacheClearDesc' => '释放图片缓存占用的内存，不影响收藏与历史。',
			'toolbox.linkDirect' => '获取直链',
			'toolbox.linkDirectTitle' => '直链地址',
			'toolbox.linkDirectQuality' => '画质',
			'toolbox.linkDirectLines' => '播放地址',
			'toolbox.linkDirectCopy' => '复制',
			'toolbox.linkDirectCopyDone' => '直链已复制',
			'toolbox.linkDirectEmpty' => '这个房间暂时没有可用的直链',
			'toolbox.linkDirectFailed' => '直链读取失败',
			'toolbox.nodeTestAll' => '全部测速',
			'toolbox.nodeTest' => '测速',
			'toolbox.nodeTesting' => '测速中',
			'toolbox.nodeUntested' => '未测速',
			'toolbox.nodeReachable' => '正常',
			'toolbox.nodeFailed' => '失败',
			'toolbox.nodeNoSites' => '没有可测速的平台',
			'toolbox.nodeHint' => '点「测速」检查这个平台。',
			'toolbox.nodeAnswer' => ({required int count}) => '返回 ${count} 个房间',
			'toolbox.nodeSourceRecommended' => '推荐接口',
			'toolbox.nodeSourceHot' => '热门接口',
			'toolbox.nodeSummary' => ({required Object ok, required Object tested, required Object total}) => '${ok} / ${tested} 可用 · 共 ${total} 个平台',
			'toolbox.nodeUntestedSummary' => ({required Object total}) => '尚未测速 · 共 ${total} 个平台',
			'toolbox.logsSection' => '日志与诊断',
			'toolbox.logsExport' => '复制日志',
			'toolbox.logsClear' => '清空日志',
			'toolbox.logsClearConfirm' => '清空内存日志？',
			'toolbox.logsClearConfirmDesc' => '内存中的日志会被删除，日志文件不受影响。',
			'toolbox.logsSearch' => '搜索日志…',
			'toolbox.logsEmptyTitle' => '还没有日志',
			'toolbox.logsEmptyDescription' => '应用启动、网络请求与错误会记录在这里。',
			'toolbox.logsAutoOn' => '自动滚动已开启',
			'toolbox.logsAutoOff' => '自动滚动已关闭（滚动到底部可开启）',
			'toolbox.logsLines' => ({required int count}) => '${count} 行',
			'toolbox.logsScrollBottom' => '滚动到底部',
			'toolbox.logsCopied' => '日志已复制',
			'toolbox.logsCopyEmpty' => '没有可复制的日志',
			'toolbox.logsOpenFolder' => '打开所在文件夹',
			'toolbox.logsLevelLabel' => '级别',
			'toolbox.logsSave' => '保存到本地',
			'toolbox.logsSaved' => '日志已保存',
			'toolbox.logsSaveFailed' => '日志保存失败',
			'toolbox.nodeNoSitesDesc' => '先在站点设置里添加要检测的平台。',
			'vod.searchHint' => '搜索 Bilibili 视频',
			'vod.downloadAllParts' => '下载全部分 P',
			'vod.downloadAllConfirmDesc' => ({required Object count}) => '将这个视频的全部 ${count} 个分 P 按当前画质加入下载队列。',
			'vod.downloadAllQueued' => ({required Object count}) => '已加入下载队列 ${count} 个分 P',
			'vod.downloadAllFailed' => ({required Object count}) => '${count} 个分 P 未能加入队列',
			'vod.suggestTitle' => '搜索建议',
			'vod.idleTitle' => '搜索点播视频',
			'vod.idleDescription' => '输入关键词搜索 Bilibili 的视频。',
			'vod.noResultsTitle' => '没有找到视频',
			'vod.noResultsDescription' => '换个关键词再试试。',
			'vod.retry' => '重试',
			'vod.tabRecommend' => '推荐',
			'vod.tabPopular' => '热门',
			'vod.tabDynamics' => '动态',
			'vod.dynamicsLoginTitle' => '登录后查看动态',
			'vod.dynamicsLoginDescription' => '动态来自你关注的 UP 主，需要一个 Bilibili 登录。',
			'vod.signIn' => '登录 Bilibili',
			'vod.dynamicsFailed' => '动态没有加载出来',
			'vod.dynamicsEmptyTitle' => '还没有动态',
			'vod.dynamicsEmptyDescription' => '关注的 UP 主更新后会出现在这里。',
			'vod.loadMore' => '加载更多',
			'vod.regions' => '分区',
			'vod.regionAnimation' => '动画',
			'vod.regionGames' => '游戏',
			'vod.regionGuichu' => '鬼畜',
			'vod.regionMusic' => '音乐',
			'vod.regionDance' => '舞蹈',
			'vod.regionFilm' => '影视',
			'vod.regionEntertainment' => '娱乐',
			'vod.regionKnowledge' => '知识',
			'vod.regionTech' => '科技数码',
			'vod.regionNews' => '资讯',
			'vod.regionFood' => '美食',
			'vod.regionAutomotive' => '汽车',
			'vod.regionFashion' => '时尚美妆',
			'vod.regionSports' => '体育运动',
			'vod.regionAnimals' => '动物',
			'vod.rankings' => '排行榜',
			'vod.rankingAll' => '全站',
			'vod.rankingAnimation' => '动画',
			'vod.rankingGame' => '游戏',
			'vod.rankingGuichu' => '鬼畜',
			'vod.rankingMusic' => '音乐',
			'vod.rankingDance' => '舞蹈',
			'vod.rankingFilm' => '影视',
			'vod.rankingKnowledge' => '知识',
			'vod.rankingLife' => '生活',
			'vod.rankingFashion' => '时尚',
			'vod.rankingEntertainment' => '娱乐',
			'vod.rankingDocumentary' => '纪录片',
			'vod.rankingMovie' => '电影',
			'vod.rankingTv' => '电视剧',
			'vod.rankingEmptyDescription' => '这个榜单暂时没有视频。',
			'vod.collections' => '合集',
			'vod.collectionUpdated' => ({required String date}) => '${date} 更新',
			'vod.collectionEmptyTitle' => '还没有合集',
			'vod.collectionEmptyDescription' => 'TA 创建的合集会出现在这里。',
			'vod.collectionFailed' => '合集没有加载出来',
			'vod.search' => '搜索',
			'vod.home' => '主页',
			'vod.personal' => '个人',
			'vod.searchKindVideo' => '视频',
			'vod.searchKindBangumi' => '番剧',
			'vod.searchKindCinema' => '影视',
			'vod.searchKindUser' => '用户',
			'vod.searchFilterTitle' => '筛选',
			'vod.searchConditionSort' => '排序',
			'vod.searchConditionDuration' => '时长',
			'vod.searchConditionUser' => '身份',
			'vod.fans' => '粉丝',
			'vod.videoCount' => '视频',
			'vod.refresh' => '刷新',
			'vod.regionEmptyDescription' => '这个分区暂时没有推荐视频。',
			'vod.pgcTitle' => '影视',
			'vod.pgcAnime' => '番剧',
			'vod.pgcMovie' => '电影',
			'vod.pgcDocumentary' => '纪录片',
			'vod.pgcGuochuang' => '国创',
			'vod.pgcTv' => '电视剧',
			'vod.pgcVariety' => '综艺',
			'vod.pgcEmptyDescription' => '这个分类暂时没有内容。',
			'vod.feedEmptyDescription' => '这里暂时没有视频，稍后再来看看。',
			'vod.episodes' => '选集',
			'vod.following' => '已追',
			'vod.pictureOnly' => '仅画面',
			'vod.sort' => '排序',
			'vod.sortTotalrank' => '综合',
			'vod.sortClick' => '播放多',
			'vod.sortPubdate' => '最新',
			'vod.sortDm' => '弹幕多',
			'vod.sortStow' => '收藏多',
			'vod.duration' => '时长',
			'vod.durationAny' => '全部时长',
			'vod.durationUnder10' => '10 分钟以下',
			'vod.duration10to30' => '10–30 分钟',
			'vod.duration30to60' => '30–60 分钟',
			'vod.durationOver60' => '60 分钟以上',
			'vod.related' => '相关推荐',
			'vod.relatedEmpty' => '没有可连播的相关视频',
			'vod.changeRelated' => '换一换',
			'vod.parts' => '分P',
			'vod.views' => '播放',
			'vod.tags' => '标签',
			'vod.score' => '评分',
			'vod.danmaku' => '弹幕',
			'vod.danmakuInputHint' => '发个友爱的弹幕见证当下',
			'vod.danmakuSend' => '发送',
			'vod.danmakuSent' => '弹幕发送成功',
			'vod.danmakuSendFailed' => '弹幕发送失败',
			'vod.danmakuEtiquette' => '弹幕礼仪',
			'vod.likes' => '点赞',
			'vod.coins' => '投币',
			'vod.favorites' => '收藏',
			'vod.likeFailed' => '点赞失败',
			'vod.followUp' => '关注',
			'vod.followedUp' => '已关注',
			'vod.followFailed' => '关注失败',
			'vod.followUpConfirmTitle' => '不再关注',
			'vod.followUpConfirmDesc' => ({required Object name}) => '不再关注 ${name}？',
			'vod.detailsTitle' => '视频详情',
			'vod.anchorVideosRow' => 'TA 的视频',
			'vod.seasonFollow' => '追番',
			'vod.seasonFollowOn' => '追番成功',
			'vod.seasonFollowOff' => '已取消追番',
			'vod.seasonFollowFailed' => '追番操作失败',
			'vod.noDescription' => '这个视频没有简介。',
			'vod.nextPart' => '下一P',
			'vod.previousPart' => '上一P',
			'vod.resumedAt' => ({required Object time}) => '已为你续播到 ${time}',
			'vod.nextPartIn' => ({required int seconds}) => '${seconds} 秒后播放下一 P',
			'vod.headRemaining' => ({required Object time}) => '片头还剩 ${time}',
			'vod.skipHead' => '跳过片头',
			'vod.inTail' => '已进入片尾',
			'vod.skipTail' => '跳过片尾',
			'vod.skipHeadTail' => '片头片尾',
			'vod.autoSkipHeadTail' => '自动跳过',
			'vod.setHeadHere' => '把这里设为片头点',
			'vod.setTailHere' => '把这里设为片尾点',
			'vod.clearSkipPoints' => '清除标记',
			'vod.clearSkipPointsConfirmDesc' => '清除后需重新标记，确定清掉这部分的片头片尾点吗？',
			'vod.subtitles' => '字幕',
			'vod.subtitleOff' => '关闭字幕',
			'vod.subtitleAuto' => '自动生成',
			'vod.subtitleNone' => '这个视频没有字幕轨。',
			'vod.subtitleNeedsLogin' => '登录 B 站后才会有字幕轨。',
			'vod.gestureSpeedHold' => '松手恢复',
			'vod.skipHeadTailSwitch' => '自动跳过片头片尾',
			'vod.skipHeadTailSwitchDesc' => '片头一到就跳到正片，片尾一到就算播完。',
			'vod.longPressSpeed' => '长按倍速',
			'vod.longPressSpeedDesc' => '按住画面时用的倍速，松手回到原来的速度。',
			'vod.seekPreview' => '进度条预览',
			'vod.seekPreviewDesc' => '指针停在进度条上时，显示那一帧的画面和它的时间。',
			'vod.silentNotice' => '这个清晰度只有画面，没有声音；换一个清晰度试试。',
			'vod.previewTitle' => '下载预览',
			'vod.previewNotice' => ({required Object time}) => '当前为试看片段（前 ${time}），完整正片需要开通大会员。',
			'vod.previewPlain' => '当前为试看片段，完整正片需要开通大会员。',
			'vod.previewEnded' => '试看结束：完整正片需要开通大会员',
			'vod.previewOpenMember' => '开通大会员',
			'vod.opening' => '正在打开视频…',
			'vod.openFailed' => '视频打开失败',
			'vod.chargingOnly' => '该视频为充电专属视频，需要在 B 站为 UP 主充电后观看',
			'vod.areaLimited' => '该内容有地区限制，当前地区无法观看',
			'vod.downloadRefused' => '站方未提供该视频的播放资源，充电专属或地区限制的内容无法下载',
			'vod.archiveNoParts' => '这个稿件没有任何分P',
			'vod.up' => 'UP主',
			'vod.uploaderVideos' => ({required Object count}) => '${count} 个视频',
			'vod.openingSpeed' => '默认倍速',
			'vod.openingSpeedDesc' => '打开视频时的倍速；播放器菜单只改当前视频。',
			'vod.finishAction' => '播放结束动作',
			'vod.finishActionDesc' => '一集播完之后做什么。',
			'vod.finishPause' => '停在最后一帧',
			'vod.finishNextPart' => '播放下一分P',
			'vod.finishExit' => '退出播放',
			'vod.finishRelated' => '播放相关推荐',
			'vod.showDetails' => '显示视频详情',
			'vod.showDetailsDesc' => '关闭后隐藏 UP 主、数据和简介。',
			'vod.infoColumn' => '信息栏',
			'vod.cardElements' => '卡片显示项',
			'vod.cardPlays' => '播放量',
			'vod.cardDanmaku' => '弹幕数',
			'vod.cardDuration' => '时长',
			'vod.cardUploader' => 'UP 主',
			'vod.cardAvatar' => 'UP 主头像',
			'vod.cardSeasonState' => '更新状态',
			'vod.cardPreviewTitle' => '【4K 修复】完整版：这一首循环了整个夏天',
			'vod.cardPreviewUploader' => '凌晨四点还在剪片的人',
			'vod.cardPreviewState' => '更新至第 12 话',
			'vod.playbackReset' => '恢复默认播放行为',
			'vod.playbackResetDesc' => '默认倍速、播完下一分P、显示详情。',
			'vod.personalTitle' => '我的视频',
			'vod.personalToView' => '稍后再看',
			'vod.personalHistory' => '历史',
			'vod.personalFavourites' => '收藏',
			'vod.personalSavedSource' => '我的收藏',
			'vod.savedRemove' => '移出我的收藏',
			'vod.savedRemoveFailed' => '移出失败',
			'vod.shortcutSeekBack' => '后退',
			'vod.shortcutSeekForward' => '快进',
			'vod.shortcutSpeedDown' => '减速播放',
			'vod.shortcutSpeedUp' => '加速播放',
			'vod.shortcutWindowFullscreen' => '窗口全屏',
			'vod.personalFollowing' => '追番',
			'vod.personalUploaders' => '关注的UP主',
			'vod.uploadersEmptyTitle' => '还没有关注的 UP 主',
			'vod.uploadersEmptyDescription' => '在视频页或 UP 主主页点关注，他们会出现在这里。',
			'vod.followingBangumi' => '番剧',
			'vod.followingCinema' => '影视',
			'vod.personalCount' => ({required Object count}) => '共 ${count} 个',
			'vod.signInNeededTitle' => '登录后可见',
			'vod.signInNeededDescription' => '这个列表在你登录的 Bilibili 账号上。',
			'vod.toViewEmptyTitle' => '稍后再看是空的',
			'vod.toViewEmptyDescription' => '在 Bilibili 上标记「稍后再看」的视频会出现在这里。',
			'vod.toViewRemove' => '从稍后再看移除',
			'vod.toViewRemoveFailed' => '这一条没有移除，稍后再试',
			'vod.toViewAdd' => '稍后再看',
			'vod.toViewAddAdded' => '已加入稍后再看',
			'vod.toViewAddFailed' => '加入稍后再看失败，请重试',
			'vod.followingEmptyTitle' => '还没有追番',
			'vod.followingEmptyDescription' => '在 Bilibili 上追的番剧和影视会出现在这里。',
			'vod.comments' => '评论',
			'vod.commentsHot' => '最热',
			'vod.commentsNew' => '最新',
			'vod.commentsCount' => ({required int count}) => '共 ${count} 条',
			'vod.commentsEmpty' => '还没有评论。',
			'vod.commentsFailed' => '评论没有加载出来',
			'vod.relatedFailed' => '相关视频没有加载出来',
			'vod.commentsReplies' => ({required Object count}) => '${count} 条回复',
			'vod.historyEmptyTitle' => '还没有观看记录',
			'vod.historyEmptyDescription' => '看过的视频会出现在这里，并保留上次的播放位置。',
			'vod.historyRemove' => '从历史中移除',
			'vod.historyRemoveConfirmDesc' => '删除后不可恢复，确定从观看记录中删除这条记录吗？',
			'vod.today' => '今天',
			'vod.yesterday' => '昨天',
			'vod.earlier' => '更早',
			'vod.clearHistory' => '清空历史',
			'vod.clearHistoryTitle' => '清空观看历史？',
			'vod.clearHistoryDesc' => '只删除本机的观看记录，不影响 Bilibili 上的进度。',
			'vod.favouritesEmptyTitle' => '还没有收藏的视频',
			'vod.favouritesEmptyDescription' => '在视频页点收藏，视频会出现在这里。',
			'vod.favouritesNoFoldersTitle' => '还没有收藏夹',
			'vod.favouritesNoFoldersDescription' => '这个账号还没有创建任何收藏夹，先去 B 站建一个再回来。',
			'vod.favouriteRemove' => '取消收藏',
			'vod.favouriteRemoveConfirmDesc' => '移除后不可恢复，确定不再收藏这个视频吗？',
			'vod.saveVideo' => '收藏',
			'vod.savedVideo' => '已收藏',
			'vod.saveAdded' => '已加入收藏',
			'vod.saveRemoved' => '已取消收藏',
			'vod.saveFailed' => '收藏更改未保存，请重试',
			'vod.deleteFailed' => '删除失败，请重试',
			'vod.previewUnavailable' => '这个分P还没有下载完成的文件',
			'vod.downloadFilterEmptyDesc' => '换一个筛选，或先去视频页添加下载。',
			'vod.downloadEmpty' => '还没有下载任务',
			'vod.downloadEmptyDesc' => '在视频页点「下载」，任务会出现在这里。',
			'vod.partsJump' => '跳转分P',
			'vod.jumpRangeInvalid' => ({required Object count}) => '请输入 1–${count} 之间的分P或集数',
			'vod.episodesPrevious' => '上一组',
			'vod.episodesNext' => '下一组',
			'vod.episodesJump' => '跳转集数',
			'vod.apiType' => '接口类型',
			'vod.apiTypeDesc' => 'Web 用网页取流；App 走官方客户端通道，需要 App 扫码登录才有高画质。',
			'vod.appLogin' => 'App 扫码登录',
			'vod.appLoginDesc' => '为 App 接口获取 access_key；未登录时 App 接口只给较低画质。',
			'vod.appLoginTitle' => 'App 扫码登录',
			'vod.appLoginHint' => '用哔哩哔哩手机客户端扫码',
			'vod.appLoginScanned' => '已扫码，请在手机上确认',
			'vod.favouritesRemoveDesc' => '移除后不可恢复，确定移出所选收藏吗？',
			'vod.searchHistoryRemove' => ({required Object word}) => '删除搜索词「${word}」',
			'vod.appLoginExpired' => '二维码已过期，请重试',
			'vod.appLoginFailed' => ({required Object message}) => '登录失败：${message}',
			'vod.appLoginDone' => 'App 接口已登录',
			'vod.appLoggedIn' => ({required Object uid}) => '已登录 App 接口（UID ${uid}）',
			'vod.appLogout' => '退出 App 登录',
			'vod.appLogoutConfirmDesc' => '退出后将清除本机保存的 App 接口登录凭证，可重新扫码登录。',
			'vod.playNow' => '立即播放',
			'vod.share' => '分享',
			'vod.specDolby' => '杜比音轨',
			'vod.specHiRes' => 'Hi-Res',
			'vod.linkCopied' => '链接已复制',
			'vod.episodeNo' => ({required String index}) => '第 ${index} 话',
			'vod.partsPlaylist' => '播放列表',
			'vod.uploads' => '投稿视频',
			'vod.uploaderEmptyTitle' => '还没有投稿视频',
			'vod.uploaderEmptyDescription' => 'TA 的视频会出现在这里。',
			'vod.continueWatching' => '继续观看',
			'vod.seasonEpisodeProgress' => ({required int index, required int total}) => '第 ${index} 集，共 ${total} 集',
			'vod.searchHistory' => '搜索历史',
			'vod.searchHistoryClear' => '清除搜索历史',
			'vod.episodesEmptyTitle' => '还没有剧集',
			'vod.episodesEmptyDesc' => '上线后会出现在这里。',
			'vod.playerActionFailed' => '播放操作没有完成，请重试',
			'vod.subtitleFailed' => '字幕加载失败',
			'vod.downloadSourceSeparated' => '该画质为音视频分离的流，暂不支持下载，换一档画质试试',
			'vod.localDownloadDirectory' => '下载目录',
			'vod.actionTriple' => '一键三连',
			'vod.tripleHint' => '长按一键三连',
			'vod.tripleConfirmTitle' => '一键三连？',
			'vod.tripleConfirmDesc' => '点赞、投 2 枚硬币，并收藏到默认收藏夹。',
			'vod.tripleDone' => '三连完成',
			'vod.triplePartDone' => '成功',
			'vod.triplePartFailed' => '未完成',
			'vod.coinTitle' => '投币',
			'vod.coinOne' => '投 1 枚',
			'vod.coinTwo' => '投 2 枚',
			'vod.coinAlsoLike' => '同时点赞',
			'vod.coinBalance' => ({required String count}) => '剩余硬币 ${count}',
			'vod.coinBalanceUnknown' => '硬币余额暂不可用',
			'vod.coinGiven' => ({required int count}) => '已投 ${count} 枚',
			'vod.coinConfirm' => '确认投币',
			'vod.coinDone' => '投币成功',
			'vod.coinFailed' => '投币没有完成',
			'vod.coinLimitReached' => '这个视频最多投 2 枚，你已经投满了。',
			'vod.coinNotEnough' => '硬币不足',
			'vod.coinOwnVideo' => '不能给自己的视频投币',
			'vod.coinInvalidCount' => '投币数量不合法',
			'vod.coinTooFast' => '操作太快了，稍后再试',
			'vod.coinDailyLimit' => '今天的投币次数已达上限',
			'vod.favPickerTitle' => '收藏到',
			'vod.favPickerEmpty' => '还没有收藏夹',
			'vod.favPickerEmptyDesc' => '先去 B 站创建一个收藏夹，再回来收藏。',
			'vod.favPickerFailed' => '收藏夹没有加载出来',
			'vod.favPickerFailedToast' => '收藏夹没有更新',
			'vod.favPickerConfirm' => '保存',
			'vod.favPickerDone' => '收藏夹已更新',
			'vod.favPickerDefault' => '默认',
			'vod.favPickerCount' => ({required int count}) => '${count} 个内容',
			'vod.favFolderLimit' => '收藏夹数量或容量已达上限',
			'vod.actionRiskControl' => 'B 站的风险控制拦下了这次操作，请稍后再试',
			'vod.actionNeedLogin' => 'B 站登录已失效，请重新登录',
			'vod.inWatchLater' => '已在稍后再看',
			'vod.toViewRemoveDone' => '已从稍后再看移除',
			'vod.signInToActTitle' => '登录 Bilibili',
			'vod.signInToAct' => '登录后才能点赞、投币和收藏到 B 站的收藏夹。',
			'vod.commentClosed' => '评论区已关闭',
			'vod.commentCaptcha' => 'B 站要求先完成验证才能评论，请到网页端验证后再试',
			'vod.commentSensitive' => '评论里有不能发表的内容，改一下再试',
			'vod.commentTooLong' => '评论最多 1000 字',
			'vod.commentBlacklisted' => 'UP 主已把你加入黑名单，无法评论',
			'vod.commentDuplicate' => '不能重复发表相同的评论',
			'vod.commentTooFrequent' => '发表得太快了，休息一下再试',
			'vod.commentPurchaseRequired' => '购买课程后才能评论',
			'vod.commentInputHint' => '说点什么吧',
			'vod.commentReplyTo' => ({required Object name}) => '回复 ${name}',
			'vod.commentSend' => '发送',
			'vod.commentPosted' => '评论已发表',
			'vod.commentPostFailed' => '评论没有发表',
			'vod.commentDeleted' => '评论已删除',
			'vod.commentDeleteConfirmTitle' => '删除这条评论？',
			'vod.commentDeleteConfirmDesc' => '删除后不可恢复。',
			'vod.commentDelete' => '删除评论',
			'vod.commentReply' => '回复',
			'vod.commentReplyCount' => ({required int count}) => '共 ${count} 条回复',
			'vod.commentCollapseReplies' => '收起回复',
			'vod.commentLikeFailed' => '点赞没有完成',
			'vod.commentRepliesFailed' => '回复没有加载出来',
			'vod.commentRepliesEmpty' => '还没有回复',
			'vod.commentUpLiked' => 'UP主觉得很赞',
			'vod.commentPinned' => '置顶',
			'vod.commentSignInToPost' => '登录后才能发表评论',
			'vod.commentMe' => '我',
			'vod.commentCancelled' => '已取消回复',
			'vod.commentCountLeft' => ({required int count}) => '${count}/1000',
			'vod.pictureNumber' => ({required int index, required int total}) => '第 ${index} 张，共 ${total} 张',
			'vod.pictureFailed' => '图片没有加载出来',
			'vod.copyPictureLink' => '复制图片链接',
			'vod.aiSummaryTitle' => '视频总结',
			'vod.aiSummaryOutlineCount' => ({required int count}) => '提纲 ${count} 条，展开查看',
			'vod.showAiSummary' => '显示视频总结',
			'vod.showAiSummaryDesc' => 'B 站为视频生成的总结和提纲，显示在评论上方；需要网页登录。',
			'vod.watchingNow' => ({required Object count}) => '${count} 人在看',
			'vod.partitionTitle' => '分区',
			'vod.partitionAny' => '全部',
			'vod.partitionSubzones' => ({required Object name}) => '${name} 的二级分区',
			'vod.partitionWhole' => ({required Object name}) => '整个${name}',
			'vod.userTypeAny' => '全部用户',
			'vod.userTypeUploader' => 'UP 主',
			'vod.userTypeMember' => '普通用户',
			'vod.userTypeVerified' => '认证用户',
			'vod.userOrderDefault' => '默认排序',
			'vod.userOrderFansDesc' => '粉丝数从高到低',
			'vod.userOrderFansAsc' => '粉丝数从低到高',
			'vod.userOrderLevelDesc' => '等级从高到低',
			'vod.userOrderLevelAsc' => '等级从低到高',
			'vod.hotSearchTitle' => 'B 站热搜',
			'vod.pgcFilterReset' => '重置',
			'vod.pgcFilterApply' => '应用',
			'vod.seriesTitle' => '系列',
			'vod.spaceOrderPubdate' => '最新发布',
			'vod.spaceOrderClick' => '最多播放',
			'vod.spaceOrderStow' => '最多收藏',
			'vod.spaceSearchHint' => '搜索 TA 的视频',
			'vod.spaceSearchEmpty' => ({required Object keyword}) => 'TA 还没有投稿「${keyword}」相关的视频',
			'vod.followingFigure' => '关注',
			'vod.likesFigure' => '获赞',
			'vod.p1' => '动画',
			'vod.p24' => 'MAD·AMV',
			'vod.p25' => 'MMD·3D',
			'vod.p47' => '同人·手书',
			'vod.p257' => '配音',
			'vod.p210' => '手办·模玩',
			'vod.p86' => '特摄',
			'vod.p253' => '动漫杂谈',
			'vod.p27' => '综合',
			'vod.p13' => '番剧',
			'vod.p51' => '资讯',
			'vod.p152' => '官方延伸',
			'vod.p32' => '完结动画',
			'vod.p33' => '连载动画',
			'vod.p167' => '国创',
			'vod.p153' => '国产动画',
			'vod.p168' => '国产原创相关',
			'vod.p169' => '布袋戏',
			'vod.p170' => '资讯',
			'vod.p195' => '动态漫·广播剧',
			'vod.p3' => '音乐',
			'vod.p28' => '原创音乐',
			'vod.p29' => '音乐现场',
			'vod.p31' => '翻唱',
			'vod.p59' => '演奏',
			'vod.p243' => '乐评盘点',
			'vod.p30' => 'VOCALOID·UTAU',
			'vod.p193' => 'MV',
			'vod.p266' => '音乐粉丝饭拍',
			'vod.p265' => 'AI音乐',
			'vod.p267' => '电台',
			'vod.p244' => '音乐教学',
			'vod.p130' => '音乐综合',
			'vod.p129' => '舞蹈',
			'vod.p20' => '宅舞',
			'vod.p198' => '街舞',
			'vod.p199' => '明星舞蹈',
			'vod.p200' => '国风舞蹈',
			_ => null,
		} ?? switch (path) {
			'vod.p255' => '颜值·网红舞',
			'vod.p154' => '舞蹈综合',
			'vod.p156' => '舞蹈教程',
			'vod.p4' => '游戏',
			'vod.p17' => '单机游戏',
			'vod.p171' => '电子竞技',
			'vod.p172' => '手机游戏',
			'vod.p65' => '网络游戏',
			'vod.p173' => '桌游棋牌',
			'vod.p121' => 'GMV',
			'vod.p136' => '音游',
			'vod.p19' => 'Mugen',
			'vod.p36' => '知识',
			'vod.p201' => '科学科普',
			'vod.p124' => '社科·法律·心理',
			'vod.p228' => '人文历史',
			'vod.p207' => '财经商业',
			'vod.p208' => '校园学习',
			'vod.p209' => '职业职场',
			'vod.p229' => '设计·创意',
			'vod.p122' => '野生技术协会',
			'vod.p188' => '科技',
			'vod.p95' => '数码',
			'vod.p230' => '软件应用',
			'vod.p231' => '计算机技术',
			'vod.p232' => '科工机械',
			'vod.p233' => '极客DIY',
			'vod.p234' => '运动',
			'vod.p235' => '篮球',
			'vod.p249' => '足球',
			'vod.p164' => '健身',
			'vod.p236' => '竞技体育',
			'vod.p237' => '运动文化',
			'vod.p238' => '运动综合',
			'vod.p223' => '汽车',
			'vod.p258' => '汽车知识科普',
			'vod.p227' => '购车攻略',
			'vod.p247' => '新能源车',
			'vod.p245' => '赛车',
			'vod.p246' => '改装玩车',
			'vod.p240' => '摩托车',
			'vod.p248' => '房车',
			'vod.p176' => '汽车生活',
			'vod.p160' => '生活',
			'vod.p138' => '搞笑',
			'vod.p254' => '亲子',
			'vod.p250' => '出行',
			'vod.p251' => '三农',
			'vod.p239' => '家居房产',
			'vod.p161' => '手工',
			'vod.p162' => '绘画',
			'vod.p21' => '日常',
			'vod.p211' => '美食',
			'vod.p76' => '美食制作',
			'vod.p212' => '美食侦探',
			'vod.p213' => '美食测评',
			'vod.p214' => '田园美食',
			'vod.p215' => '美食记录',
			'vod.p217' => '动物圈',
			'vod.p218' => '喵星人',
			'vod.p219' => '汪星人',
			'vod.p222' => '小宠异宠',
			'vod.p221' => '野生动物',
			'vod.p220' => '动物二创',
			'vod.p75' => '动物综合',
			'vod.p119' => '鬼畜',
			'vod.p22' => '鬼畜调教',
			'vod.p26' => '音MAD',
			'vod.p126' => '人力VOCALOID',
			'vod.p216' => '鬼畜剧场',
			'vod.p127' => '教程演示',
			'vod.p155' => '时尚',
			'vod.p157' => '美妆护肤',
			'vod.p252' => '仿妆cos',
			'vod.p158' => '穿搭',
			'vod.p159' => '时尚潮流',
			'vod.p202' => '资讯',
			'vod.p203' => '热点',
			'vod.p204' => '环球',
			'vod.p205' => '社会',
			'vod.p206' => '综合',
			'vod.p5' => '娱乐',
			'vod.p241' => '娱乐杂谈',
			'vod.p262' => 'CP安利',
			'vod.p263' => '颜值安利',
			'vod.p242' => '娱乐粉丝创作',
			'vod.p264' => '娱乐资讯',
			'vod.p137' => '明星综合',
			'vod.p71' => '综艺',
			'vod.p181' => '影视',
			'vod.p182' => '影视杂谈',
			'vod.p183' => '影视剪辑',
			'vod.p260' => '影视整活',
			'vod.p259' => 'AI影像',
			'vod.p184' => '预告·资讯',
			'vod.p85' => '小剧场',
			'vod.p256' => '短片',
			'vod.p261' => '影视综合',
			'vod.p177' => '纪录片',
			'vod.p37' => '人文·历史',
			'vod.p178' => '科学·探索·自然',
			'vod.p179' => '军事',
			'vod.p180' => '社会·美食·旅行',
			'vod.p23' => '电影',
			'vod.p147' => '华语电影',
			'vod.p145' => '欧美电影',
			'vod.p146' => '日本电影',
			'vod.p83' => '其他国家',
			'vod.p11' => '电视剧',
			'vod.p185' => '国产剧',
			'vod.p187' => '海外剧',
			'vod.regionWhole' => '推荐',
			'vod.preciousTitle' => '入站必刷',
			'vod.dynamicDetailTitle' => '动态详情',
			'vod.dynamicForward' => '转发',
			'vod.dynamicPictureCount' => ({required int count}) => '${count} 张图片',
			'vod.dynamicOpenTarget' => '查看详情',
			'vod.pgcFilterTitle' => '筛选',
			'vod.pgcFiltered' => '已筛选',
			'vod.pgcFilterClear' => '清除筛选',
			'vod.pgcIndexTitle' => '索引',
			'vod.timelineTitle' => '时间表',
			'vod.pgcVersionTitle' => '版本',
			'vod.pgcVersionAny' => '全部版本',
			'vod.pgcVersionFeature' => '正片',
			'vod.pgcVersionMovie' => '电影',
			'vod.pgcVersionOther' => '其他',
			'vod.pgcAreaTitle' => '地区',
			'vod.pgcAreaAny' => '全部地区',
			'vod.pgcAreaChinaMainland' => '中国大陆',
			'vod.pgcAreaJapan' => '日本',
			'vod.pgcAreaUsa' => '美国',
			'vod.pgcAreaUk' => '英国',
			'vod.pgcAreaHongKong' => '中国香港',
			'vod.pgcAreaTaiwan' => '中国台湾',
			'vod.pgcAreaKorea' => '韩国',
			'vod.pgcAreaFrance' => '法国',
			'vod.pgcAreaThailand' => '泰国',
			'vod.pgcAreaSpain' => '西班牙',
			'vod.pgcAreaRussia' => '俄罗斯',
			'vod.pgcAreaGermany' => '德国',
			'vod.pgcAreaOther' => '其他',
			'vod.pgcAreaIndia' => '印度',
			'vod.pgcAreaItaly' => '意大利',
			'vod.pgcAreaAustralia' => '澳大利亚',
			'vod.pgcLanguageTitle' => '配音',
			'vod.pgcLanguageAny' => '全部',
			'vod.pgcLanguageOriginal' => '原声',
			'vod.pgcLanguageChinese' => '中文配音',
			'vod.pgcFinishTitle' => '完结状态',
			'vod.pgcFinishAny' => '全部',
			'vod.pgcFinishDone' => '完结',
			'vod.pgcFinishAiring' => '连载',
			'vod.pgcPayTitle' => '付费',
			'vod.pgcPayAny' => '全部',
			'vod.pgcPayFree' => '免费',
			'vod.pgcPayPaid' => '付费',
			'vod.pgcPayVip' => '大会员',
			'vod.pgcOrderUpdate' => '更新时间',
			'vod.pgcOrderDanmaku' => '弹幕数量',
			'vod.pgcOrderPlay' => '播放数量',
			'vod.pgcOrderFollow' => '追剧人数',
			'vod.pgcOrderScore' => '最高评分',
			'vod.pgcOrderStart' => '开播时间',
			'vod.pgcOrderRelease' => '上映时间',
			'vod.pgcSortTitle' => '排序方向',
			'vod.pgcSortDesc' => '从高到低',
			'vod.pgcSortAsc' => '从低到高',
			'vod.pgcIndexEmpty' => '没有符合条件的剧集',
			'vod.timelineFailed' => '时间表没有加载出来',
			'vod.timelineEmpty' => '这个分类没有时间表',
			'vod.timelineEmptyDay' => '这一天没有更新',
			'vod.timelineAired' => '已更新',
			'vod.timelinePending' => '待更新',
			'vod.timelineDelayed' => '延期',
			'vod.timelineUntitled' => '未命名',
			'vod.timelineDayChip' => ({required int month, required int day}) => '${month}-${day}',
			'vod.weekday1' => '周一',
			'vod.weekday2' => '周二',
			'vod.weekday3' => '周三',
			'vod.weekday4' => '周四',
			'vod.weekday5' => '周五',
			'vod.weekday6' => '周六',
			'vod.weekday7' => '周日',
			'vod.seasonCast' => '演员',
			'vod.seasonStaff' => '制作信息',
			'vod.seasonExtras' => '预告 · 花絮',
			'vod.downloadAllPartsShort' => '下载全部',
			'vod.partsJumpShort' => '跳转',
			'vod.qualityMembersOnly' => '大会员专享',
			'vod.localBookmark' => '本机书签',
			'vod.localBookmarkAdd' => '加入本机书签',
			'vod.localBookmarkRemove' => '移出本机书签',
			'vod.biliFavFolder' => 'B站收藏夹',
			'vod.signInWeb' => '网页登录',
			'vod.signInAppQr' => 'App 扫码登录',
			'vod.signInChooseHint' => '选择一种登录方式，登录后即可使用点赞、投币、收藏与弹幕。',
			'vod.detailDoor' => '详情·评论',
			'vod.seriesSwitch' => '系列换季',
			'vod.localHistory' => '本机历史',
			'vod.platformHistory' => '平台历史',
			'vod.clearHistoryConfirmTitle' => '清空本机观看历史',
			'vod.clearHistoryConfirmDesc' => '将删除本机保存的全部播放进度与历史记录，且不可恢复。确定继续吗？',
			'vod.batchDownload' => '选集下载',
			'vod.selectedCount' => ({required int count}) => '已选 ${count} 项',
			'vod.downloadSelected' => '下载所选',
			'vod.filterWithCount' => ({required int count}) => '筛选 (${count})',
			'vod.resetFilters' => '重置筛选',
			'vod.upSpaceTitle' => 'UP 主空间',
			'vod.copyLink' => '复制链接',
			'vod.upHome' => 'UP 主页',
			'vod.followUpConfirmGeneric' => '确定取消关注该 UP 主吗？',
			'vod.followingScope' => ({required Object scope}) => '剧集范围：${scope}',
			'vod.spaceHome' => '主页',
			'vod.spaceUploads' => '投稿',
			'vod.spaceCollectionsSeries' => '合集和系列',
			'vod.spaceBangumi' => '追番追剧',
			'vod.spaceViewAll' => '查看全部',
			'vod.spaceRecentUploads' => '最近投稿',
			'vod.spaceBangumiCinema' => '影视',
			'vod.spaceDynamicsEmptyTitle' => 'TA 还没有发布动态',
			'vod.spaceDynamicsEmptyDescription' => 'TA 的动态会出现在这里。',
			'vod.spaceFavouritesEmptyTitle' => '还没有公开的收藏夹',
			'vod.spaceFavouritesEmptyDescription' => 'TA 公开的收藏夹会出现在这里。',
			'vod.spaceFavouritesFailed' => '收藏夹没有加载出来',
			'vod.spaceBangumiEmptyTitle' => '还没有追番追剧',
			'vod.spaceBangumiEmptyDescription' => 'TA 追的番剧和剧会出现在这里。',
			'vod.spaceBangumiFailed' => '追番追剧没有加载出来',
			'wallpaper.title' => '随机图源',
			'wallpaper.description' => '按分组从公开随机接口取图，预览后再应用。',
			'wallpaper.sourceCount' => ({required Object count}) => '${count} 个来源',
			'wallpaper.another' => '换一张',
			'wallpaper.fetching' => '正在取图…',
			'wallpaper.fetchFailed' => '这张图没有取到',
			'wallpaper.unsupported' => '图源返回了无法显示的图片格式',
			'wallpaper.previewTitle' => '随机图片预览',
			'wallpaper.applied' => '已应用为背景',
			'wallpaper.sourceLabel' => '来源',
			'wallpaper.retry' => '重试',
			'wallpaper.groupBing' => '必应壁纸',
			'wallpaper.sourceBingBiturl' => '必应随机Biturl',
			'wallpaper.sourceBingJasonZeng' => '必应随机Jason Zeng',
			'wallpaper.sourceBingUapi' => '必应随机UAPI',
			'wallpaper.sourceBingYingJoy' => '必应随机YingJoy',
			'wallpaper.sourceBingW3h5' => '必应W3H5',
			'wallpaper.sourceBingWumingDaily' => '无铭必应每日壁纸',
			'wallpaper.groupAlcy' => '栗次元',
			'wallpaper.sourceAlcyRandom' => '栗次元 · 随机',
			'wallpaper.sourceAlcyYcy' => '栗次元 · ycy',
			'wallpaper.sourceAlcyMoez' => '栗次元 · moez',
			'wallpaper.sourceAlcyYsz' => '栗次元 · ysz',
			'wallpaper.sourceAlcyYs' => '栗次元 · ys',
			'wallpaper.sourceAlcyMp' => '栗次元 · mp',
			'wallpaper.sourceAlcyMoemp' => '栗次元 · moemp',
			'wallpaper.sourceAlcyYsmp' => '栗次元 · ysmp',
			'wallpaper.sourceAlcyTx' => '栗次元 · tx',
			'wallpaper.sourceAlcyLai' => '栗次元 · lai',
			'wallpaper.sourceAlcyXhl' => '栗次元 · xhl',
			'wallpaper.sourceAlcyBd' => '栗次元 · bd',
			'wallpaper.groupWuming' => '无铭 API',
			'wallpaper.sourceWumingGirl' => '无铭随机美囡图片',
			'wallpaper.sourceWumingBlackStocking' => '无铭随机黑丝图片',
			'wallpaper.sourceWumingDouyinGirl' => '抖音美女·无铭API',
			'wallpaper.sourceWumingWhiteStocking' => '无铭随机白丝图片',
			'wallpaper.sourceWumingDouyinGirlAlt' => '无铭随机抖音美女图片',
			'wallpaper.sourceWumingBcyCos' => '无铭半次元cosplay',
			'wallpaper.sourceWumingAnimeWallpaper' => '无铭动漫壁纸',
			'wallpaper.sourceWumingAestheticGirl' => '无铭随机唯美女生图片',
			'wallpaper.groupUapi' => 'UAPI 随机图',
			'wallpaper.sourceUapiAll' => 'UAPI全部随机',
			'wallpaper.sourceUapiAcg' => 'UAPI二次元动漫',
			'wallpaper.sourceUapiAcgPc' => 'UAPI二次元·电脑',
			'wallpaper.sourceUapiAcgMobile' => 'UAPI二次元·手机',
			'wallpaper.sourceUapiLandscape' => 'UAPI风景图',
			'wallpaper.sourceUapiAnime' => 'UAPI混合动漫',
			'wallpaper.sourceUapiPcWallpaper' => 'UAPI电脑壁纸',
			'wallpaper.sourceUapiMobileWallpaper' => 'UAPI手机壁纸',
			'wallpaper.sourceUapiGeneralAnime' => 'UAPI动漫图',
			'wallpaper.sourceUapiFurry' => 'UAPI福瑞',
			'wallpaper.sourceUapiFurryZ4k' => 'UAPI福瑞·z4k',
			'wallpaper.sourceUapiFurrySzs8k' => 'UAPI福瑞·szs8k',
			'wallpaper.sourceUapiFurryS4k' => 'UAPI福瑞·s4k',
			'wallpaper.sourceUapiFurry4k' => 'UAPI福瑞·4k',
			'wallpaper.group360' => '360壁纸',
			'wallpaper.source360Beauty' => '360壁纸美女',
			'wallpaper.source360Landscape' => '360壁纸风景',
			'wallpaper.source360Game' => '360壁纸游戏',
			'wallpaper.source360Movie' => '360壁纸影视',
			'wallpaper.source360Fashion' => '360壁纸时尚',
			'wallpaper.source360Star' => '360壁纸明星',
			'wallpaper.source360Car' => '360壁纸汽车',
			'wallpaper.source360Pet' => '360壁纸萌宠',
			'wallpaper.source360Fresh' => '360壁纸清新',
			'wallpaper.source360Sport' => '360壁纸体育',
			'wallpaper.source360Child' => '360壁纸萌娃',
			'wallpaper.source360Military' => '360壁纸军事',
			'wallpaper.source360Anime' => '360壁纸动漫',
			'wallpaper.source360Calendar' => '360壁纸日历',
			'wallpaper.source360Love' => '360壁纸爱情',
			'wallpaper.source360Motto' => '360壁纸格言',
			'wallpaper.groupMisc' => '其他图源',
			'wallpaper.sourceXxapi' => '小晓API',
			'wallpaper.sourceMtyqx' => 'mtyqx',
			'wallpaper.sourcePicsum' => 'picsum',
			'wallpaper.sourceDmoe' => 'dmoe',
			'wallpaper.sourceLoliapi' => 'loliApi',
			'wallpaper.sourceCatvod' => 'catvod',
			'wallpaper.groupSexy' => '性感美女',
			'wallpaper.sourceSexyBlackStockingXxapi' => '随机黑丝·小小API',
			'wallpaper.sourceSexyWhiteStockingXxapi' => '随机白丝·小小API',
			'wallpaper.sourceSexyJkXxapi' => '随机JK·小小API',
			'wallpaper.sourceSexyGirlSuyan' => '随机小姐姐·素颜API',
			'wallpaper.sourceSexyBeautySuyan' => '随机美女·素颜API',
			'wallpaper.sourceSexyMeiziSuyan' => '随机妹子·素颜API',
			'wallpaper.sourceSexyBlackStockingSuyan' => '随机黑丝·素颜API',
			'wallpaper.sourceSexyMeiziXiaodu' => '随机妹子·小渡API',
			'wallpaper.sourceSexyStockingNonebot' => '随机丝袜·Nonebot',
			'wallpaper.sourceSexyPcLtywl' => 'PC美女壁纸·Ltywl',
			'wallpaper.sourceSexyPeLtywl' => 'PE美女壁纸·Ltywl',
			'wallpaper.sourceSexyBeautyApizero' => '美女壁纸·极数本源',
			'wallpaper.sourceSexyPcNsuuu' => '电脑端小姐姐·Nsuuu',
			'wallpaper.sourceSexyWhiteStockingNsuuu' => '随机白丝·Nsuuu',
			'wallpaper.sourceSexyBeautyBtstu' => '随机美女·搏天API',
			'wallpaper.sourceSexyAnimeBtstu' => '随机二次元·搏天API',
			'wallpaper.sourceSexyGirlKuaishou' => '随机小姐姐·快手',
			'wallpaper.sourceSexyCosNonebot' => '随机Cos·Nonebot',
			'wallpaper.sourceSexyBeautyCzl' => '随机美女·CZL',
			'wallpaper.sourceSexyBeautyMioical' => '随机美女·Mioical',
			_ => null,
		};
	}
}
