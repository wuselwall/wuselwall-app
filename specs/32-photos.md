# 32 — Photos

Issue #410, [ADR-025](adr/ADR-025-photo-sources.md). A module (`photos`, ADR-024), off by
default. A family connects its own photo library to its server and sees its pictures in three
places: a slideshow on the idle wall, the memories of the day, and the pictures of a trip.

Requirements: FR-11 in [02](02-requirements.md).

## Words

- **Source**: a photo library a guardian connected. One plug-in on the server per kind
  (`immich` first). A household has at most one row per kind; the first enabled one answers.
- **Picture**: one still image of a source: an opaque id, the local date and time it was taken
  and its size. Videos, trashed and archived pictures are never listed.
- **Set**: a titled list of pictures the app shows together: *Vor 3 Jahren*, a trip.

## What a family sees

### The settings page (guardian)

Einstellungen → *Fotos* (a settings group of its own, `/settings/photos`, shown while the
module is on and the server knows it; the source card is the module's tile, the switches are
ordinary setting rows, so Basic/Advanced and the settings search apply):

- A card per source kind the server knows (`catalogue`). Immich: *Adresse* (https), *API-Schlüssel*
  (write-only, shown as `…abcd`), *Verbinden*, then *Testen* and *Trennen*. A failed test names
  the reason (address refused, key refused, not reachable, unexpected answer).
- *Album*: *Alle Fotos* or one album of the source (`albums`). The page says once, above the
  card: everyone in the family, the wall included, can see these pictures.
- Switches (household settings): *Diashow an der Wand* (`photos.screensaver`, on),
  *Nach … Minuten* (`photos.screensaver_minutes`, 2–60, default 5, Advanced), *Erinnerungen*
  (`photos.memories`, on), *Fotos nach einer Reise* (`photos.trip_weeks`, 0–12 weeks, default 4,
  Advanced; 0 switches them off).

An adult who is not a guardian sees the state read-only. Children and the wall have no settings
page for it.

### The wall's slideshow

On a kiosk and on a shared tablet showing the family display, with `photos.screensaver` on, a
connected source and outside the night hours: after `photos.screensaver_minutes` without a
touch the slideshow covers the display. One picture at a time, fitted inside the screen on a
dark ground (never cropped), cross-faded every 20 seconds, with one caption line at the bottom
start (the set's title and the picture's date) and the clock at the bottom end. Any touch ends
it and is not passed on to the week underneath. It also ends when the night hours begin and
when a detail or a sheet is open it does not start.

The order: today's sets first (memories, recent trips), each picture once, then random
pictures of the source, fetched 30 at a time. A picture that fails to load is skipped; after
three failures in a row, or when the source is off, without its key or at its ceiling, the slideshow ends and is tried again after the next idle period.
`?still=1` (screenshots) shows the first picture without fading.

### Memories

With `photos.memories` on: pictures taken on today's date in earlier years, one set per year
(*Vor 1 Jahr*, *Vor 5 Jahren*), at most 12 pictures a year and 15 years back. On Heute (adult
register and the kid homes) a card *Erinnerungen* shows up to four small pictures of today's
sets and opens the viewer. A day without any shows no card.

### Trip pictures

With the module `trips` on: a trip with dates that started in the past gets a section *Fotos*
on its page: the pictures taken from its first to its last day (up to 200, and the first 60
days of a longer trip), as a grid that opens the viewer. For `photos.trip_weeks` weeks after a planned or fixed trip ended, and while it runs, the trip is also one of
today's sets (titled with the trip's title), so it appears on the memories card, on the kid
homes and in the wall's slideshow.

Trips contribute their sets through the photos module's slot `photos.sets` (asynchronous: the
trips have to load first); the photos module does not know trips.

### The viewer

`/photos/view` (any register): the sets of the day or one set, one picture at a time, swiped
sideways, the title and date as a caption, a close button. Read-only: no share, no download,
no delete.

## Server

### Tables (migration `20261213120000_photos.sql`)

All RLS enabled and forced. `photo_source` is under `app.module_guard(…, 'photos')`;
`photo_secret` has the guard's write trigger and, like `service_secret`, no policy for a device
role at all.

- `app.photo_source (household_id, provider, enabled, base_url, album_id, album_name, has_key,
  key_hint, last_ok_at, last_error, calls_day, calls_today, updated_at, updated_by_profile_id)`,
  primary key `(household_id, provider)`. Read by every device of the household through the view
  `api.photo_sources` **without `base_url`**: the device role's grant names every column but
  that one (a later column needs its own grant). `api.photo_source_admin(actor)` gives a
  guardian the address.
- `app.photo_secret (household_id, provider, secret)`: no policy for a device role, no grant.

### Functions

- `api.photo_source_set(p_actor, p_provider, p_config jsonb)` (guardian, not a kiosk, module on):
  keys `enabled` (boolean), `base_url` (string: `https://host[:port][/path]`, at most 200
  characters, no userinfo, query or fragment; '' is refused), `key` (a string stores it, '' removes it,
  absent keeps it), `album` (`{id, name}` or null for the whole library; id 1–100 characters of
  `[A-Za-z0-9_-]`, name 1–120). A new row needs `base_url`. Changing `base_url` without sending
  a key removes the stored key (a key is never sent to an address it was not typed for)
  and clears the album unless the call sends one. The address is stored lower-case in scheme
  and host, without a trailing slash. A new source starts switched off unless `enabled` is sent.
  The audit row holds neither the key nor the address (`set`, `changed`, `removed`): every
  device reads the audit. Broadcasts `settings`.
- `api.photo_source_admin(p_actor)` (guardian, not a kiosk): `[{provider, base_url}]`; `[]` while
  the module is off.
- `api.photo_request(p_actor, p_admin boolean)`: the door of the Edge Function, run as the
  caller. Any live device of the household, children included (`app.actor`), and the wall or a
  shared device with nobody acting (`p_actor` null), module on. With `p_admin` an actor who is
  a guardian, not on a kiosk. Answers `{household_id, sources: [{provider,
  base_url, album_id, has_key, calls_today}]}`: the enabled sources (for `p_admin` all of them).
  Security definer, so it may read `base_url`; the Edge Function never returns it to a device.
- Service role only: `api.photo_secrets(p_household)` → `{provider: key}` of every source with
  a key, enabled or not (a guardian tests a source before switching it on; the door decides
  which sources a request may use), `{}` while the module is off;
  `api.photo_report(p_household, p_provider, p_calls int, p_ok boolean, p_error text)` adds
  0–1000 calls to the day's counter and records the outcome → `{calls_today}`.
- Settings: `module.photos` (off), `photos.screensaver`, `photos.screensaver_minutes`,
  `photos.memories`, `photos.trip_weeks`.
- Export: `photo_source` (with the address: only a guardian exports) without `calls_day`, `calls_today`, `last_ok_at`, `last_error`;
  `photo_secret` never. `api.server_info` announces the feature `photos`.
- Errors: `WW-PHO-001` photo source invalid (`photo_invalid`); `WW-MOD-001` while the module is
  off; `42501` `guardian_required`, `kiosk_forbidden`, `service_role_required`, `device_revoked`.

### Edge Function `photos`

`POST {action, actor_profile_id?, …}`. The caller is verified by Auth, then by
`api.photo_request` as the caller; only then does the service role read the key. Errors are
`{error: code}`: `photos_off` (module off or no enabled source), `photos_key_missing`,
`photos_limit`, `photos_failed`, `invalid_request`.

| Action | Who | Request | Answer |
|---|---|---|---|
| `catalogue` | any signed-in device | | `{providers: [{id, name, homepage, key_url, needs_key, needs_address, receives, docs_url}]}` |
| `test` | guardian | `provider` | `{ok: true}` or `{ok: false, error}` with the short reason (`unauthorized`, `unreachable`, `forbidden_host`, `timeout`, `bad_answer`, `http_<n>`, …) |
| `albums` | guardian | `provider` | `{albums: [{id, name, count}]}` (at most 500, by name) |
| `memories` | household | `date` (YYYY-MM-DD, the device's today) | `{sets: [{years_ago, photos: [Photo]}]}`, newest year first |
| `range` | household | `from`, `to` (YYYY-MM-DD, at most 60 days), `limit` (1–200, default 60) | `{photos: [Photo]}`, oldest first |
| `random` | household | `count` (1–50, default 30) | `{photos: [Photo]}` |
| `image` | household | `provider`, `id`, `size` (`thumb` or `preview`) | `{image_base64, mime}` |

`Photo` is `{provider, id, taken_at, width?, height?}`; `taken_at` is the local date and time
the picture was taken, `YYYY-MM-DDTHH:MM:SS`, without a zone.

The runner (`_shared/photos/runner.ts`) uses the first enabled source whose plug-in exists,
reads its key once, counts every call to the library (`photo_report`), and refuses past the
plug-in's `per_day`. A plug-in gets `{key, base, album, fetch, signal}`; `fetch` reaches only
`base`'s origin (https, public address checked before each call with `assertPublicHost`, no
redirects, capped body: 2 MB for JSON, 6 MB for a picture).

### The Immich plug-in

`_shared/photos/providers/immich.ts`, written from Immich's OpenAPI description (read for 2.7, 3.4 and 4.0-rc), not checked against a
running Immich. Key in
the header `x-api-key`; the key needs `asset.read`, `asset.view` and `album.read`.

| Need | Call |
|---|---|
| range, memories | `POST /api/search/metadata` `{type: "IMAGE", visibility: "timeline", takenAfter, takenBefore, albumIds?, withExif, size, page, order: "asc"}`; pages follow `assets.nextPage` |
| random | `POST /api/search/random` `{type: "IMAGE", visibility: "timeline", size, albumIds?}` |
| picture | `GET /api/assets/{id}/thumbnail?size=thumbnail` or `preview` |
| albums | `GET /api/albums` |
| test | `POST /api/search/random` with size 1 |

A day is asked with half a day of margin on both sides and then cut by the picture's
`localDateTime`, so a picture counts for the day its camera showed. Memories ask one day per
year, five years at a time; of a day with more than twelve pictures, twelve spread over the day
are taken. Pictures with `isTrashed`, `isArchived` or a `visibility` other than `timeline` are
dropped (since Immich 3 a search without `visibility` also answers archived and hidden ones, so
the question names it too). A range is at most 60 days; the app asks for the first 60 days of a
longer trip.

Known limits: the flat search fields are deprecated since Immich 3 in favour of `filter` and a
cursor and still accepted in 4.0-rc; when a release drops them the plug-in changes. A picture is
fetched by its id, so with an album chosen a device that knew the id of a picture outside the
album would still get it; ids reach a device only through the lists, which keep to the album.
The ceiling is 20,000 calls a day (a wall changing its picture every 20 seconds all day makes
about 4,500).

## App

Folder `app/lib/features/photos/`, module `photos` (`uses: []`), public file `photos.dart`.
Trips name `photos` under `uses` and import only the public file: the slot `photoSetsSlot`,
`PhotoSetRequest` and the widget `PhotoRangeSection`.

- Core gets one new slot, `boardIdleSlot` (`board.idle`): what covers the family display after
  an idle time. The family display owns the timer, the touch that ends it and the night rule;
  the module gives the minutes (null: never) and the widget.
- The memories card is a `todayMomentSlot` contribution and a kid-home contribution.
- Pictures are loaded through the repository into an in-memory store of at most 40 pictures
  (`photoBytesProvider`); nothing is written to the read cache.
- The demo (`main_demo.dart`) has a painted in-memory source, so the guide's screenshots show
  no real person.
