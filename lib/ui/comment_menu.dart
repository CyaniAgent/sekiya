part of 'comments.dart';

enum _CommentAction { copy, report }

class _CommentMenu extends StatelessWidget {
  const _CommentMenu(
    this.item, {
    required this.video,
    required this.canReport,
    required this.canCopy,
  });

  final Entry item;
  final bool video, canReport, canCopy;

  @override
  Widget build(BuildContext context) {
    if (!canCopy && !canReport) return const SizedBox.shrink();
    final l = context.l10n;
    return PopupMenuButton<_CommentAction>(
      tooltip: l.moreActions,
      icon: const Icon(Icons.more_horiz_rounded, size: 20),
      onOpened: () => context.touch(TouchStrength.light),
      onSelected: (action) async {
        context.touch();
        switch (action) {
          case _CommentAction.copy:
            await Clipboard.setData(ClipboardData(text: item.description));
            if (context.mounted) toast(context, l.commentCopied);
          case _CommentAction.report:
            await reportContent(
              context,
              video ? ReportKind.videoComment : ReportKind.postComment,
              item.id,
            );
        }
      },
      itemBuilder: (ctx) => [
        if (canCopy)
          PopupMenuItem(
            value: _CommentAction.copy,
            child: ListTile(
              contentPadding: EdgeInsets.zero,
              leading: const Icon(Icons.copy_rounded),
              title: Text(l.copyComment),
            ),
          ),
        if (canReport)
          PopupMenuItem(
            value: _CommentAction.report,
            child: ListTile(
              contentPadding: EdgeInsets.zero,
              leading: const Icon(Icons.flag_outlined),
              title: Text(l.reportContent),
            ),
          ),
      ],
    );
  }
}
