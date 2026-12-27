import 'package:flutter/widgets.dart';
import 'package:intl/intl.dart';

import '../domain/content.dart';
import '../domain/content_link.dart';
import 'generated/app_localizations.dart';
import 'generated/app_localizations_zh.dart';

extension InterfaceText on BuildContext {
  // Standalone widgets can also run inside a plain MaterialApp.
  static final _fallback = AppLocalizationsZh();
  AppLocalizations get l10n => AppLocalizations.of(this) ?? _fallback;
}

extension ContentLabels on AppLocalizations {
  String feed(Feed value) => switch (value) {
    Feed.live => live,
    Feed.recommended => recommended,
    Feed.popular => popular,
    Feed.hotPosts => hotPostsLabel,
    Feed.latest => latest,
    Feed.sections => sections,
    Feed.following || Feed.followingUsers => following,
    Feed.fans => followers,
    Feed.posts => allPosts,
    Feed.images || Feed.imagesFound || Feed.authorArt => illustrations,
    Feed.channels || Feed.channelsFound => channels,
    Feed.media => mediaLibrary,
    Feed.chat => chatRoom,
    Feed.videosFound => videos,
    Feed.postsFound || Feed.authorPosts => posts,
    Feed.usersFound => users,
    Feed.mediaFound || Feed.authorMedia => media,
    Feed.channelItems => channelItems,
    Feed.uploads => uploads,
    Feed.related => relatedVideos,
    Feed.comments || Feed.postComments => comments,
    Feed.favorites => favoriteVideos,
    Feed.favoritePosts => favoritePosts,
    Feed.cloudHistory => cloudHistory,
    Feed.inbox || Feed.conversation => inbox,
    Feed.notices => notifications,
    Feed.replies => replies,
    Feed.mentions => mentions,
    Feed.moderation => moderationLog,
    Feed.staffInvites => staffInvites,
    Feed.myVideos => manageVideos,
    Feed.myPosts => managePosts,
    Feed.myArt => manageArt,
    Feed.myMedia => manageMedia,
    Feed.myChannels => myChannels,
  };

  String statLabel(String value) => switch (value) {
    '播放' => playCount,
    '粉丝' => followers,
    '获赞' => likesReceived,
    '关注' => following,
    _ => value,
  };

  String link(ContentLink value) => switch (value.kind) {
    Kind.video => videoLink(value.id),
    Kind.post => postLink(value.id),
    Kind.user => userLink(value.id),
    Kind.live => liveLink(value.id),
    Kind.media => mediaLink(value.id),
    Kind.image => artLink(value.id),
    Kind.channel => channelLink(value.id),
    _ => value.id,
  };

  static final _englishCounts = NumberFormat.compact(locale: 'en');
  String countText(int value) =>
      localeName == 'en' ? _englishCounts.format(value) : compactCount(value);

  String dateText(String raw) => timelineDate(raw, todayLabel: today, yesterdayLabel: yesterday);

  // Source names double as lookup keys in Playback. Only localize their display.
  String source(String value) => switch (value) {
    '默认线路' => defaultSource,
    '海外线路' => overseasSource,
    '备用线路' => backupSource,
    '仅音频' => audioOnly,
    '离线缓存' => downloads,
    _ => _sourceIndex.hasMatch(value) ? sourceNumber(value.substring(3)) : value,
  };
  static final _sourceIndex = RegExp(r'^线路 (\d+)$');
}

// Only adapt the existing, app-defined status messages. Never run user-provided
// text through this mapping. Service and playback code do not need a BuildContext.
extension StatusLabels on AppLocalizations {
  String? feedIssue(Feed feed, String? message) =>
      Feed.relations.contains(feed) && message == '当前账号没有访问权限'
      ? noRelationAccess
      : Feed.collections.contains(feed) && message == '加载失败，请稍后重试'
      ? favoriteListError
      : optionalIssue(message);

  String composerIssue(String message, {required bool bullet}) =>
      bullet && message == '加载失败，请稍后重试' ? bulletSendError : sendFailed(issue(message));

  String interactionIssue(String message, {required bool favorite}) =>
      favorite && message == '加载失败，请稍后重试' ? favoriteError : issue(message);

  String? optionalIssue(String? message) => message == null ? null : issue(message);

  String issue(String message) => switch (message) {
    '本机登录已失效，请重新登录 otoo.live' => liveSessionExpired,
    '直播账号与主站 UID 不一致，请单独登录' => liveUidMismatch,
    '已登录，但系统无法更新安全存储' => sessionNotSaved,
    '登录失败，请检查账号和密码' => invalidLogin,
    '服务暂不可用，请稍后重试' => serviceUnavailable,
    '账号信息不完整，请稍后重试' => missingAccountDetails,
    '直播登录已过期，请重新登录 otoo.live' => liveExpired,
    '账号登录已过期，请重新登录' => mainExpired,
    '无法访问系统安全存储' => secureStorageUnavailable,
    '该线路未返回可缓存的视频文件' => sourceNotDownloadable,
    '无法校验视频长度，请切换线路' => lengthUnavailable,
    '视频分段信息错误，请重试或切换线路' => invalidSegment,
    '此视频暂无可缓存的直连线路' => noDownloadSource,
    '没有收到视频数据，请重试' => emptyVideo,
    '视频地址已失效，请重试' => expiredVideoLink,
    '视频分段偏移错误，请切换线路' => offsetMismatch,
    '视频已变更，请重新缓存' => videoChanged,
    '视频未完整下载，请重试' => downloadIncomplete,
    '文件头无效' => invalidHeader,
    '视频大小与服务器不一致' => fileSizeMismatch,
    '图床未返回有效的 HTTPS 图片地址' => noImageUrl,
    '无' => none,
    '需要重新登录，请到「我的」检查账号' => loginExpired,
    '当前账号没有访问权限' => forbidden,
    '内容已移除或暂不可用' => contentUnavailable,
    '请求太频繁，请稍后再试' => tooManyRequests,
    '连接超时，请检查网络后重试' => requestTimedOut,
    '无法连接服务器，请检查网络' => noConnection,
    '暂时无法解析这条内容' => invalidResponse,
    '加载失败，请稍后重试' => loadFailed,
    '跳过损坏的下载记录' => skippedDownload,
    '无法访问离线目录' => offlineFolderUnavailable,
    '跳过无效续传记录' => skippedPartial,
    '无法访问缓存片段' => segmentUnavailable,
    '无法恢复未完成的缓存' => resumeUnavailable,
    '离线索引保存失败' => indexNotSaved,
    '无法清理临时文件，请检查存储权限' => temporaryFilesFailed,
    '清理已完成的续传记录失败' => resumeCleanupFailed,
    '离线记录保存失败，请检查设备存储后重试' => offlineSaveFailed,
    '无法写入缓存，请检查剩余空间和存储权限' => offlineWriteFailed,
    '缓存超时，请检查网络后重试' => downloadTimedOut,
    '缓存中断，请检查网络后重试' => downloadInterrupted,
    '无效的视频或账号信息' => invalidDownload,
    '请选择投稿视频' => selectVideoFirst,
    '视频时长应在 1 秒到 8 小时之间，请重新选择视频' => chooseValidDuration,
    '请选择视频封面' => selectCoverFirst,
    '请选择版权类型' => chooseCopyright,
    '文件为空或已损坏' => damagedFile,
    '请选择有效的 JPG、PNG、GIF 或 WebP 图片' => invalidImage,
    '请选择 MP4、MOV 或 M4V 视频' => invalidVideo,
    '视频时长应在 1 秒到 8 小时之间' => durationLimit,
    '无法读取视频时长，请检查文件是否完整' => unknownDuration,
    '上传地址无效，请重试' => invalidUploadUrl,
    '已取消上传' => uploadCancelled,
    '账号已切换' => accountChanged,
    '文件已变更，请重新选择' => fileChanged,
    '未收到分片回执，请重试' => missingChunkReceipt,
    '上传中断，请检查网络后重试' => uploadInterrupted,
    '媒体无法播放' => unplayable,
    '媒体加载失败' => mediaFailed,
    '主播暂未开播' => streamOffline,
    '没有可用的播放地址' => noSource,
    '弹幕暂时不可用' => bulletsUnavailable,
    '播放器初始化超时' => playerTimeout,
    '播放初始化失败' => playerFailed,
    '离线文件无法播放，可尝试在线播放' => localFailed,
    '播放失败，请重试或切换线路' => playbackFailed,
    '直播连接中断' => liveInterrupted,
    '视频播放中断' => videoInterrupted,
    '视频长时间未响应，请重试或切换线路' => stalled,
    '视频播放中断，请重试' => videoRetry,
    '已保存本机进度，云端同步失败' => progressLocal,
    '无法切换播放状态' => toggleFailed,
    '此设备不支持该倍速' => rateUnsupported,
    '无法调节音量' => volumeFailed,
    '无法跳转到该位置' => seekFailed,
    '暂时无法读取片段' => fragmentUnavailable,
    '请使用设备音量键' => useVolumeKeys,
    _ => _details(message),
  };
  static final _http = RegExp(r'^视频请求失败（(\d+)），请重试$');
  static final _upload = RegExp(r'^文件上传失败（(\d+)）$');
  static final _size = RegExp(r'^文件超过限制（最大 ([\d.]+) MB）$');
  static final _fallback = RegExp(r'^(.+)不可用，已切换至(.+)$');
  String _details(String message) {
    if (_http.firstMatch(message) case final match?) return downloadStatus(match[1]!);
    if (_upload.firstMatch(message) case final match?) return uploadStatus(match[1]!);
    if (_size.firstMatch(message) case final match?) return sizeLimit(match[1]!);
    if (_fallback.firstMatch(message) case final match?) {
      return backupNotice(source(match[1]!), source(match[2]!));
    }
    if (message.startsWith('已切换至')) return sourceChanged(source(message.substring(4)));
    return message;
  }
}
