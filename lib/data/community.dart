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
    const size = 20;
    final response = await _api.following.blockList(offset: offset, limit: size);
    _check(version);
    final data = response.raw['data'];
    if (data is! Map || data['user_list'] is! List) throw const FormatException();
    final page = response.data;
    final next = offset + page.items.length;
    final items = <Identity>[];
    for (final user in page.items) {
      final uid = user.id;
      if (uid == null || (int.tryParse(uid) ?? 0) <= 0) continue;
      items.add((
        uid: uid,
        name: user.username ?? '',
        avatar: webUri(user.avatarUrl)?.toString() ?? '',
      ));
    }
    return (
      items: items,
      next: next,
      more:
          page.items.isNotEmpty &&
          (page.totalCount == null ? page.items.length >= size : next < page.totalCount!),
    );
  }
}
