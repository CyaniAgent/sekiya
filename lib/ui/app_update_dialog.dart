import 'dart:async';

import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../data/app_updates.dart';
import '../data/preferences.dart';
import '../l10n/strings.dart';
import '../player/playback.dart';
import 'core.dart';
import 'downloads.dart' show fileSize;
import 'motion.dart';

Future<void> checkForUpdates(BuildContext context, {bool automatic = false}) async {
  if (!AppUpdates.supported) return;
  final service = context.read<AppUpdates>();
  AppRelease? release;
  if (automatic) {
    final preferences = context.read<Preferences>();
    bool canPrompt() =>
        context.mounted &&
        preferences.canCheckUpdates &&
        ModalRoute.isCurrentOf(context) == true &&
        WidgetsBinding.instance.lifecycleState == AppLifecycleState.resumed &&
        context.read<Playback>().item == null;

    if (!canPrompt() || !preferences.beginUpdateCheck(DateTime.now())) return;
    try {
      release = await service.check();
    } on Exception {
      // Only a user-initiated check should interrupt them with network errors.
      return;
    }
    if (release == null || !canPrompt()) return;
  }
  if (!context.mounted) return;
  await showDialog<void>(
    context: context,
    barrierDismissible: false,
    builder: (_) => _UpdateDialog(service, release),
  );
}

enum _Stage {
  checking,
  current,
  checkFailed,
  available,
  downloading,
  downloadFailed,
  verifying,
  invalid,
  ready,
  installing,
  permission,
  installFailed,
}

class _UpdateDialog extends StatefulWidget {
  const _UpdateDialog(this.service, this.release);

  final AppUpdates service;
  final AppRelease? release;

  @override
  State<_UpdateDialog> createState() => _UpdateDialogState();
}

class _UpdateDialogState extends State<_UpdateDialog> {
  late AppRelease? _release = widget.release;
  _Stage _stage = _Stage.available;
  int _received = 0;
  bool _closed = false;

  @override
  void initState() {
    super.initState();
    if (_release == null) unawaited(_check());
  }

  @override
  void dispose() {
    _close();
    super.dispose();
  }

  void _close() {
    // A popped dialog remains mounted during its exit animation.
    if (_closed) return;
    _closed = true;
    if (_stage == _Stage.downloading) widget.service.cancel();
  }

  void _show(_Stage stage) {
    if (!_closed) setState(() => _stage = stage);
  }

  Future<void> _check() async {
    _show(_Stage.checking);
    try {
      _release = await widget.service.check();
      _show(_release == null ? _Stage.current : _Stage.available);
    } on Exception {
      _show(_Stage.checkFailed);
    }
  }

  Future<void> _download() async {
    if (_closed || _stage == _Stage.downloading) return;
    final release = _release!;
    _received = 0;
    _show(_Stage.downloading);
    try {
      await widget.service.download(release, (received) {
        if (!_closed && received * 100 ~/ release.size != _received * 100 ~/ release.size) {
          setState(() => _received = received);
        }
      });
      if (_closed) return;
      _show(_Stage.verifying);
      await widget.service.verify(release);
      _show(_Stage.ready);
    } on Exception {
      _show(_stage == _Stage.verifying ? _Stage.invalid : _Stage.downloadFailed);
    }
  }

  Future<void> _install() async {
    if (_closed || _stage == _Stage.installing) return;
    _show(_Stage.installing);
    try {
      final opened = await widget.service.install(_release!);
      _show(opened ? _Stage.ready : _Stage.permission);
    } on PlatformException catch (error) {
      _show(error.code == 'invalid' ? _Stage.invalid : _Stage.installFailed);
    } on Exception {
      _show(_Stage.installFailed);
    }
  }

  Future<void> _settings() async {
    try {
      await widget.service.openPermissionSettings();
    } on Exception {
      _show(_Stage.installFailed);
    }
  }

  Future<void> _copy() async {
    await Clipboard.setData(const ClipboardData(text: AppUpdates.page));
    if (mounted) toast(context, context.l10n.linkCopied);
  }

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final release = _release;
    final failed = switch (_stage) {
      _Stage.checkFailed || _Stage.downloadFailed || _Stage.invalid || _Stage.installFailed => true,
      _ => false,
    };
    final message = switch (_stage) {
      _Stage.checking => l.checkingUpdates,
      _Stage.current => l.noUpdates,
      _Stage.checkFailed => l.updateCheckFailed,
      _Stage.available => release!.notes,
      _Stage.downloading => '${fileSize(_received)} · ${_received * 100 ~/ release!.size}%',
      _Stage.downloadFailed => l.updateDownloadFailed,
      _Stage.verifying || _Stage.installing => l.updateVerifying,
      _Stage.invalid => l.updateInvalid,
      _Stage.ready => l.updateReady,
      _Stage.permission => l.updatePermission,
      _Stage.installFailed => l.updateInstallFailed,
    };
    final action = switch (_stage) {
      _Stage.checkFailed => (l.retry, _check),
      _Stage.available => (l.downloadUpdate, _download),
      _Stage.downloadFailed || _Stage.invalid => (l.retry, _download),
      _Stage.ready || _Stage.permission => (l.updateInstall, _install),
      _Stage.installFailed => (l.retry, _install),
      _ => null,
    };
    return PopScope(
      canPop: _stage != _Stage.installing,
      onPopInvokedWithResult: (popped, _) {
        if (popped) _close();
      },
      child: AlertDialog(
        scrollable: true,
        title: Text(release == null ? l.checkUpdates : '${l.updateAvailable} · ${release.version}'),
        content: SizedBox(
          width: 420,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              if (release != null) ...[
                Text(
                  '${release.name} · ${fileSize(release.size)}',
                  style: Theme.of(context).textTheme.labelLarge,
                ),
                const SizedBox(height: 12),
              ],
              if (_stage == _Stage.downloading ||
                  _stage == _Stage.checking ||
                  _stage == _Stage.verifying ||
                  _stage == _Stage.installing) ...[
                LinearProgressIndicator(
                  value: _stage == _Stage.downloading ? _received / release!.size : null,
                ),
                const SizedBox(height: 12),
              ],
              if (message.isNotEmpty) Text(message),
              if (failed)
                TextButton(onPressed: context.touchAction(_copy), child: Text(l.copyReleasePage)),
              if (_stage == _Stage.permission)
                OutlinedButton(
                  onPressed: context.touchAction(_settings),
                  child: Text(l.updateOpenSettings),
                ),
            ],
          ),
        ),
        actions: [
          if (_stage != _Stage.installing)
            TextButton(
              autofocus: context.read<Preferences>().tv,
              onPressed: context.touchAction(() => Navigator.pop(context)),
              child: Text(switch (_stage) {
                _Stage.available => l.updateLater,
                _Stage.downloading || _Stage.checking => l.cancel,
                _ => l.close,
              }),
            ),
          if (action != null)
            FilledButton(onPressed: context.touchAction(action.$2), child: Text(action.$1)),
        ],
      ),
    );
  }
}
