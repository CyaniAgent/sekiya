import 'package:ottohub_sdk_dart/ottohub_sdk_dart.dart';

import '../domain/content.dart';

List<String> _honours(ApiObject user) {
  final raw = user['honour'];
  final values = raw is List ? raw.whereType<String>() : [if (raw is String) raw];
  return {
    for (final value in values)
      for (final title in value.split(RegExp(r'[,，、|\n]')).map((v) => v.trim()))
        if (!const {'', '无', '暂无', '未填写', 'null', 'undefined', '0', '-'}.contains(title)) title,
  }.toList(growable: false);
}

Member mapMember(User data, Member fallback) {
  if (data.id != fallback.uid) throw const FormatException();
  String clean(String? text) {
    final value = text?.trim() ?? '';
    return const {'无', '暂无', '未填写', 'null', 'undefined', '0', '-'}.contains(value) ? '' : value;
  }

  String image(String? url) => webUri(url)?.toString() ?? '';
  String cover(String key, String previous) {
    final value = image(data.string(key));
    return value.isEmpty ? image(previous) : value;
  }

  final name = data.username?.trim() ?? '';
  final avatar = image(data.avatarUrl);
  return Member(
    uid: fallback.uid,
    name: name.isEmpty ? fallback.name : name,
    avatar: avatar.isEmpty ? fallback.avatar : avatar,
    cover: cover('cover_url', fallback.cover),
    horizontalCover: cover('cover_h_url', fallback.horizontalCover),
    verticalCover: cover('cover_v_url', fallback.verticalCover),
    intro: clean(data.intro),
    honours: _honours(data),
    experience: data.experience,
    stats: {
      for (final (key, label) in const [
        ('followings_count', '关注'),
        ('fans_count', '粉丝'),
        ('total_like_count', '获赞'),
        ('total_view_count', '播放'),
      ])
        if (data.integer(key) case final int n when n > 0) label: n,
    },
    counts: {
      for (final (key, feed) in const [
        ('video_num', Feed.uploads),
        ('blog_num', Feed.authorPosts),
        ('seiga_num', Feed.authorArt),
        ('media_num', Feed.authorMedia),
      ])
        if (data.integer(key) case final int n when n >= 0) feed: n,
    },
  );
}

Entry liveEntry(LiveStream room) => Entry(
  kind: Kind.live,
  id: room.id ?? '',
  title: room.title ?? '直播间',
  author: room.ownerName ?? '',
  uid: room.ownerId ?? '',
  avatar: room.avatarUrl ?? '',
  cover: room.coverUrl ?? '',
  description: room.intro ?? '',
  views: (room.viewers ?? 0).clamp(0, 1 << 40),
  online: room.online ?? false,
  sensitive: room.isGore == 1,
  when: room.startedAt ?? room.lastStartedAt ?? '',
);

Entry mapEntry(ApiObject record, Feed feed, int index, {bool preview = false}) {
  if (feed == Feed.moderation) {
    final target = ApiObject(record.object('target_detail') ?? const {});
    return Entry(
      kind: Kind.message,
      id: record.string('log_id') ?? 'row$index',
      title: target.string('title') ?? target.string('content') ?? '',
      format: record.string('audit_type') ?? '',
      audit: record.integer('action'),
      description: record.string('reject_reason') ?? '',
      when: record.string('created_at') ?? '',
      unread: (record.boolean('is_unread') ?? (record.boolean('is_read') == false)) ? 1 : 0,
    );
  }
  if (feed == Feed.staffInvites) {
    final video = ApiObject(record.object('video') ?? const {});
    final vid = record.string('vid') ?? video.string('vid') ?? '';
    return Entry(
      kind: Kind.message,
      id:
          record.string('invite_id') ??
          record.string('staff_id') ??
          record.string('id') ??
          'row$index',
      title: record.string('video_title') ?? video.string('title') ?? record.string('title') ?? '',
      videoId: vid,
      description: [
        record.string('owner_username') ??
            record.string('inviter_username') ??
            record.string('username'),
        record.string('role'),
        record.string('message'),
      ].nonNulls.where((v) => v.isNotEmpty).join(' · '),
      when:
          record.string('invited_at') ?? record.string('created_at') ?? record.string('time') ?? '',
    );
  }
  final data = record.object('video') ?? record.object('blog');
  final obj = data == null ? record : ApiObject(data);
  String str(String k) => obj.string(k) ?? '';
  int number(String k) => obj.integer(k) ?? 0;
  String first(List<String> keys) =>
      keys.map(str).where((s) => s.trim().isNotEmpty).firstOrNull ?? '';
  final kind = switch (feed) {
    Feed.following ||
    Feed.channelItems ||
    Feed.posts ||
    Feed.hotPosts ||
    Feed.postsFound => switch (first(['content_type', 'type'])) {
      'video' || '1' => Kind.video,
      'seiga' => Kind.image,
      'blog' || 'post' || '2' => Kind.post,
      _ => number('vid') > 0 && number('bid') == 0 ? Kind.video : Kind.post,
    },
    Feed.authorPosts || Feed.myPosts || Feed.favoritePosts => Kind.post,
    Feed.images || Feed.imagesFound || Feed.authorArt || Feed.myArt => Kind.image,
    Feed.channels || Feed.sections || Feed.channelsFound || Feed.myChannels => Kind.channel,
    Feed.media || Feed.mediaFound || Feed.authorMedia || Feed.myMedia => Kind.media,
    Feed.usersFound || Feed.followingUsers || Feed.fans || Feed.inbox => Kind.user,
    Feed.comments || Feed.postComments => Kind.comment,
    Feed.notices || Feed.replies || Feed.mentions || Feed.chat || Feed.conversation => Kind.message,
    _ => Kind.video,
  };
  final id = switch (kind) {
    Kind.video => first(['vid', 'content_id']),
    Kind.post => first(['bid', 'content_id']),
    Kind.channel => str('channel_id'),
    Kind.image => str('sid'),
    Kind.media => str('media_id'),
    Kind.user => str('uid'),
    Kind.comment => first(['vcid', 'bcid']),
    // Other feeds also carry reply IDs. Never use one to recall a private message.
    Kind.message when feed == Feed.conversation => str('msg_id'),
    Kind.message => first(['msg_id', 'rid', 'mid', 'message_id', 'id']),
    Kind.live => '',
  };
  final author = ApiObject(obj.object('author') ?? const {});
  final name = first(['username', 'nickname', 'sender_username', 'sender_name', 'name']);
  final title = switch (kind) {
    Kind.channel => first(['channel_title', 'channel_name']),
    Kind.media => first(['title', 'name']),
    Kind.user => name,
    Kind.message when feed == Feed.notices => '',
    Kind.message => first(['title', 'username', 'sender_username', 'sender_name', 'content_title']),
    Kind.comment => name,
    _ => str('title'),
  };
  final pictures = <String>[];
  final previews = <String>[];
  if (kind == Kind.image) {
    for (final page
        in obj.list('pages')?.whereType<Map<String, Object?>>() ?? const <Map<String, Object?>>[]) {
      final full = webUri(ApiObject(page).string('original_url'));
      final small = webUri(ApiObject(page).string('preview_url'));
      if (full == null && small == null) continue;
      pictures.add((full ?? small!).toString());
      previews.add(small?.toString() ?? '');
    }
  }
  if (pictures.isEmpty) {
    pictures.addAll(
      obj.list('thumbnails')?.whereType<String>().where((v) => webUri(v) != null) ??
          const <String>[],
    );
  }
  final cover = first(['cover_preview_url', 'cover_url', 'channel_cover_url']);
  final video = kind == Kind.post ? obj.object('attached_video') : null;
  final linked = video != null && ApiObject(video).boolean('is_unavailable') != true
      ? mapEntry(ApiObject(video), Feed.latest, index)
      : null;
  final tags = <String>{
    ...?obj.list('tags')?.whereType<String>().map((tag) => tag.trim()),
    ...?obj.string('tag')?.split(RegExp(r'[,，、\s]+')).map((tag) => tag.trim()),
  }..removeWhere((tag) => tag.isEmpty);
  return Entry(
    kind: kind,
    id: id.isEmpty && (kind == Kind.comment || kind == Kind.message) ? 'row$index' : id,
    title: title.isEmpty && kind == Kind.video ? '视频 OV$id' : title,
    author: name.isEmpty ? author.string('nickname') ?? '' : name,
    uid: feed == Feed.conversation
        ? first(['sender', 'sender_uid', 'uid'])
        : obj.string('uid') ??
              obj.string('sender_uid') ??
              obj.string('sender') ??
              author.string('uid') ??
              '',
    avatar:
        obj.string('avatar_url') ??
        obj.string('sender_avatar_url') ??
        author.string('avatar_url') ??
        '',
    honours: obj['honour'] == null ? _honours(author) : _honours(obj),
    experience: obj.integer('experience') ?? author.integer('experience'),
    audit: obj.integer('audit_status'),
    readByPeer: feed == Feed.conversation && obj.boolean('is_read') == true,
    sourceTitle: kind == Kind.message && title != str('content_title') ? str('content_title') : '',
    unread: feed == Feed.inbox
        ? (obj.integer('new_message_num') ?? number('unread_count')).clamp(0, 1 << 31)
        : obj.boolean('is_read') == false
        ? 1
        : 0,
    cover: cover.isEmpty ? pictures.firstOrNull ?? '' : cover,
    when: first(['time', 'created_at', 'last_time', 'create_time', 'sent_time', 'send_time']),
    openedAt: feed == Feed.cloudHistory
        ? historyTime(record.string('last_opened_at')) ??
              historyTime(first(['last_opened_at', 'last_watch_time', 'watched_at']))
        : null,
    lastPosition: feed == Feed.cloudHistory
        ? record.integer('last_watch_second') ?? obj.integer('last_watch_second')
        : null,
    description: feed == Feed.inbox
        ? str('last_message').replaceAll(r'\n', '\n')
        : feed == Feed.conversation
        ? first(['content', 'message', 'text']).replaceAll(r'\n', '\n')
        : first(['content', 'excerpt', 'intro', 'description', 'message', 'tag', 'text']),
    duration: number('duration'),
    views: number(kind == Kind.channel ? 'member_count' : 'view_count'),
    likes: number('like_count'),
    comments: number(kind == Kind.comment ? 'child_comment_num' : 'comment_count'),
    pinned: obj.boolean('is_pinned') ?? false,
    owned: obj.boolean('if_my_comment') ?? false,
    liked: obj.boolean('if_like') ?? false,
    likeKnown: obj.boolean('if_like') != null,
    favorited: obj.boolean('if_favorite') ?? false,
    replies: [
      if (kind == Kind.comment && !preview)
        for (final reply
            in obj.list('child_comments')?.whereType<Map<String, Object?>>().take(2) ??
                const <Map<String, Object?>>[])
          mapEntry(ApiObject(reply), feed, index, preview: true),
    ],
    pages: number('page_count'),
    format: str('extension').toUpperCase(),
    attachments: pictures,
    previews: previews,
    sensitive: obj.boolean('is_gore') ?? false,
    tags: tags.toList(growable: false),
    videoId: linked?.id ?? (video == null && number('attached_vid') > 0 ? str('attached_vid') : ''),
    attachedVideo: linked,
  );
}

List<Bullet> mapBullets(List<Danmaku> items) {
  final result = <Bullet>[];
  for (final item in items) {
    final text = item.text?.trim();
    final time = item.time;
    if (text == null || text.isEmpty || time == null || !time.isFinite || time < 0) continue;
    final raw = item.string('color')?.trim() ?? '';
    final color = raw.startsWith('#') || raw.startsWith('0x') || RegExp('[a-fA-F]').hasMatch(raw)
        ? int.tryParse(raw.replaceFirst('#', '').replaceFirst('0x', ''), radix: 16)
        : int.tryParse(raw);
    result.add((
      id: item.id,
      at: (time * 1000).round(),
      text: text,
      color: 0xff000000 | ((color ?? 0xffffff) & 0xffffff),
      mode: switch (item.string('mode')) {
        '4' || 'bottom' => 'bottom',
        '5' || 'top' => 'top',
        _ => 'scroll',
      },
    ));
  }
  return result..sort((a, b) => a.at.compareTo(b.at));
}

String errorText(Object e) => switch (e) {
  OttohubApiException(statusCode: 401) => '需要重新登录，请到「我的」检查账号',
  OttohubApiException(statusCode: 403) => '当前账号没有访问权限',
  OttohubApiException(statusCode: 404) => '内容已移除或暂不可用',
  OttohubApiException(statusCode: 429) => '请求太频繁，请稍后再试',
  OttohubTimeoutException() => '连接超时，请检查网络后重试',
  OttohubTransportException() => '无法连接服务器，请检查网络',
  OttohubFormatException() || FormatException() => '暂时无法解析这条内容',
  _ => '加载失败，请稍后重试',
};
