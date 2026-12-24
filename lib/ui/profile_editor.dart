import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../data/accounts.dart';
import '../l10n/strings.dart';
import 'core.dart';
import 'document_page.dart';
import 'profile_images.dart';

class ProfileEditor extends StatefulWidget {
  const ProfileEditor({super.key});
  @override
  State<ProfileEditor> createState() => _ProfileEditorState();
}

class _ProfileEditorState extends State<ProfileEditor> {
  late final _auth = context.read<Accounts>();
  late final _version = _auth.sessionVersion;
  final _name = TextEditingController(), _intro = TextEditingController();
  ProfileText? _initial;
  bool _loading = true, _busy = false, _failed = false;
  bool _imagesChanged = false;
  ProfileText get _next => (name: _name.text.trim(), intro: _intro.text);
  bool get _changed => _initial != null && _next != _initial;
  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void dispose() {
    _name.dispose();
    _intro.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    try {
      final profile = await _auth.publicProfile(_version);
      if (!mounted) return;
      _initial = profile;
      _name.text = profile.name;
      _intro.text = profile.intro;
    } catch (_) {
      _initial = null;
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _save() async {
    if (_busy || !_changed || _next.name.isEmpty) return;
    final l = context.l10n;
    final data = _next;
    if (!await confirm(context, l.profileSaveConfirm, l.confirmSave, body: l.profilePublic) ||
        !mounted ||
        !_auth.current(_version)) {
      return;
    }
    setState(() {
      _busy = true;
      _failed = false;
    });
    try {
      await _auth.editProfile(_version, _initial!, data);
      if (!mounted) return;
      toast(context, l.profileSaved);
      Navigator.pop(context, true);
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
    final current = context.watch<Accounts>().current(_version);
    return PopScope<bool>(
      canPop: !current || !_busy && !_changed && !_imagesChanged,
      onPopInvokedWithResult: (popped, _) async {
        if (popped || _busy) return;
        if ((!_changed || await confirm(context, l.profileDiscard, l.profileLeave)) &&
            context.mounted) {
          Navigator.pop(context, _imagesChanged);
        }
      },
      child: Scaffold(
        appBar: AppBar(title: Text(l.editProfile)),
        body: SafeArea(
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 680),
              child: !current && !_busy
                  ? StatusPanel(l.loginExpired)
                  : _loading
                  ? const Center(child: CircularProgressIndicator())
                  : _initial == null
                  ? StatusPanel(
                      l.loadFailed,
                      action: l.retry,
                      onTap: () {
                        setState(() => _loading = true);
                        _load();
                      },
                    )
                  : ListView(
                      padding: const EdgeInsets.all(20),
                      children: [
                        Text(l.profilePublic),
                        const SizedBox(height: 22),
                        TextField(
                          controller: _name,
                          enabled: !_busy,
                          decoration: InputDecoration(
                            labelText: l.profileName,
                            border: const OutlineInputBorder(),
                          ),
                          textInputAction: TextInputAction.next,
                          onChanged: (_) => setState(() {}),
                        ),
                        const SizedBox(height: 18),
                        TextField(
                          controller: _intro,
                          enabled: !_busy,
                          minLines: 4,
                          maxLines: 12,
                          decoration: InputDecoration(
                            alignLabelWithHint: true,
                            labelText: l.profileBio,
                            border: const OutlineInputBorder(),
                          ),
                          onChanged: (_) => setState(() {}),
                        ),
                        const Align(alignment: Alignment.centerLeft, child: ContentRulesButton()),
                        if (_failed)
                          Text(
                            l.profileError,
                            style: TextStyle(color: Theme.of(context).colorScheme.error),
                          ),
                        const SizedBox(height: 12),
                        FilledButton.icon(
                          onPressed: !_busy && _changed && _next.name.isNotEmpty ? _save : null,
                          label: Text(l.confirmSave),
                          icon: const Icon(Icons.check_rounded),
                        ),
                        if (_busy) const LinearProgressIndicator(),
                        const Divider(height: 32),
                        ListTile(
                          contentPadding: EdgeInsets.zero,
                          leading: const Icon(Icons.photo_library_outlined),
                          title: Text(l.profileImages),
                          subtitle: Text(l.profileImagesHelp),
                          trailing: const Icon(Icons.chevron_right_rounded),
                          onTap: _busy
                              ? null
                              : () async {
                                  final saved = await openPage<bool>(
                                    context,
                                    const ProfileImagesPage(),
                                  );
                                  if (mounted && saved == true) {
                                    setState(() => _imagesChanged = true);
                                  }
                                },
                        ),
                      ],
                    ),
            ),
          ),
        ),
      ),
    );
  }
}
