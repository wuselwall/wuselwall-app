import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:wuselwall/app/modules.dart';
import 'package:wuselwall/core/l10n/l10n.dart';
import 'package:wuselwall/core/modules/family_module.dart';
import 'package:wuselwall/features/today/domain/getting_started.dart';
import 'package:wuselwall/features/today/domain/notice.dart';

// The places where modules add to the adult Today tab (ADR-024). Today reads them with
// `ref.slot(...)` and names no module; a module that is off adds nothing. The slots sit
// where the page interleaves its own parts with the modules': the notices, then
// [todayAlertSlot], the getting-started card and the Ferien's Wusel, then
// [todayCardSlot], the birthday card, [todayMomentSlot], then the agenda (the
// appointments, [todayAgendaSlot], [todaySummarySlot]).

/// A card that tells whoever is here what waits for them, under the notices and above
/// the getting-started card: the chores and wishes a guardian has to decide.
const todayAlertSlot = ModuleSlot<Widget>('today.alert');

/// A card after the getting-started card and the Ferien's Wusel, before the birthday
/// card: the next trip. It draws nothing on a day it has nothing for.
const todayCardSlot = ModuleSlot<Widget>('today.card');

/// A card after the birthday card (core), before the agenda: the family's moments of the
/// day (the look-back, the table question, a countdown, a wish). It draws nothing on a
/// day it has nothing for.
const todayMomentSlot = ModuleSlot<Widget>('today.moment');

/// Where a step of the getting-started card leads when it is a module's page
/// ([StartItem.module]): the step and the page's route. A module step that no enabled
/// module leads to is not shown.
typedef TodayStartStep = ({StartItem item, String route});

const todayStartStepSlot = ModuleSlot<TodayStartStep>('today.start_step');

/// One block of the agenda: a heading and its rows, in one card.
class TodayBlock {
  const TodayBlock({required this.title, required this.rows});

  final String Function(AppLocalizations l10n) title;

  /// Never empty: a module with nothing to show gives no block.
  final List<Widget> rows;
}

/// What a module adds to today's agenda after the appointments: today's chores, the warm
/// meals. Called inside the agenda's provider with its [ref], so whatever the part
/// watches reloads the agenda; [today] is the day, [actor] the acting profile (null for
/// nobody). Null when the module has nothing today.
typedef TodayAgendaPart = Future<TodayBlock?> Function(
  Ref ref,
  DateTime today,
  String? actor,
);

const todayAgendaSlot = ModuleSlot<TodayAgendaPart>('today.agenda');

/// A block under the agenda that a module knows without loading anything: the open
/// items on the list. Called inside a provider with its [ref]; null for nothing.
typedef TodaySummaryPart = TodayBlock? Function(Ref ref);

const todaySummarySlot = ModuleSlot<TodaySummaryPart>('today.summary');

/// What a module drops when Today is pulled down: its sources of the agenda and its
/// cards. Called once the agenda is invalidated; the refresh waits for the future it
/// returns together with the agenda (a sync with the server, say).
typedef TodayRefresh = Future<void> Function(ProviderContainer container);

const todayRefreshSlot = ModuleSlot<TodayRefresh>('today.refresh');

/// How a notice looks: its icon, what it says, and the link to where the household can
/// act on it.
typedef TodayNoticeLook = ({
  IconData icon,
  String text,
  String linkLabel,
  VoidCallback onLink,
});

/// Builds a notice's look in the card's build.
typedef TodayNoticeLookOf = TodayNoticeLook Function(
  BuildContext context,
  WidgetRef ref,
  AppNotice notice,
);

/// A module's kind of notice (the shopping trip another adult started) and how it looks.
/// A notice of a kind no core part and no module on shows is not shown, as a kind the
/// app does not know.
typedef TodayNoticeKind = ({NoticeKind kind, TodayNoticeLookOf look});

const todayNoticeSlot = ModuleSlot<TodayNoticeKind>('today.notice');

/// The summary blocks of the modules that are on, in order.
final todaySummaryProvider = Provider.autoDispose<List<TodayBlock>>(
  (ref) => [for (final part in ref.slot(todaySummarySlot)) ?part(ref)],
);
