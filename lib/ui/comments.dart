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
import '../player/watch_column.dart';
import '../player/playback.dart';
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
    this.onReplySent,
    super.key,
  });
  final Entry subject;
  final bool showComposer;
  final int revision;
  final VoidCallback? onReplySent;

  @override
  Widget build(BuildContext context) {
    final session = context.select<Accounts, int>((a) => a.sessionVersion);
    return _Comments(
      subject,
      key: ValueKey((session, subject.key)),
      showComposer: showComposer,
      revision: revision,
      onReplySent: onReplySent,
    );
  }
}

class _Comments extends StatefulWidget {
  const _Comments(
    this.subject, {
    required this.revision,
    required this.showComposer,
    this.parent,
    this.onReplySent,
    super.key,
  });
  final Entry subject;
  final bool showComposer;
  final int revision;
  final Entry? parent;
  final VoidCallback? onReplySent;
  @override
  State<_Comments> createState() => _CommentsState();
}

class _CommentsState extends State<_Comments> with AutomaticKeepAliveClientMixin {
  late bool _ascending = context.read<Preferences>().on(Option.oldestComments);
  bool _showing = false;
  bool _leavingGuestThread = false;
  late final bool _openedSignedIn = context.read<Accounts>().signedIn;

  @override
  bool get wantKeepAlive => true;

  Future<void> _showReplies(BuildContext list, Entry parent) async {
    if (_showing) return;
    final subject = widget.subject;
    final model = list.read<FeedModel>();
    final player = list.read<Playback?>();
    final duration = list.read<Preferences>().timing(list, 230);
    _showing = true;
    try {
      await showModalBottomSheet<void>(
        context: list,
        backgroundColor: subject.kind == Kind.video
            ? Theme.of(list).colorScheme.surfaceContainer
            : null,
        shape: subject.kind == Kind.video
            ? const RoundedRectangleBorder(
                borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
              )
            : null,
        isScrollControlled: true,
        useSafeArea: true,
        showDragHandle: true,
        constraints: const BoxConstraints(maxWidth: 720),
        sheetAnimationStyle: AnimationStyle(duration: duration, reverseDuration: duration),
        builder: (sheet) {
          final size = MediaQuery.sizeOf(sheet);
          var height = size.height * .84;
          if (subject.kind == Kind.video) {
            // The modal's SafeArea consumes the top inset. Use the original
            // insets when matching the player's layout after rotation.
            final padding = MediaQueryData.fromView(View.of(sheet)).padding;
            final playerHeight = WatchColumn.stackedHeight(padding.deflateSize(size));
            if (playerHeight > 0) {
              final remaining = size.height - padding.top - playerHeight - kTextTabBarHeight;
              if (remaining < height) height = remaining;
            }
          }
          final thread = SizedBox(
            height: height.clamp(140.0, double.infinity),
            child: SafeArea(
              top: false,
              child: _Comments(
                subject,
                parent: parent,
                showComposer: true,
                revision: 0,
                onReplySent: () {
                  if (!list.mounted) return;
                  model.recordReply(parent);
                  widget.onReplySent?.call();
                },
              ),
            ),
          );
          return player == null
              ? thread
              : ChangeNotifierProvider.value(value: player, child: thread);
        },
      );
    } finally {
      _showing = false;
    }
  }

  @override
  Widget build(BuildContext context) {
    super.build(context);
    final item = widget.subject;
    final parent = widget.parent;
    final owner = context.select<Accounts, String>((auth) => auth.owner);
    // A switch between saved accounts can happen from the composer above this
    // sheet. Logout, on the other hand, closes a thread opened while signed in.
    if (parent != null && _openedSignedIn && owner == 'guest' && !_leavingGuestThread) {
      _leavingGuestThread = true;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted && ModalRoute.isCurrentOf(context) == true) {
          Navigator.of(context).pop();
        }
        _leavingGuestThread = false;
      });
    }
    final feed = item.kind == Kind.video ? Feed.comments : Feed.postComments;
    final colors = Theme.of(context).colorScheme;
    return ChangeNotifierProvider(
      key: ValueKey((owner, item.key, parent?.id, _ascending, widget.revision)),
      create: (ctx) => FeedModel(
        ctx.read<Library>(),
        (feed: feed, argument: item.id),
        parent: int.tryParse(parent?.id ?? '') ?? 0,
        ascending: _ascending,
        onReplySent: widget.onReplySent,
      )..refresh(),
      builder: (context, _) {
        final model = context.read<FeedModel>();
        Future<void> send() async {
          if (await writeComment(context, item, reply: parent) && context.mounted) {
            if (parent != null) widget.onReplySent?.call();
            await model.refresh();
          }
        }

        final order = _ascending ? context.l10n.oldestFirst : context.l10n.newestFirst;
        void changeOrder() => setState(() => _ascending = !_ascending);
        final videoThread = parent != null && item.kind == Kind.video;
        final root = parent == null
            ? null
            : _ThreadEntrance(
                offset: 22,
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    CommentTile(parent, subject: item, thread: true, root: true),
                    const Divider(height: 1),
                  ],
                ),
              );
        final list = FeedList(
          subject: item,
          thread: parent != null,
          onExpand: parent == null ? (entry) => _showReplies(context, entry) : null,
          header: videoThread ? null : root,
        );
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
                      onPressed: () => Navigator.of(context).pop(),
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
                      onPressed: context.touchAction(changeOrder, TouchStrength.selection),
                      icon: Icon(_ascending ? Icons.arrow_upward : Icons.arrow_downward),
                    )
                  else
                    Flexible(
                      child: Align(
                        alignment: Alignment.centerRight,
                        child: TextButton.icon(
                          onPressed: context.touchAction(changeOrder, TouchStrength.selection),
                          icon: const Icon(Icons.sort_rounded, size: 17),
                          label: Text(order, maxLines: 1, overflow: TextOverflow.ellipsis),
                        ),
                      ),
                    ),
                ],
              ),
            ),
            if (videoThread)
              Flexible(
                flex: 2,
                child: Material(
                  color: colors.surfaceContainerHigh,
                  borderRadius: BorderRadius.circular(20),
                  clipBehavior: Clip.antiAlias,
                  child: SingleChildScrollView(primary: false, child: root),
                ),
              ),
            Expanded(
              flex: 5,
              child: parent == null ? list : _ThreadEntrance(offset: 38, child: list),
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
                      onPressed: context.touchAction(send),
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

class _ThreadEntrance extends StatelessWidget {
  const _ThreadEntrance({required this.offset, required this.child});
  final double offset;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final duration = context.watch<Preferences>().timing(context, 260);
    if (duration == Duration.zero) return child;
    return TweenAnimationBuilder<double>(
      tween: Tween(begin: 0, end: 1),
      duration: duration,
      curve: Curves.easeOutCubic,
      child: child,
      builder: (_, value, child) => Transform.translate(
        offset: Offset(0, offset * (1 - value)),
        child: Opacity(opacity: value, child: child),
      ),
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
    final comments = context.select<FeedModel, int>((m) => m.replyCount(item));
    final blockSensitive = context.watch<Preferences>().on(Option.blockSensitive);
    final hidden = item.sensitive && blockSensitive;
    final canReply = (int.tryParse(item.id) ?? 0) > 0;
    final name = item.author.isNotEmpty ? item.author : context.l10n.accountNumber(item.uid);
    final caption = tt.bodySmall?.copyWith(color: c.onSurfaceVariant);
    Future<void> reply() async {
      if (await writeComment(context, subject, reply: item) && context.mounted) {
        if (thread) {
          model.onReplySent?.call();
          await model.refresh();
        } else {
          model.recordReply(item);
          model.onReplySent?.call();
        }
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
                if (!thread && !hidden && canReply && (comments > 0 || item.replies.isNotEmpty))
                  Padding(
                    padding: const EdgeInsets.only(top: 9),
                    child: Material(
                      color: c.surfaceContainerLow,
                      borderRadius: BorderRadius.circular(12),
                      clipBehavior: Clip.antiAlias,
                      child: InkWell(
                        onTap: context.touchAction(() => onExpand?.call(item)),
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
                                comments > 0
                                    ? context.l10n.showReplies(comments)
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
                    if (canReply)
                      TextButton(
                        onPressed: context.touchAction(reply),
                        child: Text(context.l10n.reply),
                      ),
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
