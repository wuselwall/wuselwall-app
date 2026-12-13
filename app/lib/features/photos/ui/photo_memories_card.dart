import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:wuselwall/app/theme/tokens.dart';
import 'package:wuselwall/app/theme/ww_colors.dart';
import 'package:wuselwall/core/l10n/l10n.dart';
import 'package:wuselwall/features/photos/application/photo_providers.dart';
import 'package:wuselwall/features/photos/domain/photo_models.dart';
import 'package:wuselwall/features/photos/ui/photo_image.dart';
import 'package:wuselwall/features/photos/ui/photo_text.dart';
import 'package:wuselwall/features/photos/ui/photo_viewer_page.dart';

/// How many small pictures the card shows (specs/32 "Memories").
const _shown = 4;

/// *Erinnerungen* on Heute and the kid homes: up to four small pictures of today's sets;
/// a tap opens the viewer. Nothing on a day without any, while the module is off, and
/// while the sets load or fail.
class PhotoMemoriesCard extends ConsumerWidget {
  const PhotoMemoriesCard({this.kid = false, super.key});

  /// On a kid home: more room above, larger words.
  final bool kid;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final sets = ref.watch(todayPhotoSetsProvider).value ?? const <PhotoSet>[];
    if (sets.isEmpty) return const SizedBox.shrink();
    final l10n = context.l10n;
    final theme = Theme.of(context);
    // One picture of each set before a second of any, so every set is on the card.
    final picked = <(int, int)>[];
    for (var round = 0; picked.length < _shown; round++) {
      var any = false;
      for (final (i, set) in sets.indexed) {
        if (round < set.photos.length && picked.length < _shown) {
          picked.add((i, round));
          any = true;
        }
      }
      if (!any) break;
    }
    final titles = sets.map((s) => photoSetTitle(l10n, s)).join(' · ');
    return Padding(
      padding: EdgeInsets.only(top: kid ? Tokens.space3 : 0),
      child: Card(
        key: const ValueKey('photo-memories'),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: () => openPhotoViewer(context, sets),
          child: Padding(
            padding: const EdgeInsets.all(Tokens.space3),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    const Icon(Icons.photo_library_outlined),
                    const SizedBox(width: Tokens.space2),
                    Expanded(
                      child: Semantics(
                        header: true,
                        child: Text(
                          l10n.photosMemories,
                          style: kid
                              ? theme.textTheme.titleLarge
                              : theme.textTheme.titleMedium,
                        ),
                      ),
                    ),
                    const Icon(Icons.chevron_right),
                  ],
                ),
                Text(
                  titles,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: theme.textTheme.bodyMedium?.copyWith(
                    color: context.ww.ink2,
                  ),
                ),
                const SizedBox(height: Tokens.space2),
                Row(
                  children: [
                    for (var i = 0; i < _shown; i++) ...[
                      if (i > 0) const SizedBox(width: Tokens.space2),
                      Expanded(
                        child: AspectRatio(
                          aspectRatio: 1,
                          child: i < picked.length
                              ? ClipRRect(
                                  borderRadius: BorderRadius.circular(
                                    Tokens.space2,
                                  ),
                                  child: PhotoImage(
                                    photo:
                                        sets[picked[i].$1].photos[picked[i].$2],
                                  ),
                                )
                              : null,
                        ),
                      ),
                    ],
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
