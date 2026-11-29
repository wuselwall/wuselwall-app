import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:wuselwall/app/theme/tokens.dart';
import 'package:wuselwall/core/l10n/l10n.dart';
import 'package:wuselwall/core/matching/matching_providers.dart';
import 'package:wuselwall/core/ui/content_width.dart';
import 'package:wuselwall/core/ui/emoji_picture.dart';
import 'package:wuselwall/features/calendar/application/calendar_providers.dart';
import 'package:wuselwall/features/rituals/domain/event_icons.dart';

/// The family's own pictures, from its earlier appointments (see [familyEventIcons]).
/// Empty while they load or when they cannot be read: the row then shows the common
/// pictures.
final familyEventIconsProvider = Provider.autoDispose<List<String>>((ref) {
  final history = ref.watch(eventTitleHistoryProvider).value;
  return history == null ? const [] : familyEventIcons(history);
});

/// An event's picture, chosen from a short row (issue #318): "no picture", the
/// [eventIconRowSize] pictures the family uses most recently and most often (filled up
/// with common ones, the chosen one always among them) and "More", which opens
/// [EventIconChooserPage] with every picture, grouped and searchable.
class EventIconRow extends ConsumerWidget {
  const EventIconRow({
    required this.selected,
    required this.onPicked,
    this.proposed = false,
    this.keyPrefix = 'event-icon',
    super.key,
  });

  /// The picture shown as chosen; null for none.
  final String? selected;

  /// A picture, or null for "no picture", was tapped in the row or the chooser.
  final ValueChanged<String?> onPicked;

  /// [selected] was proposed from the title, not chosen: outlined only, not filled.
  final bool proposed;

  /// Tiles are keyed `<prefix>-<key>`, `<prefix>-none` and `<prefix>-more`.
  final String keyPrefix;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final family = ref.watch(familyEventIconsProvider);
    final row = eventIconRow(family: family, selected: selected);
    return Wrap(
      spacing: Tokens.space1,
      runSpacing: Tokens.space1,
      children: [
        EventIconTile(
          key: ValueKey('$keyPrefix-none'),
          tooltip: l10n.eventIconNone,
          selected: selected == null,
          onTap: () => onPicked(null),
          child: const Icon(Icons.block, size: 22),
        ),
        for (final key in row)
          EventIconTile(
            key: ValueKey('$keyPrefix-$key'),
            tooltip: eventIconName(l10n, key),
            selected: selected == key,
            proposed: proposed,
            onTap: () => onPicked(key),
            child: EmojiPicture(eventIconAsset(key)!, size: 28),
          ),
        EventIconTile(
          key: ValueKey('$keyPrefix-more'),
          tooltip: l10n.eventIconMoreTooltip,
          selected: false,
          onTap: () async {
            final picked = await showEventIconChooser(
              context,
              selected: selected,
              family: family,
            );
            if (picked != null) onPicked(picked);
          },
          // A square like the pictures: enlarged text shrinks to fit, the tooltip and
          // the screen reader say it in full.
          child: FittedBox(
            fit: BoxFit.scaleDown,
            child: Padding(
              padding: const EdgeInsets.all(2),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Icon(Icons.apps, size: 20),
                  Text(
                    l10n.eventIconMore,
                    maxLines: 1,
                    style: Theme.of(context).textTheme.labelSmall,
                  ),
                ],
              ),
            ),
          ),
        ),
      ],
    );
  }
}

/// One square of the row: [child] in a 48 px tile, filled when chosen, outlined when
/// [proposed].
class EventIconTile extends StatelessWidget {
  const EventIconTile({
    required this.tooltip,
    required this.selected,
    required this.onTap,
    required this.child,
    this.proposed = false,
    super.key,
  });

  final String tooltip;
  final bool selected;

  /// Selected by the title's proposal: outlined only, not filled.
  final bool proposed;
  final VoidCallback onTap;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Semantics(
      selected: selected,
      button: true,
      label: tooltip,
      child: Tooltip(
        message: tooltip,
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(12),
          child: Container(
            width: 48,
            height: 48,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(12),
              color: selected && !proposed ? scheme.primaryContainer : null,
              border: Border.all(
                color: selected ? scheme.primary : scheme.outlineVariant,
                width: selected ? 2 : 1,
              ),
            ),
            child: ExcludeSemantics(child: child),
          ),
        ),
      ),
    );
  }
}

/// Opens the chooser full screen. The result is the tapped picture's key; closing it
/// gives null, and the caller keeps what it had.
Future<String?> showEventIconChooser(
  BuildContext context, {
  String? selected,
  List<String> family = const [],
}) => Navigator.of(context, rootNavigator: true).push<String>(
  MaterialPageRoute(
    fullscreenDialog: true,
    builder: (_) => EventIconChooserPage(selected: selected, family: family),
  ),
);

/// Every event picture with its name: the family's own first, then by group
/// ([eventIconsByGroup]), and a search over the names and the dictionary's words in
/// every language ("Posaune" finds the brass).
class EventIconChooserPage extends ConsumerStatefulWidget {
  const EventIconChooserPage({
    this.selected,
    this.family = const [],
    super.key,
  });

  /// The picture chosen now, marked in the grid.
  final String? selected;

  /// The family's pictures, as the row has them.
  final List<String> family;

  @override
  ConsumerState<EventIconChooserPage> createState() =>
      _EventIconChooserPageState();
}

class _EventIconChooserPageState extends ConsumerState<EventIconChooserPage> {
  final _search = TextEditingController();

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  void _pick(String key) => Navigator.of(context).pop(key);

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final query = _search.text.trim();
    final hits = searchEventIcons(
      query,
      nameOf: (key) => eventIconName(l10n, key),
      words: ref.watch(matchDictionariesProvider).value?.byDomain['events'],
      matcher: ref.watch(eventsMatcherProvider),
    );

    Widget heading(String text) => SliverToBoxAdapter(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
        child: Semantics(
          header: true,
          child: Text(text, style: theme.textTheme.titleSmall),
        ),
      ),
    );

    // Two lines of name under the picture, as tall as the label style and enlarged
    // text make them: padding 8 + picture 40 + gap 4 + two lines + padding 4.
    final label = theme.textTheme.labelSmall!;
    final scaler = MediaQuery.textScalerOf(context);
    final line = scaler.scale(label.fontSize ?? 11) * (label.height ?? 1.45);
    final textScale = scaler.scale(14) / 14;
    Widget grid(List<String> keys, String section) => SliverPadding(
      padding: const EdgeInsets.symmetric(horizontal: 12),
      sliver: SliverGrid(
        gridDelegate: SliverGridDelegateWithMaxCrossAxisExtent(
          maxCrossAxisExtent: 92 + 24 * (textScale - 1).clamp(0, 2),
          mainAxisExtent: 8 + 40 + 4 + 2 * line + 4,
          mainAxisSpacing: Tokens.space1,
          crossAxisSpacing: Tokens.space1,
        ),
        delegate: SliverChildListDelegate([
          for (final key in keys)
            _ChooserTile(
              key: ValueKey('event-icon-choice-$section-$key'),
              iconKey: key,
              selected: key == widget.selected,
              onTap: () => _pick(key),
            ),
        ]),
      ),
    );

    return Scaffold(
      appBar: AppBar(
        title: Text(l10n.eventIconChooserTitle),
        leading: CloseButton(onPressed: () => Navigator.of(context).pop()),
      ),
      body: ContentWidth(
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
              child: TextField(
                key: const ValueKey('event-icon-search'),
                controller: _search,
                textInputAction: TextInputAction.search,
                decoration: InputDecoration(
                  prefixIcon: const Icon(Icons.search),
                  hintText: l10n.eventIconSearchHint,
                  suffixIcon: query.isEmpty
                      ? null
                      : IconButton(
                          tooltip: l10n.searchClear,
                          icon: const Icon(Icons.clear),
                          onPressed: () => setState(_search.clear),
                        ),
                ),
                onChanged: (_) => setState(() {}),
              ),
            ),
            Expanded(
              child: CustomScrollView(
                key: const ValueKey('event-icon-chooser-scroll'),
                slivers: [
                  if (query.isNotEmpty) ...[
                    if (hits.isEmpty)
                      SliverToBoxAdapter(
                        child: Padding(
                          padding: const EdgeInsets.all(24),
                          child: Text(
                            l10n.eventIconSearchEmpty(query),
                            textAlign: TextAlign.center,
                            style: theme.textTheme.bodyMedium?.copyWith(
                              color: theme.colorScheme.onSurfaceVariant,
                            ),
                          ),
                        ),
                      )
                    else ...[
                      const SliverToBoxAdapter(child: SizedBox(height: 12)),
                      grid(hits, 'search'),
                    ],
                  ] else ...[
                    if (widget.family.isNotEmpty) ...[
                      heading(l10n.eventIconGroup_family),
                      grid(widget.family, 'family'),
                    ],
                    for (final MapEntry(key: group, value: keys)
                        in eventIconsByGroup.entries) ...[
                      heading(eventIconGroupName(l10n, group)),
                      grid(keys, group.name),
                    ],
                  ],
                  const SliverToBoxAdapter(child: SizedBox(height: 32)),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// A picture with its name under it.
class _ChooserTile extends StatelessWidget {
  const _ChooserTile({
    required this.iconKey,
    required this.selected,
    required this.onTap,
    super.key,
  });

  final String iconKey;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final name = eventIconName(context.l10n, iconKey);
    final style = theme.textTheme.labelSmall?.copyWith(
      color: selected ? scheme.onPrimaryContainer : scheme.onSurface,
    );
    return Semantics(
      button: true,
      selected: selected,
      label: name,
      excludeSemantics: true,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(12),
        child: Ink(
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(12),
            color: selected ? scheme.primaryContainer : null,
            border: selected
                ? Border.all(color: scheme.primary, width: 2)
                : null,
          ),
          child: Padding(
            padding: const EdgeInsets.fromLTRB(4, 8, 4, 4),
            child: Column(
              children: [
                EmojiPicture(eventIconAsset(iconKey)!, size: 40),
                const SizedBox(height: Tokens.space1),
                // Two lines for names of several words; one long word
                // ("Geburtstagskuchen") shrinks to fit instead of breaking.
                if (name.contains(' '))
                  Text(
                    name,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    textAlign: TextAlign.center,
                    style: style,
                  )
                else
                  FittedBox(
                    fit: BoxFit.scaleDown,
                    child: Text(name, maxLines: 1, style: style),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
