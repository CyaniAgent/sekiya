// ignore: unused_import
import 'package:intl/intl.dart' as intl;

import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for Chinese (`zh`).
class AppLocalizationsZh extends AppLocalizations {
  AppLocalizationsZh([String locale = 'zh']) : super(locale);

  @override
  String get errorLog => '错误日志';

  @override
  String get errorLogHint => '仅在本机保留最近 100 条错误，不自动上传。日志不包含账号、请求内容或完整链接。';

  @override
  String get recordErrors => '记录错误';

  @override
  String get emptyErrors => '暂无错误记录';

  @override
  String get clearErrorsQuestion => '清空本机错误日志？';

  @override
  String get playerControlsPreview => '播放控件预览';

  @override
  String get mpvParameters => 'MPV 参数';

  @override
  String get mpvParametersHelp => '下次打开媒体时生效。较大的缓冲区会占用更多内存。';

  @override
  String get mpvVodBuffer => 'MPV 点播缓冲区';

  @override
  String get mpvLiveBuffer => 'MPV 直播缓冲区';

  @override
  String get mpvNetworkTimeout => 'MPV 网络超时';

  @override
  String get hideSensitivePosts => '遮盖敏感动态并在打开时确认';

  @override
  String get liveSessionExpired => '本机登录已失效，请重新登录 otoo.live';

  @override
  String get liveUidMismatch => '直播账号与主站 UID 不一致，请单独登录';

  @override
  String get sessionNotSaved => '已登录，但系统无法更新安全存储';

  @override
  String get invalidLogin => '登录失败，请检查账号和密码';

  @override
  String get serviceUnavailable => '服务暂不可用，请稍后重试';

  @override
  String get missingAccountDetails => '账号信息不完整，请稍后重试';

  @override
  String get liveExpired => '直播登录已过期，请重新登录 otoo.live';

  @override
  String get secureStorageUnavailable => '无法访问系统安全存储';

  @override
  String get draft => '草稿';

  @override
  String get sourceNotDownloadable => '该线路未返回可缓存的视频文件';

  @override
  String get lengthUnavailable => '无法校验视频长度，请切换线路';

  @override
  String get invalidSegment => '视频分段信息错误，请重试或切换线路';

  @override
  String get noDownloadSource => '此视频暂无可缓存的直连线路';

  @override
  String get emptyVideo => '没有收到视频数据，请重试';

  @override
  String get expiredVideoLink => '视频地址已失效，请重试';

  @override
  String get offsetMismatch => '视频分段偏移错误，请切换线路';

  @override
  String get videoChanged => '视频已变更，请重新缓存';

  @override
  String get downloadIncomplete => '视频未完整下载，请重试';

  @override
  String get invalidHeader => '文件头无效';

  @override
  String get fileSizeMismatch => '视频大小与服务器不一致';

  @override
  String get officialChannel => '官方频道';

  @override
  String get media => '素材';

  @override
  String get defaultSource => '默认线路';

  @override
  String get overseasSource => '海外线路';

  @override
  String get audioOnly => '仅音频';

  @override
  String get listenToVideo => '听视频';

  @override
  String get listenUsingVideo => '仍使用原视频流';

  @override
  String get backupSource => '备用线路';

  @override
  String get noImageUrl => '图床未返回有效的 HTTPS 图片地址';

  @override
  String get none => '无';

  @override
  String get following => '关注';

  @override
  String get followers => '粉丝';

  @override
  String get likesReceived => '获赞';

  @override
  String get play => '播放';

  @override
  String get liveRoom => '直播间';

  @override
  String get liveChat => '直播聊天';

  @override
  String get liveChatHint => '发到直播间…';

  @override
  String get liveChatUnavailable => '暂时无法刷新直播聊天';

  @override
  String get liveChatDisabled => '这个房间未开放聊天';

  @override
  String get liveChatSignIn => '登录 otoo.live 参与聊天';

  @override
  String get liveChatCooldown => '请稍候再发送';

  @override
  String get systemPip => '系统画中画';

  @override
  String get exitPip => '退出画中画';

  @override
  String get resizePip => '调整画中画大小';

  @override
  String get desktopAudioHelp => '最小化后继续播放，可用系统媒体控件暂停或停止';

  @override
  String get desktopPipFailed => '无法调整播放窗口，请重试';

  @override
  String get systemPipFailed => '无法进入画中画，请检查系统的画中画权限';

  @override
  String get autoPip => '返回桌面时自动画中画';

  @override
  String get autoPipHelp => '播放页正在播放视频或直播时，按主页键或上滑回桌面可继续观看';

  @override
  String get backgroundAudio => '后台音频';

  @override
  String get backgroundAudioHelp => '开启后，普通视频和直播也能在切换应用或锁屏后继续播放。听视频自动支持后台播放，可用系统媒体控件暂停或停止。';

  @override
  String get backgroundAudioFailed => '无法启动后台音频，离开应用时将暂停';

  @override
  String get notifications => '系统消息';

  @override
  String get siteChat => '全站聊天';

  @override
  String get moderationLog => '审核日志';

  @override
  String get staffInvites => '参演邀请';

  @override
  String get noModerationLogs => '暂无审核记录';

  @override
  String get noStaffInvites => '暂无参演邀请';

  @override
  String get auditReported => '举报';

  @override
  String get auditAppealed => '申诉';

  @override
  String get auditAvatar => '头像';

  @override
  String get loginExpired => '需要重新登录，请到「我的」检查账号';

  @override
  String get forbidden => '当前账号没有访问权限';

  @override
  String get contentUnavailable => '内容已移除或暂不可用';

  @override
  String get tooManyRequests => '请求太频繁，请稍后再试';

  @override
  String get requestTimedOut => '连接超时，请检查网络后重试';

  @override
  String get noConnection => '无法连接服务器，请检查网络';

  @override
  String get invalidResponse => '暂时无法解析这条内容';

  @override
  String get loadFailed => '加载失败，请稍后重试';

  @override
  String get skippedDownload => '跳过损坏的下载记录';

  @override
  String get offlineFolderUnavailable => '无法访问离线目录';

  @override
  String get skippedPartial => '跳过无效续传记录';

  @override
  String get segmentUnavailable => '无法访问缓存片段';

  @override
  String get resumeUnavailable => '无法恢复未完成的缓存';

  @override
  String get indexNotSaved => '离线索引保存失败';

  @override
  String get temporaryFilesFailed => '无法清理临时文件，请检查存储权限';

  @override
  String get resumeCleanupFailed => '清理已完成的续传记录失败';

  @override
  String get offlineSaveFailed => '离线记录保存失败，请检查设备存储后重试';

  @override
  String get offlineWriteFailed => '无法写入缓存，请检查剩余空间和存储权限';

  @override
  String get downloadTimedOut => '缓存超时，请检查网络后重试';

  @override
  String get downloadInterrupted => '缓存中断，请检查网络后重试';

  @override
  String get invalidDownload => '无效的视频或账号信息';

  @override
  String get selectVideoFirst => '请选择投稿视频';

  @override
  String get chooseValidDuration => '视频时长应在 1 秒到 8 小时之间，请重新选择视频';

  @override
  String get selectCoverFirst => '请选择视频封面';

  @override
  String get chooseCopyright => '请选择版权类型';

  @override
  String get damagedFile => '文件为空或已损坏';

  @override
  String get invalidImage => '请选择有效的 JPG、PNG、GIF 或 WebP 图片';

  @override
  String get invalidVideo => '请选择 MP4、MOV 或 M4V 视频';

  @override
  String get durationLimit => '视频时长应在 1 秒到 8 小时之间';

  @override
  String get unknownDuration => '无法读取视频时长，请检查文件是否完整';

  @override
  String get invalidUploadUrl => '上传地址无效，请重试';

  @override
  String get uploadCancelled => '已取消上传';

  @override
  String get accountChanged => '账号已切换';

  @override
  String get fileChanged => '文件已变更，请重新选择';

  @override
  String get missingChunkReceipt => '未收到分片回执，请重试';

  @override
  String get uploadInterrupted => '上传中断，请检查网络后重试';

  @override
  String get live => '直播';

  @override
  String get recommended => '推荐';

  @override
  String get popular => '热门';

  @override
  String get latest => '最新';

  @override
  String get sections => '分区';

  @override
  String get allPosts => '全站';

  @override
  String get illustrations => '静画';

  @override
  String get channels => '频道';

  @override
  String get mediaLibrary => '素材库';

  @override
  String get chatRoom => '聊天室';

  @override
  String get videos => '视频';

  @override
  String get posts => '动态';

  @override
  String get users => '用户';

  @override
  String get channelItems => '频道内容';

  @override
  String get uploads => '投稿';

  @override
  String get relatedVideos => '相关推荐';

  @override
  String get comments => '评论';

  @override
  String get favorites => '我的收藏';

  @override
  String get cloudHistory => '云端历史';

  @override
  String get inbox => '私信';

  @override
  String get replies => '评论我的';

  @override
  String get mentions => '@我的';

  @override
  String get manageVideos => '视频管理';

  @override
  String get managePosts => '动态管理';

  @override
  String get manageArt => '静画管理';

  @override
  String get manageMedia => '素材管理';

  @override
  String get myChannels => '我的频道';

  @override
  String get imagePlaceholder => '[图片]';

  @override
  String get unlike => '取消点赞';

  @override
  String get like => '点赞';

  @override
  String get removeFavorite => '取消收藏';

  @override
  String get favorite => '收藏';

  @override
  String get share => '分享';

  @override
  String get back => '返回';

  @override
  String get backHome => '返回主页';

  @override
  String get sendBullet => '发弹幕';

  @override
  String get hideBullets => '关闭弹幕';

  @override
  String get enableBullets => '开启弹幕';

  @override
  String get bulletSettings => '弹幕设置';

  @override
  String get playbackOptions => '播放选项';

  @override
  String get playAgain => '重新播放';

  @override
  String get resume => '继续播放';

  @override
  String get pause => '暂停';

  @override
  String get replay => '重播';

  @override
  String get liveNow => '直播中';

  @override
  String get unmute => '取消静音';

  @override
  String get mute => '静音';

  @override
  String get aspectRatio => '画面比例';

  @override
  String get playbackSpeed => '播放速度';

  @override
  String get playbackSource => '播放线路';

  @override
  String get exitFullscreen => '退出全屏';

  @override
  String get fullscreen => '全屏';

  @override
  String get directionPad => '方向键';

  @override
  String get select => '选择';

  @override
  String get ok => '确定';

  @override
  String get activate => '操作';

  @override
  String get backToVideo => '回到画面';

  @override
  String get selectControls => '选择控件';

  @override
  String get unplayable => '媒体无法播放';

  @override
  String get mediaFailed => '媒体加载失败';

  @override
  String get notLive => '暂未开播';

  @override
  String get removeSaved => '移出稍后再看';

  @override
  String get saveForLater => '加入稍后再看';

  @override
  String get otherStreams => '其他直播';

  @override
  String get started => '开播';

  @override
  String get lastStream => '上次开播';

  @override
  String get closeMini => '关闭小窗';

  @override
  String get restorePlayer => '恢复播放页';

  @override
  String get closePanel => '关闭面板';

  @override
  String get showBullets => '显示弹幕';

  @override
  String get bulletArea => '显示区域';

  @override
  String get opacity => '不透明度';

  @override
  String get bulletSize => '弹幕字号';

  @override
  String get moreSettings => '更多设置';

  @override
  String get playerVolume => '播放器音量';

  @override
  String get fitInside => '适应';

  @override
  String get cropFill => '裁剪铺满';

  @override
  String get stretch => '拉伸';

  @override
  String get reload => '重新加载';

  @override
  String get downloads => '离线缓存';

  @override
  String get streamOffline => '主播暂未开播';

  @override
  String get noSource => '没有可用的播放地址';

  @override
  String get bulletsUnavailable => '弹幕暂时不可用';

  @override
  String get playerTimeout => '播放器初始化超时';

  @override
  String get playerFailed => '播放初始化失败';

  @override
  String get localFailed => '离线文件无法播放，可尝试在线播放';

  @override
  String get playbackFailed => '播放失败，请重试或切换线路';

  @override
  String get liveInterrupted => '直播连接中断';

  @override
  String get videoInterrupted => '视频播放中断';

  @override
  String get stalled => '视频长时间未响应，请重试或切换线路';

  @override
  String get videoRetry => '视频播放中断，请重试';

  @override
  String get progressLocal => '已保存本机进度，云端同步失败';

  @override
  String get toggleFailed => '无法切换播放状态';

  @override
  String get rateUnsupported => '此设备不支持该倍速';

  @override
  String get volumeFailed => '无法调节音量';

  @override
  String get seekFailed => '无法跳转到该位置';

  @override
  String get captureUnavailable => '当前画面无法截图';

  @override
  String get captureSaved => '截图已保存';

  @override
  String get captureFailed => '截图未保存，请重试';

  @override
  String get fastForward => '快进';

  @override
  String get rewind => '快退';

  @override
  String get unlock => '解锁';

  @override
  String get lock => '锁定';

  @override
  String get screenshot => '截图';

  @override
  String get fragmentUnavailable => '暂时无法读取片段';

  @override
  String get useVolumeKeys => '请使用设备音量键';

  @override
  String get mediaVolume => '媒体音量';

  @override
  String get volume => '音量';

  @override
  String get description => '简介';

  @override
  String get related => '相关';

  @override
  String get bulletHint => '发弹幕…';

  @override
  String get liked => '已点赞';

  @override
  String get favorited => '已收藏';

  @override
  String get added => '已加入';

  @override
  String get watchLater => '稍后再看';

  @override
  String get about => '关于 Sekiya';

  @override
  String get aboutSummary => 'OTTOhub 与 otoo.live 第三方客户端';

  @override
  String get appVersion => '应用版本';

  @override
  String get checkUpdates => '检查更新';

  @override
  String get autoCheckUpdates => '自动检查更新';

  @override
  String get autoCheckUpdatesHelp => '启动时向 GitHub 检查正式版，每天最多一次。无痕时暂停，下载前会询问。';

  @override
  String get checkingUpdates => '正在检查更新…';

  @override
  String get noUpdates => '已是最新正式版';

  @override
  String get updateAvailable => '发现新版本';

  @override
  String get downloadUpdate => '下载更新';

  @override
  String get updateLater => '稍后再说';

  @override
  String get updateCheckFailed => '无法检查更新，请检查网络或前往发布页确认。';

  @override
  String get updateDownloadFailed => '下载未完成，请检查网络和剩余空间后重试。';

  @override
  String get updateVerifying => '正在校验安装包…';

  @override
  String get updateInvalid => '校验未通过，已阻止安装。请重新下载或检查发布页。';

  @override
  String get updateReady => '校验通过。安装前请保存未完成的内容，系统会再次询问。';

  @override
  String get updateInstall => '安装更新';

  @override
  String get updatePermission => '请允许 Sekiya 安装未知应用，返回后再点「安装更新」。';

  @override
  String get updateOpenSettings => '前往授权';

  @override
  String get updateInstallFailed => '无法打开系统安装程序或授权设置。可复制发布页链接手动更新。';

  @override
  String get copyReleasePage => '复制发布页链接';

  @override
  String get updateCheckingPrivacy => '检查更新会连接 GitHub，不发送账号信息。自动检查可在「关于 Sekiya」关闭。安装包仅在确认后下载到应用缓存。';

  @override
  String get tvEdition => '电视版';

  @override
  String get standardEdition => '标准版';

  @override
  String get versionCopied => '已复制版本号';

  @override
  String get licenses => '开源许可';

  @override
  String get contentSensitive => '这条内容含有敏感画面';

  @override
  String get viewAnyway => '继续查看';

  @override
  String get linkCopied => '链接已复制';

  @override
  String get sensitiveHidden => '敏感内容已隐藏';

  @override
  String get playLinkedVideo => '播放关联视频';

  @override
  String get postLoadRetry => '完整动态加载失败，重试';

  @override
  String get copyBody => '复制正文';

  @override
  String get bodyCopied => '正文已复制';

  @override
  String get postDetails => '动态详情';

  @override
  String get mediaDetails => '素材详情';

  @override
  String get copyMediaLink => '复制素材链接';

  @override
  String get mediaCopied => '素材链接已复制';

  @override
  String get enterRoom => '进入直播间';

  @override
  String get open => '打开';

  @override
  String get addToWatchLater => '添加到稍后再看';

  @override
  String get copyTitle => '复制标题';

  @override
  String get titleCopied => '标题已复制';

  @override
  String get blockVideo => '屏蔽此视频';

  @override
  String get blockCreator => '屏蔽这位 UP 主的视频';

  @override
  String get blockKeyword => '屏蔽标题关键词';

  @override
  String get moreActions => '更多操作';

  @override
  String get customColor => '自定义主题色';

  @override
  String get fallbackColor => '备用色 ';

  @override
  String get colorValue => '色值';

  @override
  String get invalidHex => '输入 6 位十六进制色值';

  @override
  String get hue => '色相';

  @override
  String get saturation => '饱和度';

  @override
  String get brightness => '亮度';

  @override
  String get colorPreview => '主题配色预览';

  @override
  String get cancel => '取消';

  @override
  String get apply => '应用';

  @override
  String get allComments => '全部评论';

  @override
  String get allReplies => '全部回复';

  @override
  String get commentDetails => '评论详情';

  @override
  String get oldestFirst => '最早优先';

  @override
  String get newestFirst => '最新优先';

  @override
  String get writeComment => '发表评论';

  @override
  String get pinned => '置顶';

  @override
  String get author => '作者';

  @override
  String get me => '我';

  @override
  String get expandReplies => '展开回复  ›';

  @override
  String get reply => '回复';

  @override
  String get copyComment => '复制评论';

  @override
  String get commentCopied => '评论已复制';

  @override
  String get commentSent => '评论已发送';

  @override
  String get replySent => '回复已发送';

  @override
  String get white => '白色';

  @override
  String get coral => '珊瑚红';

  @override
  String get gold => '金黄';

  @override
  String get mint => '薄荷绿';

  @override
  String get skyBlue => '天蓝';

  @override
  String get lilac => '淡紫';

  @override
  String get pink => '粉色';

  @override
  String get accountSwitched => '账号已切换，请重新打开发送面板';

  @override
  String get videoSwitched => '视频已切换，请重新打开发送面板';

  @override
  String get scrolling => '滚动';

  @override
  String get top => '顶部';

  @override
  String get bottom => '底部';

  @override
  String get close => '关闭';

  @override
  String get bulletPrompt => '这一刻，想说点什么？';

  @override
  String get commentPrompt => '写下你的评论…';

  @override
  String get replyPrompt => '写下你的回复…';

  @override
  String get retry => '重试';

  @override
  String get send => '发送';

  @override
  String get memberProfile => '个人主页';

  @override
  String get conversationUnavailable => '当前会话不可用';

  @override
  String get recallQuestion => '撤回这条消息？';

  @override
  String get confirmRecall => '确认撤回';

  @override
  String get recallNotice => '撤回后，双方都将无法在会话中看到这条消息。';

  @override
  String get messageRecalled => '消息已撤回';

  @override
  String get firstMessage => '发一条消息，开始聊天吧';

  @override
  String get earlierMessages => '更早的消息';

  @override
  String get latestMessage => '回到最新消息';

  @override
  String newChatMessages(int count) {
    return '$count 条新消息';
  }

  @override
  String get cancelQuote => '取消引用';

  @override
  String get messageHint => '发消息…';

  @override
  String get sendMessage => '发送私信';

  @override
  String get cover => '封面';

  @override
  String get fileReadFailed => '无法读取文件，请重新选择';

  @override
  String get uploadCover => '上传封面';

  @override
  String get uploadVideo => '上传视频';

  @override
  String get titleRequired => '请填写标题';

  @override
  String get tagLimit => '最多可以添加 10 个标签';

  @override
  String get tagRequired => '请至少添加一个标签';

  @override
  String get postRequired => '请填写动态正文';

  @override
  String get videoIdRequired => '请输入有效的视频 OV 号';

  @override
  String get saveToCloudQuestion => '保存到云端？';

  @override
  String get confirmSubmit => '确认提交';

  @override
  String get confirmSave => '确认保存';

  @override
  String get channelOnly => '仅频道可见';

  @override
  String get reviewAfterSave => '保存到云端后提交审核';

  @override
  String get publishAfterSubmit => '提交后将进入发布流程';

  @override
  String get uploadDraftDescription => '将上传所选文件并保存视频草稿。';

  @override
  String get submitting => '提交中';

  @override
  String get saving => '保存中';

  @override
  String get saveDraft => '保存草稿';

  @override
  String get savedToCloud => '已保存到云端';

  @override
  String get cancelledWithDraft => '上传已取消，内容已保留';

  @override
  String get submit => '提交';

  @override
  String get save => '保存';

  @override
  String get submitVideo => '视频投稿';

  @override
  String get postDraft => '动态草稿';

  @override
  String get writePost => '写动态';

  @override
  String get edit => '编辑';

  @override
  String get preview => '预览';

  @override
  String get cancelUpload => '取消上传';

  @override
  String get noCloudDraft => '暂无云端草稿，可以从这里开始写。';

  @override
  String get channelOnlySuffix => ' · 仅频道可见';

  @override
  String get sensitive => '包含敏感内容';

  @override
  String get noPreview => '还没有预览内容';

  @override
  String get previewInstructions => '切回编辑，填写标题或正文后就能在这里查看。';

  @override
  String get title => '标题';

  @override
  String get postBody => '动态正文';

  @override
  String get tags => '标签';

  @override
  String get tagsHint => '逗号分隔，最多 10 个';

  @override
  String get linkedVideo => '关联视频（可选）';

  @override
  String get enterOv => '输入 OV 号';

  @override
  String get submitForReview => '提交审核';

  @override
  String get submitPost => '提交动态';

  @override
  String get downloadResumed => '已继续缓存';

  @override
  String get downloadQueued => '已加入离线缓存';

  @override
  String get downloading => '缓存中';

  @override
  String get savingDownload => '正在保存';

  @override
  String get pauseDownload => '暂停缓存';

  @override
  String get downloaded => '已缓存';

  @override
  String get continueAction => '继续';

  @override
  String get resumeDownload => '继续缓存';

  @override
  String get download => '缓存';

  @override
  String get retryDownload => '重试缓存';

  @override
  String get paused => '已暂停';

  @override
  String get cancelDownload => '取消缓存';

  @override
  String get removeTask => '移除缓存任务';

  @override
  String get createPost => '发动态';

  @override
  String get search => '搜索';

  @override
  String get noSections => '暂无分区';

  @override
  String get signIn => '登录';

  @override
  String get filteredOut => '当前内容已被屏蔽';

  @override
  String get continueLoading => '继续加载';

  @override
  String get manageFilters => '管理屏蔽规则';

  @override
  String get noFavorites => '还没有收藏视频';

  @override
  String get noLiveRooms => '暂无直播间';

  @override
  String get noChannelItems => '这个频道还没有内容';

  @override
  String get noArt => '暂无静画';

  @override
  String get noChannels => '暂无频道';

  @override
  String get noMedia => '暂无素材';

  @override
  String get noFollowingUpdates => '关注的作者还没有发布新内容';

  @override
  String get noComments => '还没有评论，来聊聊吧';

  @override
  String get noMessages => '还没有私信';

  @override
  String get noNotices => '暂无系统消息';

  @override
  String get noReplies => '还没有收到回复';

  @override
  String get noMentions => '还没有人提到你';

  @override
  String get noContent => '这里还没有内容';

  @override
  String get favoritesHelp => '在播放页点「收藏」，就能在这里找到视频。';

  @override
  String get followingHelp => '也可以去全站动态看看。';

  @override
  String get messagesHelp => '私信和系统消息会显示在此处。';

  @override
  String get browseAll => '浏览全站';

  @override
  String get refresh => '刷新';

  @override
  String get all => '全部';

  @override
  String get unread => '未读';

  @override
  String get refreshInbox => '刷新私信';

  @override
  String get pinnedConversation => '已置顶对话';

  @override
  String get pinConversation => '置顶对话';

  @override
  String get unpinConversation => '取消置顶';

  @override
  String get reportType => '选择举报类型';

  @override
  String get memberActions => '更多选项';

  @override
  String get showAll => '查看全部';

  @override
  String get loadMore => '加载更多';

  @override
  String get advancedSettings => '高级选项';

  @override
  String get advancedSettingsHelp => '实验性播放选项和设置重置';

  @override
  String get popularWeek => '本周';

  @override
  String get popularMonth => '本月';

  @override
  String get popularQuarter => '本季';

  @override
  String get aggregateSearch => '聚合搜索';

  @override
  String get videoCollections => '视频合集';

  @override
  String get postCollections => '动态合集';

  @override
  String get savedImages => '图片收纳';

  @override
  String get stickers => '表情包';

  @override
  String get noSavedImages => '在图片查看器的更多菜单里收藏图片';

  @override
  String get noStickers => '在图片查看器里添加表情，发送时可复用链接';

  @override
  String get imageActions => '图片选项';

  @override
  String get saveImage => '收藏图片';

  @override
  String get removeImage => '取消收藏图片';

  @override
  String get saveSticker => '添加为表情';

  @override
  String get removeSticker => '移除表情';

  @override
  String get imageNotReusable => '这个图片链接包含临时访问参数，不能收藏或复用';

  @override
  String get imageSaved => '图片已导出';

  @override
  String get imageExportFailed => '导出图片失败，请重试';

  @override
  String get quotedMessage => '定位引用消息';

  @override
  String get quotedMessageUnavailable => '找不到原消息，可能已撤回或尚未加载';

  @override
  String get closeImage => '关闭图片';

  @override
  String get previousImage => '上一张';

  @override
  String get nextImage => '下一张';

  @override
  String get zoomOut => '缩小';

  @override
  String get fitWindow => '适应窗口';

  @override
  String get zoomIn => '放大';

  @override
  String get retryOriginal => '原图加载失败，重试';

  @override
  String get noImages => '暂无图片';

  @override
  String get artDetails => '静画详情';

  @override
  String get fullscreenGallery => '全屏看图';

  @override
  String get imageCache => '图片缓存';

  @override
  String get diskImageCache => '磁盘缓存';

  @override
  String get diskImageCacheHelp => '将网络图片保存在设备上，重复查看时可直接读取。';

  @override
  String get imageMemoryLimit => '内存缓存上限';

  @override
  String get reloadOriginal => '原图加载失败，重新加载';

  @override
  String get viewImage => '查看图片';

  @override
  String get collapseText => '收起正文';

  @override
  String get expandText => '展开全文';

  @override
  String get pickImage => '从设备选择图片';

  @override
  String get imageHost => '上传至 OTTOhub 图床 · JPG、PNG、GIF、WebP';

  @override
  String get insertImageLink => '插入图片链接';

  @override
  String get insertHttpsImage => '插入 HTTPS 图片链接';

  @override
  String get invalidImageLink => '请填写有效的 HTTPS 图片链接';

  @override
  String get image => '图片';

  @override
  String get imageTooLong => '插入图片后会超出字数限制，请缩短正文';

  @override
  String get cancelImage => '取消插入图片';

  @override
  String get insertImage => '插入图片';

  @override
  String get history => '观看历史';

  @override
  String get historyHelp => '播放过的视频会出现在这里。';

  @override
  String get watchLaterHelp => '点视频卡片的更多操作，选择「添加到稍后再看」。';

  @override
  String get downloadHelp => '在视频播放页点「缓存」，下载完成后可以离线观看。';

  @override
  String get clearHistoryQuestion => '清空本机观看历史和进度？';

  @override
  String get clear => '清空';

  @override
  String get keepCloud => '云端记录会继续显示。';

  @override
  String get removedFromSaved => '已从稍后再看移除';

  @override
  String get undo => '撤销';

  @override
  String get deleteDownloadQuestion => '删除这份离线缓存？';

  @override
  String get delete => '删除';

  @override
  String get deleteDownloadFailed => '无法删除此缓存';

  @override
  String get tasksFirst => '任务优先';

  @override
  String get recentlyWatched => '最近观看';

  @override
  String get recentlyAdded => '最近添加';

  @override
  String get longestFirst => '时长从长到短';

  @override
  String get largestFirst => '文件从大到小';

  @override
  String get finished => '已看完';

  @override
  String get deleteDownload => '删除离线缓存';

  @override
  String get remove => '移除';

  @override
  String get cloudFailed => '云端历史加载失败';

  @override
  String get privateHistory => '无痕浏览已开启，观看进度不会记录在本机。';

  @override
  String get unfinished => '未完成';

  @override
  String get inProgress => '未看完';

  @override
  String get sort => '排序';

  @override
  String get cloudRetry => '云端历史加载失败 · 重试';

  @override
  String get matches => '匹配 ';

  @override
  String get localUnit => '项';

  @override
  String get noMatches => '没有匹配的记录';

  @override
  String get olderHelp => '可继续加载更早的记录。';

  @override
  String get clearFilters => '清除筛选';

  @override
  String get loadEarlier => '加载更早记录';

  @override
  String get filterHint => '标题、作者或编号';

  @override
  String get clearInput => '清空输入';

  @override
  String get clearLocalHistory => '清空本地历史';

  @override
  String get removeLiveQuestion => '移除直播账号？';

  @override
  String get logoutLiveQuestion => '退出 otoo.live？';

  @override
  String get removeCredentials => '将删除此设备上的直播登录凭据。';

  @override
  String get quickLiveLogin => '一键登录 otoo.live';

  @override
  String get liveLogin => '登录 otoo.live';

  @override
  String get checkingLive => '正在验证直播账号…';

  @override
  String get useSavedLive => '使用本机保存的直播账号';

  @override
  String get useMainAccount => '使用 OTTOhub 账号登录';

  @override
  String get liveOptions => '直播账号选项';

  @override
  String get useOtherAccount => '使用其他账号';

  @override
  String get removeLocalLive => '移除本机直播账号';

  @override
  String get retryInSettings => '请在「设置 → 账号管理」中重试';

  @override
  String get bothSignedIn => '已登录 OTTOhub 和 otoo.live';

  @override
  String get accountLogin => '账号登录';

  @override
  String get liveLoginHelp => '使用 OTTOhub 的 UID 或邮箱和密码登录直播平台。';

  @override
  String get loginHelp => '查看关注动态、消息和云端收藏。';

  @override
  String get enterAccount => '请填写 UID 或邮箱';

  @override
  String get accountId => 'UID 或邮箱';

  @override
  String get enterPassword => '请输入密码';

  @override
  String get password => '密码';

  @override
  String get showPassword => '显示密码';

  @override
  String get hidePassword => '隐藏密码';

  @override
  String get alsoSignInLive => '同时登录 otoo.live';

  @override
  String get keepLive => '直播账号已登录，将保留当前账号';

  @override
  String get replaceLive => '使用同一账号和密码，成功后替换本机直播账号';

  @override
  String get sameLogin => '用同一账号和密码登录直播平台';

  @override
  String get quickNextTime => '下次一键登录';

  @override
  String get staySignedIn => '保持登录';

  @override
  String get sessionOnly => '仅本次有效，关闭后重新登录';

  @override
  String get storeBothSessions => '分别保存两站凭据，不保存密码';

  @override
  String get storeSession => '仅保存登录凭据，不保存密码';

  @override
  String get signingInLive => '正在登录 otoo.live…';

  @override
  String get signingIn => '登录中…';

  @override
  String get home => '首页';

  @override
  String get discover => '发现';

  @override
  String get profile => '我的';

  @override
  String get noPublicWorks => '暂无公开作品';

  @override
  String get profileImage => '查看空间图片';

  @override
  String get copyUid => '复制 UID';

  @override
  String get uidCopied => 'UID 已复制';

  @override
  String get unfollow => '取消关注';

  @override
  String get followed => '已关注';

  @override
  String get followBack => '回关';

  @override
  String get mutual => '互相关注';

  @override
  String get retryFollow => '重试关注状态';

  @override
  String get unblockVideos => '解除视频屏蔽';

  @override
  String get messageHidden => '私信内容已隐藏';

  @override
  String get read => '对方已读';

  @override
  String get sent => '已发送';

  @override
  String get messageActions => '消息操作';

  @override
  String get selectMessageText => '选择文字';

  @override
  String get quoteReply => '引用回复';

  @override
  String get copy => '复制';

  @override
  String get recall => '撤回';

  @override
  String get messageCopied => '消息已复制';

  @override
  String get chooseChat => '选择左侧会话查看消息';

  @override
  String get collapse => '收起';

  @override
  String get expand => '展开';

  @override
  String get restorePrevious => '恢复以前保存的设置';

  @override
  String get homeChannels => '首页频道';

  @override
  String get homeChannelHint => '点按频道设为启动页，至少保留一个。';

  @override
  String get startPage => '启动页';

  @override
  String get loginMain => '登录 OTTOhub';

  @override
  String get checkingAccount => '正在验证账号…';

  @override
  String get guest => '游客模式';

  @override
  String get profileTitle => '个人中心';

  @override
  String get messages => '消息';

  @override
  String get recipientId => '输入对方的 OID';

  @override
  String get startConversation => '发起聊天';

  @override
  String get followingAutoReply => '关注自动回复';

  @override
  String get autoReplyEnabled => '启用自动回复';

  @override
  String get followingAutoReplyHint => '关闭后保留内容，清空可删除。';

  @override
  String get switchLight => '切换浅色';

  @override
  String get switchDark => '切换深色';

  @override
  String get settings => '设置';

  @override
  String get storageFailed => '本地记录读写失败，请检查设备存储';

  @override
  String get recentHistory => '最近看过';

  @override
  String get recentFavorites => '最近收藏';

  @override
  String get studio => '创作中心';

  @override
  String get videoFilters => '视频屏蔽';

  @override
  String get privateMode => '无痕浏览';

  @override
  String get privateSummary => '已暂停记录，已隐藏内容预览';

  @override
  String get pauseRecording => '暂停记录搜索和观看进度';

  @override
  String get showKeyboard => '打开系统输入法';

  @override
  String get enterVideoId => '输入视频号';

  @override
  String get searchScope => '搜索范围';

  @override
  String get searchExamples => '输入关键词、OV 视频号、OID 用户号或站内链接';

  @override
  String get privateSearch => '无痕浏览 · 不显示或记录搜索历史';

  @override
  String get searchPaused => '已暂停记录搜索历史';

  @override
  String get searchHistory => '搜索历史';

  @override
  String get doneEditing => '完成编辑';

  @override
  String get editHistory => '编辑搜索历史';

  @override
  String get popularArtTags => '静画热门标签';

  @override
  String get appearance => '外观';

  @override
  String get settingsInterface => '界面与导航';

  @override
  String get settingsPersonal => '账号与消息';

  @override
  String get settingsMedia => '播放与内容';

  @override
  String get settingsSystem => '系统';

  @override
  String get messageSettings => '消息与聊天';

  @override
  String get messageSettingsSummary => '消息角标、私信预览和聊天室';

  @override
  String get appearanceSummary => '主题模式、配色、字体、界面语言';

  @override
  String get navigation => '导航与首页';

  @override
  String get navigationSummary => '启动页、导航顺序、底栏文字和滚动隐藏';

  @override
  String get motion => '动效与交互';

  @override
  String get motionSummary => '页面过渡、动画速度和轻触反馈';

  @override
  String get accounts => '账号管理';

  @override
  String get accountSummary => '主站账号、直播账号、自动登录';

  @override
  String get playerSummary => '小窗、全屏、倍速与手势';

  @override
  String get danmaku => '弹幕';

  @override
  String get bulletSummary => '样式、显示区域、屏蔽关键词';

  @override
  String get searchSummary => '默认范围、历史记录和热门标签';

  @override
  String get cards => '卡片与动态';

  @override
  String get cardsSummary => '卡片信息、动态预览和评论顺序';

  @override
  String get viewer => '图片与缓存';

  @override
  String get viewerSummary => '看图手势、磁盘缓存和内存上限';

  @override
  String get privacy => '隐私与个人中心';

  @override
  String get privacySummary => '快捷入口、内容预览、屏蔽和无痕浏览';

  @override
  String get searchSettings => '搜索设置';

  @override
  String get resetSettings => '恢复默认设置';

  @override
  String get resetQuestion => '恢复默认设置？';

  @override
  String get restore => '恢复';

  @override
  String get resetNotice => '保留账号、观看历史和下载。';

  @override
  String get preferencesFailure => '无法保存偏好，重启后部分设置可能丢失';

  @override
  String get tvNavigationSummary => '启动页、侧栏、边距和遥控器焦点';

  @override
  String get tvPlayerSummary => '直接全屏、倍速与快进';

  @override
  String get tvViewerSummary => '看图工具栏和图片缓存';

  @override
  String get tvMotionSummary => '页面过渡和动画速度';

  @override
  String get aboutDetails => '应用版本、检查更新、开源许可';

  @override
  String get signInHint => '使用 UID 或邮箱登录';

  @override
  String get signOutMain => '退出 OTTOhub';

  @override
  String get signOutQuestion => '退出 OTTOhub？';

  @override
  String get signOut => '退出';

  @override
  String get signOutDetails => '退出后切换到游客记录，直播账号可单独管理。';

  @override
  String get clearSearchQuestion => '清除搜索历史？';

  @override
  String get clearAction => '清除';

  @override
  String get clearSearchDetails => '将移除此账号在本机的全部搜索记录。';

  @override
  String get clearSearchHistory => '清除搜索历史';

  @override
  String get noSearchHistory => '暂无搜索历史';

  @override
  String get navigationOrder => '导航排序与显示';

  @override
  String get moveUp => '上移';

  @override
  String get moveDown => '下移';

  @override
  String get colorKeywords => '自定义主题色 色值 HEX';

  @override
  String get liveKeywords => '登录 直播账号 otoo.live';

  @override
  String get accountKeywords => '登录 主站账号 OTTOhub';

  @override
  String get defaultFont => '系统默认';

  @override
  String get serif => '衬线';

  @override
  String get monospace => '等宽';

  @override
  String get motionPreferences => '动效偏好';

  @override
  String get motionStyle => '动效风格';

  @override
  String get heroTransitions => '共享元素 · Hero';

  @override
  String get pageTransitions => '仅页面过渡';

  @override
  String get reduceMotion => '减少动态效果';

  @override
  String get motionSpeed => '动画速度';

  @override
  String get navigationMotion => '主导航切换';

  @override
  String get slide => '顺向滑动';

  @override
  String get fade => '淡入淡出';

  @override
  String get instant => '即时切换';

  @override
  String get reducedMotion => '已减少动态效果';

  @override
  String get motionDetails => '遵循系统及应用的动效偏好';

  @override
  String get animateBars => '导航栏收起动画';

  @override
  String get haptics => '轻触反馈';

  @override
  String get hapticsHelp => '切换导航、调整设置和播放手势';

  @override
  String get predictiveBack => '预测性返回';

  @override
  String get predictiveBackHelp => '在 Android 上从屏幕边缘滑动时预览上一页。关闭后仍可正常返回。';

  @override
  String get predictiveBackStyle => '预测性返回动画';

  @override
  String get predictiveBackShared => '共享元素';

  @override
  String get predictiveBackFullscreen => '全屏缩放';

  @override
  String get videoCovers => '视频封面';

  @override
  String get heroVideoHelp => '从点按的卡片展开到播放器';

  @override
  String get liveCovers => '直播封面';

  @override
  String get imagesAndArt => '图片和静画';

  @override
  String get galleryHelp => '翻页后回到当前图片';

  @override
  String get profilePhotos => '头像与个人主页';

  @override
  String get homeSearch => '首页搜索框';

  @override
  String get miniTransitions => '播放器与小窗';

  @override
  String get miniBackHelp => '返回行为可在「播放」中调整';

  @override
  String get showToolbar => '默认显示工具栏';

  @override
  String get toolbarHelp => '单击图片切换显示';

  @override
  String get swipeClose => '下滑关闭图集';

  @override
  String get swipeCloseHelp => '仅在图片未放大时生效';

  @override
  String get zoomFactor => '双击放大倍数';

  @override
  String get miniPlayer => '播放小窗';

  @override
  String get miniWidth => '小窗宽度';

  @override
  String get widthSmall => '小 · 40%';

  @override
  String get widthNormal => '标准 · 54%';

  @override
  String get widthLarge => '大 · 65%';

  @override
  String get widthHuge => '特大 · 80%';

  @override
  String get miniCorner => '小窗初始位置';

  @override
  String get bottomRight => '右下角';

  @override
  String get bottomLeft => '左下角';

  @override
  String get topRight => '右上角';

  @override
  String get topLeft => '左上角';

  @override
  String get snapMini => '拖动松手后吸附到侧边';

  @override
  String get miniOnTap => '点按小窗恢复播放页';

  @override
  String get miniTapHelp => '关闭后点按用于播放或暂停';

  @override
  String get themeColors => '主题与色彩';

  @override
  String get themeMode => '主题模式';

  @override
  String themeModeCurrent(String mode) {
    return '主题模式：$mode';
  }

  @override
  String get tvTheme => '电视默认（深色）';

  @override
  String get systemDefault => '跟随系统';

  @override
  String get lightMode => '浅色';

  @override
  String get darkMode => '深色';

  @override
  String get dynamicColor => '系统动态取色';

  @override
  String get dynamicColorHelp => '不可用时采用所选主题色';

  @override
  String get purple => '藤紫';

  @override
  String get berry => '莓红';

  @override
  String get teal => '青绿';

  @override
  String get indigo => '靛蓝';

  @override
  String get amber => '琥珀';

  @override
  String get moss => '苔绿';

  @override
  String get expressiveColors => '表现力配色';

  @override
  String get expressiveHelp => '手动主题色使用对比更强的配色方案';

  @override
  String get blackBackground => '深色模式纯黑背景';

  @override
  String get textOptions => '文字';

  @override
  String get interfaceFont => '界面字体';

  @override
  String get legacySettings => '旧版偏好';

  @override
  String get bars => '底栏与侧栏';

  @override
  String get bottomLabels => '底栏文字';

  @override
  String get alwaysShow => '始终显示';

  @override
  String get selectedOnly => '仅选中时显示';

  @override
  String get alwaysHide => '始终隐藏';

  @override
  String get barStyle => '导航栏样式';

  @override
  String get adaptive => '自适应';

  @override
  String get floating => '悬浮';

  @override
  String get wideRail => '侧栏（宽屏）';

  @override
  String get railLabels => '宽屏侧栏显示文字';

  @override
  String get scrollGestures => '滚动与手势';

  @override
  String get hideBottomBar => '滚动时隐藏底栏';

  @override
  String get hideBottomHelp => '适用于底部导航和悬浮导航';

  @override
  String get hideSearch => '滚动时隐藏首页搜索栏';

  @override
  String get barDistance => '导航栏收起距离';

  @override
  String get sensitiveScroll => '灵敏 · 12';

  @override
  String get normalScroll => '标准 · 28';

  @override
  String get slowScroll => '舒缓 · 48';

  @override
  String get longScroll => '长距离 · 80';

  @override
  String get tvNavigation => '电视与遥控器';

  @override
  String get tvColumns => '电视每行卡片数';

  @override
  String get safeMargin => '屏幕安全边距';

  @override
  String get smallMargin => '小 · 2%';

  @override
  String get mediumMargin => '中 · 3%';

  @override
  String get largeMargin => '大 · 5%';

  @override
  String get tvRailLabels => '侧栏常显文字';

  @override
  String get tvRailHelp => '宽屏时保持展开，方便辨认入口';

  @override
  String get remoteTips => '显示遥控器提示';

  @override
  String get remoteTipsHelp => '在全屏播放时显示常用按键';

  @override
  String get animateFocus => '焦点放大和侧栏动画';

  @override
  String get focusZoom => '焦点放大幅度';

  @override
  String get pageLayout => '页面布局';

  @override
  String get cardWidth => '视频卡片宽度';

  @override
  String get denseWidth => '紧凑 · 160';

  @override
  String get narrowWidth => '较密 · 200';

  @override
  String get normalWidth => '标准 · 240';

  @override
  String get roomyWidth => '宽松 · 280';

  @override
  String get largeWidth => '大卡片 · 360';

  @override
  String get videoCards => '视频卡片';

  @override
  String get homeList => '首页使用横向列表';

  @override
  String get homeListHelp => '首页、频道和收藏使用左图右文布局';

  @override
  String get searchList => '搜索视频使用横向列表';

  @override
  String get searchListHelp => '关闭后使用网格布局';

  @override
  String get coverRatio => '封面比例';

  @override
  String get cornerRadius => '卡片圆角';

  @override
  String get squareCorners => '直角';

  @override
  String get smallRadius => '小 · 6';

  @override
  String get normalRadius => '标准 · 14';

  @override
  String get largeRadius => '大 · 20';

  @override
  String get hugeRadius => '特大 · 28';

  @override
  String get titleLines => '标题行数';

  @override
  String get oneLine => '一行';

  @override
  String get twoLines => '两行';

  @override
  String get threeLines => '三行';

  @override
  String get titleSize => '标题字号';

  @override
  String get boldTitles => '加粗标题';

  @override
  String get showAuthor => '显示作者';

  @override
  String get showProgress => '显示观看进度';

  @override
  String get showStats => '显示卡片统计信息';

  @override
  String get overlayStats => '把统计放在封面上';

  @override
  String get overlayHelp => '紧凑显示，隐藏发布日期';

  @override
  String get oldestComments => '默认最早评论优先';

  @override
  String get commentOrderHelp => '关闭后默认最新优先，评论区仍可临时切换';

  @override
  String get postPreview => '动态预览';

  @override
  String get postLines => '最多显示正文';

  @override
  String get postImages => '最多显示图片';

  @override
  String get playback => '播放行为';

  @override
  String get autoplay => '自动播放';

  @override
  String get resumePlayback => '从上次进度继续播放';

  @override
  String get relatedTab => '相关推荐使用独立标签页';

  @override
  String get relatedTabHelp => '关闭时接在视频简介下方';

  @override
  String get tvFullscreen => '进入视频时直接全屏';

  @override
  String get collapsePaused => '暂停时上滑收起视频';

  @override
  String get collapsePausedHelp => '浏览简介或评论时收起，继续播放时自动展开';

  @override
  String get backFromVideo => '从播放页返回';

  @override
  String get miniWhenPlaying => '播放时转小窗，暂停时关闭';

  @override
  String get alwaysStop => '始终停止播放';

  @override
  String get alwaysMini => '始终转为小窗';

  @override
  String get fullscreenControls => '全屏与控件';

  @override
  String get fullscreenDirection => '全屏方向';

  @override
  String get followVideo => '跟随视频';

  @override
  String get landscape => '始终横屏';

  @override
  String get portrait => '始终竖屏';

  @override
  String get autoHideControls => '播放控件自动隐藏';

  @override
  String get stayVisible => '常驻';

  @override
  String get twoSeconds => '2 秒';

  @override
  String get threeSeconds => '3 秒';

  @override
  String get fourSeconds => '4 秒';

  @override
  String get sixSeconds => '6 秒';

  @override
  String get tenSeconds => '10 秒';

  @override
  String get thirtySeconds => '30 秒';

  @override
  String get lockPosition => '全屏锁定按钮';

  @override
  String get left => '左侧';

  @override
  String get right => '右侧';

  @override
  String get hidden => '隐藏';

  @override
  String get captureButton => '全屏截图按钮';

  @override
  String get captureHelp => '保存当前视频画面，按钮位于锁定键另一侧';

  @override
  String get fullscreenActions => '全屏互动按钮';

  @override
  String get fullscreenClock => '全屏显示时间';

  @override
  String get batteryHelp => '横屏时在顶部显示时间和剩余电量';

  @override
  String get clockHelp => '横屏时显示在顶部';

  @override
  String get progressHint => '控件收起后的细进度条';

  @override
  String get inlineOnly => '仅非全屏显示';

  @override
  String get fullscreenOnly => '仅全屏显示';

  @override
  String get engineOptions => '播放内核与默认值';

  @override
  String get useMpv => '使用 MPV 播放';

  @override
  String get mpvHelp => '关闭后使用系统播放器，下次打开视频或直播时生效';

  @override
  String get preload => '分段预加载';

  @override
  String get preloadHelp => 'MPV 直连点播时提前读取后续片段，改善弱网播放';

  @override
  String get autoResume => '视频中断自动续播';

  @override
  String get autoResumeHelp => '长时间缓冲或断线时，从原进度重试或切换视频线路';

  @override
  String get reconnect => '直播断线自动重连';

  @override
  String get defaultSpeed => '默认倍速';

  @override
  String get seekStep => '快进与快退';

  @override
  String get fiveSeconds => '5 秒';

  @override
  String get fifteenSeconds => '15 秒';

  @override
  String get sixtySeconds => '60 秒';

  @override
  String get gestures => '手势';

  @override
  String get gestureHelp => '横滑调节进度，右侧竖滑调节音量';

  @override
  String get doubleTap => '双击播放或暂停';

  @override
  String get doubleTapSeek => '两侧双击快进或快退';

  @override
  String get centerTap => '中间双击仍为播放或暂停';

  @override
  String get holdSpeed => '长按临时加速';

  @override
  String get holdRate => '长按临时倍速';

  @override
  String get bulletFilters => '显示与过滤';

  @override
  String get mergeBullets => '合并短时间内的重复弹幕';

  @override
  String get coloredBullets => '保留彩色弹幕';

  @override
  String get quarter => '顶部 25%';

  @override
  String get half => '顶部 50%';

  @override
  String get threeQuarters => '顶部 75%';

  @override
  String get small => '小';

  @override
  String get standard => '标准';

  @override
  String get large => '大';

  @override
  String get extraLarge => '特大';

  @override
  String get bulletFont => '弹幕字体';

  @override
  String get contentFilters => '内容屏蔽';

  @override
  String get blockedWords => '屏蔽关键词';

  @override
  String get wordsHelp => '每行一个关键词';

  @override
  String get wordsPrompt => '屏蔽关键词（每行一个）';

  @override
  String get liveAccount => '直播账号';

  @override
  String get autoLive => '启动时恢复 otoo.live 登录';

  @override
  String get autoLiveHelp => '仅恢复已保存的会话，关闭后仍可手动一键登录。';

  @override
  String get signInLiveTogether => '默认同时登录 otoo.live';

  @override
  String get signInLiveTogetherHelp => '在 OTTOhub 登录页默认勾选，也可仅取消当次登录。';

  @override
  String get followLiveAccount => 'otoo.live 跟随 OTTOhub 切换';

  @override
  String get followLiveAccountHelp => '切换主站账号时，恢复对应的直播会话。没有对应会话时，退出当前直播账号，但不删除已保存的会话。';

  @override
  String get liveFollowOff => '账号跟随已关闭，本次不会更改 otoo.live 登录状态。';

  @override
  String get liveFollowSignedOut => '主站账号已切换；没有对应的 otoo.live 会话，当前直播账号已退出。';

  @override
  String get liveSignedOut => '未登录';

  @override
  String get videoRules => '标题关键词、UP 主与单个视频';

  @override
  String get privacyProtection => '隐私保护';

  @override
  String get privateModeHelp => '暂停记录搜索和视频进度，并请求主站不记录播放历史';

  @override
  String get sensitiveFilter => '遮盖敏感画面并在打开时确认';

  @override
  String get showMessagePreview => '显示私信摘要';

  @override
  String get messagePreviewHelp => '无痕浏览时自动隐藏会话列表中的消息正文';

  @override
  String get showRecent => '显示最近看过';

  @override
  String get recentHelp => '在个人中心预览最近观看的视频';

  @override
  String get showQueue => '显示稍后再看';

  @override
  String get queueHelp => '在个人中心预览稍后再看的视频';

  @override
  String get showFavoritesPreview => '显示最近收藏';

  @override
  String get favoritesPreviewHelp => '无痕浏览时隐藏收藏预览';

  @override
  String get showStudio => '显示创作中心';

  @override
  String get searchRecords => '搜索记录';

  @override
  String get recordSearch => '记录搜索历史';

  @override
  String get recordSearchHelp => '无痕浏览时不记录，也不显示历史';

  @override
  String get searchDiscovery => '搜索发现';

  @override
  String get artTagsHelp => '点按标签后直接查找静画';

  @override
  String get resetPage => '恢复本页默认值';

  @override
  String get barPreview => '底栏预览';

  @override
  String get previewTitle => '从山脚到云端，和朋友一起去看一场迟来的日落';

  @override
  String get previewAuthor => '山间来信';

  @override
  String get cardPreview => '卡片预览';

  @override
  String get motionPreview => '动效预览';

  @override
  String get previewTransition => '预览封面动效';

  @override
  String get previewHelp => '点按展开，返回收起';

  @override
  String get previewPage => '预览当前页面过渡';

  @override
  String get clearSearch => '清空搜索';

  @override
  String get commonSettings => '常用设置';

  @override
  String get noSettings => '未找到匹配的设置，试试其他关键词';

  @override
  String get remote => '遥控器';

  @override
  String get motionKeyword => '动效';

  @override
  String get radiusKeyword => '圆角';

  @override
  String get themeColor => '主题色';

  @override
  String get miniKeyword => '小窗';

  @override
  String get speedKeyword => '倍速';

  @override
  String get privateKeyword => '无痕';

  @override
  String get barKeyword => '底栏';

  @override
  String get systemShare => '系统分享';

  @override
  String get copyLink => '复制链接';

  @override
  String get shareFailed => '此设备无法调起系统分享，请选择复制链接';

  @override
  String get searchHome => '搜索视频、动态、用户';

  @override
  String get splitRatio => '分栏比例';

  @override
  String get resizeHelp => '左右调整，双击恢复默认比例';

  @override
  String get studioLogin => '登录后管理作品和草稿';

  @override
  String get resumeUpload => '继续投稿';

  @override
  String get resumeWriting => '继续写';

  @override
  String get workAndDrafts => '创作与草稿';

  @override
  String get pending => '审核中';

  @override
  String get approved => '已通过';

  @override
  String get rejected => '未通过';

  @override
  String get noWorks => '这里还没有作品';

  @override
  String get members => '成员';

  @override
  String get views => '浏览';

  @override
  String get noMatchingWorks => '没有匹配的作品';

  @override
  String get moreWorks => '可继续加载更多作品。';

  @override
  String get loadRetry => '加载失败 · 重试';

  @override
  String get workActions => '作品操作';

  @override
  String get copied => '已复制';

  @override
  String get copyWorkTitle => '复制作品标题';

  @override
  String get copyDescription => '复制简介或正文';

  @override
  String get repost => '转载';

  @override
  String get original => '自制';

  @override
  String get other => '其他';

  @override
  String get remix => '鬼畜';

  @override
  String get vocaloid => '人力 VOCALOID';

  @override
  String get drama => '剧场';

  @override
  String get game => '游戏';

  @override
  String get nostalgia => '怀旧';

  @override
  String get music => '音乐';

  @override
  String get changeCover => '更换封面';

  @override
  String get chooseCover => '选择封面';

  @override
  String get videoUploaded => '已上传视频';

  @override
  String get replaceVideo => '更换视频';

  @override
  String get chooseVideo => '选择视频';

  @override
  String get copyright => '版权类型';

  @override
  String get anonymous => '匿名用户';

  @override
  String get backspace => '退格';

  @override
  String get offline => '未开播';

  @override
  String get savedForLater => '已加入稍后再看';

  @override
  String get titleKeyword => '标题关键词';

  @override
  String get creator => 'UP 主';

  @override
  String get individualVideo => '单个视频';

  @override
  String get enterKeyword => '输入标题关键词';

  @override
  String get enterCreatorId => '输入 UP 主 UID';

  @override
  String get enterVideoNumber => '输入视频 OV 号';

  @override
  String get duplicateRule => '这条规则已存在';

  @override
  String get unblocked => '已解除屏蔽';

  @override
  String get blocked => '已屏蔽';

  @override
  String get blockHelp => '在浏览、搜索和相关推荐中隐藏匹配的视频。关键词不区分大小写，UP 主按 UID 识别。仅对本机当前账号生效。';

  @override
  String get unblock => '解除屏蔽';

  @override
  String get language => '界面语言';

  @override
  String get languageGroup => '语言';

  @override
  String get playbackSection => '播放';

  @override
  String get playCount => '播放';

  @override
  String viewedAt(String time) {
    return '看到 $time';
  }

  @override
  String today(String time) {
    return '今天 $time';
  }

  @override
  String yesterday(String time) {
    return '昨天 $time';
  }

  @override
  String videoLink(Object id) {
    return '视频 OV$id';
  }

  @override
  String postLink(Object id) {
    return '动态 OB$id';
  }

  @override
  String userLink(Object id) {
    return '用户 OID$id';
  }

  @override
  String mediaLink(Object id) {
    return '素材 OMID$id';
  }

  @override
  String channelLink(Object id) {
    return '频道 $id';
  }

  @override
  String artLink(Object id) {
    return '静画 $id';
  }

  @override
  String liveLink(Object id) {
    return '直播间 $id';
  }

  @override
  String sourceNumber(Object number) {
    return '线路 $number';
  }

  @override
  String downloadStatus(Object code) {
    return '视频请求失败（$code），请重试';
  }

  @override
  String sizeLimit(String limit) {
    return '文件超过限制（最大 $limit MB）';
  }

  @override
  String uploadStatus(Object code) {
    return '文件上传失败（$code）';
  }

  @override
  String skipSeconds(int seconds) {
    return '快退 / 快进 $seconds 秒';
  }

  @override
  String playingAt(String speed) {
    return '$speed 播放中';
  }

  @override
  String secondsDelta(String delta) {
    return '$delta 秒';
  }

  @override
  String liveViewers(Object count) {
    return '直播中  ·  $count 人观看';
  }

  @override
  String switchSource(String source) {
    return '切换至$source';
  }

  @override
  String backupNotice(String source, String backup) {
    return '$source不可用，已切换至$backup';
  }

  @override
  String sourceChanged(String source) {
    return '已切换至$source';
  }

  @override
  String skipAhead(int seconds) {
    return '快进 $seconds 秒';
  }

  @override
  String skipBack(int seconds) {
    return '快退 $seconds 秒';
  }

  @override
  String videoViews(Object count) {
    return '$count 次播放';
  }

  @override
  String postViews(Object count) {
    return '$count 浏览';
  }

  @override
  String commentCount(Object count) {
    return '评论 $count';
  }

  @override
  String replyTo(String author) {
    return '回复 $author';
  }

  @override
  String showReplies(int count) {
    return '查看 $count 条回复  ›';
  }

  @override
  String bulletSent(String time) {
    return '弹幕已发送 · $time';
  }

  @override
  String sendFailed(String reason) {
    return '发送失败 · $reason';
  }

  @override
  String sendBulletAt(String time) {
    return '发送弹幕 · $time';
  }

  @override
  String recallFailed(String reason) {
    return '撤回失败 · $reason';
  }

  @override
  String notSent(String reason) {
    return '未发送 · $reason';
  }

  @override
  String retryIssue(String reason) {
    return '$reason · 重试';
  }

  @override
  String get videoSingular => '视频';

  @override
  String get postSingular => '动态';

  @override
  String submitQuestion(String type) {
    return '提交这条$type？';
  }

  @override
  String updateDraft(String type) {
    return '云端已有的$type草稿将被更新。';
  }

  @override
  String submitted(String type) {
    return '$type已提交';
  }

  @override
  String checkSubmission(String reason) {
    return '草稿已保存，投稿未确认，请先检查作品列表 · $reason';
  }

  @override
  String saveUnconfirmed(String action, String reason) {
    return '$action失败，内容已保留 · $reason';
  }

  @override
  String tagsAdded(Object count) {
    return '已添加 $count 个标签，最多 10 个';
  }

  @override
  String forwarded(Object id) {
    return '转发自 OB$id';
  }

  @override
  String linkedId(Object id) {
    return '关联视频 · $id';
  }

  @override
  String mediaNumber(Object id) {
    return '素材 #$id';
  }

  @override
  String membersJoined(Object count) {
    return '$count 人加入';
  }

  @override
  String imageCount(int count) {
    return '$count 张';
  }

  @override
  String viewCount(int count) {
    return '$count 次浏览';
  }

  @override
  String downloadComplete(String title) {
    return '缓存完成 · $title';
  }

  @override
  String categoryId(Object id) {
    return '分区 $id';
  }

  @override
  String loginToView(String section) {
    return '登录后查看$section';
  }

  @override
  String noResults(String section) {
    return '没有找到相关$section，试试其他关键词';
  }

  @override
  String imageIndex(int index, Object count) {
    return '第 $index 张，共 $count 张';
  }

  @override
  String artIndex(int index) {
    return '静画，第 $index 张';
  }

  @override
  String imageInsertFailed(String reason) {
    return '图片插入失败 · $reason';
  }

  @override
  String noLocal(String section) {
    return '暂无$section';
  }

  @override
  String historyLoaded(Object count) {
    return '已加载 $count 条';
  }

  @override
  String matchingRows(int count) {
    return '匹配 $count 条';
  }

  @override
  String historyRows(int count) {
    return '$count 条';
  }

  @override
  String matchingItems(int count) {
    return '匹配 $count 项';
  }

  @override
  String itemsTotal(int count) {
    return '$count 项';
  }

  @override
  String usedSpace(String size) {
    return '已占用 $size';
  }

  @override
  String searchIn(String category) {
    return '搜索$category';
  }

  @override
  String partialLogin(String issue) {
    return 'OTTOhub 已登录，otoo.live 未登录。$issue';
  }

  @override
  String liveWarning(String issue) {
    return 'OTTOhub 已登录，otoo.live：$issue';
  }

  @override
  String loginTo(String site) {
    return '登录 $site';
  }

  @override
  String profileFailed(String reason) {
    return '资料加载失败 · $reason';
  }

  @override
  String unfollowQuestion(String name) {
    return '取消关注 $name？';
  }

  @override
  String messageSource(String title) {
    return '来自 · $title';
  }

  @override
  String restored(String name) {
    return '已恢复「$name」';
  }

  @override
  String moveUpName(String name) {
    return '上移$name';
  }

  @override
  String moveDownName(String name) {
    return '下移$name';
  }

  @override
  String hideName(String name) {
    return '隐藏$name';
  }

  @override
  String tvSearchHint(String category) {
    return '搜索$category、输入编号或粘贴链接';
  }

  @override
  String searchHint(String category) {
    return '搜索$category或粘贴链接';
  }

  @override
  String openLink(String label) {
    return '直达$label';
  }

  @override
  String searchFor(String category, String query) {
    return '搜$category  “$query”';
  }

  @override
  String deleteWord(String word) {
    return '删除 $word';
  }

  @override
  String localRecords(int count) {
    return '本机共 $count 条记录';
  }

  @override
  String columns(Object count) {
    return '$count 列';
  }

  @override
  String rows(int count) {
    return '$count 行';
  }

  @override
  String localRules(int count) {
    return '本机 · $count 条规则';
  }

  @override
  String loadingSection(String section) {
    return '正在加载$section';
  }

  @override
  String leftWidth(int percent) {
    return '左侧 $percent%';
  }

  @override
  String itemsLoaded(Object count) {
    return '已加载 $count 项';
  }

  @override
  String totalLikes(Object count) {
    return '$count 获赞';
  }

  @override
  String likesCount(Object count) {
    return '$count 赞';
  }

  @override
  String commentsCount(Object count) {
    return '$count 评论';
  }

  @override
  String copyId(Object id) {
    return '复制编号 · $id';
  }

  @override
  String collaboration(Object count) {
    return '联合投稿 · $count 位参与者';
  }

  @override
  String showImage(int index) {
    return '查看第 $index 张图片';
  }

  @override
  String watching(Object count) {
    return '$count 人观看';
  }

  @override
  String likeCount(int count) {
    return '$count 个赞';
  }

  @override
  String promptRequired(String prompt) {
    return '请$prompt';
  }

  @override
  String addRule(String type) {
    return '添加$type';
  }

  @override
  String noRules(String type) {
    return '暂无屏蔽的$type';
  }

  @override
  String get follow => '关注';

  @override
  String get registerLink => '还没有账号？注册';

  @override
  String get resetLink => '忘记密码？';

  @override
  String get returnToLogin => '返回登录';

  @override
  String get registerAccount => '注册账号';

  @override
  String get resetPassword => '重置密码';

  @override
  String get registrationHelp => '使用邮箱注册 OTTOhub 账号，注册成功后返回登录。';

  @override
  String get passwordHelp => '使用绑定的邮箱重置 OTTOhub 主站密码。';

  @override
  String get email => '邮箱';

  @override
  String get invalidEmail => '请输入有效的邮箱地址';

  @override
  String get verificationCode => '邮箱验证码';

  @override
  String get checkCode => '请输入邮箱验证码';

  @override
  String get sendCode => '获取验证码';

  @override
  String get sentCode => '验证码已发送，请检查邮箱';

  @override
  String resendCode(int seconds) {
    return '$seconds 秒后重发';
  }

  @override
  String get newPassword => '新密码';

  @override
  String get confirmPassword => '确认密码';

  @override
  String get passwordMismatch => '两次输入的密码不一致';

  @override
  String get registerSuccess => '注册成功，请登录';

  @override
  String get resetSuccess => '密码已重置，请重新登录';

  @override
  String get invalidCode => '验证码错误或已过期，请重新获取';

  @override
  String get emailTaken => '该邮箱已注册，可直接登录或找回密码';

  @override
  String get emailUnknown => '该邮箱尚未注册';

  @override
  String get passwordRejected => '密码不符合要求，请换一个密码';

  @override
  String get accountRequestFailed => '操作失败，请检查填写的内容后重试';

  @override
  String get agreeDocuments => '我已阅读并同意 OTTOhub 的隐私政策和用户协议';

  @override
  String get serviceTerms => '用户协议';

  @override
  String get servicePrivacy => '隐私政策';

  @override
  String get documentFromDownload => '主站文件暂不可用，当前显示 OTTOhub 下载中心版本。';

  @override
  String accountNumber(String id) {
    return 'UID $id';
  }

  @override
  String get creatorIntroHint => '简单介绍视频内容，支持 Markdown';

  @override
  String get postEditorHint => '支持 Markdown';

  @override
  String get openDestination => '启动时打开的页面';

  @override
  String get lastDestination => '上次使用的页面（无痕时除外）';

  @override
  String get homeStartTab => '首页默认频道';

  @override
  String get timelineStartTab => '动态默认栏目';

  @override
  String get discoverStartTab => '发现默认栏目';

  @override
  String get smartTimeline => '登录后看关注，游客看全部';

  @override
  String get navigationHint => '按顺序显示入口，至少保留两项。「我的」保留设置入口。';

  @override
  String get availableItems => '可添加';

  @override
  String get selectedItems => '已显示';

  @override
  String addName(String name) {
    return '添加$name';
  }

  @override
  String get profileShortcuts => '我的快捷入口';

  @override
  String get profileShortcutHint => '选择账号卡片下方的入口并排序。可以全部隐藏。';

  @override
  String get profileColumns => '每行最多显示';

  @override
  String get previewLimit => '每组预览视频数';

  @override
  String previewAmount(int count) {
    return '$count 个';
  }

  @override
  String get themeShortcut => '显示主题切换按钮';

  @override
  String get showSearchAvatar => '搜索栏显示头像';

  @override
  String get showSearchMessages => '搜索栏显示消息入口';

  @override
  String get fullscreenShortcuts => '全屏按钮排序与显示';

  @override
  String get fullscreenShortcutHint => '选择全屏右上角的操作并排序。不能缓存的视频会自动略过缓存按钮。';

  @override
  String get defaultSearchTab => '默认搜索范围';

  @override
  String get focusSearch => '打开搜索时自动聚焦输入框';

  @override
  String get displaySearchHistory => '显示搜索历史';

  @override
  String get displaySearchHistoryHelp => '隐藏后保留历史记录，无痕浏览时始终隐藏';

  @override
  String get tvHistory => '侧栏显示观看历史';

  @override
  String get tvSaved => '侧栏显示稍后再看';

  @override
  String get showViews => '显示播放量和直播人数';

  @override
  String get showLikes => '显示点赞数';

  @override
  String get showDuration => '显示视频时长';

  @override
  String get showDate => '显示发布日期';

  @override
  String get showDateHelp => '显示在封面下方或右侧，宽度不足时自动省略';

  @override
  String get queueBadge => '封面显示稍后再看标记';

  @override
  String get submitVideoHint => '向 OTTOhub 投稿视频';

  @override
  String get noChatMessages => '聊天室还没有消息';

  @override
  String get channelHeading => '频道广场';

  @override
  String get channelIntro => '浏览频道，找到共同话题';

  @override
  String get siteMotto => '视频与社区';

  @override
  String get memeGlossary => '梗体中文对照表';

  @override
  String get memeGlossaryHint => '搜索普通说法或梗体用词';

  @override
  String get memeGuide => '打开开关使用梗体，关闭后该条用简体中文。';

  @override
  String get memeInactive => '这些选择会在使用梗体中文时生效。';

  @override
  String memeCount(int count) {
    return '已启用 $count 条';
  }

  @override
  String get memeEmpty => '没有匹配的词条';

  @override
  String get memeDisabled => '已关闭';

  @override
  String get memeEnableAll => '全部开启';

  @override
  String get memeRestore => '已恢复全部梗体用词';

  @override
  String get memeWeb => '官方网页';

  @override
  String get memeAndroid => '官方安卓端';

  @override
  String get memeSekiya => '本应用改写';

  @override
  String get memeOnlyOfficial => '仅保留官方原句';

  @override
  String get memeFiltered => '已改为仅使用官方原句';

  @override
  String get memeOriginal => '官方原句';

  @override
  String get hotPostsLabel => '热门';

  @override
  String get memeSectionAccount => '账号与登录';

  @override
  String get memeSectionFavorites => '收藏与预览';

  @override
  String get memeSectionDiscovery => '浏览与搜索';

  @override
  String get memeSectionPlayer => '播放与历史';

  @override
  String get memeSectionBullets => '弹幕';

  @override
  String get memeSectionConversation => '评论与消息';

  @override
  String get memeSectionCreator => '创作';

  @override
  String get memeSectionAppearance => '外观';

  @override
  String get favoriteVideos => '收藏视频';

  @override
  String get favoritePosts => '收藏动态';

  @override
  String get favoriteStartTab => '打开我的收藏时显示';

  @override
  String get noFavoritePosts => '还没有收藏动态';

  @override
  String get favoritePostsHelp => '在动态详情点「收藏」，就能在这里找到它。';

  @override
  String get favoriteError => '收藏操作失败';

  @override
  String get favoriteListError => '获取收藏列表失败，请稍后重试';

  @override
  String get bulletSendError => '弹幕发送失败';

  @override
  String get bulletPosition => '弹幕位置';

  @override
  String get bulletColor => '弹幕颜色';

  @override
  String get retapAction => '再次点当前导航';

  @override
  String get retapOff => '保持当前位置';

  @override
  String get retapTop => '回到顶部';

  @override
  String get retapRefresh => '回到顶部，已在顶部时刷新';

  @override
  String get tvFavorites => '侧栏显示我的收藏';

  @override
  String get tvDownloads => '侧栏显示离线缓存';

  @override
  String get serviceRules => '平台内容审核规范';

  @override
  String get chatConnecting => '正在连接聊天室…';

  @override
  String get chatReady => '已连接';

  @override
  String get chatRetrying => '正在等待重连';

  @override
  String get chatDenied => '无法进入，请检查主站登录状态';

  @override
  String get chatOffline => '已断开';

  @override
  String get chatReadOnly => '只读模式';

  @override
  String get chatReconnect => '重新连接';

  @override
  String chatOnline(int count) {
    return '$count 人在线';
  }

  @override
  String get chatMuted => '你已被禁言';

  @override
  String chatUntil(String time) {
    return '禁言至 $time';
  }

  @override
  String get chatPin => '置顶公告';

  @override
  String get chatHint => '发到公共聊天室';

  @override
  String get chatOptions => '聊天室设置';

  @override
  String get chatBlocked => '聊天室屏蔽名单';

  @override
  String get chatNoBlocks => '聊天室屏蔽名单为空';

  @override
  String get chatBlock => '在聊天室屏蔽';

  @override
  String chatBlockHelp(String name) {
    return '在聊天室屏蔽 $name 的消息和引用，主站的关注和屏蔽不受影响。';
  }

  @override
  String get chatDelete => '删除自己发出的这条公开消息？';

  @override
  String get chatUnknown => '未收到发送确认。请先查看消息列表，再决定是否重发。';

  @override
  String get chatRefused => '发送失败，草稿已保留';

  @override
  String get chatTooFast => '发送太频繁，稍后再试';

  @override
  String get chatSensitive => '消息未通过内容检查，请修改';

  @override
  String get chatQuoteInvalid => '原消息不可用，请取消引用';

  @override
  String get chatQuoteHidden => '原消息已删除或被屏蔽';

  @override
  String get chatLimit => '消息最多 300 字，部分表情占两格';

  @override
  String get chatActionFailed => '操作未确认，请刷新后检查';

  @override
  String get chatTime => '显示发送时间';

  @override
  String get chatPinned => '显示置顶公告';

  @override
  String get chatCompact => '紧凑排列消息';

  @override
  String get chatEnter => '按回车发送';

  @override
  String get chatRoomHelp => '公开消息对聊天室成员可见。请勿发送密码、验证码或联系方式。';

  @override
  String get pageTabs => '页面栏目';

  @override
  String get pageTabHelp => '调整栏目顺序，至少保留一项。隐藏默认栏目后会打开第一项。';

  @override
  String get timelineTabs => '动态栏目';

  @override
  String get exploreTabs => '发现栏目';

  @override
  String get searchTabs => '搜索分类';

  @override
  String get messagesTabs => '消息栏目';

  @override
  String get authorTabs => '个人空间作品栏目';

  @override
  String get studioTabs => '创作中心栏目';

  @override
  String collectionTabs(String name) {
    return '$name栏目';
  }

  @override
  String get hiddenWorks => '当前显示的栏目中没有公开作品';

  @override
  String get editTabs => '编辑栏目';

  @override
  String get reportContent => '举报';

  @override
  String get reportTarget => '举报对象';

  @override
  String get reportTip => '请说明具体问题，避免填写联系方式等隐私信息。提交后由平台处理。';

  @override
  String get reportReason => '举报原因';

  @override
  String get reportSend => '提交举报';

  @override
  String get reportDone => '举报已提交给平台';

  @override
  String get reportFailed => '未确认提交成功，已保留填写内容';

  @override
  String get reportVideo => '视频';

  @override
  String get reportPost => '动态';

  @override
  String get reportVideoComment => '视频评论';

  @override
  String get reportPostComment => '动态评论';

  @override
  String get reportAvatar => '头像';

  @override
  String get reportHorizontal => '横版封面';

  @override
  String get reportVertical => '竖版封面';

  @override
  String get reportMedia => '素材';

  @override
  String get siteBlocks => '主站黑名单';

  @override
  String get siteBlock => '主站拉黑';

  @override
  String get siteUnblock => '解除主站拉黑';

  @override
  String get siteBlocksHelp => '同步到 OTTOhub 账号。聊天室屏蔽和本机视频过滤单独管理。';

  @override
  String get siteNoBlocks => '主站黑名单为空';

  @override
  String get siteActions => '用户安全选项';

  @override
  String get siteBlockFailed => '主站操作未确认，请稍后检查黑名单';

  @override
  String get editProfile => '编辑个人资料';

  @override
  String get profileName => '昵称';

  @override
  String get profileBio => '个人简介';

  @override
  String get profilePublic => '昵称和简介会显示在你的公开个人空间。';

  @override
  String get profileImages => '头像与空间封面';

  @override
  String get profileImagesHelp => '更换头像、横版封面或竖版封面';

  @override
  String get profileImageReviewHelp => '横版封面用于较宽的布局，竖版用于较窄的布局。图片提交后可能需要审核才会公开显示。';

  @override
  String profileImagePreview(String name) {
    return '$name预览';
  }

  @override
  String get profileImageSubmit => '提交图片';

  @override
  String profileImageSubmitted(String name) {
    return '$name已提交，公开展示以审核结果为准。';
  }

  @override
  String get profileImageTooLarge => '请选择不超过 10 MB 的图片。';

  @override
  String get profileImagePickFailed => '无法读取图片，请换一张重试。';

  @override
  String profileImageUploadFailed(String issue) {
    return '未能确认图片已提交。$issue';
  }

  @override
  String get profileSaved => '个人资料已更新';

  @override
  String get profileError => '资料未确认保存，请检查内容后重试';

  @override
  String get profileSaveConfirm => '将这些修改保存到 OTTOhub？';

  @override
  String get profileDiscard => '放弃本次资料修改？';

  @override
  String get profileLeave => '放弃修改';

  @override
  String get privacyCenter => '隐私与社区安全';

  @override
  String get privacyEntryHint => '数据使用、清理记录、服务条款、审核规范与账号注销';

  @override
  String get clientNotice => 'Sekiya 数据使用说明';

  @override
  String get clientIndependent =>
      'Sekiya 是第三方客户端。浏览时会向 OTTOhub、图片和音视频服务请求内容，服务方可接收 IP 地址和请求的内容标识。搜索词会发给搜索服务。';

  @override
  String get clientAccounts =>
      '登录信息会发给所选站点。选择记住登录时，登录凭据保存在系统安全存储中。客户端不保存密码。主站和 otoo.live 的登录分别管理，退出其中一个不会退出另一个。';

  @override
  String get clientLocal => '设置保存在设备上。观看进度、搜索历史、稍后再看、过滤规则和下载按账号区分。退出后这些本机数据仍会保留。登录后播放进度也可同步到主站。';

  @override
  String get clientCommunity =>
      '发布的动态、评论、弹幕和聊天室发言可能公开。进入聊天室会用主站登录凭据换取聊天会话。私信和举报发送给平台。未发送的聊天草稿只放在内存中。选择上传的文件会发给平台或其存储服务。';

  @override
  String get clientOther =>
      '直播由 otoo.live 和对应播放线路提供。分享会把所选内容交给系统分享功能，复制会写入剪贴板。无痕模式会暂停记录搜索和播放进度，仍会向服务方请求内容。';

  @override
  String get localData => '管理本机数据';

  @override
  String get localDataHelp => '仅影响当前账号的本机记录。云端数据、下载文件和稍后再看分别管理。';

  @override
  String get accountRights => '账号资料与注销';

  @override
  String get accountRightsHelp =>
      '要申请注销 OTTOhub 账号，请在官方客户端的反馈入口联系平台，具体以最新隐私政策为准。退出登录或清空本机记录都不会注销账号。直播账号请单独联系 otoo.live。';

  @override
  String get communityHelp => '举报与屏蔽';

  @override
  String get communityHelpText =>
      '在视频、动态、评论或素材上选择举报。通过个人空间右上角菜单可拉黑用户或举报头像和封面。聊天室里点按消息可屏蔽发言人。对于没有举报入口的内容，请在官方客户端反馈并说明内容编号。';

  @override
  String get platformDocuments => 'OTTOhub 服务文件';

  @override
  String get siteChangeBlock => '主站拉黑或解除拉黑';

  @override
  String get bulletReports => '举报弹幕';

  @override
  String get bulletReportHint => '选择要举报的弹幕';

  @override
  String levelPoints(int count) {
    return '$count 经验';
  }

  @override
  String nextLevel(int count) {
    return '还差 $count 经验升级';
  }

  @override
  String get creatorFilter => '选择 UP 主';

  @override
  String get moreCreators => '更多 UP 主';

  @override
  String get creatorEmpty => '这位 UP 主还没有动态';

  @override
  String get creatorRetry => '重新加载 UP 主';

  @override
  String get mdHeading => '二级标题';

  @override
  String get mdBold => '粗体';

  @override
  String get mdItalic => '斜体';

  @override
  String get mdStrike => '删除线';

  @override
  String get mdQuote => '引用段落';

  @override
  String get mdList => '无序列表';

  @override
  String get mdOrdered => '有序列表';

  @override
  String get mdCode => '行内代码';

  @override
  String get mdBlock => '代码块';

  @override
  String get mdLink => '插入链接';

  @override
  String get mdUndo => '撤销编辑';

  @override
  String get mdRedo => '重做编辑';

  @override
  String get preloadPage => '预测性加载';

  @override
  String get preloadPageHelp => '按滚动速度为公开列表预加载下一页，可能增加流量消耗。无痕浏览时停用。';

  @override
  String get messageBadge => '消息入口角标';

  @override
  String get badgeDot => '红点';

  @override
  String get badgeNumber => '未读数量';

  @override
  String get splitLine => '显示分栏分割线';

  @override
  String get splitLineHelp => '关闭后只保留拖动手柄，双击手柄可恢复默认比例';

  @override
  String get videoAutoplayHelp => '打开视频详情或离线视频时自动播放';

  @override
  String get liveAutoplay => '进入直播间自动播放';

  @override
  String get switchAccount => '切换账号';

  @override
  String get addAccount => '添加账号';

  @override
  String get currentAccount => '当前账号';

  @override
  String get removeAccount => '移除账号';

  @override
  String get removeAccountHelp => '移除此设备上的登录信息，仍会保留该账号的本地记录。';

  @override
  String get accountSwitchHelp => '勾选「保持登录」的 OTTOhub 账号可以直接切换。';

  @override
  String get temporaryAccount => '当前账号未保持登录，切换后需要重新登录。';

  @override
  String get mainExpired => '账号登录已过期，请重新登录';

  @override
  String get relations => '关注与粉丝';

  @override
  String get noFollowingUsers => '还没有关注任何人';

  @override
  String get noFans => '还没有粉丝';

  @override
  String get noRelationAccess => '该列表暂不可见';

  @override
  String get firstSetup => '初始设置';

  @override
  String get welcomeTitle => '欢迎使用 Sekiya';

  @override
  String get welcomeHelp => '先选一种顺眼的语言和外观，随时可以在设置里调整。';

  @override
  String get welcomePlay => '想怎么开始播放？';

  @override
  String get welcomePlayHelp => '分别设置视频和直播，顺便选好消息提醒。';

  @override
  String get welcomeAccount => '登录或先逛逛';

  @override
  String get welcomeAccountHelp => '登录 OTTOhub 可查看关注动态、私信和云端收藏；登录 otoo.live 可参与直播聊天。也可以先以游客身份开始使用。';

  @override
  String get welcomeSkip => '跳过';

  @override
  String get welcomeNext => '下一步';

  @override
  String get welcomeDone => '开始使用';

  @override
  String get exportVideo => '导出视频';

  @override
  String get exportComplete => '视频已导出';

  @override
  String get exportFailed => '导出失败，请检查文件和保存位置';

  @override
  String get exportBusy => '正在导出';

  @override
  String get notificationsUnread => '有未读消息';

  @override
  String get markAllRead => '全部已读';
}
