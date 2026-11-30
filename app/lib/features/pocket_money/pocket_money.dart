/// The public file of pocket money, the module `pocket_money` (ADR-024): what another
/// module that names `pocket_money` under `uses` may import from it, and nothing else. No
/// module uses `pocket_money` today, so it exports nothing.
///
/// An import of any other file of this module from another module fails
/// `scripts/module-boundaries.test.mjs`; a new need adds a name here.
library;
