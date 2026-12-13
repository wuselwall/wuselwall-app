import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:wuselwall/app/theme/ww_colors.dart';
import 'package:wuselwall/core/l10n/l10n.dart';
import 'package:wuselwall/features/board/ui/board_format.dart';
import 'package:wuselwall/features/photos/application/photo_providers.dart';
import 'package:wuselwall/features/photos/domain/photo_models.dart';

/// One picture of the family's source, held in memory only. While it loads a quiet
/// ground stands in; a picture that cannot be shown leaves the ground with a small mark.
class PhotoImage extends ConsumerWidget {
  const PhotoImage({
    required this.photo,
    this.size = PhotoSize.thumb,
    this.fit = BoxFit.cover,
    this.ground,
    super.key,
  });

  final Photo photo;
  final PhotoSize size;
  final BoxFit fit;

  /// What stands in while the picture loads; the theme's sunken paper when null.
  final Color? ground;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final bytes = ref.watch(photoBytesProvider(PhotoRef(photo, size)));
    final label = l10n.photosPictureLabel(context.mediumDate(photo.takenAt));
    final failed = _Quiet(ground: ground, failed: true);
    return switch (bytes) {
      AsyncData(:final value) => Image.memory(
        value,
        key: ValueKey('photo-${photo.key}'),
        fit: fit,
        gaplessPlayback: true,
        semanticLabel: label,
        errorBuilder: (_, _, _) => failed,
      ),
      AsyncError() => failed,
      _ => _Quiet(ground: ground),
    };
  }
}

class _Quiet extends StatelessWidget {
  const _Quiet({this.ground, this.failed = false});

  final Color? ground;
  final bool failed;

  @override
  Widget build(BuildContext context) {
    final ww = context.ww;
    return ColoredBox(
      color: ground ?? ww.sunken,
      child: failed
          ? Center(
              child: Icon(
                Icons.image_not_supported_outlined,
                key: const ValueKey('photo-failed'),
                color: ww.ink3,
                semanticLabel: context.l10n.photosPictureUnavailable,
              ),
            )
          : const SizedBox.expand(),
    );
  }
}
