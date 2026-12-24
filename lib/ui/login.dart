import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../l10n/strings.dart';
import '../data/accounts.dart';
import '../data/preferences.dart';
import 'core.dart';
import 'privacy_center.dart';
import 'motion.dart';
import 'enrollment_page.dart';

Future<bool> signIn(BuildContext context, [Site site = Site.main]) async {
  if (context.read<Accounts>().profile(site) != null) return true;
  return await Navigator.of(context)
          .push<bool>(ContentRoute<bool>(context, builder: (_) => LoginPage(site))) ??
      false;
}

class LiveAccountTile extends StatelessWidget {
  const LiveAccountTile({super.key});
  @override
  Widget build(BuildContext context) {
    final accounts = context.watch<Accounts>();
    const site = Site.live;
    final user = accounts.profile(site);
    final busy = accounts.busy(site);
    final quick = accounts.canResumeLive;
    final issue = accounts.issue(site);
    final theme = Theme.of(context);
    Future<void> forget() async {
      if (await confirm(
            context,
            user == null ? context.l10n.removeLiveQuestion : context.l10n.logoutLiveQuestion,
            context.l10n.ok,
            body: context.l10n.removeCredentials,
          ) &&
          context.mounted) {
        await accounts.logout(site);
      }
    }

    return ListTile(
      leading: user != null && user.avatar.isNotEmpty
          ? Avatar(user.avatar)
          : Icon(Icons.live_tv_rounded, color: theme.colorScheme.primary),
      title: Text(
        user == null
            ? (quick ? context.l10n.quickLiveLogin : context.l10n.liveLogin)
            : user.name.isEmpty
            ? Site.live.label
            : user.name,
        maxLines: 2,
        overflow: TextOverflow.ellipsis,
      ),
      subtitle: Text(
        busy
            ? context.l10n.checkingLive
            : context.l10n.optionalIssue(issue) ??
                  (user != null
                      ? user.name.isEmpty
                            ? context.l10n.accountNumber(user.uid)
                            : 'otoo.live · ${context.l10n.accountNumber(user.uid)}'
                      : quick
                      ? context.l10n.useSavedLive
                      : context.l10n.useMainAccount),
        style: theme.textTheme.bodySmall?.copyWith(
          color: issue == null ? theme.colorScheme.onSurfaceVariant : theme.colorScheme.error,
        ),
      ),
      enabled: !busy,
      onTap: busy
          ? null
          : user != null
          ? forget
          : quick
          ? accounts.resumeLive
          : () => signIn(context, site),
      trailing: busy
          ? const SizedBox.square(dimension: 22, child: CircularProgressIndicator(strokeWidth: 2))
          : quick
          ? PopupMenuButton<String>(
              tooltip: context.l10n.liveOptions,
              onSelected: (value) {
                if (value == 'forget') {
                  forget();
                } else {
                  signIn(context, site);
                }
              },
              itemBuilder: (_) => [
                PopupMenuItem(value: 'switch', child: Text(context.l10n.useOtherAccount)),
                PopupMenuItem(value: 'forget', child: Text(context.l10n.removeLocalLive)),
              ],
            )
          : Icon(user != null ? Icons.logout_rounded : Icons.chevron_right_rounded),
    );
  }
}

class LoginPage extends StatefulWidget {
  const LoginPage(this.site, {this.add = false, super.key});
  final bool add;
  final Site site;
  @override
  State<LoginPage> createState() => _LoginPageState();
}

class _LoginPageState extends State<LoginPage> {
  final _account = TextEditingController(), _password = TextEditingController();
  final _form = GlobalKey<FormState>();
  bool _remember = true, _hidden = true, _alsoLive = false;

  @override
  void initState() {
    super.initState();
    _alsoLive =
        widget.site == Site.main && context.read<Preferences>().on(Option.signInLiveTogether);
  }

  bool _canLink(Accounts accounts, bool followLive) =>
      widget.site == Site.main && (widget.add ? followLive : accounts.profile(Site.live) == null);

  Future<void> _enroll(Enrollment mode) async {
    final email = _account.text.trim();
    FocusScope.of(context).unfocus();
    final result = await Navigator.of(context).push<String>(
      ContentRoute<String>(
        context,
        builder: (_) => EnrollmentPage(mode, email: email.contains('@') ? email : ''),
      ),
    );
    if (!mounted || result == null) return;
    _account.text = result;
    _password.clear();
    setState(() => _hidden = true);
    toast(
      context,
      mode == Enrollment.register ? context.l10n.registerSuccess : context.l10n.resetSuccess,
    );
  }

  Future<void> _submit() async {
    final accounts = context.read<Accounts>();
    if (accounts.busy(widget.site) || !_form.currentState!.validate()) return;
    FocusScope.of(context).unfocus();
    final followLive = context.read<Preferences>().on(Option.followLiveAccount);
    final alsoLive = _alsoLive && _canLink(accounts, followLive);
    if ((alsoLive || widget.add && followLive) && accounts.busy(Site.live)) return;
    final previous = accounts.sessionVersion;
    await accounts.login(
      widget.site,
      _account.text,
      _password.text,
      remember: _remember,
      alsoLive: alsoLive,
      add: widget.add,
      followLive: followLive,
    );
    if (mounted &&
        (!widget.add || accounts.sessionVersion != previous) &&
        accounts.profile(widget.site) != null &&
        ModalRoute.of(context)!.isCurrent) {
      _password.clear();
      if (alsoLive) {
        final issue = accounts.issue(Site.live);
        toast(
          context,
          accounts.profile(Site.live)?.uid != accounts.owner
              ? context.l10n.partialLogin(
                  issue == null ? context.l10n.retryInSettings : context.l10n.issue(issue),
                )
              : issue == null
              ? context.l10n.bothSignedIn
              : context.l10n.liveWarning(context.l10n.issue(issue)),
        );
      } else if (widget.add && followLive && accounts.issue(Site.live) != null) {
        toast(context, context.l10n.liveWarning(context.l10n.issue(accounts.issue(Site.live)!)));
      } else if (accounts.issue(widget.site) case final issue?) {
        toast(context, context.l10n.issue(issue));
      }
      Navigator.pop(context, true);
    }
  }

  @override
  void dispose() {
    _account.dispose();
    _password.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<Accounts>();
    final busy = auth.busy(widget.site);
    final prefs = context.watch<Preferences>();
    final tv = prefs.tv;
    final live = widget.site == Site.live;
    final followLive = prefs.on(Option.followLiveAccount);
    final canLink = _canLink(auth, followLive);
    final alsoLive = canLink && _alsoLive;
    final checkingLive = auth.busy(Site.live);
    final waitsForLive = (alsoLive || widget.add && followLive) && checkingLive;
    final theme = Theme.of(context);
    final c = theme.colorScheme;
    InputDecoration field(String label, IconData icon, {Widget? suffix}) => InputDecoration(
      labelText: label,
      prefixIcon: Icon(icon),
      suffixIcon: suffix,
      filled: true,
      fillColor: c.surfaceContainerLow,
      border: OutlineInputBorder(borderRadius: BorderRadius.circular(18)),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(18),
        borderSide: BorderSide(color: c.outlineVariant),
      ),
    );
    return Scaffold(
      appBar: AppBar(
        title: Text(widget.add ? context.l10n.addAccount : context.l10n.accountLogin),
        actions: [
          IconButton(
            tooltip: context.l10n.privacyCenter,
            icon: const Icon(Icons.privacy_tip_outlined),
            onPressed: busy ? null : () => openPage<void>(context, const PrivacyCenter()),
          ),
        ],
      ),
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
            padding: EdgeInsets.symmetric(
              horizontal: MediaQuery.sizeOf(context).width < 360 ? 16 : 24,
              vertical: 16,
            ),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 420),
              child: Shortcuts(
                shortcuts: <ShortcutActivator, Intent>{
                  if (tv) ...{
                    const SingleActivator(
                      LogicalKeyboardKey.arrowDown,
                    ): const DirectionalFocusIntent(
                      TraversalDirection.down,
                      ignoreTextFields: false,
                    ),
                    const SingleActivator(LogicalKeyboardKey.arrowUp): const DirectionalFocusIntent(
                      TraversalDirection.up,
                      ignoreTextFields: false,
                    ),
                  },
                },
                child: AutofillGroup(
                  onDisposeAction: AutofillContextAction.cancel,
                  child: Form(
                    key: _form,
                    autovalidateMode: AutovalidateMode.onUnfocus,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Align(
                          alignment: Alignment.centerLeft,
                          child: CircleAvatar(
                            radius: 28,
                            backgroundColor: c.secondaryContainer,
                            foregroundColor: c.onSecondaryContainer,
                            child: Icon(
                              live ? Icons.live_tv_rounded : Icons.account_circle_outlined,
                              size: 30,
                            ),
                          ),
                        ),
                        const SizedBox(height: 16),
                        Text(
                          context.l10n.loginTo(widget.site.label),
                          style: theme.textTheme.headlineSmall,
                        ),
                        const SizedBox(height: 6),
                        Text(
                          live ? context.l10n.liveLoginHelp : context.l10n.loginHelp,
                          style: theme.textTheme.bodyMedium?.copyWith(color: c.onSurfaceVariant),
                        ),
                        const SizedBox(height: 28),
                        TextFormField(
                          controller: _account,
                          enableSuggestions: false,
                          autocorrect: false,
                          autofocus: true,
                          enabled: !busy,
                          autofillHints: const [AutofillHints.username],
                          textInputAction: TextInputAction.next,
                          keyboardType: TextInputType.emailAddress,
                          validator: (value) => value == null || value.trim().isEmpty
                              ? context.l10n.enterAccount
                              : null,
                          decoration: field(context.l10n.accountId, Icons.person_outline_rounded),
                        ),
                        const SizedBox(height: 16),
                        TextFormField(
                          controller: _password,
                          obscureText: _hidden,
                          textInputAction: TextInputAction.done,
                          enabled: !busy,
                          autofillHints: const [AutofillHints.password],
                          onFieldSubmitted: (_) => _submit(),
                          enableSuggestions: false,
                          autocorrect: false,
                          validator: (value) =>
                              value == null || value.isEmpty ? context.l10n.enterPassword : null,
                          decoration: field(
                            context.l10n.password,
                            Icons.lock_outline_rounded,
                            suffix: IconButton(
                              onPressed: busy ? null : () => setState(() => _hidden = !_hidden),
                              tooltip: _hidden
                                  ? context.l10n.showPassword
                                  : context.l10n.hidePassword,
                              icon: Icon(
                                _hidden ? Icons.visibility_outlined : Icons.visibility_off_outlined,
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(height: 8),
                        if (!live)
                          CheckboxListTile(
                            contentPadding: EdgeInsets.zero,
                            controlAffinity: ListTileControlAffinity.trailing,
                            title: Text(context.l10n.alsoSignInLive),
                            subtitle: Text(
                              !canLink && widget.add
                                  ? context.l10n.liveFollowOff
                                  : !canLink
                                  ? context.l10n.keepLive
                                  : checkingLive
                                  ? context.l10n.checkingLive
                                  : context.l10n.sameLogin,
                            ),
                            value: alsoLive,
                            onChanged: busy || checkingLive || !canLink
                                ? null
                                : (value) => setState(() => _alsoLive = value ?? false),
                          ),
                        SwitchListTile(
                          contentPadding: EdgeInsets.zero,
                          value: _remember,
                          title: Text(
                            live ? context.l10n.quickNextTime : context.l10n.staySignedIn,
                          ),
                          subtitle: Text(
                            !_remember
                                ? context.l10n.sessionOnly
                                : alsoLive
                                ? context.l10n.storeBothSessions
                                : context.l10n.storeSession,
                          ),
                          onChanged: busy ? null : (value) => setState(() => _remember = value),
                        ),
                        if (auth.issue(widget.site) case final issue?)
                          Semantics(
                            liveRegion: true,
                            child: Text(
                              context.l10n.issue(issue),
                              style: TextStyle(color: c.error),
                            ),
                          ),
                        const SizedBox(height: 18),
                        FilledButton(
                          style: FilledButton.styleFrom(minimumSize: const Size(48, 50)),
                          onPressed: busy || waitsForLive ? null : _submit,
                          child: Text(
                            busy
                                ? (waitsForLive
                                      ? context.l10n.signingInLive
                                      : context.l10n.signingIn)
                                : context.l10n.signIn,
                          ),
                        ),
                        if (!live) ...[
                          const SizedBox(height: 6),
                          Wrap(
                            alignment: WrapAlignment.spaceBetween,
                            crossAxisAlignment: WrapCrossAlignment.center,
                            children: [
                              TextButton(
                                onPressed: busy ? null : () => _enroll(Enrollment.register),
                                child: Text(context.l10n.registerLink),
                              ),
                              Tooltip(
                                message: context.l10n.resetPassword,
                                child: TextButton(
                                  onPressed: busy ? null : () => _enroll(Enrollment.reset),
                                  child: Text(context.l10n.resetLink),
                                ),
                              ),
                            ],
                          ),
                        ],
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
