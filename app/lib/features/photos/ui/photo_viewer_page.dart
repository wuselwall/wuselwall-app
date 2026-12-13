import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:wuselwall/app/router.dart';
import 'package:wuselwall/app/theme/palette.dart';
import 'package:wuselwall/app/theme/tokens.dart';
import 'package:wuselwall/core/l10n/l10n.dart';
import 'package:wuselwall/core/ui/async_value_view.dart';
import 'package:wuselwall/features/photos/application/photo_providers.dart';
import 'package:wuselwall/features/photos/domain/photo_models.dart';
import 'package:wuselwall/features/photos/ui/photo_image.dart';
import 'package:wuselwall/features/photos/ui/photo_text.dart';

/// What the viewer opens with (the route's `extra`): the sets to page through and the
/// picture to start at. Without it the viewer shows today's sets from the start.
@immutable
class PhotoViewArgs {
  const PhotoViewArgs({required this.sets, this.set = 0, this.photo = 0});

  final List<PhotoSet> sets;

  /// The set and the picture in it to open at.
  final int set;
  final int photo;
}

/// Opens the viewer on [sets], at one picture of one of them.
void openPhotoViewer(
  BuildContext context,
  List<PhotoSet> sets, {
  int set = 0,
  int photo = 0,
}) {
  final args = PhotoViewArgs(sets: sets, set: set, photo: photo);
  unawaited(context.push(Routes.photosView, extra: args));
}

/// The viewer (`Routes.photosView`, any register): one picture at a time, swiped
/// sideways, with the set's title and the date as a caption and a close button.
/// Read-only: nothing is shared, saved or deleted (specs/32 "The viewer").
class PhotoViewerPage extends ConsumerWidget {
  const PhotoViewerPage({this.args, super.key});

  final PhotoViewArgs? args;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    const night = Palette.night;
    final given = args;
    return Theme(
      // The pictures stand on the same dark ground in every theme.
      data: Theme.of(context).copyWith(scaffoldBackgroundColor: night.bg),
      child: Scaffold(
        body: given != null
            ? _Pages(args: given)
            : !ref.watch(photosOnProvider)
            ? _Empty(color: night.ink)
            : AsyncValueView<List<PhotoSet>>(
                value: ref.watch(todayPhotoSetsProvider),
                onRetry: () => ref.invalidate(todayPhotoSetsProvider),
                data: (sets) => _Pages(args: PhotoViewArgs(sets: sets)),
              ),
      ),
    );
  }
}

void _close(BuildContext context) =>
    context.canPop() ? context.pop() : context.go(Routes.home);

class _Empty extends StatelessWidget {
  const _Empty({required this.color});

  final Color color;

  @override
  Widget build(BuildContext context) => SafeArea(
    child: Stack(
      children: [
        Center(
          child: Text(
            context.l10n.photosNone,
            style: Theme.of(context).textTheme.titleMedium
                ?.copyWith(color: color),
          ),
        ),
        const PositionedDirectional(
          top: Tokens.space2,
          end: Tokens.space2,
          child: _CloseButton(),
        ),
      ],
    ),
  );
}

class _CloseButton extends StatelessWidget {
  const _CloseButton();

  @override
  Widget build(BuildContext context) {
    const night = Palette.night;
    return IconButton.filledTonal(
      key: const ValueKey('photo-viewer-close'),
      style: IconButton.styleFrom(
        backgroundColor: night.surface,
        foregroundColor: night.ink,
      ),
      tooltip: context.l10n.close,
      onPressed: () => _close(context),
      icon: const Icon(Icons.close),
    );
  }
}

class _Pages extends StatefulWidget {
  const _Pages({required this.args});

  final PhotoViewArgs args;

  @override
  State<_Pages> createState() => _PagesState();
}

class _PagesState extends State<_Pages> {
  late final List<(PhotoSet, Photo)> _pictures = [
    for (final set in widget.args.sets)
      for (final photo in set.photos) (set, photo),
  ];
  late int _index = _start();
  late final _pages = PageController(initialPage: _index);

  int _start() {
    final args = widget.args;
    var at = 0;
    for (final (i, set) in args.sets.indexed) {
      if (i == args.set) {
        return (at + args.photo).clamp(0, _pictures.length - 1).toInt();
      }
      at += set.photos.length;
    }
    return 0;
  }

  @override
  void dispose() {
    _pages.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    const night = Palette.night;
    if (_pictures.isEmpty) return _Empty(color: night.ink);
    final (set, photo) = _pictures[_index];
    final theme = Theme.of(context);
    return SafeArea(
      child: Stack(
        children: [
          Positioned.fill(
            child: PageView.builder(
              key: const ValueKey('photo-viewer-pages'),
              controller: _pages,
              itemCount: _pictures.length,
              onPageChanged: (i) => setState(() => _index = i),
              itemBuilder: (context, i) => PhotoImage(
                photo: _pictures[i].$2,
                size: PhotoSize.preview,
                fit: BoxFit.contain,
                ground: night.bg,
              ),
            ),
          ),
          PositionedDirectional(
            start: Tokens.space4,
            end: Tokens.space4,
            bottom: Tokens.space4,
            child: IgnorePointer(
              child: Text(
                photoCaption(context, photo, set),
                key: const ValueKey('photo-viewer-caption'),
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: theme.textTheme.titleMedium?.copyWith(
                  color: night.ink,
                  shadows: [Shadow(color: night.bg, blurRadius: 8)],
                ),
              ),
            ),
          ),
          const PositionedDirectional(
            top: Tokens.space2,
            end: Tokens.space2,
            child: _CloseButton(),
          ),
        ],
      ),
    );
  }
}
