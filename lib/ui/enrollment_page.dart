import 'dart:async';

import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../data/accounts.dart';
import '../data/preferences.dart';
import '../l10n/strings.dart';
import 'core.dart';
import 'document_page.dart';

class EnrollmentPage extends StatefulWidget {
  const EnrollmentPage(this.mode, {this.email = '', super.key});
  final Enrollment mode;
  final String email;

  @override
  State<EnrollmentPage> createState() => _EnrollmentPageState();
}

class _EnrollmentPageState extends State<EnrollmentPage> {
  final _form = GlobalKey<FormState>();
  final _emailField = GlobalKey<FormFieldState<String>>();
  late final _email = TextEditingController(text: widget.email);
  final _code = TextEditingController();
  final _password = TextEditingController();
  final _confirm = TextEditingController();
  final _codeFocus = FocusNode();
  bool _agree = false, _sending = false, _saving = false, _obscured = true;
  Timer? _timer;
  int _cooldown = 0;
  EnrollmentError? _error;
  bool get _register => widget.mode == Enrollment.register;
  bool get _busy => _saving || _sending;

  @override
  void dispose() {
    _timer?.cancel();
    _codeFocus.dispose();
    for (final controller in [_email, _password, _confirm, _code]) {
      controller.dispose();
    }
    super.dispose();
  }

  Future<void> _sendCode() async {
    if (_busy || _cooldown > 0 || !_emailField.currentState!.validate()) return;
    setState(() {
      _sending = true;
      _error = null;
    });
    try {
      await context.read<Accounts>().requestCode(widget.mode, _email.text);
      if (!mounted) return;
      _code.clear();
      _cooldown = 60;
      _timer = Timer.periodic(const Duration(seconds: 1), (timer) {
        setState(() => _cooldown--);
        if (_cooldown == 0) timer.cancel();
      });
      toast(context, context.l10n.sentCode);
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) _codeFocus.requestFocus();
      });
    } catch (error) {
      if (mounted) _error = error is EnrollmentError ? error : EnrollmentError.other;
    } finally {
      if (mounted) setState(() => _sending = false);
    }
  }

  Future<void> _submit() async {
    if (_busy || (_register && !_agree) || !_form.currentState!.validate()) return;
    FocusScope.of(context).unfocus();
    setState(() {
      _saving = true;
      _error = null;
    });
    try {
      await context.read<Accounts>().submitEnrollment(
        widget.mode,
        email: _email.text,
        code: _code.text,
        password: _password.text,
      );
      if (mounted) Navigator.of(context).pop(_email.text.trim());
    } catch (error) {
      if (mounted) {
        setState(() {
          _error = error is EnrollmentError ? error : EnrollmentError.other;
          _saving = false;
        });
      }
    }
  }

  String _label(EnrollmentError error) {
    final l = context.l10n;
    return switch (error) {
      EnrollmentError.email => l.invalidEmail,
      EnrollmentError.code => l.invalidCode,
      EnrollmentError.taken => l.emailTaken,
      EnrollmentError.unknown => l.emailUnknown,
      EnrollmentError.password => l.passwordRejected,
      EnrollmentError.mismatch => l.passwordMismatch,
      EnrollmentError.rate => l.tooManyRequests,
      EnrollmentError.offline => l.noConnection,
      EnrollmentError.other => l.accountRequestFailed,
    };
  }

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final tv = context.read<Preferences>().tv;
    final title = _register ? l.registerAccount : l.resetPassword;
    final theme = Theme.of(context);
    Widget document(ServiceDocument type, String label) => TextButton(
      onPressed: _busy ? null : () => openPage<void>(context, DocumentPage(type)),
      child: Text(label),
    );
    InputDecoration field(String label, {Widget? suffix}) => InputDecoration(
      labelText: label,
      suffixIcon: suffix,
      filled: true,
      errorMaxLines: 3,
      fillColor: theme.colorScheme.surfaceContainerLow,
      border: OutlineInputBorder(borderRadius: BorderRadius.circular(16)),
    );
    return PopScope(
      canPop: !_saving,
      child: Scaffold(
        appBar: AppBar(title: Text(title)),
        body: SafeArea(
          child: Center(
            child: SingleChildScrollView(
              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 460),
                child: Shortcuts(
                  shortcuts: {
                    if (tv) ...{
                      const SingleActivator(
                        LogicalKeyboardKey.arrowDown,
                      ): const DirectionalFocusIntent(
                        TraversalDirection.down,
                        ignoreTextFields: false,
                      ),
                      const SingleActivator(
                        LogicalKeyboardKey.arrowUp,
                      ): const DirectionalFocusIntent(
                        TraversalDirection.up,
                        ignoreTextFields: false,
                      ),
                    },
                  },
                  child: AutofillGroup(
                    onDisposeAction: AutofillContextAction.cancel,
                    child: Form(
                      key: _form,
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          Text(
                            _register ? l.registrationHelp : l.passwordHelp,
                            style: theme.textTheme.bodyMedium,
                          ),
                          const SizedBox(height: 20),
                          TextFormField(
                            key: _emailField,
                            controller: _email,
                            enabled: !_busy,
                            autofocus: true,
                            autocorrect: false,
                            keyboardType: TextInputType.emailAddress,
                            autofillHints: const [AutofillHints.email],
                            textInputAction: TextInputAction.next,
                            decoration: field(l.email),
                            validator: (s) =>
                                RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$').hasMatch(s?.trim() ?? '')
                                ? null
                                : l.invalidEmail,
                          ),
                          Align(
                            alignment: Alignment.centerRight,
                            child: TextButton(
                              onPressed: _busy || _cooldown > 0 ? null : _sendCode,
                              child: _sending
                                  ? const SizedBox.square(
                                      dimension: 20,
                                      child: CircularProgressIndicator(strokeWidth: 2),
                                    )
                                  : Text(_cooldown == 0 ? l.sendCode : l.resendCode(_cooldown)),
                            ),
                          ),
                          TextFormField(
                            controller: _code,
                            focusNode: _codeFocus,
                            enabled: !_busy,
                            autocorrect: false,
                            enableSuggestions: false,
                            textInputAction: TextInputAction.next,
                            autofillHints: const [AutofillHints.oneTimeCode],
                            decoration: field(l.verificationCode),
                            validator: (s) => (s ?? '').trim().isEmpty ? l.checkCode : null,
                          ),
                          const SizedBox(height: 16),
                          TextFormField(
                            controller: _password,
                            enabled: !_busy,
                            obscureText: _obscured,
                            enableSuggestions: false,
                            autocorrect: false,
                            autofillHints: const [AutofillHints.newPassword],
                            textInputAction: TextInputAction.next,
                            decoration: field(
                              _register ? l.password : l.newPassword,
                              suffix: IconButton(
                                tooltip: _obscured ? l.showPassword : l.hidePassword,
                                icon: Icon(
                                  _obscured
                                      ? Icons.visibility_outlined
                                      : Icons.visibility_off_outlined,
                                ),
                                onPressed: _busy
                                    ? null
                                    : () => setState(() => _obscured = !_obscured),
                              ),
                            ),
                            validator: (s) => (s ?? '').isEmpty ? l.enterPassword : null,
                          ),
                          const SizedBox(height: 16),
                          TextFormField(
                            controller: _confirm,
                            enabled: !_busy,
                            obscureText: _obscured,
                            enableSuggestions: false,
                            autocorrect: false,
                            autofillHints: const [AutofillHints.newPassword],
                            decoration: field(l.confirmPassword),
                            validator: (s) => s != _password.text ? l.passwordMismatch : null,
                          ),
                          if (_register) ...[
                            Wrap(
                              children: [
                                document(ServiceDocument.privacy, l.servicePrivacy),
                                document(ServiceDocument.terms, l.serviceTerms),
                              ],
                            ),
                            CheckboxListTile(
                              contentPadding: EdgeInsets.zero,
                              controlAffinity: ListTileControlAffinity.leading,
                              title: Text(l.agreeDocuments, style: theme.textTheme.bodyMedium),
                              value: _agree,
                              onChanged: _busy
                                  ? null
                                  : (value) => setState(() => _agree = value == true),
                            ),
                          ],
                          const SizedBox(height: 12),
                          if (_error case final error?)
                            Semantics(
                              liveRegion: true,
                              child: Padding(
                                padding: const EdgeInsets.only(bottom: 12),
                                child: Text(
                                  _label(error),
                                  style: TextStyle(color: theme.colorScheme.error),
                                ),
                              ),
                            ),
                          FilledButton(
                            style: FilledButton.styleFrom(minimumSize: const Size(48, 50)),
                            onPressed: _busy || _register && !_agree ? null : _submit,
                            child: _saving
                                ? const SizedBox.square(
                                    dimension: 20,
                                    child: CircularProgressIndicator(strokeWidth: 2),
                                  )
                                : Text(title),
                          ),
                          Tooltip(
                            message: l.loginMain,
                            child: TextButton(
                              onPressed: _saving ? null : () => Navigator.pop(context),
                              child: Text(l.returnToLogin),
                            ),
                          ),
                        ],
                      ),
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
