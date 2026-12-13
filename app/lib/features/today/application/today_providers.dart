import 'package:flutter/material.dart' show TimeOfDay;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:wuselwall/app/modules.dart';
import 'package:wuselwall/core/realtime/household_channel.dart';
import 'package:wuselwall/core/time/clock.dart';
import 'package:wuselwall/features/calendar/application/calendar_providers.dart';
import 'package:wuselwall/features/calendar/domain/calendar_models.dart';
import 'package:wuselwall/features/identity/application/acting_profile.dart';
import 'package:wuselwall/features/identity/application/device_providers.dart';
import 'package:wuselwall/features/identity/domain/models.dart';
import 'package:wuselwall/features/settings/application/household_settings_providers.dart';
import 'package:wuselwall/features/today/application/today_slots.dart';
import 'package:wuselwall/features/today/data/getting_started_repository.dart';
import 'package:wuselwall/features/today/data/notices_repository.dart';
import 'package:wuselwall/features/today/domain/getting_started.dart';
import 'package:wuselwall/features/today/domain/notice.dart';

/// The card's items for the acting profile. Empty for nobody acting and for members,
/// so the card only ever shows to a guardian.
final gettingStartedProvider =
    FutureProvider.autoDispose<List<GettingStartedItem>>((ref) async {
      ref.watch(deviceKeyProvider);
      final household = ref.watch(
        deviceProvider.select((d) => d.value?.householdId),
      );
      if (household != null) {
        refreshOnInvalidation(
          ref,
          householdId: household,
          topic: 'members',
          also: {'board', 'school', 'calendar', 'tasks', 'meals', 'shopping'},
        );
      }
      final actor = ref.watch(actingProfileProvider);
      if (actor == null) return const [];
      // A module's step shows only while the module leads to its page (ADR-024).
      final led = {for (final step in ref.slot(todayStartStepSlot)) step.item};
      final devices = ref.watch(actingMemberProvider)?.isGuardian == true
          ? ref.watch(devicesProvider).value
          : null;
      final items =
          (await ref
                  .watch(gettingStartedRepositoryProvider)
                  .items(actor: actor))
              .unwrap();
      // Older servers mark this step done only for a legacy wall. A paired
      // family tablet already provides the same display.
      final hasDisplay =
          devices?.any(
            (device) =>
                !device.revoked &&
                usesFamilyDisplay(device.deviceClass, device.register),
          ) ??
          false;
      return [
        for (final entry in items)
          if (!entry.item.module || led.contains(entry.item))
            if (hasDisplay && entry.item == StartItem.wallDisplay)
              GettingStartedItem(item: entry.item, done: true)
            else
              entry,
      ];
    });

/// The notices for the acting profile. A failure (a server without notices, offline)
/// shows none: they are a courtesy, never an error on Today.
final noticesProvider = FutureProvider.autoDispose<List<AppNotice>>((
  ref,
) async {
  ref.watch(deviceKeyProvider);
  final household = ref.watch(
    deviceProvider.select((d) => d.value?.householdId),
  );
  if (household != null) {
    refreshOnInvalidation(
      ref,
      householdId: household,
      topic: 'members',
      also: {'board', 'school', 'calendar', 'tasks', 'meals', 'shopping'},
    );
  }
  final actor = ref.watch(actingProfileProvider);
  if (actor == null) return const [];
  final result = await ref
      .watch(noticesRepositoryProvider)
      .notices(actor: actor);
  return result.valueOrNull ?? const [];
});

/// Today's agenda as the acting profile sees it: the calendar's occurrences (recurrence
/// is expanded by the server), then what the modules that are on add
/// ([todayAgendaSlot]: today's chores, the warm meals).
class TodayAgenda {
  const TodayAgenda({required this.events, this.blocks = const []});

  /// Appointments for the acting profile and the whole family, all day first.
  final List<Occurrence> events;

  /// The modules' blocks with something in them, in order.
  final List<TodayBlock> blocks;

  bool get isEmpty => events.isEmpty && blocks.isEmpty;
}

final todayAgendaProvider = FutureProvider.autoDispose<TodayAgenda>((
  ref,
) async {
  final today = ref.watch(todayProvider);
  final actor = ref.watch(actingProfileProvider);
  final parts = ref.slot(todayAgendaSlot);

  final window = await ref.watch(
    occurrencesProvider((from: today, to: today)).future,
  );
  final events = [
    for (final o in window.occurrences)
      if (!o.isPresence &&
          (o.attendeeIds.isEmpty ||
              (actor != null && o.attendeeIds.contains(actor))))
        o,
  ]..sort(_byStart);

  final blocks = <TodayBlock>[];
  for (final part in parts) {
    if (await part(ref, today, actor) case final block?) blocks.add(block);
  }
  return TodayAgenda(events: events, blocks: blocks);
});

int _byStart(Occurrence a, Occurrence b) {
  if (a.allDay != b.allDay) return a.allDay ? -1 : 1;
  return _minutes(a.localStarts).compareTo(_minutes(b.localStarts));
}

int _minutes(TimeOfDay? t) => t == null ? 0 : t.hour * 60 + t.minute;

/// A manual refresh must drop source caches as well as the derived agenda: the
/// calendar's here, the modules' through [todayRefreshSlot].
Future<void> refreshToday(ProviderContainer ref) async {
  final today = ref.read(todayProvider);
  ref
    ..invalidate(occurrencesProvider((from: today, to: today)))
    ..invalidate(householdSettingsProvider)
    ..invalidate(gettingStartedProvider)
    ..invalidate(noticesProvider)
    ..invalidate(todayAgendaProvider);
  final refreshes = ref
      .read(slotProvider(todayRefreshSlot))
      .cast<TodayRefresh>();
  final modules = [for (final refresh in refreshes) refresh(ref)];
  await Future.wait([
    // The screen renders the AsyncError; the refresh gesture itself must complete.
    ref
        .read(todayAgendaProvider.future)
        .then<void>((_) {}, onError: (Object _, StackTrace _) {}),
    ...modules,
  ]);
}
