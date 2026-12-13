import 'package:wuselwall/core/modules/family_module.dart';
import 'package:wuselwall/features/kid/application/kid_slots.dart';
import 'package:wuselwall/features/photos/ui/photo_memories_card.dart';

/// What the photos add to the `kid` shell's slots (ADR-024, specs/32 "Memories"): the
/// card *Erinnerungen* under the greeting, today only, after the family's moments and a
/// parent's answer.
final List<Contribution<Object?>> photosKidContributions = [
  kidUnderGreetingSlot.add(
    (context, ref, day) => [
      if (day.isToday) const PhotoMemoriesCard(kid: true),
    ],
    order: 40,
  ),
];
