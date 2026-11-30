import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:wuselwall/app/modules.dart';
import 'package:wuselwall/app/router.dart';
import 'package:wuselwall/app/theme/tokens.dart';
import 'package:wuselwall/core/error/result.dart';
import 'package:wuselwall/core/l10n/l10n.dart';
import 'package:wuselwall/core/server/server_providers.dart';
import 'package:wuselwall/core/ui/content_width.dart';
import 'package:wuselwall/core/ui/snackbars.dart';
import 'package:wuselwall/core/ui/titled_section.dart';
import 'package:wuselwall/features/board/ui/board_format.dart';
import 'package:wuselwall/features/identity/application/acting_profile.dart';
import 'package:wuselwall/features/region/application/holiday_import_providers.dart';
import 'package:wuselwall/features/region/application/holiday_providers.dart';
import 'package:wuselwall/features/region/application/holiday_slots.dart';
import 'package:wuselwall/features/region/data/holidays_repository.dart';
import 'package:wuselwall/features/region/domain/holiday_models.dart';
import 'package:wuselwall/features/region/ui/holiday_import_sheet.dart';
import 'package:wuselwall/features/settings/application/household_settings_providers.dart';

/// One school's holidays, where the Stundenplan's page shows them: the school's id and its
/// region for the import.
typedef HolidaySchoolScope = ({String id, String? region});

/// Ferien and free days of the family (specs/15 "Holidays"), under Einstellungen →
/// Kalender & Schule. Core (ADR-024): the family enters, changes, removes and imports them
/// whatever is switched off. A holiday is the whole family's, or one school's where a
/// module offers schools ([holidaySchoolsSlot]). Guardian only; the server refuses anyone
/// else.
class HolidaysPage extends ConsumerWidget {
  const HolidaysPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    return Scaffold(
      appBar: AppBar(
        title: Text(l10n.schoolHolidays),
        leading: BackButton(
          onPressed: () => context.go(Routes.settingsCalendar),
        ),
        actions: const [_AddHoliday(school: null)],
      ),
      body: const ContentWidth(
        child: _HolidayList(school: null, padding: EdgeInsets.all(16)),
      ),
    );
  }
}

/// The holidays of one [school] as a block of the Stundenplan's page: the household's and
/// that school's, a new one for that school, the import with the school's region.
class HolidaysSection extends StatelessWidget {
  const HolidaysSection({required this.school, super.key});

  final HolidaySchoolScope school;

  @override
  Widget build(BuildContext context) => TitledSection(
    title: context.l10n.schoolHolidays,
    action: _AddHoliday(school: school),
    children: [_HolidayList(school: school)],
  );
}

/// Cards sit on the page's 16 px edge (the default margin insets them) with a small gap.
const _cardMargin = EdgeInsets.only(bottom: Tokens.space2);

/// The schools a holiday can belong to, as the modules offer them; none without.
List<HolidaySchool> _schools(WidgetRef ref) => [
  for (final read in ref.slot(holidaySchoolsSlot)) ...read(ref),
];

class _AddHoliday extends ConsumerWidget {
  const _AddHoliday({required this.school});

  final HolidaySchoolScope? school;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final school = this.school;
    final schools = school == null ? _schools(ref) : const <HolidaySchool>[];
    return IconButton(
      tooltip: l10n.schoolAddHoliday,
      icon: const Icon(Icons.add),
      onPressed: () async {
        final h = await showDialog<HolidayRecord>(
          context: context,
          builder: (_) =>
              _HolidayDialog(schoolId: school?.id, schools: schools),
        );
        if (h == null || !context.mounted) return;
        await _write(
          context,
          ref,
          (actor) => ref
              .read(holidaysRepositoryProvider)
              .saveHoliday(actor: actor, holiday: h),
        );
      },
    );
  }
}

class _HolidayList extends ConsumerWidget {
  const _HolidayList({required this.school, this.padding});

  /// Null: every holiday of the household.
  final HolidaySchoolScope? school;

  /// Set when the list is the page: it scrolls then.
  final EdgeInsets? padding;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final school = this.school;
    final all =
        ref.watch(householdHolidaysProvider).value ?? const <HolidayRecord>[];
    final holidays = school == null
        ? all
        : all
              .where((h) => h.schoolId == null || h.schoolId == school.id)
              .toList();
    final schools = school == null ? _schools(ref) : const <HolidaySchool>[];
    final names = {for (final s in schools) s.id: s.name};

    // One school imports with its region; the household with the family's region, on a
    // server that imports for the whole household.
    final bool canImport;
    final String? region;
    if (school != null) {
      canImport = true;
      region = school.region;
    } else {
      canImport = ref.watch(serverSupportsProvider(featureHouseholdHolidays));
      final value = resolveSetting(
        ref.watch(householdSettingsProvider).value ?? const [],
        'household.region',
      )?.value;
      region = value is String && value.isNotEmpty ? value : null;
    }

    final children = [
      if (canImport) ...[
        OutlinedButton.icon(
          onPressed: region == null
              ? null
              : () => _importHolidays(context, ref, (
                  schoolId: school?.id,
                  region: region!,
                )),
          icon: const Icon(Icons.download_outlined),
          label: Text(l10n.regionImportAction),
        ),
        if (region == null)
          Padding(
            padding: const EdgeInsets.only(top: 8),
            child: Text(
              school == null
                  ? l10n.holidaysImportNeedsHouseholdRegion
                  : l10n.regionImportNeedsRegion,
            ),
          ),
        const SizedBox(height: 8),
      ],
      for (final h in holidays)
        Card(
          margin: _cardMargin,
          child: ListTile(
            title: Text(h.name),
            subtitle: Text(
              [
                '${context.dayMonth(h.startsOn)} – ${context.dayMonth(h.endsOn)}',
                if (h.isImported) l10n.regionImported,
                if (names[h.schoolId] case final name?)
                  l10n.schoolsUiSchoolOf(name),
              ].join(' · '),
            ),
            onTap: () async {
              final edited = await showDialog<HolidayRecord>(
                context: context,
                builder: (_) => _HolidayDialog(
                  schoolId: h.schoolId,
                  schools: schools,
                  holiday: h,
                ),
              );
              if (edited == null || !context.mounted) return;
              await _write(
                context,
                ref,
                (actor) => ref
                    .read(holidaysRepositoryProvider)
                    .saveHoliday(actor: actor, holiday: edited),
              );
            },
            trailing: IconButton(
              tooltip: l10n.delete,
              icon: const Icon(Icons.delete_outline),
              onPressed: () => unawaited(
                _write(
                  context,
                  ref,
                  (actor) => ref
                      .read(holidaysRepositoryProvider)
                      .deleteHoliday(actor: actor, id: h.id),
                ),
              ),
            ),
          ),
        ),
    ];
    final padding = this.padding;
    return padding == null
        ? Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: children,
          )
        : ListView(padding: padding, children: children);
  }
}

/// Runs [action] as the acting person; on success both readers of the holidays are read
/// again at once (the family's, and what the modules keep of them) and "Gespeichert" shows.
Future<void> _write(
  BuildContext context,
  WidgetRef ref,
  Future<Result<Object?>> Function(String? actor) action,
) async {
  final result = await action(ref.read(actingProfileProvider));
  if (!context.mounted) return;
  switch (result) {
    case Err(:final failure):
      context.showFailure(failure);
    case Ok():
      _refresh(ref);
      context.showMessage(context.l10n.schoolSaved);
  }
}

void _refresh(WidgetRef ref) {
  ref.invalidate(householdHolidaysProvider);
  final changed = ref.read(slotProvider(holidaysChangedSlot));
  for (final refresh in changed.cast<void Function(WidgetRef)>()) {
    refresh(ref);
  }
}

/// Opens the import sheet for [target]; a successful import refetches the holidays.
Future<void> _importHolidays(
  BuildContext context,
  WidgetRef ref,
  HolidayImportTarget target,
) async {
  final count = await showHolidayImportSheet(context, target);
  if (count == null || !context.mounted) return;
  context.showMessage(context.l10n.regionImportDone(count));
  _refresh(ref);
}

/// A new holiday, or [holiday] changed: its name and its first and last day. Where
/// [schools] are offered, also which school it is for, or the whole family; otherwise it
/// keeps [schoolId].
class _HolidayDialog extends StatefulWidget {
  const _HolidayDialog({
    required this.schoolId,
    required this.schools,
    this.holiday,
  });

  final String? schoolId;
  final List<HolidaySchool> schools;
  final HolidayRecord? holiday;

  @override
  State<_HolidayDialog> createState() => _HolidayDialogState();
}

class _HolidayDialogState extends State<_HolidayDialog> {
  late final _name = TextEditingController(text: widget.holiday?.name ?? '');
  late DateTime _from = widget.holiday?.startsOn ?? DateTime.now();
  late DateTime _to = widget.holiday?.endsOn ?? DateTime.now();
  late String? _schoolId = widget.schoolId;

  /// The choice of school shows when there is one to make, and never hides a school the
  /// holiday names that the list does not hold.
  bool get _choosesSchool =>
      widget.schools.isNotEmpty &&
      (widget.schoolId == null ||
          widget.schools.any((s) => s.id == widget.schoolId));

  @override
  void dispose() {
    _name.dispose();
    super.dispose();
  }

  Future<void> _date({required bool from}) async {
    final picked = await showDatePicker(
      context: context,
      initialDate: from ? _from : _to,
      firstDate: DateTime(2000),
      lastDate: DateTime(2100),
    );
    if (picked == null) return;
    setState(() {
      if (from) {
        _from = picked;
      } else {
        _to = picked;
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return AlertDialog(
      title: Text(l10n.schoolHolidayEdit),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          TextField(
            controller: _name,
            decoration: InputDecoration(labelText: l10n.schoolHolidayName),
          ),
          Row(
            children: [
              Expanded(
                child: TextButton(
                  onPressed: () => _date(from: true),
                  child: Text('${l10n.schoolFrom} ${context.dayMonth(_from)}'),
                ),
              ),
              Expanded(
                child: TextButton(
                  onPressed: () => _date(from: false),
                  child: Text('${l10n.schoolTo} ${context.dayMonth(_to)}'),
                ),
              ),
            ],
          ),
          if (_choosesSchool)
            DropdownButtonFormField<String?>(
              key: const ValueKey('holiday-school'),
              initialValue: _schoolId,
              decoration: InputDecoration(labelText: l10n.schoolSectionSchool),
              items: [
                DropdownMenuItem(child: Text(l10n.settingValueWholeFamily)),
                for (final s in widget.schools)
                  DropdownMenuItem(value: s.id, child: Text(s.name)),
              ],
              onChanged: (id) => setState(() => _schoolId = id),
            ),
        ],
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: Text(l10n.cancel),
        ),
        FilledButton(
          onPressed: () {
            final name = _name.text.trim();
            if (name.isEmpty) return;
            final holiday = widget.holiday;
            Navigator.of(context).pop(
              HolidayRecord(
                id: holiday?.id ?? '',
                schoolId: _schoolId,
                name: name,
                startsOn: _from,
                endsOn: _to.isBefore(_from) ? _from : _to,
                kind: holiday?.kind ?? 'holiday',
                source: holiday?.source ?? 'manual',
              ),
            );
          },
          child: Text(l10n.save),
        ),
      ],
    );
  }
}
