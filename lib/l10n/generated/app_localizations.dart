import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:material_ui/material_ui.dart' show GlobalMaterialLocalizations;
import 'package:intl/intl.dart' as intl;

import 'app_localizations_en.dart';
import 'app_localizations_zh.dart';

// ignore_for_file: type=lint

/// Callers can lookup localized strings with an instance of AppLocalizations
/// returned by `AppLocalizations.of(context)`.
///
/// Applications need to include `AppLocalizations.delegate()` in their app's
/// `localizationDelegates` list, and the locales they support in the app's
/// `supportedLocales` list. For example:
///
/// ```dart
/// import 'generated/app_localizations.dart';
///
/// return MaterialApp(
///   localizationsDelegates: AppLocalizations.localizationsDelegates,
///   supportedLocales: AppLocalizations.supportedLocales,
///   home: MyApplicationHome(),
/// );
/// ```
///
/// ## Update pubspec.yaml
///
/// Please make sure to update your pubspec.yaml to include the following
/// packages:
///
/// ```yaml
/// dependencies:
///   # Internationalization support.
///   flutter_localizations:
///     sdk: flutter
///   intl: any # Use the pinned version from flutter_localizations
///
///   # Rest of dependencies
/// ```
///
/// ## iOS Applications
///
/// iOS applications define key application metadata, including supported
/// locales, in an Info.plist file that is built into the application bundle.
/// To configure the locales supported by your app, you’ll need to edit this
/// file.
///
/// First, open your project’s ios/Runner.xcworkspace Xcode workspace file.
/// Then, in the Project Navigator, open the Info.plist file under the Runner
/// project’s Runner folder.
///
/// Next, select the Information Property List item, select Add Item from the
/// Editor menu, then select Localizations from the pop-up menu.
///
/// Select and expand the newly-created Localizations item then, for each
/// locale your application supports, add a new item and select the locale
/// you wish to add from the pop-up menu in the Value field. This list should
/// be consistent with the languages listed in the AppLocalizations.supportedLocales
/// property.
abstract class AppLocalizations {
  AppLocalizations(String locale) : localeName = intl.Intl.canonicalizedLocale(locale.toString());

  final String localeName;

  static AppLocalizations? of(BuildContext context) {
    return Localizations.of<AppLocalizations>(context, AppLocalizations);
  }

  static const LocalizationsDelegate<AppLocalizations> delegate = _AppLocalizationsDelegate();

  /// A list of this localizations delegate along with the default localizations
  /// delegates.
  ///
  /// Returns a list of localizations delegates containing this delegate along with
  /// GlobalMaterialLocalizations.delegates.
  ///
  /// Additional delegates can be added by appending to this list in
  /// MaterialApp. This list does not have to be used at all if a custom list
  /// of delegates is preferred or required.
  static const List<LocalizationsDelegate<dynamic>> localizationsDelegates =
      <LocalizationsDelegate<dynamic>>[delegate, ...GlobalMaterialLocalizations.delegates];

  /// A list of this localizations delegate's supported locales.
  static const List<Locale> supportedLocales = <Locale>[Locale('zh'), Locale('en')];

  /// No description provided for @errorLog.
  ///
  /// In zh, this message translates to:
  /// **'错误日志'**
  String get errorLog;

  /// No description provided for @errorLogHint.
  ///
  /// In zh, this message translates to:
  /// **'仅在本机保留最近 100 条错误，不自动上传。日志不包含账号、请求内容或完整链接。'**
  String get errorLogHint;

  /// No description provided for @recordErrors.
  ///
  /// In zh, this message translates to:
  /// **'记录错误'**
  String get recordErrors;

  /// No description provided for @emptyErrors.
  ///
  /// In zh, this message translates to:
  /// **'暂无错误记录'**
  String get emptyErrors;

  /// No description provided for @clearErrorsQuestion.
  ///
  /// In zh, this message translates to:
  /// **'清空本机错误日志？'**
  String get clearErrorsQuestion;

  /// No description provided for @playerControlsPreview.
  ///
  /// In zh, this message translates to:
  /// **'播放控件预览'**
  String get playerControlsPreview;

  /// No description provided for @mpvParameters.
  ///
  /// In zh, this message translates to:
  /// **'MPV 参数'**
  String get mpvParameters;

  /// No description provided for @mpvParametersHelp.
  ///
  /// In zh, this message translates to:
  /// **'下次打开媒体时生效。较大的缓冲区会占用更多内存。'**
  String get mpvParametersHelp;

  /// No description provided for @mpvVodBuffer.
  ///
  /// In zh, this message translates to:
  /// **'MPV 点播缓冲区'**
  String get mpvVodBuffer;

  /// No description provided for @mpvLiveBuffer.
  ///
  /// In zh, this message translates to:
  /// **'MPV 直播缓冲区'**
  String get mpvLiveBuffer;

  /// No description provided for @mpvNetworkTimeout.
  ///
  /// In zh, this message translates to:
  /// **'MPV 网络超时'**
  String get mpvNetworkTimeout;

  /// No description provided for @hideSensitivePosts.
  ///
  /// In zh, this message translates to:
  /// **'遮盖敏感动态并在打开时确认'**
  String get hideSensitivePosts;

  /// No description provided for @liveSessionExpired.
  ///
  /// In zh, this message translates to:
  /// **'本机登录已失效，请重新登录 otoo.live'**
  String get liveSessionExpired;

  /// No description provided for @liveUidMismatch.
  ///
  /// In zh, this message translates to:
  /// **'直播账号与主站 UID 不一致，请单独登录'**
  String get liveUidMismatch;

  /// No description provided for @sessionNotSaved.
  ///
  /// In zh, this message translates to:
  /// **'已登录，但系统无法更新安全存储'**
  String get sessionNotSaved;

  /// No description provided for @invalidLogin.
  ///
  /// In zh, this message translates to:
  /// **'登录失败，请检查账号和密码'**
  String get invalidLogin;

  /// No description provided for @serviceUnavailable.
  ///
  /// In zh, this message translates to:
  /// **'服务暂不可用，请稍后重试'**
  String get serviceUnavailable;

  /// No description provided for @missingAccountDetails.
  ///
  /// In zh, this message translates to:
  /// **'账号信息不完整，请稍后重试'**
  String get missingAccountDetails;

  /// No description provided for @liveExpired.
  ///
  /// In zh, this message translates to:
  /// **'直播登录已过期，请重新登录 otoo.live'**
  String get liveExpired;

  /// No description provided for @secureStorageUnavailable.
  ///
  /// In zh, this message translates to:
  /// **'无法访问系统安全存储'**
  String get secureStorageUnavailable;

  /// No description provided for @draft.
  ///
  /// In zh, this message translates to:
  /// **'草稿'**
  String get draft;

  /// No description provided for @sourceNotDownloadable.
  ///
  /// In zh, this message translates to:
  /// **'该线路未返回可缓存的视频文件'**
  String get sourceNotDownloadable;

  /// No description provided for @lengthUnavailable.
  ///
  /// In zh, this message translates to:
  /// **'无法校验视频长度，请切换线路'**
  String get lengthUnavailable;

  /// No description provided for @invalidSegment.
  ///
  /// In zh, this message translates to:
  /// **'视频分段信息错误，请重试或切换线路'**
  String get invalidSegment;

  /// No description provided for @noDownloadSource.
  ///
  /// In zh, this message translates to:
  /// **'此视频暂无可缓存的直连线路'**
  String get noDownloadSource;

  /// No description provided for @emptyVideo.
  ///
  /// In zh, this message translates to:
  /// **'没有收到视频数据，请重试'**
  String get emptyVideo;

  /// No description provided for @expiredVideoLink.
  ///
  /// In zh, this message translates to:
  /// **'视频地址已失效，请重试'**
  String get expiredVideoLink;

  /// No description provided for @offsetMismatch.
  ///
  /// In zh, this message translates to:
  /// **'视频分段偏移错误，请切换线路'**
  String get offsetMismatch;

  /// No description provided for @videoChanged.
  ///
  /// In zh, this message translates to:
  /// **'视频已变更，请重新缓存'**
  String get videoChanged;

  /// No description provided for @downloadIncomplete.
  ///
  /// In zh, this message translates to:
  /// **'视频未完整下载，请重试'**
  String get downloadIncomplete;

  /// No description provided for @invalidHeader.
  ///
  /// In zh, this message translates to:
  /// **'文件头无效'**
  String get invalidHeader;

  /// No description provided for @fileSizeMismatch.
  ///
  /// In zh, this message translates to:
  /// **'视频大小与服务器不一致'**
  String get fileSizeMismatch;

  /// No description provided for @officialChannel.
  ///
  /// In zh, this message translates to:
  /// **'官方频道'**
  String get officialChannel;

  /// No description provided for @media.
  ///
  /// In zh, this message translates to:
  /// **'素材'**
  String get media;

  /// No description provided for @defaultSource.
  ///
  /// In zh, this message translates to:
  /// **'默认线路'**
  String get defaultSource;

  /// No description provided for @overseasSource.
  ///
  /// In zh, this message translates to:
  /// **'海外线路'**
  String get overseasSource;

  /// No description provided for @audioOnly.
  ///
  /// In zh, this message translates to:
  /// **'仅音频'**
  String get audioOnly;

  /// No description provided for @listenToVideo.
  ///
  /// In zh, this message translates to:
  /// **'听视频'**
  String get listenToVideo;

  /// No description provided for @listenUsingVideo.
  ///
  /// In zh, this message translates to:
  /// **'仍使用原视频流'**
  String get listenUsingVideo;

  /// No description provided for @backupSource.
  ///
  /// In zh, this message translates to:
  /// **'备用线路'**
  String get backupSource;

  /// No description provided for @noImageUrl.
  ///
  /// In zh, this message translates to:
  /// **'图床未返回有效的 HTTPS 图片地址'**
  String get noImageUrl;

  /// No description provided for @none.
  ///
  /// In zh, this message translates to:
  /// **'无'**
  String get none;

  /// No description provided for @following.
  ///
  /// In zh, this message translates to:
  /// **'关注'**
  String get following;

  /// No description provided for @followers.
  ///
  /// In zh, this message translates to:
  /// **'粉丝'**
  String get followers;

  /// No description provided for @likesReceived.
  ///
  /// In zh, this message translates to:
  /// **'获赞'**
  String get likesReceived;

  /// No description provided for @play.
  ///
  /// In zh, this message translates to:
  /// **'播放'**
  String get play;

  /// No description provided for @liveRoom.
  ///
  /// In zh, this message translates to:
  /// **'直播间'**
  String get liveRoom;

  /// No description provided for @liveChat.
  ///
  /// In zh, this message translates to:
  /// **'直播聊天'**
  String get liveChat;

  /// No description provided for @liveChatHint.
  ///
  /// In zh, this message translates to:
  /// **'发到直播间…'**
  String get liveChatHint;

  /// No description provided for @liveChatUnavailable.
  ///
  /// In zh, this message translates to:
  /// **'暂时无法刷新直播聊天'**
  String get liveChatUnavailable;

  /// No description provided for @liveChatDisabled.
  ///
  /// In zh, this message translates to:
  /// **'这个房间未开放聊天'**
  String get liveChatDisabled;

  /// No description provided for @liveChatSignIn.
  ///
  /// In zh, this message translates to:
  /// **'登录 otoo.live 参与聊天'**
  String get liveChatSignIn;

  /// No description provided for @liveChatCooldown.
  ///
  /// In zh, this message translates to:
  /// **'请稍候再发送'**
  String get liveChatCooldown;

  /// No description provided for @systemPip.
  ///
  /// In zh, this message translates to:
  /// **'系统画中画'**
  String get systemPip;

  /// No description provided for @exitPip.
  ///
  /// In zh, this message translates to:
  /// **'退出画中画'**
  String get exitPip;

  /// No description provided for @resizePip.
  ///
  /// In zh, this message translates to:
  /// **'调整画中画大小'**
  String get resizePip;

  /// No description provided for @desktopAudioHelp.
  ///
  /// In zh, this message translates to:
  /// **'最小化后继续播放，可用系统媒体控件暂停或停止'**
  String get desktopAudioHelp;

  /// No description provided for @desktopPipFailed.
  ///
  /// In zh, this message translates to:
  /// **'无法调整播放窗口，请重试'**
  String get desktopPipFailed;

  /// No description provided for @systemPipFailed.
  ///
  /// In zh, this message translates to:
  /// **'无法进入画中画，请检查系统的画中画权限'**
  String get systemPipFailed;

  /// No description provided for @autoPip.
  ///
  /// In zh, this message translates to:
  /// **'返回桌面时自动画中画'**
  String get autoPip;

  /// No description provided for @autoPipHelp.
  ///
  /// In zh, this message translates to:
  /// **'播放页正在播放视频或直播时，按主页键或上滑回桌面可继续观看'**
  String get autoPipHelp;

  /// No description provided for @backgroundAudio.
  ///
  /// In zh, this message translates to:
  /// **'后台音频'**
  String get backgroundAudio;

  /// No description provided for @backgroundAudioHelp.
  ///
  /// In zh, this message translates to:
  /// **'开启后，普通视频和直播也能在切换应用或锁屏后继续播放。听视频自动支持后台播放，可用系统媒体控件暂停或停止。'**
  String get backgroundAudioHelp;

  /// No description provided for @backgroundAudioFailed.
  ///
  /// In zh, this message translates to:
  /// **'无法启动后台音频，离开应用时将暂停'**
  String get backgroundAudioFailed;

  /// No description provided for @notifications.
  ///
  /// In zh, this message translates to:
  /// **'系统消息'**
  String get notifications;

  /// No description provided for @siteChat.
  ///
  /// In zh, this message translates to:
  /// **'全站聊天'**
  String get siteChat;

  /// No description provided for @moderationLog.
  ///
  /// In zh, this message translates to:
  /// **'审核日志'**
  String get moderationLog;

  /// No description provided for @staffInvites.
  ///
  /// In zh, this message translates to:
  /// **'参演邀请'**
  String get staffInvites;

  /// No description provided for @noModerationLogs.
  ///
  /// In zh, this message translates to:
  /// **'暂无审核记录'**
  String get noModerationLogs;

  /// No description provided for @noStaffInvites.
  ///
  /// In zh, this message translates to:
  /// **'暂无参演邀请'**
  String get noStaffInvites;

  /// No description provided for @auditReported.
  ///
  /// In zh, this message translates to:
  /// **'举报'**
  String get auditReported;

  /// No description provided for @auditAppealed.
  ///
  /// In zh, this message translates to:
  /// **'申诉'**
  String get auditAppealed;

  /// No description provided for @auditAvatar.
  ///
  /// In zh, this message translates to:
  /// **'头像'**
  String get auditAvatar;

  /// No description provided for @loginExpired.
  ///
  /// In zh, this message translates to:
  /// **'需要重新登录，请到「我的」检查账号'**
  String get loginExpired;

  /// No description provided for @forbidden.
  ///
  /// In zh, this message translates to:
  /// **'当前账号没有访问权限'**
  String get forbidden;

  /// No description provided for @contentUnavailable.
  ///
  /// In zh, this message translates to:
  /// **'内容已移除或暂不可用'**
  String get contentUnavailable;

  /// No description provided for @tooManyRequests.
  ///
  /// In zh, this message translates to:
  /// **'请求太频繁，请稍后再试'**
  String get tooManyRequests;

  /// No description provided for @requestTimedOut.
  ///
  /// In zh, this message translates to:
  /// **'连接超时，请检查网络后重试'**
  String get requestTimedOut;

  /// No description provided for @noConnection.
  ///
  /// In zh, this message translates to:
  /// **'无法连接服务器，请检查网络'**
  String get noConnection;

  /// No description provided for @invalidResponse.
  ///
  /// In zh, this message translates to:
  /// **'暂时无法解析这条内容'**
  String get invalidResponse;

  /// No description provided for @loadFailed.
  ///
  /// In zh, this message translates to:
  /// **'加载失败，请稍后重试'**
  String get loadFailed;

  /// No description provided for @skippedDownload.
  ///
  /// In zh, this message translates to:
  /// **'跳过损坏的下载记录'**
  String get skippedDownload;

  /// No description provided for @offlineFolderUnavailable.
  ///
  /// In zh, this message translates to:
  /// **'无法访问离线目录'**
  String get offlineFolderUnavailable;

  /// No description provided for @skippedPartial.
  ///
  /// In zh, this message translates to:
  /// **'跳过无效续传记录'**
  String get skippedPartial;

  /// No description provided for @segmentUnavailable.
  ///
  /// In zh, this message translates to:
  /// **'无法访问缓存片段'**
  String get segmentUnavailable;

  /// No description provided for @resumeUnavailable.
  ///
  /// In zh, this message translates to:
  /// **'无法恢复未完成的缓存'**
  String get resumeUnavailable;

  /// No description provided for @indexNotSaved.
  ///
  /// In zh, this message translates to:
  /// **'离线索引保存失败'**
  String get indexNotSaved;

  /// No description provided for @temporaryFilesFailed.
  ///
  /// In zh, this message translates to:
  /// **'无法清理临时文件，请检查存储权限'**
  String get temporaryFilesFailed;

  /// No description provided for @resumeCleanupFailed.
  ///
  /// In zh, this message translates to:
  /// **'清理已完成的续传记录失败'**
  String get resumeCleanupFailed;

  /// No description provided for @offlineSaveFailed.
  ///
  /// In zh, this message translates to:
  /// **'离线记录保存失败，请检查设备存储后重试'**
  String get offlineSaveFailed;

  /// No description provided for @offlineWriteFailed.
  ///
  /// In zh, this message translates to:
  /// **'无法写入缓存，请检查剩余空间和存储权限'**
  String get offlineWriteFailed;

  /// No description provided for @downloadTimedOut.
  ///
  /// In zh, this message translates to:
  /// **'缓存超时，请检查网络后重试'**
  String get downloadTimedOut;

  /// No description provided for @downloadInterrupted.
  ///
  /// In zh, this message translates to:
  /// **'缓存中断，请检查网络后重试'**
  String get downloadInterrupted;

  /// No description provided for @invalidDownload.
  ///
  /// In zh, this message translates to:
  /// **'无效的视频或账号信息'**
  String get invalidDownload;

  /// No description provided for @selectVideoFirst.
  ///
  /// In zh, this message translates to:
  /// **'请选择投稿视频'**
  String get selectVideoFirst;

  /// No description provided for @chooseValidDuration.
  ///
  /// In zh, this message translates to:
  /// **'视频时长应在 1 秒到 8 小时之间，请重新选择视频'**
  String get chooseValidDuration;

  /// No description provided for @selectCoverFirst.
  ///
  /// In zh, this message translates to:
  /// **'请选择视频封面'**
  String get selectCoverFirst;

  /// No description provided for @chooseCopyright.
  ///
  /// In zh, this message translates to:
  /// **'请选择版权类型'**
  String get chooseCopyright;

  /// No description provided for @damagedFile.
  ///
  /// In zh, this message translates to:
  /// **'文件为空或已损坏'**
  String get damagedFile;

  /// No description provided for @invalidImage.
  ///
  /// In zh, this message translates to:
  /// **'请选择有效的 JPG、PNG、GIF 或 WebP 图片'**
  String get invalidImage;

  /// No description provided for @invalidVideo.
  ///
  /// In zh, this message translates to:
  /// **'请选择 MP4、MOV 或 M4V 视频'**
  String get invalidVideo;

  /// No description provided for @durationLimit.
  ///
  /// In zh, this message translates to:
  /// **'视频时长应在 1 秒到 8 小时之间'**
  String get durationLimit;

  /// No description provided for @unknownDuration.
  ///
  /// In zh, this message translates to:
  /// **'无法读取视频时长，请检查文件是否完整'**
  String get unknownDuration;

  /// No description provided for @invalidUploadUrl.
  ///
  /// In zh, this message translates to:
  /// **'上传地址无效，请重试'**
  String get invalidUploadUrl;

  /// No description provided for @uploadCancelled.
  ///
  /// In zh, this message translates to:
  /// **'已取消上传'**
  String get uploadCancelled;

  /// No description provided for @accountChanged.
  ///
  /// In zh, this message translates to:
  /// **'账号已切换'**
  String get accountChanged;

  /// No description provided for @fileChanged.
  ///
  /// In zh, this message translates to:
  /// **'文件已变更，请重新选择'**
  String get fileChanged;

  /// No description provided for @missingChunkReceipt.
  ///
  /// In zh, this message translates to:
  /// **'未收到分片回执，请重试'**
  String get missingChunkReceipt;

  /// No description provided for @uploadInterrupted.
  ///
  /// In zh, this message translates to:
  /// **'上传中断，请检查网络后重试'**
  String get uploadInterrupted;

  /// No description provided for @live.
  ///
  /// In zh, this message translates to:
  /// **'直播'**
  String get live;

  /// No description provided for @recommended.
  ///
  /// In zh, this message translates to:
  /// **'推荐'**
  String get recommended;

  /// No description provided for @popular.
  ///
  /// In zh, this message translates to:
  /// **'热门'**
  String get popular;

  /// No description provided for @latest.
  ///
  /// In zh, this message translates to:
  /// **'最新'**
  String get latest;

  /// No description provided for @sections.
  ///
  /// In zh, this message translates to:
  /// **'分区'**
  String get sections;

  /// No description provided for @allPosts.
  ///
  /// In zh, this message translates to:
  /// **'全站'**
  String get allPosts;

  /// No description provided for @illustrations.
  ///
  /// In zh, this message translates to:
  /// **'静画'**
  String get illustrations;

  /// No description provided for @channels.
  ///
  /// In zh, this message translates to:
  /// **'频道'**
  String get channels;

  /// No description provided for @mediaLibrary.
  ///
  /// In zh, this message translates to:
  /// **'素材库'**
  String get mediaLibrary;

  /// No description provided for @chatRoom.
  ///
  /// In zh, this message translates to:
  /// **'聊天室'**
  String get chatRoom;

  /// No description provided for @videos.
  ///
  /// In zh, this message translates to:
  /// **'视频'**
  String get videos;

  /// No description provided for @posts.
  ///
  /// In zh, this message translates to:
  /// **'动态'**
  String get posts;

  /// No description provided for @users.
  ///
  /// In zh, this message translates to:
  /// **'用户'**
  String get users;

  /// No description provided for @channelItems.
  ///
  /// In zh, this message translates to:
  /// **'频道内容'**
  String get channelItems;

  /// No description provided for @uploads.
  ///
  /// In zh, this message translates to:
  /// **'投稿'**
  String get uploads;

  /// No description provided for @relatedVideos.
  ///
  /// In zh, this message translates to:
  /// **'相关推荐'**
  String get relatedVideos;

  /// No description provided for @comments.
  ///
  /// In zh, this message translates to:
  /// **'评论'**
  String get comments;

  /// No description provided for @favorites.
  ///
  /// In zh, this message translates to:
  /// **'我的收藏'**
  String get favorites;

  /// No description provided for @cloudHistory.
  ///
  /// In zh, this message translates to:
  /// **'云端历史'**
  String get cloudHistory;

  /// No description provided for @inbox.
  ///
  /// In zh, this message translates to:
  /// **'私信'**
  String get inbox;

  /// No description provided for @replies.
  ///
  /// In zh, this message translates to:
  /// **'评论我的'**
  String get replies;

  /// No description provided for @mentions.
  ///
  /// In zh, this message translates to:
  /// **'@我的'**
  String get mentions;

  /// No description provided for @manageVideos.
  ///
  /// In zh, this message translates to:
  /// **'视频管理'**
  String get manageVideos;

  /// No description provided for @managePosts.
  ///
  /// In zh, this message translates to:
  /// **'动态管理'**
  String get managePosts;

  /// No description provided for @manageArt.
  ///
  /// In zh, this message translates to:
  /// **'静画管理'**
  String get manageArt;

  /// No description provided for @manageMedia.
  ///
  /// In zh, this message translates to:
  /// **'素材管理'**
  String get manageMedia;

  /// No description provided for @myChannels.
  ///
  /// In zh, this message translates to:
  /// **'我的频道'**
  String get myChannels;

  /// No description provided for @imagePlaceholder.
  ///
  /// In zh, this message translates to:
  /// **'[图片]'**
  String get imagePlaceholder;

  /// No description provided for @unlike.
  ///
  /// In zh, this message translates to:
  /// **'取消点赞'**
  String get unlike;

  /// No description provided for @like.
  ///
  /// In zh, this message translates to:
  /// **'点赞'**
  String get like;

  /// No description provided for @removeFavorite.
  ///
  /// In zh, this message translates to:
  /// **'取消收藏'**
  String get removeFavorite;

  /// No description provided for @favorite.
  ///
  /// In zh, this message translates to:
  /// **'收藏'**
  String get favorite;

  /// No description provided for @share.
  ///
  /// In zh, this message translates to:
  /// **'分享'**
  String get share;

  /// No description provided for @back.
  ///
  /// In zh, this message translates to:
  /// **'返回'**
  String get back;

  /// No description provided for @backHome.
  ///
  /// In zh, this message translates to:
  /// **'返回主页'**
  String get backHome;

  /// No description provided for @sendBullet.
  ///
  /// In zh, this message translates to:
  /// **'发弹幕'**
  String get sendBullet;

  /// No description provided for @hideBullets.
  ///
  /// In zh, this message translates to:
  /// **'关闭弹幕'**
  String get hideBullets;

  /// No description provided for @enableBullets.
  ///
  /// In zh, this message translates to:
  /// **'开启弹幕'**
  String get enableBullets;

  /// No description provided for @bulletSettings.
  ///
  /// In zh, this message translates to:
  /// **'弹幕设置'**
  String get bulletSettings;

  /// No description provided for @playbackOptions.
  ///
  /// In zh, this message translates to:
  /// **'播放选项'**
  String get playbackOptions;

  /// No description provided for @playAgain.
  ///
  /// In zh, this message translates to:
  /// **'重新播放'**
  String get playAgain;

  /// No description provided for @resume.
  ///
  /// In zh, this message translates to:
  /// **'继续播放'**
  String get resume;

  /// No description provided for @pause.
  ///
  /// In zh, this message translates to:
  /// **'暂停'**
  String get pause;

  /// No description provided for @replay.
  ///
  /// In zh, this message translates to:
  /// **'重播'**
  String get replay;

  /// No description provided for @liveNow.
  ///
  /// In zh, this message translates to:
  /// **'直播中'**
  String get liveNow;

  /// No description provided for @unmute.
  ///
  /// In zh, this message translates to:
  /// **'取消静音'**
  String get unmute;

  /// No description provided for @mute.
  ///
  /// In zh, this message translates to:
  /// **'静音'**
  String get mute;

  /// No description provided for @aspectRatio.
  ///
  /// In zh, this message translates to:
  /// **'画面比例'**
  String get aspectRatio;

  /// No description provided for @playbackSpeed.
  ///
  /// In zh, this message translates to:
  /// **'播放速度'**
  String get playbackSpeed;

  /// No description provided for @playbackSource.
  ///
  /// In zh, this message translates to:
  /// **'播放线路'**
  String get playbackSource;

  /// No description provided for @exitFullscreen.
  ///
  /// In zh, this message translates to:
  /// **'退出全屏'**
  String get exitFullscreen;

  /// No description provided for @fullscreen.
  ///
  /// In zh, this message translates to:
  /// **'全屏'**
  String get fullscreen;

  /// No description provided for @directionPad.
  ///
  /// In zh, this message translates to:
  /// **'方向键'**
  String get directionPad;

  /// No description provided for @select.
  ///
  /// In zh, this message translates to:
  /// **'选择'**
  String get select;

  /// No description provided for @ok.
  ///
  /// In zh, this message translates to:
  /// **'确定'**
  String get ok;

  /// No description provided for @activate.
  ///
  /// In zh, this message translates to:
  /// **'操作'**
  String get activate;

  /// No description provided for @backToVideo.
  ///
  /// In zh, this message translates to:
  /// **'回到画面'**
  String get backToVideo;

  /// No description provided for @selectControls.
  ///
  /// In zh, this message translates to:
  /// **'选择控件'**
  String get selectControls;

  /// No description provided for @unplayable.
  ///
  /// In zh, this message translates to:
  /// **'媒体无法播放'**
  String get unplayable;

  /// No description provided for @mediaFailed.
  ///
  /// In zh, this message translates to:
  /// **'媒体加载失败'**
  String get mediaFailed;

  /// No description provided for @notLive.
  ///
  /// In zh, this message translates to:
  /// **'暂未开播'**
  String get notLive;

  /// No description provided for @removeSaved.
  ///
  /// In zh, this message translates to:
  /// **'移出稍后再看'**
  String get removeSaved;

  /// No description provided for @saveForLater.
  ///
  /// In zh, this message translates to:
  /// **'加入稍后再看'**
  String get saveForLater;

  /// No description provided for @otherStreams.
  ///
  /// In zh, this message translates to:
  /// **'其他直播'**
  String get otherStreams;

  /// No description provided for @started.
  ///
  /// In zh, this message translates to:
  /// **'开播'**
  String get started;

  /// No description provided for @lastStream.
  ///
  /// In zh, this message translates to:
  /// **'上次开播'**
  String get lastStream;

  /// No description provided for @closeMini.
  ///
  /// In zh, this message translates to:
  /// **'关闭小窗'**
  String get closeMini;

  /// No description provided for @restorePlayer.
  ///
  /// In zh, this message translates to:
  /// **'恢复播放页'**
  String get restorePlayer;

  /// No description provided for @closePanel.
  ///
  /// In zh, this message translates to:
  /// **'关闭面板'**
  String get closePanel;

  /// No description provided for @showBullets.
  ///
  /// In zh, this message translates to:
  /// **'显示弹幕'**
  String get showBullets;

  /// No description provided for @bulletArea.
  ///
  /// In zh, this message translates to:
  /// **'显示区域'**
  String get bulletArea;

  /// No description provided for @opacity.
  ///
  /// In zh, this message translates to:
  /// **'不透明度'**
  String get opacity;

  /// No description provided for @bulletSize.
  ///
  /// In zh, this message translates to:
  /// **'弹幕字号'**
  String get bulletSize;

  /// No description provided for @moreSettings.
  ///
  /// In zh, this message translates to:
  /// **'更多设置'**
  String get moreSettings;

  /// No description provided for @playerVolume.
  ///
  /// In zh, this message translates to:
  /// **'播放器音量'**
  String get playerVolume;

  /// No description provided for @fitInside.
  ///
  /// In zh, this message translates to:
  /// **'适应'**
  String get fitInside;

  /// No description provided for @cropFill.
  ///
  /// In zh, this message translates to:
  /// **'裁剪铺满'**
  String get cropFill;

  /// No description provided for @stretch.
  ///
  /// In zh, this message translates to:
  /// **'拉伸'**
  String get stretch;

  /// No description provided for @reload.
  ///
  /// In zh, this message translates to:
  /// **'重新加载'**
  String get reload;

  /// No description provided for @downloads.
  ///
  /// In zh, this message translates to:
  /// **'离线缓存'**
  String get downloads;

  /// No description provided for @streamOffline.
  ///
  /// In zh, this message translates to:
  /// **'主播暂未开播'**
  String get streamOffline;

  /// No description provided for @noSource.
  ///
  /// In zh, this message translates to:
  /// **'没有可用的播放地址'**
  String get noSource;

  /// No description provided for @bulletsUnavailable.
  ///
  /// In zh, this message translates to:
  /// **'弹幕暂时不可用'**
  String get bulletsUnavailable;

  /// No description provided for @playerTimeout.
  ///
  /// In zh, this message translates to:
  /// **'播放器初始化超时'**
  String get playerTimeout;

  /// No description provided for @playerFailed.
  ///
  /// In zh, this message translates to:
  /// **'播放初始化失败'**
  String get playerFailed;

  /// No description provided for @localFailed.
  ///
  /// In zh, this message translates to:
  /// **'离线文件无法播放，可尝试在线播放'**
  String get localFailed;

  /// No description provided for @playbackFailed.
  ///
  /// In zh, this message translates to:
  /// **'播放失败，请重试或切换线路'**
  String get playbackFailed;

  /// No description provided for @liveInterrupted.
  ///
  /// In zh, this message translates to:
  /// **'直播连接中断'**
  String get liveInterrupted;

  /// No description provided for @videoInterrupted.
  ///
  /// In zh, this message translates to:
  /// **'视频播放中断'**
  String get videoInterrupted;

  /// No description provided for @stalled.
  ///
  /// In zh, this message translates to:
  /// **'视频长时间未响应，请重试或切换线路'**
  String get stalled;

  /// No description provided for @videoRetry.
  ///
  /// In zh, this message translates to:
  /// **'视频播放中断，请重试'**
  String get videoRetry;

  /// No description provided for @progressLocal.
  ///
  /// In zh, this message translates to:
  /// **'已保存本机进度，云端同步失败'**
  String get progressLocal;

  /// No description provided for @toggleFailed.
  ///
  /// In zh, this message translates to:
  /// **'无法切换播放状态'**
  String get toggleFailed;

  /// No description provided for @rateUnsupported.
  ///
  /// In zh, this message translates to:
  /// **'此设备不支持该倍速'**
  String get rateUnsupported;

  /// No description provided for @volumeFailed.
  ///
  /// In zh, this message translates to:
  /// **'无法调节音量'**
  String get volumeFailed;

  /// No description provided for @seekFailed.
  ///
  /// In zh, this message translates to:
  /// **'无法跳转到该位置'**
  String get seekFailed;

  /// No description provided for @captureUnavailable.
  ///
  /// In zh, this message translates to:
  /// **'当前画面无法截图'**
  String get captureUnavailable;

  /// No description provided for @captureSaved.
  ///
  /// In zh, this message translates to:
  /// **'截图已保存'**
  String get captureSaved;

  /// No description provided for @captureFailed.
  ///
  /// In zh, this message translates to:
  /// **'截图未保存，请重试'**
  String get captureFailed;

  /// No description provided for @fastForward.
  ///
  /// In zh, this message translates to:
  /// **'快进'**
  String get fastForward;

  /// No description provided for @rewind.
  ///
  /// In zh, this message translates to:
  /// **'快退'**
  String get rewind;

  /// No description provided for @unlock.
  ///
  /// In zh, this message translates to:
  /// **'解锁'**
  String get unlock;

  /// No description provided for @lock.
  ///
  /// In zh, this message translates to:
  /// **'锁定'**
  String get lock;

  /// No description provided for @screenshot.
  ///
  /// In zh, this message translates to:
  /// **'截图'**
  String get screenshot;

  /// No description provided for @fragmentUnavailable.
  ///
  /// In zh, this message translates to:
  /// **'暂时无法读取片段'**
  String get fragmentUnavailable;

  /// No description provided for @useVolumeKeys.
  ///
  /// In zh, this message translates to:
  /// **'请使用设备音量键'**
  String get useVolumeKeys;

  /// No description provided for @mediaVolume.
  ///
  /// In zh, this message translates to:
  /// **'媒体音量'**
  String get mediaVolume;

  /// No description provided for @volume.
  ///
  /// In zh, this message translates to:
  /// **'音量'**
  String get volume;

  /// No description provided for @description.
  ///
  /// In zh, this message translates to:
  /// **'简介'**
  String get description;

  /// No description provided for @related.
  ///
  /// In zh, this message translates to:
  /// **'相关'**
  String get related;

  /// No description provided for @bulletHint.
  ///
  /// In zh, this message translates to:
  /// **'发弹幕…'**
  String get bulletHint;

  /// No description provided for @liked.
  ///
  /// In zh, this message translates to:
  /// **'已点赞'**
  String get liked;

  /// No description provided for @favorited.
  ///
  /// In zh, this message translates to:
  /// **'已收藏'**
  String get favorited;

  /// No description provided for @added.
  ///
  /// In zh, this message translates to:
  /// **'已加入'**
  String get added;

  /// No description provided for @watchLater.
  ///
  /// In zh, this message translates to:
  /// **'稍后再看'**
  String get watchLater;

  /// No description provided for @about.
  ///
  /// In zh, this message translates to:
  /// **'关于 Sekiya'**
  String get about;

  /// No description provided for @aboutSummary.
  ///
  /// In zh, this message translates to:
  /// **'OTTOhub 与 otoo.live 第三方客户端'**
  String get aboutSummary;

  /// No description provided for @appVersion.
  ///
  /// In zh, this message translates to:
  /// **'应用版本'**
  String get appVersion;

  /// No description provided for @checkUpdates.
  ///
  /// In zh, this message translates to:
  /// **'检查更新'**
  String get checkUpdates;

  /// No description provided for @autoCheckUpdates.
  ///
  /// In zh, this message translates to:
  /// **'自动检查更新'**
  String get autoCheckUpdates;

  /// No description provided for @autoCheckUpdatesHelp.
  ///
  /// In zh, this message translates to:
  /// **'启动时向 GitHub 检查正式版，每天最多一次。无痕时暂停，下载前会询问。'**
  String get autoCheckUpdatesHelp;

  /// No description provided for @checkingUpdates.
  ///
  /// In zh, this message translates to:
  /// **'正在检查更新…'**
  String get checkingUpdates;

  /// No description provided for @noUpdates.
  ///
  /// In zh, this message translates to:
  /// **'已是最新正式版'**
  String get noUpdates;

  /// No description provided for @updateAvailable.
  ///
  /// In zh, this message translates to:
  /// **'发现新版本'**
  String get updateAvailable;

  /// No description provided for @downloadUpdate.
  ///
  /// In zh, this message translates to:
  /// **'下载更新'**
  String get downloadUpdate;

  /// No description provided for @updateLater.
  ///
  /// In zh, this message translates to:
  /// **'稍后再说'**
  String get updateLater;

  /// No description provided for @updateCheckFailed.
  ///
  /// In zh, this message translates to:
  /// **'无法检查更新，请检查网络或前往发布页确认。'**
  String get updateCheckFailed;

  /// No description provided for @updateDownloadFailed.
  ///
  /// In zh, this message translates to:
  /// **'下载未完成，请检查网络和剩余空间后重试。'**
  String get updateDownloadFailed;

  /// No description provided for @updateVerifying.
  ///
  /// In zh, this message translates to:
  /// **'正在校验安装包…'**
  String get updateVerifying;

  /// No description provided for @updateInvalid.
  ///
  /// In zh, this message translates to:
  /// **'校验未通过，已阻止安装。请重新下载或检查发布页。'**
  String get updateInvalid;

  /// No description provided for @updateReady.
  ///
  /// In zh, this message translates to:
  /// **'校验通过。安装前请保存未完成的内容，系统会再次询问。'**
  String get updateReady;

  /// No description provided for @updateInstall.
  ///
  /// In zh, this message translates to:
  /// **'安装更新'**
  String get updateInstall;

  /// No description provided for @updatePermission.
  ///
  /// In zh, this message translates to:
  /// **'请允许 Sekiya 安装未知应用，返回后再点「安装更新」。'**
  String get updatePermission;

  /// No description provided for @updateOpenSettings.
  ///
  /// In zh, this message translates to:
  /// **'前往授权'**
  String get updateOpenSettings;

  /// No description provided for @updateInstallFailed.
  ///
  /// In zh, this message translates to:
  /// **'无法打开系统安装程序或授权设置。可复制发布页链接手动更新。'**
  String get updateInstallFailed;

  /// No description provided for @copyReleasePage.
  ///
  /// In zh, this message translates to:
  /// **'复制发布页链接'**
  String get copyReleasePage;

  /// No description provided for @updateCheckingPrivacy.
  ///
  /// In zh, this message translates to:
  /// **'检查更新会连接 GitHub，不发送账号信息。自动检查可在「关于 Sekiya」关闭。安装包仅在确认后下载到应用缓存。'**
  String get updateCheckingPrivacy;

  /// No description provided for @tvEdition.
  ///
  /// In zh, this message translates to:
  /// **'电视版'**
  String get tvEdition;

  /// No description provided for @standardEdition.
  ///
  /// In zh, this message translates to:
  /// **'标准版'**
  String get standardEdition;

  /// No description provided for @versionCopied.
  ///
  /// In zh, this message translates to:
  /// **'已复制版本号'**
  String get versionCopied;

  /// No description provided for @licenses.
  ///
  /// In zh, this message translates to:
  /// **'开源许可'**
  String get licenses;

  /// No description provided for @contentSensitive.
  ///
  /// In zh, this message translates to:
  /// **'这条内容含有敏感画面'**
  String get contentSensitive;

  /// No description provided for @viewAnyway.
  ///
  /// In zh, this message translates to:
  /// **'继续查看'**
  String get viewAnyway;

  /// No description provided for @linkCopied.
  ///
  /// In zh, this message translates to:
  /// **'链接已复制'**
  String get linkCopied;

  /// No description provided for @sensitiveHidden.
  ///
  /// In zh, this message translates to:
  /// **'敏感内容已隐藏'**
  String get sensitiveHidden;

  /// No description provided for @playLinkedVideo.
  ///
  /// In zh, this message translates to:
  /// **'播放关联视频'**
  String get playLinkedVideo;

  /// No description provided for @postLoadRetry.
  ///
  /// In zh, this message translates to:
  /// **'完整动态加载失败，重试'**
  String get postLoadRetry;

  /// No description provided for @copyBody.
  ///
  /// In zh, this message translates to:
  /// **'复制正文'**
  String get copyBody;

  /// No description provided for @bodyCopied.
  ///
  /// In zh, this message translates to:
  /// **'正文已复制'**
  String get bodyCopied;

  /// No description provided for @postDetails.
  ///
  /// In zh, this message translates to:
  /// **'动态详情'**
  String get postDetails;

  /// No description provided for @mediaDetails.
  ///
  /// In zh, this message translates to:
  /// **'素材详情'**
  String get mediaDetails;

  /// No description provided for @copyMediaLink.
  ///
  /// In zh, this message translates to:
  /// **'复制素材链接'**
  String get copyMediaLink;

  /// No description provided for @mediaCopied.
  ///
  /// In zh, this message translates to:
  /// **'素材链接已复制'**
  String get mediaCopied;

  /// No description provided for @enterRoom.
  ///
  /// In zh, this message translates to:
  /// **'进入直播间'**
  String get enterRoom;

  /// No description provided for @open.
  ///
  /// In zh, this message translates to:
  /// **'打开'**
  String get open;

  /// No description provided for @addToWatchLater.
  ///
  /// In zh, this message translates to:
  /// **'添加到稍后再看'**
  String get addToWatchLater;

  /// No description provided for @copyTitle.
  ///
  /// In zh, this message translates to:
  /// **'复制标题'**
  String get copyTitle;

  /// No description provided for @titleCopied.
  ///
  /// In zh, this message translates to:
  /// **'标题已复制'**
  String get titleCopied;

  /// No description provided for @blockVideo.
  ///
  /// In zh, this message translates to:
  /// **'屏蔽此视频'**
  String get blockVideo;

  /// No description provided for @blockCreator.
  ///
  /// In zh, this message translates to:
  /// **'屏蔽这位 UP 主的视频'**
  String get blockCreator;

  /// No description provided for @blockKeyword.
  ///
  /// In zh, this message translates to:
  /// **'屏蔽标题关键词'**
  String get blockKeyword;

  /// No description provided for @moreActions.
  ///
  /// In zh, this message translates to:
  /// **'更多操作'**
  String get moreActions;

  /// No description provided for @customColor.
  ///
  /// In zh, this message translates to:
  /// **'自定义主题色'**
  String get customColor;

  /// No description provided for @fallbackColor.
  ///
  /// In zh, this message translates to:
  /// **'备用色 '**
  String get fallbackColor;

  /// No description provided for @colorValue.
  ///
  /// In zh, this message translates to:
  /// **'色值'**
  String get colorValue;

  /// No description provided for @invalidHex.
  ///
  /// In zh, this message translates to:
  /// **'输入 6 位十六进制色值'**
  String get invalidHex;

  /// No description provided for @hue.
  ///
  /// In zh, this message translates to:
  /// **'色相'**
  String get hue;

  /// No description provided for @saturation.
  ///
  /// In zh, this message translates to:
  /// **'饱和度'**
  String get saturation;

  /// No description provided for @brightness.
  ///
  /// In zh, this message translates to:
  /// **'亮度'**
  String get brightness;

  /// No description provided for @colorPreview.
  ///
  /// In zh, this message translates to:
  /// **'主题配色预览'**
  String get colorPreview;

  /// No description provided for @cancel.
  ///
  /// In zh, this message translates to:
  /// **'取消'**
  String get cancel;

  /// No description provided for @apply.
  ///
  /// In zh, this message translates to:
  /// **'应用'**
  String get apply;

  /// No description provided for @allComments.
  ///
  /// In zh, this message translates to:
  /// **'全部评论'**
  String get allComments;

  /// No description provided for @allReplies.
  ///
  /// In zh, this message translates to:
  /// **'全部回复'**
  String get allReplies;

  /// No description provided for @commentDetails.
  ///
  /// In zh, this message translates to:
  /// **'评论详情'**
  String get commentDetails;

  /// No description provided for @oldestFirst.
  ///
  /// In zh, this message translates to:
  /// **'最早优先'**
  String get oldestFirst;

  /// No description provided for @newestFirst.
  ///
  /// In zh, this message translates to:
  /// **'最新优先'**
  String get newestFirst;

  /// No description provided for @writeComment.
  ///
  /// In zh, this message translates to:
  /// **'发表评论'**
  String get writeComment;

  /// No description provided for @pinned.
  ///
  /// In zh, this message translates to:
  /// **'置顶'**
  String get pinned;

  /// No description provided for @author.
  ///
  /// In zh, this message translates to:
  /// **'作者'**
  String get author;

  /// No description provided for @me.
  ///
  /// In zh, this message translates to:
  /// **'我'**
  String get me;

  /// No description provided for @expandReplies.
  ///
  /// In zh, this message translates to:
  /// **'展开回复  ›'**
  String get expandReplies;

  /// No description provided for @reply.
  ///
  /// In zh, this message translates to:
  /// **'回复'**
  String get reply;

  /// No description provided for @copyComment.
  ///
  /// In zh, this message translates to:
  /// **'复制评论'**
  String get copyComment;

  /// No description provided for @commentCopied.
  ///
  /// In zh, this message translates to:
  /// **'评论已复制'**
  String get commentCopied;

  /// No description provided for @commentSent.
  ///
  /// In zh, this message translates to:
  /// **'评论已发送'**
  String get commentSent;

  /// No description provided for @replySent.
  ///
  /// In zh, this message translates to:
  /// **'回复已发送'**
  String get replySent;

  /// No description provided for @white.
  ///
  /// In zh, this message translates to:
  /// **'白色'**
  String get white;

  /// No description provided for @coral.
  ///
  /// In zh, this message translates to:
  /// **'珊瑚红'**
  String get coral;

  /// No description provided for @gold.
  ///
  /// In zh, this message translates to:
  /// **'金黄'**
  String get gold;

  /// No description provided for @mint.
  ///
  /// In zh, this message translates to:
  /// **'薄荷绿'**
  String get mint;

  /// No description provided for @skyBlue.
  ///
  /// In zh, this message translates to:
  /// **'天蓝'**
  String get skyBlue;

  /// No description provided for @lilac.
  ///
  /// In zh, this message translates to:
  /// **'淡紫'**
  String get lilac;

  /// No description provided for @pink.
  ///
  /// In zh, this message translates to:
  /// **'粉色'**
  String get pink;

  /// No description provided for @accountSwitched.
  ///
  /// In zh, this message translates to:
  /// **'账号已切换，请重新打开发送面板'**
  String get accountSwitched;

  /// No description provided for @videoSwitched.
  ///
  /// In zh, this message translates to:
  /// **'视频已切换，请重新打开发送面板'**
  String get videoSwitched;

  /// No description provided for @scrolling.
  ///
  /// In zh, this message translates to:
  /// **'滚动'**
  String get scrolling;

  /// No description provided for @top.
  ///
  /// In zh, this message translates to:
  /// **'顶部'**
  String get top;

  /// No description provided for @bottom.
  ///
  /// In zh, this message translates to:
  /// **'底部'**
  String get bottom;

  /// No description provided for @close.
  ///
  /// In zh, this message translates to:
  /// **'关闭'**
  String get close;

  /// No description provided for @bulletPrompt.
  ///
  /// In zh, this message translates to:
  /// **'这一刻，想说点什么？'**
  String get bulletPrompt;

  /// No description provided for @commentPrompt.
  ///
  /// In zh, this message translates to:
  /// **'写下你的评论…'**
  String get commentPrompt;

  /// No description provided for @replyPrompt.
  ///
  /// In zh, this message translates to:
  /// **'写下你的回复…'**
  String get replyPrompt;

  /// No description provided for @retry.
  ///
  /// In zh, this message translates to:
  /// **'重试'**
  String get retry;

  /// No description provided for @send.
  ///
  /// In zh, this message translates to:
  /// **'发送'**
  String get send;

  /// No description provided for @memberProfile.
  ///
  /// In zh, this message translates to:
  /// **'个人主页'**
  String get memberProfile;

  /// No description provided for @conversationUnavailable.
  ///
  /// In zh, this message translates to:
  /// **'当前会话不可用'**
  String get conversationUnavailable;

  /// No description provided for @recallQuestion.
  ///
  /// In zh, this message translates to:
  /// **'撤回这条消息？'**
  String get recallQuestion;

  /// No description provided for @confirmRecall.
  ///
  /// In zh, this message translates to:
  /// **'确认撤回'**
  String get confirmRecall;

  /// No description provided for @recallNotice.
  ///
  /// In zh, this message translates to:
  /// **'撤回后，双方都将无法在会话中看到这条消息。'**
  String get recallNotice;

  /// No description provided for @messageRecalled.
  ///
  /// In zh, this message translates to:
  /// **'消息已撤回'**
  String get messageRecalled;

  /// No description provided for @firstMessage.
  ///
  /// In zh, this message translates to:
  /// **'发一条消息，开始聊天吧'**
  String get firstMessage;

  /// No description provided for @earlierMessages.
  ///
  /// In zh, this message translates to:
  /// **'更早的消息'**
  String get earlierMessages;

  /// No description provided for @latestMessage.
  ///
  /// In zh, this message translates to:
  /// **'回到最新消息'**
  String get latestMessage;

  /// No description provided for @newChatMessages.
  ///
  /// In zh, this message translates to:
  /// **'{count} 条新消息'**
  String newChatMessages(int count);

  /// No description provided for @cancelQuote.
  ///
  /// In zh, this message translates to:
  /// **'取消引用'**
  String get cancelQuote;

  /// No description provided for @messageHint.
  ///
  /// In zh, this message translates to:
  /// **'发消息…'**
  String get messageHint;

  /// No description provided for @sendMessage.
  ///
  /// In zh, this message translates to:
  /// **'发送私信'**
  String get sendMessage;

  /// No description provided for @cover.
  ///
  /// In zh, this message translates to:
  /// **'封面'**
  String get cover;

  /// No description provided for @fileReadFailed.
  ///
  /// In zh, this message translates to:
  /// **'无法读取文件，请重新选择'**
  String get fileReadFailed;

  /// No description provided for @uploadCover.
  ///
  /// In zh, this message translates to:
  /// **'上传封面'**
  String get uploadCover;

  /// No description provided for @uploadVideo.
  ///
  /// In zh, this message translates to:
  /// **'上传视频'**
  String get uploadVideo;

  /// No description provided for @titleRequired.
  ///
  /// In zh, this message translates to:
  /// **'请填写标题'**
  String get titleRequired;

  /// No description provided for @tagLimit.
  ///
  /// In zh, this message translates to:
  /// **'最多可以添加 10 个标签'**
  String get tagLimit;

  /// No description provided for @tagRequired.
  ///
  /// In zh, this message translates to:
  /// **'请至少添加一个标签'**
  String get tagRequired;

  /// No description provided for @postRequired.
  ///
  /// In zh, this message translates to:
  /// **'请填写动态正文'**
  String get postRequired;

  /// No description provided for @videoIdRequired.
  ///
  /// In zh, this message translates to:
  /// **'请输入有效的视频 OV 号'**
  String get videoIdRequired;

  /// No description provided for @saveToCloudQuestion.
  ///
  /// In zh, this message translates to:
  /// **'保存到云端？'**
  String get saveToCloudQuestion;

  /// No description provided for @confirmSubmit.
  ///
  /// In zh, this message translates to:
  /// **'确认提交'**
  String get confirmSubmit;

  /// No description provided for @confirmSave.
  ///
  /// In zh, this message translates to:
  /// **'确认保存'**
  String get confirmSave;

  /// No description provided for @channelOnly.
  ///
  /// In zh, this message translates to:
  /// **'仅频道可见'**
  String get channelOnly;

  /// No description provided for @reviewAfterSave.
  ///
  /// In zh, this message translates to:
  /// **'保存到云端后提交审核'**
  String get reviewAfterSave;

  /// No description provided for @publishAfterSubmit.
  ///
  /// In zh, this message translates to:
  /// **'提交后将进入发布流程'**
  String get publishAfterSubmit;

  /// No description provided for @uploadDraftDescription.
  ///
  /// In zh, this message translates to:
  /// **'将上传所选文件并保存视频草稿。'**
  String get uploadDraftDescription;

  /// No description provided for @submitting.
  ///
  /// In zh, this message translates to:
  /// **'提交中'**
  String get submitting;

  /// No description provided for @saving.
  ///
  /// In zh, this message translates to:
  /// **'保存中'**
  String get saving;

  /// No description provided for @saveDraft.
  ///
  /// In zh, this message translates to:
  /// **'保存草稿'**
  String get saveDraft;

  /// No description provided for @savedToCloud.
  ///
  /// In zh, this message translates to:
  /// **'已保存到云端'**
  String get savedToCloud;

  /// No description provided for @cancelledWithDraft.
  ///
  /// In zh, this message translates to:
  /// **'上传已取消，内容已保留'**
  String get cancelledWithDraft;

  /// No description provided for @submit.
  ///
  /// In zh, this message translates to:
  /// **'提交'**
  String get submit;

  /// No description provided for @save.
  ///
  /// In zh, this message translates to:
  /// **'保存'**
  String get save;

  /// No description provided for @submitVideo.
  ///
  /// In zh, this message translates to:
  /// **'视频投稿'**
  String get submitVideo;

  /// No description provided for @postDraft.
  ///
  /// In zh, this message translates to:
  /// **'动态草稿'**
  String get postDraft;

  /// No description provided for @writePost.
  ///
  /// In zh, this message translates to:
  /// **'写动态'**
  String get writePost;

  /// No description provided for @edit.
  ///
  /// In zh, this message translates to:
  /// **'编辑'**
  String get edit;

  /// No description provided for @preview.
  ///
  /// In zh, this message translates to:
  /// **'预览'**
  String get preview;

  /// No description provided for @cancelUpload.
  ///
  /// In zh, this message translates to:
  /// **'取消上传'**
  String get cancelUpload;

  /// No description provided for @noCloudDraft.
  ///
  /// In zh, this message translates to:
  /// **'暂无云端草稿，可以从这里开始写。'**
  String get noCloudDraft;

  /// No description provided for @channelOnlySuffix.
  ///
  /// In zh, this message translates to:
  /// **' · 仅频道可见'**
  String get channelOnlySuffix;

  /// No description provided for @sensitive.
  ///
  /// In zh, this message translates to:
  /// **'包含敏感内容'**
  String get sensitive;

  /// No description provided for @noPreview.
  ///
  /// In zh, this message translates to:
  /// **'还没有预览内容'**
  String get noPreview;

  /// No description provided for @previewInstructions.
  ///
  /// In zh, this message translates to:
  /// **'切回编辑，填写标题或正文后就能在这里查看。'**
  String get previewInstructions;

  /// No description provided for @title.
  ///
  /// In zh, this message translates to:
  /// **'标题'**
  String get title;

  /// No description provided for @postBody.
  ///
  /// In zh, this message translates to:
  /// **'动态正文'**
  String get postBody;

  /// No description provided for @tags.
  ///
  /// In zh, this message translates to:
  /// **'标签'**
  String get tags;

  /// No description provided for @tagsHint.
  ///
  /// In zh, this message translates to:
  /// **'逗号分隔，最多 10 个'**
  String get tagsHint;

  /// No description provided for @linkedVideo.
  ///
  /// In zh, this message translates to:
  /// **'关联视频（可选）'**
  String get linkedVideo;

  /// No description provided for @enterOv.
  ///
  /// In zh, this message translates to:
  /// **'输入 OV 号'**
  String get enterOv;

  /// No description provided for @submitForReview.
  ///
  /// In zh, this message translates to:
  /// **'提交审核'**
  String get submitForReview;

  /// No description provided for @submitPost.
  ///
  /// In zh, this message translates to:
  /// **'提交动态'**
  String get submitPost;

  /// No description provided for @downloadResumed.
  ///
  /// In zh, this message translates to:
  /// **'已继续缓存'**
  String get downloadResumed;

  /// No description provided for @downloadQueued.
  ///
  /// In zh, this message translates to:
  /// **'已加入离线缓存'**
  String get downloadQueued;

  /// No description provided for @downloading.
  ///
  /// In zh, this message translates to:
  /// **'缓存中'**
  String get downloading;

  /// No description provided for @savingDownload.
  ///
  /// In zh, this message translates to:
  /// **'正在保存'**
  String get savingDownload;

  /// No description provided for @pauseDownload.
  ///
  /// In zh, this message translates to:
  /// **'暂停缓存'**
  String get pauseDownload;

  /// No description provided for @downloaded.
  ///
  /// In zh, this message translates to:
  /// **'已缓存'**
  String get downloaded;

  /// No description provided for @continueAction.
  ///
  /// In zh, this message translates to:
  /// **'继续'**
  String get continueAction;

  /// No description provided for @resumeDownload.
  ///
  /// In zh, this message translates to:
  /// **'继续缓存'**
  String get resumeDownload;

  /// No description provided for @download.
  ///
  /// In zh, this message translates to:
  /// **'缓存'**
  String get download;

  /// No description provided for @retryDownload.
  ///
  /// In zh, this message translates to:
  /// **'重试缓存'**
  String get retryDownload;

  /// No description provided for @paused.
  ///
  /// In zh, this message translates to:
  /// **'已暂停'**
  String get paused;

  /// No description provided for @cancelDownload.
  ///
  /// In zh, this message translates to:
  /// **'取消缓存'**
  String get cancelDownload;

  /// No description provided for @removeTask.
  ///
  /// In zh, this message translates to:
  /// **'移除缓存任务'**
  String get removeTask;

  /// No description provided for @createPost.
  ///
  /// In zh, this message translates to:
  /// **'发动态'**
  String get createPost;

  /// No description provided for @search.
  ///
  /// In zh, this message translates to:
  /// **'搜索'**
  String get search;

  /// No description provided for @noSections.
  ///
  /// In zh, this message translates to:
  /// **'暂无分区'**
  String get noSections;

  /// No description provided for @signIn.
  ///
  /// In zh, this message translates to:
  /// **'登录'**
  String get signIn;

  /// No description provided for @filteredOut.
  ///
  /// In zh, this message translates to:
  /// **'当前内容已被屏蔽'**
  String get filteredOut;

  /// No description provided for @continueLoading.
  ///
  /// In zh, this message translates to:
  /// **'继续加载'**
  String get continueLoading;

  /// No description provided for @manageFilters.
  ///
  /// In zh, this message translates to:
  /// **'管理屏蔽规则'**
  String get manageFilters;

  /// No description provided for @noFavorites.
  ///
  /// In zh, this message translates to:
  /// **'还没有收藏视频'**
  String get noFavorites;

  /// No description provided for @noLiveRooms.
  ///
  /// In zh, this message translates to:
  /// **'暂无直播间'**
  String get noLiveRooms;

  /// No description provided for @noChannelItems.
  ///
  /// In zh, this message translates to:
  /// **'这个频道还没有内容'**
  String get noChannelItems;

  /// No description provided for @noArt.
  ///
  /// In zh, this message translates to:
  /// **'暂无静画'**
  String get noArt;

  /// No description provided for @noChannels.
  ///
  /// In zh, this message translates to:
  /// **'暂无频道'**
  String get noChannels;

  /// No description provided for @noMedia.
  ///
  /// In zh, this message translates to:
  /// **'暂无素材'**
  String get noMedia;

  /// No description provided for @noFollowingUpdates.
  ///
  /// In zh, this message translates to:
  /// **'关注的作者还没有发布新内容'**
  String get noFollowingUpdates;

  /// No description provided for @noComments.
  ///
  /// In zh, this message translates to:
  /// **'还没有评论，来聊聊吧'**
  String get noComments;

  /// No description provided for @noMessages.
  ///
  /// In zh, this message translates to:
  /// **'还没有私信'**
  String get noMessages;

  /// No description provided for @noNotices.
  ///
  /// In zh, this message translates to:
  /// **'暂无系统消息'**
  String get noNotices;

  /// No description provided for @noReplies.
  ///
  /// In zh, this message translates to:
  /// **'还没有收到回复'**
  String get noReplies;

  /// No description provided for @noMentions.
  ///
  /// In zh, this message translates to:
  /// **'还没有人提到你'**
  String get noMentions;

  /// No description provided for @noContent.
  ///
  /// In zh, this message translates to:
  /// **'这里还没有内容'**
  String get noContent;

  /// No description provided for @favoritesHelp.
  ///
  /// In zh, this message translates to:
  /// **'在播放页点「收藏」，就能在这里找到视频。'**
  String get favoritesHelp;

  /// No description provided for @followingHelp.
  ///
  /// In zh, this message translates to:
  /// **'也可以去全站动态看看。'**
  String get followingHelp;

  /// No description provided for @messagesHelp.
  ///
  /// In zh, this message translates to:
  /// **'私信和系统消息会显示在此处。'**
  String get messagesHelp;

  /// No description provided for @browseAll.
  ///
  /// In zh, this message translates to:
  /// **'浏览全站'**
  String get browseAll;

  /// No description provided for @refresh.
  ///
  /// In zh, this message translates to:
  /// **'刷新'**
  String get refresh;

  /// No description provided for @all.
  ///
  /// In zh, this message translates to:
  /// **'全部'**
  String get all;

  /// No description provided for @unread.
  ///
  /// In zh, this message translates to:
  /// **'未读'**
  String get unread;

  /// No description provided for @refreshInbox.
  ///
  /// In zh, this message translates to:
  /// **'刷新私信'**
  String get refreshInbox;

  /// No description provided for @pinnedConversation.
  ///
  /// In zh, this message translates to:
  /// **'已置顶对话'**
  String get pinnedConversation;

  /// No description provided for @pinConversation.
  ///
  /// In zh, this message translates to:
  /// **'置顶对话'**
  String get pinConversation;

  /// No description provided for @unpinConversation.
  ///
  /// In zh, this message translates to:
  /// **'取消置顶'**
  String get unpinConversation;

  /// No description provided for @reportType.
  ///
  /// In zh, this message translates to:
  /// **'选择举报类型'**
  String get reportType;

  /// No description provided for @memberActions.
  ///
  /// In zh, this message translates to:
  /// **'更多选项'**
  String get memberActions;

  /// No description provided for @showAll.
  ///
  /// In zh, this message translates to:
  /// **'查看全部'**
  String get showAll;

  /// No description provided for @loadMore.
  ///
  /// In zh, this message translates to:
  /// **'加载更多'**
  String get loadMore;

  /// No description provided for @advancedSettings.
  ///
  /// In zh, this message translates to:
  /// **'高级选项'**
  String get advancedSettings;

  /// No description provided for @advancedSettingsHelp.
  ///
  /// In zh, this message translates to:
  /// **'实验性播放选项和设置重置'**
  String get advancedSettingsHelp;

  /// No description provided for @popularWeek.
  ///
  /// In zh, this message translates to:
  /// **'本周'**
  String get popularWeek;

  /// No description provided for @popularMonth.
  ///
  /// In zh, this message translates to:
  /// **'本月'**
  String get popularMonth;

  /// No description provided for @popularQuarter.
  ///
  /// In zh, this message translates to:
  /// **'本季'**
  String get popularQuarter;

  /// No description provided for @aggregateSearch.
  ///
  /// In zh, this message translates to:
  /// **'聚合搜索'**
  String get aggregateSearch;

  /// No description provided for @videoCollections.
  ///
  /// In zh, this message translates to:
  /// **'视频合集'**
  String get videoCollections;

  /// No description provided for @postCollections.
  ///
  /// In zh, this message translates to:
  /// **'动态合集'**
  String get postCollections;

  /// No description provided for @savedImages.
  ///
  /// In zh, this message translates to:
  /// **'图片收纳'**
  String get savedImages;

  /// No description provided for @stickers.
  ///
  /// In zh, this message translates to:
  /// **'表情包'**
  String get stickers;

  /// No description provided for @noSavedImages.
  ///
  /// In zh, this message translates to:
  /// **'在图片查看器的更多菜单里收藏图片'**
  String get noSavedImages;

  /// No description provided for @noStickers.
  ///
  /// In zh, this message translates to:
  /// **'在图片查看器里添加表情，发送时可复用链接'**
  String get noStickers;

  /// No description provided for @imageActions.
  ///
  /// In zh, this message translates to:
  /// **'图片选项'**
  String get imageActions;

  /// No description provided for @saveImage.
  ///
  /// In zh, this message translates to:
  /// **'收藏图片'**
  String get saveImage;

  /// No description provided for @removeImage.
  ///
  /// In zh, this message translates to:
  /// **'取消收藏图片'**
  String get removeImage;

  /// No description provided for @saveSticker.
  ///
  /// In zh, this message translates to:
  /// **'添加为表情'**
  String get saveSticker;

  /// No description provided for @removeSticker.
  ///
  /// In zh, this message translates to:
  /// **'移除表情'**
  String get removeSticker;

  /// No description provided for @imageNotReusable.
  ///
  /// In zh, this message translates to:
  /// **'这个图片链接包含临时访问参数，不能收藏或复用'**
  String get imageNotReusable;

  /// No description provided for @imageSaved.
  ///
  /// In zh, this message translates to:
  /// **'图片已导出'**
  String get imageSaved;

  /// No description provided for @imageExportFailed.
  ///
  /// In zh, this message translates to:
  /// **'导出图片失败，请重试'**
  String get imageExportFailed;

  /// No description provided for @quotedMessage.
  ///
  /// In zh, this message translates to:
  /// **'定位引用消息'**
  String get quotedMessage;

  /// No description provided for @quotedMessageUnavailable.
  ///
  /// In zh, this message translates to:
  /// **'找不到原消息，可能已撤回或尚未加载'**
  String get quotedMessageUnavailable;

  /// No description provided for @closeImage.
  ///
  /// In zh, this message translates to:
  /// **'关闭图片'**
  String get closeImage;

  /// No description provided for @previousImage.
  ///
  /// In zh, this message translates to:
  /// **'上一张'**
  String get previousImage;

  /// No description provided for @nextImage.
  ///
  /// In zh, this message translates to:
  /// **'下一张'**
  String get nextImage;

  /// No description provided for @zoomOut.
  ///
  /// In zh, this message translates to:
  /// **'缩小'**
  String get zoomOut;

  /// No description provided for @fitWindow.
  ///
  /// In zh, this message translates to:
  /// **'适应窗口'**
  String get fitWindow;

  /// No description provided for @zoomIn.
  ///
  /// In zh, this message translates to:
  /// **'放大'**
  String get zoomIn;

  /// No description provided for @retryOriginal.
  ///
  /// In zh, this message translates to:
  /// **'原图加载失败，重试'**
  String get retryOriginal;

  /// No description provided for @noImages.
  ///
  /// In zh, this message translates to:
  /// **'暂无图片'**
  String get noImages;

  /// No description provided for @artDetails.
  ///
  /// In zh, this message translates to:
  /// **'静画详情'**
  String get artDetails;

  /// No description provided for @fullscreenGallery.
  ///
  /// In zh, this message translates to:
  /// **'全屏看图'**
  String get fullscreenGallery;

  /// No description provided for @imageCache.
  ///
  /// In zh, this message translates to:
  /// **'图片缓存'**
  String get imageCache;

  /// No description provided for @diskImageCache.
  ///
  /// In zh, this message translates to:
  /// **'磁盘缓存'**
  String get diskImageCache;

  /// No description provided for @diskImageCacheHelp.
  ///
  /// In zh, this message translates to:
  /// **'将网络图片保存在设备上，重复查看时可直接读取。'**
  String get diskImageCacheHelp;

  /// No description provided for @imageMemoryLimit.
  ///
  /// In zh, this message translates to:
  /// **'内存缓存上限'**
  String get imageMemoryLimit;

  /// No description provided for @reloadOriginal.
  ///
  /// In zh, this message translates to:
  /// **'原图加载失败，重新加载'**
  String get reloadOriginal;

  /// No description provided for @viewImage.
  ///
  /// In zh, this message translates to:
  /// **'查看图片'**
  String get viewImage;

  /// No description provided for @collapseText.
  ///
  /// In zh, this message translates to:
  /// **'收起正文'**
  String get collapseText;

  /// No description provided for @expandText.
  ///
  /// In zh, this message translates to:
  /// **'展开全文'**
  String get expandText;

  /// No description provided for @pickImage.
  ///
  /// In zh, this message translates to:
  /// **'从设备选择图片'**
  String get pickImage;

  /// No description provided for @imageHost.
  ///
  /// In zh, this message translates to:
  /// **'上传至 OTTOhub 图床 · JPG、PNG、GIF、WebP'**
  String get imageHost;

  /// No description provided for @insertImageLink.
  ///
  /// In zh, this message translates to:
  /// **'插入图片链接'**
  String get insertImageLink;

  /// No description provided for @insertHttpsImage.
  ///
  /// In zh, this message translates to:
  /// **'插入 HTTPS 图片链接'**
  String get insertHttpsImage;

  /// No description provided for @invalidImageLink.
  ///
  /// In zh, this message translates to:
  /// **'请填写有效的 HTTPS 图片链接'**
  String get invalidImageLink;

  /// No description provided for @image.
  ///
  /// In zh, this message translates to:
  /// **'图片'**
  String get image;

  /// No description provided for @imageTooLong.
  ///
  /// In zh, this message translates to:
  /// **'插入图片后会超出字数限制，请缩短正文'**
  String get imageTooLong;

  /// No description provided for @cancelImage.
  ///
  /// In zh, this message translates to:
  /// **'取消插入图片'**
  String get cancelImage;

  /// No description provided for @insertImage.
  ///
  /// In zh, this message translates to:
  /// **'插入图片'**
  String get insertImage;

  /// No description provided for @history.
  ///
  /// In zh, this message translates to:
  /// **'观看历史'**
  String get history;

  /// No description provided for @historyHelp.
  ///
  /// In zh, this message translates to:
  /// **'播放过的视频会出现在这里。'**
  String get historyHelp;

  /// No description provided for @watchLaterHelp.
  ///
  /// In zh, this message translates to:
  /// **'点视频卡片的更多操作，选择「添加到稍后再看」。'**
  String get watchLaterHelp;

  /// No description provided for @downloadHelp.
  ///
  /// In zh, this message translates to:
  /// **'在视频播放页点「缓存」，下载完成后可以离线观看。'**
  String get downloadHelp;

  /// No description provided for @clearHistoryQuestion.
  ///
  /// In zh, this message translates to:
  /// **'清空本机观看历史和进度？'**
  String get clearHistoryQuestion;

  /// No description provided for @clear.
  ///
  /// In zh, this message translates to:
  /// **'清空'**
  String get clear;

  /// No description provided for @keepCloud.
  ///
  /// In zh, this message translates to:
  /// **'云端记录会继续显示。'**
  String get keepCloud;

  /// No description provided for @removedFromSaved.
  ///
  /// In zh, this message translates to:
  /// **'已从稍后再看移除'**
  String get removedFromSaved;

  /// No description provided for @undo.
  ///
  /// In zh, this message translates to:
  /// **'撤销'**
  String get undo;

  /// No description provided for @deleteDownloadQuestion.
  ///
  /// In zh, this message translates to:
  /// **'删除这份离线缓存？'**
  String get deleteDownloadQuestion;

  /// No description provided for @delete.
  ///
  /// In zh, this message translates to:
  /// **'删除'**
  String get delete;

  /// No description provided for @deleteDownloadFailed.
  ///
  /// In zh, this message translates to:
  /// **'无法删除此缓存'**
  String get deleteDownloadFailed;

  /// No description provided for @tasksFirst.
  ///
  /// In zh, this message translates to:
  /// **'任务优先'**
  String get tasksFirst;

  /// No description provided for @recentlyWatched.
  ///
  /// In zh, this message translates to:
  /// **'最近观看'**
  String get recentlyWatched;

  /// No description provided for @recentlyAdded.
  ///
  /// In zh, this message translates to:
  /// **'最近添加'**
  String get recentlyAdded;

  /// No description provided for @longestFirst.
  ///
  /// In zh, this message translates to:
  /// **'时长从长到短'**
  String get longestFirst;

  /// No description provided for @largestFirst.
  ///
  /// In zh, this message translates to:
  /// **'文件从大到小'**
  String get largestFirst;

  /// No description provided for @finished.
  ///
  /// In zh, this message translates to:
  /// **'已看完'**
  String get finished;

  /// No description provided for @deleteDownload.
  ///
  /// In zh, this message translates to:
  /// **'删除离线缓存'**
  String get deleteDownload;

  /// No description provided for @remove.
  ///
  /// In zh, this message translates to:
  /// **'移除'**
  String get remove;

  /// No description provided for @cloudFailed.
  ///
  /// In zh, this message translates to:
  /// **'云端历史加载失败'**
  String get cloudFailed;

  /// No description provided for @privateHistory.
  ///
  /// In zh, this message translates to:
  /// **'无痕浏览已开启，观看进度不会记录在本机。'**
  String get privateHistory;

  /// No description provided for @unfinished.
  ///
  /// In zh, this message translates to:
  /// **'未完成'**
  String get unfinished;

  /// No description provided for @inProgress.
  ///
  /// In zh, this message translates to:
  /// **'未看完'**
  String get inProgress;

  /// No description provided for @sort.
  ///
  /// In zh, this message translates to:
  /// **'排序'**
  String get sort;

  /// No description provided for @cloudRetry.
  ///
  /// In zh, this message translates to:
  /// **'云端历史加载失败 · 重试'**
  String get cloudRetry;

  /// No description provided for @matches.
  ///
  /// In zh, this message translates to:
  /// **'匹配 '**
  String get matches;

  /// No description provided for @localUnit.
  ///
  /// In zh, this message translates to:
  /// **'项'**
  String get localUnit;

  /// No description provided for @noMatches.
  ///
  /// In zh, this message translates to:
  /// **'没有匹配的记录'**
  String get noMatches;

  /// No description provided for @olderHelp.
  ///
  /// In zh, this message translates to:
  /// **'可继续加载更早的记录。'**
  String get olderHelp;

  /// No description provided for @clearFilters.
  ///
  /// In zh, this message translates to:
  /// **'清除筛选'**
  String get clearFilters;

  /// No description provided for @loadEarlier.
  ///
  /// In zh, this message translates to:
  /// **'加载更早记录'**
  String get loadEarlier;

  /// No description provided for @filterHint.
  ///
  /// In zh, this message translates to:
  /// **'标题、作者或编号'**
  String get filterHint;

  /// No description provided for @clearInput.
  ///
  /// In zh, this message translates to:
  /// **'清空输入'**
  String get clearInput;

  /// No description provided for @clearLocalHistory.
  ///
  /// In zh, this message translates to:
  /// **'清空本地历史'**
  String get clearLocalHistory;

  /// No description provided for @removeLiveQuestion.
  ///
  /// In zh, this message translates to:
  /// **'移除直播账号？'**
  String get removeLiveQuestion;

  /// No description provided for @logoutLiveQuestion.
  ///
  /// In zh, this message translates to:
  /// **'退出 otoo.live？'**
  String get logoutLiveQuestion;

  /// No description provided for @removeCredentials.
  ///
  /// In zh, this message translates to:
  /// **'将删除此设备上的直播登录凭据。'**
  String get removeCredentials;

  /// No description provided for @quickLiveLogin.
  ///
  /// In zh, this message translates to:
  /// **'一键登录 otoo.live'**
  String get quickLiveLogin;

  /// No description provided for @liveLogin.
  ///
  /// In zh, this message translates to:
  /// **'登录 otoo.live'**
  String get liveLogin;

  /// No description provided for @checkingLive.
  ///
  /// In zh, this message translates to:
  /// **'正在验证直播账号…'**
  String get checkingLive;

  /// No description provided for @useSavedLive.
  ///
  /// In zh, this message translates to:
  /// **'使用本机保存的直播账号'**
  String get useSavedLive;

  /// No description provided for @useMainAccount.
  ///
  /// In zh, this message translates to:
  /// **'使用 OTTOhub 账号登录'**
  String get useMainAccount;

  /// No description provided for @liveOptions.
  ///
  /// In zh, this message translates to:
  /// **'直播账号选项'**
  String get liveOptions;

  /// No description provided for @useOtherAccount.
  ///
  /// In zh, this message translates to:
  /// **'使用其他账号'**
  String get useOtherAccount;

  /// No description provided for @removeLocalLive.
  ///
  /// In zh, this message translates to:
  /// **'移除本机直播账号'**
  String get removeLocalLive;

  /// No description provided for @retryInSettings.
  ///
  /// In zh, this message translates to:
  /// **'请在「设置 → 账号管理」中重试'**
  String get retryInSettings;

  /// No description provided for @bothSignedIn.
  ///
  /// In zh, this message translates to:
  /// **'已登录 OTTOhub 和 otoo.live'**
  String get bothSignedIn;

  /// No description provided for @accountLogin.
  ///
  /// In zh, this message translates to:
  /// **'账号登录'**
  String get accountLogin;

  /// No description provided for @liveLoginHelp.
  ///
  /// In zh, this message translates to:
  /// **'使用 OTTOhub 的 UID 或邮箱和密码登录直播平台。'**
  String get liveLoginHelp;

  /// No description provided for @loginHelp.
  ///
  /// In zh, this message translates to:
  /// **'查看关注动态、消息和云端收藏。'**
  String get loginHelp;

  /// No description provided for @enterAccount.
  ///
  /// In zh, this message translates to:
  /// **'请填写 UID 或邮箱'**
  String get enterAccount;

  /// No description provided for @accountId.
  ///
  /// In zh, this message translates to:
  /// **'UID 或邮箱'**
  String get accountId;

  /// No description provided for @enterPassword.
  ///
  /// In zh, this message translates to:
  /// **'请输入密码'**
  String get enterPassword;

  /// No description provided for @password.
  ///
  /// In zh, this message translates to:
  /// **'密码'**
  String get password;

  /// No description provided for @showPassword.
  ///
  /// In zh, this message translates to:
  /// **'显示密码'**
  String get showPassword;

  /// No description provided for @hidePassword.
  ///
  /// In zh, this message translates to:
  /// **'隐藏密码'**
  String get hidePassword;

  /// No description provided for @alsoSignInLive.
  ///
  /// In zh, this message translates to:
  /// **'同时登录 otoo.live'**
  String get alsoSignInLive;

  /// No description provided for @keepLive.
  ///
  /// In zh, this message translates to:
  /// **'直播账号已登录，将保留当前账号'**
  String get keepLive;

  /// No description provided for @replaceLive.
  ///
  /// In zh, this message translates to:
  /// **'使用同一账号和密码，成功后替换本机直播账号'**
  String get replaceLive;

  /// No description provided for @sameLogin.
  ///
  /// In zh, this message translates to:
  /// **'用同一账号和密码登录直播平台'**
  String get sameLogin;

  /// No description provided for @quickNextTime.
  ///
  /// In zh, this message translates to:
  /// **'下次一键登录'**
  String get quickNextTime;

  /// No description provided for @staySignedIn.
  ///
  /// In zh, this message translates to:
  /// **'保持登录'**
  String get staySignedIn;

  /// No description provided for @sessionOnly.
  ///
  /// In zh, this message translates to:
  /// **'仅本次有效，关闭后重新登录'**
  String get sessionOnly;

  /// No description provided for @storeBothSessions.
  ///
  /// In zh, this message translates to:
  /// **'分别保存两站凭据，不保存密码'**
  String get storeBothSessions;

  /// No description provided for @storeSession.
  ///
  /// In zh, this message translates to:
  /// **'仅保存登录凭据，不保存密码'**
  String get storeSession;

  /// No description provided for @signingInLive.
  ///
  /// In zh, this message translates to:
  /// **'正在登录 otoo.live…'**
  String get signingInLive;

  /// No description provided for @signingIn.
  ///
  /// In zh, this message translates to:
  /// **'登录中…'**
  String get signingIn;

  /// No description provided for @home.
  ///
  /// In zh, this message translates to:
  /// **'首页'**
  String get home;

  /// No description provided for @discover.
  ///
  /// In zh, this message translates to:
  /// **'发现'**
  String get discover;

  /// No description provided for @profile.
  ///
  /// In zh, this message translates to:
  /// **'我的'**
  String get profile;

  /// No description provided for @noPublicWorks.
  ///
  /// In zh, this message translates to:
  /// **'暂无公开作品'**
  String get noPublicWorks;

  /// No description provided for @profileImage.
  ///
  /// In zh, this message translates to:
  /// **'查看空间图片'**
  String get profileImage;

  /// No description provided for @copyUid.
  ///
  /// In zh, this message translates to:
  /// **'复制 UID'**
  String get copyUid;

  /// No description provided for @uidCopied.
  ///
  /// In zh, this message translates to:
  /// **'UID 已复制'**
  String get uidCopied;

  /// No description provided for @unfollow.
  ///
  /// In zh, this message translates to:
  /// **'取消关注'**
  String get unfollow;

  /// No description provided for @followed.
  ///
  /// In zh, this message translates to:
  /// **'已关注'**
  String get followed;

  /// No description provided for @followBack.
  ///
  /// In zh, this message translates to:
  /// **'回关'**
  String get followBack;

  /// No description provided for @mutual.
  ///
  /// In zh, this message translates to:
  /// **'互相关注'**
  String get mutual;

  /// No description provided for @retryFollow.
  ///
  /// In zh, this message translates to:
  /// **'重试关注状态'**
  String get retryFollow;

  /// No description provided for @unblockVideos.
  ///
  /// In zh, this message translates to:
  /// **'解除视频屏蔽'**
  String get unblockVideos;

  /// No description provided for @messageHidden.
  ///
  /// In zh, this message translates to:
  /// **'私信内容已隐藏'**
  String get messageHidden;

  /// No description provided for @read.
  ///
  /// In zh, this message translates to:
  /// **'对方已读'**
  String get read;

  /// No description provided for @sent.
  ///
  /// In zh, this message translates to:
  /// **'已发送'**
  String get sent;

  /// No description provided for @messageActions.
  ///
  /// In zh, this message translates to:
  /// **'消息操作'**
  String get messageActions;

  /// No description provided for @selectMessageText.
  ///
  /// In zh, this message translates to:
  /// **'选择文字'**
  String get selectMessageText;

  /// No description provided for @quoteReply.
  ///
  /// In zh, this message translates to:
  /// **'引用回复'**
  String get quoteReply;

  /// No description provided for @copy.
  ///
  /// In zh, this message translates to:
  /// **'复制'**
  String get copy;

  /// No description provided for @recall.
  ///
  /// In zh, this message translates to:
  /// **'撤回'**
  String get recall;

  /// No description provided for @messageCopied.
  ///
  /// In zh, this message translates to:
  /// **'消息已复制'**
  String get messageCopied;

  /// No description provided for @chooseChat.
  ///
  /// In zh, this message translates to:
  /// **'选择左侧会话查看消息'**
  String get chooseChat;

  /// No description provided for @collapse.
  ///
  /// In zh, this message translates to:
  /// **'收起'**
  String get collapse;

  /// No description provided for @expand.
  ///
  /// In zh, this message translates to:
  /// **'展开'**
  String get expand;

  /// No description provided for @restorePrevious.
  ///
  /// In zh, this message translates to:
  /// **'恢复以前保存的设置'**
  String get restorePrevious;

  /// No description provided for @homeChannels.
  ///
  /// In zh, this message translates to:
  /// **'首页频道'**
  String get homeChannels;

  /// No description provided for @homeChannelHint.
  ///
  /// In zh, this message translates to:
  /// **'点按频道设为启动页，至少保留一个。'**
  String get homeChannelHint;

  /// No description provided for @startPage.
  ///
  /// In zh, this message translates to:
  /// **'启动页'**
  String get startPage;

  /// No description provided for @loginMain.
  ///
  /// In zh, this message translates to:
  /// **'登录 OTTOhub'**
  String get loginMain;

  /// No description provided for @checkingAccount.
  ///
  /// In zh, this message translates to:
  /// **'正在验证账号…'**
  String get checkingAccount;

  /// No description provided for @guest.
  ///
  /// In zh, this message translates to:
  /// **'游客模式'**
  String get guest;

  /// No description provided for @profileTitle.
  ///
  /// In zh, this message translates to:
  /// **'个人中心'**
  String get profileTitle;

  /// No description provided for @messages.
  ///
  /// In zh, this message translates to:
  /// **'消息'**
  String get messages;

  /// No description provided for @recipientId.
  ///
  /// In zh, this message translates to:
  /// **'输入对方的 OID'**
  String get recipientId;

  /// No description provided for @startConversation.
  ///
  /// In zh, this message translates to:
  /// **'发起聊天'**
  String get startConversation;

  /// No description provided for @followingAutoReply.
  ///
  /// In zh, this message translates to:
  /// **'关注自动回复'**
  String get followingAutoReply;

  /// No description provided for @autoReplyEnabled.
  ///
  /// In zh, this message translates to:
  /// **'启用自动回复'**
  String get autoReplyEnabled;

  /// No description provided for @followingAutoReplyHint.
  ///
  /// In zh, this message translates to:
  /// **'关闭后保留内容，清空可删除。'**
  String get followingAutoReplyHint;

  /// No description provided for @switchLight.
  ///
  /// In zh, this message translates to:
  /// **'切换浅色'**
  String get switchLight;

  /// No description provided for @switchDark.
  ///
  /// In zh, this message translates to:
  /// **'切换深色'**
  String get switchDark;

  /// No description provided for @settings.
  ///
  /// In zh, this message translates to:
  /// **'设置'**
  String get settings;

  /// No description provided for @storageFailed.
  ///
  /// In zh, this message translates to:
  /// **'本地记录读写失败，请检查设备存储'**
  String get storageFailed;

  /// No description provided for @recentHistory.
  ///
  /// In zh, this message translates to:
  /// **'最近看过'**
  String get recentHistory;

  /// No description provided for @recentFavorites.
  ///
  /// In zh, this message translates to:
  /// **'最近收藏'**
  String get recentFavorites;

  /// No description provided for @studio.
  ///
  /// In zh, this message translates to:
  /// **'创作中心'**
  String get studio;

  /// No description provided for @videoFilters.
  ///
  /// In zh, this message translates to:
  /// **'视频屏蔽'**
  String get videoFilters;

  /// No description provided for @privateMode.
  ///
  /// In zh, this message translates to:
  /// **'无痕浏览'**
  String get privateMode;

  /// No description provided for @privateSummary.
  ///
  /// In zh, this message translates to:
  /// **'已暂停记录，已隐藏内容预览'**
  String get privateSummary;

  /// No description provided for @pauseRecording.
  ///
  /// In zh, this message translates to:
  /// **'暂停记录搜索和观看进度'**
  String get pauseRecording;

  /// No description provided for @showKeyboard.
  ///
  /// In zh, this message translates to:
  /// **'打开系统输入法'**
  String get showKeyboard;

  /// No description provided for @enterVideoId.
  ///
  /// In zh, this message translates to:
  /// **'输入视频号'**
  String get enterVideoId;

  /// No description provided for @searchScope.
  ///
  /// In zh, this message translates to:
  /// **'搜索范围'**
  String get searchScope;

  /// No description provided for @searchExamples.
  ///
  /// In zh, this message translates to:
  /// **'输入关键词、OV 视频号、OID 用户号或站内链接'**
  String get searchExamples;

  /// No description provided for @privateSearch.
  ///
  /// In zh, this message translates to:
  /// **'无痕浏览 · 不显示或记录搜索历史'**
  String get privateSearch;

  /// No description provided for @searchPaused.
  ///
  /// In zh, this message translates to:
  /// **'已暂停记录搜索历史'**
  String get searchPaused;

  /// No description provided for @searchHistory.
  ///
  /// In zh, this message translates to:
  /// **'搜索历史'**
  String get searchHistory;

  /// No description provided for @doneEditing.
  ///
  /// In zh, this message translates to:
  /// **'完成编辑'**
  String get doneEditing;

  /// No description provided for @editHistory.
  ///
  /// In zh, this message translates to:
  /// **'编辑搜索历史'**
  String get editHistory;

  /// No description provided for @popularArtTags.
  ///
  /// In zh, this message translates to:
  /// **'静画热门标签'**
  String get popularArtTags;

  /// No description provided for @appearance.
  ///
  /// In zh, this message translates to:
  /// **'外观'**
  String get appearance;

  /// No description provided for @settingsInterface.
  ///
  /// In zh, this message translates to:
  /// **'界面与导航'**
  String get settingsInterface;

  /// No description provided for @settingsPersonal.
  ///
  /// In zh, this message translates to:
  /// **'账号与消息'**
  String get settingsPersonal;

  /// No description provided for @settingsMedia.
  ///
  /// In zh, this message translates to:
  /// **'播放与内容'**
  String get settingsMedia;

  /// No description provided for @settingsSystem.
  ///
  /// In zh, this message translates to:
  /// **'系统'**
  String get settingsSystem;

  /// No description provided for @messageSettings.
  ///
  /// In zh, this message translates to:
  /// **'消息与聊天'**
  String get messageSettings;

  /// No description provided for @messageSettingsSummary.
  ///
  /// In zh, this message translates to:
  /// **'消息角标、私信预览和聊天室'**
  String get messageSettingsSummary;

  /// No description provided for @appearanceSummary.
  ///
  /// In zh, this message translates to:
  /// **'主题模式、配色、字体、界面语言'**
  String get appearanceSummary;

  /// No description provided for @navigation.
  ///
  /// In zh, this message translates to:
  /// **'导航与首页'**
  String get navigation;

  /// No description provided for @navigationSummary.
  ///
  /// In zh, this message translates to:
  /// **'启动页、导航顺序、底栏文字和滚动隐藏'**
  String get navigationSummary;

  /// No description provided for @motion.
  ///
  /// In zh, this message translates to:
  /// **'动效与交互'**
  String get motion;

  /// No description provided for @motionSummary.
  ///
  /// In zh, this message translates to:
  /// **'页面过渡、动画速度和轻触反馈'**
  String get motionSummary;

  /// No description provided for @accounts.
  ///
  /// In zh, this message translates to:
  /// **'账号管理'**
  String get accounts;

  /// No description provided for @accountSummary.
  ///
  /// In zh, this message translates to:
  /// **'主站账号、直播账号、自动登录'**
  String get accountSummary;

  /// No description provided for @playerSummary.
  ///
  /// In zh, this message translates to:
  /// **'小窗、全屏、倍速与手势'**
  String get playerSummary;

  /// No description provided for @danmaku.
  ///
  /// In zh, this message translates to:
  /// **'弹幕'**
  String get danmaku;

  /// No description provided for @bulletSummary.
  ///
  /// In zh, this message translates to:
  /// **'样式、显示区域、屏蔽关键词'**
  String get bulletSummary;

  /// No description provided for @searchSummary.
  ///
  /// In zh, this message translates to:
  /// **'默认范围、历史记录和热门标签'**
  String get searchSummary;

  /// No description provided for @cards.
  ///
  /// In zh, this message translates to:
  /// **'卡片与动态'**
  String get cards;

  /// No description provided for @cardsSummary.
  ///
  /// In zh, this message translates to:
  /// **'卡片信息、动态预览和评论顺序'**
  String get cardsSummary;

  /// No description provided for @viewer.
  ///
  /// In zh, this message translates to:
  /// **'图片与缓存'**
  String get viewer;

  /// No description provided for @viewerSummary.
  ///
  /// In zh, this message translates to:
  /// **'看图手势、磁盘缓存和内存上限'**
  String get viewerSummary;

  /// No description provided for @privacy.
  ///
  /// In zh, this message translates to:
  /// **'隐私与个人中心'**
  String get privacy;

  /// No description provided for @privacySummary.
  ///
  /// In zh, this message translates to:
  /// **'快捷入口、内容预览、屏蔽和无痕浏览'**
  String get privacySummary;

  /// No description provided for @searchSettings.
  ///
  /// In zh, this message translates to:
  /// **'搜索设置'**
  String get searchSettings;

  /// No description provided for @resetSettings.
  ///
  /// In zh, this message translates to:
  /// **'恢复默认设置'**
  String get resetSettings;

  /// No description provided for @resetQuestion.
  ///
  /// In zh, this message translates to:
  /// **'恢复默认设置？'**
  String get resetQuestion;

  /// No description provided for @restore.
  ///
  /// In zh, this message translates to:
  /// **'恢复'**
  String get restore;

  /// No description provided for @resetNotice.
  ///
  /// In zh, this message translates to:
  /// **'保留账号、观看历史和下载。'**
  String get resetNotice;

  /// No description provided for @preferencesFailure.
  ///
  /// In zh, this message translates to:
  /// **'无法保存偏好，重启后部分设置可能丢失'**
  String get preferencesFailure;

  /// No description provided for @tvNavigationSummary.
  ///
  /// In zh, this message translates to:
  /// **'启动页、侧栏、边距和遥控器焦点'**
  String get tvNavigationSummary;

  /// No description provided for @tvPlayerSummary.
  ///
  /// In zh, this message translates to:
  /// **'直接全屏、倍速与快进'**
  String get tvPlayerSummary;

  /// No description provided for @tvViewerSummary.
  ///
  /// In zh, this message translates to:
  /// **'看图工具栏和图片缓存'**
  String get tvViewerSummary;

  /// No description provided for @tvMotionSummary.
  ///
  /// In zh, this message translates to:
  /// **'页面过渡和动画速度'**
  String get tvMotionSummary;

  /// No description provided for @aboutDetails.
  ///
  /// In zh, this message translates to:
  /// **'应用版本、检查更新、开源许可'**
  String get aboutDetails;

  /// No description provided for @signInHint.
  ///
  /// In zh, this message translates to:
  /// **'使用 UID 或邮箱登录'**
  String get signInHint;

  /// No description provided for @signOutMain.
  ///
  /// In zh, this message translates to:
  /// **'退出 OTTOhub'**
  String get signOutMain;

  /// No description provided for @signOutQuestion.
  ///
  /// In zh, this message translates to:
  /// **'退出 OTTOhub？'**
  String get signOutQuestion;

  /// No description provided for @signOut.
  ///
  /// In zh, this message translates to:
  /// **'退出'**
  String get signOut;

  /// No description provided for @signOutDetails.
  ///
  /// In zh, this message translates to:
  /// **'退出后切换到游客记录，直播账号可单独管理。'**
  String get signOutDetails;

  /// No description provided for @clearSearchQuestion.
  ///
  /// In zh, this message translates to:
  /// **'清除搜索历史？'**
  String get clearSearchQuestion;

  /// No description provided for @clearAction.
  ///
  /// In zh, this message translates to:
  /// **'清除'**
  String get clearAction;

  /// No description provided for @clearSearchDetails.
  ///
  /// In zh, this message translates to:
  /// **'将移除此账号在本机的全部搜索记录。'**
  String get clearSearchDetails;

  /// No description provided for @clearSearchHistory.
  ///
  /// In zh, this message translates to:
  /// **'清除搜索历史'**
  String get clearSearchHistory;

  /// No description provided for @noSearchHistory.
  ///
  /// In zh, this message translates to:
  /// **'暂无搜索历史'**
  String get noSearchHistory;

  /// No description provided for @navigationOrder.
  ///
  /// In zh, this message translates to:
  /// **'导航排序与显示'**
  String get navigationOrder;

  /// No description provided for @moveUp.
  ///
  /// In zh, this message translates to:
  /// **'上移'**
  String get moveUp;

  /// No description provided for @moveDown.
  ///
  /// In zh, this message translates to:
  /// **'下移'**
  String get moveDown;

  /// No description provided for @colorKeywords.
  ///
  /// In zh, this message translates to:
  /// **'自定义主题色 色值 HEX'**
  String get colorKeywords;

  /// No description provided for @liveKeywords.
  ///
  /// In zh, this message translates to:
  /// **'登录 直播账号 otoo.live'**
  String get liveKeywords;

  /// No description provided for @accountKeywords.
  ///
  /// In zh, this message translates to:
  /// **'登录 主站账号 OTTOhub'**
  String get accountKeywords;

  /// No description provided for @defaultFont.
  ///
  /// In zh, this message translates to:
  /// **'系统默认'**
  String get defaultFont;

  /// No description provided for @serif.
  ///
  /// In zh, this message translates to:
  /// **'衬线'**
  String get serif;

  /// No description provided for @monospace.
  ///
  /// In zh, this message translates to:
  /// **'等宽'**
  String get monospace;

  /// No description provided for @motionPreferences.
  ///
  /// In zh, this message translates to:
  /// **'动效偏好'**
  String get motionPreferences;

  /// No description provided for @motionStyle.
  ///
  /// In zh, this message translates to:
  /// **'动效风格'**
  String get motionStyle;

  /// No description provided for @heroTransitions.
  ///
  /// In zh, this message translates to:
  /// **'共享元素 · Hero'**
  String get heroTransitions;

  /// No description provided for @pageTransitions.
  ///
  /// In zh, this message translates to:
  /// **'仅页面过渡'**
  String get pageTransitions;

  /// No description provided for @reduceMotion.
  ///
  /// In zh, this message translates to:
  /// **'减少动态效果'**
  String get reduceMotion;

  /// No description provided for @motionSpeed.
  ///
  /// In zh, this message translates to:
  /// **'动画速度'**
  String get motionSpeed;

  /// No description provided for @navigationMotion.
  ///
  /// In zh, this message translates to:
  /// **'主导航切换'**
  String get navigationMotion;

  /// No description provided for @slide.
  ///
  /// In zh, this message translates to:
  /// **'顺向滑动'**
  String get slide;

  /// No description provided for @fade.
  ///
  /// In zh, this message translates to:
  /// **'淡入淡出'**
  String get fade;

  /// No description provided for @instant.
  ///
  /// In zh, this message translates to:
  /// **'即时切换'**
  String get instant;

  /// No description provided for @reducedMotion.
  ///
  /// In zh, this message translates to:
  /// **'已减少动态效果'**
  String get reducedMotion;

  /// No description provided for @motionDetails.
  ///
  /// In zh, this message translates to:
  /// **'遵循系统及应用的动效偏好'**
  String get motionDetails;

  /// No description provided for @animateBars.
  ///
  /// In zh, this message translates to:
  /// **'导航栏收起动画'**
  String get animateBars;

  /// No description provided for @haptics.
  ///
  /// In zh, this message translates to:
  /// **'轻触反馈'**
  String get haptics;

  /// No description provided for @hapticsHelp.
  ///
  /// In zh, this message translates to:
  /// **'切换导航、调整设置和播放手势'**
  String get hapticsHelp;

  /// No description provided for @predictiveBack.
  ///
  /// In zh, this message translates to:
  /// **'预测性返回'**
  String get predictiveBack;

  /// No description provided for @predictiveBackHelp.
  ///
  /// In zh, this message translates to:
  /// **'在 Android 上从屏幕边缘滑动时预览上一页。关闭后仍可正常返回。'**
  String get predictiveBackHelp;

  /// No description provided for @predictiveBackStyle.
  ///
  /// In zh, this message translates to:
  /// **'预测性返回动画'**
  String get predictiveBackStyle;

  /// No description provided for @predictiveBackShared.
  ///
  /// In zh, this message translates to:
  /// **'共享元素'**
  String get predictiveBackShared;

  /// No description provided for @predictiveBackFullscreen.
  ///
  /// In zh, this message translates to:
  /// **'全屏缩放'**
  String get predictiveBackFullscreen;

  /// No description provided for @videoCovers.
  ///
  /// In zh, this message translates to:
  /// **'视频封面'**
  String get videoCovers;

  /// No description provided for @heroVideoHelp.
  ///
  /// In zh, this message translates to:
  /// **'从点按的卡片展开到播放器'**
  String get heroVideoHelp;

  /// No description provided for @liveCovers.
  ///
  /// In zh, this message translates to:
  /// **'直播封面'**
  String get liveCovers;

  /// No description provided for @imagesAndArt.
  ///
  /// In zh, this message translates to:
  /// **'图片和静画'**
  String get imagesAndArt;

  /// No description provided for @galleryHelp.
  ///
  /// In zh, this message translates to:
  /// **'翻页后回到当前图片'**
  String get galleryHelp;

  /// No description provided for @profilePhotos.
  ///
  /// In zh, this message translates to:
  /// **'头像与个人主页'**
  String get profilePhotos;

  /// No description provided for @homeSearch.
  ///
  /// In zh, this message translates to:
  /// **'首页搜索框'**
  String get homeSearch;

  /// No description provided for @miniTransitions.
  ///
  /// In zh, this message translates to:
  /// **'播放器与小窗'**
  String get miniTransitions;

  /// No description provided for @miniBackHelp.
  ///
  /// In zh, this message translates to:
  /// **'返回行为可在「播放」中调整'**
  String get miniBackHelp;

  /// No description provided for @showToolbar.
  ///
  /// In zh, this message translates to:
  /// **'默认显示工具栏'**
  String get showToolbar;

  /// No description provided for @toolbarHelp.
  ///
  /// In zh, this message translates to:
  /// **'单击图片切换显示'**
  String get toolbarHelp;

  /// No description provided for @swipeClose.
  ///
  /// In zh, this message translates to:
  /// **'下滑关闭图集'**
  String get swipeClose;

  /// No description provided for @swipeCloseHelp.
  ///
  /// In zh, this message translates to:
  /// **'仅在图片未放大时生效'**
  String get swipeCloseHelp;

  /// No description provided for @zoomFactor.
  ///
  /// In zh, this message translates to:
  /// **'双击放大倍数'**
  String get zoomFactor;

  /// No description provided for @miniPlayer.
  ///
  /// In zh, this message translates to:
  /// **'播放小窗'**
  String get miniPlayer;

  /// No description provided for @miniWidth.
  ///
  /// In zh, this message translates to:
  /// **'小窗宽度'**
  String get miniWidth;

  /// No description provided for @widthSmall.
  ///
  /// In zh, this message translates to:
  /// **'小 · 40%'**
  String get widthSmall;

  /// No description provided for @widthNormal.
  ///
  /// In zh, this message translates to:
  /// **'标准 · 54%'**
  String get widthNormal;

  /// No description provided for @widthLarge.
  ///
  /// In zh, this message translates to:
  /// **'大 · 65%'**
  String get widthLarge;

  /// No description provided for @widthHuge.
  ///
  /// In zh, this message translates to:
  /// **'特大 · 80%'**
  String get widthHuge;

  /// No description provided for @miniCorner.
  ///
  /// In zh, this message translates to:
  /// **'小窗初始位置'**
  String get miniCorner;

  /// No description provided for @bottomRight.
  ///
  /// In zh, this message translates to:
  /// **'右下角'**
  String get bottomRight;

  /// No description provided for @bottomLeft.
  ///
  /// In zh, this message translates to:
  /// **'左下角'**
  String get bottomLeft;

  /// No description provided for @topRight.
  ///
  /// In zh, this message translates to:
  /// **'右上角'**
  String get topRight;

  /// No description provided for @topLeft.
  ///
  /// In zh, this message translates to:
  /// **'左上角'**
  String get topLeft;

  /// No description provided for @snapMini.
  ///
  /// In zh, this message translates to:
  /// **'拖动松手后吸附到侧边'**
  String get snapMini;

  /// No description provided for @miniOnTap.
  ///
  /// In zh, this message translates to:
  /// **'点按小窗恢复播放页'**
  String get miniOnTap;

  /// No description provided for @miniTapHelp.
  ///
  /// In zh, this message translates to:
  /// **'关闭后点按用于播放或暂停'**
  String get miniTapHelp;

  /// No description provided for @themeColors.
  ///
  /// In zh, this message translates to:
  /// **'主题与色彩'**
  String get themeColors;

  /// No description provided for @themeMode.
  ///
  /// In zh, this message translates to:
  /// **'主题模式'**
  String get themeMode;

  /// No description provided for @themeModeCurrent.
  ///
  /// In zh, this message translates to:
  /// **'主题模式：{mode}'**
  String themeModeCurrent(String mode);

  /// No description provided for @tvTheme.
  ///
  /// In zh, this message translates to:
  /// **'电视默认（深色）'**
  String get tvTheme;

  /// No description provided for @systemDefault.
  ///
  /// In zh, this message translates to:
  /// **'跟随系统'**
  String get systemDefault;

  /// No description provided for @lightMode.
  ///
  /// In zh, this message translates to:
  /// **'浅色'**
  String get lightMode;

  /// No description provided for @darkMode.
  ///
  /// In zh, this message translates to:
  /// **'深色'**
  String get darkMode;

  /// No description provided for @dynamicColor.
  ///
  /// In zh, this message translates to:
  /// **'系统动态取色'**
  String get dynamicColor;

  /// No description provided for @dynamicColorHelp.
  ///
  /// In zh, this message translates to:
  /// **'不可用时采用所选主题色'**
  String get dynamicColorHelp;

  /// No description provided for @purple.
  ///
  /// In zh, this message translates to:
  /// **'藤紫'**
  String get purple;

  /// No description provided for @berry.
  ///
  /// In zh, this message translates to:
  /// **'莓红'**
  String get berry;

  /// No description provided for @teal.
  ///
  /// In zh, this message translates to:
  /// **'青绿'**
  String get teal;

  /// No description provided for @indigo.
  ///
  /// In zh, this message translates to:
  /// **'靛蓝'**
  String get indigo;

  /// No description provided for @amber.
  ///
  /// In zh, this message translates to:
  /// **'琥珀'**
  String get amber;

  /// No description provided for @moss.
  ///
  /// In zh, this message translates to:
  /// **'苔绿'**
  String get moss;

  /// No description provided for @expressiveColors.
  ///
  /// In zh, this message translates to:
  /// **'表现力配色'**
  String get expressiveColors;

  /// No description provided for @expressiveHelp.
  ///
  /// In zh, this message translates to:
  /// **'手动主题色使用对比更强的配色方案'**
  String get expressiveHelp;

  /// No description provided for @blackBackground.
  ///
  /// In zh, this message translates to:
  /// **'深色模式纯黑背景'**
  String get blackBackground;

  /// No description provided for @textOptions.
  ///
  /// In zh, this message translates to:
  /// **'文字'**
  String get textOptions;

  /// No description provided for @interfaceFont.
  ///
  /// In zh, this message translates to:
  /// **'界面字体'**
  String get interfaceFont;

  /// No description provided for @legacySettings.
  ///
  /// In zh, this message translates to:
  /// **'旧版偏好'**
  String get legacySettings;

  /// No description provided for @bars.
  ///
  /// In zh, this message translates to:
  /// **'底栏与侧栏'**
  String get bars;

  /// No description provided for @bottomLabels.
  ///
  /// In zh, this message translates to:
  /// **'底栏文字'**
  String get bottomLabels;

  /// No description provided for @alwaysShow.
  ///
  /// In zh, this message translates to:
  /// **'始终显示'**
  String get alwaysShow;

  /// No description provided for @selectedOnly.
  ///
  /// In zh, this message translates to:
  /// **'仅选中时显示'**
  String get selectedOnly;

  /// No description provided for @alwaysHide.
  ///
  /// In zh, this message translates to:
  /// **'始终隐藏'**
  String get alwaysHide;

  /// No description provided for @barStyle.
  ///
  /// In zh, this message translates to:
  /// **'导航栏样式'**
  String get barStyle;

  /// No description provided for @adaptive.
  ///
  /// In zh, this message translates to:
  /// **'自适应'**
  String get adaptive;

  /// No description provided for @floating.
  ///
  /// In zh, this message translates to:
  /// **'悬浮'**
  String get floating;

  /// No description provided for @wideRail.
  ///
  /// In zh, this message translates to:
  /// **'侧栏（宽屏）'**
  String get wideRail;

  /// No description provided for @railLabels.
  ///
  /// In zh, this message translates to:
  /// **'宽屏侧栏显示文字'**
  String get railLabels;

  /// No description provided for @scrollGestures.
  ///
  /// In zh, this message translates to:
  /// **'滚动与手势'**
  String get scrollGestures;

  /// No description provided for @hideBottomBar.
  ///
  /// In zh, this message translates to:
  /// **'滚动时隐藏底栏'**
  String get hideBottomBar;

  /// No description provided for @hideBottomHelp.
  ///
  /// In zh, this message translates to:
  /// **'适用于底部导航和悬浮导航'**
  String get hideBottomHelp;

  /// No description provided for @hideSearch.
  ///
  /// In zh, this message translates to:
  /// **'滚动时隐藏首页搜索栏'**
  String get hideSearch;

  /// No description provided for @barDistance.
  ///
  /// In zh, this message translates to:
  /// **'导航栏收起距离'**
  String get barDistance;

  /// No description provided for @sensitiveScroll.
  ///
  /// In zh, this message translates to:
  /// **'灵敏 · 12'**
  String get sensitiveScroll;

  /// No description provided for @normalScroll.
  ///
  /// In zh, this message translates to:
  /// **'标准 · 28'**
  String get normalScroll;

  /// No description provided for @slowScroll.
  ///
  /// In zh, this message translates to:
  /// **'舒缓 · 48'**
  String get slowScroll;

  /// No description provided for @longScroll.
  ///
  /// In zh, this message translates to:
  /// **'长距离 · 80'**
  String get longScroll;

  /// No description provided for @tvNavigation.
  ///
  /// In zh, this message translates to:
  /// **'电视与遥控器'**
  String get tvNavigation;

  /// No description provided for @tvColumns.
  ///
  /// In zh, this message translates to:
  /// **'电视每行卡片数'**
  String get tvColumns;

  /// No description provided for @safeMargin.
  ///
  /// In zh, this message translates to:
  /// **'屏幕安全边距'**
  String get safeMargin;

  /// No description provided for @smallMargin.
  ///
  /// In zh, this message translates to:
  /// **'小 · 2%'**
  String get smallMargin;

  /// No description provided for @mediumMargin.
  ///
  /// In zh, this message translates to:
  /// **'中 · 3%'**
  String get mediumMargin;

  /// No description provided for @largeMargin.
  ///
  /// In zh, this message translates to:
  /// **'大 · 5%'**
  String get largeMargin;

  /// No description provided for @tvRailLabels.
  ///
  /// In zh, this message translates to:
  /// **'侧栏常显文字'**
  String get tvRailLabels;

  /// No description provided for @tvRailHelp.
  ///
  /// In zh, this message translates to:
  /// **'宽屏时保持展开，方便辨认入口'**
  String get tvRailHelp;

  /// No description provided for @remoteTips.
  ///
  /// In zh, this message translates to:
  /// **'显示遥控器提示'**
  String get remoteTips;

  /// No description provided for @remoteTipsHelp.
  ///
  /// In zh, this message translates to:
  /// **'在全屏播放时显示常用按键'**
  String get remoteTipsHelp;

  /// No description provided for @animateFocus.
  ///
  /// In zh, this message translates to:
  /// **'焦点放大和侧栏动画'**
  String get animateFocus;

  /// No description provided for @focusZoom.
  ///
  /// In zh, this message translates to:
  /// **'焦点放大幅度'**
  String get focusZoom;

  /// No description provided for @pageLayout.
  ///
  /// In zh, this message translates to:
  /// **'页面布局'**
  String get pageLayout;

  /// No description provided for @cardWidth.
  ///
  /// In zh, this message translates to:
  /// **'视频卡片宽度'**
  String get cardWidth;

  /// No description provided for @denseWidth.
  ///
  /// In zh, this message translates to:
  /// **'紧凑 · 160'**
  String get denseWidth;

  /// No description provided for @narrowWidth.
  ///
  /// In zh, this message translates to:
  /// **'较密 · 200'**
  String get narrowWidth;

  /// No description provided for @normalWidth.
  ///
  /// In zh, this message translates to:
  /// **'标准 · 240'**
  String get normalWidth;

  /// No description provided for @roomyWidth.
  ///
  /// In zh, this message translates to:
  /// **'宽松 · 280'**
  String get roomyWidth;

  /// No description provided for @largeWidth.
  ///
  /// In zh, this message translates to:
  /// **'大卡片 · 360'**
  String get largeWidth;

  /// No description provided for @videoCards.
  ///
  /// In zh, this message translates to:
  /// **'视频卡片'**
  String get videoCards;

  /// No description provided for @homeList.
  ///
  /// In zh, this message translates to:
  /// **'首页使用横向列表'**
  String get homeList;

  /// No description provided for @homeListHelp.
  ///
  /// In zh, this message translates to:
  /// **'首页、频道和收藏使用左图右文布局'**
  String get homeListHelp;

  /// No description provided for @searchList.
  ///
  /// In zh, this message translates to:
  /// **'搜索视频使用横向列表'**
  String get searchList;

  /// No description provided for @searchListHelp.
  ///
  /// In zh, this message translates to:
  /// **'关闭后使用网格布局'**
  String get searchListHelp;

  /// No description provided for @coverRatio.
  ///
  /// In zh, this message translates to:
  /// **'封面比例'**
  String get coverRatio;

  /// No description provided for @cornerRadius.
  ///
  /// In zh, this message translates to:
  /// **'卡片圆角'**
  String get cornerRadius;

  /// No description provided for @squareCorners.
  ///
  /// In zh, this message translates to:
  /// **'直角'**
  String get squareCorners;

  /// No description provided for @smallRadius.
  ///
  /// In zh, this message translates to:
  /// **'小 · 6'**
  String get smallRadius;

  /// No description provided for @normalRadius.
  ///
  /// In zh, this message translates to:
  /// **'标准 · 14'**
  String get normalRadius;

  /// No description provided for @largeRadius.
  ///
  /// In zh, this message translates to:
  /// **'大 · 20'**
  String get largeRadius;

  /// No description provided for @hugeRadius.
  ///
  /// In zh, this message translates to:
  /// **'特大 · 28'**
  String get hugeRadius;

  /// No description provided for @titleLines.
  ///
  /// In zh, this message translates to:
  /// **'标题行数'**
  String get titleLines;

  /// No description provided for @oneLine.
  ///
  /// In zh, this message translates to:
  /// **'一行'**
  String get oneLine;

  /// No description provided for @twoLines.
  ///
  /// In zh, this message translates to:
  /// **'两行'**
  String get twoLines;

  /// No description provided for @threeLines.
  ///
  /// In zh, this message translates to:
  /// **'三行'**
  String get threeLines;

  /// No description provided for @titleSize.
  ///
  /// In zh, this message translates to:
  /// **'标题字号'**
  String get titleSize;

  /// No description provided for @boldTitles.
  ///
  /// In zh, this message translates to:
  /// **'加粗标题'**
  String get boldTitles;

  /// No description provided for @showAuthor.
  ///
  /// In zh, this message translates to:
  /// **'显示作者'**
  String get showAuthor;

  /// No description provided for @showProgress.
  ///
  /// In zh, this message translates to:
  /// **'显示观看进度'**
  String get showProgress;

  /// No description provided for @showStats.
  ///
  /// In zh, this message translates to:
  /// **'显示卡片统计信息'**
  String get showStats;

  /// No description provided for @overlayStats.
  ///
  /// In zh, this message translates to:
  /// **'把统计放在封面上'**
  String get overlayStats;

  /// No description provided for @overlayHelp.
  ///
  /// In zh, this message translates to:
  /// **'紧凑显示，隐藏发布日期'**
  String get overlayHelp;

  /// No description provided for @oldestComments.
  ///
  /// In zh, this message translates to:
  /// **'默认最早评论优先'**
  String get oldestComments;

  /// No description provided for @commentOrderHelp.
  ///
  /// In zh, this message translates to:
  /// **'关闭后默认最新优先，评论区仍可临时切换'**
  String get commentOrderHelp;

  /// No description provided for @postPreview.
  ///
  /// In zh, this message translates to:
  /// **'动态预览'**
  String get postPreview;

  /// No description provided for @postLines.
  ///
  /// In zh, this message translates to:
  /// **'最多显示正文'**
  String get postLines;

  /// No description provided for @postImages.
  ///
  /// In zh, this message translates to:
  /// **'最多显示图片'**
  String get postImages;

  /// No description provided for @playback.
  ///
  /// In zh, this message translates to:
  /// **'播放行为'**
  String get playback;

  /// No description provided for @autoplay.
  ///
  /// In zh, this message translates to:
  /// **'自动播放'**
  String get autoplay;

  /// No description provided for @resumePlayback.
  ///
  /// In zh, this message translates to:
  /// **'从上次进度继续播放'**
  String get resumePlayback;

  /// No description provided for @relatedTab.
  ///
  /// In zh, this message translates to:
  /// **'相关推荐使用独立标签页'**
  String get relatedTab;

  /// No description provided for @relatedTabHelp.
  ///
  /// In zh, this message translates to:
  /// **'关闭时接在视频简介下方'**
  String get relatedTabHelp;

  /// No description provided for @tvFullscreen.
  ///
  /// In zh, this message translates to:
  /// **'进入视频时直接全屏'**
  String get tvFullscreen;

  /// No description provided for @collapsePaused.
  ///
  /// In zh, this message translates to:
  /// **'暂停时上滑收起视频'**
  String get collapsePaused;

  /// No description provided for @collapsePausedHelp.
  ///
  /// In zh, this message translates to:
  /// **'浏览简介或评论时收起，继续播放时自动展开'**
  String get collapsePausedHelp;

  /// No description provided for @backFromVideo.
  ///
  /// In zh, this message translates to:
  /// **'从播放页返回'**
  String get backFromVideo;

  /// No description provided for @miniWhenPlaying.
  ///
  /// In zh, this message translates to:
  /// **'播放时转小窗，暂停时关闭'**
  String get miniWhenPlaying;

  /// No description provided for @alwaysStop.
  ///
  /// In zh, this message translates to:
  /// **'始终停止播放'**
  String get alwaysStop;

  /// No description provided for @alwaysMini.
  ///
  /// In zh, this message translates to:
  /// **'始终转为小窗'**
  String get alwaysMini;

  /// No description provided for @fullscreenControls.
  ///
  /// In zh, this message translates to:
  /// **'全屏与控件'**
  String get fullscreenControls;

  /// No description provided for @fullscreenDirection.
  ///
  /// In zh, this message translates to:
  /// **'全屏方向'**
  String get fullscreenDirection;

  /// No description provided for @followVideo.
  ///
  /// In zh, this message translates to:
  /// **'跟随视频'**
  String get followVideo;

  /// No description provided for @landscape.
  ///
  /// In zh, this message translates to:
  /// **'始终横屏'**
  String get landscape;

  /// No description provided for @portrait.
  ///
  /// In zh, this message translates to:
  /// **'始终竖屏'**
  String get portrait;

  /// No description provided for @autoHideControls.
  ///
  /// In zh, this message translates to:
  /// **'播放控件自动隐藏'**
  String get autoHideControls;

  /// No description provided for @stayVisible.
  ///
  /// In zh, this message translates to:
  /// **'常驻'**
  String get stayVisible;

  /// No description provided for @twoSeconds.
  ///
  /// In zh, this message translates to:
  /// **'2 秒'**
  String get twoSeconds;

  /// No description provided for @threeSeconds.
  ///
  /// In zh, this message translates to:
  /// **'3 秒'**
  String get threeSeconds;

  /// No description provided for @fourSeconds.
  ///
  /// In zh, this message translates to:
  /// **'4 秒'**
  String get fourSeconds;

  /// No description provided for @sixSeconds.
  ///
  /// In zh, this message translates to:
  /// **'6 秒'**
  String get sixSeconds;

  /// No description provided for @tenSeconds.
  ///
  /// In zh, this message translates to:
  /// **'10 秒'**
  String get tenSeconds;

  /// No description provided for @thirtySeconds.
  ///
  /// In zh, this message translates to:
  /// **'30 秒'**
  String get thirtySeconds;

  /// No description provided for @lockPosition.
  ///
  /// In zh, this message translates to:
  /// **'全屏锁定按钮'**
  String get lockPosition;

  /// No description provided for @left.
  ///
  /// In zh, this message translates to:
  /// **'左侧'**
  String get left;

  /// No description provided for @right.
  ///
  /// In zh, this message translates to:
  /// **'右侧'**
  String get right;

  /// No description provided for @hidden.
  ///
  /// In zh, this message translates to:
  /// **'隐藏'**
  String get hidden;

  /// No description provided for @captureButton.
  ///
  /// In zh, this message translates to:
  /// **'全屏截图按钮'**
  String get captureButton;

  /// No description provided for @captureHelp.
  ///
  /// In zh, this message translates to:
  /// **'保存当前视频画面，按钮位于锁定键另一侧'**
  String get captureHelp;

  /// No description provided for @fullscreenActions.
  ///
  /// In zh, this message translates to:
  /// **'全屏互动按钮'**
  String get fullscreenActions;

  /// No description provided for @fullscreenClock.
  ///
  /// In zh, this message translates to:
  /// **'全屏显示时间'**
  String get fullscreenClock;

  /// No description provided for @batteryHelp.
  ///
  /// In zh, this message translates to:
  /// **'横屏时在顶部显示时间和剩余电量'**
  String get batteryHelp;

  /// No description provided for @clockHelp.
  ///
  /// In zh, this message translates to:
  /// **'横屏时显示在顶部'**
  String get clockHelp;

  /// No description provided for @progressHint.
  ///
  /// In zh, this message translates to:
  /// **'控件收起后的细进度条'**
  String get progressHint;

  /// No description provided for @inlineOnly.
  ///
  /// In zh, this message translates to:
  /// **'仅非全屏显示'**
  String get inlineOnly;

  /// No description provided for @fullscreenOnly.
  ///
  /// In zh, this message translates to:
  /// **'仅全屏显示'**
  String get fullscreenOnly;

  /// No description provided for @engineOptions.
  ///
  /// In zh, this message translates to:
  /// **'播放内核与默认值'**
  String get engineOptions;

  /// No description provided for @useMpv.
  ///
  /// In zh, this message translates to:
  /// **'使用 MPV 播放'**
  String get useMpv;

  /// No description provided for @mpvHelp.
  ///
  /// In zh, this message translates to:
  /// **'关闭后使用系统播放器，下次打开视频或直播时生效'**
  String get mpvHelp;

  /// No description provided for @preload.
  ///
  /// In zh, this message translates to:
  /// **'分段预加载'**
  String get preload;

  /// No description provided for @preloadHelp.
  ///
  /// In zh, this message translates to:
  /// **'MPV 直连点播时提前读取后续片段，改善弱网播放'**
  String get preloadHelp;

  /// No description provided for @autoResume.
  ///
  /// In zh, this message translates to:
  /// **'视频中断自动续播'**
  String get autoResume;

  /// No description provided for @autoResumeHelp.
  ///
  /// In zh, this message translates to:
  /// **'长时间缓冲或断线时，从原进度重试或切换视频线路'**
  String get autoResumeHelp;

  /// No description provided for @reconnect.
  ///
  /// In zh, this message translates to:
  /// **'直播断线自动重连'**
  String get reconnect;

  /// No description provided for @defaultSpeed.
  ///
  /// In zh, this message translates to:
  /// **'默认倍速'**
  String get defaultSpeed;

  /// No description provided for @seekStep.
  ///
  /// In zh, this message translates to:
  /// **'快进与快退'**
  String get seekStep;

  /// No description provided for @fiveSeconds.
  ///
  /// In zh, this message translates to:
  /// **'5 秒'**
  String get fiveSeconds;

  /// No description provided for @fifteenSeconds.
  ///
  /// In zh, this message translates to:
  /// **'15 秒'**
  String get fifteenSeconds;

  /// No description provided for @sixtySeconds.
  ///
  /// In zh, this message translates to:
  /// **'60 秒'**
  String get sixtySeconds;

  /// No description provided for @gestures.
  ///
  /// In zh, this message translates to:
  /// **'手势'**
  String get gestures;

  /// No description provided for @gestureHelp.
  ///
  /// In zh, this message translates to:
  /// **'横滑调节进度，右侧竖滑调节音量'**
  String get gestureHelp;

  /// No description provided for @doubleTap.
  ///
  /// In zh, this message translates to:
  /// **'双击播放或暂停'**
  String get doubleTap;

  /// No description provided for @doubleTapSeek.
  ///
  /// In zh, this message translates to:
  /// **'两侧双击快进或快退'**
  String get doubleTapSeek;

  /// No description provided for @centerTap.
  ///
  /// In zh, this message translates to:
  /// **'中间双击仍为播放或暂停'**
  String get centerTap;

  /// No description provided for @holdSpeed.
  ///
  /// In zh, this message translates to:
  /// **'长按临时加速'**
  String get holdSpeed;

  /// No description provided for @holdRate.
  ///
  /// In zh, this message translates to:
  /// **'长按临时倍速'**
  String get holdRate;

  /// No description provided for @bulletFilters.
  ///
  /// In zh, this message translates to:
  /// **'显示与过滤'**
  String get bulletFilters;

  /// No description provided for @mergeBullets.
  ///
  /// In zh, this message translates to:
  /// **'合并短时间内的重复弹幕'**
  String get mergeBullets;

  /// No description provided for @coloredBullets.
  ///
  /// In zh, this message translates to:
  /// **'保留彩色弹幕'**
  String get coloredBullets;

  /// No description provided for @quarter.
  ///
  /// In zh, this message translates to:
  /// **'顶部 25%'**
  String get quarter;

  /// No description provided for @half.
  ///
  /// In zh, this message translates to:
  /// **'顶部 50%'**
  String get half;

  /// No description provided for @threeQuarters.
  ///
  /// In zh, this message translates to:
  /// **'顶部 75%'**
  String get threeQuarters;

  /// No description provided for @small.
  ///
  /// In zh, this message translates to:
  /// **'小'**
  String get small;

  /// No description provided for @standard.
  ///
  /// In zh, this message translates to:
  /// **'标准'**
  String get standard;

  /// No description provided for @large.
  ///
  /// In zh, this message translates to:
  /// **'大'**
  String get large;

  /// No description provided for @extraLarge.
  ///
  /// In zh, this message translates to:
  /// **'特大'**
  String get extraLarge;

  /// No description provided for @bulletFont.
  ///
  /// In zh, this message translates to:
  /// **'弹幕字体'**
  String get bulletFont;

  /// No description provided for @contentFilters.
  ///
  /// In zh, this message translates to:
  /// **'内容屏蔽'**
  String get contentFilters;

  /// No description provided for @blockedWords.
  ///
  /// In zh, this message translates to:
  /// **'屏蔽关键词'**
  String get blockedWords;

  /// No description provided for @wordsHelp.
  ///
  /// In zh, this message translates to:
  /// **'每行一个关键词'**
  String get wordsHelp;

  /// No description provided for @wordsPrompt.
  ///
  /// In zh, this message translates to:
  /// **'屏蔽关键词（每行一个）'**
  String get wordsPrompt;

  /// No description provided for @liveAccount.
  ///
  /// In zh, this message translates to:
  /// **'直播账号'**
  String get liveAccount;

  /// No description provided for @autoLive.
  ///
  /// In zh, this message translates to:
  /// **'启动时恢复 otoo.live 登录'**
  String get autoLive;

  /// No description provided for @autoLiveHelp.
  ///
  /// In zh, this message translates to:
  /// **'仅恢复已保存的会话，关闭后仍可手动一键登录。'**
  String get autoLiveHelp;

  /// No description provided for @signInLiveTogether.
  ///
  /// In zh, this message translates to:
  /// **'默认同时登录 otoo.live'**
  String get signInLiveTogether;

  /// No description provided for @signInLiveTogetherHelp.
  ///
  /// In zh, this message translates to:
  /// **'在 OTTOhub 登录页默认勾选，也可仅取消当次登录。'**
  String get signInLiveTogetherHelp;

  /// No description provided for @followLiveAccount.
  ///
  /// In zh, this message translates to:
  /// **'otoo.live 跟随 OTTOhub 切换'**
  String get followLiveAccount;

  /// No description provided for @followLiveAccountHelp.
  ///
  /// In zh, this message translates to:
  /// **'切换主站账号时，恢复对应的直播会话。没有对应会话时，退出当前直播账号，但不删除已保存的会话。'**
  String get followLiveAccountHelp;

  /// No description provided for @liveFollowOff.
  ///
  /// In zh, this message translates to:
  /// **'账号跟随已关闭，本次不会更改 otoo.live 登录状态。'**
  String get liveFollowOff;

  /// No description provided for @liveFollowSignedOut.
  ///
  /// In zh, this message translates to:
  /// **'主站账号已切换；没有对应的 otoo.live 会话，当前直播账号已退出。'**
  String get liveFollowSignedOut;

  /// No description provided for @liveSignedOut.
  ///
  /// In zh, this message translates to:
  /// **'未登录'**
  String get liveSignedOut;

  /// No description provided for @videoRules.
  ///
  /// In zh, this message translates to:
  /// **'标题关键词、UP 主与单个视频'**
  String get videoRules;

  /// No description provided for @privacyProtection.
  ///
  /// In zh, this message translates to:
  /// **'隐私保护'**
  String get privacyProtection;

  /// No description provided for @privateModeHelp.
  ///
  /// In zh, this message translates to:
  /// **'暂停记录搜索和视频进度，并请求主站不记录播放历史'**
  String get privateModeHelp;

  /// No description provided for @sensitiveFilter.
  ///
  /// In zh, this message translates to:
  /// **'遮盖敏感画面并在打开时确认'**
  String get sensitiveFilter;

  /// No description provided for @showMessagePreview.
  ///
  /// In zh, this message translates to:
  /// **'显示私信摘要'**
  String get showMessagePreview;

  /// No description provided for @messagePreviewHelp.
  ///
  /// In zh, this message translates to:
  /// **'无痕浏览时自动隐藏会话列表中的消息正文'**
  String get messagePreviewHelp;

  /// No description provided for @showRecent.
  ///
  /// In zh, this message translates to:
  /// **'显示最近看过'**
  String get showRecent;

  /// No description provided for @recentHelp.
  ///
  /// In zh, this message translates to:
  /// **'在个人中心预览最近观看的视频'**
  String get recentHelp;

  /// No description provided for @showQueue.
  ///
  /// In zh, this message translates to:
  /// **'显示稍后再看'**
  String get showQueue;

  /// No description provided for @queueHelp.
  ///
  /// In zh, this message translates to:
  /// **'在个人中心预览稍后再看的视频'**
  String get queueHelp;

  /// No description provided for @showFavoritesPreview.
  ///
  /// In zh, this message translates to:
  /// **'显示最近收藏'**
  String get showFavoritesPreview;

  /// No description provided for @favoritesPreviewHelp.
  ///
  /// In zh, this message translates to:
  /// **'无痕浏览时隐藏收藏预览'**
  String get favoritesPreviewHelp;

  /// No description provided for @showStudio.
  ///
  /// In zh, this message translates to:
  /// **'显示创作中心'**
  String get showStudio;

  /// No description provided for @searchRecords.
  ///
  /// In zh, this message translates to:
  /// **'搜索记录'**
  String get searchRecords;

  /// No description provided for @recordSearch.
  ///
  /// In zh, this message translates to:
  /// **'记录搜索历史'**
  String get recordSearch;

  /// No description provided for @recordSearchHelp.
  ///
  /// In zh, this message translates to:
  /// **'无痕浏览时不记录，也不显示历史'**
  String get recordSearchHelp;

  /// No description provided for @searchDiscovery.
  ///
  /// In zh, this message translates to:
  /// **'搜索发现'**
  String get searchDiscovery;

  /// No description provided for @artTagsHelp.
  ///
  /// In zh, this message translates to:
  /// **'点按标签后直接查找静画'**
  String get artTagsHelp;

  /// No description provided for @resetPage.
  ///
  /// In zh, this message translates to:
  /// **'恢复本页默认值'**
  String get resetPage;

  /// No description provided for @barPreview.
  ///
  /// In zh, this message translates to:
  /// **'底栏预览'**
  String get barPreview;

  /// No description provided for @previewTitle.
  ///
  /// In zh, this message translates to:
  /// **'从山脚到云端，和朋友一起去看一场迟来的日落'**
  String get previewTitle;

  /// No description provided for @previewAuthor.
  ///
  /// In zh, this message translates to:
  /// **'山间来信'**
  String get previewAuthor;

  /// No description provided for @cardPreview.
  ///
  /// In zh, this message translates to:
  /// **'卡片预览'**
  String get cardPreview;

  /// No description provided for @motionPreview.
  ///
  /// In zh, this message translates to:
  /// **'动效预览'**
  String get motionPreview;

  /// No description provided for @previewTransition.
  ///
  /// In zh, this message translates to:
  /// **'预览封面动效'**
  String get previewTransition;

  /// No description provided for @previewHelp.
  ///
  /// In zh, this message translates to:
  /// **'点按展开，返回收起'**
  String get previewHelp;

  /// No description provided for @previewPage.
  ///
  /// In zh, this message translates to:
  /// **'预览当前页面过渡'**
  String get previewPage;

  /// No description provided for @clearSearch.
  ///
  /// In zh, this message translates to:
  /// **'清空搜索'**
  String get clearSearch;

  /// No description provided for @commonSettings.
  ///
  /// In zh, this message translates to:
  /// **'常用设置'**
  String get commonSettings;

  /// No description provided for @noSettings.
  ///
  /// In zh, this message translates to:
  /// **'未找到匹配的设置，试试其他关键词'**
  String get noSettings;

  /// No description provided for @remote.
  ///
  /// In zh, this message translates to:
  /// **'遥控器'**
  String get remote;

  /// No description provided for @motionKeyword.
  ///
  /// In zh, this message translates to:
  /// **'动效'**
  String get motionKeyword;

  /// No description provided for @radiusKeyword.
  ///
  /// In zh, this message translates to:
  /// **'圆角'**
  String get radiusKeyword;

  /// No description provided for @themeColor.
  ///
  /// In zh, this message translates to:
  /// **'主题色'**
  String get themeColor;

  /// No description provided for @miniKeyword.
  ///
  /// In zh, this message translates to:
  /// **'小窗'**
  String get miniKeyword;

  /// No description provided for @speedKeyword.
  ///
  /// In zh, this message translates to:
  /// **'倍速'**
  String get speedKeyword;

  /// No description provided for @privateKeyword.
  ///
  /// In zh, this message translates to:
  /// **'无痕'**
  String get privateKeyword;

  /// No description provided for @barKeyword.
  ///
  /// In zh, this message translates to:
  /// **'底栏'**
  String get barKeyword;

  /// No description provided for @systemShare.
  ///
  /// In zh, this message translates to:
  /// **'系统分享'**
  String get systemShare;

  /// No description provided for @copyLink.
  ///
  /// In zh, this message translates to:
  /// **'复制链接'**
  String get copyLink;

  /// No description provided for @shareFailed.
  ///
  /// In zh, this message translates to:
  /// **'此设备无法调起系统分享，请选择复制链接'**
  String get shareFailed;

  /// No description provided for @searchHome.
  ///
  /// In zh, this message translates to:
  /// **'搜索视频、动态、用户'**
  String get searchHome;

  /// No description provided for @splitRatio.
  ///
  /// In zh, this message translates to:
  /// **'分栏比例'**
  String get splitRatio;

  /// No description provided for @resizeHelp.
  ///
  /// In zh, this message translates to:
  /// **'左右调整，双击恢复默认比例'**
  String get resizeHelp;

  /// No description provided for @studioLogin.
  ///
  /// In zh, this message translates to:
  /// **'登录后管理作品和草稿'**
  String get studioLogin;

  /// No description provided for @resumeUpload.
  ///
  /// In zh, this message translates to:
  /// **'继续投稿'**
  String get resumeUpload;

  /// No description provided for @resumeWriting.
  ///
  /// In zh, this message translates to:
  /// **'继续写'**
  String get resumeWriting;

  /// No description provided for @workAndDrafts.
  ///
  /// In zh, this message translates to:
  /// **'创作与草稿'**
  String get workAndDrafts;

  /// No description provided for @pending.
  ///
  /// In zh, this message translates to:
  /// **'审核中'**
  String get pending;

  /// No description provided for @approved.
  ///
  /// In zh, this message translates to:
  /// **'已通过'**
  String get approved;

  /// No description provided for @rejected.
  ///
  /// In zh, this message translates to:
  /// **'未通过'**
  String get rejected;

  /// No description provided for @noWorks.
  ///
  /// In zh, this message translates to:
  /// **'这里还没有作品'**
  String get noWorks;

  /// No description provided for @members.
  ///
  /// In zh, this message translates to:
  /// **'成员'**
  String get members;

  /// No description provided for @views.
  ///
  /// In zh, this message translates to:
  /// **'浏览'**
  String get views;

  /// No description provided for @noMatchingWorks.
  ///
  /// In zh, this message translates to:
  /// **'没有匹配的作品'**
  String get noMatchingWorks;

  /// No description provided for @moreWorks.
  ///
  /// In zh, this message translates to:
  /// **'可继续加载更多作品。'**
  String get moreWorks;

  /// No description provided for @loadRetry.
  ///
  /// In zh, this message translates to:
  /// **'加载失败 · 重试'**
  String get loadRetry;

  /// No description provided for @workActions.
  ///
  /// In zh, this message translates to:
  /// **'作品操作'**
  String get workActions;

  /// No description provided for @copied.
  ///
  /// In zh, this message translates to:
  /// **'已复制'**
  String get copied;

  /// No description provided for @copyWorkTitle.
  ///
  /// In zh, this message translates to:
  /// **'复制作品标题'**
  String get copyWorkTitle;

  /// No description provided for @copyDescription.
  ///
  /// In zh, this message translates to:
  /// **'复制简介或正文'**
  String get copyDescription;

  /// No description provided for @repost.
  ///
  /// In zh, this message translates to:
  /// **'转载'**
  String get repost;

  /// No description provided for @original.
  ///
  /// In zh, this message translates to:
  /// **'自制'**
  String get original;

  /// No description provided for @other.
  ///
  /// In zh, this message translates to:
  /// **'其他'**
  String get other;

  /// No description provided for @remix.
  ///
  /// In zh, this message translates to:
  /// **'鬼畜'**
  String get remix;

  /// No description provided for @vocaloid.
  ///
  /// In zh, this message translates to:
  /// **'人力 VOCALOID'**
  String get vocaloid;

  /// No description provided for @drama.
  ///
  /// In zh, this message translates to:
  /// **'剧场'**
  String get drama;

  /// No description provided for @game.
  ///
  /// In zh, this message translates to:
  /// **'游戏'**
  String get game;

  /// No description provided for @nostalgia.
  ///
  /// In zh, this message translates to:
  /// **'怀旧'**
  String get nostalgia;

  /// No description provided for @music.
  ///
  /// In zh, this message translates to:
  /// **'音乐'**
  String get music;

  /// No description provided for @changeCover.
  ///
  /// In zh, this message translates to:
  /// **'更换封面'**
  String get changeCover;

  /// No description provided for @chooseCover.
  ///
  /// In zh, this message translates to:
  /// **'选择封面'**
  String get chooseCover;

  /// No description provided for @videoUploaded.
  ///
  /// In zh, this message translates to:
  /// **'已上传视频'**
  String get videoUploaded;

  /// No description provided for @replaceVideo.
  ///
  /// In zh, this message translates to:
  /// **'更换视频'**
  String get replaceVideo;

  /// No description provided for @chooseVideo.
  ///
  /// In zh, this message translates to:
  /// **'选择视频'**
  String get chooseVideo;

  /// No description provided for @copyright.
  ///
  /// In zh, this message translates to:
  /// **'版权类型'**
  String get copyright;

  /// No description provided for @anonymous.
  ///
  /// In zh, this message translates to:
  /// **'匿名用户'**
  String get anonymous;

  /// No description provided for @backspace.
  ///
  /// In zh, this message translates to:
  /// **'退格'**
  String get backspace;

  /// No description provided for @offline.
  ///
  /// In zh, this message translates to:
  /// **'未开播'**
  String get offline;

  /// No description provided for @savedForLater.
  ///
  /// In zh, this message translates to:
  /// **'已加入稍后再看'**
  String get savedForLater;

  /// No description provided for @titleKeyword.
  ///
  /// In zh, this message translates to:
  /// **'标题关键词'**
  String get titleKeyword;

  /// No description provided for @creator.
  ///
  /// In zh, this message translates to:
  /// **'UP 主'**
  String get creator;

  /// No description provided for @individualVideo.
  ///
  /// In zh, this message translates to:
  /// **'单个视频'**
  String get individualVideo;

  /// No description provided for @enterKeyword.
  ///
  /// In zh, this message translates to:
  /// **'输入标题关键词'**
  String get enterKeyword;

  /// No description provided for @enterCreatorId.
  ///
  /// In zh, this message translates to:
  /// **'输入 UP 主 UID'**
  String get enterCreatorId;

  /// No description provided for @enterVideoNumber.
  ///
  /// In zh, this message translates to:
  /// **'输入视频 OV 号'**
  String get enterVideoNumber;

  /// No description provided for @duplicateRule.
  ///
  /// In zh, this message translates to:
  /// **'这条规则已存在'**
  String get duplicateRule;

  /// No description provided for @unblocked.
  ///
  /// In zh, this message translates to:
  /// **'已解除屏蔽'**
  String get unblocked;

  /// No description provided for @blocked.
  ///
  /// In zh, this message translates to:
  /// **'已屏蔽'**
  String get blocked;

  /// No description provided for @blockHelp.
  ///
  /// In zh, this message translates to:
  /// **'在浏览、搜索和相关推荐中隐藏匹配的视频。关键词不区分大小写，UP 主按 UID 识别。仅对本机当前账号生效。'**
  String get blockHelp;

  /// No description provided for @unblock.
  ///
  /// In zh, this message translates to:
  /// **'解除屏蔽'**
  String get unblock;

  /// No description provided for @language.
  ///
  /// In zh, this message translates to:
  /// **'界面语言'**
  String get language;

  /// No description provided for @languageGroup.
  ///
  /// In zh, this message translates to:
  /// **'语言'**
  String get languageGroup;

  /// No description provided for @playbackSection.
  ///
  /// In zh, this message translates to:
  /// **'播放'**
  String get playbackSection;

  /// No description provided for @playCount.
  ///
  /// In zh, this message translates to:
  /// **'播放'**
  String get playCount;

  /// No description provided for @viewedAt.
  ///
  /// In zh, this message translates to:
  /// **'看到 {time}'**
  String viewedAt(String time);

  /// No description provided for @today.
  ///
  /// In zh, this message translates to:
  /// **'今天 {time}'**
  String today(String time);

  /// No description provided for @yesterday.
  ///
  /// In zh, this message translates to:
  /// **'昨天 {time}'**
  String yesterday(String time);

  /// No description provided for @videoLink.
  ///
  /// In zh, this message translates to:
  /// **'视频 OV{id}'**
  String videoLink(Object id);

  /// No description provided for @postLink.
  ///
  /// In zh, this message translates to:
  /// **'动态 OB{id}'**
  String postLink(Object id);

  /// No description provided for @userLink.
  ///
  /// In zh, this message translates to:
  /// **'用户 OID{id}'**
  String userLink(Object id);

  /// No description provided for @mediaLink.
  ///
  /// In zh, this message translates to:
  /// **'素材 OMID{id}'**
  String mediaLink(Object id);

  /// No description provided for @channelLink.
  ///
  /// In zh, this message translates to:
  /// **'频道 {id}'**
  String channelLink(Object id);

  /// No description provided for @artLink.
  ///
  /// In zh, this message translates to:
  /// **'静画 {id}'**
  String artLink(Object id);

  /// No description provided for @liveLink.
  ///
  /// In zh, this message translates to:
  /// **'直播间 {id}'**
  String liveLink(Object id);

  /// No description provided for @sourceNumber.
  ///
  /// In zh, this message translates to:
  /// **'线路 {number}'**
  String sourceNumber(Object number);

  /// No description provided for @downloadStatus.
  ///
  /// In zh, this message translates to:
  /// **'视频请求失败（{code}），请重试'**
  String downloadStatus(Object code);

  /// No description provided for @sizeLimit.
  ///
  /// In zh, this message translates to:
  /// **'文件超过限制（最大 {limit} MB）'**
  String sizeLimit(String limit);

  /// No description provided for @uploadStatus.
  ///
  /// In zh, this message translates to:
  /// **'文件上传失败（{code}）'**
  String uploadStatus(Object code);

  /// No description provided for @skipSeconds.
  ///
  /// In zh, this message translates to:
  /// **'快退 / 快进 {seconds} 秒'**
  String skipSeconds(int seconds);

  /// No description provided for @playingAt.
  ///
  /// In zh, this message translates to:
  /// **'{speed} 播放中'**
  String playingAt(String speed);

  /// No description provided for @secondsDelta.
  ///
  /// In zh, this message translates to:
  /// **'{delta} 秒'**
  String secondsDelta(String delta);

  /// No description provided for @liveViewers.
  ///
  /// In zh, this message translates to:
  /// **'直播中  ·  {count} 人观看'**
  String liveViewers(Object count);

  /// No description provided for @switchSource.
  ///
  /// In zh, this message translates to:
  /// **'切换至{source}'**
  String switchSource(String source);

  /// No description provided for @backupNotice.
  ///
  /// In zh, this message translates to:
  /// **'{source}不可用，已切换至{backup}'**
  String backupNotice(String source, String backup);

  /// No description provided for @sourceChanged.
  ///
  /// In zh, this message translates to:
  /// **'已切换至{source}'**
  String sourceChanged(String source);

  /// No description provided for @skipAhead.
  ///
  /// In zh, this message translates to:
  /// **'快进 {seconds} 秒'**
  String skipAhead(int seconds);

  /// No description provided for @skipBack.
  ///
  /// In zh, this message translates to:
  /// **'快退 {seconds} 秒'**
  String skipBack(int seconds);

  /// No description provided for @videoViews.
  ///
  /// In zh, this message translates to:
  /// **'{count} 次播放'**
  String videoViews(Object count);

  /// No description provided for @postViews.
  ///
  /// In zh, this message translates to:
  /// **'{count} 浏览'**
  String postViews(Object count);

  /// No description provided for @commentCount.
  ///
  /// In zh, this message translates to:
  /// **'评论 {count}'**
  String commentCount(Object count);

  /// No description provided for @replyTo.
  ///
  /// In zh, this message translates to:
  /// **'回复 {author}'**
  String replyTo(String author);

  /// No description provided for @showReplies.
  ///
  /// In zh, this message translates to:
  /// **'查看 {count} 条回复  ›'**
  String showReplies(int count);

  /// No description provided for @bulletSent.
  ///
  /// In zh, this message translates to:
  /// **'弹幕已发送 · {time}'**
  String bulletSent(String time);

  /// No description provided for @sendFailed.
  ///
  /// In zh, this message translates to:
  /// **'发送失败 · {reason}'**
  String sendFailed(String reason);

  /// No description provided for @sendBulletAt.
  ///
  /// In zh, this message translates to:
  /// **'发送弹幕 · {time}'**
  String sendBulletAt(String time);

  /// No description provided for @recallFailed.
  ///
  /// In zh, this message translates to:
  /// **'撤回失败 · {reason}'**
  String recallFailed(String reason);

  /// No description provided for @notSent.
  ///
  /// In zh, this message translates to:
  /// **'未发送 · {reason}'**
  String notSent(String reason);

  /// No description provided for @retryIssue.
  ///
  /// In zh, this message translates to:
  /// **'{reason} · 重试'**
  String retryIssue(String reason);

  /// No description provided for @videoSingular.
  ///
  /// In zh, this message translates to:
  /// **'视频'**
  String get videoSingular;

  /// No description provided for @postSingular.
  ///
  /// In zh, this message translates to:
  /// **'动态'**
  String get postSingular;

  /// No description provided for @submitQuestion.
  ///
  /// In zh, this message translates to:
  /// **'提交这条{type}？'**
  String submitQuestion(String type);

  /// No description provided for @updateDraft.
  ///
  /// In zh, this message translates to:
  /// **'云端已有的{type}草稿将被更新。'**
  String updateDraft(String type);

  /// No description provided for @submitted.
  ///
  /// In zh, this message translates to:
  /// **'{type}已提交'**
  String submitted(String type);

  /// No description provided for @checkSubmission.
  ///
  /// In zh, this message translates to:
  /// **'草稿已保存，投稿未确认，请先检查作品列表 · {reason}'**
  String checkSubmission(String reason);

  /// No description provided for @saveUnconfirmed.
  ///
  /// In zh, this message translates to:
  /// **'{action}失败，内容已保留 · {reason}'**
  String saveUnconfirmed(String action, String reason);

  /// No description provided for @tagsAdded.
  ///
  /// In zh, this message translates to:
  /// **'已添加 {count} 个标签，最多 10 个'**
  String tagsAdded(Object count);

  /// No description provided for @forwarded.
  ///
  /// In zh, this message translates to:
  /// **'转发自 OB{id}'**
  String forwarded(Object id);

  /// No description provided for @linkedId.
  ///
  /// In zh, this message translates to:
  /// **'关联视频 · {id}'**
  String linkedId(Object id);

  /// No description provided for @mediaNumber.
  ///
  /// In zh, this message translates to:
  /// **'素材 #{id}'**
  String mediaNumber(Object id);

  /// No description provided for @membersJoined.
  ///
  /// In zh, this message translates to:
  /// **'{count} 人加入'**
  String membersJoined(Object count);

  /// No description provided for @imageCount.
  ///
  /// In zh, this message translates to:
  /// **'{count} 张'**
  String imageCount(int count);

  /// No description provided for @viewCount.
  ///
  /// In zh, this message translates to:
  /// **'{count} 次浏览'**
  String viewCount(int count);

  /// No description provided for @downloadComplete.
  ///
  /// In zh, this message translates to:
  /// **'缓存完成 · {title}'**
  String downloadComplete(String title);

  /// No description provided for @categoryId.
  ///
  /// In zh, this message translates to:
  /// **'分区 {id}'**
  String categoryId(Object id);

  /// No description provided for @loginToView.
  ///
  /// In zh, this message translates to:
  /// **'登录后查看{section}'**
  String loginToView(String section);

  /// No description provided for @noResults.
  ///
  /// In zh, this message translates to:
  /// **'没有找到相关{section}，试试其他关键词'**
  String noResults(String section);

  /// No description provided for @imageIndex.
  ///
  /// In zh, this message translates to:
  /// **'第 {index} 张，共 {count} 张'**
  String imageIndex(int index, Object count);

  /// No description provided for @artIndex.
  ///
  /// In zh, this message translates to:
  /// **'静画，第 {index} 张'**
  String artIndex(int index);

  /// No description provided for @imageInsertFailed.
  ///
  /// In zh, this message translates to:
  /// **'图片插入失败 · {reason}'**
  String imageInsertFailed(String reason);

  /// No description provided for @noLocal.
  ///
  /// In zh, this message translates to:
  /// **'暂无{section}'**
  String noLocal(String section);

  /// No description provided for @historyLoaded.
  ///
  /// In zh, this message translates to:
  /// **'已加载 {count} 条'**
  String historyLoaded(Object count);

  /// No description provided for @matchingRows.
  ///
  /// In zh, this message translates to:
  /// **'匹配 {count} 条'**
  String matchingRows(int count);

  /// No description provided for @historyRows.
  ///
  /// In zh, this message translates to:
  /// **'{count} 条'**
  String historyRows(int count);

  /// No description provided for @matchingItems.
  ///
  /// In zh, this message translates to:
  /// **'匹配 {count} 项'**
  String matchingItems(int count);

  /// No description provided for @itemsTotal.
  ///
  /// In zh, this message translates to:
  /// **'{count} 项'**
  String itemsTotal(int count);

  /// No description provided for @usedSpace.
  ///
  /// In zh, this message translates to:
  /// **'已占用 {size}'**
  String usedSpace(String size);

  /// No description provided for @searchIn.
  ///
  /// In zh, this message translates to:
  /// **'搜索{category}'**
  String searchIn(String category);

  /// No description provided for @partialLogin.
  ///
  /// In zh, this message translates to:
  /// **'OTTOhub 已登录，otoo.live 未登录。{issue}'**
  String partialLogin(String issue);

  /// No description provided for @liveWarning.
  ///
  /// In zh, this message translates to:
  /// **'OTTOhub 已登录，otoo.live：{issue}'**
  String liveWarning(String issue);

  /// No description provided for @loginTo.
  ///
  /// In zh, this message translates to:
  /// **'登录 {site}'**
  String loginTo(String site);

  /// No description provided for @profileFailed.
  ///
  /// In zh, this message translates to:
  /// **'资料加载失败 · {reason}'**
  String profileFailed(String reason);

  /// No description provided for @unfollowQuestion.
  ///
  /// In zh, this message translates to:
  /// **'取消关注 {name}？'**
  String unfollowQuestion(String name);

  /// No description provided for @messageSource.
  ///
  /// In zh, this message translates to:
  /// **'来自 · {title}'**
  String messageSource(String title);

  /// No description provided for @restored.
  ///
  /// In zh, this message translates to:
  /// **'已恢复「{name}」'**
  String restored(String name);

  /// No description provided for @moveUpName.
  ///
  /// In zh, this message translates to:
  /// **'上移{name}'**
  String moveUpName(String name);

  /// No description provided for @moveDownName.
  ///
  /// In zh, this message translates to:
  /// **'下移{name}'**
  String moveDownName(String name);

  /// No description provided for @hideName.
  ///
  /// In zh, this message translates to:
  /// **'隐藏{name}'**
  String hideName(String name);

  /// No description provided for @tvSearchHint.
  ///
  /// In zh, this message translates to:
  /// **'搜索{category}、输入编号或粘贴链接'**
  String tvSearchHint(String category);

  /// No description provided for @searchHint.
  ///
  /// In zh, this message translates to:
  /// **'搜索{category}或粘贴链接'**
  String searchHint(String category);

  /// No description provided for @openLink.
  ///
  /// In zh, this message translates to:
  /// **'直达{label}'**
  String openLink(String label);

  /// No description provided for @searchFor.
  ///
  /// In zh, this message translates to:
  /// **'搜{category}  “{query}”'**
  String searchFor(String category, String query);

  /// No description provided for @deleteWord.
  ///
  /// In zh, this message translates to:
  /// **'删除 {word}'**
  String deleteWord(String word);

  /// No description provided for @localRecords.
  ///
  /// In zh, this message translates to:
  /// **'本机共 {count} 条记录'**
  String localRecords(int count);

  /// No description provided for @columns.
  ///
  /// In zh, this message translates to:
  /// **'{count} 列'**
  String columns(Object count);

  /// No description provided for @rows.
  ///
  /// In zh, this message translates to:
  /// **'{count} 行'**
  String rows(int count);

  /// No description provided for @localRules.
  ///
  /// In zh, this message translates to:
  /// **'本机 · {count} 条规则'**
  String localRules(int count);

  /// No description provided for @loadingSection.
  ///
  /// In zh, this message translates to:
  /// **'正在加载{section}'**
  String loadingSection(String section);

  /// No description provided for @leftWidth.
  ///
  /// In zh, this message translates to:
  /// **'左侧 {percent}%'**
  String leftWidth(int percent);

  /// No description provided for @itemsLoaded.
  ///
  /// In zh, this message translates to:
  /// **'已加载 {count} 项'**
  String itemsLoaded(Object count);

  /// No description provided for @totalLikes.
  ///
  /// In zh, this message translates to:
  /// **'{count} 获赞'**
  String totalLikes(Object count);

  /// No description provided for @likesCount.
  ///
  /// In zh, this message translates to:
  /// **'{count} 赞'**
  String likesCount(Object count);

  /// No description provided for @commentsCount.
  ///
  /// In zh, this message translates to:
  /// **'{count} 评论'**
  String commentsCount(Object count);

  /// No description provided for @copyId.
  ///
  /// In zh, this message translates to:
  /// **'复制编号 · {id}'**
  String copyId(Object id);

  /// No description provided for @collaboration.
  ///
  /// In zh, this message translates to:
  /// **'联合投稿 · {count} 位参与者'**
  String collaboration(Object count);

  /// No description provided for @showImage.
  ///
  /// In zh, this message translates to:
  /// **'查看第 {index} 张图片'**
  String showImage(int index);

  /// No description provided for @watching.
  ///
  /// In zh, this message translates to:
  /// **'{count} 人观看'**
  String watching(Object count);

  /// No description provided for @likeCount.
  ///
  /// In zh, this message translates to:
  /// **'{count} 个赞'**
  String likeCount(int count);

  /// No description provided for @promptRequired.
  ///
  /// In zh, this message translates to:
  /// **'请{prompt}'**
  String promptRequired(String prompt);

  /// No description provided for @addRule.
  ///
  /// In zh, this message translates to:
  /// **'添加{type}'**
  String addRule(String type);

  /// No description provided for @noRules.
  ///
  /// In zh, this message translates to:
  /// **'暂无屏蔽的{type}'**
  String noRules(String type);

  /// No description provided for @follow.
  ///
  /// In zh, this message translates to:
  /// **'关注'**
  String get follow;

  /// No description provided for @registerLink.
  ///
  /// In zh, this message translates to:
  /// **'还没有账号？注册'**
  String get registerLink;

  /// No description provided for @resetLink.
  ///
  /// In zh, this message translates to:
  /// **'忘记密码？'**
  String get resetLink;

  /// No description provided for @returnToLogin.
  ///
  /// In zh, this message translates to:
  /// **'返回登录'**
  String get returnToLogin;

  /// No description provided for @registerAccount.
  ///
  /// In zh, this message translates to:
  /// **'注册账号'**
  String get registerAccount;

  /// No description provided for @resetPassword.
  ///
  /// In zh, this message translates to:
  /// **'重置密码'**
  String get resetPassword;

  /// No description provided for @registrationHelp.
  ///
  /// In zh, this message translates to:
  /// **'使用邮箱注册 OTTOhub 账号，注册成功后返回登录。'**
  String get registrationHelp;

  /// No description provided for @passwordHelp.
  ///
  /// In zh, this message translates to:
  /// **'使用绑定的邮箱重置 OTTOhub 主站密码。'**
  String get passwordHelp;

  /// No description provided for @email.
  ///
  /// In zh, this message translates to:
  /// **'邮箱'**
  String get email;

  /// No description provided for @invalidEmail.
  ///
  /// In zh, this message translates to:
  /// **'请输入有效的邮箱地址'**
  String get invalidEmail;

  /// No description provided for @verificationCode.
  ///
  /// In zh, this message translates to:
  /// **'邮箱验证码'**
  String get verificationCode;

  /// No description provided for @checkCode.
  ///
  /// In zh, this message translates to:
  /// **'请输入邮箱验证码'**
  String get checkCode;

  /// No description provided for @sendCode.
  ///
  /// In zh, this message translates to:
  /// **'获取验证码'**
  String get sendCode;

  /// No description provided for @sentCode.
  ///
  /// In zh, this message translates to:
  /// **'验证码已发送，请检查邮箱'**
  String get sentCode;

  /// No description provided for @resendCode.
  ///
  /// In zh, this message translates to:
  /// **'{seconds} 秒后重发'**
  String resendCode(int seconds);

  /// No description provided for @newPassword.
  ///
  /// In zh, this message translates to:
  /// **'新密码'**
  String get newPassword;

  /// No description provided for @confirmPassword.
  ///
  /// In zh, this message translates to:
  /// **'确认密码'**
  String get confirmPassword;

  /// No description provided for @passwordMismatch.
  ///
  /// In zh, this message translates to:
  /// **'两次输入的密码不一致'**
  String get passwordMismatch;

  /// No description provided for @registerSuccess.
  ///
  /// In zh, this message translates to:
  /// **'注册成功，请登录'**
  String get registerSuccess;

  /// No description provided for @resetSuccess.
  ///
  /// In zh, this message translates to:
  /// **'密码已重置，请重新登录'**
  String get resetSuccess;

  /// No description provided for @invalidCode.
  ///
  /// In zh, this message translates to:
  /// **'验证码错误或已过期，请重新获取'**
  String get invalidCode;

  /// No description provided for @emailTaken.
  ///
  /// In zh, this message translates to:
  /// **'该邮箱已注册，可直接登录或找回密码'**
  String get emailTaken;

  /// No description provided for @emailUnknown.
  ///
  /// In zh, this message translates to:
  /// **'该邮箱尚未注册'**
  String get emailUnknown;

  /// No description provided for @passwordRejected.
  ///
  /// In zh, this message translates to:
  /// **'密码不符合要求，请换一个密码'**
  String get passwordRejected;

  /// No description provided for @accountRequestFailed.
  ///
  /// In zh, this message translates to:
  /// **'操作失败，请检查填写的内容后重试'**
  String get accountRequestFailed;

  /// No description provided for @agreeDocuments.
  ///
  /// In zh, this message translates to:
  /// **'我已阅读并同意 OTTOhub 的隐私政策和用户协议'**
  String get agreeDocuments;

  /// No description provided for @serviceTerms.
  ///
  /// In zh, this message translates to:
  /// **'用户协议'**
  String get serviceTerms;

  /// No description provided for @servicePrivacy.
  ///
  /// In zh, this message translates to:
  /// **'隐私政策'**
  String get servicePrivacy;

  /// No description provided for @documentFromDownload.
  ///
  /// In zh, this message translates to:
  /// **'主站文件暂不可用，当前显示 OTTOhub 下载中心版本。'**
  String get documentFromDownload;

  /// No description provided for @accountNumber.
  ///
  /// In zh, this message translates to:
  /// **'UID {id}'**
  String accountNumber(String id);

  /// No description provided for @creatorIntroHint.
  ///
  /// In zh, this message translates to:
  /// **'简单介绍视频内容，支持 Markdown'**
  String get creatorIntroHint;

  /// No description provided for @postEditorHint.
  ///
  /// In zh, this message translates to:
  /// **'支持 Markdown'**
  String get postEditorHint;

  /// No description provided for @openDestination.
  ///
  /// In zh, this message translates to:
  /// **'启动时打开的页面'**
  String get openDestination;

  /// No description provided for @lastDestination.
  ///
  /// In zh, this message translates to:
  /// **'上次使用的页面（无痕时除外）'**
  String get lastDestination;

  /// No description provided for @homeStartTab.
  ///
  /// In zh, this message translates to:
  /// **'首页默认频道'**
  String get homeStartTab;

  /// No description provided for @timelineStartTab.
  ///
  /// In zh, this message translates to:
  /// **'动态默认栏目'**
  String get timelineStartTab;

  /// No description provided for @discoverStartTab.
  ///
  /// In zh, this message translates to:
  /// **'发现默认栏目'**
  String get discoverStartTab;

  /// No description provided for @smartTimeline.
  ///
  /// In zh, this message translates to:
  /// **'登录后看关注，游客看全部'**
  String get smartTimeline;

  /// No description provided for @navigationHint.
  ///
  /// In zh, this message translates to:
  /// **'按顺序显示入口，至少保留两项。「我的」保留设置入口。'**
  String get navigationHint;

  /// No description provided for @availableItems.
  ///
  /// In zh, this message translates to:
  /// **'可添加'**
  String get availableItems;

  /// No description provided for @selectedItems.
  ///
  /// In zh, this message translates to:
  /// **'已显示'**
  String get selectedItems;

  /// No description provided for @addName.
  ///
  /// In zh, this message translates to:
  /// **'添加{name}'**
  String addName(String name);

  /// No description provided for @profileShortcuts.
  ///
  /// In zh, this message translates to:
  /// **'我的快捷入口'**
  String get profileShortcuts;

  /// No description provided for @profileShortcutHint.
  ///
  /// In zh, this message translates to:
  /// **'选择账号卡片下方的入口并排序。可以全部隐藏。'**
  String get profileShortcutHint;

  /// No description provided for @profileColumns.
  ///
  /// In zh, this message translates to:
  /// **'每行最多显示'**
  String get profileColumns;

  /// No description provided for @previewLimit.
  ///
  /// In zh, this message translates to:
  /// **'每组预览视频数'**
  String get previewLimit;

  /// No description provided for @previewAmount.
  ///
  /// In zh, this message translates to:
  /// **'{count} 个'**
  String previewAmount(int count);

  /// No description provided for @themeShortcut.
  ///
  /// In zh, this message translates to:
  /// **'显示主题切换按钮'**
  String get themeShortcut;

  /// No description provided for @showSearchAvatar.
  ///
  /// In zh, this message translates to:
  /// **'搜索栏显示头像'**
  String get showSearchAvatar;

  /// No description provided for @showSearchMessages.
  ///
  /// In zh, this message translates to:
  /// **'搜索栏显示消息入口'**
  String get showSearchMessages;

  /// No description provided for @fullscreenShortcuts.
  ///
  /// In zh, this message translates to:
  /// **'全屏按钮排序与显示'**
  String get fullscreenShortcuts;

  /// No description provided for @fullscreenShortcutHint.
  ///
  /// In zh, this message translates to:
  /// **'选择全屏右上角的操作并排序。不能缓存的视频会自动略过缓存按钮。'**
  String get fullscreenShortcutHint;

  /// No description provided for @defaultSearchTab.
  ///
  /// In zh, this message translates to:
  /// **'默认搜索范围'**
  String get defaultSearchTab;

  /// No description provided for @focusSearch.
  ///
  /// In zh, this message translates to:
  /// **'打开搜索时自动聚焦输入框'**
  String get focusSearch;

  /// No description provided for @displaySearchHistory.
  ///
  /// In zh, this message translates to:
  /// **'显示搜索历史'**
  String get displaySearchHistory;

  /// No description provided for @displaySearchHistoryHelp.
  ///
  /// In zh, this message translates to:
  /// **'隐藏后保留历史记录，无痕浏览时始终隐藏'**
  String get displaySearchHistoryHelp;

  /// No description provided for @tvHistory.
  ///
  /// In zh, this message translates to:
  /// **'侧栏显示观看历史'**
  String get tvHistory;

  /// No description provided for @tvSaved.
  ///
  /// In zh, this message translates to:
  /// **'侧栏显示稍后再看'**
  String get tvSaved;

  /// No description provided for @showViews.
  ///
  /// In zh, this message translates to:
  /// **'显示播放量和直播人数'**
  String get showViews;

  /// No description provided for @showLikes.
  ///
  /// In zh, this message translates to:
  /// **'显示点赞数'**
  String get showLikes;

  /// No description provided for @showDuration.
  ///
  /// In zh, this message translates to:
  /// **'显示视频时长'**
  String get showDuration;

  /// No description provided for @showDate.
  ///
  /// In zh, this message translates to:
  /// **'显示发布日期'**
  String get showDate;

  /// No description provided for @showDateHelp.
  ///
  /// In zh, this message translates to:
  /// **'显示在封面下方或右侧，宽度不足时自动省略'**
  String get showDateHelp;

  /// No description provided for @queueBadge.
  ///
  /// In zh, this message translates to:
  /// **'封面显示稍后再看标记'**
  String get queueBadge;

  /// No description provided for @submitVideoHint.
  ///
  /// In zh, this message translates to:
  /// **'向 OTTOhub 投稿视频'**
  String get submitVideoHint;

  /// No description provided for @noChatMessages.
  ///
  /// In zh, this message translates to:
  /// **'聊天室还没有消息'**
  String get noChatMessages;

  /// No description provided for @channelHeading.
  ///
  /// In zh, this message translates to:
  /// **'频道广场'**
  String get channelHeading;

  /// No description provided for @channelIntro.
  ///
  /// In zh, this message translates to:
  /// **'浏览频道，找到共同话题'**
  String get channelIntro;

  /// No description provided for @siteMotto.
  ///
  /// In zh, this message translates to:
  /// **'视频与社区'**
  String get siteMotto;

  /// No description provided for @memeGlossary.
  ///
  /// In zh, this message translates to:
  /// **'梗体中文对照表'**
  String get memeGlossary;

  /// No description provided for @memeGlossaryHint.
  ///
  /// In zh, this message translates to:
  /// **'搜索普通说法或梗体用词'**
  String get memeGlossaryHint;

  /// No description provided for @memeGuide.
  ///
  /// In zh, this message translates to:
  /// **'打开开关使用梗体，关闭后该条用简体中文。'**
  String get memeGuide;

  /// No description provided for @memeInactive.
  ///
  /// In zh, this message translates to:
  /// **'这些选择会在使用梗体中文时生效。'**
  String get memeInactive;

  /// No description provided for @memeCount.
  ///
  /// In zh, this message translates to:
  /// **'已启用 {count} 条'**
  String memeCount(int count);

  /// No description provided for @memeEmpty.
  ///
  /// In zh, this message translates to:
  /// **'没有匹配的词条'**
  String get memeEmpty;

  /// No description provided for @memeDisabled.
  ///
  /// In zh, this message translates to:
  /// **'已关闭'**
  String get memeDisabled;

  /// No description provided for @memeEnableAll.
  ///
  /// In zh, this message translates to:
  /// **'全部开启'**
  String get memeEnableAll;

  /// No description provided for @memeRestore.
  ///
  /// In zh, this message translates to:
  /// **'已恢复全部梗体用词'**
  String get memeRestore;

  /// No description provided for @memeWeb.
  ///
  /// In zh, this message translates to:
  /// **'官方网页'**
  String get memeWeb;

  /// No description provided for @memeAndroid.
  ///
  /// In zh, this message translates to:
  /// **'官方安卓端'**
  String get memeAndroid;

  /// No description provided for @memeSekiya.
  ///
  /// In zh, this message translates to:
  /// **'本应用改写'**
  String get memeSekiya;

  /// No description provided for @memeOnlyOfficial.
  ///
  /// In zh, this message translates to:
  /// **'仅保留官方原句'**
  String get memeOnlyOfficial;

  /// No description provided for @memeFiltered.
  ///
  /// In zh, this message translates to:
  /// **'已改为仅使用官方原句'**
  String get memeFiltered;

  /// No description provided for @memeOriginal.
  ///
  /// In zh, this message translates to:
  /// **'官方原句'**
  String get memeOriginal;

  /// No description provided for @hotPostsLabel.
  ///
  /// In zh, this message translates to:
  /// **'热门'**
  String get hotPostsLabel;

  /// No description provided for @memeSectionAccount.
  ///
  /// In zh, this message translates to:
  /// **'账号与登录'**
  String get memeSectionAccount;

  /// No description provided for @memeSectionFavorites.
  ///
  /// In zh, this message translates to:
  /// **'收藏与预览'**
  String get memeSectionFavorites;

  /// No description provided for @memeSectionDiscovery.
  ///
  /// In zh, this message translates to:
  /// **'浏览与搜索'**
  String get memeSectionDiscovery;

  /// No description provided for @memeSectionPlayer.
  ///
  /// In zh, this message translates to:
  /// **'播放与历史'**
  String get memeSectionPlayer;

  /// No description provided for @memeSectionBullets.
  ///
  /// In zh, this message translates to:
  /// **'弹幕'**
  String get memeSectionBullets;

  /// No description provided for @memeSectionConversation.
  ///
  /// In zh, this message translates to:
  /// **'评论与消息'**
  String get memeSectionConversation;

  /// No description provided for @memeSectionCreator.
  ///
  /// In zh, this message translates to:
  /// **'创作'**
  String get memeSectionCreator;

  /// No description provided for @memeSectionAppearance.
  ///
  /// In zh, this message translates to:
  /// **'外观'**
  String get memeSectionAppearance;

  /// No description provided for @favoriteVideos.
  ///
  /// In zh, this message translates to:
  /// **'收藏视频'**
  String get favoriteVideos;

  /// No description provided for @favoritePosts.
  ///
  /// In zh, this message translates to:
  /// **'收藏动态'**
  String get favoritePosts;

  /// No description provided for @favoriteStartTab.
  ///
  /// In zh, this message translates to:
  /// **'打开我的收藏时显示'**
  String get favoriteStartTab;

  /// No description provided for @noFavoritePosts.
  ///
  /// In zh, this message translates to:
  /// **'还没有收藏动态'**
  String get noFavoritePosts;

  /// No description provided for @favoritePostsHelp.
  ///
  /// In zh, this message translates to:
  /// **'在动态详情点「收藏」，就能在这里找到它。'**
  String get favoritePostsHelp;

  /// No description provided for @favoriteError.
  ///
  /// In zh, this message translates to:
  /// **'收藏操作失败'**
  String get favoriteError;

  /// No description provided for @favoriteListError.
  ///
  /// In zh, this message translates to:
  /// **'获取收藏列表失败，请稍后重试'**
  String get favoriteListError;

  /// No description provided for @bulletSendError.
  ///
  /// In zh, this message translates to:
  /// **'弹幕发送失败'**
  String get bulletSendError;

  /// No description provided for @bulletPosition.
  ///
  /// In zh, this message translates to:
  /// **'弹幕位置'**
  String get bulletPosition;

  /// No description provided for @bulletColor.
  ///
  /// In zh, this message translates to:
  /// **'弹幕颜色'**
  String get bulletColor;

  /// No description provided for @retapAction.
  ///
  /// In zh, this message translates to:
  /// **'再次点当前导航'**
  String get retapAction;

  /// No description provided for @retapOff.
  ///
  /// In zh, this message translates to:
  /// **'保持当前位置'**
  String get retapOff;

  /// No description provided for @retapTop.
  ///
  /// In zh, this message translates to:
  /// **'回到顶部'**
  String get retapTop;

  /// No description provided for @retapRefresh.
  ///
  /// In zh, this message translates to:
  /// **'回到顶部，已在顶部时刷新'**
  String get retapRefresh;

  /// No description provided for @tvFavorites.
  ///
  /// In zh, this message translates to:
  /// **'侧栏显示我的收藏'**
  String get tvFavorites;

  /// No description provided for @tvDownloads.
  ///
  /// In zh, this message translates to:
  /// **'侧栏显示离线缓存'**
  String get tvDownloads;

  /// No description provided for @serviceRules.
  ///
  /// In zh, this message translates to:
  /// **'平台内容审核规范'**
  String get serviceRules;

  /// No description provided for @chatConnecting.
  ///
  /// In zh, this message translates to:
  /// **'正在连接聊天室…'**
  String get chatConnecting;

  /// No description provided for @chatReady.
  ///
  /// In zh, this message translates to:
  /// **'已连接'**
  String get chatReady;

  /// No description provided for @chatRetrying.
  ///
  /// In zh, this message translates to:
  /// **'正在等待重连'**
  String get chatRetrying;

  /// No description provided for @chatDenied.
  ///
  /// In zh, this message translates to:
  /// **'无法进入，请检查主站登录状态'**
  String get chatDenied;

  /// No description provided for @chatOffline.
  ///
  /// In zh, this message translates to:
  /// **'已断开'**
  String get chatOffline;

  /// No description provided for @chatReadOnly.
  ///
  /// In zh, this message translates to:
  /// **'只读模式'**
  String get chatReadOnly;

  /// No description provided for @chatReconnect.
  ///
  /// In zh, this message translates to:
  /// **'重新连接'**
  String get chatReconnect;

  /// No description provided for @chatOnline.
  ///
  /// In zh, this message translates to:
  /// **'{count} 人在线'**
  String chatOnline(int count);

  /// No description provided for @chatMuted.
  ///
  /// In zh, this message translates to:
  /// **'你已被禁言'**
  String get chatMuted;

  /// No description provided for @chatUntil.
  ///
  /// In zh, this message translates to:
  /// **'禁言至 {time}'**
  String chatUntil(String time);

  /// No description provided for @chatPin.
  ///
  /// In zh, this message translates to:
  /// **'置顶公告'**
  String get chatPin;

  /// No description provided for @chatHint.
  ///
  /// In zh, this message translates to:
  /// **'发到公共聊天室'**
  String get chatHint;

  /// No description provided for @chatOptions.
  ///
  /// In zh, this message translates to:
  /// **'聊天室设置'**
  String get chatOptions;

  /// No description provided for @chatBlocked.
  ///
  /// In zh, this message translates to:
  /// **'聊天室屏蔽名单'**
  String get chatBlocked;

  /// No description provided for @chatNoBlocks.
  ///
  /// In zh, this message translates to:
  /// **'聊天室屏蔽名单为空'**
  String get chatNoBlocks;

  /// No description provided for @chatBlock.
  ///
  /// In zh, this message translates to:
  /// **'在聊天室屏蔽'**
  String get chatBlock;

  /// No description provided for @chatBlockHelp.
  ///
  /// In zh, this message translates to:
  /// **'在聊天室屏蔽 {name} 的消息和引用，主站的关注和屏蔽不受影响。'**
  String chatBlockHelp(String name);

  /// No description provided for @chatDelete.
  ///
  /// In zh, this message translates to:
  /// **'删除自己发出的这条公开消息？'**
  String get chatDelete;

  /// No description provided for @chatUnknown.
  ///
  /// In zh, this message translates to:
  /// **'未收到发送确认。请先查看消息列表，再决定是否重发。'**
  String get chatUnknown;

  /// No description provided for @chatRefused.
  ///
  /// In zh, this message translates to:
  /// **'发送失败，草稿已保留'**
  String get chatRefused;

  /// No description provided for @chatTooFast.
  ///
  /// In zh, this message translates to:
  /// **'发送太频繁，稍后再试'**
  String get chatTooFast;

  /// No description provided for @chatSensitive.
  ///
  /// In zh, this message translates to:
  /// **'消息未通过内容检查，请修改'**
  String get chatSensitive;

  /// No description provided for @chatQuoteInvalid.
  ///
  /// In zh, this message translates to:
  /// **'原消息不可用，请取消引用'**
  String get chatQuoteInvalid;

  /// No description provided for @chatQuoteHidden.
  ///
  /// In zh, this message translates to:
  /// **'原消息已删除或被屏蔽'**
  String get chatQuoteHidden;

  /// No description provided for @chatLimit.
  ///
  /// In zh, this message translates to:
  /// **'消息最多 300 字，部分表情占两格'**
  String get chatLimit;

  /// No description provided for @chatActionFailed.
  ///
  /// In zh, this message translates to:
  /// **'操作未确认，请刷新后检查'**
  String get chatActionFailed;

  /// No description provided for @chatTime.
  ///
  /// In zh, this message translates to:
  /// **'显示发送时间'**
  String get chatTime;

  /// No description provided for @chatPinned.
  ///
  /// In zh, this message translates to:
  /// **'显示置顶公告'**
  String get chatPinned;

  /// No description provided for @chatCompact.
  ///
  /// In zh, this message translates to:
  /// **'紧凑排列消息'**
  String get chatCompact;

  /// No description provided for @chatEnter.
  ///
  /// In zh, this message translates to:
  /// **'按回车发送'**
  String get chatEnter;

  /// No description provided for @chatRoomHelp.
  ///
  /// In zh, this message translates to:
  /// **'公开消息对聊天室成员可见。请勿发送密码、验证码或联系方式。'**
  String get chatRoomHelp;

  /// No description provided for @pageTabs.
  ///
  /// In zh, this message translates to:
  /// **'页面栏目'**
  String get pageTabs;

  /// No description provided for @pageTabHelp.
  ///
  /// In zh, this message translates to:
  /// **'调整栏目顺序，至少保留一项。隐藏默认栏目后会打开第一项。'**
  String get pageTabHelp;

  /// No description provided for @timelineTabs.
  ///
  /// In zh, this message translates to:
  /// **'动态栏目'**
  String get timelineTabs;

  /// No description provided for @exploreTabs.
  ///
  /// In zh, this message translates to:
  /// **'发现栏目'**
  String get exploreTabs;

  /// No description provided for @searchTabs.
  ///
  /// In zh, this message translates to:
  /// **'搜索分类'**
  String get searchTabs;

  /// No description provided for @messagesTabs.
  ///
  /// In zh, this message translates to:
  /// **'消息栏目'**
  String get messagesTabs;

  /// No description provided for @authorTabs.
  ///
  /// In zh, this message translates to:
  /// **'个人空间作品栏目'**
  String get authorTabs;

  /// No description provided for @studioTabs.
  ///
  /// In zh, this message translates to:
  /// **'创作中心栏目'**
  String get studioTabs;

  /// No description provided for @collectionTabs.
  ///
  /// In zh, this message translates to:
  /// **'{name}栏目'**
  String collectionTabs(String name);

  /// No description provided for @hiddenWorks.
  ///
  /// In zh, this message translates to:
  /// **'当前显示的栏目中没有公开作品'**
  String get hiddenWorks;

  /// No description provided for @editTabs.
  ///
  /// In zh, this message translates to:
  /// **'编辑栏目'**
  String get editTabs;

  /// No description provided for @reportContent.
  ///
  /// In zh, this message translates to:
  /// **'举报'**
  String get reportContent;

  /// No description provided for @reportTarget.
  ///
  /// In zh, this message translates to:
  /// **'举报对象'**
  String get reportTarget;

  /// No description provided for @reportTip.
  ///
  /// In zh, this message translates to:
  /// **'请说明具体问题，避免填写联系方式等隐私信息。提交后由平台处理。'**
  String get reportTip;

  /// No description provided for @reportReason.
  ///
  /// In zh, this message translates to:
  /// **'举报原因'**
  String get reportReason;

  /// No description provided for @reportSend.
  ///
  /// In zh, this message translates to:
  /// **'提交举报'**
  String get reportSend;

  /// No description provided for @reportDone.
  ///
  /// In zh, this message translates to:
  /// **'举报已提交给平台'**
  String get reportDone;

  /// No description provided for @reportFailed.
  ///
  /// In zh, this message translates to:
  /// **'未确认提交成功，已保留填写内容'**
  String get reportFailed;

  /// No description provided for @reportVideo.
  ///
  /// In zh, this message translates to:
  /// **'视频'**
  String get reportVideo;

  /// No description provided for @reportPost.
  ///
  /// In zh, this message translates to:
  /// **'动态'**
  String get reportPost;

  /// No description provided for @reportVideoComment.
  ///
  /// In zh, this message translates to:
  /// **'视频评论'**
  String get reportVideoComment;

  /// No description provided for @reportPostComment.
  ///
  /// In zh, this message translates to:
  /// **'动态评论'**
  String get reportPostComment;

  /// No description provided for @reportAvatar.
  ///
  /// In zh, this message translates to:
  /// **'头像'**
  String get reportAvatar;

  /// No description provided for @reportHorizontal.
  ///
  /// In zh, this message translates to:
  /// **'横版封面'**
  String get reportHorizontal;

  /// No description provided for @reportVertical.
  ///
  /// In zh, this message translates to:
  /// **'竖版封面'**
  String get reportVertical;

  /// No description provided for @reportMedia.
  ///
  /// In zh, this message translates to:
  /// **'素材'**
  String get reportMedia;

  /// No description provided for @siteBlocks.
  ///
  /// In zh, this message translates to:
  /// **'主站黑名单'**
  String get siteBlocks;

  /// No description provided for @siteBlock.
  ///
  /// In zh, this message translates to:
  /// **'主站拉黑'**
  String get siteBlock;

  /// No description provided for @siteUnblock.
  ///
  /// In zh, this message translates to:
  /// **'解除主站拉黑'**
  String get siteUnblock;

  /// No description provided for @siteBlocksHelp.
  ///
  /// In zh, this message translates to:
  /// **'同步到 OTTOhub 账号。聊天室屏蔽和本机视频过滤单独管理。'**
  String get siteBlocksHelp;

  /// No description provided for @siteNoBlocks.
  ///
  /// In zh, this message translates to:
  /// **'主站黑名单为空'**
  String get siteNoBlocks;

  /// No description provided for @siteActions.
  ///
  /// In zh, this message translates to:
  /// **'用户安全选项'**
  String get siteActions;

  /// No description provided for @siteBlockFailed.
  ///
  /// In zh, this message translates to:
  /// **'主站操作未确认，请稍后检查黑名单'**
  String get siteBlockFailed;

  /// No description provided for @editProfile.
  ///
  /// In zh, this message translates to:
  /// **'编辑个人资料'**
  String get editProfile;

  /// No description provided for @profileName.
  ///
  /// In zh, this message translates to:
  /// **'昵称'**
  String get profileName;

  /// No description provided for @profileBio.
  ///
  /// In zh, this message translates to:
  /// **'个人简介'**
  String get profileBio;

  /// No description provided for @profilePublic.
  ///
  /// In zh, this message translates to:
  /// **'昵称和简介会显示在你的公开个人空间。'**
  String get profilePublic;

  /// No description provided for @profileImages.
  ///
  /// In zh, this message translates to:
  /// **'头像与空间封面'**
  String get profileImages;

  /// No description provided for @profileImagesHelp.
  ///
  /// In zh, this message translates to:
  /// **'更换头像、横版封面或竖版封面'**
  String get profileImagesHelp;

  /// No description provided for @profileImageReviewHelp.
  ///
  /// In zh, this message translates to:
  /// **'横版封面用于较宽的布局，竖版用于较窄的布局。图片提交后可能需要审核才会公开显示。'**
  String get profileImageReviewHelp;

  /// No description provided for @profileImagePreview.
  ///
  /// In zh, this message translates to:
  /// **'{name}预览'**
  String profileImagePreview(String name);

  /// No description provided for @profileImageSubmit.
  ///
  /// In zh, this message translates to:
  /// **'提交图片'**
  String get profileImageSubmit;

  /// No description provided for @profileImageSubmitted.
  ///
  /// In zh, this message translates to:
  /// **'{name}已提交，公开展示以审核结果为准。'**
  String profileImageSubmitted(String name);

  /// No description provided for @profileImageTooLarge.
  ///
  /// In zh, this message translates to:
  /// **'请选择不超过 10 MB 的图片。'**
  String get profileImageTooLarge;

  /// No description provided for @profileImagePickFailed.
  ///
  /// In zh, this message translates to:
  /// **'无法读取图片，请换一张重试。'**
  String get profileImagePickFailed;

  /// No description provided for @profileImageUploadFailed.
  ///
  /// In zh, this message translates to:
  /// **'未能确认图片已提交。{issue}'**
  String profileImageUploadFailed(String issue);

  /// No description provided for @profileSaved.
  ///
  /// In zh, this message translates to:
  /// **'个人资料已更新'**
  String get profileSaved;

  /// No description provided for @profileError.
  ///
  /// In zh, this message translates to:
  /// **'资料未确认保存，请检查内容后重试'**
  String get profileError;

  /// No description provided for @profileSaveConfirm.
  ///
  /// In zh, this message translates to:
  /// **'将这些修改保存到 OTTOhub？'**
  String get profileSaveConfirm;

  /// No description provided for @profileDiscard.
  ///
  /// In zh, this message translates to:
  /// **'放弃本次资料修改？'**
  String get profileDiscard;

  /// No description provided for @profileLeave.
  ///
  /// In zh, this message translates to:
  /// **'放弃修改'**
  String get profileLeave;

  /// No description provided for @privacyCenter.
  ///
  /// In zh, this message translates to:
  /// **'隐私与社区安全'**
  String get privacyCenter;

  /// No description provided for @privacyEntryHint.
  ///
  /// In zh, this message translates to:
  /// **'数据使用、清理记录、服务条款、审核规范与账号注销'**
  String get privacyEntryHint;

  /// No description provided for @clientNotice.
  ///
  /// In zh, this message translates to:
  /// **'Sekiya 数据使用说明'**
  String get clientNotice;

  /// No description provided for @clientIndependent.
  ///
  /// In zh, this message translates to:
  /// **'Sekiya 是第三方客户端。浏览时会向 OTTOhub、图片和音视频服务请求内容，服务方可接收 IP 地址和请求的内容标识。搜索词会发给搜索服务。'**
  String get clientIndependent;

  /// No description provided for @clientAccounts.
  ///
  /// In zh, this message translates to:
  /// **'登录信息会发给所选站点。选择记住登录时，登录凭据保存在系统安全存储中。客户端不保存密码。主站和 otoo.live 的登录分别管理，退出其中一个不会退出另一个。'**
  String get clientAccounts;

  /// No description provided for @clientLocal.
  ///
  /// In zh, this message translates to:
  /// **'设置保存在设备上。观看进度、搜索历史、稍后再看、过滤规则和下载按账号区分。退出后这些本机数据仍会保留。登录后播放进度也可同步到主站。'**
  String get clientLocal;

  /// No description provided for @clientCommunity.
  ///
  /// In zh, this message translates to:
  /// **'发布的动态、评论、弹幕和聊天室发言可能公开。进入聊天室会用主站登录凭据换取聊天会话。私信和举报发送给平台。未发送的聊天草稿只放在内存中。选择上传的文件会发给平台或其存储服务。'**
  String get clientCommunity;

  /// No description provided for @clientOther.
  ///
  /// In zh, this message translates to:
  /// **'直播由 otoo.live 和对应播放线路提供。分享会把所选内容交给系统分享功能，复制会写入剪贴板。无痕模式会暂停记录搜索和播放进度，仍会向服务方请求内容。'**
  String get clientOther;

  /// No description provided for @localData.
  ///
  /// In zh, this message translates to:
  /// **'管理本机数据'**
  String get localData;

  /// No description provided for @localDataHelp.
  ///
  /// In zh, this message translates to:
  /// **'仅影响当前账号的本机记录。云端数据、下载文件和稍后再看分别管理。'**
  String get localDataHelp;

  /// No description provided for @accountRights.
  ///
  /// In zh, this message translates to:
  /// **'账号资料与注销'**
  String get accountRights;

  /// No description provided for @accountRightsHelp.
  ///
  /// In zh, this message translates to:
  /// **'要申请注销 OTTOhub 账号，请在官方客户端的反馈入口联系平台，具体以最新隐私政策为准。退出登录或清空本机记录都不会注销账号。直播账号请单独联系 otoo.live。'**
  String get accountRightsHelp;

  /// No description provided for @communityHelp.
  ///
  /// In zh, this message translates to:
  /// **'举报与屏蔽'**
  String get communityHelp;

  /// No description provided for @communityHelpText.
  ///
  /// In zh, this message translates to:
  /// **'在视频、动态、评论或素材上选择举报。通过个人空间右上角菜单可拉黑用户或举报头像和封面。聊天室里点按消息可屏蔽发言人。对于没有举报入口的内容，请在官方客户端反馈并说明内容编号。'**
  String get communityHelpText;

  /// No description provided for @platformDocuments.
  ///
  /// In zh, this message translates to:
  /// **'OTTOhub 服务文件'**
  String get platformDocuments;

  /// No description provided for @siteChangeBlock.
  ///
  /// In zh, this message translates to:
  /// **'主站拉黑或解除拉黑'**
  String get siteChangeBlock;

  /// No description provided for @bulletReports.
  ///
  /// In zh, this message translates to:
  /// **'举报弹幕'**
  String get bulletReports;

  /// No description provided for @bulletReportHint.
  ///
  /// In zh, this message translates to:
  /// **'选择要举报的弹幕'**
  String get bulletReportHint;

  /// No description provided for @levelPoints.
  ///
  /// In zh, this message translates to:
  /// **'{count} 经验'**
  String levelPoints(int count);

  /// No description provided for @nextLevel.
  ///
  /// In zh, this message translates to:
  /// **'还差 {count} 经验升级'**
  String nextLevel(int count);

  /// No description provided for @creatorFilter.
  ///
  /// In zh, this message translates to:
  /// **'选择 UP 主'**
  String get creatorFilter;

  /// No description provided for @moreCreators.
  ///
  /// In zh, this message translates to:
  /// **'更多 UP 主'**
  String get moreCreators;

  /// No description provided for @creatorEmpty.
  ///
  /// In zh, this message translates to:
  /// **'这位 UP 主还没有动态'**
  String get creatorEmpty;

  /// No description provided for @creatorRetry.
  ///
  /// In zh, this message translates to:
  /// **'重新加载 UP 主'**
  String get creatorRetry;

  /// No description provided for @mdHeading.
  ///
  /// In zh, this message translates to:
  /// **'二级标题'**
  String get mdHeading;

  /// No description provided for @mdBold.
  ///
  /// In zh, this message translates to:
  /// **'粗体'**
  String get mdBold;

  /// No description provided for @mdItalic.
  ///
  /// In zh, this message translates to:
  /// **'斜体'**
  String get mdItalic;

  /// No description provided for @mdStrike.
  ///
  /// In zh, this message translates to:
  /// **'删除线'**
  String get mdStrike;

  /// No description provided for @mdQuote.
  ///
  /// In zh, this message translates to:
  /// **'引用段落'**
  String get mdQuote;

  /// No description provided for @mdList.
  ///
  /// In zh, this message translates to:
  /// **'无序列表'**
  String get mdList;

  /// No description provided for @mdOrdered.
  ///
  /// In zh, this message translates to:
  /// **'有序列表'**
  String get mdOrdered;

  /// No description provided for @mdCode.
  ///
  /// In zh, this message translates to:
  /// **'行内代码'**
  String get mdCode;

  /// No description provided for @mdBlock.
  ///
  /// In zh, this message translates to:
  /// **'代码块'**
  String get mdBlock;

  /// No description provided for @mdLink.
  ///
  /// In zh, this message translates to:
  /// **'插入链接'**
  String get mdLink;

  /// No description provided for @mdUndo.
  ///
  /// In zh, this message translates to:
  /// **'撤销编辑'**
  String get mdUndo;

  /// No description provided for @mdRedo.
  ///
  /// In zh, this message translates to:
  /// **'重做编辑'**
  String get mdRedo;

  /// No description provided for @preloadPage.
  ///
  /// In zh, this message translates to:
  /// **'预测性加载'**
  String get preloadPage;

  /// No description provided for @preloadPageHelp.
  ///
  /// In zh, this message translates to:
  /// **'按滚动速度为公开列表预加载下一页，可能增加流量消耗。无痕浏览时停用。'**
  String get preloadPageHelp;

  /// No description provided for @messageBadge.
  ///
  /// In zh, this message translates to:
  /// **'消息入口角标'**
  String get messageBadge;

  /// No description provided for @badgeDot.
  ///
  /// In zh, this message translates to:
  /// **'红点'**
  String get badgeDot;

  /// No description provided for @badgeNumber.
  ///
  /// In zh, this message translates to:
  /// **'未读数量'**
  String get badgeNumber;

  /// No description provided for @splitLine.
  ///
  /// In zh, this message translates to:
  /// **'显示分栏分割线'**
  String get splitLine;

  /// No description provided for @splitLineHelp.
  ///
  /// In zh, this message translates to:
  /// **'关闭后只保留拖动手柄，双击手柄可恢复默认比例'**
  String get splitLineHelp;

  /// No description provided for @videoAutoplayHelp.
  ///
  /// In zh, this message translates to:
  /// **'打开视频详情或离线视频时自动播放'**
  String get videoAutoplayHelp;

  /// No description provided for @liveAutoplay.
  ///
  /// In zh, this message translates to:
  /// **'进入直播间自动播放'**
  String get liveAutoplay;

  /// No description provided for @switchAccount.
  ///
  /// In zh, this message translates to:
  /// **'切换账号'**
  String get switchAccount;

  /// No description provided for @addAccount.
  ///
  /// In zh, this message translates to:
  /// **'添加账号'**
  String get addAccount;

  /// No description provided for @currentAccount.
  ///
  /// In zh, this message translates to:
  /// **'当前账号'**
  String get currentAccount;

  /// No description provided for @removeAccount.
  ///
  /// In zh, this message translates to:
  /// **'移除账号'**
  String get removeAccount;

  /// No description provided for @removeAccountHelp.
  ///
  /// In zh, this message translates to:
  /// **'移除此设备上的登录信息，仍会保留该账号的本地记录。'**
  String get removeAccountHelp;

  /// No description provided for @accountSwitchHelp.
  ///
  /// In zh, this message translates to:
  /// **'勾选「保持登录」的 OTTOhub 账号可以直接切换。'**
  String get accountSwitchHelp;

  /// No description provided for @temporaryAccount.
  ///
  /// In zh, this message translates to:
  /// **'当前账号未保持登录，切换后需要重新登录。'**
  String get temporaryAccount;

  /// No description provided for @mainExpired.
  ///
  /// In zh, this message translates to:
  /// **'账号登录已过期，请重新登录'**
  String get mainExpired;

  /// No description provided for @relations.
  ///
  /// In zh, this message translates to:
  /// **'关注与粉丝'**
  String get relations;

  /// No description provided for @noFollowingUsers.
  ///
  /// In zh, this message translates to:
  /// **'还没有关注任何人'**
  String get noFollowingUsers;

  /// No description provided for @noFans.
  ///
  /// In zh, this message translates to:
  /// **'还没有粉丝'**
  String get noFans;

  /// No description provided for @noRelationAccess.
  ///
  /// In zh, this message translates to:
  /// **'该列表暂不可见'**
  String get noRelationAccess;

  /// No description provided for @firstSetup.
  ///
  /// In zh, this message translates to:
  /// **'初始设置'**
  String get firstSetup;

  /// No description provided for @welcomeTitle.
  ///
  /// In zh, this message translates to:
  /// **'欢迎使用 Sekiya'**
  String get welcomeTitle;

  /// No description provided for @welcomeHelp.
  ///
  /// In zh, this message translates to:
  /// **'先选一种顺眼的语言和外观，随时可以在设置里调整。'**
  String get welcomeHelp;

  /// No description provided for @welcomePlay.
  ///
  /// In zh, this message translates to:
  /// **'想怎么开始播放？'**
  String get welcomePlay;

  /// No description provided for @welcomePlayHelp.
  ///
  /// In zh, this message translates to:
  /// **'分别设置视频和直播，顺便选好消息提醒。'**
  String get welcomePlayHelp;

  /// No description provided for @welcomeAccount.
  ///
  /// In zh, this message translates to:
  /// **'登录或先逛逛'**
  String get welcomeAccount;

  /// No description provided for @welcomeAccountHelp.
  ///
  /// In zh, this message translates to:
  /// **'登录 OTTOhub 可查看关注动态、私信和云端收藏；登录 otoo.live 可参与直播聊天。也可以先以游客身份开始使用。'**
  String get welcomeAccountHelp;

  /// No description provided for @welcomeSkip.
  ///
  /// In zh, this message translates to:
  /// **'跳过'**
  String get welcomeSkip;

  /// No description provided for @welcomeNext.
  ///
  /// In zh, this message translates to:
  /// **'下一步'**
  String get welcomeNext;

  /// No description provided for @welcomeDone.
  ///
  /// In zh, this message translates to:
  /// **'开始使用'**
  String get welcomeDone;

  /// No description provided for @exportVideo.
  ///
  /// In zh, this message translates to:
  /// **'导出视频'**
  String get exportVideo;

  /// No description provided for @exportComplete.
  ///
  /// In zh, this message translates to:
  /// **'视频已导出'**
  String get exportComplete;

  /// No description provided for @exportFailed.
  ///
  /// In zh, this message translates to:
  /// **'导出失败，请检查文件和保存位置'**
  String get exportFailed;

  /// No description provided for @exportBusy.
  ///
  /// In zh, this message translates to:
  /// **'正在导出'**
  String get exportBusy;

  /// No description provided for @notificationsUnread.
  ///
  /// In zh, this message translates to:
  /// **'有未读消息'**
  String get notificationsUnread;

  /// No description provided for @markAllRead.
  ///
  /// In zh, this message translates to:
  /// **'全部已读'**
  String get markAllRead;
}

class _AppLocalizationsDelegate extends LocalizationsDelegate<AppLocalizations> {
  const _AppLocalizationsDelegate();

  @override
  Future<AppLocalizations> load(Locale locale) {
    return SynchronousFuture<AppLocalizations>(lookupAppLocalizations(locale));
  }

  @override
  bool isSupported(Locale locale) => <String>['en', 'zh'].contains(locale.languageCode);

  @override
  bool shouldReload(_AppLocalizationsDelegate old) => false;
}

AppLocalizations lookupAppLocalizations(Locale locale) {
  // Lookup logic when only language code is specified.
  switch (locale.languageCode) {
    case 'en':
      return AppLocalizationsEn();
    case 'zh':
      return AppLocalizationsZh();
  }

  throw FlutterError(
    'AppLocalizations.delegate failed to load unsupported locale "$locale". This is likely '
    'an issue with the localizations generation tool. Please file an issue '
    'on GitHub with a reproducible sample app and the gen-l10n configuration '
    'that was used.',
  );
}
