import 'dart:convert';

import 'package:ottohub_sdk_dart/ottohub_sdk_dart.dart';

import '../domain/content.dart';
import '../domain/media_expiry.dart';
import 'chat_room.dart';
import 'error_log.dart';
import 'live_chat.dart';
import 'mapping.dart';
import 'submission.dart';
import 'video_upload.dart';

part 'creator.dart';

OttohubClient newClient() => OttohubClient(
  options: OttohubOptions(
    errorLogger: ErrorLog.instance.recordRequest,
    requestTimeout: const Duration(seconds: 12),
    uploadTimeout: const Duration(minutes: 2),
    retryPolicy: const RetryPolicy(maxAttempts: 2, initialDelay: Duration(milliseconds: 400)),
  ),
);

class Library {
  Library(this._api);
  final OttohubClient _api;

  ChatRoom chatRoom(String owner) => ChatRoom(_api, owner);

  LiveChat liveChat(String room, {required bool signedIn}) =>
      LiveChat(_api, room, signedIn: signedIn);

  static const size = 24;
  static const _peopleLimit = 10;

  // Cache mapped public summaries only. Never reuse playback, chat, search,
  // personal recommendations, reactions, or account-specific feeds.
  final _recent = <Query, ({DateTime at, PageData page})>{};
  int _epoch = 0;
  int? _session;
  bool _private = false;
  // A speculative page must never outlive its account or privacy context.
  int? get preloadEpoch => _private ? null : _epoch;

  void setSession(int version, {required bool private}) {
    if (_session != version || _private != private) clearPages();
    _session = version;
    _private = private;
  }

  void clearPages() {
    _epoch++;
    _recent.clear();
  }

  static bool _public(Query query) => const {
    Feed.latest,
    Feed.popular,
    Feed.sections,
    Feed.images,
    Feed.channels,
    Feed.media,
    Feed.posts,
    Feed.hotPosts,
    Feed.uploads,
    Feed.authorPosts,
    Feed.authorArt,
    Feed.related,
  }.contains(query.feed);

  PageData? recent(Query query) {
    final cached = _recent.remove(query);
    if (cached == null) return null;
    if (DateTime.now().difference(cached.at) >= const Duration(minutes: 2)) return null;
    for (final entry in cached.page.entries) {
      for (final url in [entry.cover, entry.avatar, ...entry.attachments, ...entry.previews]) {
        if (url.contains('?') && needsRenewal(Uri.tryParse(url))) return null;
      }
    }
    _recent[query] = cached;
    return cached.page;
  }

  Future<Member> member(Member fallback, OttohubCancellationToken token) =>
      _api.withCancellationToken(
        token,
        () async => mapMember((await _api.auth.getUser(fallback.uid)).data, fallback),
      );

  Future<PageData> creators(String owner, int offset, OttohubCancellationToken token) =>
      _api.withCancellationToken(token, () async {
        final response = await _api.following.activeUsers(owner, offset: offset, limit: size);
        final data = response.raw['data'];
        final active = data is Map && data['user_list'] is List;
        final limit = active ? size : _peopleLimit;
        final page = active
            ? response.data
            : (await _api.following.followingUsers(owner, offset: offset, limit: limit)).data;
        final next = offset + page.items.length;
        return PageData(
          [
            for (final user in page.items)
              if ((int.tryParse(user.id ?? '') ?? 0) > 0) mapEntry(user, Feed.usersFound, 0),
          ],
          next: next,
          more:
              page.items.isNotEmpty &&
              (page.hasMore ??
                  (page.totalCount == null ? page.items.length >= limit : next < page.totalCount!)),
        );
      });

  Future<PageData> load(
    Query query,
    int offset,
    OttohubCancellationToken token, {
    int parent = 0,
    bool? ascending,
  }) async {
    final epoch = _epoch;
    final result = await _api.withCancellationToken(
      token,
      () => _load(query, offset, parent: parent, ascending: ascending),
    );
    if (!_private &&
        parent == 0 &&
        offset == 0 &&
        _public(query) &&
        !token.isCancelled &&
        epoch == _epoch) {
      _recent.remove(query);
      if (result.entries.isNotEmpty &&
          result.entries.length <= size &&
          result.entries.fold<int>(0, (n, e) => n + e.description.length) <= 128 * 1024) {
        _recent[query] = (at: DateTime.now(), page: result);
        if (_recent.length > 12) _recent.remove(_recent.keys.first);
      }
    }
    return result;
  }

  Future<List<String>> collectionNames(
    String uid, {
    required bool video,
    required OttohubCancellationToken token,
  }) => _api.withCancellationToken(token, () async {
    final response = await _api.collections.collections(
      type: video ? 'videos' : 'blogs',
      userId: uid,
    );
    return response.data.items.where((name) => name.trim().isNotEmpty).toSet().toList();
  });

  Future<String?> videoCollection(String id, OttohubCancellationToken token) =>
      _api.withCancellationToken(token, () async {
        final response = await _api.collections.itemCollection(type: 'videos', contentId: id);
        final name = response.data.collection;
        return name == null || name.trim().isEmpty ? null : name;
      });

  Future<PageData> collectionItems(
    String uid,
    String name,
    int offset, {
    required bool video,
    required OttohubCancellationToken token,
  }) => _api.withCancellationToken(token, () async {
    final response = await _api.collections.items(
      type: video ? 'videos' : 'blogs',
      userId: uid,
      collection: name,
      offset: offset,
      limit: size,
    );
    final page = response.data;
    final rows = page.items;
    final next = offset + rows.length;
    return PageData(
      [
        for (final (i, row) in rows.indexed)
          mapEntry(row, video ? Feed.uploads : Feed.authorPosts, offset + i),
      ].where((entry) => entry.id.isNotEmpty).toList(),
      next: next,
      more:
          rows.isNotEmpty &&
          (page.hasMore ??
              (page.totalCount == null ? rows.length >= size : next < page.totalCount!)),
    );
  });

  Future<PageData> _load(Query query, int offset, {required int parent, bool? ascending}) async {
    final (:feed, :argument) = query;
    final v = _api.videos;
    final p = _api.posts;
    final m = _api.messages;
    final limit = switch (feed) {
      Feed.inbox => MessageService.conversationPageSize,
      Feed.followingUsers || Feed.fans => _peopleLimit,
      Feed.following ||
      Feed.notices ||
      Feed.replies ||
      Feed.mentions ||
      Feed.moderation ||
      Feed.staffInvites ||
      Feed.conversation => 20,
      _ => size,
    };
    if (feed == Feed.live) {
      final rooms = (await _api.otooLive.list()).data.map(liveEntry).toList();
      rooms.sort(
        (a, b) => a.online == b.online
            ? b.views.compareTo(a.views)
            : a.online
            ? -1
            : 1,
      );
      return PageData(rooms, next: rooms.length);
    }
    final ApiResponse<ApiPage<ApiObject>> response = await switch (feed) {
      Feed.recommended =>
        _api.token == null
            ? v.feed(offset: offset, limit: size)
            : v.recommended(offset: offset, limit: size),
      Feed.latest => v.listNew(offset: offset, limit: size),
      Feed.popular => v.popular(
        timeLimit: switch (argument) {
          '30' => 30,
          '90' => 90,
          _ => 7,
        },
        offset: offset,
        limit: size,
      ),
      Feed.sections => _api.channels.list(pageSize: 16, sort: 'channel_id', order: 'asc'),
      Feed.following =>
        argument.isEmpty
            ? _api.following.timeline(offset: offset, limit: limit)
            : _api.following.timelineForUser(argument, offset: offset, limit: limit),
      Feed.posts => p.latest(offset: offset, limit: size),
      Feed.hotPosts => p.popular(timeLimit: 7, offset: offset, limit: size),
      Feed.images => _api.seiga.popular(offset: offset, limit: size),
      Feed.channels => _api.channels.list(pageNumber: offset ~/ size + 1, pageSize: size),
      Feed.media => _api.media.latest(offset: offset, limit: size),
      Feed.chat => throw StateError('Use the room session for chat'),
      Feed.videosFound => v.search(searchTerm: argument, offset: offset, limit: size),
      Feed.postsFound => p.search(searchTerm: argument, offset: offset, limit: size),
      Feed.imagesFound => _api.seiga.search(searchTerm: argument, offset: offset, limit: size),
      Feed.followingUsers => _api.following.followingUsers(argument, offset: offset, limit: limit),
      Feed.fans => _api.following.fans(argument, offset: offset, limit: limit),
      Feed.usersFound => _api.auth.searchUsers(searchTerm: argument, offset: offset, limit: size),
      Feed.channelsFound => _api.channels.search(keyword: argument, offset: offset, limit: size),
      Feed.mediaFound => _api.media.search(searchTerm: argument, offset: offset, limit: size),
      Feed.channelItems => _api.channels.content(
        argument,
        offset: offset,
        limit: size,
        filters: {'page': offset ~/ size + 1, 'limit': size},
      ),
      Feed.uploads => v.byUser(argument, offset: offset, limit: size),
      Feed.authorArt => _api.seiga.byUser(argument, offset: offset, limit: size),
      Feed.authorPosts => _api.blogs.byUser(argument, offset: offset, limit: size),
      Feed.authorMedia => _api.media.search(
        offset: offset,
        limit: size,
        filters: {'uid': argument},
      ),
      Feed.related => v.related(argument, offset: offset, limit: size),
      Feed.comments => _api.comments.videoComments(
        argument,
        offset: offset,
        limit: size,
        includePinned: offset == 0 && parent == 0,
        parentCommentId: parent,
        ascending: ascending,
      ),
      Feed.postComments => _api.comments.blogComments(
        argument,
        offset: offset,
        limit: size,
        includePinned: offset == 0 && parent == 0,
        parentCommentId: parent,
        ascending: ascending,
      ),
      Feed.favorites => v.favoriteList(offset: offset, limit: size),
      Feed.favoritePosts => _api.blogs.favoriteList(offset: offset, limit: size),
      Feed.cloudHistory => v.historyList(offset: offset, limit: size),
      Feed.inbox => m.conversations(offset: offset, limit: limit),
      Feed.notices => m.systemMessages(offset: offset, limit: limit),
      Feed.replies => m.commentReplies(offset: offset, limit: limit),
      Feed.mentions => m.mentions(offset: offset, limit: limit),
      Feed.moderation => _api.moderation.logs(offset: offset, limit: limit),
      Feed.staffInvites => v.staffInvites(offset: offset, limit: limit),
      Feed.conversation => m.conversationMessages(argument, offset: offset, limit: limit),
      Feed.myVideos => v.manageList(offset: offset, limit: size),
      Feed.myPosts => _api.blogs.manageList(offset: offset, limit: size),
      Feed.myArt => _api.seiga.manageList(offset: offset, limit: size),
      Feed.myMedia => _api.media.manage(offset: offset, limit: size),
      Feed.myChannels => _api.channels.myChannels(pageNumber: offset ~/ size + 1, pageSize: size),
      Feed.live => throw StateError('Live rooms have no pagination'),
    };
    final page = response.data;
    final items = <Entry>[];
    for (final (i, obj) in page.items.indexed) {
      if (feed == Feed.sections && obj.string('description') != '官方频道') continue;
      if (feed == Feed.authorMedia && obj.string('uid') != argument) continue;
      final entry = mapEntry(obj, feed, offset + i);
      if (feed == Feed.following && argument.isNotEmpty && entry.uid != argument) continue;
      // Some thread responses echo their root. It is already pinned in the header.
      if (parent != 0 && entry.kind == Kind.comment && entry.id == '$parent') continue;
      if (entry.id.isNotEmpty) items.add(entry);
    }
    if (Feed.timeline.contains(feed)) {
      final data = response.raw['data'];
      final keys = feed == Feed.following
          ? const ['timeline_list', 'content_list']
          : const ['post_list'];
      if (data is! Map ||
          !keys.any((key) => data[key] is List) ||
          items.isEmpty && page.items.isNotEmpty) {
        throw const FormatException('Invalid timeline data');
      }
    }
    final next = offset + page.items.length;
    final more =
        page.hasMore ??
        (page.totalCount == null ? page.items.length >= limit : next < page.totalCount!);
    return PageData(
      items,
      next: next,
      more: more && page.items.isNotEmpty && feed != Feed.sections,
    );
  }

  Future<List<String>> artTags(OttohubCancellationToken token) =>
      _api.withCancellationToken(token, () async {
        final page = (await _api.seiga.popularTags(limit: 10)).data;
        return {
          for (final tag in page.items)
            if (tag.string('tag_name')?.trim() case final String name when name.isNotEmpty) name,
        }.toList();
      });

  Future<Entry> postDetail(String id) async {
    final record = (await _api.blogs.detail(id)).data;
    final entry = mapEntry(record, Feed.authorPosts, 0);
    if (entry.id != id) throw const FormatException();
    return entry;
  }

  Future<Entry> imageDetail(String id) async =>
      mapEntry((await _api.seiga.detail(id)).data, Feed.images, 0);

  Future<(Entry, Uri?, String)> mediaDetail(String id) async {
    final data = (await _api.media.detail(id)).data;
    return (mapEntry(data, Feed.media, 0), webUri(data.string('file_url')), data.extension ?? '素材');
  }

  // Looking at a saved thumbnail must never count as playing the video.
  Future<({String url, bool sensitive})?> savedCover(Entry entry) async {
    if (entry.kind == Kind.live) {
      final room = (await _api.otooLive.list()).data.where((r) => r.id == entry.id).firstOrNull;
      final url = webUri(room?.coverUrl);
      return url == null || needsRenewal(url) || url.toString() == entry.cover
          ? null
          : (url: url.toString(), sensitive: room?.isGore == 1);
    }
    if (entry.kind != Kind.video) return null;
    final data = (await _api.videos.detail(entry.id, noHistory: true)).data;
    final fresh = mapEntry(data, Feed.latest, 0);
    if (fresh.id != entry.id) return null;
    for (final candidate in [fresh.cover, data.string('cover_url')]) {
      final url = webUri(candidate);
      if (url == null || needsRenewal(url) || url.toString() == entry.cover) continue;
      return (url: url.toString(), sensitive: fresh.sensitive);
    }
    return null;
  }

  Future<Playable> resolve(Entry entry, {bool private = false}) async {
    if (entry.kind == Kind.live) return _live(entry);
    final result = (await _api.videos.detail(entry.id, noHistory: private)).data;
    final item = mapEntry(result, Feed.latest, 0);
    final links = <String, Uri>{};
    for (final (key, name) in const [
      ('video_url', '默认线路'),
      ('video_m3u8_url', 'HLS'),
      ('video_url_overseas', '海外线路'),
      ('audio_url', Playable.audioSource),
    ]) {
      final uri = webUri(result.string(key));
      if (uri != null && !links.containsValue(uri)) links[name] = uri;
    }
    if (item.id != entry.id) throw const FormatException();
    return Playable(
      item,
      links,
      liked: result.boolean('if_like') ?? false,
      favorited: result.boolean('if_favorite') ?? false,
      progress: result.integer('last_watch_second') ?? 0,
      tags: {
        for (final tag in result.list('tags')?.whereType<String>() ?? const <String>[])
          if (tag.trim().isNotEmpty) tag.trim(),
      }.toList(),
    );
  }

  Future<Playable> _live(Entry item) async {
    final room = (await _api.otooLive.list()).data.where((r) => r.id == item.id).firstOrNull;
    if (room == null) throw const FormatException();
    final sources = <String, Uri>{};
    void add(String? label, Uri? url) {
      if (url == null || sources.containsValue(url) || needsRenewal(url)) return;
      final title = label?.trim() ?? '';
      final name = title.isEmpty ? '线路 ${sources.length + 1}' : title;
      var key = name;
      for (var i = 2; sources.containsKey(key); i++) {
        key = '$name $i';
      }
      sources[key] = url;
    }

    if (room.online == true) {
      add('默认线路', webUri(room.hlsUrl));
      final stream = room.streamUrl?.trim();
      final relay = webUri(room.biliPlayUrl);
      if (stream != null && RegExp(r'^[a-zA-Z0-9_-]+$').hasMatch(stream)) {
        try {
          final lines = (await _api.otooLive.playLines()).data;
          for (final line in lines) {
            final base = webUri(line.baseUrl);
            if (base == null) continue;
            final path = base.path.replaceFirst(RegExp(r'/+$'), '');
            add(line.name, base.replace(path: '$path/$stream.m3u8'));
          }
        } on OttohubException {
          if (sources.isEmpty && relay == null) rethrow;
        }
      } else {
        final direct = webUri(stream);
        if (direct != null && direct.path.toLowerCase().endsWith('.m3u8')) add('HLS', direct);
      }
      add('备用线路', relay);
    }
    return Playable(
      liveEntry(room),
      sources,
      tags: {
        for (final value in room.tags ?? const [])
          if (value is String && value.trim().isNotEmpty)
            value.trim()
          else if (value case {'name': String name} when name.trim().isNotEmpty)
            name.trim(),
      }.take(12).toList(),
    );
  }

  Future<List<Bullet>> bullets(String id) async {
    final response = await _api.comments.danmaku(id);
    return mapBullets(response.data.items);
  }

  Future<int> relationship(String uid, {bool toggle = false}) async {
    final result = await (toggle
        ? _api.following.followUser(uid)
        : _api.following.followStatus(uid));
    final status = result.data.integer('follow_status');
    if (status == null || status < 0 || status > 4) throw const FormatException();
    return status;
  }

  Future<Uri> uploadImage(SelectedMedia image, OttohubCancellationToken cancel) async {
    final session = _api.token;
    final response = await _api.uploads.uploadImage(
      bytes: image.file.openRead(),
      contentLength: image.size,
      contentType: image.mime,
      cancellationToken: cancel,
    );
    if (cancel.isCancelled || session != _api.token) throw const OttohubCancelledException();
    final url = webUri(response.data.string('image_url') ?? response.raw['image_url']?.toString());
    if (url == null) throw const SubmissionIssue('图床未返回有效的 HTTPS 图片地址');
    return url;
  }

  Future<void> sendMessage(String uid, String message) async {
    await _api.messages.sendMessage(receiver: int.parse(uid), message: message);
  }

  Future<FollowingAutoReply> followingAutoReply() =>
      _api.following.getAutoReply().then((response) => response.data);

  Future<void> saveFollowingAutoReply({required bool enabled, required String message}) async {
    await _api.following.setAutoReply(enabled: enabled, message: message);
  }

  Future<void> deleteFollowingAutoReply() async {
    await _api.following.deleteAutoReply();
  }

  Future<void> recallMessage(int id) async {
    await _api.messages.recallMessage(id);
  }

  /// The mixed feed can omit if_like. Read the actual state before toggling
  /// in that case, without adding a video to the user's history.
  Future<({bool liked, int count})> toggleLike(
    Entry entry, {
    ({bool liked, int count})? current,
    bool detail = false,
  }) async {
    final token = _api.token;
    final video = entry.kind == Kind.video;
    if (!video && entry.kind != Kind.post) throw const FormatException();
    final source = current != null || entry.likeKnown || detail
        ? entry
        : video
        ? (await resolve(entry, private: true)).item
        : await postDetail(entry.id);
    if (token != _api.token) throw const OttohubCancelledException();
    final before = current ?? (liked: source.liked, count: source.likes);
    final response = await (video ? _api.videos.like(entry.id) : _api.blogs.like(entry.id));
    final liked = response.data.boolean('if_like') ?? !before.liked;
    final count =
        response.data.integer('like_count') ??
        before.count + (liked ? 1 : 0) - (before.liked ? 1 : 0);
    return (liked: liked, count: count.clamp(0, 1 << 40));
  }

  Future<bool?> toggleVideoFavorite(String id) async {
    final response = await _api.videos.favorite(id);
    return response.data.boolean('if_favorite');
  }

  Future<void> engagePost(String id, {required bool favorite}) async {
    await (favorite ? _api.blogs.favorite(id) : _api.blogs.like(id));
  }

  Future<void> comment(Entry item, String text, {int parent = 0}) async {
    if (item.kind == Kind.post) {
      await _api.comments.addBlogComment(
        blogId: item.id,
        parentCommentId: parent,
        content: MarkdownText(text),
      );
    } else {
      await _api.comments.addVideoComment(
        videoId: item.id,
        parentCommentId: parent,
        content: MarkdownText(text),
      );
    }
  }

  Future<void> sendBullet(
    String id,
    String text,
    Duration position, {
    required int mode,
    required int color,
  }) async {
    final response = await _api.comments.sendDanmaku(
      videoId: id,
      text: text,
      time: position.inMilliseconds / 1000,
      mode: mode,
      color: color,
      fontSize: 25,
      render: 0,
    );
    if (response.status != 'success') throw const FormatException();
  }

  Future<void> savePosition(String id, int seconds) async {
    if (_api.token != null) {
      await _api.videos.recordWatchPosition(videoId: id, lastWatchSecond: seconds);
    }
  }
}
