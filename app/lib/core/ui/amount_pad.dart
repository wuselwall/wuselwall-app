import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:wuselwall/app/theme/tokens.dart';
import 'package:wuselwall/core/l10n/l10n.dart';
import 'package:wuselwall/core/money/money.dart';

/// Asks for an amount of money with a number pad in a sheet from the bottom: digits, the
/// decimal separator of the screen's language and a key that takes the last one back.
/// No keyboard opens, so nothing but an amount can be typed, and the keys are large
/// enough for a child. The one way the app asks for money (specs/31).
///
/// [currency] is shown beside the amount; [initial] starts the pad with an amount;
/// [max] (at most [moneyMaxMinor]) is the most it takes, and [check] may refuse an amount
/// with a sentence of its own ("Du hast CHF 12."). Resolves to minor units, or null when
/// the sheet was closed without *Fertig*.
Future<int?> showAmountPad(
  BuildContext context, {
  required String currency,
  required String title,
  int? initial,
  int max = moneyMaxMinor,
  String? Function(int amount)? check,
  String? doneLabel,
}) => showModalBottomSheet<int>(
  context: context,
  isScrollControlled: true,
  useSafeArea: true,
  showDragHandle: true,
  builder: (sheet) => AmountPad(
    currency: currency,
    title: title,
    initial: initial,
    max: max,
    check: check,
    doneLabel: doneLabel,
    onDone: (amount) => Navigator.of(sheet).pop(amount),
  ),
);

/// The number pad of [showAmountPad], for a sheet or a test.
class AmountPad extends StatefulWidget {
  const AmountPad({
    required this.currency,
    required this.title,
    required this.onDone,
    this.initial,
    this.max = moneyMaxMinor,
    this.check,
    this.doneLabel,
    super.key,
  });

  final String currency;
  final String title;
  final int? initial;
  final int max;
  final String? Function(int amount)? check;
  final ValueChanged<int> onDone;
  final String? doneLabel;

  @override
  State<AmountPad> createState() => _AmountPadState();
}

class _AmountPadState extends State<AmountPad> {
  /// What was typed, as the pad shows it ("12,5").
  String _typed = '';
  bool _started = false;

  String get _locale => Localizations.localeOf(context).toLanguageTag();
  String get _separator => moneyDecimalSeparator(_locale);

  int? get _amount => _typed.isEmpty
      ? null
      : parseMoney(_typed, currency: widget.currency, locale: _locale);

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_started) return;
    _started = true;
    final initial = widget.initial;
    if (initial != null && initial > 0) {
      _typed = moneyInputText(
        initial,
        currency: widget.currency,
        locale: _locale,
      );
    }
  }

  /// Adds [key] when the amount stays one the pad can take: one separator, no more
  /// decimals than the currency has, no leading zeros, at most [AmountPad.max].
  void _press(String key) {
    final next = switch (key) {
      _ when key == _separator =>
        _typed.contains(_separator)
            ? null
            : '${_typed.isEmpty ? '0' : _typed}$_separator',
      '0' when _typed == '0' => null,
      _ when _typed == '0' => key,
      _ => '$_typed$key',
    };
    if (next == null) return;
    final fraction = next.split(_separator);
    if (fraction.length == 2 &&
        fraction[1].length > moneyDecimals(widget.currency)) {
      return;
    }
    final value = parseMoney(next, currency: widget.currency, locale: _locale);
    if (value == null && !next.endsWith(_separator)) return;
    if (value != null && value > widget.max) return;
    HapticFeedback.selectionClick();
    setState(() => _typed = next);
  }

  void _back() {
    if (_typed.isEmpty) return;
    setState(() => _typed = _typed.substring(0, _typed.length - 1));
  }

  String? _problem(AppLocalizations l10n) {
    final amount = _amount;
    if (amount == null || amount == 0) return null;
    if (amount > widget.max) {
      return l10n.amountPadMax(
        formatMoney(widget.max, currency: widget.currency, locale: _locale),
      );
    }
    return widget.check?.call(amount);
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final amount = _amount;
    final problem = _problem(l10n);
    final ready = amount != null && amount > 0 && problem == null;
    final symbol = moneySymbol(widget.currency, _locale);
    final spoken = amount == null
        ? l10n.amountPadEmpty
        : spokenMoney(l10n, amount, widget.currency);

    Widget key(String label, {String? semantics, VoidCallback? onTap}) =>
        Expanded(
          child: Padding(
            padding: const EdgeInsets.all(Tokens.space1),
            child: Semantics(
              button: true,
              label: semantics ?? label,
              excludeSemantics: true,
              child: SizedBox(
                height: 64,
                child: FilledButton.tonal(
                  key: ValueKey('amount-pad-$label'),
                  style: FilledButton.styleFrom(
                    padding: EdgeInsets.zero,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(16),
                    ),
                  ),
                  onPressed: onTap ?? () => _press(label),
                  child: FittedBox(
                    child: Text(
                      label,
                      style: theme.textTheme.headlineSmall?.copyWith(
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
        );

    final backKey = Expanded(
      child: Padding(
        padding: const EdgeInsets.all(Tokens.space1),
        child: SizedBox(
          height: 64,
          child: FilledButton.tonal(
            key: const ValueKey('amount-pad-back'),
            style: FilledButton.styleFrom(
              padding: EdgeInsets.zero,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(16),
              ),
            ),
            onPressed: _typed.isEmpty ? null : _back,
            child: Icon(
              Icons.backspace_outlined,
              semanticLabel: l10n.amountPadBack,
            ),
          ),
        ),
      ),
    );

    return CallbackShortcuts(
      bindings: {
        for (var d = 0; d <= 9; d++)
          SingleActivator(LogicalKeyboardKey(0x30 + d)): () => _press('$d'),
        const SingleActivator(LogicalKeyboardKey.backspace): _back,
        const SingleActivator(LogicalKeyboardKey.comma): () =>
            _press(_separator),
        const SingleActivator(LogicalKeyboardKey.period): () =>
            _press(_separator),
        const SingleActivator(LogicalKeyboardKey.enter): () {
          if (ready) widget.onDone(amount);
        },
      },
      child: Focus(
        autofocus: true,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(
            Tokens.space4,
            0,
            Tokens.space4,
            Tokens.space4,
          ),
          child: SingleChildScrollView(
            child: Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 420),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Semantics(
                      header: true,
                      child: Text(
                        widget.title,
                        style: theme.textTheme.titleMedium,
                        textAlign: TextAlign.center,
                      ),
                    ),
                    const SizedBox(height: Tokens.space3),
                    // The amount as typed, read out in words when it changes.
                    Semantics(
                      liveRegion: true,
                      label: spoken,
                      excludeSemantics: true,
                      child: Container(
                        key: const ValueKey('amount-pad-display'),
                        padding: const EdgeInsets.symmetric(
                          horizontal: Tokens.space4,
                          vertical: Tokens.space3,
                        ),
                        decoration: BoxDecoration(
                          color: scheme.surfaceContainerHighest,
                          borderRadius: BorderRadius.circular(16),
                        ),
                        child: FittedBox(
                          fit: BoxFit.scaleDown,
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            crossAxisAlignment: CrossAxisAlignment.baseline,
                            textBaseline: TextBaseline.alphabetic,
                            children: [
                              Text(
                                symbol,
                                style: theme.textTheme.titleLarge?.copyWith(
                                  color: scheme.onSurfaceVariant,
                                ),
                              ),
                              const SizedBox(width: Tokens.space2),
                              Text(
                                _typed.isEmpty ? '0' : _typed,
                                style: theme.textTheme.displaySmall?.copyWith(
                                  fontWeight: FontWeight.w800,
                                  color: _typed.isEmpty
                                      ? scheme.onSurfaceVariant
                                      : scheme.onSurface,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                    if (problem != null) ...[
                      const SizedBox(height: Tokens.space2),
                      Semantics(
                        liveRegion: true,
                        child: Text(
                          problem,
                          key: const ValueKey('amount-pad-problem'),
                          textAlign: TextAlign.center,
                          style: theme.textTheme.bodyMedium?.copyWith(
                            color: scheme.error,
                          ),
                        ),
                      ),
                    ],
                    const SizedBox(height: Tokens.space3),
                    for (final row in const [
                      ['1', '2', '3'],
                      ['4', '5', '6'],
                      ['7', '8', '9'],
                    ])
                      Row(children: [for (final d in row) key(d)]),
                    Row(
                      children: [
                        key(
                          _separator,
                          semantics: l10n.amountPadDecimal,
                          onTap: () => _press(_separator),
                        ),
                        key('0'),
                        backKey,
                      ],
                    ),
                    const SizedBox(height: Tokens.space3),
                    FilledButton(
                      key: const ValueKey('amount-pad-done'),
                      style: FilledButton.styleFrom(
                        minimumSize: const Size.fromHeight(56),
                      ),
                      onPressed: ready ? () => widget.onDone(amount) : null,
                      child: Text(widget.doneLabel ?? l10n.amountPadDone),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
