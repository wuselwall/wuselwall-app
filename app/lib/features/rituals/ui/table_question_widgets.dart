import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:wuselwall/app/theme/palette.dart';
import 'package:wuselwall/app/theme/tokens.dart';
import 'package:wuselwall/app/theme/ui_register.dart';
import 'package:wuselwall/app/theme/ww_colors.dart';
import 'package:wuselwall/core/error/result.dart';
import 'package:wuselwall/core/l10n/l10n.dart';
import 'package:wuselwall/core/ui/motion.dart';
import 'package:wuselwall/core/ui/snackbars.dart';
import 'package:wuselwall/features/birthdays/domain/birthday_dates.dart';
import 'package:wuselwall/features/board/ui/board_grid.dart';
import 'package:wuselwall/features/identity/application/acting_profile.dart';
import 'package:wuselwall/features/identity/application/device_providers.dart';
import 'package:wuselwall/features/identity/domain/models.dart';
import 'package:wuselwall/features/rituals/application/ritual_providers.dart';
import 'package:wuselwall/features/rituals/data/rituals_repository.dart';
import 'package:wuselwall/features/rituals/domain/table_question.dart';
import 'package:wuselwall/features/wusel/application/wusel_settings.dart';

/// One question of this moment on this device, with its window and age group.
typedef _Current = ({TableQuestion question, int window, int track});

/// The questions of this moment for this device: one, or one per age group when the
/// children are far apart (specs/27).
List<_Current> _current(BuildContext context, WidgetRef ref) {
  final lang = Localizations.localeOf(context).languageCode;
  final moment = ref.watch(tableMomentProvider(lang));
  if (moment == null) return const [];
  final skips = ref.watch(tableSkipProvider);
  return [
    for (final (:question, :track) in tableMomentQuestions(
      moment,
      skip: (track) => skips[(moment.window, track)] ?? 0,
    ))
      (question: question, window: moment.window, track: track),
  ];
}

/// The question for the child at this device: the one of their age group, or the first.
_Current? _forActingChild(
  BuildContext context,
  WidgetRef ref,
  List<_Current> questions,
) {
  if (questions.length < 2) return questions.firstOrNull;
  final lang = Localizations.localeOf(context).languageCode;
  final moment = ref.watch(tableMomentProvider(lang));
  final acting = ref.watch(actingProfileProvider);
  final birthday = ref
      .watch(membersProvider)
      .value
      ?.where((m) => m.id == acting)
      .firstOrNull
      ?.birthday;
  if (moment == null || birthday == null) return questions.first;
  final age = ageOn(
    birthday,
    ref.watch(ritualTodayProvider),
  ).clamp(tableQuestionYoungest, tableQuestionOldest);
  return questions
          .where((q) => moment.tracks[q.track].ages.oldest >= age)
          .firstOrNull ??
      questions.last;
}

String? _author(WidgetRef ref, TableQuestion q) {
  if (q.authorId == null) return null;
  return ref
      .watch(membersProvider)
      .value
      ?.where((m) => m.id == q.authorId)
      .firstOrNull
      ?.displayName;
}

/// The size of the wall's question: 34 (specs/27), smaller only when the question would
/// not fit three lines of [width] at that size, as a long question of the family's own
/// might; past the smallest size it ends in an ellipsis.
@visibleForTesting
double boardQuestionSize(
  String text, {
  required double width,
  required TextStyle Function(double size) style,
  TextScaler textScaler = TextScaler.noScaling,
  TextDirection textDirection = TextDirection.ltr,
}) => boardQuestionFit(
  TextSpan(text: text),
  width: width,
  style: style,
  textScaler: textScaler,
  textDirection: textDirection,
).size;

/// The wall's sizes for one question, and for one of two side by side, which have half
/// the width and go smaller rather than end in an ellipsis.
const boardQuestionSizes = [34.0, 30.0, 26.0, 24.0];
const boardQuestionSizesHalf = [34.0, 30.0, 26.0, 24.0, 20.0, 18.0];

/// The size and lines of the wall's question so that it fits [maxHeight] as well as
/// [width]: 34 on one line, else down to 24 on as many lines as the height holds. The
/// header keeps its height through the meal, so the rows under it never move
/// (specs/27 "Where"). [text]'s spans take [style] at each size.
({double size, int lines}) boardQuestionFit(
  TextSpan text, {
  required double width,
  required TextStyle Function(double size) style,
  double maxHeight = double.infinity,
  TextScaler textScaler = TextScaler.noScaling,
  TextDirection textDirection = TextDirection.ltr,
  List<double> sizes = boardQuestionSizes,
}) {
  for (final size in sizes) {
    final lineHeight = textScaler.scale(size * 1.15);
    final lines = maxHeight.isFinite
        ? math.min(3, (maxHeight / lineHeight).floor())
        : 3;
    if (lines < 1) continue;
    final painter = TextPainter(
      text: TextSpan(style: style(size), children: [text]),
      textDirection: textDirection,
      textScaler: textScaler,
      maxLines: lines,
    )..layout(maxWidth: width);
    final fits = !painter.didExceedMaxLines;
    painter.dispose();
    if (fits) return (size: size, lines: lines);
  }
  final last = sizes.last;
  return (
    size: last,
    lines: maxHeight.isFinite
        ? math.max(1, (maxHeight / textScaler.scale(last * 1.15)).floor())
        : 3,
  );
}

/// The height the header gives the question card's text: the header's 72 px less the
/// card's padding, growing with the text scale as the header does.
double _boardQuestionHeight(BuildContext context) =>
    MediaQuery.textScalerOf(context).scale(64);

/// The wall's Tischfrage, in the header's middle during the meal (specs/27): the
/// question is large, "Andere Frage" is a full 56 px target, and a riddle's answer opens
/// below the question rather than beside it, so it never pushes the header apart. The
/// corner Wusel of the header is the one that holds it (specs/25: one Wusel per screen).
/// The week stays on screen.
class BoardTableQuestion extends ConsumerStatefulWidget {
  const BoardTableQuestion({this.index = 0, this.half = false, super.key});

  /// Which of this moment's questions: the second belongs to the older children.
  final int index;

  /// Beside another question, so with half the width.
  final bool half;

  @override
  ConsumerState<BoardTableQuestion> createState() => _BoardTableQuestionState();
}

class _BoardTableQuestionState extends ConsumerState<BoardTableQuestion> {
  /// The question whose answer is open; another question starts closed.
  String? _answerOf;

  @override
  Widget build(BuildContext context) {
    final current = _current(context, ref).elementAtOrNull(widget.index);
    if (current == null) return const SizedBox.shrink();
    final l10n = context.l10n;
    final q = current.question;
    final ink = Theme.of(context).colorScheme.onSurface;
    final author = _author(ref, q);
    final shown = _answerOf == q.key && q.answer != null;
    final ink2 = context.ww.ink2;
    final spans = TextSpan(
      children: [
        TextSpan(text: shown ? q.answer! : q.text),
        if (author != null && !shown)
          TextSpan(
            text: ' · ${l10n.tableQuestionFrom(author)}',
            style: TextStyle(fontWeight: FontWeight.w600, color: ink2),
          ),
      ],
    );
    final height = _boardQuestionHeight(context);
    // A fixed height answers the header's intrinsic-height question without asking
    // the LayoutBuilder inside, which measures the real width for the fit.
    return SizedBox(
      height: height + 8,
      child: LayoutBuilder(
        builder: (context, c) =>
            _card(context, current, spans, shown, ink, c, height),
      ),
    );
  }

  Widget _card(
    BuildContext context,
    _Current current,
    TextSpan spans,
    bool shown,
    Color ink,
    BoxConstraints c,
    double height,
  ) {
    final l10n = context.l10n;
    final q = current.question;
    final buttons = q.answer == null ? 1 : 2;
    final fit = boardQuestionFit(
      spans,
      width: math.max(0, c.maxWidth - 24 - 56.0 * buttons),
      maxHeight: height,
      sizes: widget.half ? boardQuestionSizesHalf : boardQuestionSizes,
      // Measured as it is painted: on the inherited style (the kiosk's letter
      // spacing), not on bare boardUi.
      style: (size) =>
          DefaultTextStyle.of(context).style
              .merge(boardUi(size, weight: FontWeight.w700)),
      textScaler: MediaQuery.textScalerOf(context),
      textDirection: Directionality.of(context),
    );
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
      decoration: BoxDecoration(
        color: Theme.of(context).colorScheme.surfaceContainerLow
            .withValues(alpha: 0.94),
        borderRadius: BorderRadius.circular(14),
      ),
      child: Row(
        children: [
          Expanded(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // One text, so it is fitted as one: the question, or its answer
                // while that is open, and who asked. The card never grows taller
                // than the header (specs/27 "Where").
                Semantics(
                  label: l10n.tableQuestionTitle,
                  child: Text.rich(
                    spans,
                    key: ValueKey(
                      shown ? 'board-table-answer' : 'board-table-question',
                    ),
                    style: boardUi(
                      fit.size,
                      weight: FontWeight.w700,
                      color: ink,
                    ),
                    maxLines: fit.lines,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
              ],
            ),
          ),
          if (q.answer != null)
            IconButton(
              tooltip: l10n.tableQuestionAnswer,
              constraints: const BoxConstraints.tightFor(width: 56, height: 56),
              iconSize: 30,
              isSelected: shown,
              icon: const Icon(Icons.lightbulb_outline),
              selectedIcon: const Icon(Icons.lightbulb),
              onPressed: () => setState(() => _answerOf = shown ? null : q.key),
            ),
          IconButton(
            tooltip: l10n.tableQuestionNext,
            constraints: const BoxConstraints.tightFor(width: 56, height: 56),
            iconSize: 30,
            icon: const Icon(Icons.refresh_rounded),
            onPressed: () => ref
                .read(tableSkipProvider.notifier)
                .next(current.window, current.track),
          ),
        ],
      ),
    );
  }
}

/// The wall's questions of this moment: one, or two side by side when the children are
/// far apart (specs/27).
class BoardTableQuestions extends ConsumerWidget {
  const BoardTableQuestions({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final count = _current(context, ref).length;
    if (count < 2) return const Center(child: BoardTableQuestion());
    return Row(
      spacing: Tokens.space2,
      children: [
        for (var i = 0; i < count; i++)
          Expanded(
            child: Center(child: BoardTableQuestion(index: i, half: true)),
          ),
      ],
    );
  }
}

/// The Tischfrage as a card, for the kid tablet and Today.
class TableQuestionCard extends ConsumerWidget {
  const TableQuestionCard({this.kid = false, super.key});

  final bool kid;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final questions = _current(context, ref);
    // A child sees the question of their own age; Today shows each age group's.
    if (kid) {
      final own = _forActingChild(context, ref, questions);
      return own == null
          ? const SizedBox.shrink()
          : _question(context, ref, own);
    }
    // Put away on Today until the next meal; local to this device (specs/27).
    if (questions.isEmpty ||
        ref.watch(tableDismissProvider).contains(questions.first.window)) {
      return const SizedBox.shrink();
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [for (final q in questions) _question(context, ref, q)],
    );
  }

  Widget _question(BuildContext context, WidgetRef ref, _Current current) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final q = current.question;
    final author = _author(ref, q);
    final band = context.ww.band(AppModule.meals);
    final decoration = BoxDecoration(
      color: band,
      borderRadius: BorderRadius.circular(kid ? 22 : 12),
      border: Border.all(color: context.ww.line),
    );
    final full = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Expanded(
              child: Text(
                l10n.tableQuestionTitle,
                style: theme.textTheme.labelLarge?.copyWith(
                  color: context.ww.ink2,
                ),
              ),
            ),
            if (!kid)
              IconButton(
                key: const ValueKey('table-question-dismiss'),
                tooltip: l10n.tableQuestionDismiss,
                visualDensity: VisualDensity.compact,
                icon: const Icon(Icons.close),
                onPressed: () => ref
                    .read(tableDismissProvider.notifier)
                    .dismiss(current.window),
              ),
          ],
        ),
        const SizedBox(height: Tokens.space2),
        Text(
          q.text,
          style:
              (kid ? theme.textTheme.headlineSmall : theme.textTheme.titleLarge)
                  ?.copyWith(fontWeight: FontWeight.w800),
        ),
        if (author != null)
          Text(
            l10n.tableQuestionFrom(author),
            style: theme.textTheme.bodyMedium,
          ),
        const SizedBox(height: Tokens.space2),
        Wrap(
          spacing: Tokens.space2,
          runSpacing: Tokens.space2,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            OutlinedButton.icon(
              icon: const Icon(Icons.refresh_rounded),
              label: Text(l10n.tableQuestionNext),
              onPressed: () => ref
                  .read(tableSkipProvider.notifier)
                  .next(current.window, current.track),
            ),
            if (q.answer != null) _AnswerButton(answer: q.answer!),
            // Anyone may add a question of their own, children too.
            TextButton(
              onPressed: () => unawaited(openFamilyQuestions(context)),
              child: Text(
                kid ? l10n.tableQuestionAdd : l10n.tableQuestionsManage,
              ),
            ),
            // Hiding a bundled question is a guardian's (api.table_question_hide).
            if (!kid && !q.isOwn && _isGuardian(ref))
              TextButton(
                onPressed: () => unawaited(_hide(context, ref, q)),
                child: Text(l10n.tableQuestionHide),
              ),
          ],
        ),
      ],
    );
    return Padding(
      // On Today the card above already ends with 12 px, the gap between all of
      // Today's cards; 12 below keeps that to the next one.
      padding: EdgeInsets.only(
        top: kid ? Tokens.space3 : 0,
        bottom: kid ? 0 : Tokens.space3,
      ),
      // On the kid home the question is a slim line until tapped, so the child's
      // chores stay in view (decided 2026-10-26).
      child: kid
          ? _KidQuestion(
              key: ValueKey(q.key),
              decoration: decoration,
              title: l10n.tableQuestionTitle,
              question: q.text,
              full: full,
            )
          : Container(
              padding: const EdgeInsets.all(Tokens.space4),
              decoration: decoration,
              child: full,
            ),
    );
  }

  Future<void> _hide(
    BuildContext context,
    WidgetRef ref,
    TableQuestion q,
  ) async {
    final container = ProviderScope.containerOf(context);
    final result = await container
        .read(ritualsRepositoryProvider)
        .hideQuestion(actor: container.read(actingProfileProvider), key: q.key);
    container.invalidate(familyQuestionsProvider);
    if (!context.mounted) return;
    if (result case Err(:final failure)) context.showFailure(failure);
  }
}

/// A riddle's answer, behind a tap.
class _AnswerButton extends StatefulWidget {
  const _AnswerButton({required this.answer});

  final String answer;

  @override
  State<_AnswerButton> createState() => _AnswerButtonState();
}

class _AnswerButtonState extends State<_AnswerButton> {
  bool _shown = false;

  @override
  Widget build(BuildContext context) => TextButton(
    onPressed: () => setState(() => _shown = !_shown),
    child: Text(
      _shown ? widget.answer : context.l10n.tableQuestionAnswer,
      style: Theme.of(context).textTheme.titleMedium,
    ),
  );
}

/// Opens the family's own questions: from the table question's card, and from the
/// household settings' Rituale.
Future<void> openFamilyQuestions(BuildContext context) => Navigator.of(context)
    .push(MaterialPageRoute<void>(builder: (_) => const FamilyQuestionsPage()));

/// The way to the family's own questions under Einstellungen → Rituale, at any time of
/// day. Not on the wall, which writes no questions, nor against a server without them.
class FamilyQuestionsTile extends ConsumerWidget {
  const FamilyQuestionsTile({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    if (!ref.watch(lighterDaySupportedProvider) ||
        ref.watch(uiRegisterProvider) == UiRegister.kiosk) {
      return const SizedBox.shrink();
    }
    final l10n = context.l10n;
    return ListTile(
      key: const ValueKey('family-questions'),
      contentPadding: EdgeInsets.zero,
      leading: const Icon(Icons.forum_outlined),
      title: Text(l10n.tableQuestionsManage),
      subtitle: Text(l10n.tableQuestionAddHint),
      trailing: const Icon(Icons.chevron_right),
      onTap: () => unawaited(openFamilyQuestions(context)),
    );
  }
}

/// The family's own questions and the bundled ones it hid (specs/27). Anyone adds
/// one; the author or a guardian removes it; a guardian shows a hidden one again.
class FamilyQuestionsPage extends ConsumerStatefulWidget {
  const FamilyQuestionsPage({super.key});

  @override
  ConsumerState<FamilyQuestionsPage> createState() =>
      _FamilyQuestionsPageState();
}

class _FamilyQuestionsPageState extends ConsumerState<FamilyQuestionsPage> {
  final _text = TextEditingController();
  bool _busy = false;

  @override
  void dispose() {
    _text.dispose();
    super.dispose();
  }

  Future<void> _run(Future<Result<void>> Function() call) async {
    final container = ProviderScope.containerOf(context);
    setState(() => _busy = true);
    final result = await call();
    container.invalidate(familyQuestionsProvider);
    if (!mounted) return;
    setState(() => _busy = false);
    if (result case Err(:final failure)) context.showFailure(failure);
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final repo = ref.read(ritualsRepositoryProvider);
    final actor = ref.watch(actingProfileProvider);
    final rows = ref.watch(familyQuestionsProvider).value ?? const [];
    final names = {
      for (final m in ref.watch(membersProvider).value ?? const <Member>[])
        m.id: m.displayName,
    };
    final lang = Localizations.localeOf(context).languageCode;
    final bundled = {
      for (final q
          in ref.watch(bundledDeckProvider(lang)).value ??
              const <TableQuestion>[])
        q.key: q.text,
    };
    final guardian = _isGuardian(ref);
    final own = [
      for (final q in rows)
        if (q.text != null) q,
    ];
    // Showing a hidden question again is a guardian's, like hiding it.
    final hidden = [
      if (guardian)
        for (final q in rows)
          if (q.hiddenKey != null) q,
    ];
    return Scaffold(
      appBar: AppBar(title: Text(l10n.tableQuestionsManage)),
      body: ListView(
        padding: const EdgeInsets.all(Tokens.space4),
        children: [
          TextField(
            key: const ValueKey('own-question'),
            controller: _text,
            maxLength: 200,
            textCapitalization: TextCapitalization.sentences,
            // The field names what goes in; the button below says what it does.
            decoration: InputDecoration(
              labelText: l10n.tableQuestionOwnLabel,
              hintText: l10n.tableQuestionAddHint,
            ),
            onChanged: (_) => setState(() {}),
          ),
          Align(
            alignment: AlignmentDirectional.centerEnd,
            child: FilledButton(
              onPressed: _busy || _text.text.trim().isEmpty
                  ? null
                  : () async {
                      final text = _text.text;
                      _text.clear();
                      await _run(
                        () => repo.addQuestion(actor: actor, text: text),
                      );
                    },
              child: Text(l10n.tableQuestionAdd),
            ),
          ),
          const SizedBox(height: Tokens.space4),
          for (final q in own)
            ListTile(
              title: Text(q.text!),
              subtitle: q.createdBy == null || names[q.createdBy] == null
                  ? null
                  : Text(l10n.tableQuestionFrom(names[q.createdBy]!)),
              // The author or a guardian removes a question (api.table_question_remove).
              trailing: guardian || (actor != null && q.createdBy == actor)
                  ? IconButton(
                      tooltip: l10n.tableQuestionRemove,
                      icon: const Icon(Icons.delete_outline),
                      onPressed: _busy
                          ? null
                          : () => _run(
                              () => repo.removeQuestion(actor: actor, id: q.id),
                            ),
                    )
                  : null,
            ),
          if (hidden.isNotEmpty) ...[
            const Divider(),
            Text(
              l10n.tableQuestionsHidden,
              style: Theme.of(context).textTheme.titleSmall,
            ),
            for (final q in hidden)
              ListTile(
                title: Text(bundled[q.hiddenKey] ?? q.hiddenKey!),
                trailing: TextButton(
                  onPressed: _busy
                      ? null
                      : () => _run(
                          () => repo.hideQuestion(
                            actor: actor,
                            key: q.hiddenKey!,
                            hidden: false,
                          ),
                        ),
                  child: Text(l10n.tableQuestionShowAgain),
                ),
              ),
          ],
        ],
      ),
    );
  }
}

/// Whether the person at the device is a guardian.
bool _isGuardian(WidgetRef ref) {
  final acting = ref.watch(actingProfileProvider);
  return ref
          .watch(membersProvider)
          .value
          ?.where((m) => m.id == acting)
          .firstOrNull
          ?.isGuardian ??
      false;
}

/// The Tischfrage on the kid home: the question in two lines, opened by a tap to
/// the full card with its buttons.
class _KidQuestion extends StatefulWidget {
  const _KidQuestion({
    required this.decoration,
    required this.title,
    required this.question,
    required this.full,
    super.key,
  });

  final BoxDecoration decoration;
  final String title;
  final String question;
  final Widget full;

  @override
  State<_KidQuestion> createState() => _KidQuestionState();
}

class _KidQuestionState extends State<_KidQuestion> {
  bool _open = false;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final Widget content = _open
        ? Padding(
            padding: const EdgeInsets.all(Tokens.space4),
            child: widget.full,
          )
        : Semantics(
            button: true,
            expanded: false,
            child: InkWell(
              borderRadius: BorderRadius.circular(22),
              onTap: () => setState(() => _open = true),
              child: Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: Tokens.space4,
                  vertical: Tokens.space3,
                ),
                child: Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            widget.title,
                            style: theme.textTheme.labelLarge?.copyWith(
                              color: context.ww.ink2,
                            ),
                          ),
                          Text(
                            widget.question,
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style: theme.textTheme.titleMedium?.copyWith(
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: Tokens.space2),
                    const Icon(Icons.expand_more_rounded),
                  ],
                ),
              ),
            ),
          );
    return Container(
      decoration: widget.decoration,
      child: motionAllowed(context)
          ? AnimatedSize(
              duration: Tokens.motionEmphasised,
              curve: Curves.easeOutCubic,
              alignment: Alignment.topCenter,
              child: content,
            )
          : content,
    );
  }
}
