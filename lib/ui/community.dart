import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../data/accounts.dart';
import '../data/mapping.dart';
import '../data/preferences.dart';
import '../domain/content.dart';
import '../l10n/strings.dart';
import 'core.dart';
import 'document_page.dart';
import 'login.dart';

String _label(BuildContext context, ReportKind kind) {
  final l = context.l10n;
  return switch (kind) {
    ReportKind.video => l.reportVideo,
    ReportKind.post => l.reportPost,
    ReportKind.videoComment => l.reportVideoComment,
    ReportKind.postComment => l.reportPostComment,
    ReportKind.avatar => l.reportAvatar,
    ReportKind.horizontalCover => l.reportHorizontal,
    ReportKind.verticalCover => l.reportVertical,
    ReportKind.bullet => l.danmaku,
    ReportKind.media => l.reportMedia,
  };
}

class ReportButton extends StatelessWidget {
  const ReportButton(this.kind, this.id, {super.key});
  final ReportKind kind;
  final String id;
  @override
  Widget build(BuildContext context) {
    if ((int.tryParse(id) ?? 0) <= 0) return const SizedBox.shrink();
    return IconButton(
      tooltip: context.l10n.reportContent,
      onPressed: () => reportContent(context, kind, id),
      icon: const Icon(Icons.flag_outlined, size: 19),
    );
  }
}

Future<void> reportContent(BuildContext context, ReportKind kind, String id) async {
  final auth = context.read<Accounts>();
  if (!await signIn(context) || !context.mounted || !auth.signedIn) return;
  final ok = await showDialog<bool>(
    context: context,
    barrierDismissible: false,
    builder: (_) => _Report(kind, id, auth.sessionVersion),
  );
  if (ok == true && context.mounted) toast(context, context.l10n.reportDone);
}

class _Report extends StatefulWidget {
  const _Report(this.kind, this.id, this.version);
  final ReportKind kind;
  final String id;
  final int version;
  @override
  State<_Report> createState() => _ReportState();
}

class _ReportState extends State<_Report> {
  final _input = TextEditingController();
  bool _busy = false, _failed = false;
  @override
  void dispose() {
    _input.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (_busy || _input.text.trim().isEmpty) return;
    setState(() {
      _busy = true;
      _failed = false;
    });
    try {
      await context.read<Accounts>().report(widget.version, widget.kind, widget.id, _input.text);
      if (mounted) Navigator.pop(context, true);
    } catch (_) {
      if (mounted) {
        setState(() {
          _busy = false;
          _failed = true;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final valid = context.watch<Accounts>().current(widget.version);
    return PopScope<bool>(
      canPop: !_busy,
      child: AlertDialog(
        scrollable: true,
        title: Text(l.reportContent),
        content: SizedBox(
          width: 440,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                [l.reportTarget, _label(context, widget.kind), '#${widget.id}'].join(' · '),
                style: Theme.of(context).textTheme.titleSmall,
              ),
              const SizedBox(height: 8),
              Text(l.reportTip),
              const SizedBox(height: 18),
              TextField(
                controller: _input,
                enabled: valid && !_busy,
                minLines: 2,
                maxLines: 5,
                maxLength: 500,
                decoration: InputDecoration(
                  border: const OutlineInputBorder(),
                  labelText: l.reportReason,
                  alignLabelWithHint: true,
                ),
                onChanged: (_) => setState(() {}),
              ),
              if (!_busy) const ContentRulesButton(),
              if (!valid || _failed)
                Text(
                  valid ? l.reportFailed : l.loginExpired,
                  style: TextStyle(color: Theme.of(context).colorScheme.error),
                ),
              if (_busy) const LinearProgressIndicator(),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: _busy ? null : () => Navigator.pop(context, false),
            child: Text(l.cancel),
          ),
          FilledButton(
            onPressed: !valid || _busy || _input.text.trim().isEmpty ? null : _submit,
            child: Text(l.reportSend),
          ),
        ],
      ),
    );
  }
}

Future<bool> _changeBlock(
  BuildContext context,
  int version,
  Identity person, {
  required bool remove,
}) async {
  final auth = context.read<Accounts>();
  final shelf = context.read<Shelf>();
  final l = context.l10n;
  final title = remove ? l.siteUnblock : l.siteBlock;
  if (!auth.current(version) ||
      !await confirm(
        context,
        title,
        title,
        body: '${person.name} · UID ${person.uid}\n\n${l.siteBlocksHelp}',
      ) ||
      !context.mounted ||
      !auth.current(version)) {
    return false;
  }
  try {
    await auth.setBlocked(version, person.uid, blocked: !remove);
    if (!context.mounted) return false;
    shelf.invalidateTimeline();
    shelf.invalidateInbox();
    toast(context, remove ? l.unblocked : l.blocked);
    return true;
  } catch (_) {
    if (context.mounted) toast(context, l.siteBlockFailed);
    return false;
  }
}

enum _MemberAction { share, edit, block, report }

class MemberMenu extends StatefulWidget {
  const MemberMenu(this.member, {this.onShare, this.onEdit, super.key});
  final Member member;
  final VoidCallback? onShare, onEdit;
  @override
  State<MemberMenu> createState() => _MemberMenuState();
}

class _MemberMenuState extends State<MemberMenu> {
  bool _busy = false;
  List<ReportKind> get _types => [
    if (widget.member.avatar.isNotEmpty) ReportKind.avatar,
    if (widget.member.horizontalCover.isNotEmpty) ReportKind.horizontalCover,
    if (widget.member.verticalCover.isNotEmpty) ReportKind.verticalCover,
  ];

  Future<void> _report(Member member) async {
    final types = _types;
    final kind = await showDialog<ReportKind>(
      context: context,
      builder: (ctx) => SimpleDialog(
        title: Text(ctx.l10n.reportType),
        children: [
          for (final kind in types)
            SimpleDialogOption(
              onPressed: () => Navigator.pop(ctx, kind),
              child: Padding(
                padding: const EdgeInsets.symmetric(vertical: 8),
                child: Text(_label(ctx, kind)),
              ),
            ),
        ],
      ),
    );
    if (mounted && kind != null && context.read<Accounts>().owner != member.uid) {
      await reportContent(context, kind, member.uid);
    }
  }

  Future<void> _block(Member member) async {
    final auth = context.read<Accounts>();
    if (!await signIn(context) || !mounted || !auth.signedIn || auth.owner == member.uid) return;
    final version = auth.sessionVersion;
    setState(() => _busy = true);
    try {
      final blocked = await auth.isBlocked(version, member.uid);
      if (!mounted) return;
      await _changeBlock(context, version, (
        name: member.name,
        uid: member.uid,
        avatar: member.avatar,
      ), remove: blocked);
    } catch (_) {
      if (mounted) toast(context, context.l10n.siteBlockFailed);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final member = widget.member;
    final own = context.select<Accounts, bool>((a) => a.owner == member.uid);
    final other = !own && (int.tryParse(member.uid) ?? 0) > 0;
    final l = context.l10n;
    final actions = {
      if (widget.onShare != null) _MemberAction.share: l.share,
      if (own && widget.onEdit != null) _MemberAction.edit: l.editProfile,
      if (other) _MemberAction.block: l.siteChangeBlock,
      if (other && _types.isNotEmpty) _MemberAction.report: l.reportContent,
    };
    if (actions.isEmpty) return const SizedBox.shrink();
    return PopupMenuButton<_MemberAction>(
      tooltip: l.memberActions,
      enabled: !_busy,
      icon: const Icon(Icons.more_vert_rounded),
      itemBuilder: (_) => [
        for (final action in actions.entries)
          PopupMenuItem(value: action.key, child: Text(action.value)),
      ],
      onSelected: (action) {
        switch (action) {
          case _MemberAction.share:
            widget.onShare?.call();
          case _MemberAction.edit:
            if (context.read<Accounts>().owner == member.uid) widget.onEdit?.call();
          case _MemberAction.block:
            _block(member);
          case _MemberAction.report:
            _report(member);
        }
      },
    );
  }
}

class SiteBlocksPage extends StatefulWidget {
  const SiteBlocksPage({super.key});
  @override
  State<SiteBlocksPage> createState() => _SiteBlocksPageState();
}

class _SiteBlocksPageState extends State<SiteBlocksPage> {
  late final _auth = context.read<Accounts>();
  late final _version = _auth.sessionVersion;
  final _people = <String, Identity>{};
  int _offset = 0;
  bool _busy = false, _more = true, _failedRefresh = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load({bool reset = false}) async {
    if (_busy) return;
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      final page = await _auth.blockedUsers(_version, offset: reset ? 0 : _offset);
      if (!mounted) return;
      if (reset) _people.clear();
      final before = _people.length;
      _people.addAll({for (final person in page.items) person.uid: person});
      _offset = page.next;
      _more = page.more && _people.length > before;
    } catch (e) {
      _failedRefresh = reset;
      _error = errorText(e);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _unblock(Identity person) async {
    setState(() => _busy = true);
    final ok = await _changeBlock(context, _version, person, remove: true);
    if (!mounted) return;
    setState(() {
      if (ok) {
        _people.remove(person.uid);
        if (_offset > 0) _offset--;
      }
      _busy = false;
    });
  }

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final current = context.watch<Accounts>().current(_version);
    final tv = context.read<Preferences>().tv;
    return Scaffold(
      appBar: AppBar(
        title: Text(l.siteBlocks),
        actions: tv
            ? [
                IconButton(
                  tooltip: l.refresh,
                  onPressed: _busy || !current ? null : () => _load(reset: true),
                  icon: const Icon(Icons.refresh_rounded),
                ),
              ]
            : null,
      ),
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 680),
            child: !current
                ? StatusPanel(l.loginExpired)
                : RefreshIndicator(
                    onRefresh: () => _load(reset: true),
                    child: ListView(
                      physics: const AlwaysScrollableScrollPhysics(),
                      padding: const EdgeInsets.all(16),
                      children: [
                        Padding(padding: const EdgeInsets.all(12), child: Text(l.siteBlocksHelp)),
                        for (final person in _people.values)
                          ListTile(
                            leading: Avatar(person.avatar),
                            title: Text(
                              person.name.isEmpty ? l.accountNumber(person.uid) : person.name,
                            ),
                            subtitle: person.name.isEmpty
                                ? null
                                : Text(l.accountNumber(person.uid)),
                            trailing: TextButton(
                              onPressed: _busy ? null : () => _unblock(person),
                              child: Text(l.unblock),
                            ),
                          ),
                        if (_busy)
                          const LinearProgressIndicator()
                        else if (_error case final message?)
                          StatusPanel(
                            l.issue(message),
                            action: l.retry,
                            onTap: () => _load(reset: _failedRefresh),
                          )
                        else if (_more)
                          TextButton(onPressed: _load, child: Text(l.loadMore))
                        else if (_people.isEmpty)
                          StatusPanel(l.siteNoBlocks, icon: Icons.person_outline_rounded),
                      ],
                    ),
                  ),
          ),
        ),
      ),
    );
  }
}
