import 'dart:async';
import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:wuselwall/app/theme/palette.dart';
import 'package:wuselwall/app/theme/tokens.dart';
import 'package:wuselwall/core/error/failure.dart';
import 'package:wuselwall/core/l10n/l10n.dart';
import 'package:wuselwall/core/time/clock.dart';
import 'package:wuselwall/core/ui/motion.dart';
import 'package:wuselwall/features/board/ui/board_format.dart';
import 'package:wuselwall/features/photos/application/photo_feed.dart';
import 'package:wuselwall/features/photos/application/photo_providers.dart';
import 'package:wuselwall/features/photos/domain/photo_models.dart';
import 'package:wuselwall/features/photos/ui/photo_text.dart';

/// After this many pictures in a row that cannot be loaded the source counts as failing
/// and the slideshow ends (specs/32: "when the source fails altogether").
const _failuresInARow = 3;

/// The wall's slideshow (specs/32): one picture at a time, fitted inside the screen on a
/// dark ground and never cropped, cross-faded every 20 seconds, with one caption line
/// at the bottom start and the clock at the bottom end. A picture that fails to load is
/// skipped; when the source gives nothing, [onEnd] is called. Where nothing may move
/// (`?still=1`, reduced motion) the first picture stays without fading.
///
/// It takes no touch itself: the family display that shows it ends it.
class PhotoSlideshow extends ConsumerStatefulWidget {
  const PhotoSlideshow({required this.onEnd, super.key});

  final VoidCallback onEnd;

  @override
  ConsumerState<PhotoSlideshow> createState() => _PhotoSlideshowState();
}

class _PhotoSlideshowState extends ConsumerState<PhotoSlideshow> {
  late final PhotoFeed _feed = photoFeedOf(ref);
  Timer? _timer;
  PhotoSlide? _slide;
  Uint8List? _bytes;
  var _ended = false;

  @override
  void initState() {
    super.initState();
    // Today's sets stay loaded while the slideshow runs, whoever else shows them.
    ref.listenManual(todayPhotoSetsProvider, (_, _) {});
    unawaited(_advance());
  }

  @override
  void dispose() {
    _ended = true;
    _timer?.cancel();
    super.dispose();
  }

  void _end() {
    if (_ended) return;
    _ended = true;
    _timer?.cancel();
    widget.onEnd();
  }

  /// Shows the next picture that loads, then waits for the interval.
  Future<void> _advance() async {
    var failed = 0;
    while (mounted && !_ended) {
      final slide = await _feed.next();
      if (!mounted || _ended) return;
      if (slide == null) return _end();
      final Uint8List bytes;
      try {
        bytes = await ref.read(photoLoaderProvider)(
          PhotoRef(slide.photo, PhotoSize.preview),
        );
      } on Object catch (error) {
        if (!mounted || _ended) return;
        // The source itself says no: there is no next picture either.
        final gone =
            error is PhotosOff ||
            (error is Failure &&
                const {
                  'photos_off',
                  'photos_key_missing',
                  'photos_limit',
                }.contains(error.code));
        if (gone || ++failed >= _failuresInARow) return _end();
        continue;
      }
      if (!mounted || _ended) return;
      // Decoded before it is shown, so the fade never starts on an empty frame.
      // A picture that takes too long to decode is shown as it comes.
      await precacheImage(
        MemoryImage(bytes),
        context,
        onError: (_, _) {},
      ).timeout(const Duration(seconds: 2), onTimeout: () {});
      if (!mounted || _ended) return;
      setState(() {
        _slide = slide;
        _bytes = bytes;
      });
      if (StillMode.enabled) return;
      _timer = Timer(
        ref.read(photoSlideIntervalProvider),
        () => unawaited(_advance()),
      );
      return;
    }
  }

  @override
  Widget build(BuildContext context) {
    const night = Palette.night;
    final l10n = context.l10n;
    final slide = _slide;
    final bytes = _bytes;
    final text = Theme.of(context).textTheme.titleLarge?.copyWith(
      color: night.ink,
      shadows: [Shadow(color: night.bg, blurRadius: 12)],
    );
    final now = ref.watch(minuteProvider);
    return Semantics(
      container: true,
      button: true,
      label: l10n.photosSlideshowEnd,
      onTap: _end,
      child: ColoredBox(
        key: const ValueKey('photo-slideshow'),
        color: night.bg,
        child: Stack(
          fit: StackFit.expand,
          children: [
            AnimatedSwitcher(
              duration: motionAllowed(context)
                  ? const Duration(milliseconds: 1200)
                  : Duration.zero,
              child: slide == null || bytes == null
                  ? const SizedBox.expand()
                  : SizedBox.expand(
                      key: ValueKey('photo-slide-${slide.photo.key}'),
                      child: Image.memory(
                        bytes,
                        // Fitted inside the screen, never cropped.
                        fit: BoxFit.contain,
                        gaplessPlayback: true,
                        excludeFromSemantics: true,
                        errorBuilder: (_, _, _) => const SizedBox.expand(),
                      ),
                    ),
            ),
            PositionedDirectional(
              start: Tokens.space6,
              end: Tokens.space6,
              bottom: Tokens.space4,
              child: ExcludeSemantics(
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    Expanded(
                      child: slide == null
                          ? const SizedBox.shrink()
                          : Text(
                              photoCaption(context, slide.photo, slide.set),
                              key: const ValueKey('photo-slideshow-caption'),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: text,
                            ),
                    ),
                    const SizedBox(width: Tokens.space4),
                    Text(
                      context.time(TimeOfDay.fromDateTime(now)),
                      key: const ValueKey('photo-slideshow-clock'),
                      style: text,
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
