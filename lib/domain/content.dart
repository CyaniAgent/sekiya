import 'image_url.dart';

export 'image_url.dart' show webUri;

enum Kind { video, live, post, image, channel, media, user, comment, message }

enum Feed {
  live,
  recommended,
  popular,
  latest,
  sections,
  following,
  posts,
  hotPosts,
  images,
  channels,
  media,
  chat,
  videosFound,
  postsFound,
  imagesFound,
  usersFound,
  channelsFound,
  mediaFound,
  channelItems,
  uploads,
  authorPosts,
  authorArt,
  authorMedia,
  related,
  comments,
  postComments,
  favorites,
  favoritePosts,
  cloudHistory,
  inbox,
  notices,
  replies,
  mentions,
  moderation,
  staffInvites,
  conversation,
  myVideos,
  myPosts,
  myArt,
  myMedia,
  myChannels,
  followingUsers,
  fans;

  bool get private => switch (this) {
    following ||
    chat ||
    favorites ||
    favoritePosts ||
    cloudHistory ||
    inbox ||
    notices ||
    replies ||
    mentions ||
    moderation ||
    staffInvites ||
    conversation ||
    myVideos ||
    myPosts ||
    myArt ||
    myMedia ||
    myChannels => true,
    _ => false,
  };

  static const home = [live, recommended, popular, latest, sections];
  static const timeline = [following, posts, hotPosts];
  static const collections = [favorites, favoritePosts];
  static const messages = [inbox, chat, notices, replies, mentions, moderation, staffInvites];
  static const relations = [followingUsers, fans];
  static const author = [uploads, authorPosts, authorArt, authorMedia];
  static const explore = [images, channels, media, chat];
  static const search = [
    videosFound,
    postsFound,
    imagesFound,
    usersFound,
    channelsFound,
    mediaFound,
  ];
}

typedef Query = ({Feed feed, String argument});

class Member {
  const Member({
    required this.uid,
    required this.name,
    this.avatar = '',
    this.cover = '',
    this.horizontalCover = '',
    this.verticalCover = '',
    this.intro = '',
    this.honours = const [],
    this.experience,
    this.stats = const {},
    this.counts = const {},
  });
  final String uid, name, avatar, cover, horizontalCover, verticalCover, intro;
  List<String> spaceImages({required bool wide}) => {
    if (wide) horizontalCover else verticalCover,
    if (wide) verticalCover else horizontalCover,
    cover,
  }.where((url) => url.isNotEmpty).toList(growable: false);
  final List<String> honours;
  final int? experience;
  final Map<String, int> stats;
  // Missing counts must be checked against the feed; a known zero needs no request.
  final Map<Feed, int> counts;
}

class Entry {
  /// The main site's reserved UID 0 is a read-only system conversation.
  bool get isSystemConversation => kind == Kind.user && id == '0';

  const Entry({
    required this.kind,
    required this.id,
    required this.title,
    this.author = '',
    this.uid = '',
    this.cover = '',
    this.avatar = '',
    this.description = '',
    this.when = '',
    this.openedAt,
    this.lastPosition,
    this.audit,
    this.views = 0,
    this.likes = 0,
    this.duration = 0,
    this.comments = 0,
    this.replies = const [],
    this.pinned = false,
    this.owned = false,
    this.liked = false,
    this.likeKnown = false,
    this.favorited = false,
    this.unread = 0,
    this.readByPeer = false,
    this.honours = const [],
    this.experience,
    this.sourceTitle = '',
    this.pages = 0,
    this.format = '',
    this.attachments = const [],
    this.previews = const [],
    this.videoId = '',
    this.attachedVideo,
    this.online = true,
    this.sensitive = false,
    this.tags = const [],
  });
  final Kind kind;
  final String id, title, author, uid, cover, avatar, description, when, videoId;
  // Viewing time and publication time are independent. History APIs can omit either.
  final int? openedAt, lastPosition;
  final int? audit;
  final int views, likes, duration, comments, pages, unread;
  final String format;
  final String sourceTitle;
  final List<Entry> replies;
  final List<String> honours;
  final int? experience;
  final bool readByPeer;
  final bool pinned, owned, liked, likeKnown, favorited;
  final List<String> attachments, previews;
  final Entry? attachedVideo;
  final bool online, sensitive;
  final List<String> tags;
  String get key => '${kind.name}:$id';
  bool get playable => kind == Kind.video || kind == Kind.live;

  // Never store signed CDN or playback URLs in local history.
  Map<String, Object> get summary => {
    'kind': kind.name,
    'id': id,
    'title': title,
    'author': author,
    'uid': uid,
    if (reusableImageUrl(cover) case final String publicCover) 'cover': publicCover,
    'duration': duration,
    if (views > 0) 'views': views,
    if (likes > 0) 'likes': likes,
    if (when.isNotEmpty) 'when': when,
    'sensitive': sensitive,
  };

  static Entry? fromSummary(Object? data) {
    if (data case {
      'id': String id,
      'kind': String name,
      'title': String title,
      'author': String author,
      'duration': int duration,
      'uid': String uid,
    }) {
      final kind = Kind.values.where((k) => k.name == name).firstOrNull;
      if (kind != null && id.isNotEmpty) {
        return Entry(
          kind: kind,
          id: id,
          title: title,
          author: author,
          uid: uid,
          cover: switch (data['cover']) {
            String url => reusableImageUrl(url) ?? '',
            _ => '',
          },
          duration: duration,
          views: data['views'] is int ? data['views'] as int : 0,
          likes: data['likes'] is int ? data['likes'] as int : 0,
          when: data['when'] is String ? data['when'] as String : '',
          sensitive: data['sensitive'] == true,
        );
      }
    }
    return null;
  }
}

class PageData {
  const PageData(this.entries, {required this.next, this.more = false});
  final List<Entry> entries;
  final int next;
  final bool more;
}

class Playable {
  static const audioSource = '仅音频';
  const Playable(
    this.item,
    this.sources, {
    this.liked = false,
    this.favorited = false,
    this.progress = 0,
    this.tags = const [],
  });
  final Entry item;
  final Map<String, Uri> sources;
  Uri? downloadSource([String? preferred]) {
    if (item.kind != Kind.video) return null;
    for (final line in {preferred, '默认线路', '海外线路'}) {
      if (line == null || line == audioSource || line == 'HLS') continue;
      final uri = sources[line];
      if (uri != null && !uri.path.toLowerCase().endsWith('.m3u8')) return uri;
    }
    return null;
  }

  final bool liked, favorited;
  final int progress;
  final List<String> tags;
}

typedef Bullet = ({String? id, int at, String text, int color, String mode});

String durationLabel(int seconds) {
  final s = seconds.clamp(0, 99999999);
  String two(int n) => n.toString().padLeft(2, '0');
  final hours = s ~/ 3600;
  return '${hours == 0 ? '' : '$hours:'}${two(s ~/ 60 % 60)}:${two(s % 60)}';
}

String compactCount(int count) {
  if (count < 10000) return '$count';
  final (scale, unit) = count < 100000000 ? (10000, '万') : (100000000, '亿');
  return '${(count / scale).toStringAsFixed(1).replaceFirst(RegExp(r'\.0$'), '')}$unit';
}

String timelineDate(
  String raw, {
  DateTime? now,
  String Function(String)? todayLabel,
  String Function(String)? yesterdayLabel,
}) {
  final stamp = DateTime.tryParse(raw);
  if (stamp == null) return raw;
  final time = stamp.toLocal();
  final today = now ?? DateTime.now();
  final days = DateTime.utc(
    today.year,
    today.month,
    today.day,
  ).difference(DateTime.utc(time.year, time.month, time.day)).inDays;
  String two(int n) => n.toString().padLeft(2, '0');
  final clock = '${two(time.hour)}:${two(time.minute)}';
  return switch (days) {
    0 => todayLabel?.call(clock) ?? '今天 $clock',
    1 => yesterdayLabel?.call(clock) ?? '昨天 $clock',
    _ =>
      '${today.year == time.year ? '' : '${time.year}-'}${two(time.month)}-${two(time.day)} $clock',
  };
}

int? historyTime(String? raw) {
  if (raw == null || raw.trim().isEmpty) return null;
  final stamp = int.tryParse(raw.trim());
  final millis = stamp == null
      ? DateTime.tryParse(raw.trim())?.millisecondsSinceEpoch
      : stamp < 1000000000000 && stamp > 0
      ? stamp * 1000
      : stamp;
  return millis != null && millis > 0 && millis <= 8640000000000000 ? millis : null;
}
