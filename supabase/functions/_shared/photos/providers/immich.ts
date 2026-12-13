// Immich (https://immich.app), a self-hosted photo library: pictures by date, by album, at
// random, and their previews, with an API key the family makes in its own Immich.
//
// Written on 2026-12-13 from Immich's public interface description (the OpenAPI file of the
// releases 2.7.5 and 3.4.2 and of the main branch, 4.0.0-rc.0) and the pages in `docs`. The
// fixtures in ./fixtures/ are written by hand from that description. NOT checked against a
// running Immich: no request of this file has been sent to one.
//
// What the description says, and what this file relies on:
// - Every path is under `/api`; the key travels in the header `x-api-key`. The key needs the
//   permissions `asset.read` (both searches), `asset.view` (the pictures) and `album.read`.
// - The searches take the flat fields used here (`type`, `takenAfter`, `takenBefore`,
//   `albumIds`, `order`, `page`, `size`) in all three versions. From 3.x on they are marked
//   deprecated in favour of `filter`, `orderBy` and `cursor`, which 2.x does not know; when a
//   release drops the flat ones, this file changes. Until then one body serves 2.x to 4.0-rc.
// - Since 3.0 a search without `visibility` answers with every visibility but `locked` (the
//   migration post in `docs`); 2.x answered with the timeline only. Both searches therefore
//   ask for `visibility: "timeline"`, and the answer is filtered again here.
// - A page of results ends in `assets.nextPage`, the next page's number as a string, or null.
// - `localDateTime` is the camera's local time written as if it were UTC; `fileCreatedAt` is
//   the real instant. `takenAfter`/`takenBefore` are compared with the real instant, so a day
//   is asked with twelve hours of margin on both sides and cut by `localDateTime` afterwards:
//   a picture counts for the day its camera showed.
// - A picture is `GET /api/assets/{id}/thumbnail?size=thumbnail|preview`. The description
//   declares its answer as `application/octet-stream`; a server is expected to name the real
//   type (image/webp or image/jpeg). An answer without an image type is accepted only when its
//   first bytes are those of a JPEG, WebP or PNG file.
//
// The library is sent dates, the chosen album's id and picture ids, nothing else (ADR-025,
// point 6). With an album chosen, the lists hold only that album; a picture is fetched by its
// id, which only a list could have given a device.
import {
  type ImageQuery,
  type OnThisDayQuery,
  type Photo,
  type PhotoAlbum,
  type PhotoContext,
  type PhotoImage,
  type PhotoProvider,
  type PhotoSet,
  ProviderError,
  type RandomQuery,
  type RangeQuery,
} from "../types.ts";
import { fetchBytes, fetchJson, toBase64, under } from "../http.ts";

const ID = "immich";

/** An Immich id (assets, albums): a UUID. Nothing else is ever put into a path or a filter. */
export const UUID = /^[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}$/i;

/** Assets asked per page (Immich allows 1000; a page with EXIF must stay well under 2 MB). */
export const PAGE_SIZE = 200;
/** The most pages one range is followed, and one day of the memories. */
export const MAX_RANGE_PAGES = 6;
export const MAX_DAY_PAGES = 2;
/** The margin around a day: the camera's local time may be half a day off the real instant. */
export const MARGIN_MS = 12 * 3600 * 1000;
/** Memories: the most years, the most pictures a year, and how many days are asked at once. */
export const MAX_YEARS = 15;
export const MAX_PER_YEAR = 12;
export const YEARS_AT_ONCE = 5;
export const MAX_ALBUMS = 500;
export const MAX_RANDOM = 50;
export const MAX_RANGE = 200;

const DAY_MS = 24 * 3600 * 1000;

// ---------------------------------------------------------------- dates

/** Midnight UTC of a `YYYY-MM-DD` that is a real calendar date, in ms; else `bad_answer`. */
function dayMs(date: string): number {
  const m = /^(\d{4})-(\d{2})-(\d{2})$/.exec(date);
  if (!m) throw new ProviderError("bad_answer");
  const ms = Date.UTC(Number(m[1]), Number(m[2]) - 1, Number(m[3]));
  if (Number.isNaN(ms) || new Date(ms).toISOString().slice(0, 10) !== date) throw new ProviderError("bad_answer");
  return ms;
}

const isLeap = (y: number) => (y % 4 === 0 && y % 100 !== 0) || y % 400 === 0;
const pad = (n: number, width = 2) => String(n).padStart(width, "0");

/**
 * The same day `yearsAgo` years before `date` (`YYYY-MM-DD`); 29 February becomes 28 February
 * in a year without one. Null before the year 1.
 */
export function sameDayYearsAgo(date: string, yearsAgo: number): string | null {
  dayMs(date);
  const year = Number(date.slice(0, 4)) - yearsAgo;
  if (year < 1) return null;
  const monthDay = date.slice(5);
  return `${pad(year, 4)}-${monthDay === "02-29" && !isLeap(year) ? "02-28" : monthDay}`;
}

/** What is asked for the local dates from..to: the real instants, with the margin. */
export function windowOf(from: string, to: string): { takenAfter: string; takenBefore: string } {
  return {
    takenAfter: new Date(dayMs(from) - MARGIN_MS).toISOString(),
    takenBefore: new Date(dayMs(to) + DAY_MS + MARGIN_MS).toISOString(),
  };
}

// ---------------------------------------------------------------- answers

const record = (v: unknown): Record<string, unknown> | null =>
  v !== null && typeof v === "object" && !Array.isArray(v) ? v as Record<string, unknown> : null;

const LOCAL_TIME = /^\d{4}-\d{2}-\d{2}T\d{2}:\d{2}:\d{2}/;

const size = (v: unknown): number | null =>
  typeof v === "number" && Number.isInteger(v) && v > 0 && v <= 100_000 ? v : null;

/**
 * One asset of an answer as a picture, or null for what is never listed: anything but a still
 * image, the trash, the archive, hidden and locked pictures, and an entry without an id or a date.
 */
export function parseAsset(raw: unknown): Photo | null {
  const a = record(raw);
  if (!a || typeof a.id !== "string" || !UUID.test(a.id)) return null;
  if (a.type !== "IMAGE") return null;
  if (a.isTrashed === true || a.isArchived === true) return null;
  if (a.visibility !== undefined && a.visibility !== null && a.visibility !== "timeline") return null;

  const taken = [a.localDateTime, a.fileCreatedAt].find((t) => typeof t === "string" && LOCAL_TIME.test(t));
  if (typeof taken !== "string") return null;
  const photo: Photo = { provider: ID, id: a.id.toLowerCase(), taken_at: taken.slice(0, 19) };

  // The asset's own size first; else the EXIF one, turned for a camera held on its side.
  let width = size(a.width);
  let height = size(a.height);
  if (width === null || height === null) {
    const exif = record(a.exifInfo);
    width = size(exif?.exifImageWidth);
    height = size(exif?.exifImageHeight);
    const turned = typeof exif?.orientation === "string" && ["5", "6", "7", "8"].includes(exif.orientation);
    if (turned) [width, height] = [height, width];
  }
  if (width !== null && height !== null) {
    photo.width = width;
    photo.height = height;
  }
  return photo;
}

/** The pictures of a list of assets; an answer that is not a list is `bad_answer`. */
export function parseAssets(items: unknown): Photo[] {
  if (!Array.isArray(items)) throw new ProviderError("bad_answer");
  return items.flatMap((item) => parseAsset(item) ?? []);
}

/** One page of `POST /api/search/metadata`: its pictures and the next page's number, if any. */
export function parseSearchPage(json: unknown): { photos: Photo[]; next: number | null } {
  const assets = record(record(json)?.assets);
  if (!assets) throw new ProviderError("bad_answer");
  const photos = parseAssets(assets.items);
  const raw = assets.nextPage;
  const next = typeof raw === "string" && /^\d{1,6}$/.test(raw)
    ? Number(raw)
    : typeof raw === "number" && Number.isInteger(raw)
    ? raw
    : null;
  return { photos, next: next !== null && next > 1 ? next : null };
}

/** `GET /api/albums`: id, name and count, by name, at most 500. */
export function parseAlbums(json: unknown): PhotoAlbum[] {
  if (!Array.isArray(json)) throw new ProviderError("bad_answer");
  const albums: PhotoAlbum[] = [];
  for (const raw of json) {
    const a = record(raw);
    if (!a || typeof a.id !== "string" || !UUID.test(a.id)) continue;
    const name = typeof a.albumName === "string" ? a.albumName.replace(/\s+/g, " ").trim().slice(0, 120) : "";
    const count = typeof a.assetCount === "number" && Number.isInteger(a.assetCount) && a.assetCount >= 0
      ? a.assetCount
      : 0;
    albums.push({ id: a.id.toLowerCase(), name: name === "" ? "–" : name, count });
  }
  albums.sort((x, y) => x.name.localeCompare(y.name, "en", { sensitivity: "base", numeric: true }) || (x.id < y.id ? -1 : 1));
  return albums.slice(0, MAX_ALBUMS);
}

/** At most `n` of the list, spread evenly over it, in its order. */
export function spread<T>(list: T[], n: number): T[] {
  if (list.length <= n) return list;
  if (n === 1) return [list[Math.floor(list.length / 2)]];
  return Array.from({ length: n }, (_, i) => list[Math.round(i * (list.length - 1) / (n - 1))]);
}

/** The type of a picture from its first bytes, for an answer that names none. */
function sniff(bytes: Uint8Array): string | null {
  const at = (i: number, ...expected: number[]) => expected.every((b, k) => bytes[i + k] === b);
  if (at(0, 0xff, 0xd8, 0xff)) return "image/jpeg";
  if (at(0, 0x89, 0x50, 0x4e, 0x47, 0x0d, 0x0a, 0x1a, 0x0a)) return "image/png";
  if (at(0, 0x52, 0x49, 0x46, 0x46) && at(8, 0x57, 0x45, 0x42, 0x50)) return "image/webp";
  return null;
}

// ---------------------------------------------------------------- calls

function headers(ctx: PhotoContext, json: boolean): Record<string, string> {
  // A key that could not be a header value is a key the library would refuse.
  if (ctx.key === null || !/^[\x21-\x7e]{1,300}$/.test(ctx.key)) throw new ProviderError("unauthorized");
  const h: Record<string, string> = { "x-api-key": ctx.key, "Accept": json ? "application/json" : "image/*" };
  if (json) h["Content-Type"] = "application/json";
  return h;
}

/** The album filter. An album that is not an Immich id is refused, never widened to everything. */
function albumFilter(ctx: PhotoContext): { albumIds?: string[] } {
  if (ctx.album === null) return {};
  if (!UUID.test(ctx.album)) throw new ProviderError("bad_answer");
  return { albumIds: [ctx.album] };
}

function post(ctx: PhotoContext, path: string, body: Record<string, unknown>): Promise<unknown> {
  return fetchJson(ctx, under(ctx.base, path), {
    method: "POST",
    headers: headers(ctx, true),
    body: JSON.stringify(body),
  });
}

/** The pictures whose local date is from..to, oldest first, at most `limit`, over at most `maxPages`. */
async function between(
  ctx: PhotoContext,
  from: string,
  to: string,
  limit: number,
  maxPages: number,
): Promise<Photo[]> {
  const window = windowOf(from, to);
  const album = albumFilter(ctx);
  const seen = new Set<string>();
  const photos: Photo[] = [];
  let page = 1;
  for (let asked = 0; asked < maxPages; asked++) {
    const answer = parseSearchPage(
      await post(ctx, "/api/search/metadata", {
        type: "IMAGE",
        visibility: "timeline",
        ...window,
        ...album,
        withExif: true,
        order: "asc",
        size: PAGE_SIZE,
        page,
      }),
    );
    for (const photo of answer.photos) {
      const date = photo.taken_at.slice(0, 10);
      if (date < from || date > to || seen.has(photo.id)) continue;
      seen.add(photo.id);
      photos.push(photo);
    }
    if (photos.length >= limit || answer.next === null || answer.next <= page) break;
    page = answer.next;
  }
  photos.sort((a, b) => (a.taken_at < b.taken_at ? -1 : a.taken_at > b.taken_at ? 1 : 0));
  return photos;
}

const clamp = (n: number, min: number, max: number) => Math.min(max, Math.max(min, Math.trunc(n) || min));

async function range(q: RangeQuery, ctx: PhotoContext): Promise<Photo[]> {
  if (dayMs(q.from) > dayMs(q.to)) throw new ProviderError("bad_answer");
  const limit = clamp(q.limit, 1, MAX_RANGE);
  return (await between(ctx, q.from, q.to, limit, MAX_RANGE_PAGES)).slice(0, limit);
}

async function onThisDay(q: OnThisDayQuery, ctx: PhotoContext): Promise<PhotoSet[]> {
  const years = clamp(q.years, 1, MAX_YEARS);
  const perYear = clamp(q.perYear, 1, MAX_PER_YEAR);
  const days: { years_ago: number; day: string }[] = [];
  for (let ago = 1; ago <= years; ago++) {
    const day = sameDayYearsAgo(q.date, ago);
    if (day !== null) days.push({ years_ago: ago, day });
  }
  const sets: PhotoSet[] = [];
  for (let i = 0; i < days.length; i += YEARS_AT_ONCE) {
    const batch = days.slice(i, i + YEARS_AT_ONCE);
    const answers = await Promise.all(
      batch.map(({ day }) => between(ctx, day, day, Number.MAX_SAFE_INTEGER, MAX_DAY_PAGES)),
    );
    batch.forEach(({ years_ago }, k) => {
      if (answers[k].length > 0) sets.push({ years_ago, photos: spread(answers[k], perYear) });
    });
  }
  return sets;
}

async function random(q: RandomQuery, ctx: PhotoContext): Promise<Photo[]> {
  const count = clamp(q.count, 1, MAX_RANDOM);
  const json = await post(ctx, "/api/search/random", {
    type: "IMAGE",
    visibility: "timeline",
    ...albumFilter(ctx),
    withExif: true,
    size: count,
  });
  return parseAssets(json).slice(0, count);
}

async function image(q: ImageQuery, ctx: PhotoContext): Promise<PhotoImage> {
  if (!UUID.test(q.id)) throw new ProviderError("bad_answer");
  const url = under(ctx.base, `/api/assets/${q.id.toLowerCase()}/thumbnail`, {
    size: q.size === "preview" ? "preview" : "thumbnail",
  });
  const { bytes, contentType } = await fetchBytes(ctx, url, { headers: headers(ctx, false) });
  if (bytes.length === 0) throw new ProviderError("bad_answer");
  const mime = /^image\/[a-z0-9.+-]{1,40}$/.test(contentType)
    ? contentType
    : contentType === "" || contentType === "application/octet-stream"
    ? sniff(bytes)
    : null;
  if (mime === null) throw new ProviderError("bad_answer");
  return { image_base64: toBase64(bytes), mime };
}

async function albums(ctx: PhotoContext): Promise<PhotoAlbum[]> {
  return parseAlbums(await fetchJson(ctx, under(ctx.base, "/api/albums"), { headers: headers(ctx, true) }));
}

async function test(ctx: PhotoContext): Promise<void> {
  const json = await post(ctx, "/api/search/random", {
    type: "IMAGE",
    visibility: "timeline",
    ...albumFilter(ctx),
    size: 1,
  });
  if (!Array.isArray(json)) throw new ProviderError("bad_answer");
}

export const immich: PhotoProvider = {
  id: ID,
  name: "Immich",
  homepage: "https://immich.app",
  key_url: null, // made in the family's own Immich: Account Settings → API Keys
  needs_key: true,
  needs_address: true,
  receives: ["dates", "album", "picture_ids"],
  docs_url: "https://api.immich.app/getting-started",
  // A wall that shows a picture every 20 seconds all day asks about 4,500 times; this guards
  // a loop on a device, not ordinary use (ADR-025, point 8).
  budget: { per_day: 20_000 },
  docs: [
    "https://github.com/immich-app/immich/blob/main/open-api/immich-openapi-specs.json (4.0.0-rc.0, and the tags v3.4.2 and v2.7.5; read 2026-12-13)",
    "https://immich.app/blog/v3-migration (read 2026-12-13)",
    // The pages below show the same OpenAPI file; it was read as the file, not as these pages.
    "https://api.immich.app/endpoints/search/searchAssets (read 2026-12-13)",
    "https://api.immich.app/endpoints/search/searchRandom (read 2026-12-13)",
    "https://api.immich.app/endpoints/assets/viewAsset (read 2026-12-13)",
    "https://api.immich.app/endpoints/albums/getAllAlbums (read 2026-12-13)",
  ],
  validId: (id) => UUID.test(id),
  range,
  onThisDay,
  random,
  image,
  albums,
  test,
};
