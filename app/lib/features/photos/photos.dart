/// The public file of the photos, the module `photos` (ADR-024, specs/32): what another
/// module that names `photos` under `uses` may import from it, and nothing else. Today
/// the trips do: they add a trip that just ended to today's sets and show a trip's
/// pictures on its page.
///
/// An import of any other file of this module from another module fails
/// `scripts/module-boundaries.test.mjs`; a new need adds a name here.
library;

export 'package:wuselwall/features/photos/application/photos_slots.dart'
    show PhotoSetRequest, photoSetsSlot;
export 'package:wuselwall/features/photos/ui/photo_range_section.dart'
    show PhotoRangeSection;
