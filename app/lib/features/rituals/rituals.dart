/// The public file of the rituals, the module `rituals` (ADR-024): what another module that
/// names `rituals` under `uses` may import from it, and nothing else. No module uses
/// `rituals` today, so it exports nothing.
///
/// An import of any other file of this module from another module fails
/// `scripts/module-boundaries.test.mjs`; a new need adds a name here.
library;
