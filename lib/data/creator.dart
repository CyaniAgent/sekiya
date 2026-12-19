part of 'library.dart';

class CreatorDraft {
  const CreatorDraft({
    this.title = '',
    this.body = '',
    this.tags = '',
    this.video = '',
    this.sensitive = false,
    this.extra = const {},
    this.submission,
  });
  final String title, body, tags, video;
  final bool sensitive;
  final VideoSubmission? submission;
  // Preserve channel visibility and forwards when continuing a cloud draft.
  final Map<String, int> extra;

  static List<String> parseTags(Object? value) {
    var raw = value;
    if (raw is String && raw.trimLeft().startsWith('[')) {
      try {
        raw = jsonDecode(raw);
      } on FormatException {
        // Older drafts use plain comma-separated tags.
      }
    }
    final parts = raw is List
        ? raw.whereType<String>()
        : (raw?.toString() ?? '').split(RegExp('[,，#]'));
    return parts.map((s) => s.trim()).where((s) => s.isNotEmpty).toSet().toList();
  }

  factory CreatorDraft.fromRecord(ApiObject record, {bool videoDraft = false}) {
    final id = record.integer('attached_vid') ?? 0;
    return CreatorDraft(
      submission: videoDraft ? VideoSubmission.fromRecord(record) : null,
      title: record.string('title') ?? '',
      body: record.string(videoDraft ? 'intro' : 'content') ?? '',
      tags: parseTags(record['tag'] ?? record['tags']).join('，'),
      video: id > 0 ? '$id' : '',
      sensitive: record.boolean('is_gore') ?? false,
      extra: {
        for (final key in [
          'channel_id',
          'channel_section_id',
          'channel_only_visible',
          'forward_bid',
        ])
          if (record.integer(key) case final int value when value > 0) key: value,
      },
    );
  }
  Map<String, Object> get fields {
    final normalized = video.trim().toLowerCase().replaceFirst(RegExp(r'^ov\s*'), '');
    final id = int.tryParse(normalized);
    final labels = parseTags(tags);
    if (labels.length > 10 ||
        normalized.isNotEmpty && ((id ?? 0) <= 0 || extra.containsKey('forward_bid'))) {
      throw const FormatException();
    }
    return {
      'title': title.trim().isEmpty ? '草稿' : title.trim(),
      'content': body,
      if (labels.isNotEmpty) 'tag': jsonEncode(labels),
      'is_gore': sensitive ? 1 : 0,
      'channel_id': 0,
      ...extra,
      if (extra.containsKey('channel_id'))
        'channel_only_visible': extra['channel_only_visible'] ?? 0,
      if (id != null || extra.containsKey('forward_bid')) ...{
        'attached_vid': id ?? 0,
        'forward_bid': extra['forward_bid'] ?? 0,
      },
    };
  }
}

extension CreatorLibrary on Library {
  Future<CreatorDraft?> loadDraft({required bool video}) async {
    try {
      final record = video
          ? (await _api.videos.drafts()).data.items.firstOrNull
          : (await _api.blogs.loadForEdit({})).data;
      if (record == null ||
          ![
            'title',
            'content',
            'intro',
            'draft_id',
            'video_url',
            'cover_url',
          ].any(record.json.containsKey)) {
        return null;
      }
      return CreatorDraft.fromRecord(record, videoDraft: video);
    } on OttohubApiException catch (e) {
      if (e.message == 'draft_not_found' || e.apiCode == 'draft_not_found') return null;
      rethrow;
    }
  }

  Future<void> savePost(CreatorDraft draft, {required bool submit}) async {
    if (submit) {
      await _api.blogs.submit(draft.fields);
    } else {
      await _api.blogs.saveDraft(draft.fields);
    }
  }

  VideoUpload createUpload() => VideoUpload(_api);

  Future<void> publishVideo() => _api.videos.publishDraft({});

  Future<void> saveVideoDraft(CreatorDraft draft, {required bool existing}) async {
    final fields = <String, Object>{
      ...?draft.submission?.fields,
      ...draft.extra,
      if (draft.extra.containsKey('channel_id'))
        'channel_only_visible': draft.extra['channel_only_visible'] ?? 0,
      'tags': CreatorDraft.parseTags(draft.tags),
      'title': draft.title.trim(),
      'intro': draft.body,
      'is_gore': draft.sensitive ? 1 : 0,
    };
    if (existing) {
      await _api.videos.updateDraft(fields);
    } else {
      await _api.videos.createDraft(fields);
    }
  }
}
