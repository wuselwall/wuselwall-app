import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:wuselwall/core/realtime/household_channel.dart';
import 'package:wuselwall/features/identity/application/device_providers.dart';
import 'package:wuselwall/features/region/data/holidays_repository.dart';
import 'package:wuselwall/features/region/domain/holiday_models.dart';

/// The family's holidays (`api.school_holidays`): public holidays and Ferien, the
/// household's and each school's. Core (ADR-024): read whatever modules are on, by the
/// calendar's month view and by anything else that marks holidays. Refetched when another
/// device changes them (the `school` topic, where the server announces holiday writes, and
/// `settings` and `board` as the Stundenplan's own read does).
final householdHolidaysProvider =
    FutureProvider.autoDispose<List<HolidayRecord>>((ref) async {
      ref.watch(deviceKeyProvider);
      final householdId = ref.watch(deviceProvider).value?.householdId;
      if (householdId != null) {
        refreshOnInvalidation(
          ref,
          householdId: householdId,
          topic: 'school',
          also: {'settings', 'board'},
        );
      }
      return (await ref.watch(holidaysRepositoryProvider).holidays()).unwrap();
    });
