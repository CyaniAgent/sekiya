import 'package:file_selector/file_selector.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../l10n/strings.dart';
import '../data/accounts.dart';
import '../data/library.dart';
import '../data/mapping.dart';
import '../data/preferences.dart';
import '../data/submission.dart';
import '../data/video_upload.dart';
import '../domain/content.dart';
import 'browse.dart';
import 'core.dart';
import 'document_page.dart';
import 'skeleton.dart';
import 'input_panels.dart';
import 'markdown_toolbar.dart';
import 'submission_fields.dart';

class CreatorEditor extends StatefulWidget {
  const CreatorEditor({required this.owner, required this.video, required this.cloud, super.key});
  final String owner;
  final bool video, cloud;

  @override
  State<CreatorEditor> createState() => _CreatorEditorHost();
}

class _CreatorEditorHost extends State<CreatorEditor> {
  var _editor = GlobalKey<_CreatorEditorState>();

  @override
  Widget build(BuildContext context) {
    final active = context.select<Accounts, String>((a) => a.owner);
    // Uploaded assets and remote drafts can only be edited by their owner.
    final uid = widget.video || widget.cloud ? widget.owner : active;
    if (uid == 'guest' || uid != active) {
      return Scaffold(body: StatusPanel(context.l10n.accountChanged));
    }
    // Never share text controllers or undo history between identities.
    final previous = _editor.currentState;
    double? keyboardHeight;
    if (previous != null && previous.widget.owner != uid) {
      keyboardHeight = previous.accountPanelHeight;
      _editor = GlobalKey<_CreatorEditorState>();
    }
    return _Editor(
      owner: uid,
      video: widget.video,
      cloud: widget.cloud,
      keyboardHeight: keyboardHeight,
      key: _editor,
    );
  }
}

class _Editor extends StatefulWidget {
  const _Editor({
    required this.owner,
    required this.video,
    required this.cloud,
    this.keyboardHeight,
    super.key,
  });
  final String owner;
  final double? keyboardHeight;
  final bool video, cloud;

  @override
  State<_Editor> createState() => _CreatorEditorState();
}

class _CreatorEditorState extends State<_Editor> with InputPanels<_Editor> {
  final _undo = UndoHistoryController();
  final _title = TextEditingController(),
      _body = TextEditingController(),
      _tags = TextEditingController(),
      _videoId = TextEditingController();
  late final _shelf = context.read<Shelf>();
  late final _library = context.read<Library>();
  bool _loading = false, _busy = false, _preview = false, _sensitive = false, _existing = false;
  String? _loadError;
  VideoSubmission _media = VideoSubmission();
  VideoUpload? _upload;
  double? _progress;
  String _stage = '';
  bool _choosing = false;
  Map<String, int> _extra = const {};
  String get _key => widget.video
      ? 'studio:video'
      : widget.cloud
      ? 'studio:cloud'
      : 'studio:post';

  @override
  void initState() {
    super.initState();
    if (widget.keyboardHeight case final height?) restoreKeyboard(height);
    final saved = _shelf.creatorDrafts[_key];
    if (saved != null) {
      _existing = saved.existing;
      _fill(saved.draft);
    } else if (widget.cloud || widget.video) {
      _load();
    }
  }

  void _remember() {
    final current = _current;
    if (current.title.isEmpty &&
        current.body.isEmpty &&
        current.tags.isEmpty &&
        current.video.isEmpty &&
        !widget.video) {
      _shelf.creatorDrafts.remove(_key);
    } else {
      _shelf.creatorDrafts[_key] = (draft: current, existing: _existing);
    }
  }

  void _fill(CreatorDraft draft) {
    _title.text = draft.title;
    _body.text = draft.body;
    _tags.text = draft.tags;
    _videoId.text = draft.video;
    _sensitive = draft.sensitive;
    _extra = draft.extra;
    _media = draft.submission ?? VideoSubmission();
  }

  CreatorDraft get _current => CreatorDraft(
    title: _title.text,
    body: _body.text,
    tags: _tags.text,
    video: _videoId.text,
    sensitive: _sensitive,
    extra: _extra,
    submission: widget.video ? _media : null,
  );

  bool get _active => mounted && context.read<Shelf>() == _shelf && _shelf.owner == widget.owner;
  Future<void> _load() async {
    setState(() {
      _loading = true;
      _loadError = null;
    });
    try {
      final draft = await _library.loadDraft(video: widget.video);
      if (!_active) return;
      _existing = draft != null;
      _fill(draft ?? const CreatorDraft());
    } catch (e) {
      _loadError = errorText(e);
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  void dispose() {
    _upload?.cancel();
    _undo.dispose();
    for (final ctrl in [_title, _body, _tags, _videoId]) {
      ctrl.dispose();
    }
    super.dispose();
  }

  Future<void> _choose(bool cover) async {
    if (_choosing || _busy) return;
    setState(() => _choosing = true);
    try {
      final file = await openFile(
        acceptedTypeGroups: [
          cover
              ? XTypeGroup(
                  label: context.l10n.cover,
                  extensions: ['jpg', 'jpeg', 'png', 'gif', 'webp'],
                  mimeTypes: ['image/jpeg', 'image/png', 'image/gif', 'image/webp'],
                  uniformTypeIdentifiers: ['public.image'],
                )
              : XTypeGroup(
                  label: context.l10n.videos,
                  extensions: ['mp4', 'mov', 'm4v'],
                  mimeTypes: ['video/mp4', 'video/quicktime', 'video/x-m4v'],
                  uniformTypeIdentifiers: ['public.movie'],
                ),
        ],
      );
      if (file == null || !_active) return;
      final media = await SelectedMedia.read(file, cover: cover);
      if (!_active) return;
      if (cover) {
        _media.pickedCover = media;
      } else {
        _media.pickedVideo = media;
        if (_title.text.trim().isEmpty) {
          _title.text = file.name.replaceFirst(RegExp(r'\.[^.]+$'), '');
        }
      }
      _remember();
    } catch (e) {
      if (mounted && _active) {
        toast(
          context,
          e is SubmissionIssue ? context.l10n.issue(e.message) : context.l10n.fileReadFailed,
        );
      }
    } finally {
      if (mounted) setState(() => _choosing = false);
    }
  }

  Future<void> _sendFiles(VideoUpload task) async {
    for (final file in [_media.pickedVideo, _media.pickedCover].nonNulls) {
      task.check();
      if (!_active) return;
      setState(() {
        _stage = file.isCover ? context.l10n.uploadCover : context.l10n.uploadVideo;
        _progress = 0;
        _upload = task;
      });
      final path = await task.send(file, (value) {
        if (mounted && (_progress == null || value == 1 || (value - _progress!).abs() >= .005)) {
          setState(() => _progress = value);
        }
      });
      if (!_active) return;
      task.check();
      if (file.isCover) {
        _media.cover = path;
        _media.pickedCover = null;
        _media.preview = '';
      } else {
        _media.video = path;
        _media.duration = file.duration!;
        _media.pickedVideo = null;
      }
      _remember();
    }
  }

  Future<void> _save({bool submit = false}) async {
    if (_busy || _choosing || !_active) return;
    closePanel();
    final draft = _current;
    if (draft.title.trim().isEmpty && (submit || widget.video || draft.body.trim().isEmpty)) {
      toast(context, context.l10n.titleRequired);
      return;
    }
    final labels = CreatorDraft.parseTags(draft.tags);
    if (labels.length > 10) {
      toast(context, context.l10n.tagLimit);
      return;
    }
    if (widget.video) {
      final issue = _media.validate(publish: submit);
      if (issue != null || submit && labels.isEmpty) {
        toast(context, context.l10n.optionalIssue(issue) ?? context.l10n.tagRequired);
        return;
      }
    } else {
      if (submit && draft.body.trim().isEmpty) {
        toast(context, context.l10n.postRequired);
        return;
      }
      try {
        draft.fields;
      } on FormatException {
        toast(context, context.l10n.videoIdRequired);
        return;
      }
    }
    final target = widget.video ? context.l10n.videoSingular : context.l10n.postSingular;
    if (!await confirm(
          context,
          submit ? context.l10n.submitQuestion(target) : context.l10n.saveToCloudQuestion,
          submit ? context.l10n.confirmSubmit : context.l10n.confirmSave,
          body: submit
              ? '${draft.title.trim()}\n${_extra['channel_only_visible'] == 1
                    ? context.l10n.channelOnly
                    : widget.video
                    ? context.l10n.reviewAfterSave
                    : context.l10n.publishAfterSubmit}'
              : _existing || !widget.video
              ? context.l10n.updateDraft(target)
              : context.l10n.uploadDraftDescription,
        ) ||
        !mounted ||
        _busy ||
        !_active) {
      return;
    }
    FocusScope.of(context).unfocus();
    setState(() {
      _busy = true;
      _stage = submit ? context.l10n.submitting : context.l10n.saving;
    });
    final task = widget.video ? _library.createUpload() : null;
    var saved = false;
    try {
      if (task != null) {
        await _sendFiles(task);
        if (!_active) return;
        task.check();
        setState(() {
          _upload = null;
          _progress = null;
          _stage = context.l10n.saveDraft;
        });
        await _library.saveVideoDraft(draft, existing: _existing);
        if (!_active) return;
        _existing = saved = true;
        _remember();
        if (submit) {
          task.check();
          setState(() => _stage = context.l10n.submitting);
          await _library.publishVideo();
        }
      } else {
        await _library.savePost(draft, submit: submit);
      }
      if (!mounted || !_active) return;
      _existing = true;
      _shelf.creatorDrafts.remove(_key);
      if (submit) {
        if (!widget.video) _shelf.invalidateTimeline();
        toast(context, context.l10n.submitted(target));
        setState(() => _busy = false);
        Navigator.of(context).pop(true);
      } else {
        toast(context, context.l10n.savedToCloud);
      }
    } catch (e) {
      if (mounted && _active) {
        _remember();
        final message = context.l10n.issue(e is SubmissionIssue ? e.message : errorText(e));
        toast(
          context,
          task?.cancelled == true
              ? context.l10n.cancelledWithDraft
              : saved
              ? context.l10n.checkSubmission(message)
              : context.l10n.saveUnconfirmed(
                  submit ? context.l10n.submit : context.l10n.save,
                  message,
                ),
        );
      }
    } finally {
      task?.close();
      if (mounted) {
        setState(() {
          _busy = false;
          _upload = null;
          _progress = null;
        });
      }
    }
  }

  Widget _input(TextEditingController ctrl, String label, {int lines = 1, String? hint}) =>
      TextField(
        controller: ctrl,
        onTap: ctrl == _body ? resumeTyping : closePanel,
        focusNode: ctrl == _body ? panelFocus : null,
        undoController: ctrl == _body && !widget.video ? _undo : null,
        readOnly: _busy || _choosing,
        textInputAction: lines == 1 ? TextInputAction.next : TextInputAction.newline,
        minLines: lines,
        maxLines: lines == 1 ? 1 : null,
        onChanged: (_) => _remember(),
        decoration: InputDecoration(
          filled: true,
          labelText: label,
          hintText: hint,
          counter: ctrl == _tags
              ? ValueListenableBuilder(
                  valueListenable: _tags,
                  builder: (context, value, _) {
                    final count = CreatorDraft.parseTags(value.text).length;
                    final theme = Theme.of(context);
                    return Text(
                      '$count / 10',
                      semanticsLabel: context.l10n.tagsAdded(count),
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: count > 10
                            ? theme.colorScheme.error
                            : theme.colorScheme.onSurfaceVariant,
                      ),
                    );
                  },
                )
              : null,
          alignLabelWithHint: true,
          border: UnderlineInputBorder(
            borderRadius: BorderRadius.circular(16),
            borderSide: BorderSide.none,
          ),
        ),
      );

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final ok = !_loading && _loadError == null;
    return PopScope(
      canPop: !_busy,
      child: Scaffold(
        appBar: AppBar(
          title: Text(
            widget.video
                ? context.l10n.submitVideo
                : widget.cloud
                ? context.l10n.postDraft
                : context.l10n.writePost,
          ),
          actions: [
            if (!_busy && !_choosing) const ContentRulesIcon(),
            if (ok)
              TextButton(
                onPressed: _busy || _choosing
                    ? null
                    : () {
                        closePanel();
                        FocusScope.of(context).unfocus();
                        setState(() => _preview = !_preview);
                      },
                child: Text(_preview ? context.l10n.edit : context.l10n.preview),
              ),
          ],
        ),
        bottomNavigationBar: _busy
            ? SafeArea(
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(16, 4, 16, 10),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Row(
                        children: [
                          Expanded(
                            child: Text(
                              [
                                _stage,
                                if (_progress case final p?) '${(p * 100).floor()}%',
                              ].join(' · '),
                            ),
                          ),
                          if (_upload != null)
                            TextButton(
                              onPressed: _upload!.cancel,
                              child: Text(context.l10n.cancelUpload),
                            ),
                        ],
                      ),
                      const SizedBox(height: 6),
                      LinearProgressIndicator(value: _progress),
                    ],
                  ),
                ),
              )
            : null,
        body: SafeArea(
          child: Column(
            children: [
              Expanded(
                child: _loading
                    ? const FeedSkeleton(Feed.posts, rows: 3)
                    : _loadError != null
                    ? StatusPanel(context.l10n.issue(_loadError!), onTap: _load)
                    : Center(
                        child: ConstrainedBox(
                          constraints: const BoxConstraints(maxWidth: 780),
                          child: ListView(
                            padding: const EdgeInsets.fromLTRB(16, 8, 16, 32),
                            keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
                            children: [
                              if (widget.video) ...[
                                SubmissionFields(
                                  media: _media,
                                  choosing: _choosing,
                                  readOnly: _preview || _busy,
                                  onPick: _choose,
                                  onChanged: () {
                                    setState(() {});
                                    _remember();
                                  },
                                ),
                                const SizedBox(height: 16),
                              ],
                              if (widget.cloud && !_existing && !widget.video)
                                Padding(
                                  padding: const EdgeInsets.only(bottom: 16),
                                  child: Text(
                                    context.l10n.noCloudDraft,
                                    style: theme.textTheme.bodySmall,
                                  ),
                                ),
                              if (_extra['channel_id'] case final id?)
                                Text(
                                  '${context.l10n.channelLink(id)}${_extra['channel_only_visible'] == 1 ? context.l10n.channelOnlySuffix : ''}',
                                ),
                              if (_extra['forward_bid'] case final id?)
                                Text(context.l10n.forwarded(id)),
                              if (_preview) ...[
                                if (_sensitive)
                                  ListTile(
                                    contentPadding: EdgeInsets.zero,
                                    leading: Icon(Icons.visibility_off_outlined),
                                    title: Text(context.l10n.sensitive),
                                  ),
                                SelectionArea(
                                  child: Text(
                                    _title.text.trim(),
                                    style: theme.textTheme.headlineSmall,
                                  ),
                                ),
                                const SizedBox(height: 14),
                                if (_body.text.trim().isNotEmpty) BodyText(_body.text),
                                if (_title.text.trim().isEmpty &&
                                    _body.text.trim().isEmpty &&
                                    !widget.video)
                                  StatusPanel(
                                    context.l10n.noPreview,
                                    icon: Icons.edit_note_rounded,
                                    detail: context.l10n.previewInstructions,
                                  ),
                                if (!widget.video && _videoId.text.trim().isNotEmpty)
                                  Text(context.l10n.linkedId(_videoId.text)),
                                if (_tags.text.isNotEmpty)
                                  Wrap(
                                    spacing: 6,
                                    children: [
                                      for (final tag in CreatorDraft.parseTags(_tags.text))
                                        Chip(label: Text(tag)),
                                    ],
                                  ),
                              ] else ...[
                                _input(_title, context.l10n.title),
                                const SizedBox(height: 12),
                                if (!widget.video)
                                  MarkdownToolbar(
                                    field: _body,
                                    focus: panelFocus,
                                    undo: _undo,
                                    enabled: !_busy && !_choosing,
                                    onChanged: _remember,
                                  ),
                                _input(
                                  _body,
                                  widget.video ? context.l10n.description : context.l10n.postBody,
                                  lines: widget.video ? 4 : 6,
                                  hint: widget.video
                                      ? context.l10n.creatorIntroHint
                                      : context.l10n.postEditorHint,
                                ),
                                if (widget.video) ...[
                                  const SizedBox(height: 12),
                                  _input(_tags, context.l10n.tags, hint: context.l10n.tagsHint),
                                ] else ...[
                                  panelButtons(
                                    _body,
                                    owner: widget.owner,
                                    enabled: !_busy && !_choosing,
                                    expanded: true,
                                    accounts: !widget.cloud,
                                    onInserted: _remember,
                                    onBusy: (busy) => setState(() => _choosing = busy),
                                  ),
                                  _input(_tags, context.l10n.tags, hint: context.l10n.tagsHint),
                                  if (!_extra.containsKey('forward_bid')) ...[
                                    const SizedBox(height: 12),
                                    _input(
                                      _videoId,
                                      context.l10n.linkedVideo,
                                      hint: context.l10n.enterOv,
                                    ),
                                  ],
                                ],
                                SwitchListTile(
                                  contentPadding: EdgeInsets.zero,
                                  title: Text(context.l10n.sensitive),
                                  value: _sensitive,
                                  onChanged: _busy
                                      ? null
                                      : (v) {
                                          setState(() => _sensitive = v);
                                          _remember();
                                        },
                                ),
                              ],
                              const SizedBox(height: 16),
                              if (!_busy && !_choosing)
                                Wrap(
                                  alignment: WrapAlignment.end,
                                  spacing: 10,
                                  runSpacing: 8,
                                  children: [
                                    FilledButton.tonalIcon(
                                      onPressed: _save,
                                      icon: const Icon(Icons.cloud_upload_outlined),
                                      label: Text(context.l10n.saveDraft),
                                    ),
                                    FilledButton.icon(
                                      onPressed: () => _save(submit: true),
                                      icon: const Icon(Icons.send_rounded),
                                      label: Text(
                                        widget.video
                                            ? context.l10n.submitForReview
                                            : context.l10n.submitPost,
                                      ),
                                    ),
                                  ],
                                ),
                            ],
                          ),
                        ),
                      ),
              ),
              if (ok && !_preview && !widget.video)
                inputPanel(
                  _body,
                  owner: widget.owner,
                  enabled: !_busy && !_choosing,
                  onInserted: _remember,
                ),
            ],
          ),
        ),
      ),
    );
  }
}
