// The Immich plug-in against answers written by hand from Immich's OpenAPI description
// (providers/fixtures/immich_*.json); no running Immich was asked. The fetch is always a fake
// behind photoFetch, so a request that leaves the library's address fails here.
import { assert, assertEquals } from "jsr:@std/assert@1.0.19";
import { photoFetch } from "./http.ts";
import {
  immich,
  MAX_RANGE_PAGES,
  parseAlbums,
  parseAsset,
  parseSearchPage,
  sameDayYearsAgo,
  spread,
  windowOf,
} from "./providers/immich.ts";
import { type PhotoContext, ProviderError } from "./types.ts";

const KEY = "immich-key-0123456789";
const BASE = new URL("https://photos.example.org/immich");
const ALBUM = "0000000a-0000-4000-8000-00000000000a";
const uid = (n: number) => `${n.toString(16).padStart(8, "0")}-0000-4000-8000-${n.toString(16).padStart(12, "0")}`;

async function fixture(name: string): Promise<unknown> {
  return JSON.parse(await Deno.readTextFile(new URL(`./providers/fixtures/${name}`, import.meta.url)));
}

type Seen = { url: string; method: string; headers: Headers; body: Record<string, unknown> | null };
type Reply = { status?: number; body?: unknown; bytes?: Uint8Array; headers?: Record<string, string> };

/** A context whose fetch answers through `reply` and records every request. */
function ctxFor(
  reply: (seen: Seen) => Reply | Promise<Reply>,
  opts: { album?: string | null; key?: string | null; base?: URL } = {},
): { ctx: PhotoContext; seen: Seen[] } {
  const seen: Seen[] = [];
  const base = opts.base ?? BASE;
  const raw = (async (input: string | URL | Request, init?: RequestInit) => {
    const s: Seen = {
      url: String(input),
      method: init?.method ?? "GET",
      headers: new Headers(init?.headers),
      body: typeof init?.body === "string" ? JSON.parse(init.body) : null,
    };
    seen.push(s);
    const r = await reply(s);
    const headers = { "content-type": "application/json", ...(r.headers ?? {}) };
    return new Response((r.bytes ?? JSON.stringify(r.body ?? null)) as BodyInit, { status: r.status ?? 200, headers });
  }) as typeof fetch;
  const ctx: PhotoContext = {
    key: opts.key === undefined ? KEY : opts.key,
    base,
    album: opts.album ?? null,
    fetch: photoFetch(base, raw, { resolve: () => Promise.resolve(["93.184.216.34"]) }),
    signal: new AbortController().signal,
  };
  return { ctx, seen };
}

async function codeOf(p: Promise<unknown>): Promise<string> {
  try {
    await p;
  } catch (err) {
    if (err instanceof ProviderError) return err.code;
    throw err;
  }
  throw new Error("expected a ProviderError");
}

/** An image asset as Immich lists it, taken at the local time given (camera at UTC+1). */
function asset(n: number, local: string): Record<string, unknown> {
  const real = new Date(Date.parse(`${local}Z`) - 3600_000).toISOString();
  return { id: uid(n), type: "IMAGE", isTrashed: false, isArchived: false, visibility: "timeline", fileCreatedAt: real, localDateTime: `${local}.000Z`, width: 400, height: 300 };
}
const page = (items: unknown[], nextPage: string | null = null) => ({ assets: { items, count: items.length, nextPage } });

// ---------------------------------------------------------------- the pieces

Deno.test("immich: the declaration", () => {
  assertEquals(immich.id, "immich");
  assertEquals(immich.needs_address, true);
  assertEquals(immich.needs_key, true);
  assertEquals(immich.receives, ["dates", "album", "picture_ids"]);
  assert(immich.budget.per_day > 0);
  assert(immich.docs.length > 0 && immich.docs.every((d) => d.includes("read 2026-12-13")));
  assertEquals(immich.validId(uid(7)), true);
  for (const bad of ["", "7", "../../admin", `${uid(7)}/x`, `${uid(7)}?size=fullsize`, uid(7).replace("-", "")]) {
    assertEquals(immich.validId(bad), false, bad);
  }
});

Deno.test("sameDayYearsAgo: the same day, and 28 February for a 29 February without one", () => {
  assertEquals(sameDayYearsAgo("2026-12-13", 3), "2023-12-13");
  assertEquals(sameDayYearsAgo("2024-02-29", 1), "2023-02-28");
  assertEquals(sameDayYearsAgo("2024-02-29", 4), "2020-02-29");
  assertEquals(sameDayYearsAgo("2024-02-29", 124), "1900-02-28"); // 1900 was no leap year
  assertEquals(sameDayYearsAgo("2024-02-29", 24), "2000-02-29"); // 2000 was one
  assertEquals(sameDayYearsAgo("2025-02-28", 1), "2024-02-28");
});

Deno.test("windowOf: half a day of margin on both sides of the local dates", () => {
  assertEquals(windowOf("2023-12-13", "2023-12-13"), {
    takenAfter: "2023-12-12T12:00:00.000Z",
    takenBefore: "2023-12-14T12:00:00.000Z",
  });
  assertEquals(windowOf("2025-07-12", "2025-07-26"), {
    takenAfter: "2025-07-11T12:00:00.000Z",
    takenBefore: "2025-07-27T12:00:00.000Z",
  });
  let code = "";
  try {
    windowOf("2023-02-30", "2023-03-01");
  } catch (err) {
    code = err instanceof ProviderError ? err.code : "other";
  }
  assertEquals(code, "bad_answer");
});

Deno.test("spread: at most n, evenly over the list, in its order", () => {
  const list = Array.from({ length: 30 }, (_, i) => i);
  assertEquals(spread([1, 2, 3], 12), [1, 2, 3]);
  const twelve = spread(list, 12);
  assertEquals(twelve.length, 12);
  assertEquals([twelve[0], twelve[11]], [0, 29]);
  assertEquals(twelve, [...twelve].sort((a, b) => a - b));
  assertEquals(new Set(twelve).size, 12);
  assertEquals(spread(list, 1), [15]);
});

Deno.test("parseAsset: what is a picture and what is never listed", () => {
  const ok = asset(1, "2023-12-13T09:15:42");
  assertEquals(parseAsset(ok), { provider: "immich", id: uid(1), taken_at: "2023-12-13T09:15:42", width: 400, height: 300 });
  assertEquals(parseAsset({ ...ok, id: uid(1).toUpperCase() })?.id, uid(1));
  for (
    const dropped of [
      { ...ok, type: "VIDEO" },
      { ...ok, type: "OTHER" },
      { ...ok, isTrashed: true },
      { ...ok, isArchived: true },
      { ...ok, visibility: "archive" },
      { ...ok, visibility: "hidden" },
      { ...ok, visibility: "locked" },
      { ...ok, id: "../../admin" },
      { ...ok, id: 7 },
      { ...ok, localDateTime: "yesterday", fileCreatedAt: null },
      null,
      "x",
      [],
    ]
  ) {
    assertEquals(parseAsset(dropped), null, JSON.stringify(dropped));
  }
  // An older server without `visibility` is the timeline; the date falls back to the real instant.
  const { visibility: _v, localDateTime: _l, ...old } = ok;
  assertEquals(parseAsset(old)?.taken_at, "2023-12-13T08:15:42");
  // No size of its own: the EXIF one, turned for a picture taken upright.
  const exif = { exifImageWidth: 4032, exifImageHeight: 3024 };
  const sized = (extra: Record<string, unknown>) => {
    const p = parseAsset({ ...ok, width: null, height: null, ...extra });
    return [p?.width, p?.height];
  };
  assertEquals(sized({ exifInfo: { ...exif, orientation: "1" } }), [4032, 3024]);
  assertEquals(sized({ exifInfo: { ...exif, orientation: "6" } }), [3024, 4032]);
  assertEquals(sized({ exifInfo: { exifImageWidth: 4032, exifImageHeight: null } }), [undefined, undefined]);
  assertEquals(sized({}), [undefined, undefined]);
  assertEquals(sized({ width: -1, height: 2.5 }), [undefined, undefined]);
});

Deno.test("parseSearchPage: the next page as Immich writes it, and answers of another shape", async () => {
  const first = parseSearchPage(await fixture("immich_search_page1.json"));
  assertEquals(first.next, 2);
  assertEquals(first.photos.map((p) => p.id), [uid(1), uid(2), uid(7)]); // the video, the trash, the archive, the hidden one are gone
  assertEquals(parseSearchPage(await fixture("immich_search_page2.json")).next, null);
  assertEquals(parseSearchPage(page([], "17")).next, 17);
  assertEquals(parseSearchPage(page([], "")).next, null);
  assertEquals(parseSearchPage(page([], "abc")).next, null);
  for (const bad of [null, [], {}, { assets: null }, { assets: { items: "x" } }, { assets: { nextPage: null } }]) {
    let code = "";
    try {
      parseSearchPage(bad);
    } catch (err) {
      code = err instanceof ProviderError ? err.code : "other";
    }
    assertEquals(code, "bad_answer", JSON.stringify(bad));
  }
});

Deno.test("parseAlbums: id, name and count, by name, entries without an id left out", async () => {
  assertEquals(parseAlbums(await fixture("immich_albums.json")), [
    { id: uid(105), name: "–", count: 1 },
    { id: uid(102), name: "alltag", count: 3400 },
    { id: uid(104), name: "Ferien 2024", count: 80 },
    { id: uid(101), name: "Ferien 2025", count: 120 },
    { id: uid(103), name: "Zoo", count: 12 },
  ]);
  const many = Array.from({ length: 600 }, (_, i) => ({ id: uid(i + 1), albumName: `A${i}`, assetCount: i }));
  assertEquals(parseAlbums(many).length, 500);
  let code = "";
  try {
    parseAlbums({ albums: [] });
  } catch (err) {
    code = err instanceof ProviderError ? err.code : "other";
  }
  assertEquals(code, "bad_answer");
});

// ---------------------------------------------------------------- range

Deno.test("immich range: asks with the margin, follows the pages and cuts by the camera's date", async () => {
  const pages = [await fixture("immich_search_page1.json"), await fixture("immich_search_page2.json")];
  const { ctx, seen } = ctxFor((s) => ({ body: pages[(s.body?.page as number) - 1] }));
  const photos = await immich.range({ from: "2023-12-13", to: "2023-12-13", limit: 60 }, ctx);

  assertEquals(seen.length, 2);
  for (const [i, s] of seen.entries()) {
    assertEquals(s.url, "https://photos.example.org/immich/api/search/metadata");
    assertEquals(s.method, "POST");
    assertEquals(s.headers.get("x-api-key"), KEY);
    assertEquals(s.headers.get("content-type"), "application/json");
    assertEquals(s.url.includes(KEY), false);
    assertEquals(s.body, {
      type: "IMAGE",
      visibility: "timeline",
      takenAfter: "2023-12-12T12:00:00.000Z",
      takenBefore: "2023-12-14T12:00:00.000Z",
      withExif: true,
      order: "asc",
      size: 200,
      page: i + 1,
    });
  }
  // 23:30 the evening before and 08:00 the morning after are inside the margin and cut;
  // 00:30 (UTC+1) and 20:00 (UTC−8) belong to the day although their instants do not.
  assertEquals(photos, [
    { provider: "immich", id: uid(2), taken_at: "2023-12-13T00:30:00", width: 4032, height: 3024 },
    { provider: "immich", id: uid(7), taken_at: "2023-12-13T09:15:42", width: 3024, height: 4032 },
    { provider: "immich", id: uid(10), taken_at: "2023-12-13T12:00:00", width: 4032, height: 3024 },
    { provider: "immich", id: uid(8), taken_at: "2023-12-13T20:00:00" },
  ]);
});

Deno.test("immich range: the chosen album is the filter, the limit ends the paging", async () => {
  const pages = [await fixture("immich_search_page1.json"), await fixture("immich_search_page2.json")];
  const { ctx, seen } = ctxFor((s) => ({ body: pages[(s.body?.page as number) - 1] }), { album: ALBUM });
  const photos = await immich.range({ from: "2023-12-13", to: "2023-12-13", limit: 2 }, ctx);
  assertEquals(photos.map((p) => p.id), [uid(2), uid(7)]);
  assertEquals(seen.length, 1);
  assertEquals(seen[0].body?.albumIds, [ALBUM]);
});

Deno.test("immich range: an album that is not an Immich id is refused, never the whole library", async () => {
  const { ctx, seen } = ctxFor(() => ({ body: page([]) }), { album: "holidays" });
  assertEquals(await codeOf(immich.range({ from: "2023-12-13", to: "2023-12-13", limit: 5 }, ctx)), "bad_answer");
  assertEquals(await codeOf(immich.random({ count: 5 }, ctx)), "bad_answer");
  assertEquals(await codeOf(immich.onThisDay({ date: "2026-12-13", years: 15, perYear: 12 }, ctx)), "bad_answer");
  assertEquals(await codeOf(immich.test(ctx)), "bad_answer");
  assertEquals(seen.length, 0);
});

Deno.test("immich range: a library that never ends is left after the page cap, a repeated picture counts once", async () => {
  const { ctx, seen } = ctxFor((s) => ({
    body: page([asset(1, "2023-12-13T10:00:00")], String((s.body?.page as number) + 1)),
  }));
  const photos = await immich.range({ from: "2023-12-13", to: "2023-12-13", limit: 200 }, ctx);
  assertEquals(seen.length, MAX_RANGE_PAGES);
  assertEquals(photos.length, 1);
});

Deno.test("immich range: several days come oldest first, whatever order the pages had", async () => {
  const { ctx } = ctxFor(() => ({
    body: page([asset(3, "2025-07-14T08:00:00"), asset(1, "2025-07-12T18:00:00"), asset(2, "2025-07-13T07:00:00"), asset(4, "2025-07-27T00:10:00")]),
  }));
  const photos = await immich.range({ from: "2025-07-12", to: "2025-07-26", limit: 200 }, ctx);
  assertEquals(photos.map((p) => p.id), [uid(1), uid(2), uid(3)]);
});

Deno.test("immich: a refused key, a failing server and a wrong answer are short codes", async () => {
  const q = { from: "2023-12-13", to: "2023-12-13", limit: 5 };
  assertEquals(await codeOf(immich.range(q, ctxFor(() => ({ status: 401, body: { message: "Invalid API key" } })).ctx)), "unauthorized");
  assertEquals(await codeOf(immich.range(q, ctxFor(() => ({ status: 403, body: {} })).ctx)), "unauthorized");
  assertEquals(await codeOf(immich.range(q, ctxFor(() => ({ status: 500, body: {} })).ctx)), "http_500");
  assertEquals(await codeOf(immich.range(q, ctxFor(() => ({ status: 400, body: { message: "Validation failed" } })).ctx)), "http_400");
  assertEquals(await codeOf(immich.range(q, ctxFor(() => ({ bytes: new TextEncoder().encode("<html>") })).ctx)), "bad_answer");
  assertEquals(await codeOf(immich.range(q, ctxFor(() => ({ body: { items: [] } })).ctx)), "bad_answer");
  assertEquals(await codeOf(immich.range({ ...q, from: "2023-12-14" }, ctxFor(() => ({ body: page([]) })).ctx)), "bad_answer");
  // No key, or one that could not be a header: nothing is sent.
  for (const key of [null, "", "two\nlines"]) {
    const { ctx, seen } = ctxFor(() => ({ body: page([]) }), { key });
    assertEquals(await codeOf(immich.range(q, ctx)), "unauthorized");
    assertEquals(seen.length, 0);
  }
});

// ---------------------------------------------------------------- memories

Deno.test("immich onThisDay: one day a year, five at a time, newest year first, empty years left out", async () => {
  let running = 0;
  let most = 0;
  const { ctx, seen } = ctxFor(async (s) => {
    running++;
    most = Math.max(most, running);
    await new Promise((resolve) => setTimeout(resolve, 2));
    running--;
    const after = s.body?.takenAfter as string;
    if (after === "2025-12-12T12:00:00.000Z") {
      // The evening before (cut), two of the day, and the morning after (cut).
      return { body: page([asset(1, "2025-12-12T22:00:00"), asset(2, "2025-12-13T08:00:00"), asset(3, "2025-12-13T19:00:00"), asset(4, "2025-12-14T07:00:00")]) };
    }
    if (after === "2019-12-12T12:00:00.000Z") {
      return { body: page(Array.from({ length: 30 }, (_, i) => asset(100 + i, `2019-12-13T${String(8 + Math.floor(i / 3)).padStart(2, "0")}:${String((i % 3) * 20).padStart(2, "0")}:00`))) };
    }
    return { body: page([]) };
  });
  const sets = await immich.onThisDay({ date: "2026-12-13", years: 15, perYear: 12 }, ctx);

  assertEquals(seen.length, 15);
  assertEquals(most, 5);
  assertEquals(
    seen.map((s) => s.body?.takenAfter).sort(),
    Array.from({ length: 15 }, (_, i) => `${2011 + i}-12-12T12:00:00.000Z`),
  );
  assertEquals(seen.every((s) => s.body?.type === "IMAGE" && s.body?.order === "asc" && s.body?.page === 1), true);
  assertEquals(sets.map((s) => s.years_ago), [1, 7]);
  assertEquals(sets[0].photos.map((p) => p.id), [uid(2), uid(3)]);
  assertEquals(sets[1].photos.length, 12);
  assertEquals(sets[1].photos[0].taken_at, "2019-12-13T08:00:00");
  assertEquals(sets[1].photos[11].taken_at, "2019-12-13T17:40:00");
});

Deno.test("immich onThisDay: 29 February looks at 28 February in the years without one", async () => {
  const { ctx, seen } = ctxFor((s) => ({
    body: page(s.body?.takenAfter === "2023-02-27T12:00:00.000Z" ? [asset(1, "2023-02-28T10:00:00"), asset(2, "2023-03-01T01:00:00")] : []),
  }));
  const sets = await immich.onThisDay({ date: "2024-02-29", years: 4, perYear: 12 }, ctx);
  assertEquals(seen.map((s) => [s.body?.takenAfter, s.body?.takenBefore]).sort(), [
    ["2020-02-28T12:00:00.000Z", "2020-03-01T12:00:00.000Z"], // 2020-02-29
    ["2021-02-27T12:00:00.000Z", "2021-03-01T12:00:00.000Z"], // 2021-02-28
    ["2022-02-27T12:00:00.000Z", "2022-03-01T12:00:00.000Z"],
    ["2023-02-27T12:00:00.000Z", "2023-03-01T12:00:00.000Z"],
  ]);
  assertEquals(sets, [{ years_ago: 1, photos: [{ provider: "immich", id: uid(1), taken_at: "2023-02-28T10:00:00", width: 400, height: 300 }] }]);
});

Deno.test("immich onThisDay: never more than 15 years or 12 pictures, and one failing year fails the answer", async () => {
  const { ctx, seen } = ctxFor(() => ({ body: page([]) }));
  await immich.onThisDay({ date: "2026-12-13", years: 99, perYear: 99 }, ctx);
  assertEquals(seen.length, 15);
  const failing = ctxFor((s) => (s.body?.takenAfter === "2024-12-12T12:00:00.000Z" ? { status: 502, body: {} } : { body: page([]) }));
  assertEquals(await codeOf(immich.onThisDay({ date: "2026-12-13", years: 15, perYear: 12 }, failing.ctx)), "http_502");
});

// ---------------------------------------------------------------- random, pictures, albums, test

Deno.test("immich random: stills of the timeline only, the album as the filter", async () => {
  const { ctx, seen } = ctxFor(async () => ({ body: await fixture("immich_random.json") }), { album: ALBUM });
  const photos = await immich.random({ count: 30 }, ctx);
  assertEquals(seen.length, 1);
  assertEquals(seen[0].url, "https://photos.example.org/immich/api/search/random");
  assertEquals(seen[0].method, "POST");
  assertEquals(seen[0].body, { type: "IMAGE", visibility: "timeline", albumIds: [ALBUM], withExif: true, size: 30 });
  assertEquals(photos, [
    { provider: "immich", id: uid(21), taken_at: "2019-07-04T12:00:00", width: 4032, height: 3024 },
    { provider: "immich", id: uid(24), taken_at: "2024-05-20T17:45:10", width: 3000, height: 4000 },
  ]);
  const one = await immich.random({ count: 1 }, ctxFor(async () => ({ body: await fixture("immich_random.json") })).ctx);
  assertEquals(one.length, 1);
  const capped = ctxFor(() => ({ body: [] }));
  await immich.random({ count: 5000 }, capped.ctx);
  assertEquals(capped.seen[0].body?.size, 50);
  assertEquals(await codeOf(immich.random({ count: 3 }, ctxFor(() => ({ body: { assets: [] } })).ctx)), "bad_answer");
});

const JPEG = new Uint8Array([0xff, 0xd8, 0xff, 0xe0, 1, 2, 3]);
const WEBP = new Uint8Array([0x52, 0x49, 0x46, 0x46, 4, 0, 0, 0, 0x57, 0x45, 0x42, 0x50, 9]);

Deno.test("immich image: the thumbnail or the preview of an id, as base64 with the type the library named", async () => {
  const { ctx, seen } = ctxFor(() => ({ bytes: WEBP, headers: { "content-type": "image/webp" } }));
  const thumb = await immich.image({ id: uid(2), size: "thumb" }, ctx);
  const preview = await immich.image({ id: uid(2).toUpperCase(), size: "preview" }, ctx);
  assertEquals(seen.map((s) => s.url), [
    `https://photos.example.org/immich/api/assets/${uid(2)}/thumbnail?size=thumbnail`,
    `https://photos.example.org/immich/api/assets/${uid(2)}/thumbnail?size=preview`,
  ]);
  assertEquals(seen[0].method, "GET");
  assertEquals(seen[0].headers.get("x-api-key"), KEY);
  assertEquals(thumb.mime, "image/webp");
  assertEquals([...Uint8Array.from(atob(thumb.image_base64), (c) => c.charCodeAt(0))], [...WEBP]);
  assertEquals(preview.mime, "image/webp");
});

Deno.test("immich image: an id of another shape is never put into a path", async () => {
  const { ctx, seen } = ctxFor(() => ({ bytes: JPEG, headers: { "content-type": "image/jpeg" } }));
  for (const id of ["", "1", "../../users/me", `${uid(2)}/original`, `${uid(2)}%2F..`, `${uid(2)}?x=1`]) {
    assertEquals(await codeOf(immich.image({ id, size: "thumb" }, ctx)), "bad_answer", id);
  }
  assertEquals(seen.length, 0);
});

Deno.test("immich image: only a picture is passed on", async () => {
  const get = (bytes: Uint8Array, type: string, status = 200) =>
    immich.image({ id: uid(2), size: "thumb" }, ctxFor(() => ({ bytes, status, headers: { "content-type": type } })).ctx);
  assertEquals((await get(JPEG, "image/jpeg; charset=binary")).mime, "image/jpeg");
  // The interface description declares application/octet-stream: then the first bytes decide.
  assertEquals((await get(JPEG, "application/octet-stream")).mime, "image/jpeg");
  assertEquals((await get(WEBP, "application/octet-stream")).mime, "image/webp");
  assertEquals(await codeOf(get(new TextEncoder().encode("<html>login</html>"), "application/octet-stream")), "bad_answer");
  assertEquals(await codeOf(get(new TextEncoder().encode("<html>login</html>"), "text/html")), "bad_answer");
  assertEquals(await codeOf(get(JPEG, "application/json")), "bad_answer");
  assertEquals(await codeOf(get(new Uint8Array(0), "image/jpeg")), "bad_answer");
  assertEquals(await codeOf(get(JPEG, "image/jpeg", 401)), "unauthorized");
  assertEquals(await codeOf(get(JPEG, "image/jpeg", 404)), "http_404");
});

Deno.test("immich albums: one call, the whole list by name", async () => {
  const { ctx, seen } = ctxFor(async () => ({ body: await fixture("immich_albums.json") }));
  const albums = await immich.albums(ctx);
  assertEquals(seen.length, 1);
  assertEquals([seen[0].method, seen[0].url], ["GET", "https://photos.example.org/immich/api/albums"]);
  assertEquals(seen[0].headers.get("x-api-key"), KEY);
  assertEquals(albums.map((a) => a.name), ["–", "alltag", "Ferien 2024", "Ferien 2025", "Zoo"]);
  assertEquals(JSON.stringify(albums).includes("example.org"), false); // nothing of the owner
});

Deno.test("immich test: one random picture proves the address and the key", async () => {
  const good = ctxFor(async () => ({ body: await fixture("immich_random.json") }), { base: new URL("https://photos.example.org") });
  await immich.test(good.ctx);
  assertEquals(good.seen.length, 1);
  assertEquals(good.seen[0].url, "https://photos.example.org/api/search/random");
  assertEquals(good.seen[0].body, { type: "IMAGE", visibility: "timeline", size: 1 });
  await immich.test(ctxFor(() => ({ body: [] })).ctx); // an empty library is a working one
  assertEquals(await codeOf(immich.test(ctxFor(() => ({ status: 401, body: {} })).ctx)), "unauthorized");
  assertEquals(await codeOf(immich.test(ctxFor(() => ({ status: 404, body: {} })).ctx)), "http_404");
  assertEquals(await codeOf(immich.test(ctxFor(() => ({ bytes: new TextEncoder().encode("<html>") })).ctx)), "bad_answer");
  assertEquals(await codeOf(immich.test(ctxFor(() => ({ body: { ok: true } })).ctx)), "bad_answer");
});
