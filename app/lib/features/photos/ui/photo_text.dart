import 'package:flutter/widgets.dart';
import 'package:wuselwall/core/l10n/l10n.dart';
import 'package:wuselwall/features/board/ui/board_format.dart';
import 'package:wuselwall/features/photos/domain/photo_models.dart';

/// A set's title: its own (a trip's), or "Vor 3 Jahren" for a memory.
String photoSetTitle(AppLocalizations l10n, PhotoSet set) =>
    set.title ?? l10n.photosYearsAgo(set.yearsAgo ?? 0);

/// The one caption line under a picture: the set's title and the day it was taken.
String photoCaption(BuildContext context, Photo photo, [PhotoSet? set]) {
  final date = context.mediumDate(photo.takenAt);
  return set == null ? date : '${photoSetTitle(context.l10n, set)} · $date';
}

/// Why a source did not answer, in words (specs/32 "The settings page").
String photoProblemText(AppLocalizations l10n, String? code) => switch (code) {
  // The server's own refusals have their own words.
  'photos_off' => l10n.errPhotosOff,
  'photos_key_missing' => l10n.errPhotosKeyMissing,
  'photos_limit' => l10n.errPhotosLimit,
  _ => switch (PhotoProblem.of(code)) {
    PhotoProblem.address => l10n.photosErrAddress,
    PhotoProblem.key => l10n.photosErrKey,
    PhotoProblem.unreachable => l10n.photosErrUnreachable,
    PhotoProblem.unexpected => l10n.photosErrUnexpected,
  },
};
