part of 'offline.dart';

extension DownloadExport on Downloads {
  /// Only a completed, unchanged file in this account may reach the picker.
  Future<bool> exportVideo(Entry item, {Future<String?> Function(String)? pickPath}) async {
    final saved = _done[item.id];
    final size = _lengths[item.id] ?? 0;
    if (_closed || !has(item) || saved == null || size <= 0 || _tasks.containsKey(item.id)) {
      throw StateError('Unavailable download');
    }
    final source = await _file(item.id);
    Future<void> validate() async {
      if (await FileSystemEntity.isLink(source.path) ||
          await source.length() != size ||
          _closed ||
          _done[item.id] != saved ||
          _lengths[item.id] != size) {
        throw StateError('Download changed');
      }
    }

    await validate();
    final title = String.fromCharCodes(saved.title.runes.take(56))
        .replaceAll(RegExp(r'[\x00-\x1f<>:"/\\|?*\u202a-\u202e\u2066-\u2069]+'), ' ')
        .replaceAll(RegExp(r'\s+'), ' ')
        .replaceAll(RegExp(r'^[. ]+|[. ]+$'), '');
    final name = 'OV${saved.id}${title.isEmpty ? '' : ' $title'}.mp4';
    if (Platform.isAndroid) {
      return await const MethodChannel('dev.skono.sekiya/player').invokeMethod<bool>('saveVideo', {
            'name': name,
            'owner': owner,
            'id': saved.id,
            'bytes': size,
          }) ??
          false;
    }

    final path = await (pickPath ?? _chooseExportPath)(name);
    if (path == null) return false;
    final target = File(path);
    final outputDir = await target.parent.resolveSymbolicLinks();
    final cacheDir = await source.parent.parent.resolveSymbolicLinks();
    String normalized(String dir) => Platform.isWindows ? dir.toLowerCase() : dir;
    if (normalized('$outputDir${Platform.pathSeparator}')
            .startsWith(normalized('$cacheDir${Platform.pathSeparator}')) ||
        await target.exists() && await FileSystemEntity.identical(source.path, path)) {
      throw ArgumentError('Select a destination outside the cache');
    }
    await validate();
    // Commit only a complete copy. Preserve any previous destination on error.
    final tmp = await target.parent.createTemp('.sekiya-');
    try {
      final copy = await source.copy('${tmp.path}/export.mp4');
      await validate();
      if (await copy.length() != size) throw const FileSystemException('Incomplete export');
      await copy.rename(target.path);
      return true;
    } finally {
      await tmp.delete(recursive: true);
    }
  }

  static Future<String?> _chooseExportPath(String name) async {
    final file = await getSaveLocation(
      suggestedName: name,
      acceptedTypeGroups: const [
        XTypeGroup(label: 'MP4', extensions: ['mp4'], uniformTypeIdentifiers: ['public.mpeg-4']),
      ],
    );
    return file?.path;
  }
}
