import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:file_selector/file_selector.dart';
import 'package:material_ui/material_ui.dart';
import 'package:ottohub_sdk_dart/ottohub_sdk_dart.dart';
import 'package:provider/provider.dart';

import '../data/accounts.dart';
import '../data/mapping.dart';
import '../data/submission.dart';
import '../domain/content.dart';
import '../l10n/strings.dart';
import 'core.dart';

class ProfileImagesPage extends StatefulWidget {
  const ProfileImagesPage({super.key});

  @override
  State<ProfileImagesPage> createState() => _ProfileImagesPageState();
}

class _ProfileImagesPageState extends State<ProfileImagesPage> {
  static const _maxSize = 10 * 1024 * 1024;
  late final _auth = context.read<Accounts>();
  late final _version = _auth.sessionVersion;
  Member? _member;
  ({ProfileImage type, SelectedMedia file, Uint8List bytes})? _draft;
  OttohubCancellationToken? _upload;
  bool _choosing = false, _reading = true, _submitted = false;
  String? _error;
  bool get _active => mounted && _auth.current(_version);

  @override
  void initState() {
    super.initState();
    _refresh();
  }

  @override
  void dispose() {
    _upload?.cancel();
    super.dispose();
  }

  Future<void> _refresh() async {
    try {
      final member = await _auth.profileImages(_version);
      if (_active) _member = member;
    } catch (_) {
      if (_active) _member = null;
    } finally {
      if (mounted) setState(() => _reading = false);
    }
  }

  String _label(ProfileImage type) => switch (type) {
    ProfileImage.avatar => context.l10n.reportAvatar,
    ProfileImage.horizontal => context.l10n.reportHorizontal,
    ProfileImage.vertical => context.l10n.reportVertical,
  };

  Future<void> _pick(ProfileImage type) async {
    if (!_active || _choosing || _upload != null || _draft != null) return;
    final l = context.l10n;
    setState(() {
      _choosing = true;
      _error = null;
    });
    try {
      final picked = await openFile(
        acceptedTypeGroups: [
          XTypeGroup(
            label: l.image,
            extensions: const ['jpg', 'jpeg', 'png', 'webp', 'gif'],
            mimeTypes: const ['image/jpeg', 'image/png', 'image/webp', 'image/gif'],
            uniformTypeIdentifiers: const ['public.image'],
          ),
        ],
      );
      if (!_active || picked == null) return;
      final file = await SelectedMedia.read(picked, cover: true);
      if (!_active) return;
      if (file.size > _maxSize) throw SubmissionIssue(l.profileImageTooLarge);
      final bytes = await picked.readAsBytes();
      if (!_active) return;
      if (bytes.length != file.size) throw const FormatException();
      final buffer = await ui.ImmutableBuffer.fromUint8List(bytes);
      try {
        final info = await ui.ImageDescriptor.encoded(buffer);
        try {
          final codec = await info.instantiateCodec(targetWidth: info.width.clamp(1, 128));
          try {
            final frame = await codec.getNextFrame();
            frame.image.dispose();
          } finally {
            codec.dispose();
          }
        } finally {
          info.dispose();
        }
      } finally {
        buffer.dispose();
      }
      if (_active) {
        _draft = (type: type, file: file, bytes: bytes);
      }
    } catch (e) {
      if (_active) _error = e is SubmissionIssue ? l.issue(e.message) : l.profileImagePickFailed;
    } finally {
      if (mounted) setState(() => _choosing = false);
    }
  }

  Future<void> _submit() async {
    final draft = _draft;
    if (draft == null || _upload != null || !_active) return;
    final l = context.l10n;
    final task = OttohubCancellationToken();
    setState(() {
      _upload = task;
      _error = null;
    });
    try {
      await _auth.uploadProfileImage(
        _version,
        draft.type,
        bytes: draft.bytes,
        extension: draft.file.extension,
        mime: draft.file.mime,
        cancellation: task,
      );
      if (!mounted || !_auth.current(_version)) return;
      setState(() {
        _draft = null;
        _submitted = true;
        _reading = true;
      });
      toast(context, l.profileImageSubmitted(_label(draft.type)));
      await _refresh();
    } catch (e) {
      if (_active) _error = l.profileImageUploadFailed(l.issue(errorText(e)));
    } finally {
      if (mounted) setState(() => _upload = null);
    }
  }

  Future<void> _leave(bool popped) async {
    if (popped || _choosing || _upload != null) return;
    if (_draft != null && _active) {
      final l = context.l10n;
      if (!await confirm(context, l.profileDiscard, l.profileLeave)) return;
    }
    if (mounted) Navigator.pop(context, _submitted);
  }

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final active = context.watch<Accounts>().current(_version);
    final draft = _draft;
    return PopScope<bool>(
      canPop: !active || !_submitted && draft == null && !_choosing && _upload == null,
      onPopInvokedWithResult: (popped, _) => _leave(popped),
      child: Scaffold(
        appBar: AppBar(title: Text(l.profileImages)),
        body: SafeArea(
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 640),
              child: !active
                  ? StatusPanel(l.loginExpired)
                  : ListView(
                      padding: const EdgeInsets.all(20),
                      children: [
                        Text(l.profileImageReviewHelp),
                        const SizedBox(height: 12),
                        if (_reading || _upload != null || _choosing)
                          const LinearProgressIndicator(),
                        if (_member == null && !_reading)
                          TextButton(
                            onPressed: () {
                              setState(() => _reading = true);
                              _refresh();
                            },
                            child: Text(l.loadRetry),
                          ),
                        for (final type in ProfileImage.values)
                          ListTile(
                            contentPadding: EdgeInsets.zero,
                            leading: type == ProfileImage.avatar
                                ? Avatar(_member?.avatar ?? '', size: 44)
                                : SizedBox(
                                    width: 54,
                                    height: 44,
                                    child: Photo(
                                      _member == null ? '' : type.url(_member!),
                                      width: 54,
                                    ),
                                  ),
                            title: Text(_label(type)),
                            trailing: const Icon(Icons.add_photo_alternate_outlined),
                            enabled: draft == null && !_choosing && !_reading && _upload == null,
                            onTap: () => _pick(type),
                          ),
                        if (draft != null) ...[
                          const Divider(),
                          Text(
                            l.profileImagePreview(_label(draft.type)),
                            style: Theme.of(context).textTheme.titleMedium,
                          ),
                          Padding(
                            padding: const EdgeInsets.symmetric(vertical: 10),
                            child: Center(
                              child: SizedBox(
                                height: draft.type == ProfileImage.avatar ? 140 : 200,
                                child: Image.memory(
                                  draft.bytes,
                                  cacheWidth: 600,
                                  fit: BoxFit.contain,
                                  errorBuilder: (_, _, _) =>
                                      Center(child: Text(l.profileImagePickFailed)),
                                ),
                              ),
                            ),
                          ),
                          Wrap(
                            spacing: 8,
                            runSpacing: 8,
                            children: [
                              FilledButton(
                                onPressed: _upload == null ? _submit : null,
                                child: Text(l.profileImageSubmit),
                              ),
                              TextButton(
                                onPressed: _upload == null
                                    ? () => setState(() {
                                        _draft = null;
                                        _error = null;
                                      })
                                    : null,
                                child: Text(l.cancel),
                              ),
                            ],
                          ),
                        ],
                        if (_error case final error?)
                          Semantics(
                            liveRegion: true,
                            child: Text(
                              error,
                              style: TextStyle(color: Theme.of(context).colorScheme.error),
                            ),
                          ),
                      ],
                    ),
            ),
          ),
        ),
      ),
    );
  }
}
