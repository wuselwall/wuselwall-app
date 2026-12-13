# Architecture Decision Records

Short records of the decisions that constrain everything else, kept so that a future
session — yours or an AI's — can see not just what was chosen but what was rejected and
why. When a decision changes, add a new ADR that supersedes the old one rather than
editing it. The value is in the trail.

| # | Decision | Status |
|---|---|---|
| [001](ADR-001-calendar-backbone.md) | Own database as calendar source of truth, ICS feed outward | Accepted |
| [002](ADR-002-build-vs-assemble.md) | One self-built application rather than composed open-source services | Accepted |
| [003](ADR-003-technology-stack.md) | TypeScript end to end: SvelteKit, Drizzle, PostgreSQL | Superseded by 010 |
| [004](ADR-004-identity-model.md) | Device sessions with tap-to-switch profiles and a guardian PIN | Accepted, amended by 010 and 014 |
| [005](ADR-005-hosting.md) | Self-hosted on a German VPS with Docker Compose and Caddy | Superseded by 013 |
| [006](ADR-006-offline-strategy.md) | Server-authoritative data; an offline queue for the shopping list only | Accepted, amended by 010 |
| [007](ADR-007-assistant-integration.md) | Remote MCP server over Streamable HTTP; Shortcuts for Siri today | Accepted, amended by 010 |
| [008](ADR-008-school-timetable-model.md) | Stundenplan as a projected pattern, not stored events | Accepted |
| [009](ADR-009-event-kinds-and-presence.md) | Presence as an event kind; the week board driven by an explicit flag | Accepted |
| [010](ADR-010-flutter-and-self-hosted-supabase.md) | Flutter clients on a self-hosted Supabase backend | Accepted, amended by 012, 013, 014, 015 and 018 |
| [011](ADR-011-native-distribution-and-ci-cd.md) | Native app distribution (TestFlight, Play internal) and the CI/CD pipeline | Accepted, amended by 012, 013, 014 and 015 |
| [012](ADR-012-product-name.md) | Product name WuselWall, its identifiers, logo and mascot | Accepted, amended by 020 |
| [013](ADR-013-self-hosted-compose-stack.md) | Self-hosted Supabase on the official compose stack; no separate dev and prod | Accepted, amended by 014, 017 and 018 |
| [014](ADR-014-self-service-onboarding.md) | Self-service households; adults sign in with email (Apple and Google removed 2026-10-17); devices pair from a parent's phone | Accepted, amended by 015, 017 and 018, and on 2026-10-17 |
| [015](ADR-015-saas-and-self-hosted-flavours.md) | Two flavours: WuselWall Cloud on hosted Supabase, and self-hosted; public store listings | Superseded by 018 (store listings and no captcha stand) |
| [016](ADR-016-public-website.md) | A public website at the root (Astro, own compose project); the Flutter web app moves to /app/ | Accepted, superseded in part by 017, amended by 018 |
| [017](ADR-017-wuselwall-app-domain.md) | The domain wuselwall.app for the website, the docs and the links | Accepted |
| [018](ADR-018-self-hosted-only.md) | Self-hosted only: the store app connects to any WuselWall server; no WuselWall Cloud | Accepted, built 2026-10-14; push transport exception in 022 |
| [019](ADR-019-website-repository-and-docs-pages.md) | Private marketing repository; documentation source stays with the app and targets GitHub Pages | Accepted; documentation hosting activated 2026-10-24 |
| [020](ADR-020-a-lighter-day.md) | A lighter day: joy as a product goal; the mascot Wusel, colour layers (A+) and five family rituals, built before M1.6 | Accepted; implemented, family-trial evidence pending |
| [021](ADR-021-local-matching.md) | Local matching: one bundled dictionary, a layered matcher on device and server, corrections per household; models only bundled, never a service | Accepted; dictionary, matcher and shopping integration built 2026-10-31; other integrations follow |
| [022](ADR-022-encrypted-push-relay.md) | Optional project-operated encrypted push relay; APNs direct for iOS, FCM for Android | Accepted 2026-11-15; implementation pending (#274) |
| [023](ADR-023-opt-in-services.md) | Opt-in services: weather, place search, routes and map pictures from providers a household switches on, called by the family's server with the family's keys; off by default | Accepted 2026-11-15 |
| [024](ADR-024-modules.md) | Modules: features a family switches on and off, compiled in, with manifests, contracts and events between them, and a boundary test; the calendar and Wusel are core | Accepted 2026-11-29; built 2026-11-30: all eight modules behind their switches on the server, every shell reads slots, the allow-list is empty (see "As built") |
| [025](ADR-025-photo-sources.md) | Photo sources: the family's pictures through the family's server, as a module with its own plug-in contract; nothing copied, public https only, Immich first | Proposed 2026-12-13 |

Format: Context · Decision · Alternatives considered · Consequences.
