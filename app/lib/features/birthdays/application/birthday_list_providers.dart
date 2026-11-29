import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:wuselwall/core/realtime/household_channel.dart';
import 'package:wuselwall/core/server/server_providers.dart';
import 'package:wuselwall/features/birthdays/data/birthday_list_repository.dart';
import 'package:wuselwall/features/birthdays/domain/birthday_entry.dart';
import 'package:wuselwall/features/identity/application/acting_profile.dart';
import 'package:wuselwall/features/identity/application/device_providers.dart';
import 'package:wuselwall/features/identity/domain/models.dart';

/// The family's birthday list, by day of the year. Empty against a server without it.
/// Refetched when another device changes the calendar (the `calendar` topic).
final birthdayListProvider = FutureProvider.autoDispose<List<BirthdayEntry>>((
  ref,
) async {
  if (!ref.watch(birthdayListSupportedProvider)) return const [];
  ref.watch(deviceKeyProvider);
  final householdId = ref.watch(deviceProvider).value?.householdId;
  if (householdId != null) {
    refreshOnInvalidation(ref, householdId: householdId, topic: 'calendar');
  }
  return (await ref.watch(birthdayListRepositoryProvider).entries()).unwrap();
});

/// The list as far as it has loaded: nothing while it loads or when it failed, so a
/// calendar never waits for it or shows its error.
final birthdayEntriesProvider = Provider.autoDispose<List<BirthdayEntry>>(
  (ref) => ref.watch(birthdayListProvider).value ?? const <BirthdayEntry>[],
);

/// Whether whoever is at this device may change the list: the server keeps one and an
/// adult is acting (the server's rule, `adults_only`).
final canEditBirthdayListProvider = Provider.autoDispose<bool>((ref) {
  final actor = ref.watch(actingProfileProvider);
  if (actor == null) return false;
  if (!ref.watch(birthdayListSupportedProvider)) return false;
  final members = ref.watch(membersProvider).value ?? const <Member>[];
  final me = members.where((m) => m.id == actor).firstOrNull;
  return me != null && !me.isChild;
});
