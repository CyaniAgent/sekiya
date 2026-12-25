import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:http/http.dart' as http;
import 'package:path_provider/path_provider.dart';

const _project = 'CyaniAgent/sekiya';
final _versionPattern = RegExp(r'^(0|[1-9]\d{0,8})\.(0|[1-9]\d{0,8})\.(0|[1-9]\d{0,8})$');

bool _isNewer(String latest, String current) {
  if (!_versionPattern.hasMatch(latest) || !_versionPattern.hasMatch(current)) {
    throw const FormatException('Invalid release version');
  }
  final next = latest.split('.');
  final local = current.split('.');
  for (var i = 0; i < 3; i++) {
    final difference = int.parse(next[i]) - int.parse(local[i]);
    if (difference != 0) return difference > 0;
  }
  return false;
}

class AppRelease {
  const AppRelease._(this.version, this.notes, this.name, this.size, this.digest);

  final String version, notes, name, digest;
  final int size;
  Uri get url => Uri.https('github.com', '/$_project/releases/download/v$version/$name');

  static AppRelease? fromJson(
    Map<String, Object?> data, {
    required String current,
    required bool tv,
    required String abi,
  }) {
    if (data
        case {
          'tag_name': final String tag,
          'draft': false,
          'prerelease': false,
          'assets': final List<Object?> files,
        }
        when tag.startsWith('v')) {
      final version = tag.substring(1);
      if (!_isNewer(version, current)) return null;
      if (!const {'universal', 'armeabi-v7a', 'arm64-v8a', 'x86_64'}.contains(abi)) {
        throw const FormatException('Unknown package architecture');
      }
      final edition = tv ? 'tv' : 'mobile';
      final name = 'Sekiya-$edition-$version-$abi.apk';
      final matches = files.whereType<Map<String, Object?>>().where((e) => e['name'] == name);
      if (matches.singleOrNull
          case {'state': 'uploaded', 'size': final int size, 'digest': final String digest}
          when size > 0 &&
              size <= 512 * 1024 * 1024 &&
              RegExp(r'^sha256:[0-9a-f]{64}$').hasMatch(digest)) {
        final body = data['body'];
        final notes = body is String ? body.trim() : '';
        return AppRelease._(
          version,
          notes.length > 2500 ? '${notes.substring(0, 2500)}…' : notes,
          name,
          size,
          digest.substring(7),
        );
      }
    }
    throw const FormatException('Incomplete release or missing package');
  }
}

typedef InstalledApp = ({String version, bool tv, String abi});

class AppUpdates {
  AppUpdates({this._client = http.Client.new, this._cache = getTemporaryDirectory});

  static const _platform = MethodChannel('dev.skono.sekiya/updates');
  static const page = 'https://github.com/$_project/releases/latest';
  static bool get supported => !kIsWeb && defaultTargetPlatform == TargetPlatform.android;

  final http.Client Function() _client;
  final Future<Directory> Function() _cache;

  Future<InstalledApp> installed() async {
    final info = await _platform.invokeMapMethod<String, Object?>('info');
    if (info case {'version': final String version, 'tv': final bool tv, 'abi': final String abi}) {
      return (version: version, tv: tv, abi: abi);
    }
    throw const FormatException('Unknown installed package');
  }

  Future<AppRelease?> check() async {
    final app = await installed();
    final client = _client();
    try {
      final uri = Uri.https('api.github.com', '/repos/$_project/releases/latest');
      final response = await _get(client, uri);
      final bytes = <int>[];
      await response.stream
          .forEach((chunk) {
            if (bytes.length + chunk.length > 1024 * 1024) {
              throw const FormatException('Response too large');
            }
            bytes.addAll(chunk);
          })
          .timeout(_timeout);
      final Object? data = jsonDecode(utf8.decode(bytes));
      if (data is! Map<String, Object?>) throw const FormatException('Invalid release');
      final release = AppRelease.fromJson(data, current: app.version, tv: app.tv, abi: app.abi);
      await _prune(release);
      return release;
    } finally {
      client.close();
    }
  }

  static const _timeout = Duration(seconds: 20);

  Future<http.StreamedResponse> _get(http.Client client, Uri uri, {int redirects = 0}) async {
    final request = http.Request('GET', uri)
      ..followRedirects = false
      ..headers['user-agent'] = 'Sekiya-Android';
    final response = await client.send(request).timeout(_timeout);
    if (response.statusCode == 200) return response;
    await response.stream.listen(null).cancel().timeout(_timeout);
    final location = response.headers['location'];
    if (redirects > 0 &&
        const {301, 302, 303, 307, 308}.contains(response.statusCode) &&
        location != null) {
      final next = uri.resolve(location);
      if (next.scheme == 'https' &&
          next.port == 443 &&
          next.userInfo.isEmpty &&
          const {
            'github.com',
            'release-assets.githubusercontent.com',
            'objects.githubusercontent.com',
          }.contains(next.host)) {
        return _get(client, next, redirects: redirects - 1);
      }
    }
    throw HttpException('Unexpected update response: ${response.statusCode}');
  }

  http.Client? _transfer;

  // Retain only a reusable package for the current release. Never touch other caches.
  Future<void> _prune(AppRelease? release) async {
    if (_transfer != null) return;
    try {
      final folder = Directory('${(await _cache()).path}/updates');
      if (!await folder.exists()) return;
      final ownFile = RegExp(r'^([0-9a-f]{64}\.apk|update-\d+\.part)$');
      await for (final file in folder.list(followLinks: false)) {
        if (_transfer != null) return;
        final name = file.uri.pathSegments.last;
        if (file is File && ownFile.hasMatch(name) && name != '${release?.digest}.apk') {
          await file.delete();
        }
      }
    } on Exception {
      // Eviction is best effort; storage pressure must not hide a version notification.
    }
  }

  void cancel() {
    _transfer?.close();
    _transfer = null;
  }

  Future<void> download(AppRelease release, ValueChanged<int> progress) async {
    if (_transfer != null) throw const HttpException('Update download already running');
    final client = _transfer = _client();
    File? partial;
    try {
      final cache = await _cache();
      final folder = await Directory('${cache.path}/updates').create(recursive: true);
      final apk = File('${folder.path}/${release.digest}.apk');
      if (await apk.exists() && await apk.length() == release.size) {
        progress(release.size);
        return;
      }
      if (_transfer != client) throw const HttpException('Cancelled');
      // A cancelled request may still be unwinding when the user retries.
      partial = File('${folder.path}/update-${DateTime.now().microsecondsSinceEpoch}.part');
      final response = await _get(client, release.url, redirects: 4);
      if (response.contentLength != null && response.contentLength != release.size) {
        throw const FormatException('Unexpected update size');
      }
      var received = 0;
      final sink = partial.openWrite();
      try {
        await sink.addStream(
          response.stream.timeout(_timeout).map((chunk) {
            received += chunk.length;
            if (received > release.size || _transfer != client) {
              throw const FormatException('Interrupted update');
            }
            progress(received);
            return chunk;
          }),
        );
      } finally {
        await sink.close();
      }
      if (received != release.size || _transfer != client) {
        throw const FormatException('Incomplete update');
      }
      await partial.rename(apk.path);
      partial = null;
    } finally {
      if (_transfer == client) cancel();
      if (partial != null && await partial.exists()) await partial.delete();
    }
  }

  // Recheck the file immediately before handing it to Android, even after a permission change.
  Future<String?> _package(String method, AppRelease release) => _platform.invokeMethod<String>(
    method,
    {'version': release.version, 'digest': release.digest, 'size': release.size},
  );

  Future<void> verify(AppRelease release) async {
    if (await _package('verify', release) != 'verified') throw const FormatException('Invalid APK');
  }

  Future<bool> install(AppRelease release) async {
    final result = await _package('install', release);
    if (result == 'permission') return false;
    if (result != 'opened') throw PlatformException(code: 'unavailable');
    return true;
  }

  Future<void> openPermissionSettings() => _platform.invokeMethod<void>('permission');
}
