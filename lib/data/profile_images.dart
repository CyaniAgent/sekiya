part of 'accounts.dart';

enum ProfileImage {
  avatar('avatar'),
  horizontal('cover-h'),
  vertical('cover-v');

  const ProfileImage(this._endpoint);
  final String _endpoint;

  String url(Member member) => switch (this) {
    avatar => member.avatar,
    horizontal => member.horizontalCover,
    vertical => member.verticalCover,
  };
}

extension ProfileImages on Accounts {
  Future<Member> profileImages(int version) async {
    _check(version);
    final identity = profile(Site.main)!;
    final user = (await _api.auth.getUser(identity.uid)).data;
    _check(version);
    final member = mapMember(
      user,
      Member(uid: identity.uid, name: identity.name, avatar: identity.avatar),
    );
    final current = profile(Site.main)!;
    if (current.avatar != member.avatar) {
      final updated = (uid: current.uid, name: current.name, avatar: member.avatar);
      _profiles[Site.main] = updated;
      if (_saved[current.uid] case final saved?) {
        _saved[current.uid] = (identity: updated, token: saved.token);
      }
      _notify();
    }
    return member;
  }

  Future<void> uploadProfileImage(
    int version,
    ProfileImage type, {
    required Uint8List bytes,
    required String extension,
    required String mime,
    required OttohubCancellationToken cancellation,
  }) async {
    _check(version);
    if (!_busy.add(Site.main)) throw const FormatException();
    _notify();
    try {
      // SDK 1.2 accepts a multipart record through RawApi. Its typed profile
      // image methods send JSON, but the website uses the file_jpg form field.
      await _api.raw.request(
        method: 'POST',
        path: '/api/profile/${type._endpoint}',
        body: (
          token: _api.token!,
          image: http.MultipartFile.fromBytes(
            'file_jpg',
            bytes,
            filename: 'image.$extension',
            contentType: http.MediaType.parse(mime),
          ),
        ),
        cancellationToken: cancellation,
      );
      _check(version);
    } finally {
      _busy.remove(Site.main);
      _notify();
    }
  }
}
