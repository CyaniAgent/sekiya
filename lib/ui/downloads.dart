import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../l10n/strings.dart';
import '../data/library.dart';
import '../data/offline.dart';
import '../domain/content.dart';
import 'core.dart';
import 'motion.dart';

Future<void> _download(BuildContext context, Entry item, Uri? uri) async {
  final files = context.read<Downloads>();
  final library = context.read<Library>();
  if (files.progress(item) != null || files.has(item)) return;
  final resume = files.paused(item);
  final transfer = files.download(
    item,
    uri,
    resolve: () async => (await library.resolve(item, private: true)).downloadSource(),
  );
  toast(context, resume ? context.l10n.downloadResumed : context.l10n.downloadQueued);
  await transfer;
  if (!context.mounted || files != context.read<Downloads>()) return;
  if (files.has(item)) {
    toast(context, context.l10n.downloadComplete(item.title));
  } else if (files.issue(item) case final issue?) {
    toast(context, context.l10n.issue(issue));
  }
}

String _progress(BuildContext context, Downloads files, Entry item, double progress) {
  if (files.saving(item)) return context.l10n.saving;
  if (progress == 0) return context.l10n.downloading;
  if (progress < .01) return '<1%';
  return '${(progress * 100).floor()}%';
}

String fileSize(int bytes) {
  const units = ['B', 'KB', 'MB', 'GB', 'TB'];
  var number = bytes.toDouble();
  var index = 0;
  while (number >= 1024 && index < units.length - 1) {
    number /= 1024;
    index++;
  }
  return '${number.toStringAsFixed(index == 0 ? 0 : 1)} ${units[index]}';
}

class DownloadButton extends StatelessWidget {
  const DownloadButton(
    this.item,
    this.uri, {
    required this.onManage,
    this.compact = false,
    super.key,
  });
  final Entry item;
  final Uri? uri;
  final bool compact;
  final VoidCallback onManage;
  @override
  Widget build(BuildContext context) {
    Widget button(
      IconData icon,
      String label,
      VoidCallback? onPressed, {
      String? hint,
      bool active = false,
    }) {
      if (!compact) {
        return IconAction(
          icon,
          label,
          onPressed,
          hint: hint,
          active: active,
          onLongPress: onManage,
        );
      }
      return Tooltip(
        message: hint ?? label,
        child: TextButton(
          onPressed: context.touchAction(onPressed),
          onLongPress: context.touchAction(onManage, TouchStrength.medium),
          style: TextButton.styleFrom(
            enableFeedback: false,
            foregroundColor: onPressed == null ? Colors.white60 : Colors.white,
            padding: EdgeInsets.zero,
            minimumSize: const Size.square(44),
            tapTargetSize: MaterialTapTargetSize.shrinkWrap,
          ),
          child: Icon(icon, size: 22),
        ),
      );
    }

    final files = context.watch<Downloads>();
    final progress = files.progress(item);
    if (progress != null) {
      final saving = files.saving(item);
      return button(
        saving ? Icons.save_outlined : Icons.pause_rounded,
        _progress(context, files, item, progress),
        saving ? null : () => files.pause(item),
        hint: saving ? context.l10n.savingDownload : context.l10n.pauseDownload,
        active: true,
      );
    }
    if (files.has(item)) {
      return button(
        Icons.download_done_rounded,
        context.l10n.downloaded,
        null,
        hint: context.l10n.downloads,
        active: true,
      );
    }
    if (files.paused(item)) {
      return button(
        Icons.play_arrow_rounded,
        context.l10n.continueAction,
        () => _download(context, item, null),
        hint: context.l10n.resumeDownload,
      );
    }
    final retry = files.issue(item) != null;
    return button(
      retry ? Icons.refresh_rounded : Icons.file_download_outlined,
      retry ? context.l10n.retry : context.l10n.download,
      () => _download(context, item, retry ? null : uri),
      hint: retry ? context.l10n.retryDownload : context.l10n.downloads,
    );
  }
}

class DownloadTaskRow extends StatelessWidget {
  const DownloadTaskRow(this.item, {super.key});
  final Entry item;
  @override
  Widget build(BuildContext context) {
    final files = context.watch<Downloads>();
    final progress = files.progress(item);
    final issue = files.issue(item);
    final paused = files.paused(item);
    final ratio = paused ? files.transferred(item) / files.total(item)! : progress;
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 10, 6, 10),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  item.title,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: theme.textTheme.titleSmall,
                ),
                const SizedBox(height: 6),
                if (ratio != null) ...[
                  LinearProgressIndicator(value: ratio > 0 ? ratio : null),
                  const SizedBox(height: 4),
                  Text(
                    [
                      if (paused && issue == null) context.l10n.paused,
                      _progress(context, files, item, ratio),
                      fileSize(files.transferred(item)),
                      if (files.total(item) case final int total) '/ ${fileSize(total)}',
                    ].join('  '),
                    style: theme.textTheme.bodySmall,
                  ),
                ],
                if (issue != null)
                  Text(
                    context.l10n.issue(issue),
                    style: theme.textTheme.bodySmall?.copyWith(color: theme.colorScheme.error),
                  ),
              ],
            ),
          ),
          if (progress != null) ...[
            IconButton(
              tooltip: context.l10n.pauseDownload,
              onPressed: files.saving(item) ? null : () => files.pause(item),
              icon: const Icon(Icons.pause_rounded),
            ),
            IconButton(
              tooltip: context.l10n.cancelDownload,
              onPressed: files.saving(item) ? null : () => files.cancel(item),
              icon: const Icon(Icons.close_rounded),
            ),
          ] else ...[
            IconButton(
              tooltip: paused ? context.l10n.resumeDownload : context.l10n.retryDownload,
              onPressed: () => _download(context, item, null),
              icon: Icon(paused ? Icons.play_arrow_rounded : Icons.refresh_rounded),
            ),
            IconButton(
              tooltip: context.l10n.removeTask,
              onPressed: () => files.dismiss(item),
              icon: const Icon(Icons.close_rounded),
            ),
          ],
        ],
      ),
    );
  }
}
