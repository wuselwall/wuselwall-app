import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:wuselwall/app/theme/tokens.dart';
import 'package:wuselwall/core/l10n/l10n.dart';
import 'package:wuselwall/core/time/clock.dart';
import 'package:wuselwall/features/photos/application/photo_providers.dart';
import 'package:wuselwall/features/photos/domain/photo_models.dart';
import 'package:wuselwall/features/photos/ui/photo_image.dart';
import 'package:wuselwall/features/photos/ui/photo_viewer_page.dart';

/// The most pictures a range shows (specs/32 "Trip pictures").
const _limit = 200;

/// *Fotos*: the pictures taken from [from] to [to] as a grid that opens the viewer, for
/// another module's page (a trip's). Nothing while the photos are off, no source is
/// connected, the range lies ahead, or it has no picture.
class PhotoRangeSection extends ConsumerWidget {
  const PhotoRangeSection({
    required this.from,
    required this.to,
    required this.title,
    super.key,
  });

  /// Local dates, both included.
  final DateTime from;
  final DateTime to;

  /// What the viewer calls these pictures (the trip's title).
  final String title;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    if (!ref.watch(photosConnectedProvider)) return const SizedBox.shrink();
    final range = photoRangeUntil(
      from,
      to,
      ref.watch(todayProvider),
      limit: _limit,
    );
    if (range == null) return const SizedBox.shrink();
    final photos = ref.watch(photoRangeProvider(range)).value ?? const [];
    if (photos.isEmpty) return const SizedBox.shrink();
    final set = PhotoSet(
      id: 'range-${photoDate(range.from)}-${photoDate(range.to)}',
      title: title,
      photos: photos,
    );
    return Column(
      key: const ValueKey('photo-range'),
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Semantics(
          header: true,
          child: Text(
            context.l10n.modulePhotosName,
            style: Theme.of(context).textTheme.titleMedium,
          ),
        ),
        const SizedBox(height: Tokens.space2),
        GridView.builder(
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          padding: EdgeInsets.zero,
          gridDelegate: const SliverGridDelegateWithMaxCrossAxisExtent(
            maxCrossAxisExtent: 120,
            mainAxisSpacing: Tokens.space1,
            crossAxisSpacing: Tokens.space1,
          ),
          itemCount: photos.length,
          itemBuilder: (context, i) => InkWell(
            key: ValueKey('photo-range-$i'),
            onTap: () => openPhotoViewer(context, [set], photo: i),
            child: PhotoImage(photo: photos[i]),
          ),
        ),
      ],
    );
  }
}
