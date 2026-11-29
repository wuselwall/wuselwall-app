import 'package:flutter/widgets.dart';
import 'package:wuselwall/core/modules/family_module.dart';

/// A part another module shows on the page Wetter und Karten, above the providers: built
/// with whether the acting profile may change it (a guardian).
typedef ServicesPageSection = Widget Function(bool canEdit);

/// The parts other modules add to the page Wetter und Karten (ADR-024): the trips' home
/// place, where distances are counted from. The page names none of them.
const servicesPageSectionSlot = ModuleSlot<ServicesPageSection>(
  'services.page',
);
