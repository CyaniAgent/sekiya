import 'dart:async';

import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:ottohub_sdk_dart/ottohub_sdk_dart.dart';
import 'package:provider/provider.dart';

import 'level_badge.dart';
import '../l10n/strings.dart';
import '../data/library.dart';
import '../data/mapping.dart';
import '../data/preferences.dart';
import '../domain/content.dart';
import 'browse.dart';
import 'core.dart';
import 'community.dart';
import 'profile_editor.dart';
import '../data/accounts.dart';
import 'gallery.dart';
import 'split.dart';
import 'feed_model.dart';
import 'member_actions.dart';
import 'share.dart';
import 'motion.dart';
import 'feeds.dart';
import 'shortcut_editor.dart';
import 'skeleton.dart';

Future<void> openMember(
  BuildContext context,
  String uid,
  String name,
  String avatar, {
  Object? tag,
}) => openPage<void>(
  context,
  MemberPage(
    Member(uid: uid, name: name, avatar: avatar),
    tag: tag,
  ),
);

class MemberPage extends StatefulWidget {
  const MemberPage(this.seed, {this.tag, super.key});
  final Object? tag;
  final Member seed;
  @override
  State<MemberPage> createState() => _MemberPageState();
}

class _MemberPageState extends State<MemberPage> {
  late Member _member = widget.seed;
  final _models = <Feed, FeedModel>{};
  OttohubCancellationToken? _request;
  String? _error;
  bool _loading = true;
  bool _hasProfile = false;
  bool _expanded = false;
  Feed? _selected;

  @override
  void initState() {
    super.initState();
    unawaited(_refresh());
  }

  @override
  void dispose() {
    _request?.cancel();
    for (final model in _models.values) {
      model.dispose();
    }
    super.dispose();
  }

  Future<void> _refresh() async {
    final library = context.read<Library>();
    _request?.cancel();
    final request = _request = OttohubCancellationToken();
    if (!_loading) setState(() => _loading = true);
    try {
      final member = await library.member(widget.seed, request);
      if (!mounted || request != _request) return;
      setState(() {
        _member = member;
        _hasProfile = true;
        _error = null;
      });
    } catch (error) {
      if (!mounted || request != _request) return;
      setState(() => _error = errorText(error));
    }
    // Reuse first pages so checking an unknown count doesn't trigger a second fetch.
    final available = context
        .read<Preferences>()
        .tabs(TabArea.author)
        .where((feed) => _member.counts[feed] != 0);
    await Future.wait(
      available.map((feed) async {
        final model = _models.putIfAbsent(
          feed,
          () => FeedModel(library, (feed: feed, argument: _member.uid)),
        );
        await model.refresh();
        if (mounted && request == _request) setState(() {});
      }),
    );
    if (mounted && request == _request) setState(() => _loading = false);
  }

  Widget _works(bool wide) {
    final visible = context.read<Preferences>().tabs(TabArea.author);
    final tabs = [
      for (final feed in visible)
        if (_models[feed] case final FeedModel model
            when _member.counts[feed] != 0 &&
                (model.items.isNotEmpty ||
                    model.error != null ||
                    model.busy && _member.counts.containsKey(feed)))
          feed,
    ];
    if (tabs.isEmpty) {
      return _loading
          ? const FeedSkeleton(Feed.authorPosts)
          : visible.length < Feed.author.length
          ? StatusPanel(
              context.l10n.hiddenWorks,
              icon: Icons.video_library_outlined,
              action: context.l10n.editTabs,
              onTap: () async {
                await openPage<void>(context, const TabEditor(TabArea.author));
                if (mounted) await _refresh();
              },
            )
          : StatusPanel(context.l10n.noPublicWorks, icon: Icons.video_library_outlined);
    }
    Widget page(Feed feed) => ChangeNotifierProvider.value(
      value: _models[feed]!,
      key: ValueKey(feed),
      child: FeedList(nested: !wide, onRefresh: _refresh),
    );
    if (tabs.length == 1) return page(tabs.single);
    final index = tabs.indexOf(_selected ?? tabs.first);
    return DefaultTabController(
      key: ValueKey(Object.hashAll(tabs)),
      length: tabs.length,
      initialIndex: index < 0 ? 0 : index,
      child: Column(
        children: [
          TabBar(
            isScrollable: true,
            tabAlignment: TabAlignment.start,
            padding: const EdgeInsets.symmetric(horizontal: 4),
            onTap: (i) => _selected = tabs[i],
            tabs: [
              for (final feed in tabs)
                Tab(
                  text: [
                    context.l10n.feed(feed),
                    if (_member.counts[feed] case final n?) context.l10n.countText(n),
                  ].join(' '),
                ),
            ],
          ),
          Expanded(
            child: NotificationListener<ScrollEndNotification>(
              onNotification: (event) {
                if (event.metrics case final PageMetrics metrics when event.depth == 0) {
                  final index = metrics.page?.round();
                  if (index != null && index >= 0 && index < tabs.length) _selected = tabs[index];
                }
                return false;
              },
              child: TabBarView(children: tabs.map(page).toList()),
            ),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final size = MediaQuery.sizeOf(context);
    final scale = MediaQuery.textScalerOf(context);
    final wide = size.width >= 850 && size.width >= scale.scale(630);
    final name = _member.name.isEmpty ? context.l10n.accountNumber(_member.uid) : _member.name;
    final images = _member.spaceImages(wide: wide || size.width > size.height);
    final hasCover = images.isNotEmpty || !_hasProfile && _error == null;
    final cover = images.isEmpty
        ? ColoredBox(color: Theme.of(context).colorScheme.surfaceContainerHigh)
        : _SpaceCover(images);
    final share = ShareButton(Entry(kind: Kind.user, id: _member.uid, title: name));
    final actions = <Widget>[
      share,
      if (context.watch<Accounts>().owner == _member.uid)
        IconButton(
          tooltip: context.l10n.editProfile,
          icon: const Icon(Icons.edit_outlined),
          onPressed: () async {
            final ok = await openPage<bool>(context, const ProfileEditor());
            if (ok == true && mounted) await _refresh();
          },
        )
      else
        MemberSafety(_member),
    ];
    final info = _MemberInfo(
      tag: widget.tag,
      member: _member,
      name: name,
      error: _error,
      expanded: _expanded,
      onToggle: () => setState(() => _expanded = !_expanded),
      onRetry: _refresh,
    );
    if (wide) {
      return Scaffold(
        appBar: AppBar(title: Text(context.l10n.memberProfile), actions: actions),
        body: SafeArea(
          child: SplitView(
            ratio: Choice.memberSplit,
            minLeft: 310,
            minRight: 400,
            left: RefreshIndicator(
              onRefresh: _refresh,
              child: ListView(
                physics: const AlwaysScrollableScrollPhysics(),
                padding: const EdgeInsets.fromLTRB(12, 8, 12, 24),
                children: [
                  if (hasCover)
                    ClipRRect(
                      borderRadius: BorderRadius.circular(22),
                      child: AspectRatio(aspectRatio: 2, child: cover),
                    ),
                  info,
                ],
              ),
            ),
            right: _works(true),
          ),
        ),
      );
    }
    final extent = (size.width * .41).clamp(128.0, 218.0);
    return Scaffold(
      body: SafeArea(
        top: false,
        child: RefreshIndicator(
          onRefresh: _refresh,
          child: NestedScrollView(
            physics: const AlwaysScrollableScrollPhysics(),
            headerSliverBuilder: (context, _) => [
              SliverLayoutBuilder(
                builder: (context, constraints) {
                  final overCover =
                      hasCover && constraints.scrollOffset < extent - kToolbarHeight - 4;
                  return SliverAppBar(
                    pinned: true,
                    actions: actions,
                    expandedHeight: hasCover ? extent : null,
                    foregroundColor: overCover ? Colors.white : null,
                    systemOverlayStyle: overCover ? SystemUiOverlayStyle.light : null,
                    title: overCover
                        ? null
                        : Text(
                            constraints.scrollOffset > 30 ? name : context.l10n.memberProfile,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                    flexibleSpace: !hasCover
                        ? null
                        : FlexibleSpaceBar(
                            background: Stack(
                              fit: StackFit.expand,
                              children: [
                                cover,
                                const IgnorePointer(
                                  child: DecoratedBox(
                                    decoration: BoxDecoration(
                                      gradient: LinearGradient(
                                        begin: Alignment.topCenter,
                                        end: Alignment.bottomCenter,
                                        colors: [Colors.black54, Colors.transparent],
                                      ),
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                  );
                },
              ),
              SliverToBoxAdapter(child: info),
            ],
            body: _works(false),
          ),
        ),
      ),
    );
  }
}

class _SpaceCover extends StatefulWidget {
  const _SpaceCover(this.images);
  final List<String> images;
  @override
  State<_SpaceCover> createState() => _SpaceCoverState();
}

class _SpaceCoverState extends State<_SpaceCover> {
  final _failed = <String>{};
  @override
  void didUpdateWidget(_SpaceCover oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.images.first != oldWidget.images.first) _failed.clear();
  }

  @override
  Widget build(BuildContext context) {
    final images = widget.images.where((url) => !_failed.contains(url)).toList();
    if (images.isEmpty) {
      return ColoredBox(color: Theme.of(context).colorScheme.surfaceContainerHigh);
    }
    final group = origin(context, 'space');
    return Semantics(
      label: context.l10n.profileImage,
      button: true,
      child: InkWell(
        onTap: () => openPhotos(context, images, group: group, visible: 1),
        child: CoverOrigin(
          images.first,
          tag: (group, 0, images.first),
          option: Option.heroGallery,
          radius: 0,
          child: LayoutBuilder(
            builder: (_, box) => Photo(
              images.first,
              width: box.maxWidth,
              onError: images.length < 2
                  ? null
                  : () {
                      WidgetsBinding.instance.addPostFrameCallback((_) {
                        if (mounted &&
                            widget.images.contains(images.first) &&
                            _failed.add(images.first)) {
                          setState(() {});
                        }
                      });
                    },
            ),
          ),
        ),
      ),
    );
  }
}

class _MemberInfo extends StatelessWidget {
  const _MemberInfo({
    required this.tag,
    required this.member,
    required this.name,
    required this.expanded,
    required this.onToggle,
    required this.error,
    required this.onRetry,
  });
  final Object? tag;
  final Member member;
  final String name;
  final bool expanded;
  final VoidCallback onToggle, onRetry;
  final String? error;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final c = theme.colorScheme;
    final tv = context.read<Preferences>().tv;
    final stats = member.stats;
    void showList(bool fans) => openPage<void>(
      context,
      BrowsePage(name, Feed.relations, argument: member.uid, initial: fans ? 1 : 0),
    );
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 14, 16, 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Avatar(member.avatar, size: tv ? 78 : 64, tag: tag, destination: true),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    SelectionArea(
                      child: Text(
                        name,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: theme.textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w700),
                      ),
                    ),
                    if (name != context.l10n.accountNumber(member.uid))
                      Text(
                        context.l10n.accountNumber(member.uid),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: theme.textTheme.bodySmall?.copyWith(color: c.onSurfaceVariant),
                      ),
                  ],
                ),
              ),
              IconButton(
                tooltip: context.l10n.copyUid,
                icon: const Icon(Icons.copy_rounded, size: 18),
                onPressed: () async {
                  await Clipboard.setData(ClipboardData(text: member.uid));
                  if (context.mounted) toast(context, context.l10n.uidCopied);
                },
              ),
            ],
          ),
          if (member.experience case final points?)
            Padding(
              padding: const EdgeInsets.only(top: 8),
              child: LevelBadge(points, expanded: true),
            ),
          if (member.honours.isNotEmpty)
            Padding(padding: const EdgeInsets.only(top: 10), child: HonourBadges(member.honours)),
          MemberActions(member),
          if (!stats.containsKey('关注') && !stats.containsKey('粉丝'))
            TextButton.icon(
              onPressed: () => showList(false),
              icon: const Icon(Icons.people_outline_rounded, size: 18),
              label: Text(context.l10n.relations),
            ),
          if (member.intro.isNotEmpty)
            Padding(
              padding: const EdgeInsets.only(top: 9),
              child: LayoutBuilder(
                builder: (context, box) {
                  final style = theme.textTheme.bodyMedium?.copyWith(
                    height: 1.55,
                    color: c.onSurfaceVariant,
                  );
                  final measure = TextPainter(
                    text: TextSpan(text: member.intro, style: style),
                    textDirection: Directionality.of(context),
                    textScaler: MediaQuery.textScalerOf(context),
                    maxLines: 2,
                  )..layout(maxWidth: box.maxWidth);
                  final clipped = measure.didExceedMaxLines;
                  measure.dispose();
                  return Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      AnimatedSize(
                        alignment: Alignment.topLeft,
                        duration: context.watch<Preferences>().timing(context, 210),
                        curve: Curves.easeOutCubic,
                        child: SelectionArea(
                          child: Text(
                            member.intro,
                            style: style,
                            maxLines: expanded ? null : 2,
                            overflow: expanded ? TextOverflow.visible : TextOverflow.ellipsis,
                          ),
                        ),
                      ),
                      if (clipped) ExpandControl(expanded: expanded, onPressed: onToggle),
                    ],
                  );
                },
              ),
            ),
          if (stats.isNotEmpty)
            Padding(
              padding: const EdgeInsets.only(top: 14, bottom: 4),
              child: LayoutBuilder(
                builder: (context, box) {
                  final width = (box.maxWidth / stats.length);
                  final columns = width >= MediaQuery.textScalerOf(context).scale(57)
                      ? stats.length
                      : 2;
                  return Wrap(
                    runSpacing: 12,
                    children: [
                      for (final stat in stats.entries)
                        SizedBox(
                          width: box.maxWidth / columns,
                          child: InkWell(
                            borderRadius: BorderRadius.circular(16),
                            onTap: switch (stat.key) {
                              '关注' => () => showList(false),
                              '粉丝' => () => showList(true),
                              _ => null,
                            },
                            child: ConstrainedBox(
                              constraints: const BoxConstraints(minHeight: 48),
                              child: Column(
                                mainAxisAlignment: MainAxisAlignment.center,
                                children: [
                                  Text(
                                    context.l10n.countText(stat.value),
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: theme.textTheme.titleMedium?.copyWith(
                                      fontWeight: FontWeight.w700,
                                    ),
                                  ),
                                  Text(
                                    context.l10n.statLabel(stat.key),
                                    style: theme.textTheme.bodySmall?.copyWith(
                                      color: c.onSurfaceVariant,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ),
                    ],
                  );
                },
              ),
            ),
          if (error != null)
            TextButton.icon(
              onPressed: onRetry,
              icon: const Icon(Icons.refresh_rounded),
              label: Text(context.l10n.profileFailed(context.l10n.issue(error!))),
            ),
        ],
      ),
    );
  }
}
