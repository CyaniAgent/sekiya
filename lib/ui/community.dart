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

class MemberSafety extends StatefulWidget {
  const MemberSafety(this.member, {super.key});
  final Member member;
  @override
  State<MemberSafety> createState() => _MemberSafetyState();
}

class _MemberSafetyState extends State<MemberSafety> {
  bool _busy = false;
  Future<void> _open() async {
    final member = widget.member;
    final l = context.l10n;
    final auth = context.read<Accounts>();
    final action = await showDialog<Object>(
      context: context,
      builder: (ctx) => SimpleDialog(
        title: Text(l.siteActions),
        children: [
          ListTile(
            leading: const Icon(Icons.person_off_outlined),
            title: Text(l.siteChangeBlock),
            subtitle: Text(member.name, maxLines: 1, overflow: TextOverflow.ellipsis),
            onTap: () => Navigator.pop(ctx, 'block'),
          ),
          for (final kind in [
            if (member.avatar.isNotEmpty) ReportKind.avatar,
            if (member.horizontalCover.isNotEmpty) ReportKind.horizontalCover,
            if (member.verticalCover.isNotEmpty) ReportKind.verticalCover,
          ])
            ListTile(
              leading: const Icon(Icons.flag_outlined),
              title: Text('${l.reportContent} · ${_label(context, kind)}'),
              onTap: () => Navigator.pop(ctx, kind),
            ),
        ],
      ),
    );
    if (!mounted || action == null) return;
    if (action is ReportKind) {
      await reportContent(context, action, member.uid);
      return;
    }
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
      if (mounted) toast(context, l.siteBlockFailed);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    if (context.watch<Accounts>().owner == widget.member.uid ||
        (int.tryParse(widget.member.uid) ?? 0) <= 0) {
      return const SizedBox.shrink();
    }
    return IconButton(
      tooltip: context.l10n.siteActions,
      onPressed: _busy ? null : _open,
      icon: const Icon(Icons.more_vert_rounded),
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
    return Scaffold(
      appBar: AppBar(
        title: Text(l.siteBlocks),
        actions: [
          IconButton(
            tooltip: l.refresh,
            onPressed: _busy || !current ? null : () => _load(reset: true),
            icon: const Icon(Icons.refresh_rounded),
          ),
        ],
      ),
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 680),
            child: !current
                ? StatusPanel(l.loginExpired)
                : ListView(
                    padding: const EdgeInsets.all(16),
                    children: [
                      Padding(padding: const EdgeInsets.all(12), child: Text(l.siteBlocksHelp)),
                      for (final person in _people.values)
                        ListTile(
                          leading: Avatar(person.avatar),
                          title: Text(
                            person.name.isEmpty ? l.accountNumber(person.uid) : person.name,
                          ),
                          subtitle: person.name.isEmpty ? null : Text(l.accountNumber(person.uid)),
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
    );
  }
}
