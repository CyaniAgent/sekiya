import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import 'unread_badge.dart';
import '../l10n/strings.dart';
import '../data/accounts.dart';
import '../data/unread.dart';
import '../data/preferences.dart';
import '../domain/content.dart';
import 'core.dart';
import 'split.dart';
import 'shortcut_editor.dart';
import 'motion.dart';
import 'feeds.dart';
import 'member.dart';
import 'conversation.dart';

class Messages extends StatefulWidget {
  const Messages({super.key});
  @override
  State<Messages> createState() => _MessagesState();
}

class _MessagesState extends State<Messages> with SingleTickerProviderStateMixin {
  late final _feeds = context.read<Preferences>().tabs(TabArea.messages);
  late final _tabs = TabController(length: _feeds.length, vsync: this);
  ({Entry entry, int session})? _selection;

  @override
  void initState() {
    super.initState();
    _tabs.addListener(_tabChange);
    context.read<Unread?>()?.refresh(ifStale: true);
  }

  int _current = 0;
  void _tabChange() {
    if (_current == _tabs.index) return;
    setState(() => _current = _tabs.index);
  }

  @override
  void dispose() {
    _tabs.removeListener(_tabChange);
    _tabs.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final tv = context.read<Preferences>().tv;
    final c = Theme.of(context).colorScheme;
    final (signedIn, owner, session) = context.select<Accounts, (bool, String, int)>(
      (a) => (a.signedIn, a.owner, a.sessionVersion),
    );
    final peer = _selection?.session == session ? _selection?.entry : null;
    return LayoutBuilder(
      builder: (context, box) {
        final split =
            signedIn &&
            box.maxWidth >= 880 &&
            box.maxWidth >= MediaQuery.textScalerOf(context).scale(720);
        if (!split) {
          return FeedTabs(_feeds, tv: tv, controller: _tabs);
        }
        final inbox = _feeds[_current] == Feed.inbox;
        final panel = inbox
            ? FeedView(
                Feed.inbox,
                onOpen: (e) => setState(() => _selection = (entry: e, session: session)),
                selectedId: peer?.id,
              )
            : FeedView(_feeds[_current]);
        return Align(
          alignment: Alignment.topCenter,
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 1360),
            child: Padding(
              padding: const EdgeInsets.fromLTRB(16, 6, 16, 18),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  SizedBox(
                    width: 168,
                    child: ListView.separated(
                      primary: false,
                      itemCount: _feeds.length,
                      separatorBuilder: (_, _) => const SizedBox(height: 6),
                      itemBuilder: (ctx, i) => ListTile(
                        shape: const StadiumBorder(),
                        selected: i == _current,
                        selectedTileColor: c.secondaryContainer,
                        selectedColor: c.onSecondaryContainer,
                        leading: UnreadBadge(feed: _feeds[i], child: Icon(tabIcon(_feeds[i]))),
                        title: Text(
                          context.l10n.feed(_feeds[i]),
                          style: Theme.of(ctx).textTheme.titleSmall,
                        ),
                        onTap: context.touchAction(() => _tabs.index = i, TouchStrength.selection),
                      ),
                    ),
                  ),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Material(
                      color: c.surfaceContainerLowest,
                      clipBehavior: Clip.antiAlias,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(22),
                        side: BorderSide(color: c.outlineVariant.withValues(alpha: .5)),
                      ),
                      child: !inbox
                          ? panel
                          : SplitView(
                              ratio: Choice.messagesSplit,
                              minLeft: 244,
                              minRight: 340,
                              left: panel,
                              right: peer == null
                                  ? StatusPanel(
                                      context.l10n.chooseChat,
                                      icon: Icons.chat_bubble_outline_rounded,
                                    )
                                  : Column(
                                      children: [
                                        ListTile(
                                          leading: Avatar(
                                            peer.avatar,
                                            size: 36,
                                            tag: origin(context, peer.id),
                                          ),
                                          title: Text(
                                            peer.title,
                                            maxLines: 1,
                                            overflow: TextOverflow.ellipsis,
                                          ),
                                          trailing: const Icon(Icons.chevron_right_rounded),
                                          onTap: context.touchAction(
                                            () => openMember(
                                              context,
                                              peer.id,
                                              peer.title,
                                              peer.avatar,
                                              tag: origin(context, peer.id),
                                            ),
                                          ),
                                        ),
                                        const Divider(height: 1),
                                        Expanded(
                                          child: Conversation(uid: peer.id, owner: owner),
                                        ),
                                      ],
                                    ),
                            ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }
}
