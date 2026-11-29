import 'package:wuselwall/core/error/result.dart';
import 'package:wuselwall/demo/demo_english.dart';
import 'package:wuselwall/features/birthdays/data/birthday_list_repository.dart';
import 'package:wuselwall/features/birthdays/domain/birthday_entry.dart';

/// The demo family's birthday list (specs/27): the grandmother with her year, so her
/// age shows, and a friend whose year nobody knows. Both lie some weeks ahead, so the
/// week in view stays as the guide shows it. Changes last for the session.
class DemoBirthdayListRepository implements BirthdayListRepository {
  DemoBirthdayListRepository() {
    final now = DateTime.now();
    final oma = DateTime(now.year, now.month, now.day + 20);
    final friend = DateTime(now.year, now.month, now.day + 75);
    _entries.addAll([
      BirthdayEntry(
        id: 'b-1',
        name: demoText('Oma'),
        month: oma.month,
        day: oma.day,
        birthYear: oma.year - 70,
        countdown: true,
      ),
      BirthdayEntry(
        id: 'b-2',
        name: 'Jonas',
        month: friend.month,
        day: friend.day,
      ),
    ]);
  }

  final _entries = <BirthdayEntry>[];
  var _next = 3;

  @override
  Future<Result<List<BirthdayEntry>>> entries() async => Ok([..._entries]);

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
    final saved = BirthdayEntry(
      id: id ?? 'b-${_next++}',
      name: name.trim(),
      month: month,
      day: day,
      birthYear: birthYear,
      countdown: countdown,
    );
    _entries
      ..removeWhere((e) => e.id == saved.id)
      ..add(saved);
    return Ok(saved.id);
  }

  @override
  Future<Result<void>> delete({
    required String? actor,
    required String id,
  }) async {
    _entries.removeWhere((e) => e.id == id);
    return const Ok(null);
  }
}
