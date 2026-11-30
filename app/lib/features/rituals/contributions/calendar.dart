import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:wuselwall/core/modules/family_module.dart';
import 'package:wuselwall/features/calendar/application/calendar_slots.dart';
import 'package:wuselwall/features/calendar/domain/calendar_models.dart';
import 'package:wuselwall/features/rituals/ui/event_ritual_fields.dart';
import 'package:wuselwall/features/wusel/application/wusel_settings.dart';

/// What this module adds to the `calendar` shell's slots (ADR-024): in the event editor,
/// whether the appointment counts down and whether it is a tradition (specs/27).
final List<Contribution<Object?>> ritualsCalendarContributions = [
  eventEditorFieldsSlot.add((fields) => _RitualFields(fields: fields)),
];

/// The fields for an appointment, not a presence entry, on a server that keeps them.
class _RitualFields extends ConsumerWidget {
  const _RitualFields({required this.fields});

  final EventEditorFields fields;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    if (fields.draft.kind == EventKind.presence ||
        !ref.watch(lighterDaySupportedProvider)) {
      return const SizedBox.shrink();
    }
    return EventRitualFields(draft: fields.draft, onChanged: fields.onChanged);
  }
}
