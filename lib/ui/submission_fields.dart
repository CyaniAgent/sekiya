import 'dart:io';

import 'package:material_ui/material_ui.dart';

import '../l10n/strings.dart';
import '../data/submission.dart';
import '../domain/content.dart';
import 'core.dart';

class SubmissionFields extends StatelessWidget {
  const SubmissionFields({
    required this.media,
    required this.choosing,
    required this.readOnly,
    required this.onPick,
    required this.onChanged,
    super.key,
  });
  final VideoSubmission media;
  final bool choosing, readOnly;
  final ValueChanged<bool> onPick;
  final VoidCallback onChanged;
  Map<int, String> _rights(BuildContext context) => {
    1: context.l10n.repost,
    2: context.l10n.original,
    3: context.l10n.other,
  };
  Map<int, String> _categories(BuildContext context) => {
    1: context.l10n.remix,
    3: context.l10n.vocaloid,
    4: context.l10n.drama,
    5: context.l10n.game,
    6: context.l10n.nostalgia,
    7: context.l10n.music,
    0: context.l10n.other,
  };

  @override
  Widget build(BuildContext context) {
    final c = Theme.of(context).colorScheme;
    final image = media.pickedCover;
    final movie = media.pickedVideo;
    final unavailable = readOnly || choosing;
    final cover = Material(
      color: c.secondaryContainer,
      clipBehavior: Clip.antiAlias,
      borderRadius: BorderRadius.circular(16),
      child: InkWell(
        onTap: unavailable ? null : () => onPick(true),
        child: AspectRatio(
          aspectRatio: 16 / 10,
          child: Stack(
            fit: StackFit.expand,
            children: [
              if (image != null)
                Image.file(
                  File(image.file.path),
                  fit: BoxFit.cover,
                  cacheWidth: 480,
                  errorBuilder: (_, _, _) => const Icon(Icons.broken_image_outlined),
                )
              else if (media.preview.isNotEmpty)
                Photo(media.preview)
              else
                Center(
                  child: Padding(
                    padding: const EdgeInsets.only(bottom: 24),
                    child: Icon(
                      media.hasCover ? Icons.image_outlined : Icons.add_photo_alternate_outlined,
                      color: c.onSecondaryContainer,
                      size: 28,
                    ),
                  ),
                ),
              Align(
                alignment: Alignment.bottomCenter,
                child: Container(
                  width: double.infinity,
                  color: Colors.black54,
                  padding: const EdgeInsets.symmetric(vertical: 4, horizontal: 4),
                  child: Text(
                    media.hasCover
                        ? readOnly
                              ? context.l10n.videoCovers
                              : context.l10n.changeCover
                        : context.l10n.chooseCover,
                    style: const TextStyle(fontSize: 12, color: Colors.white),
                    textAlign: TextAlign.center,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
    final video = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (media.hasVideo) ...[
          Text(
            movie?.file.name ?? context.l10n.videoUploaded,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: Theme.of(context).textTheme.titleSmall,
          ),
          const SizedBox(height: 4),
          Text(
            [
              durationLabel(media.seconds),
              if (movie != null) '${(movie.size / 1048576).toStringAsFixed(1)} MB',
            ].join(' · '),
            style: Theme.of(context).textTheme.bodySmall,
          ),
        ],
        if (!readOnly)
          TextButton.icon(
            onPressed: unavailable ? null : () => onPick(false),
            icon: const Icon(Icons.video_file_outlined),
            label: Text(media.hasVideo ? context.l10n.replaceVideo : context.l10n.chooseVideo),
          ),
        if (!media.hasVideo) Text('MP4 / MOV / M4V', style: Theme.of(context).textTheme.bodySmall),
      ],
    );
    Widget choice(String title, Map<int, String> values, int current, ValueChanged<int> set) =>
        DropdownButtonFormField<int>(
          decoration: InputDecoration(
            labelText: title,
            filled: true,
            border: UnderlineInputBorder(
              borderRadius: BorderRadius.circular(16),
              borderSide: BorderSide.none,
            ),
          ),
          isExpanded: true,
          initialValue: values.containsKey(current) ? current : null,
          items: [
            for (final e in values.entries)
              DropdownMenuItem(
                value: e.key,
                child: Text(e.value, overflow: TextOverflow.ellipsis),
              ),
          ],
          onChanged: unavailable
              ? null
              : (v) {
                  if (v == null) return;
                  set(v);
                  onChanged();
                },
        );
    final type = choice(
      context.l10n.copyright,
      _rights(context),
      media.type,
      (v) => media.type = v,
    );
    final section = choice(
      context.l10n.sections,
      {
        ..._categories(context),
        if (!_categories(context).containsKey(media.category))
          media.category: context.l10n.categoryId(media.category),
      },
      media.category,
      (v) => media.category = v,
    );
    return LayoutBuilder(
      builder: (context, box) {
        final compact = box.maxWidth < MediaQuery.textScalerOf(context).scale(300);
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            if (choosing) const LinearProgressIndicator(),
            if (compact) ...[
              cover,
              video,
            ] else
              Row(
                children: [
                  SizedBox(width: (box.maxWidth * .41).clamp(112, 220), child: cover),
                  const SizedBox(width: 16),
                  Expanded(child: video),
                ],
              ),
            const SizedBox(height: 14),
            if (compact) ...[
              type,
              const SizedBox(height: 12),
              section,
            ] else
              Row(
                children: [
                  Expanded(child: type),
                  const SizedBox(width: 12),
                  Expanded(child: section),
                ],
              ),
            if (media.staff.isNotEmpty)
              Padding(
                padding: const EdgeInsets.only(top: 8),
                child: Text(context.l10n.collaboration(media.staff.length)),
              ),
          ],
        );
      },
    );
  }
}
