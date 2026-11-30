import 'dart:async';
import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:wuselwall/app/router.dart';
import 'package:wuselwall/core/l10n/l10n.dart';
import 'package:wuselwall/features/calendar/domain/calendar_models.dart';
import 'package:wuselwall/features/trips/application/trip_providers.dart';
import 'package:wuselwall/features/trips/ui/trip_import_sheet.dart';

/// "Reise öffnen" under the editor's note that a trip's appointment is changed on the
/// trip (specs/30). Nothing for another event, or where trips are not on offer.
class OpenTripButton extends ConsumerWidget {
  const OpenTripButton({required this.event, super.key});

  final CalendarEvent event;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final tripId = event.tripId;
    if (tripId == null || !ref.watch(tripsOfferedProvider)) {
      return const SizedBox.shrink();
    }
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        const SizedBox(height: 16),
        FilledButton(
          key: const ValueKey('trip-event-open'),
          onPressed: () => context.pushReplacement(Routes.tripPath(tripId)),
          child: Text(context.l10n.tripCalendarOpen),
        ),
      ],
    );
  }
}

/// "Zur Reise hinzufügen": the file's events become entries of an upcoming trip.
class TripImportButton extends StatelessWidget {
  const TripImportButton({required this.bytes, this.filled = false, super.key});

  final Uint8List bytes;
  final bool filled;

  @override
  Widget build(BuildContext context) {
    void open() => unawaited(addCalendarFileToTrip(context, bytes));
    final label = Text(context.l10n.tripImportAction);
    return filled
        ? FilledButton(
            key: const ValueKey('import-event-to-trip'),
            onPressed: open,
            child: label,
          )
        : OutlinedButton(
            key: const ValueKey('import-event-to-trip'),
            onPressed: open,
            child: label,
          );
  }
}
