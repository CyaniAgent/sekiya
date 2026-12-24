import 'dart:typed_data';

import 'package:file_selector/file_selector.dart';
import 'package:ottohub_sdk_dart/ottohub_sdk_dart.dart';

/// Cloud paths identify draft slots. Preview links may expire and must never
/// replace those paths. Local selections live only in the account's session.
class VideoSubmission {
  VideoSubmission();
  VideoSubmission.fromRecord(ApiObject data)
    : type = data.integer('type') ?? 0,
      category = data.integer('category') ?? 0,
      duration = data.integer('duration') ?? 0,
      video = data.string('video_url') ?? '',
      cover = data.string('cover_url') ?? '',
      preview = data.string('cover_preview_url') ?? '',
      staff = data.list('staff') ?? const [];

  int type = 0, category = 0, duration = 0;
  String video = '', cover = '', preview = '';
  List<Object?> staff = const [];
  SelectedMedia? pickedVideo, pickedCover;
  bool get hasVideo => pickedVideo != null || video.isNotEmpty;
  bool get hasCover => pickedCover != null || cover.isNotEmpty;
  int get seconds => pickedVideo?.duration ?? duration;

  String? validate({required bool publish}) {
    if (!publish) return null;
    if (!hasVideo) return '请选择投稿视频';
    if (seconds < 1 || seconds > 28800) return '视频时长应在 1 秒到 8 小时之间，请重新选择视频';
    if (!hasCover) return '请选择视频封面';
    if (!const {1, 2, 3}.contains(type)) return '请选择版权类型';
    return null;
  }

  Map<String, Object> get fields => {
    if (type != 0) 'type': type,
    'category': category,
    if (video.isNotEmpty) 'video_url': video,
    if (duration > 0) 'duration': duration,
    if (cover.isNotEmpty) 'cover_url': cover,
    'staff': staff,
  };
}

class SubmissionIssue implements Exception {
  const SubmissionIssue(this.message);
  final String message;
}

class SelectedMedia {
  const SelectedMedia._(this.file, this.extension, this.size, this.duration);
  final XFile file;
  final String extension;
  final int size;
  final int? duration;
  bool get isCover => duration == null;
  String get mime => switch (extension) {
    'jpg' => 'image/jpeg',
    'mov' => 'video/quicktime',
    'm4v' => 'video/x-m4v',
    'mp4' => 'video/mp4',
    _ => 'image/$extension',
  };

  static Future<SelectedMedia> read(XFile file, {required bool cover}) async {
    final size = await file.length();
    if (size < 12) throw const SubmissionIssue('文件为空或已损坏');
    final ext = file.name.split('.').last.toLowerCase();
    if (cover) {
      final data = await _read(file, 0, 12);
      final header = data.buffer.asUint8List(data.offsetInBytes, data.lengthInBytes);
      final format = imageExtension(header);
      if (format == null || format != (ext == 'jpeg' ? 'jpg' : ext)) {
        throw const SubmissionIssue('请选择有效的 JPG、PNG、GIF 或 WebP 图片');
      }
      return SelectedMedia._(file, format, size, null);
    }
    if (!const {'mp4', 'mov', 'm4v'}.contains(ext)) {
      throw const SubmissionIssue('请选择 MP4、MOV 或 M4V 视频');
    }
    final seconds = await _movieDuration(file, size);
    if (seconds < 1 || seconds > 28800) {
      throw const SubmissionIssue('视频时长应在 1 秒到 8 小时之间');
    }
    return SelectedMedia._(file, ext, size, seconds);
  }

  static const _invalid = SubmissionIssue('无法读取视频时长，请检查文件是否完整');

  static String? imageExtension(Uint8List header) {
    if (header.length < 12) return null;
    final prefix = String.fromCharCodes(header.take(12));
    return switch (header) {
      [0xff, 0xd8, 0xff, ...] => 'jpg',
      [137, 80, 78, 71, 13, 10, 26, 10, ...] => 'png',
      _ when prefix.startsWith('GIF87a') || prefix.startsWith('GIF89a') => 'gif',
      _ when prefix.startsWith('RIFF') && prefix.substring(8) == 'WEBP' => 'webp',
      _ => null,
    };
  }

  static Future<ByteData> _read(XFile file, int offset, int count) async {
    final data = BytesBuilder(copy: false);
    await for (final chunk in file.openRead(offset, offset + count)) {
      data.add(chunk);
    }
    if (data.length != count) throw _invalid;
    return ByteData.sublistView(data.takeBytes());
  }

  // MP4/MOV: seek past the large mdat payload and read only moov/mvhd.
  // Bound the number of box probes for malformed or fragmented input.
  static Future<int> _movieDuration(XFile file, int length) async {
    var offset = 0, end = length;
    var inMovie = false;
    for (var i = 0; i < 256 && end - offset >= 8; i++) {
      final header = await _read(file, offset, 8);
      var size = header.getUint32(0);
      final type = header.getUint32(4);
      var headerLength = 8;
      if (size == 1) {
        if (end - offset < 16) throw _invalid;
        size = (await _read(file, offset + 8, 8)).getUint64(0);
        headerLength = 16;
      } else if (size == 0) {
        size = end - offset;
      }
      if (size < headerLength || size > end - offset) throw _invalid;
      final start = offset + headerLength;
      if (!inMovie && type == 0x6d6f6f76) {
        inMovie = true;
        end = offset + size;
        offset = start;
      } else if (inMovie && type == 0x6d766864) {
        final available = size - headerLength;
        if (available < 20) throw _invalid;
        final data = await _read(file, start, available.clamp(20, 32));
        final version = data.getUint8(0);
        if (version > 1 || version == 1 && available < 32) throw _invalid;
        final scale = data.getUint32(version == 1 ? 20 : 12);
        final ticks = version == 1 ? data.getUint64(24) : data.getUint32(16);
        if (scale <= 0 || ticks <= 0) throw _invalid;
        return (ticks / scale).round();
      } else {
        offset += size;
      }
    }
    throw _invalid;
  }
}
