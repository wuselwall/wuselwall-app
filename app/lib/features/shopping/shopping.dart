/// The public file of the shopping list (Einkaufen), the module `shopping` (ADR-024): what
/// another module that names `shopping` under `uses` may import from it, and nothing else.
/// Today the meal plan and the trips do.
///
/// An import of any other file of this module from another module fails
/// `scripts/module-boundaries.test.mjs`; a new need adds a name here.
library;

export 'package:wuselwall/features/shopping/application/starter_providers.dart'
    show starterTagFor;
