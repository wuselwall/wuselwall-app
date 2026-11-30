import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:wuselwall/core/modules/family_module.dart';
import 'package:wuselwall/features/wusel/application/ambience.dart';

// The places where modules add to Wusel and his sky (ADR-024). Wusel reads them with
// `ref.slot(...)` and names no module; a module that is off adds nothing, and Wusel and
// the sky do as they would on a day without it.

/// The holidays the sky's Ferien ribbon looks at ([ferienEdgeOn]): each read with the
/// ribbon's [Ref], so a change shows at once.
const skyHolidaysSlot = ModuleSlot<List<HolidaySpan> Function(Ref ref)>(
  'wusel.sky_holidays',
);

/// The name of today's family occasion that the wall's Wusel names in his morning line
/// ("Heute ist Spieleabend!"), or null for none. The first name given counts.
const wallWuselOccasionSlot = ModuleSlot<String? Function(WidgetRef ref)>(
  'wusel.wall_occasion',
);

/// Something coming today or tomorrow that the wall's Wusel waves for, or null for
/// nothing: the value tells one wave from the next (an equal one does not wave again).
/// The first one given counts.
const wallWuselWaveSlot = ModuleSlot<Object? Function(WidgetRef ref)>(
  'wusel.wall_wave',
);
