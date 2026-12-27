import 'package:flutter/services.dart';
import 'package:flutter_markdown_plus/flutter_markdown_plus.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../l10n/strings.dart';
import 'reading_selection.dart';
import 'level_badge.dart';
import '../data/accounts.dart';
import '../data/library.dart';
import '../data/preferences.dart';
import '../data/unread.dart';
import '../data/mapping.dart';
import '../domain/content.dart';
import '../domain/content_link.dart';
import '../domain/inline_images.dart';
import 'inline_body.dart';
import 'chat_quote.dart';
import '../player/watch.dart';
import 'core.dart';
import 'community.dart';
import 'split.dart';
import 'motion.dart';
import 'member.dart';
import 'member_actions.dart';
import 'feeds.dart';
import 'image_page.dart';
import 'login.dart';
import 'skeleton.dart';
import 'comments.dart';
import 'composer.dart';
import 'post_actions.dart';
import 'share.dart';
import 'messages.dart';
import 'conversation.dart';
import 'timeline.dart';
import 'gallery.dart';
import 'saved_images.dart';

Future<void> openContentLink(BuildContext context, ContentLink link) async {
  await openEntry(context, Entry(kind: link.kind, id: link.id, title: context.l10n.link(link)));
}

Future<void> openEntry(
  BuildContext context,
  Entry item, {
  Feed? feed,
  Object? tag,
  bool showComments = false,
}) async {
  final settings = context.read<Preferences>();
  if (item.sensitive &&
      settings.on(item.kind == Kind.post ? Option.hideSensitivePosts : Option.blockSensitive)) {
    final ok = await confirm(context, context.l10n.contentSensitive, context.l10n.viewAnyway);
    if (!ok || !context.mounted) return;
  }
  switch (item.kind) {
    case Kind.video || Kind.live:
      await watch(context, item, tag: tag, showComments: showComments);
    case Kind.post:
      await openPage<void>(context, PostPage(item, showComments: showComments));
    case Kind.image:
      await openPage<void>(context, ImagePage(item, tag: tag));
    case Kind.channel:
      await openPage<void>(
        context,
        BrowsePage(item.title, const [Feed.channelItems], argument: item.id),
      );
    case Kind.user:
      if (feed == Feed.inbox && item.isSystemConversation) {
        context.read<Unread>().openThread(item.id);
        await openPage<void>(context, BrowsePage(context.l10n.notifications, const [Feed.notices]));
      } else if (feed == Feed.inbox) {
        await openConversation(context, item.id, item.title, item.avatar);
      } else {
        await openMember(context, item.id, item.title, item.avatar, tag: tag);
      }
    case Kind.media:
      await openPage<void>(context, MediaPage(item));
    case Kind.comment || Kind.message:
      break;
  }
}

class BrowsePage extends StatelessWidget {
  const BrowsePage(this.title, this.feeds, {this.argument = '', this.initial, super.key});
  const BrowsePage.favorites({int? initial, Key? key})
    : this('', Feed.collections, initial: initial, key: key);
  const BrowsePage.messages({Key? key}) : this('', Feed.messages, key: key);
  final String title, argument;
  final List<Feed> feeds;
  final int? initial;
  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(
      title: feeds == Feed.messages
          ? _MessageAppBarTitle()
          : Text(feeds == Feed.collections ? context.l10n.favorites : title),
      actions: [
        if (feeds == Feed.messages) const MessageActions(),
        if (feeds == Feed.collections)
          IconButton(
            tooltip: context.l10n.savedImages,
            onPressed: context.touchAction(() => openPage<void>(context, const SavedImagesPage())),
            icon: const Icon(Icons.photo_library_outlined),
          ),
        if (feeds.contains(Feed.channelItems))
          ShareButton(Entry(kind: Kind.channel, id: argument, title: title)),
      ],
    ),
    body: SafeArea(
      child: feeds == Feed.messages
          ? Messages(key: ValueKey(context.select<Accounts, String>((a) => a.owner)))
          : feeds == Feed.relations
          ? Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 840),
                child: FeedTabs(
                  feeds,
                  argument: argument,
                  tv: context.read<Preferences>().tv,
                  initial: initial ?? 0,
                ),
              ),
            )
          : FeedTabs(
              feeds == Feed.collections
                  ? context.read<Preferences>().tabs(TabArea.collections)
                  : feeds,
              argument: argument,
              tv: context.read<Preferences>().tv,
              initial: feeds == Feed.collections
                  ? context.read<Preferences>().firstTab(TabArea.collections, override: initial)
                  : initial ?? 0,
            ),
    ),
  );
}

class _MessageAppBarTitle extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final user = context.select<Accounts, Identity?>((a) => a.profile(Site.main));
    if (user == null) return Text(context.l10n.messages);
    return Row(
      children: [
        Avatar(user.avatar, size: 36),
        const SizedBox(width: 8),
        Expanded(
          child: MediaQuery.withClampedTextScaling(
            maxScaleFactor: 1.2,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                if (user.name.isNotEmpty)
                  Text(
                    user.name,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: Theme.of(context).textTheme.titleMedium,
                  ),
                Text(
                  context.l10n.accountNumber(user.uid),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: Theme.of(context).textTheme.bodySmall,
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}

class BodyText extends StatelessWidget {
  const BodyText(
    this.text, {
    this.selectable = true,
    this.style,
    this.onImageMenu,
    this.chat = false,
    super.key,
  });
  final bool selectable;
  final bool chat;
  final String text;
  final TextStyle? style;
  final VoidCallback? onImageMenu;
  @override
  Widget build(BuildContext context) {
    Widget markdown(String value) => MarkdownBody(
      data: ContentLink.markdown(value),
      inlineSyntaxes: chat ? [EscapedChatImageSyntax()] : null,
      styleSheet: MarkdownStyleSheet(
        p: style ?? Theme.of(context).textTheme.bodyMedium?.copyWith(fontSize: 15, height: 1.58),
        h1: Theme.of(context).textTheme.headlineMedium,
        h2: Theme.of(context).textTheme.titleLarge,
        h3: Theme.of(context).textTheme.titleMedium,
        a: TextStyle(color: Theme.of(context).colorScheme.primary),
        code: TextStyle(color: Theme.of(context).colorScheme.onSurface, fontFamily: 'monospace'),
        blockquotePadding: chat ? chatBlockquotePadding : null,
        blockquoteDecoration: chat ? chatBlockquoteDecoration(context) : null,
      ),
      imageBuilder: (uri, _, alt) => webUri(uri.toString()) == null
          ? Text(alt ?? context.l10n.imagePlaceholder)
          : GestureDetector(
              onLongPress: onImageMenu,
              onSecondaryTap: onImageMenu,
              child: PhotoLink(uri.toString(), ratio: 1.8),
            ),
      onTapLink: (_, href, _) async {
        final internal = ContentLink.parse(href ?? '');
        if (internal != null) {
          await openContentLink(context, internal);
          return;
        }
        if (webUri(href) == null) return;
        await Clipboard.setData(ClipboardData(text: href!));
        if (context.mounted) toast(context, context.l10n.linkCopied);
      },
    );
    // Keep chat Markdown in one document so block quotes, fenced code and
    // images retain their original nesting.
    if (chat) {
      final content = markdown(text);
      return selectable ? ReadingSelection(child: content) : content;
    }
    return InlineBody(text, selectable: selectable, onImageMenu: onImageMenu, renderer: markdown);
  }
}

class LinkedVideo extends StatelessWidget {
  const LinkedVideo(this.post, {this.interactive = true, this.tag, super.key});
  final Entry post;
  final Object? tag;
  final bool interactive;
  @override
  Widget build(BuildContext context) {
    final video = post.kind == Kind.video ? post : post.attachedVideo;
    final theme = Theme.of(context);
    final c = theme.colorScheme;
    final id = video?.id ?? post.videoId;
    final blocked = context.select<Shelf, bool>(
      (s) => s.rules.blocks(video ?? Entry(kind: Kind.video, id: id, title: '')),
    );
    if (blocked) return const SizedBox.shrink();
    final coverTag = tag ?? origin(context, 'linked:$id');
    final hidden =
        video?.sensitive == true && context.watch<Preferences>().on(Option.blockSensitive);
    return Material(
      color: c.surfaceContainer,
      clipBehavior: Clip.antiAlias,
      borderRadius: BorderRadius.circular(14),
      child: InkWell(
        onTap: interactive
            ? () => openEntry(
                context,
                video ?? Entry(kind: Kind.video, id: id, title: post.title),
                tag: hidden ? null : coverTag,
              )
            : null,
        child: Row(
          children: [
            Flexible(
              flex: 2,
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 210),
                child: AspectRatio(
                  aspectRatio: 16 / 10,
                  child: CoverOrigin(
                    video?.cover ?? '',
                    tag: hidden ? null : coverTag,
                    radius: 14,
                    child: Photo(
                      hidden ? '' : video?.cover ?? '',
                      icon: hidden
                          ? Icons.visibility_off_outlined
                          : Icons.play_circle_outline_rounded,
                    ),
                  ),
                ),
              ),
            ),
            Expanded(
              flex: 3,
              child: Padding(
                padding: const EdgeInsets.all(10),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      hidden
                          ? context.l10n.sensitiveHidden
                          : video?.title ?? context.l10n.playLinkedVideo,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: theme.textTheme.titleSmall,
                    ),
                    const SizedBox(height: 4),
                    Text(
                      'OV$id',
                      style: theme.textTheme.bodySmall?.copyWith(color: c.onSurfaceVariant),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class PostPage extends StatefulWidget {
  const PostPage(this.item, {this.showComments = false, super.key});
  final bool showComments;
  final Entry item;
  @override
  State<PostPage> createState() => _PostPageState();
}

class _PostPageState extends State<PostPage> {
  late Future<Entry> _detail;
  int? _session;
  int _posted = 0;
  int _replies = 0;
  var _commentsKey = GlobalKey();
  bool _threadOpen = false;
  bool _acting = false;
  bool? _saved;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final session = Provider.of<Accounts>(context).sessionVersion;
    if (_session != session) {
      _session = session;
      _threadOpen = false;
      _commentsKey = GlobalKey();
      _acting = false;
      _load();
    }
  }

  void _load() {
    _saved = null;
    _posted = _replies = 0;
    _detail = context.read<Library>().postDetail(widget.item.id);
  }

  void _refresh() => setState(_load);

  Future<void> _comment(Entry item, TabController? tabs) async {
    final session = _session;
    if (!await writeComment(context, item) || !mounted || _session != session) return;
    setState(() {
      _posted++;
      if (_threadOpen) {
        _threadOpen = false;
        _commentsKey = GlobalKey();
      }
    });
    tabs?.animateTo(1);
  }

  Future<void> _act(Entry item, bool favorite) async {
    if (_acting) return;
    if (!context.read<Accounts>().signedIn) {
      await signIn(context);
      return;
    }
    final shelf = context.read<Shelf>();
    if (!favorite && !shelf.beginLike(item)) return;
    setState(() => _acting = true);
    try {
      final library = context.read<Library>();
      if (favorite) {
        await library.engagePost(item.id, favorite: true);
        if (!mounted || context.read<Shelf>() != shelf) return;
        shelf.invalidateFavorites(posts: true);
        _saved = !(_saved ?? item.favorited);
      } else {
        final result = await library.toggleLike(item, detail: true, current: shelf.likeOf(item));
        shelf.endLike(item, liked: result.liked, count: result.count);
      }
    } on Exception catch (e) {
      if (!favorite) shelf.endLike(item);
      if (mounted && context.read<Shelf>() == shelf) {
        toast(context, context.l10n.interactionIssue(errorText(e), favorite: favorite));
      }
    } finally {
      if (mounted && context.read<Shelf>() == shelf) setState(() => _acting = false);
    }
  }

  Widget _body(Entry item, AsyncSnapshot<Entry> data) {
    final theme = Theme.of(context);
    final c = theme.colorScheme;
    final inline = InlineImages(item.description).urls.toSet();
    final images = item.attachments.toSet().difference(inline).toList();
    return RefreshIndicator(
      onRefresh: () async {
        if (_acting) return;
        _refresh();
        try {
          await _detail;
        } on Exception {
          /* handled by FutureBuilder */
        }
      },
      child: ListView(
        key: PageStorageKey('post:${item.id}'),
        primary: false,
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.fromLTRB(18, 4, 18, 36),
        children: [
          if (item.uid.isNotEmpty || item.author.isNotEmpty)
            ListTile(
              contentPadding: EdgeInsets.zero,
              leading: Avatar(item.avatar, size: 44, tag: origin(context, item.uid)),
              title: Row(
                children: [
                  Flexible(
                    child: Text(
                      item.author.isEmpty ? context.l10n.accountNumber(item.uid) : item.author,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: theme.textTheme.titleSmall?.copyWith(color: c.primary),
                    ),
                  ),
                  if (item.experience case final points?)
                    Padding(padding: const EdgeInsets.only(left: 6), child: LevelBadge(points)),
                ],
              ),
              subtitle: Text(
                [
                  if (item.when.isNotEmpty) context.l10n.dateText(item.when),
                  if (item.views > 0) context.l10n.postViews(context.l10n.countText(item.views)),
                ].join('  ·  '),
                style: theme.textTheme.bodySmall?.copyWith(color: c.onSurfaceVariant),
              ),
              trailing: FollowButton(item.uid, item.author),
              onTap: item.uid.isEmpty
                  ? null
                  : () => openMember(
                      context,
                      item.uid,
                      item.author,
                      item.avatar,
                      tag: origin(context, item.uid),
                    ),
            ),
          if (data.connectionState == ConnectionState.waiting)
            const LinearProgressIndicator(minHeight: 2),
          if (item.id.isNotEmpty || item.tags.isNotEmpty)
            Padding(
              padding: const EdgeInsets.only(top: 8),
              child: Wrap(
                spacing: 6,
                runSpacing: 4,
                children: [
                  if (item.id.isNotEmpty) Chip(label: Text('OB${item.id}')),
                  for (final tag in item.tags) Chip(label: Text('#$tag')),
                ],
              ),
            ),
          if (data.hasError)
            Align(
              alignment: Alignment.centerLeft,
              child: TextButton.icon(
                icon: const Icon(Icons.refresh_rounded),
                label: Text(context.l10n.postLoadRetry),
                onPressed: _refresh,
              ),
            ),
          if (item.sensitive) const SensitivePostLabel(),
          ReadingSelection(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                if (item.title.trim().isNotEmpty)
                  Padding(
                    padding: const EdgeInsets.symmetric(vertical: 12),
                    child: Text(
                      item.title.trim(),
                      style: theme.textTheme.titleLarge?.copyWith(
                        fontWeight: FontWeight.w600,
                        height: 1.35,
                      ),
                    ),
                  ),
                if (item.description.isNotEmpty && item.description.trim() != item.title.trim())
                  BodyText(item.description, selectable: false),
              ],
            ),
          ),
          if (images.isNotEmpty)
            Padding(
              padding: const EdgeInsets.only(top: 14),
              child: Align(alignment: Alignment.centerLeft, child: PictureGrid(images)),
            ),
          if (item.videoId.isNotEmpty)
            Padding(padding: const EdgeInsets.only(top: 16), child: LinkedVideo(item)),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) => DefaultTabController(
    length: 2,
    initialIndex: widget.showComments ? 1 : 0,
    child: FutureBuilder<Entry>(
      key: ValueKey(_session),
      future: _detail,
      builder: (context, data) {
        final item = data.data ?? widget.item;
        final post = _body(item, data);
        final label = context.l10n.commentCount(
          context.l10n.countText(item.comments + _posted + _replies),
        );
        final reaction = context.select<Shelf, ({bool liked, int count})?>((s) => s.likeOf(item));
        final liked = reaction?.liked ?? item.liked;
        final saved = _saved ?? item.favorited;
        final likes = reaction?.count ?? item.likes;
        final link = ContentLink.of(item.kind, item.id);
        final enabled = !_acting && data.hasData && data.connectionState == ConnectionState.done;
        return LayoutBuilder(
          builder: (context, box) {
            final split =
                box.maxWidth >= 860 && box.maxWidth >= MediaQuery.textScalerOf(context).scale(640);
            final tabs = DefaultTabController.of(context);
            final comments = ReplyPane(
              key: _commentsKey,
              subject: item,
              active: true,
              onThreadChanged: (open) => setState(() => _threadOpen = open),
              child: CommentPanel(
                item,
                showComposer: false,
                revision: _posted,
                onReplySent: () => setState(() => _replies++),
              ),
            );
            return Scaffold(
              appBar: AppBar(
                title: Text(context.l10n.postDetails),
                actions: [PostMenu(item)],
                bottom: split
                    ? null
                    : TabBar(
                        onTap: (_) => context.touch(),
                        tabs: [
                          Tab(text: context.l10n.posts),
                          Tab(text: label),
                        ],
                      ),
              ),
              bottomNavigationBar: ListenableBuilder(
                listenable: tabs,
                builder: (_, bar) =>
                    _threadOpen && !split && tabs.index == 1 ? const SizedBox.shrink() : bar!,
                child: PostActionBar(
                  liked: liked,
                  saved: saved,
                  likes: likes,
                  onLike: enabled ? () => _act(item, false) : null,
                  onSave: enabled ? () => _act(item, true) : null,
                  onShare: link == null ? null : () => shareContent(context, link, item.title),
                  onComment: () => _comment(item, split ? null : tabs),
                ),
              ),
              body: SafeArea(
                bottom: _threadOpen && !split,
                child: Align(
                  alignment: Alignment.topCenter,
                  child: ConstrainedBox(
                    constraints: BoxConstraints(maxWidth: split ? 1280 : 760),
                    child: split
                        ? SplitView(
                            ratio: Choice.postSplit,
                            minLeft: 350,
                            minRight: 360,
                            left: post,
                            right: comments,
                          )
                        : TouchTabPages(children: [post, comments]),
                  ),
                ),
              ),
            );
          },
        );
      },
    ),
  );
}

class MediaPage extends StatefulWidget {
  const MediaPage(this.item, {super.key});
  final Entry item;
  @override
  State<MediaPage> createState() => _MediaPageState();
}

class _MediaPageState extends State<MediaPage> {
  late final _detail = context.read<Library>().mediaDetail(widget.item.id);
  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(
      title: Text(context.l10n.mediaDetails),
      actions: [ShareButton(widget.item), ReportButton(ReportKind.media, widget.item.id)],
    ),
    body: FutureBuilder(
      future: _detail,
      builder: (context, snapshot) {
        if (snapshot.hasError) return StatusPanel(context.l10n.issue(errorText(snapshot.error!)));
        final data = snapshot.data;
        if (data == null) {
          return SafeArea(child: FeedSkeleton.media(cover: widget.item.cover.isNotEmpty));
        }
        final (item, url, format) = data;
        return SafeArea(
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 840),
              child: ListView(
                padding: const EdgeInsets.all(20),
                children: [
                  if (item.cover.isNotEmpty) PhotoLink(item.cover, ratio: 2),
                  SelectionArea(
                    child: Text(item.title, style: Theme.of(context).textTheme.headlineSmall),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    [
                      if (item.author.isNotEmpty) item.author,
                      format.toUpperCase(),
                      if (item.when.isNotEmpty) context.l10n.dateText(item.when),
                    ].join(' · '),
                    style: Theme.of(context).textTheme.bodySmall
                        ?.copyWith(color: Theme.of(context).colorScheme.onSurfaceVariant),
                  ),
                  const SizedBox(height: 18),
                  BodyText(item.description),
                  const SizedBox(height: 18),
                  if (url != null)
                    FilledButton.tonalIcon(
                      icon: const Icon(Icons.link),
                      label: Text(context.l10n.copyMediaLink),
                      onPressed: () async {
                        await Clipboard.setData(ClipboardData(text: url.toString()));
                        if (context.mounted) toast(context, context.l10n.mediaCopied);
                      },
                    ),
                ],
              ),
            ),
          ),
        );
      },
    ),
  );
}
