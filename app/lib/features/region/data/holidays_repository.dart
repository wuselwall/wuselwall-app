import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:wuselwall/core/error/result.dart';
import 'package:wuselwall/core/supabase/api_client.dart';
import 'package:wuselwall/core/supabase/supabase_providers.dart';
import 'package:wuselwall/features/region/domain/holiday_models.dart';

/// The family's holidays as the server lists them (`api.school_holidays`): public holidays
/// and Ferien, the household's and each school's, and their writes. Core (ADR-024): the
/// view and the functions work whatever modules the family switched off. Every write names
/// the acting profile; the server lets guardians make them, never on the wall.
class HolidaysRepository {
  const HolidaysRepository(this._api);

  final ApiClient _api;

  Future<Result<List<HolidayRecord>>> holidays() => _api.select(
    'school_holidays',
    cacheKey: 'school-holidays',
    parse: HolidayRecord.fromJson,
    build: (q) => q.order('starts_on'),
  );

  /// Saves [holiday]: a new one when its id is empty, else the one with its id.
  Future<Result<String>> saveHoliday({
    required String? actor,
    required HolidayRecord holiday,
  }) => _api.rpc(
    'school_holiday_save',
    params: {
      'p_actor': actor,
      'p_holiday': holiday.toJson(id: holiday.id),
    },
    parse: (json) => (json! as Map<String, dynamic>)['id'] as String,
  );

  Future<Result<void>> deleteHoliday({
    required String? actor,
    required String id,
  }) => _api.rpc(
    'school_holiday_delete',
    params: {'p_actor': actor, 'p_id': id},
    parse: (_) {},
  );
}

final holidaysRepositoryProvider = Provider<HolidaysRepository>(
  (ref) => HolidaysRepository(ref.watch(apiClientProvider)),
);
