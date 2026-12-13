import 'package:flutter/material.dart';
import 'package:wuselwall/core/modules/family_module.dart';
import 'package:wuselwall/features/photos/contributions/board.dart';
import 'package:wuselwall/features/photos/contributions/kid.dart';
import 'package:wuselwall/features/photos/contributions/settings.dart';
import 'package:wuselwall/features/photos/contributions/today.dart';
import 'package:wuselwall/features/photos/data/photos_repository.dart';
import 'package:wuselwall/features/photos/photos_routes.dart';

/// The manifest of this module (ADR-024, ADR-025, specs/32): the family's own pictures,
/// from a photo library a guardian connected to the family's server. It needs no other
/// module and uses none; the trips add their sets through its slot `photos.sets`.
final photosModule = FamilyModule(
  id: photosModuleId,
  name: (l10n) => l10n.modulePhotosName,
  description: (l10n) => l10n.modulePhotosHelp,
  icon: Icons.photo_library_outlined,
  routes: photosRoutes,
  // Off by default and unknown to a server older than specs/32: without its switch it
  // is off, so an older server gets no page, row or card of it.
  onWithoutSwitch: false,
  contributions: [
    ...photosBoardContributions,
    ...photosKidContributions,
    ...photosSettingsContributions,
    ...photosTodayContributions,
  ],
);
