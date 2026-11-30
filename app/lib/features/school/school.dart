/// The public file of the Stundenplan, the module `school` (ADR-024): what another module
/// that names `school` under `uses` may import from it, and nothing else. No module uses
/// `school` today, so it exports nothing.
///
/// An import of any other file of this module from another module fails
/// `scripts/module-boundaries.test.mjs`; a new need adds a name here.
library;
