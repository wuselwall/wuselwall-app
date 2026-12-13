import 'package:wuselwall/core/modules/family_module.dart';
import 'package:wuselwall/features/photos/application/photo_providers.dart';
import 'package:wuselwall/features/photos/ui/photo_memories_card.dart';
import 'package:wuselwall/features/today/application/today_slots.dart';

/// What the photos add to the adult Today tab (ADR-024, specs/32 "Memories"): the card
/// *Erinnerungen* among the family's moments, after the rituals' cards.
final List<Contribution<Object?>> photosTodayContributions = [
  todayMomentSlot.add(const PhotoMemoriesCard(), order: 30),
  todayRefreshSlot.add((container) async {
    container
      ..invalidate(photoMemoriesProvider)
      ..invalidate(photoRangeProvider);
  }),
];
