part of 'accounts.dart';

enum ReportKind {
  video('videos'),
  post('blogs'),
  videoComment('video-comments'),
  postComment('blog-comments'),
  avatar('avatars'),
  horizontalCover('covers-h'),
  verticalCover('covers-v'),
  bullet('danmakus'),
  media('media');

  const ReportKind(this.path);
  final String path;
}

typedef ProfileText = ({String name, String intro});
typedef BlockPage = ({List<Identity> items, int next, bool more});

extension Community on Accounts {
  bool current(int version) =>
      !_closed && signedIn && version == sessionVersion && _api.token != null;

  void _check(int version, [String? id]) {
    if (!current(version)) throw const OttohubCancelledException();
    if (id != null && (int.tryParse(id) ?? 0) <= 0) throw const FormatException();
  }

  Future<ProfileText> publicProfile(int version) async {
    _check(version);
    final data = (await _api.auth.getProfile()).data;
    _check(version);
    if (data.userId != owner || data.username == null) throw const FormatException();
    return (name: data.username!, intro: data.intro ?? '');
  }

  Future<void> report(int version, ReportKind kind, String id, String reason) async {
    _check(version, id);
    if (reason.trim().isEmpty) throw const FormatException();
    if (kind == ReportKind.media) {
      await _api.media.report(mediaId: id, reason: reason.trim());
    } else {
      await _api.moderation.report(kind: kind.path, id: id, reason: reason.trim());
    }
    _check(version);
  }

  Future<bool> isBlocked(int version, String uid) async {
    _check(version, uid);
    final status = (await _api.following.blockStatus(uid)).data;
    _check(version);
    return status.boolean('i_blocked') ?? (throw const FormatException());
  }

  Future<void> setBlocked(int version, String uid, {required bool blocked}) async {
    _check(version, uid);
    if (uid == owner) throw const FormatException();
    if (blocked) {
      await _api.following.blockUser(userId: uid, reasonVisible: false);
    } else {
      await _api.following.unblockUser(uid);
    }
    _check(version);
  }

  Future<BlockPage> blockedUsers(int version, {int offset = 0}) async {
    _check(version);
    const size = 10;
    final response = await _api.following.blockList(offset: offset, limit: size);
    _check(version);
    final data = response.raw['data'];
    if (data is! Map) throw const FormatException();
    final rows = data['user_list'] ?? data['block_list'] ?? data['blocked_list'];
    if (rows is! List) throw const FormatException();
    final page = response.data;
    final next = offset + rows.length;
    final items = <String, Identity>{};
    for (final row in rows) {
      if (row is! Map<String, dynamic>) continue;
      final record = ApiObject(row);
      final profile = record.object('blocked_user') ?? record.object('user');
      final user = profile == null ? record : ApiObject(profile);
      // A block record's own ID and the acting account are not the target UID.
      final id = record.integer('blocked_id') ?? user.integer('uid');
      if (id == null || id <= 0 || '$id' == owner) continue;
      final uid = '$id';
      items[uid] = (
        uid: uid,
        name: (record.string('blocked_username') ?? user.string('username') ?? '').trim(),
        avatar:
            webUri(record.string('blocked_avatar_url') ?? user.string('avatar_url'))?.toString() ??
            '',
      );
    }
    if (rows.isNotEmpty && items.isEmpty) throw const FormatException();
    return (
      items: items.values.toList(growable: false),
      next: next,
      more:
          rows.isNotEmpty &&
          (page.hasMore ??
              (page.totalCount == null ? rows.length >= size : next < page.totalCount!)),
    );
  }
}
