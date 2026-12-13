# ADR-025 — Photo sources: the family's own pictures through the family's server

**Status:** Proposed · 2026-12-13 (issue #410; the owner chose the scope the same day, the text
below is not reviewed yet) · Extends [ADR-023](ADR-023-opt-in-services.md) and
[ADR-018](ADR-018-self-hosted-only.md); a module in the sense of
[ADR-024](ADR-024-modules.md); specified in [32](../32-photos.md).

## Context

The wall is on all day and mostly shows the week. A family asked for its own pictures there: a
slideshow while nobody uses the wall, the photos of this day in earlier years, and the photos of
a trip for the weeks after it, so a child can look at them again.

The pictures live in a photo library outside WuselWall. ADR-023 already lets a family's server
ask third parties, but its contract does not fit:

- Its answers are **public facts** cached without a household. A photo is the most private
  thing the app has shown so far.
- Its door admits **adults only, never the wall**. Photos are for the wall and for children.
- Its hosts are **constants of a plug-in file**. A self-hosted library has an address only the
  family knows.

P8 of [23](../23-roadmap-after-alpha.md) ("no photo sharing, do not become a second
Nextcloud") stands: WuselWall shows pictures from the library a family already has. It
uploads, stores, sends and edits none.

What the four libraries the owner named allow was checked on 2026-12-13:

| Library | A server may read | Decision |
|---|---|---|
| Immich (self-hosted) | Everything needed, with an API key: by date, by album, random, previews | Built first |
| OneDrive (personal) | Yes through Microsoft Graph, with a device-code sign-in, an app registration by the family and a date index the server has to build itself (no filter by date taken) | Later, its own issue |
| iCloud | No API. Only one public shared album through an undocumented web address, possibly without the date taken | Later, best effort, its own issue |
| Google Photos | No. Since 2025-03-31 a third party reads only what it uploaded itself; the Picker hands over single picks for an hour | Not built |

## Decision

1. **Photos are a module** (`photos`), off by default, with its own tables and its own provider
   contract (`supabase/functions/_shared/photos/`). It reuses the ideas of ADR-023 (plug-in
   files, write-only keys, the server makes every call, a door in the database before any
   call), not its tables or its runner.
2. **Only the server contacts the library.** A device asks the family's server for a list or a
   picture; the Edge Function `photos` asks the library with the family's key and passes the
   picture on. No device learns the library's address or key.
3. **Nothing is copied.** The server keeps no picture and no list: it passes them through. A
   device keeps the pictures it shows in memory only, never in the read cache, a file or the
   export. Disconnecting a source ends every picture at once.
4. **Everyone in the household may see the pictures a guardian chose**, the wall and children
   included. The guardian's choice is the source and, within it, one album or the whole
   library. The settings page says so before a source is connected. Only a guardian connects,
   changes or tests a source.
5. **A library's address may be typed by a guardian, and is then held to the rule of the
   calendar feeds**: https only, a public address at every lookup, no redirects, no
   credentials in the address, default port or an explicit one. The owner chose "public https
   only" on 2026-12-13; an Immich that is reachable only inside the home network is not
   supported. The key is sent to that host and to no other.
6. **A library learns only what a query needs**: a date range, an album id, a picture id, a
   size. Never who asked, a name, a trip's title or anything from the calendar. It necessarily
   sees the server's address.
7. **Keys are write-only**, as in ADR-023: `app.photo_secret`, no device role reads it, not in
   the export, the audit or the logs; shown as its last four characters.
8. **A polite ceiling**: the server counts a household's calls to a source per day and stops
   at a ceiling the plug-in declares. It guards a loop on a device, not a bill.

## Alternatives considered

- **A fifth capability of ADR-023** (`photos` in `app.service_provider`). One settings page,
  but the adult-only door, the household-less cache and the fixed hosts would each need an
  exception, and the module `services` would switch the photos off with the weather.
- **The app talks to the library.** Works only for libraries reachable from every device, puts
  the key on a child's phone and on the wall, and breaks ADR-023's second point.
- **Copying pictures to the server** (a cache in storage). Faster and survives an unreachable
  library, but the server then holds a second copy of private pictures, in every backup, with
  its own deletion to get right. Left out until a family needs it.
- **Private addresses for a library on the home network**, by an operator's allow-list or for
  any guardian. Refused for now by the owner; an allow-list can be added without changing the
  model.
- **Signing in with an Apple ID or scraping a Google album.** Needs the account's password on
  the server or breaks without notice; not done.

## Consequences

- A server's outbound hosts now include the library's host of each household that connected
  one.
- The export does not hold pictures; it holds the source's row without its key.
- A picture passes through the Edge Function as base64 inside JSON, like a map picture
  (ADR-023). Previews are about 0.2–1 MB; originals are never fetched.
- The Immich plug-in is written from Immich's public interface description and tested against
  answers recorded by hand from it, not against a running Immich. Its interface changes between
  major versions; a changed interface fails closed (`photos_failed`) and the pages show nothing.
- The website's privacy text needs a sentence on photo sources before a release with this
  feature is announced (its own repository).
