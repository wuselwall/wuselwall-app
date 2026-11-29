import 'package:wuselwall/core/error/failure.dart';
import 'package:wuselwall/core/error/result.dart';
import 'package:wuselwall/features/birthdays/data/birthday_list_repository.dart';
import 'package:wuselwall/features/birthdays/domain/birthday_entry.dart';

/// The birthday list in memory: what was saved and deleted, as the server keeps it.
class FakeBirthdayListRepository implements BirthdayListRepository {
  FakeBirthdayListRepository([List<BirthdayEntry> entries = const []])
    : list = [...entries];

  final List<BirthdayEntry> list;

  /// The next save or delete fails with this.
  Failure? failure;
  var _next = 1;

  @override
  Future<Result<List<BirthdayEntry>>> entries() async => Ok([...list]);

  @override
  Future<Result<String>> save({
    required String? actor,
    required String name,
    required int month,
    required int day,
    String? id,
    int? birthYear,
    bool? countdown,
  }) async {
    if (failure case final f?) return Err(f);
    final saved = BirthdayEntry(
      id: id ?? 'new-${_next++}',
      name: name,
      month: month,
      day: day,
      birthYear: birthYear,
      countdown: countdown,
    );
    list
      ..removeWhere((e) => e.id == saved.id)
      ..add(saved);
    return Ok(saved.id);
  }

  @override
  Future<Result<void>> delete({
    required String? actor,
    required String id,
  }) async {
    if (failure case final f?) return Err(f);
    list.removeWhere((e) => e.id == id);
    return const Ok(null);
  }
}
