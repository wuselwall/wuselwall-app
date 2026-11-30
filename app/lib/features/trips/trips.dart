/// The public file of the trips (Reisen), the module `trips` (ADR-024): what another module
/// that names `trips` under `uses` may import from it, and nothing else. Today the rituals
/// do.
///
/// An import of any other file of this module from another module fails
/// `scripts/module-boundaries.test.mjs`; a new need adds a name here.
library;

export 'package:wuselwall/features/trips/application/trip_providers.dart'
    show tripTodayProvider;
