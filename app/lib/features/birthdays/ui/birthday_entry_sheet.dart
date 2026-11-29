import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:wuselwall/app/theme/tokens.dart';
import 'package:wuselwall/core/error/result.dart';
import 'package:wuselwall/core/l10n/l10n.dart';
import 'package:wuselwall/core/ui/snackbars.dart';
import 'package:wuselwall/features/birthdays/application/birthday_list_providers.dart';
import 'package:wuselwall/features/birthdays/data/birthday_list_repository.dart';
import 'package:wuselwall/features/birthdays/domain/birthday_entry.dart';
import 'package:wuselwall/features/board/application/board_providers.dart';
import 'package:wuselwall/features/board/ui/board_format.dart';
import 'package:wuselwall/features/identity/application/acting_profile.dart';

/// Adds a birthday to the family's birthday list, or changes [entry] (specs/27 "The
/// birthday list"): a name, the day, the year of birth when the family knows it, and
/// whether it counts down. A new one starts from [name] and [day] (the event editor's
/// *Als Geburtstag eintragen* hands over its title and date). Answers whether the list
/// changed.
Future<bool> showBirthdayEntrySheet(
  BuildContext context, {
  BirthdayEntry? entry,
  String? name,
  DateTime? day,
}) async {
  final changed = await showModalBottomSheet<bool>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    showDragHandle: true,
    builder: (_) => _BirthdayEntrySheet(entry: entry, name: name, day: day),
  );
  return changed ?? false;
}

class _BirthdayEntrySheet extends ConsumerStatefulWidget {
  const _BirthdayEntrySheet({this.entry, this.name, this.day});

  final BirthdayEntry? entry;
  final String? name;
  final DateTime? day;

  @override
  ConsumerState<_BirthdayEntrySheet> createState() =>
      _BirthdayEntrySheetState();
}

class _BirthdayEntrySheetState extends ConsumerState<_BirthdayEntrySheet> {
  late final TextEditingController _name;
  late final TextEditingController _year;
  late int _month;
  late int _day;
  bool? _countdown;
  bool _busy = false;
  bool _submitted = false;

  @override
  void initState() {
    super.initState();
    final entry = widget.entry;
    final DateTime start = widget.day ?? ref.read(nowProvider);
    _name = TextEditingController(text: entry?.name ?? widget.name ?? '');
    _year = TextEditingController(text: entry?.birthYear?.toString() ?? '');
    _month = entry?.month ?? start.month;
    _day = entry?.day ?? start.day;
    _countdown = entry?.countdown;
  }

  @override
  void dispose() {
    _name.dispose();
    _year.dispose();
    super.dispose();
  }

  /// The typed year: null when empty, -1 when it is no year the list takes.
  int? _typedYear(int thisYear) {
    final text = _year.text.trim();
    if (text.isEmpty) return null;
    final year = int.tryParse(text);
    return year == null || year < 1900 || year > thisYear ? -1 : year;
  }

  Future<void> _save() async {
    final thisYear = ref.read(nowProvider).year;
    final name = _name.text.trim();
    final year = _typedYear(thisYear);
    setState(() => _submitted = true);
    if (_busy || name.isEmpty || year == -1 || !isBirthdayDay(_month, _day)) {
      return;
    }
    setState(() => _busy = true);
    final container = ProviderScope.containerOf(context, listen: false);
    final result = await ref
        .read(birthdayListRepositoryProvider)
        .save(
          actor: ref.read(actingProfileProvider),
          id: widget.entry?.id,
          name: name,
          month: _month,
          day: _day,
          birthYear: year,
          countdown: _countdown,
        );
    if (!mounted) return;
    switch (result) {
      case Ok():
        container.invalidate(birthdayListProvider);
        context.showMessage(context.l10n.birthdayEntrySaved(name));
        Navigator.of(context).pop(true);
      case Err(:final failure):
        setState(() => _busy = false);
        context.showFailure(failure);
    }
  }

  Future<void> _delete() async {
    final entry = widget.entry;
    if (entry == null || _busy) return;
    setState(() => _busy = true);
    final container = ProviderScope.containerOf(context, listen: false);
    final result = await ref
        .read(birthdayListRepositoryProvider)
        .delete(actor: ref.read(actingProfileProvider), id: entry.id);
    if (!mounted) return;
    switch (result) {
      case Ok():
        container.invalidate(birthdayListProvider);
        context.showMessage(context.l10n.birthdayEntryRemoved(entry.name));
        Navigator.of(context).pop(true);
      case Err(:final failure):
        setState(() => _busy = false);
        context.showFailure(failure);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final thisYear = ref.watch(nowProvider).year;
    final isEdit = widget.entry != null;
    final dayOk = isBirthdayDay(_month, _day);
    final yearOk = _typedYear(thisYear) != -1;

    return Padding(
      padding: EdgeInsets.only(
        left: Tokens.space4,
        right: Tokens.space4,
        bottom: MediaQuery.viewInsetsOf(context).bottom + Tokens.space4,
      ),
      child: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                const Icon(Icons.cake_outlined),
                const SizedBox(width: Tokens.space2),
                Expanded(
                  child: Semantics(
                    header: true,
                    child: Text(
                      isEdit
                          ? l10n.birthdayEntryEditTitle
                          : l10n.birthdayListAdd,
                      style: theme.textTheme.titleLarge,
                    ),
                  ),
                ),
                if (isEdit)
                  IconButton(
                    key: const ValueKey('birthday-entry-delete'),
                    tooltip: l10n.delete,
                    icon: const Icon(Icons.delete_outline),
                    onPressed: _busy ? null : _delete,
                  ),
              ],
            ),
            const SizedBox(height: Tokens.space4),
            TextField(
              key: const ValueKey('birthday-entry-name'),
              controller: _name,
              autofocus: !isEdit && _name.text.isEmpty,
              maxLength: 80,
              textCapitalization: TextCapitalization.words,
              textInputAction: TextInputAction.next,
              decoration: InputDecoration(
                labelText: l10n.birthdayEntryName,
                border: const OutlineInputBorder(),
                counterText: '',
                errorText: _submitted && _name.text.trim().isEmpty
                    ? l10n.birthdayEntryNameRequired
                    : null,
              ),
              onChanged: (_) {
                if (_submitted) setState(() {});
              },
            ),
            const SizedBox(height: Tokens.space4),
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  flex: 2,
                  child: DropdownButtonFormField<int>(
                    key: const ValueKey('birthday-entry-day'),
                    initialValue: _day,
                    isExpanded: true,
                    decoration: InputDecoration(
                      labelText: l10n.birthdayEntryDay,
                      border: const OutlineInputBorder(),
                      errorText: dayOk ? null : l10n.birthdayEntryDayInvalid,
                      errorMaxLines: 3,
                    ),
                    items: [
                      for (var d = 1; d <= 31; d++)
                        DropdownMenuItem(value: d, child: Text('$d')),
                    ],
                    onChanged: (d) => setState(() => _day = d ?? _day),
                  ),
                ),
                const SizedBox(width: Tokens.space2),
                Expanded(
                  flex: 3,
                  child: DropdownButtonFormField<int>(
                    key: const ValueKey('birthday-entry-month'),
                    initialValue: _month,
                    isExpanded: true,
                    decoration: InputDecoration(
                      labelText: l10n.birthdayEntryMonth,
                      border: const OutlineInputBorder(),
                    ),
                    items: [
                      for (var m = 1; m <= 12; m++)
                        DropdownMenuItem(
                          value: m,
                          child: Text(
                            context.monthName(m),
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                    ],
                    onChanged: (m) => setState(() => _month = m ?? _month),
                  ),
                ),
              ],
            ),
            const SizedBox(height: Tokens.space4),
            TextField(
              key: const ValueKey('birthday-entry-year'),
              controller: _year,
              keyboardType: TextInputType.number,
              inputFormatters: [
                FilteringTextInputFormatter.digitsOnly,
                LengthLimitingTextInputFormatter(4),
              ],
              textInputAction: TextInputAction.done,
              decoration: InputDecoration(
                labelText: l10n.birthdayEntryYear,
                helperText: l10n.birthdayEntryYearHelp,
                helperMaxLines: 3,
                border: const OutlineInputBorder(),
                errorText: _submitted && !yearOk
                    ? l10n.birthdayEntryYearInvalid
                    : null,
              ),
              onChanged: (_) {
                if (_submitted) setState(() {});
              },
              onSubmitted: (_) => unawaited(_save()),
            ),
            const SizedBox(height: Tokens.space4),
            // Null is "as the family set it" (rituals.countdown_birthday_list).
            DropdownButtonFormField<String>(
              key: const ValueKey('birthday-entry-countdown'),
              initialValue: switch (_countdown) {
                null => 'default',
                true => 'on',
                false => 'off',
              },
              isExpanded: true,
              decoration: InputDecoration(
                labelText: l10n.birthdayEntryCountdown,
                border: const OutlineInputBorder(),
              ),
              items: [
                DropdownMenuItem(
                  value: 'default',
                  child: Text(l10n.birthdayEntryCountdownDefault),
                ),
                DropdownMenuItem(
                  value: 'on',
                  child: Text(l10n.birthdayEntryCountdownOn),
                ),
                DropdownMenuItem(
                  value: 'off',
                  child: Text(l10n.birthdayEntryCountdownOff),
                ),
              ],
              onChanged: (v) => setState(
                () => _countdown = switch (v) {
                  'on' => true,
                  'off' => false,
                  _ => null,
                },
              ),
            ),
            const SizedBox(height: Tokens.space6),
            FilledButton(
              key: const ValueKey('birthday-entry-save'),
              onPressed: _busy || !dayOk ? null : _save,
              child: Text(l10n.save),
            ),
          ],
        ),
      ),
    );
  }
}
