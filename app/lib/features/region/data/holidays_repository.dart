import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:wuselwall/core/error/result.dart';
import 'package:wuselwall/core/supabase/api_client.dart';
import 'package:wuselwall/core/supabase/supabase_providers.dart';
import 'package:wuselwall/features/region/domain/holiday_models.dart';

/// The family's holidays as the server lists them (`api.school_holidays`): public holidays
/// and Ferien, the household's and each school's. Core (ADR-024): the view is readable
/// whatever modules the family switched off.
class HolidaysRepository {
  const HolidaysRepository(this._api);

  final ApiClient _api;

  Future<Result<List<HolidayRecord>>> holidays() => _api.select(
    'school_holidays',
    cacheKey: 'school-holidays',
    parse: HolidayRecord.fromJson,
    build: (q) => q.order('starts_on'),
  );
}

final holidaysRepositoryProvider = Provider<HolidaysRepository>(
  (ref) => HolidaysRepository(ref.watch(apiClientProvider)),
);
