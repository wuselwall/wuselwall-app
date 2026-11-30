/// The public file of Ämtli, the module `tasks` (ADR-024): what another module that names
/// `tasks` under `uses` may import from it, and nothing else. The rituals use `tasks` but
/// import nothing from it today, so it exports nothing.
///
/// An import of any other file of this module from another module fails
/// `scripts/module-boundaries.test.mjs`; a new need adds a name here.
library;
