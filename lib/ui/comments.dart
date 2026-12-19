import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import 'level_badge.dart';
import '../l10n/strings.dart';
import '../data/accounts.dart';
import '../data/library.dart';
import '../data/preferences.dart';
import '../domain/content.dart';
import '../domain/inline_images.dart';
import 'browse.dart';
import 'core.dart';
import 'community.dart';
import 'composer.dart';
import 'motion.dart';
import 'feed_model.dart';
import 'feeds.dart';
import 'member.dart';

class CommentPanel extends StatelessWidget {
  const CommentPanel(
    this.subject, {
    this.showComposer = true,
    this.revision = 0,
    this.split = false,
    this.onThread,
    super.key,
  });
  final Entry subject;
  final bool showComposer, split;
  final int revision;
  final ValueChanged<Entry?>? onThread;

  @override
  Widget build(BuildContext context) {
    final session = context.select<Accounts, int>((a) => a.sessionVersion);
    return _Threads(this, key: ValueKey((session, subject.key)));
  }
}

class _Threads extends StatefulWidget {
  const _Threads(this.panel, {super.key});
  final CommentPanel panel;

  @override
  State<_Threads> createState() => _ThreadsState();
}

class _ThreadsState extends State<_Threads> with AutomaticKeepAliveClientMixin {
  Entry? _parent;
  int _rootRevision = 0;

  @override
  bool get wantKeepAlive => true;

  void _show(Entry? entry) {
    if (entry != null) _rootRevision = widget.panel.revision;
    setState(() => _parent = entry);
    widget.panel.onThread?.call(entry);
  }

  @override
  Widget build(BuildContext context) {
    super.build(context);
    final panel = widget.panel;
    final tabs = panel.split ? null : DefaultTabController.maybeOf(context);
    final visible = TickerMode.valuesOf(context).enabled;
    final parent = _parent;
    final stack = Stack(
      fit: StackFit.expand,
      children: [
        Visibility(
          visible: parent == null,
          maintainState: true,
          child: _Comments(
            panel.subject,
            showComposer: panel.showComposer,
            revision: parent == null ? panel.revision : _rootRevision,
            onExpand: _show,
          ),
        ),
        if (parent != null)
          _Comments(
            panel.subject,
            key: ValueKey(parent.id),
            parent: parent,
            showComposer: panel.showComposer,
            revision: panel.revision,
            onClose: () => _show(null),
          ),
      ],
    );
    // Only intercept Back when this pane is visible, never in fullscreen
    // or while reading the post / video description in another tab.
    return AnimatedBuilder(
      animation: tabs ?? kAlwaysCompleteAnimation,
      child: stack,
      builder: (context, child) {
        final active = parent != null && visible && (tabs == null || tabs.index == 1);
        return PopScope(
          canPop: !active,
          onPopInvokedWithResult: (popped, _) {
            if (!popped && active) _show(null);
          },
          child: child!,
        );
      },
    );
  }
}

class _Comments extends StatefulWidget {
  const _Comments(
    this.subject, {
    required this.revision,
    required this.showComposer,
    this.parent,
    this.onExpand,
    this.onClose,
    super.key,
  });
  final Entry subject;
  final bool showComposer;
  final int revision;
  final Entry? parent;
  final ValueChanged<Entry>? onExpand;
  final VoidCallback? onClose;
  @override
  State<_Comments> createState() => _CommentsState();
}

class _CommentsState extends State<_Comments> {
  late bool _ascending = context.read<Preferences>().on(Option.oldestComments);
  @override
  Widget build(BuildContext context) {
    final item = widget.subject;
    final parent = widget.parent;
    final owner = context.select<Accounts, String>((auth) => auth.owner);
    final feed = item.kind == Kind.video ? Feed.comments : Feed.postComments;
    final colors = Theme.of(context).colorScheme;
    return ChangeNotifierProvider(
      key: ValueKey((owner, item.key, parent?.id, _ascending, widget.revision)),
      create: (ctx) => FeedModel(
        ctx.read<Library>(),
        (feed: feed, argument: item.id),
        parent: int.tryParse(parent?.id ?? '') ?? 0,
        ascending: _ascending,
      )..refresh(),
      builder: (context, _) {
        final model = context.read<FeedModel>();
        Future<void> send() async {
          if (await writeComment(context, item, reply: parent) && context.mounted) {
            await model.refresh();
          }
        }

        final order = _ascending ? context.l10n.oldestFirst : context.l10n.newestFirst;
        void changeOrder() => setState(() => _ascending = !_ascending);
        return Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 0, 6, 0),
              child: Row(
                children: [
                  if (parent != null)
                    IconButton(
                      tooltip: context.l10n.allComments,
                      autofocus: context.read<Preferences>().tv,
                      onPressed: widget.onClose,
                      icon: const Icon(Icons.arrow_back_rounded),
                    ),
                  Expanded(
                    child: Text(
                      parent == null ? context.l10n.allComments : context.l10n.allReplies,
                      style: Theme.of(context).textTheme.titleSmall,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                  if (MediaQuery.textScalerOf(context).scale(14) > 19)
                    IconButton(
                      tooltip: order,
                      onPressed: changeOrder,
                      icon: Icon(_ascending ? Icons.arrow_upward : Icons.arrow_downward),
                    )
                  else
                    Flexible(
                      child: Align(
                        alignment: Alignment.centerRight,
                        child: TextButton.icon(
                          onPressed: changeOrder,
                          icon: const Icon(Icons.sort_rounded, size: 17),
                          label: Text(order, maxLines: 1, overflow: TextOverflow.ellipsis),
                        ),
                      ),
                    ),
                ],
              ),
            ),
            Expanded(
              child: FeedList(
                subject: item,
                thread: parent != null,
                onExpand: widget.onExpand,
                header: parent == null
                    ? null
                    : Column(
                        children: [
                          CommentTile(parent, subject: item, thread: true, root: true),
                          const Divider(height: 1),
                        ],
                      ),
              ),
            ),
            if (widget.showComposer)
              Material(
                color: colors.surface,
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(12, 6, 12, 10),
                  child: SizedBox(
                    width: double.infinity,
                    child: TextButton.icon(
                      style: TextButton.styleFrom(
                        minimumSize: const Size(0, 46),
                        backgroundColor: colors.surfaceContainerHigh,
                        foregroundColor: colors.onSurfaceVariant,
                        alignment: Alignment.centerLeft,
                        padding: const EdgeInsets.symmetric(horizontal: 16),
                      ),
                      onPressed: send,
                      icon: const Icon(Icons.edit_outlined, size: 18),
                      label: Text(
                        parent == null
                            ? context.l10n.writeComment
                            : context.l10n.replyTo(parent.author),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                  ),
                ),
              ),
          ],
        );
      },
    );
  }
}

class CommentTile extends StatelessWidget {
  const CommentTile(
    this.item, {
    required this.subject,
    this.thread = false,
    this.root = false,
    this.onExpand,
    super.key,
  });
  final Entry item, subject;
  final bool thread, root;
  final ValueChanged<Entry>? onExpand;

  @override
  Widget build(BuildContext context) {
    final c = Theme.of(context).colorScheme;
    final tt = Theme.of(context).textTheme;
    final model = context.read<FeedModel>();
    final blockSensitive = context.watch<Preferences>().on(Option.blockSensitive);
    final hidden = item.sensitive && blockSensitive;
    final canReply = (int.tryParse(item.id) ?? 0) > 0;
    final name = item.author.isNotEmpty ? item.author : context.l10n.accountNumber(item.uid);
    final caption = tt.bodySmall?.copyWith(color: c.onSurfaceVariant);
    Future<void> reply() async {
      if (await writeComment(context, subject, reply: item) && context.mounted) {
        await model.refresh();
      }
    }

    void user() =>
        openMember(context, item.uid, item.author, item.avatar, tag: origin(context, item.uid));
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 14, 14, 8),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          InkWell(
            customBorder: const CircleBorder(),
            onTap: item.uid.isEmpty ? null : user,
            child: Avatar(
              item.avatar,
              tag: origin(context, item.uid),
              size: thread && !root ? 30 : 38,
            ),
          ),
          const SizedBox(width: 11),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Wrap(
                  crossAxisAlignment: WrapCrossAlignment.center,
                  runSpacing: 4,
                  children: [
                    InkWell(
                      onTap: item.uid.isEmpty ? null : user,
                      child: Text(
                        name,
                        style: tt.titleSmall?.copyWith(color: c.primary),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                    if (item.experience case final points?)
                      Padding(padding: const EdgeInsets.only(left: 6), child: LevelBadge(points)),
                    for (final tag in [
                      ...item.honours,
                      if (item.pinned) context.l10n.pinned,
                      if (item.uid.isNotEmpty && item.uid == subject.uid)
                        context.l10n.author
                      else if (item.owned)
                        context.l10n.me,
                    ])
                      Padding(
                        padding: const EdgeInsets.only(left: 6),
                        child: Material(
                          color: c.secondaryContainer,
                          borderRadius: BorderRadius.circular(5),
                          child: Padding(
                            padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 1),
                            child: Text(
                              tag,
                              style: tt.labelSmall?.copyWith(color: c.onSecondaryContainer),
                            ),
                          ),
                        ),
                      ),
                  ],
                ),
                const SizedBox(height: 5),
                if (hidden)
                  Text(context.l10n.sensitiveHidden)
                else if (item.description.isNotEmpty)
                  BodyText(item.description),
                if (!thread &&
                    !hidden &&
                    canReply &&
                    (item.comments > 0 || item.replies.isNotEmpty))
                  Padding(
                    padding: const EdgeInsets.only(top: 9),
                    child: Material(
                      color: c.surfaceContainerLow,
                      borderRadius: BorderRadius.circular(12),
                      clipBehavior: Clip.antiAlias,
                      child: InkWell(
                        onTap: () => onExpand?.call(item),
                        child: Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              for (final r in item.replies)
                                Padding(
                                  padding: const EdgeInsets.only(bottom: 4),
                                  child: Text.rich(
                                    TextSpan(
                                      children: [
                                        TextSpan(
                                          text: '${r.author}：',
                                          style: TextStyle(color: c.primary),
                                        ),
                                        TextSpan(
                                          text: r.sensitive && blockSensitive
                                              ? context.l10n.sensitiveHidden
                                              : InlineImages(r.description).preview(),
                                        ),
                                      ],
                                    ),
                                    maxLines: 2,
                                    overflow: TextOverflow.ellipsis,
                                    style: tt.bodyMedium,
                                  ),
                                ),
                              Text(
                                item.comments > 0
                                    ? context.l10n.showReplies(item.comments)
                                    : context.l10n.expandReplies,
                                style: tt.labelLarge?.copyWith(color: c.primary),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ),
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        context.l10n.dateText(item.when),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: caption,
                      ),
                    ),
                    if (canReply && !item.owned)
                      ReportButton(
                        subject.kind == Kind.video
                            ? ReportKind.videoComment
                            : ReportKind.postComment,
                        item.id,
                      ),
                    if (canReply) TextButton(onPressed: reply, child: Text(context.l10n.reply)),
                    if (!hidden && item.description.isNotEmpty)
                      IconButton(
                        tooltip: context.l10n.copyComment,
                        onPressed: () async {
                          await Clipboard.setData(ClipboardData(text: item.description));
                          if (context.mounted) toast(context, context.l10n.commentCopied);
                        },
                        icon: Icon(Icons.copy_rounded, size: 16, color: c.onSurfaceVariant),
                      ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
