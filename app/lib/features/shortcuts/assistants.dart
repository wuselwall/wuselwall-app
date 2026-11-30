/// The public file of Siri and the assistants, the module `assistants` (ADR-024): what
/// another module that names `assistants` under `uses` may import from it, and nothing
/// else. No module uses `assistants` today, so it exports nothing.
///
/// An import of any other file of this module from another module fails
/// `scripts/module-boundaries.test.mjs`; a new need adds a name here.
library;
