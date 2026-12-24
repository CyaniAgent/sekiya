import 'package:file_selector/file_selector.dart';
import 'package:material_ui/material_ui.dart';
import 'package:ottohub_sdk_dart/ottohub_sdk_dart.dart';
import 'package:provider/provider.dart';

import '../l10n/strings.dart';
import '../data/accounts.dart';
import '../data/library.dart';
import '../data/mapping.dart';
import '../data/submission.dart';
import '../domain/content.dart';
import 'core.dart';
import 'motion.dart';

bool insertImageLink(
  TextEditingController field,
  String url, {
  int? limit,
  int? maxCodeUnits,
  TextEditingValue? before,
}) {
  final current = field.value;
  final selection = before != null && current.text == before.text
      ? before.selection
      : current.selection;
  final start = selection.isValid ? selection.start : current.text.length;
  final end = selection.isValid ? selection.end : start;
  final escaped = url.replaceAll('(', '%28').replaceAll(')', '%29');
  final markdown = '![]($escaped)';
  final text = current.text.replaceRange(start, end, markdown);
  if (limit != null && text.characters.length > limit) return false;
  if (maxCodeUnits != null && text.length > maxCodeUnits) return false;
  field.value = TextEditingValue(
    text: text,
    selection: TextSelection.collapsed(offset: start + markdown.length),
  );
  return true;
}

enum _ImageSource { upload, link }

class InsertImage extends StatefulWidget {
  const InsertImage({
    required this.field,
    required this.owner,
    required this.onBusy,
    required this.enabled,
    this.limit,
    this.maxCodeUnits,
    this.onInserted,
    this.expanded = false,
    super.key,
  });
  final TextEditingController field;
  final String owner;
  final ValueChanged<bool> onBusy;
  final bool enabled, expanded;
  final int? limit, maxCodeUnits;
  final VoidCallback? onInserted;

  @override
  State<InsertImage> createState() => _InsertImageState();
}

class _InsertImageState extends State<InsertImage> {
  OttohubCancellationToken? _task;

  @override
  void dispose() {
    _task?.cancel();
    super.dispose();
  }

  bool _active(OttohubCancellationToken task) =>
      mounted &&
      !task.isCancelled &&
      context.read<Accounts>().owner == widget.owner &&
      widget.owner != 'guest';

  Future<Uri?> _select(OttohubCancellationToken task) async {
    final source = await showModalBottomSheet<_ImageSource>(
      context: context,
      showDragHandle: true,
      builder: (sheet) => SafeArea(
        child: ListView(
          shrinkWrap: true,
          children: [
            ListTile(
              leading: const Icon(Icons.add_photo_alternate_outlined),
              title: Text(context.l10n.pickImage),
              subtitle: Text(context.l10n.imageHost),
              onTap: () => Navigator.pop(sheet, _ImageSource.upload),
            ),
            ListTile(
              leading: const Icon(Icons.link_rounded),
              title: Text(context.l10n.insertImageLink),
              onTap: () => Navigator.pop(sheet, _ImageSource.link),
            ),
          ],
        ),
      ),
    );
    if (!mounted || !_active(task) || source == null) return null;
    if (source == _ImageSource.link) {
      final raw = await inputText(context, context.l10n.insertHttpsImage, max: 4096);
      if (!mounted || raw == null) return null;
      final url = webUri(raw);
      if (url == null || raw.contains(RegExp(r'\s'))) {
        throw SubmissionIssue(context.l10n.invalidImageLink);
      }
      return url;
    }
    final file = await openFile(
      acceptedTypeGroups: [
        XTypeGroup(
          label: context.l10n.image,
          extensions: ['jpg', 'jpeg', 'png', 'webp', 'gif'],
          mimeTypes: ['image/jpeg', 'image/png', 'image/gif', 'image/webp'],
          uniformTypeIdentifiers: ['public.image'],
        ),
      ],
    );
    if (file == null || !_active(task)) return null;
    final image = await SelectedMedia.read(file, cover: true);
    if (!mounted || !_active(task)) return null;
    return context.read<Library>().uploadImage(image, task);
  }

  Future<void> _insert() async {
    if (_task != null || !widget.enabled) return;
    final task = OttohubCancellationToken();
    if (!_active(task)) return;
    final before = widget.field.value;
    setState(() => _task = task);
    widget.onBusy(true);
    try {
      final uri = await _select(task);
      if (!mounted || !_active(task) || uri == null) return;
      if (!insertImageLink(
        widget.field,
        uri.toString(),
        limit: widget.limit,
        maxCodeUnits: widget.maxCodeUnits,
        before: before,
      )) {
        throw SubmissionIssue(context.l10n.imageTooLong);
      }
      widget.onInserted?.call();
    } catch (e) {
      if (mounted && _active(task)) {
        toast(
          context,
          e is SubmissionIssue
              ? context.l10n.issue(e.message)
              : context.l10n.imageInsertFailed(context.l10n.issue(errorText(e))),
        );
      }
    } finally {
      if (mounted) {
        setState(() => _task = null);
        widget.onBusy(false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_task case final task?) {
      return IconButton(
        tooltip: context.l10n.cancelImage,
        onPressed: task.cancel,
        icon: const Stack(
          alignment: Alignment.center,
          children: [
            SizedBox.square(dimension: 21, child: CircularProgressIndicator(strokeWidth: 2)),
            Icon(Icons.close_rounded, size: 14),
          ],
        ),
      );
    }
    return widget.expanded
        ? TextButton.icon(
            onPressed: context.touchAction(widget.enabled ? _insert : null),
            icon: const Icon(Icons.image_outlined),
            label: Text(context.l10n.insertImage),
          )
        : IconButton(
            tooltip: context.l10n.insertImage,
            onPressed: context.touchAction(widget.enabled ? _insert : null),
            icon: const Icon(Icons.image_outlined),
          );
  }
}
