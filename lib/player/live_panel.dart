import 'package:material_ui/material_ui.dart';

import '../ui/motion.dart';

import 'package:provider/provider.dart';

import '../l10n/strings.dart';
import '../data/accounts.dart';
import '../data/preferences.dart';
import '../domain/content.dart';
import '../ui/browse.dart';
import '../ui/core.dart';
import '../ui/share.dart';
import '../ui/feeds.dart';
import '../ui/member.dart';
import 'playback.dart';
import 'live_chat_panel.dart';

class LivePanel extends StatelessWidget {
  const LivePanel(this.room, {super.key});
  final Entry room;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final c = theme.colorScheme;
    final saved = context.select<Shelf, bool>((s) => s.contains(room));
    final owner = context.select<Accounts?, String?>((a) => a?.profile(Site.live)?.uid);
    final (line, details, busy) = context.select<Playback, (String, Playable?, bool)>(
      (p) => (p.line, p.details, p.loading),
    );
    final player = context.read<Playback>();
    final lines = details?.sources.keys ?? const <String>[];
    return DefaultTabController(
      length: 3,
      child: LayoutBuilder(
        builder: (context, box) => Column(
          children: [
            if (box.maxHeight >= 285)
              Padding(
                padding: const EdgeInsets.fromLTRB(14, 10, 10, 6),
                child: Row(
                  children: [
                    DecoratedBox(
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        border: Border.all(
                          color: room.online ? c.primary : c.outlineVariant,
                          width: 2,
                        ),
                      ),
                      child: Padding(
                        padding: const EdgeInsets.all(2),
                        child: InkWell(
                          customBorder: const CircleBorder(),
                          onTap: (int.tryParse(room.uid) ?? 0) <= 0
                              ? null
                              : () => openMember(context, room.uid, room.author, room.avatar),
                          child: Avatar(room.avatar, size: 40),
                        ),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            room.author.isEmpty ? context.l10n.liveLink(room.id) : room.author,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: theme.textTheme.titleSmall,
                          ),
                          const SizedBox(height: 2),
                          Text(
                            room.online
                                ? context.l10n.liveViewers(context.l10n.countText(room.views))
                                : context.l10n.notLive,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: theme.textTheme.bodySmall?.copyWith(
                              color: room.online ? c.primary : c.onSurfaceVariant,
                            ),
                          ),
                        ],
                      ),
                    ),
                    IconButton(
                      tooltip: context.l10n.refresh,
                      onPressed: busy ? null : () => player.start(room, refresh: true),
                      icon: const Icon(Icons.refresh_rounded),
                    ),
                    ShareButton(room),
                    IconButton.filledTonal(
                      tooltip: saved ? context.l10n.removeSaved : context.l10n.saveForLater,
                      onPressed: () => context.read<Shelf>().toggle(room),
                      icon: Icon(saved ? Icons.bookmark_rounded : Icons.bookmark_border_rounded),
                    ),
                  ],
                ),
              ),
            TabBar(
              onTap: (_) => context.touch(),
              tabAlignment: TabAlignment.start,
              isScrollable: true,
              tabs: [
                Tab(text: context.l10n.liveRoom),
                Tab(text: context.l10n.liveChat),
                Tab(text: context.l10n.otherStreams),
              ],
            ),
            Expanded(
              child: TouchTabPages(
                children: [
                  ListView(
                    padding: const EdgeInsets.fromLTRB(16, 14, 16, 24),
                    children: [
                      SelectionArea(
                        child: Text(
                          room.title,
                          style: theme.textTheme.titleMedium?.copyWith(height: 1.4),
                        ),
                      ),
                      const SizedBox(height: 6),
                      Text(
                        [
                          'otoo.live',
                          if (room.when.isNotEmpty)
                            '${room.online ? context.l10n.started : context.l10n.lastStream} ${context.l10n.dateText(room.when)}',
                        ].join('  ·  '),
                        style: theme.textTheme.bodySmall?.copyWith(color: c.onSurfaceVariant),
                      ),
                      if (details != null && details.tags.isNotEmpty)
                        Padding(
                          padding: const EdgeInsets.only(top: 8),
                          child: Wrap(
                            spacing: 8,
                            runSpacing: 4,
                            children: [
                              for (final tag in details.tags)
                                Chip(
                                  label: Text(tag, maxLines: 1, overflow: TextOverflow.ellipsis),
                                ),
                            ],
                          ),
                        ),
                      if (lines.isNotEmpty) ...[
                        const SizedBox(height: 18),
                        Text(context.l10n.playbackSource, style: theme.textTheme.labelLarge),
                        const SizedBox(height: 6),
                        Wrap(
                          spacing: 8,
                          runSpacing: 4,
                          children: [
                            for (final name in lines)
                              ChoiceChip(
                                label: Text(
                                  context.l10n.source(name),
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                ),
                                selected: name == line,
                                onSelected: busy
                                    ? null
                                    : (on) {
                                        if (on || player.error != null) player.changeLine(name);
                                      },
                              ),
                          ],
                        ),
                      ],
                      if (room.description.isNotEmpty) ...[
                        const Divider(height: 32),
                        BodyText(room.description),
                      ],
                    ],
                  ),
                  LiveChatPanel(
                    key: ValueKey((room.id, owner)),
                    room: room.id,
                    owner: owner,
                    tab: 1,
                  ),
                  const FeedView(Feed.live),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
