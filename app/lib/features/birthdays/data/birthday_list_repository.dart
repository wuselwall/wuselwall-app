import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:wuselwall/core/error/result.dart';
import 'package:wuselwall/core/supabase/api_client.dart';
import 'package:wuselwall/core/supabase/supabase_providers.dart';
import 'package:wuselwall/features/birthdays/domain/birthday_entry.dart';

/// The family's birthday list (specs/27 "The birthday list"). Only for servers that
/// announce `birthday-list`.
class BirthdayListRepository {
  const BirthdayListRepository(this._api);

  final ApiClient _api;

  Future<Result<List<BirthdayEntry>>> entries() => _api.select(
    'birthday_entries',
    parse: BirthdayEntry.fromJson,
    build: (q) => q.order('month').order('day').order('name'),
  );

  /// Adds a birthday, or changes the one with [id]. Returns its id: the same name on
  /// the same day again answers the entry that is there. Adults only (`adults_only`).
  Future<Result<String>> save({
    required String? actor,
    required String name,
    required int month,
    required int day,
    String? id,
    int? birthYear,
    bool? countdown,
  }) => _api.rpc(
    'birthday_entry_save',
    params: {
      'p_actor': actor,
      'p_id': id,
      'p_name': name,
      'p_month': month,
      'p_day': day,
      'p_birth_year': birthYear,
      'p_countdown': countdown,
    },
    parse: (json) => (json! as Map<String, dynamic>)['id'] as String,
  );

  Future<Result<void>> delete({required String? actor, required String id}) =>
      _api.rpc(
        'birthday_entry_delete',
        params: {'p_actor': actor, 'p_id': id},
        parse: (_) {},
      );
}

final birthdayListRepositoryProvider = Provider<BirthdayListRepository>(
  (ref) => BirthdayListRepository(ref.watch(apiClientProvider)),
);
