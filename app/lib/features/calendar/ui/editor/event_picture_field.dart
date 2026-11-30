import 'package:flutter/material.dart';
import 'package:wuselwall/app/theme/tokens.dart';
import 'package:wuselwall/core/l10n/l10n.dart';
import 'package:wuselwall/features/calendar/ui/editor/event_draft.dart';
import 'package:wuselwall/features/calendar/ui/event_icon_picker.dart';

/// The event editor's picture (specs/27): a row of pictures to choose from, and a line
/// while the picture was only proposed from the title (specs/29 feature 3).
class EventPictureField extends StatelessWidget {
  const EventPictureField({
    required this.draft,
    required this.onChanged,
    this.iconProposed = false,
    this.onIconChosen,
    super.key,
  });

  final EventDraft draft;
  final VoidCallback onChanged;

  /// The draft's picture was proposed from the title (specs/29 feature 3): it is
  /// outlined, not filled, and a line says so until a picture is tapped.
  final bool iconProposed;

  /// A picture (or none) was tapped: the choice is the family's own from now on.
  final VoidCallback? onIconChosen;

  void _pick(String? key) {
    onIconChosen?.call();
    draft.iconKey = key;
    onChanged();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const SizedBox(height: Tokens.space2),
        Text(l10n.eventIconLabel, style: theme.textTheme.labelLarge),
        if (iconProposed && draft.iconKey != null)
          Text(
            l10n.iconProposedFromTitle,
            style: theme.textTheme.bodySmall?.copyWith(
              color: theme.colorScheme.onSurfaceVariant,
            ),
          ),
        const SizedBox(height: Tokens.space2),
        EventIconRow(
          selected: draft.iconKey,
          proposed: iconProposed,
          onPicked: _pick,
        ),
      ],
    );
  }
}
