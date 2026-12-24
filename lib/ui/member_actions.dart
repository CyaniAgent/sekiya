import 'dart:async';

import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../l10n/strings.dart';
import '../data/accounts.dart';
import '../data/follows.dart';
import '../data/preferences.dart';
import '../data/mapping.dart';
import '../domain/content.dart';
import 'conversation.dart';
import 'core.dart';
import 'login.dart';
import 'motion.dart';
import 'video_rules.dart';

class HonourBadges extends StatelessWidget {
  const HonourBadges(this.titles, {super.key});
  final List<String> titles;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final c = theme.colorScheme;
    return Wrap(
      spacing: 6,
      runSpacing: 6,
      children: [
        for (final title in titles)
          DecoratedBox(
            decoration: BoxDecoration(
              color: c.secondaryContainer,
              borderRadius: BorderRadius.circular(9),
            ),
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: 4, horizontal: 8),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(Icons.workspace_premium_outlined, size: 15, color: c.onSecondaryContainer),
                  const SizedBox(width: 4),
                  Flexible(
                    child: Text(
                      title,
                      style: theme.textTheme.labelMedium?.copyWith(color: c.onSecondaryContainer),
                    ),
                  ),
                ],
              ),
            ),
          ),
      ],
    );
  }
}

class FollowButton extends StatelessWidget {
  const FollowButton(this.uid, this.name, {this.compact = true, super.key});
  final String uid, name;
  final bool compact;

  @override
  Widget build(BuildContext context) {
    final owner = context.select<Accounts, String>((a) => a.owner);
    if (owner == uid || (int.tryParse(uid) ?? 0) <= 0) return const SizedBox.shrink();
    return _Follow(uid, name, owner, compact, key: ValueKey((owner, uid)));
  }
}

class _Follow extends StatefulWidget {
  const _Follow(this.uid, this.name, this.owner, this.compact, {super.key});
  final String uid, name, owner;
  final bool compact;

  @override
  State<_Follow> createState() => _FollowState();
}

class _FollowState extends State<_Follow> {
  bool get _guest => widget.owner == 'guest';

  @override
  void initState() {
    super.initState();
    if (!_guest) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) unawaited(context.read<Follows>().load(widget.uid));
      });
    }
  }

  Future<void> _press(int? status, bool following) async {
    if (_guest) {
      await signIn(context);
      return;
    }
    final follows = context.read<Follows>();
    if (status == null) return follows.load(widget.uid);
    if (following) {
      final name = widget.name.isEmpty ? context.l10n.accountNumber(widget.uid) : widget.name;
      final confirmed = await confirm(
        context,
        context.l10n.unfollowQuestion(name),
        context.l10n.unfollow,
      );
      if (!mounted || !confirmed) return;
    }
    if (context.read<Accounts>().owner != widget.owner) return;
    // A successful write still affects the timeline after leaving this route.
    final shelf = context.read<Shelf>();
    try {
      if (await follows.toggle(widget.uid, status)) shelf.invalidateFollowing();
    } catch (e) {
      if (mounted) toast(context, context.l10n.issue(errorText(e)));
    }
  }

  @override
  Widget build(BuildContext context) {
    final (:status, :busy) = context.select<Follows, FollowState>((s) => s.state(widget.uid));
    if (status == 0) return const SizedBox.shrink();
    final following = status == 2 || status == 4;
    final retry = status == null && !_guest && !busy;
    final label = switch (status) {
      2 => context.l10n.followed,
      3 => context.l10n.followBack,
      4 => context.l10n.mutual,
      _ when retry => widget.compact ? context.l10n.retry : context.l10n.retryFollow,
      _ => context.l10n.follow,
    };
    final colors = Theme.of(context).colorScheme;
    return FilledButton.icon(
      style: FilledButton.styleFrom(
        padding: EdgeInsets.symmetric(horizontal: widget.compact ? 12 : 8, vertical: 8),
        minimumSize: Size(0, widget.compact ? 32 : 40),
        backgroundColor: following ? colors.secondaryContainer : null,
        foregroundColor: following ? colors.onSecondaryContainer : null,
        textStyle: widget.compact ? Theme.of(context).textTheme.labelMedium : null,
      ),
      onPressed: context.touchAction(busy ? null : () => _press(status, following)),
      icon: busy
          ? const SizedBox.square(dimension: 15, child: CircularProgressIndicator(strokeWidth: 2))
          : Icon(
              retry
                  ? Icons.refresh_rounded
                  : following
                  ? Icons.check_rounded
                  : Icons.add_rounded,
              size: widget.compact ? 16 : 20,
            ),
      label: Text(label, maxLines: 1, overflow: TextOverflow.ellipsis),
    );
  }
}

class MemberActions extends StatelessWidget {
  const MemberActions(this.member, {super.key});
  final Member member;

  Future<void> _chat(BuildContext context) async {
    final accounts = context.read<Accounts>();
    final page = ModalRoute.of(context);
    if (!await signIn(context) ||
        page?.isCurrent != true ||
        !accounts.signedIn ||
        accounts.owner == member.uid) {
      return;
    }
    final current = page?.subtreeContext;
    if (current != null && current.mounted) {
      await openConversation(current, member.uid, member.name, member.avatar);
    }
  }

  @override
  Widget build(BuildContext context) {
    final owner = context.select<Accounts, String>((a) => a.owner);
    if (owner == member.uid || (int.tryParse(member.uid) ?? 0) <= 0) return const SizedBox.shrink();
    final blocked = context.select<Shelf, bool>(
      (s) => s.rules.entries(BlockType.author).containsKey(member.uid),
    );
    return Padding(
      padding: const EdgeInsets.only(top: 14, bottom: 2),
      child: Row(
        children: [
          Expanded(child: FollowButton(member.uid, member.name, compact: false)),
          const SizedBox(width: 10),
          OutlinedButton.icon(
            style: OutlinedButton.styleFrom(
              padding: const EdgeInsets.symmetric(horizontal: 15, vertical: 10),
            ),
            onPressed: context.touchAction(() => _chat(context)),
            icon: const Icon(Icons.mail_outline_rounded, size: 19),
            label: Text(context.l10n.inbox),
          ),
          IconButton(
            tooltip: blocked ? context.l10n.unblockVideos : context.l10n.blockCreator,
            icon: Icon(
              blocked ? Icons.visibility_off_rounded : Icons.person_off_outlined,
              size: 20,
            ),
            onPressed: context.touchAction(
              () => blockVideo(
                context,
                BlockType.author,
                value: member.uid,
                label: member.name,
                remove: blocked,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
