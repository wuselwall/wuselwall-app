import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:wuselwall/app/theme/tokens.dart';
import 'package:wuselwall/app/theme/ww_colors.dart';
import 'package:wuselwall/core/l10n/l10n.dart';
import 'package:wuselwall/core/ui/async_value_view.dart';
import 'package:wuselwall/core/ui/content_width.dart';
import 'package:wuselwall/features/birthdays/application/birthday_list_providers.dart';
import 'package:wuselwall/features/birthdays/domain/birthday_entry.dart';
import 'package:wuselwall/features/birthdays/ui/birthday_entry_sheet.dart';
import 'package:wuselwall/features/board/application/board_providers.dart';
import 'package:wuselwall/features/board/ui/board_format.dart';

/// Einstellungen → Familie → *Geburtstagsliste* (specs/27 "The birthday list"): the
/// birthdays of people outside the household, the next one first. An adult adds,
/// changes and removes; a child and the wall with nobody acting only read.
class BirthdayListPage extends ConsumerWidget {
  const BirthdayListPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final canEdit = ref.watch(canEditBirthdayListProvider);
    final now = ref.watch(nowProvider);
    final today = DateTime(now.year, now.month, now.day);
    return Scaffold(
      appBar: AppBar(title: Text(l10n.birthdayListTitle)),
      floatingActionButton: canEdit
          ? FloatingActionButton.extended(
              key: const ValueKey('birthday-list-add'),
              onPressed: () => unawaited(showBirthdayEntrySheet(context)),
              icon: const Icon(Icons.add),
              label: Text(l10n.birthdayListAdd),
            )
          : null,
      body: ContentWidth(
        child: AsyncValueView(
          value: ref.watch(birthdayListProvider),
          onRetry: () => ref.invalidate(birthdayListProvider),
          data: (entries) {
            if (entries.isEmpty) {
              return Center(
                child: Padding(
                  padding: const EdgeInsets.all(Tokens.space6),
                  child: Text(
                    l10n.birthdayListEmpty,
                    textAlign: TextAlign.center,
                    style: Theme.of(context).textTheme.bodyLarge
                        ?.copyWith(color: context.ww.ink2),
                  ),
                ),
              );
            }
            // The next birthday first, as a person reads such a list.
            final sorted = [...entries]
              ..sort((a, b) {
                final byDay = a.nextFrom(today).compareTo(b.nextFrom(today));
                return byDay != 0
                    ? byDay
                    : a.name.toLowerCase().compareTo(b.name.toLowerCase());
              });
            return ListView.builder(
              // The button's height stays free under the last row.
              padding: const EdgeInsets.only(bottom: 96),
              itemCount: sorted.length,
              itemBuilder: (context, i) =>
                  _EntryTile(entry: sorted[i], today: today, canEdit: canEdit),
            );
          },
        ),
      ),
    );
  }
}

class _EntryTile extends StatelessWidget {
  const _EntryTile({
    required this.entry,
    required this.today,
    required this.canEdit,
  });

  final BirthdayEntry entry;
  final DateTime today;
  final bool canEdit;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final next = entry.nextFrom(today);
    final age = entry.ageIn(next.year);
    return ListTile(
      key: ValueKey('birthday-entry-${entry.id}'),
      leading: const Icon(Icons.cake_outlined),
      title: Text(entry.name),
      subtitle: Text(
        [
          // The entry's own day: a 29 February stays one, whatever this year has.
          context.dayMonthLong(DateTime(2000, entry.month, entry.day)),
          if (age != null) l10n.birthdayEntryTurns(age),
        ].join(' · '),
      ),
      trailing: canEdit ? const Icon(Icons.chevron_right) : null,
      onTap: canEdit
          ? () => unawaited(showBirthdayEntrySheet(context, entry: entry))
          : null,
    );
  }
}
