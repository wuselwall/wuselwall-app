import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:wuselwall/app/modules.dart';
import 'package:wuselwall/app/theme/ww_colors.dart';
import 'package:wuselwall/core/error/result.dart';
import 'package:wuselwall/core/l10n/l10n.dart';
import 'package:wuselwall/core/matching/matching_providers.dart';
import 'package:wuselwall/core/text/suggest.dart';
import 'package:wuselwall/core/ui/async_value_view.dart';
import 'package:wuselwall/core/ui/content_width.dart';
import 'package:wuselwall/core/ui/emoji_picture.dart';
import 'package:wuselwall/core/ui/ringed_avatar.dart';
import 'package:wuselwall/core/ui/snackbars.dart';
import 'package:wuselwall/core/ui/suggest_field.dart';
import 'package:wuselwall/core/ui/time_wheel.dart';
import 'package:wuselwall/features/birthdays/application/birthday_list_providers.dart';
import 'package:wuselwall/features/birthdays/ui/birthday_entry_sheet.dart';
import 'package:wuselwall/features/board/application/board_providers.dart';
import 'package:wuselwall/features/board/domain/week_board.dart';
import 'package:wuselwall/features/board/ui/board_format.dart';
import 'package:wuselwall/features/board/ui/board_primitives.dart';
import 'package:wuselwall/features/calendar/application/calendar_providers.dart';
import 'package:wuselwall/features/calendar/application/calendar_slots.dart';
import 'package:wuselwall/features/calendar/application/event_share_providers.dart';
import 'package:wuselwall/features/calendar/application/event_template_providers.dart';
import 'package:wuselwall/features/calendar/data/calendar_repository.dart';
import 'package:wuselwall/features/calendar/data/event_templates_repository.dart';
import 'package:wuselwall/features/calendar/domain/calendar_models.dart';
import 'package:wuselwall/features/calendar/domain/event_icons.dart';
import 'package:wuselwall/features/calendar/ui/editor/event_draft.dart';
import 'package:wuselwall/features/calendar/ui/editor/event_picture_field.dart';
import 'package:wuselwall/features/calendar/ui/editor/presence_state_picker.dart';
import 'package:wuselwall/features/calendar/ui/editor/reminder_section.dart';
import 'package:wuselwall/features/calendar/ui/editor/repeat_section.dart';
import 'package:wuselwall/features/calendar/ui/event_edit_args.dart';
import 'package:wuselwall/features/calendar/ui/share_event_sheet.dart';
import 'package:wuselwall/features/identity/application/acting_profile.dart';
import 'package:wuselwall/features/identity/application/device_providers.dart';
import 'package:wuselwall/features/identity/domain/models.dart';
import 'package:wuselwall/features/reminders/ui/notification_off_hint.dart';
import 'package:wuselwall/features/settings/application/household_settings_providers.dart';
import 'package:wuselwall/features/settings/domain/household_setting.dart';
import 'package:wuselwall/features/wusel/application/wusel_settings.dart';

/// How wide the event form gets on a laptop or a wall display.
const _formMaxWidth = 640.0;

/// The adult event editor (specs/05, specs/15, specs/21): a new event or an existing
/// one, loaded by id. A change to one occurrence of a series asks whether it applies to
/// that occurrence or to the whole series.
class EventEditorPage extends ConsumerWidget {
  const EventEditorPage({this.args, super.key});

  final EventEditArgs? args;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final id = args?.eventId;
    if (id == null) return _EventEditorForm(args: args);
    final loaded = ref.watch(calendarEventProvider(id));
    return loaded.when(
      // A trip's appointment is changed on the trip, not here (specs/30).
      data: (event) => event.tripId == null
          ? _EventEditorForm(args: args, initial: event)
          : _OwnedEventNotice(event: event),
      loading: () => _Frame(
        title: context.l10n.eventEditTitle,
        child: const Center(child: CircularProgressIndicator()),
      ),
      error: (error, _) => _Frame(
        title: context.l10n.eventEditTitle,
        child: ErrorView(
          error: error,
          onRetry: () => ref.invalidate(calendarEventProvider(id)),
        ),
      ),
    );
  }
}

/// What the editor shows for the appointment of a trip: the trip owns it, so it is read
/// and changed there. The way there is the owning module's ([eventOwnerActionSlot]); with
/// that module off the appointment stays read-only.
class _OwnedEventNotice extends ConsumerWidget {
  const _OwnedEventNotice({required this.event});

  final CalendarEvent event;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    return _Frame(
      title: l10n.eventEditTitle,
      child: Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                l10n.tripCalendarNotice,
                key: const ValueKey('trip-event-notice'),
                textAlign: TextAlign.center,
              ),
              for (final action in ref.slot(eventOwnerActionSlot))
                action(event),
            ],
          ),
        ),
      ),
    );
  }
}

class _Frame extends StatelessWidget {
  const _Frame({required this.title, required this.child});

  final String title;
  final Widget child;

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: Text(title)),
    body: child,
  );
}

enum _Scope { thisOccurrence, series }

class _EventEditorForm extends ConsumerStatefulWidget {
  const _EventEditorForm({this.args, this.initial});

  final EventEditArgs? args;

  /// Null for a new event.
  final CalendarEvent? initial;

  @override
  ConsumerState<_EventEditorForm> createState() => _EventEditorFormState();
}

class _EventEditorFormState extends ConsumerState<_EventEditorForm> {
  late final EventDraft _draft;
  late final TextEditingController _titleText;
  late final TextEditingController _notesText;
  late final TextEditingController _locationText;
  bool _submitted = false;
  bool _saving = false;

  /// The picture was proposed from the title (specs/29 feature 3), not chosen: the next
  /// title change may replace it, and the picture row marks it until it is touched.
  bool _iconProposed = false;

  /// A picture, or none, was chosen in the picture row: the title proposes no more.
  bool _iconChosen = false;

  bool get _isEdit => widget.initial != null;

  /// The occurrence this editor was opened on, when it belongs to a series.
  Occurrence? get _seriesOccurrence {
    final occurrence = widget.args?.occurrence;
    if (occurrence == null || !occurrence.isRecurring) return null;
    return occurrence.recurrenceId == null ? null : occurrence;
  }

  @override
  void initState() {
    super.initState();
    final initial = widget.initial;
    final tradition = widget.args?.tradition;
    final template = widget.args?.template;
    if (initial != null) {
      _draft = EventDraft.fromEvent(initial);
    } else if (template != null) {
      final now = ref.read(nowProvider);
      final members = ref.read(membersProvider).value;
      _draft = EventDraft.fromTemplate(
        template,
        day: widget.args?.date ?? now,
        defaultHour: math.min(now.hour + 1, 23),
        startMinute: widget.args?.startMinute,
        // Before the members have loaded, the template's people are kept as they are.
        activeMembers: members == null
            ? template.attendeeIds
            : {
                for (final m in members)
                  if (m.active) m.id,
              },
      );
    } else if (tradition != null) {
      // The whole family attends a tradition by default (specs/27).
      final members = ref.read(membersProvider).value ?? const <Member>[];
      _draft = EventDraft.fromTradition(
        tradition,
        attendeeIds: {
          for (final m in members)
            if (m.active) m.id,
        },
      );
    } else {
      final now = ref.read(nowProvider);
      final day = widget.args?.date ?? now;
      final actor = ref.read(actingProfileProvider);
      _draft = EventDraft.forNew(
        day: DateTime(day.year, day.month, day.day),
        startHour: math.min(now.hour + 1, 23),
        startMinute: widget.args?.startMinute,
        allDay: widget.args?.allDay ?? false,
        attendeeIds: {?actor},
      );
    }
    _titleText = TextEditingController(text: _draft.title);
    _notesText = TextEditingController(text: _draft.notes);
    _locationText = TextEditingController(text: _draft.location);
  }

  @override
  void dispose() {
    _titleText.dispose();
    _notesText.dispose();
    _locationText.dispose();
    super.dispose();
  }

  /// A title was taken over from an earlier appointment: its usual place and picture
  /// come along where the form has none yet (a proposed picture gives way to it). Date,
  /// time and people stay as they are. Without a picture of its own the title proposes
  /// one, as typing does.
  void _titlePicked(TextSuggestion picked) {
    final place = picked.location;
    if (_locationText.text.trim().isEmpty && place != null) {
      _locationText.text = place;
    }
    final icon = picked.iconKey;
    if (icon == null) {
      _proposeIcon(picked.text);
      return;
    }
    setState(() {
      if (!_iconChosen &&
          (_draft.iconKey == null || _iconProposed) &&
          _draft.kind != EventKind.presence) {
        _draft.iconKey = icon;
        _iconProposed = false;
      }
    });
  }

  /// Proposes the picture the matcher finds for [title] (specs/29 feature 3), while no
  /// picture was chosen by hand. A title that matches nothing takes the proposal back.
  void _proposeIcon(String title) {
    if (_draft.kind == EventKind.presence ||
        !ref.read(lighterDaySupportedProvider)) {
      return;
    }
    if (_iconChosen || (_draft.iconKey != null && !_iconProposed)) return;
    final key = ref.read(eventsMatcherProvider)?.match(title)?.iconKey;
    final known = eventIconAsset(key) != null;
    setState(() {
      _draft.iconKey = known ? key : null;
      _iconProposed = known;
    });
  }

  void _syncText() {
    _draft
      ..title = _titleText.text
      ..notes = _notesText.text
      ..location = _locationText.text;
  }

  /// Members in household order, the chosen attendees first in that order. Attendees
  /// the list does not know about are kept at the end.
  List<String> _orderedAttendees(List<Member> members) {
    final chosen = _draft.attendeeIds;
    final ordered = [
      for (final m in members)
        if (chosen.contains(m.id)) m.id,
    ];
    return [...ordered, ...chosen.where((id) => !ordered.contains(id))];
  }

  /// The household's `calendar.key_default` (`whole_family`, `all` or `none`).
  String? _keySetting({
    required List<SettingEntry> settings,
    required String? actor,
    required String? deviceId,
  }) {
    final entry = resolveSetting(
      settings,
      'calendar.key_default',
      profileId: actor,
      deviceId: deviceId,
    );
    return (entry?.value ?? entry?.defaultValue) as String?;
  }

  /// What `calendar.key_default` says about the current attendees.
  bool _defaultKey({
    required List<SettingEntry> settings,
    required List<Member> members,
    required String? actor,
    required String? deviceId,
  }) {
    return defaultKeyFor(
      setting: _keySetting(
        settings: settings,
        actor: actor,
        deviceId: deviceId,
      ),
      attendees: _draft.attendeeIds,
      activeMembers: members.where((m) => m.active).map((m) => m.id),
    );
  }

  CalendarEvent _eventNow(List<Member> members, bool key) =>
      _draft.toEvent(attendees: _orderedAttendees(members), key: key);

  Future<_Scope?> _askScope(String title) => showDialog<_Scope>(
    context: context,
    builder: (context) => SimpleDialog(
      title: Text(title),
      children: [
        SimpleDialogOption(
          onPressed: () => Navigator.pop(context, _Scope.thisOccurrence),
          child: Text(context.l10n.eventScopeThis),
        ),
        SimpleDialogOption(
          onPressed: () => Navigator.pop(context, _Scope.series),
          child: Text(context.l10n.eventScopeSeries),
        ),
      ],
    ),
  );

  Future<void> _save() async {
    _syncText();
    setState(() => _submitted = true);
    if (_draft.validate() != null) return;

    final members = ref.read(membersProvider).value ?? const <Member>[];
    final key = _draft.effectiveKey(
      _defaultKey(
        settings: ref.read(householdSettingsProvider).value ?? const [],
        members: members,
        actor: ref.read(actingProfileProvider),
        deviceId: ref.read(deviceProvider).value?.deviceId,
      ),
    );
    final series = _seriesOccurrence;
    _Scope? scope;
    if (series != null) {
      scope = await _askScope(context.l10n.eventScopeTitle);
      if (scope == null || !mounted) return;
    }

    final actor = ref.read(actingProfileProvider);
    final repo = ref.read(calendarRepositoryProvider);
    setState(() => _saving = true);
    final Result<String> result = scope == _Scope.thisOccurrence
        ? await repo.saveOverride(
            actor: actor,
            eventId: series!.eventId,
            recurrenceId: series.recurrenceId!,
            patch: _draft.occurrencePatch(),
          )
        : await repo.save(actor: actor, event: _eventNow(members, key));
    if (!mounted) return;
    switch (result) {
      case Ok():
        ref.invalidate(occurrencesProvider);
        // The new-event page closes with the editor (specs/28).
        context.pop(true);
      case Err(:final failure):
        setState(() => _saving = false);
        context.showFailure(failure);
    }
  }

  Future<void> _delete() async {
    final l10n = context.l10n;
    final series = _seriesOccurrence;
    final actor = ref.read(actingProfileProvider);
    final repo = ref.read(calendarRepositoryProvider);
    final eventId = widget.initial?.id;
    if (eventId == null) return;

    final Result<void> result;
    if (series != null) {
      final scope = await _askScope(l10n.eventScopeDeleteTitle);
      if (scope == null || !mounted) return;
      setState(() => _saving = true);
      result = scope == _Scope.thisOccurrence
          ? (await repo.saveOverride(
              actor: actor,
              eventId: eventId,
              recurrenceId: series.recurrenceId!,
              cancelled: true,
            )).map((_) {})
          : await repo.delete(actor: actor, id: eventId);
    } else {
      final confirmed = await showDialog<bool>(
        context: context,
        builder: (context) => AlertDialog(
          content: Text(l10n.eventDeleteConfirm),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context, false),
              child: Text(l10n.cancel),
            ),
            FilledButton(
              onPressed: () => Navigator.pop(context, true),
              child: Text(l10n.delete),
            ),
          ],
        ),
      );
      if (confirmed != true || !mounted) return;
      setState(() => _saving = true);
      result = await repo.delete(actor: actor, id: eventId);
    }
    if (!mounted) return;
    switch (result) {
      case Ok():
        ref.invalidate(occurrencesProvider);
        context.pop(true);
      case Err(:final failure):
        setState(() => _saving = false);
        context.showFailure(failure);
    }
  }

  /// Als Vorlage speichern (specs/28): what the editor shows, without its date.
  /// *Als Geburtstag eintragen*: what the form holds becomes an entry of the birthday
  /// list (specs/27), the title as the name and the start as the day, instead of an
  /// event. The sheet asks for the year of birth. When it saved, the editor closes as
  /// after a save.
  Future<void> _makeBirthday() async {
    _syncText();
    final added = await showBirthdayEntrySheet(
      context,
      name: _draft.title.trim(),
      day: _draft.start,
    );
    if (added && mounted) context.pop(true);
  }

  Future<void> _saveTemplate() async {
    _syncText();
    if (_draft.title.trim().isEmpty) {
      setState(() => _submitted = true);
      return;
    }
    final members = ref.read(membersProvider).value ?? const <Member>[];
    final template = _draft.toTemplate(attendees: _orderedAttendees(members));
    final result = await ref
        .read(eventTemplatesRepositoryProvider)
        .save(actor: ref.read(actingProfileProvider), template: template);
    if (!mounted) return;
    switch (result) {
      case Ok():
        ref.invalidate(eventTemplatesProvider);
        context.showMessage(context.l10n.eventTemplateSavedNote);
      case Err(:final failure):
        context.showFailure(failure);
    }
  }

  Future<void> _pickDay({required bool isStart}) async {
    final current = isStart ? _draft.start : _draft.end;
    final picked = await showDatePicker(
      context: context,
      initialDate: current,
      firstDate: DateTime(2000),
      lastDate: DateTime(2100),
    );
    if (picked == null || !mounted) return;
    setState(() {
      final day = DateTime(
        picked.year,
        picked.month,
        picked.day,
        current.hour,
        current.minute,
      );
      isStart ? _draft.moveStart(day) : _draft.setEnd(day);
    });
  }

  Future<void> _pickTime({required bool isStart}) async {
    final current = isStart ? _draft.start : _draft.end;
    final picked = await showTimeWheel(
      context,
      initial: TimeOfDay.fromDateTime(current),
      title: isStart ? context.l10n.eventStarts : context.l10n.eventEnds,
    );
    if (picked == null || !mounted) return;
    setState(() {
      final at = DateTime(
        current.year,
        current.month,
        current.day,
        picked.hour,
        picked.minute,
      );
      isStart ? _draft.moveStart(at) : _draft.setEnd(at);
    });
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    // Loads the dictionary while the form opens, so the first typed title can propose.
    ref.watch(eventsMatcherProvider);
    final scheme = Theme.of(context).colorScheme;
    final members = ref.watch(membersProvider).value ?? const <Member>[];
    final settings = ref.watch(householdSettingsProvider).value ?? const [];
    final actor = ref.watch(actingProfileProvider);
    final deviceId = ref.watch(deviceProvider).value?.deviceId;
    final activeMembers = members.where((m) => m.active).toList();
    final key = _draft.effectiveKey(
      _defaultKey(
        settings: settings,
        members: members,
        actor: actor,
        deviceId: deviceId,
      ),
    );
    // Says live whether the kitchen display shows this event, and why not when the
    // household's "whole family" default leaves it off.
    final keySetting = _keySetting(
      settings: settings,
      actor: actor,
      deviceId: deviceId,
    );
    final keyLine = key
        ? l10n.eventKeyDisplayOn
        : !_draft.keyTouched && keySetting != 'all' && keySetting != 'none'
        ? l10n.eventKeyDisplayOffWholeFamily
        : l10n.eventKeyDisplayOff;
    final error = _submitted ? _draft.validate() : null;
    final firstAttendee = [
      for (final m in members)
        if (_draft.attendeeIds.contains(m.id)) m,
    ].firstOrNull;
    final timed = !_draft.isAllDay;

    return Scaffold(
      appBar: AppBar(
        title: Text(
          _isEdit
              ? l10n.eventEditTitle
              : widget.args?.tradition != null
              ? l10n.calendarNewTradition
              : l10n.calendarNewEvent,
        ),
        actions: [
          if (ref.watch(eventTemplatesSupportedProvider))
            IconButton(
              key: const ValueKey('event-save-as-template'),
              tooltip: l10n.eventSaveAsTemplate,
              icon: const Icon(Icons.bookmark_add_outlined),
              onPressed: _saving ? null : _saveTemplate,
            ),
          if (_isEdit &&
              widget.initial!.kind == EventKind.appointment &&
              ref.watch(canShareEventProvider))
            IconButton(
              key: const ValueKey('event-share'),
              tooltip: l10n.eventShare,
              icon: const Icon(Icons.ios_share),
              // The saved event is shared, not what the form holds: the sheet shows it.
              onPressed: _saving
                  ? null
                  : () => showShareEventSheet(
                      context,
                      event: widget.initial!,
                      occurrence: _seriesOccurrence,
                    ),
            ),
          if (_isEdit)
            IconButton(
              tooltip: l10n.delete,
              icon: const Icon(Icons.delete_outline),
              onPressed: _saving ? null : _delete,
            ),
        ],
      ),
      body: ContentWidth(
        // A form column: wider than this and the date buttons and the kind control
        // stretch far past their labels.
        maxWidth: _formMaxWidth,
        child: ListView(
          padding: const EdgeInsets.fromLTRB(16, 16, 16, 32),
          children: [
            SuggestField(
              controller: _titleText,
              entries: ref.watch(eventTitleHistoryProvider).value ?? const [],
              onPicked: _titlePicked,
              textCapitalization: TextCapitalization.sentences,
              decoration: InputDecoration(
                labelText: l10n.eventTitleLabel,
                // The picture shows where the title is typed, so a proposal is seen
                // without scrolling down to the picture row.
                prefixIcon: switch (_draft.kind == EventKind.presence
                    ? null
                    : eventIconAsset(_draft.iconKey)) {
                  final asset? => Padding(
                    padding: const EdgeInsets.all(12),
                    child: EmojiPicture(asset, size: 24),
                  ),
                  null => null,
                },
                errorText: error == DraftError.titleRequired
                    ? l10n.eventTitleRequired
                    : null,
              ),
              onChanged: _proposeIcon,
            ),
            const SizedBox(height: 16),
            SegmentedButton<EventKind>(
              showSelectedIcon: false,
              segments: [
                ButtonSegment(
                  value: EventKind.appointment,
                  label: Text(l10n.eventKindAppointment),
                ),
                ButtonSegment(
                  value: EventKind.presence,
                  label: Text(l10n.eventKindPresence),
                ),
              ],
              selected: {_draft.kind},
              onSelectionChanged: (kinds) =>
                  setState(() => _draft.kind = kinds.first),
            ),
            if (_draft.kind == EventKind.presence) ...[
              const SizedBox(height: 16),
              Text(
                l10n.eventPresenceState,
                style: Theme.of(context).textTheme.titleSmall,
              ),
              const SizedBox(height: 8),
              PresenceStatePicker(
                selected: _draft.presenceState,
                memberColor: firstAttendee?.color ?? scheme.primary,
                errorText: error == DraftError.presenceStateRequired
                    ? l10n.eventPresenceStateRequired
                    : null,
                onChanged: (state) =>
                    setState(() => _draft.presenceState = state),
              ),
            ],
            const SizedBox(height: 8),
            SwitchListTile(
              contentPadding: EdgeInsets.zero,
              title: Text(l10n.eventAllDay),
              value: _draft.isAllDay,
              onChanged: (value) => setState(() => _draft.setAllDay(value)),
            ),
            _WhenRow(
              label: l10n.eventStarts,
              day: _draft.start,
              time: timed ? _draft.start : null,
              onDay: () => _pickDay(isStart: true),
              onTime: () => _pickTime(isStart: true),
            ),
            _WhenRow(
              label: l10n.eventEnds,
              day: _draft.end,
              time: timed ? _draft.end : null,
              onDay: () => _pickDay(isStart: false),
              onTime: () => _pickTime(isStart: false),
            ),
            if (error == DraftError.endBeforeStart)
              Padding(
                padding: const EdgeInsets.only(top: 4),
                child: Text(
                  l10n.eventEndBeforeStart,
                  style: TextStyle(color: scheme.error),
                ),
              ),
            // Right under the times it counts back from. Not for a presence entry, and
            // not on a server that would not keep it.
            if (_draft.kind != EventKind.presence &&
                ref.watch(eventReminderSupportedProvider)) ...[
              const SizedBox(height: 16),
              ReminderSection(
                minutes: _draft.effectiveReminder,
                allDay: _draft.isAllDay,
                onChanged: (minutes) =>
                    setState(() => _draft.reminderMinutes = minutes),
              ),
              // A reminder chosen on a phone that may not show any.
              if (_draft.effectiveReminder != null) const NotificationOffHint(),
            ],
            const SizedBox(height: 16),
            Text(
              l10n.eventAttendees,
              style: Theme.of(context).textTheme.titleSmall,
            ),
            const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                for (final m in activeMembers)
                  FilterChip(
                    showCheckmark: false,
                    avatar: RingedAvatar(
                      selected: _draft.attendeeIds.contains(m.id),
                      child: MemberAvatar(
                        member: BoardMember(
                          id: m.id,
                          displayName: m.displayName,
                          color: m.color,
                          kind: MemberKind.adult,
                        ),
                        size: 24,
                      ),
                    ),
                    label: Text(m.displayName),
                    selected: _draft.attendeeIds.contains(m.id),
                    onSelected: (on) => setState(() {
                      if (on) {
                        _draft.attendeeIds.add(m.id);
                      } else {
                        _draft.attendeeIds.remove(m.id);
                      }
                    }),
                  ),
              ],
            ),
            if (_draft.attendeeIds.isEmpty)
              Padding(
                padding: const EdgeInsets.only(top: 4),
                child: Text(l10n.eventAttendeesWholeFamily),
              ),
            const SizedBox(height: 8),
            // Right under the people: who attends decides the default (specs/21).
            SwitchListTile(
              contentPadding: EdgeInsets.zero,
              title: Text(l10n.eventKeyDisplay),
              subtitle: Text(keyLine),
              value: key,
              // A tradition is always on the wall (specs/27).
              onChanged: _draft.tradition
                  ? null
                  : (value) => setState(() {
                      _draft
                        ..keyTouched = true
                        ..key = value;
                    }),
            ),
            const SizedBox(height: 8),
            SuggestField(
              controller: _locationText,
              entries: ref.watch(eventPlaceHistoryProvider).value ?? const [],
              decoration: InputDecoration(labelText: l10n.eventLocation),
            ),
            const SizedBox(height: 16),
            TextField(
              controller: _notesText,
              minLines: 3,
              maxLines: 6,
              decoration: InputDecoration(
                labelText: l10n.eventNotes,
                alignLabelWithHint: true,
              ),
            ),
            SwitchListTile(
              contentPadding: EdgeInsets.zero,
              title: Text(l10n.eventTentative),
              value: _draft.tentative,
              onChanged: (value) => setState(() => _draft.tentative = value),
            ),
            const SizedBox(height: 16),
            RepeatSection(
              recurrence: _draft.recurrence,
              start: _draft.start,
              weekdaysError: error == DraftError.weekdaysRequired,
              onChanged: (recurrence) =>
                  setState(() => _draft.recurrence = recurrence),
            ),
            // A picture (specs/27), after the repeat.
            if (_draft.kind != EventKind.presence &&
                ref.watch(lighterDaySupportedProvider))
              EventPictureField(
                draft: _draft,
                iconProposed: _iconProposed,
                onChanged: () => setState(() {}),
                onIconChosen: () => setState(() {
                  _iconProposed = false;
                  _iconChosen = true;
                }),
              ),
            // What the modules add after it (Vorfreude and traditions, specs/27).
            for (final field in ref.slot(eventEditorFieldsSlot))
              field((draft: _draft, onChanged: () => setState(() {}))),
            const SizedBox(height: 24),
            FilledButton(
              onPressed: _saving ? null : _save,
              child: Text(l10n.save),
            ),
            // A new appointment may be somebody's birthday: that belongs on the
            // birthday list, which knows the age (specs/27).
            if (!_isEdit &&
                widget.args?.tradition == null &&
                _draft.kind == EventKind.appointment &&
                ref.watch(canEditBirthdayListProvider)) ...[
              const SizedBox(height: 12),
              OutlinedButton.icon(
                key: const ValueKey('event-make-birthday'),
                onPressed: _saving ? null : _makeBirthday,
                icon: const Icon(Icons.cake_outlined),
                label: Text(l10n.eventMakeBirthday),
              ),
              const SizedBox(height: 4),
              Text(
                l10n.eventMakeBirthdayHelp,
                textAlign: TextAlign.center,
                style: Theme.of(context).textTheme.bodySmall
                    ?.copyWith(color: context.ww.ink2),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

/// One start or end row: a day button, and a time button for a timed event.
class _WhenRow extends StatelessWidget {
  const _WhenRow({
    required this.label,
    required this.day,
    required this.time,
    required this.onDay,
    required this.onTime,
  });

  final String label;
  final DateTime day;

  /// Null for an all-day event.
  final DateTime? time;
  final VoidCallback onDay;
  final VoidCallback onTime;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 4),
    child: Row(
      children: [
        SizedBox(
          width: 64,
          child: Text(label, style: Theme.of(context).textTheme.labelLarge),
        ),
        Expanded(
          child: OutlinedButton(
            onPressed: onDay,
            child: Text(
              '${context.weekdayShort(day)} ${context.dayMonth(day)}',
            ),
          ),
        ),
        if (time != null) ...[
          const SizedBox(width: 8),
          OutlinedButton(
            onPressed: onTime,
            child: Text(
              context.time(TimeOfDay.fromDateTime(time!)),
              style: const TextStyle(
                fontFeatures: [FontFeature.tabularFigures()],
              ),
            ),
          ),
        ],
      ],
    ),
  );
}
