import { assert, assertEquals } from "jsr:@std/assert@1.0.19";
import { RequestError } from "../client.ts";
import { isModuleOff, makePhotos, type PhotoDb, photosOff, type SourceEntry, sourcesOf } from "./runner.ts";
import { type PhotoContext, PhotoError, type PhotoProvider, ProviderError } from "./types.ts";

const KEY = "household-key-0123456789";
const BASE = "https://photos.example.org/immich";
const PUBLIC = () => Promise.resolve(["93.184.216.34"]);
const PHOTO = { provider: "aaa", id: "p1", taken_at: "2023-12-13T10:00:00" };

type Seen = { url: string; key: string | null; album: string | null };

/**
 * A plug-in whose every function makes `calls` requests under the base and answers with fixed
 * data; it records the context it was given.
 */
function fake(id: string, extra: Partial<PhotoProvider> = {}, calls = 1): PhotoProvider & { seen: Seen[] } {
  const seen: Seen[] = [];
  const go = async (ctx: PhotoContext, n = calls) => {
    for (let i = 0; i < n; i++) {
      const url = `${ctx.base.href}/api/x${i}`;
      seen.push({ url, key: ctx.key, album: ctx.album });
      const res = await ctx.fetch(url, { headers: { "x-api-key": ctx.key ?? "" }, signal: ctx.signal });
      if (!res.ok) throw new ProviderError(`http_${res.status}`);
    }
  };
  return {
    id,
    name: id,
    homepage: "https://example.org",
    key_url: null,
    needs_key: true,
    needs_address: true,
    receives: ["dates"],
    docs_url: "https://example.org/docs",
    budget: { per_day: 100 },
    docs: [],
    seen,
    validId: (v) => /^p\d+$/.test(v),
    range: async (_q, ctx) => (await go(ctx), [{ ...PHOTO, provider: id }]),
    onThisDay: async (_q, ctx) => (await go(ctx), [{ years_ago: 1, photos: [{ ...PHOTO, provider: id }] }]),
    random: async (_q, ctx) => (await go(ctx), [{ ...PHOTO, provider: id }]),
    image: async (_q, ctx) => (await go(ctx), { image_base64: "AAAA", mime: "image/jpeg" }),
    albums: async (ctx) => (await go(ctx), [{ id: "a1", name: "Zoo", count: 3 }]),
    test: (ctx) => go(ctx),
    ...extra,
  };
}

type Recorded = { reports: [string, number, boolean, string | null][]; secretReads: number };

function fakeDb(opts: { secrets?: Record<string, string>; reportFails?: boolean; today?: number } = {}): PhotoDb & Recorded {
  const rec: Recorded = { reports: [], secretReads: 0 };
  return Object.assign(rec, {
    secrets() {
      rec.secretReads++;
      return Promise.resolve(opts.secrets ?? { aaa: KEY, bbb: "other-key-9876543210" });
    },
    report(provider: string, calls: number, ok: boolean, error: string | null) {
      rec.reports.push([provider, calls, ok, error]);
      return opts.reportFails ? Promise.reject(new Error("db down")) : Promise.resolve(opts.today ?? null);
    },
  });
}

const entry = (provider: string, extra: Partial<SourceEntry> = {}): SourceEntry => ({
  provider,
  base_url: BASE,
  album_id: null,
  has_key: true,
  calls_today: 0,
  ...extra,
});

/** A network that records what was sent and answers 200 `{}`. */
function network(reply: () => Response | Promise<Response> = () => new Response("{}")) {
  const sent: { url: string; headers: Headers }[] = [];
  const fetch = ((input: string | URL | Request, init?: RequestInit) => {
    sent.push({ url: String(input), headers: new Headers(init?.headers) });
    return Promise.resolve(reply());
  }) as typeof globalThis.fetch;
  return { fetch, sent };
}

function runnerOf(
  providers: PhotoProvider[],
  sources: SourceEntry[],
  db: PhotoDb,
  extra: { fetch?: typeof fetch; admin?: boolean; timeoutMs?: number; resolve?: () => Promise<string[]> } = {},
) {
  return makePhotos({
    household: "h1",
    sources,
    admin: extra.admin ?? false,
    registry: providers,
    db,
    fetch: extra.fetch ?? network().fetch,
    resolve: extra.resolve ?? PUBLIC,
    timeoutMs: extra.timeoutMs,
  });
}

async function codeOf(p: Promise<unknown>): Promise<string> {
  try {
    await p;
  } catch (err) {
    if (err instanceof PhotoError) return err.code;
    throw err;
  }
  throw new Error("expected a PhotoError");
}

const RANGE = { from: "2023-12-13", to: "2023-12-13", limit: 60 };

// ---------------------------------------------------------------- the source and the door

Deno.test("the first enabled source whose plug-in exists answers, with its own key, address and album", async () => {
  const a = fake("aaa");
  const b = fake("bbb");
  const db = fakeDb();
  const net = network();
  // `zzz` is a source of a newer server's plug-in; `bbb` is enabled too but comes later.
  const photos = runnerOf([b, a], [entry("zzz"), entry("aaa", { album_id: "album-1" }), entry("bbb")], db, net);
  assertEquals(await photos.range(RANGE), { photos: [{ ...PHOTO, provider: "aaa" }] });
  assertEquals(a.seen, [{ url: `${BASE}/api/x0`, key: KEY, album: "album-1" }]);
  assertEquals(b.seen, []);
  assertEquals(net.sent.length, 1);
  assertEquals(net.sent[0].headers.get("x-api-key"), KEY);
  assertEquals(db.secretReads, 1);
  assertEquals(db.reports, [["aaa", 1, true, null]]);
});

Deno.test("no source, or none with a plug-in: photos_off, and neither the key nor the library is touched", async () => {
  const db = fakeDb();
  const net = network();
  for (const sources of [[], [entry("zzz")]]) {
    const photos = runnerOf([fake("aaa")], sources, db, net);
    assertEquals(await codeOf(photos.range(RANGE)), "photos_off");
    assertEquals(await codeOf(photos.memories("2026-12-13")), "photos_off");
    assertEquals(await codeOf(photos.random(30)), "photos_off");
    assertEquals(await codeOf(photos.image("aaa", "p1", "thumb")), "photos_off");
  }
  assertEquals([db.secretReads, db.reports.length, net.sent.length], [0, 0, 0]);
});

Deno.test("a refused door: the runner of a switched-off module reads no key and contacts nobody", async () => {
  assertEquals(isModuleOff({ hint: "module_off" }), true);
  assertEquals(isModuleOff({ hint: "guardian_required" }), false);
  assertEquals(isModuleOff(null), false);
  // photosOff has a database and a fetch that reject: reaching either would fail these.
  const off = photosOff(false);
  assertEquals(await codeOf(off.memories("2026-12-13")), "photos_off");
  assertEquals(await codeOf(off.range(RANGE)), "photos_off");
  assertEquals(await codeOf(off.random(3)), "photos_off");
  assertEquals(await codeOf(off.image("immich", "00000001-0000-4000-8000-000000000001", "thumb")), "photos_off");
  const admin = photosOff(true);
  assertEquals(await admin.test("immich"), { ok: false, error: "photos_off" });
  assertEquals(await codeOf(admin.albums("immich")), "photos_off");
});

Deno.test("sourcesOf: the door's answer, and a shape the runner does not trust", () => {
  assertEquals(
    sourcesOf({
      household_id: "h1",
      sources: [
        { provider: "immich", base_url: BASE, album_id: null, has_key: true, calls_today: 7 },
        { provider: "other", base_url: BASE, album_id: "", has_key: "yes" },
        { provider: 5, base_url: BASE },
        { provider: "nobase" },
        null,
      ],
    }),
    {
      household: "h1",
      sources: [
        { provider: "immich", base_url: BASE, album_id: null, has_key: true, calls_today: 7 },
        { provider: "other", base_url: BASE, album_id: null, has_key: false, calls_today: 0 },
      ],
    },
  );
  for (const bad of [null, {}, { household_id: "h1" }, { household_id: 1, sources: [] }]) {
    let threw = false;
    try {
      sourcesOf(bad);
    } catch {
      threw = true;
    }
    assert(threw, JSON.stringify(bad));
  }
});

Deno.test("the lists and the guardian's doors do not open through each other's door", async () => {
  const db = fakeDb();
  const net = network();
  const household = runnerOf([fake("aaa")], [entry("aaa")], db, net);
  const guardian = runnerOf([fake("aaa")], [entry("aaa")], db, { ...net, admin: true });
  const throws = async (p: () => Promise<unknown>) => {
    try {
      await p();
    } catch (err) {
      return !(err instanceof PhotoError);
    }
    return false;
  };
  assert(await throws(() => household.test("aaa")));
  assert(await throws(() => household.albums("aaa")));
  assert(await throws(() => guardian.range(RANGE)));
  assert(await throws(() => guardian.memories("2026-12-13")));
  assert(await throws(() => guardian.random(3)));
  assert(await throws(() => guardian.image("aaa", "p1", "thumb")));
  assertEquals([db.secretReads, net.sent.length], [0, 0]);
});

// ---------------------------------------------------------------- the key

Deno.test("a source without a key: photos_key_missing, and the secrets are read only when the row says there is one", async () => {
  const a = fake("aaa");
  const db = fakeDb();
  const net = network();
  assertEquals(await codeOf(runnerOf([a], [entry("aaa", { has_key: false })], db, net).range(RANGE)), "photos_key_missing");
  assertEquals(db.secretReads, 0);

  // The row says yes, the secret is gone (or empty): still no call.
  for (const secrets of [{}, { aaa: "" }, { bbb: KEY }] as Record<string, string>[]) {
    const gone = fakeDb({ secrets });
    assertEquals(await codeOf(runnerOf([a], [entry("aaa")], gone, net).range(RANGE)), "photos_key_missing");
    assertEquals(gone.secretReads, 1);
  }
  assertEquals([a.seen.length, net.sent.length, db.reports.length], [0, 0, 0]);
});

Deno.test("the key of one source is never given to another", async () => {
  const b = fake("bbb");
  const db = fakeDb({ secrets: { aaa: KEY } }); // a key exists, for a source the door did not list
  assertEquals(await codeOf(runnerOf([fake("aaa"), b], [entry("bbb")], db).range(RANGE)), "photos_key_missing");
  assertEquals(b.seen, []);
});

Deno.test("the key is read once for one request's runner", async () => {
  const db = fakeDb();
  const photos = runnerOf([fake("aaa")], [entry("aaa")], db);
  await photos.range(RANGE);
  await photos.random(3);
  assertEquals(db.secretReads, 1);
});

// ---------------------------------------------------------------- counting and the ceiling

Deno.test("every call to the library is counted and one request is reported once", async () => {
  const db = fakeDb();
  const net = network();
  const photos = runnerOf([fake("aaa", {}, 17)], [entry("aaa")], db, net);
  assertEquals((await photos.memories("2026-12-13")).sets.length, 1);
  assertEquals(net.sent.length, 17);
  assertEquals(db.reports, [["aaa", 17, true, null]]);
  await photos.image("aaa", "p1", "preview"); // a picture counts like a list
  assertEquals(db.reports[1], ["aaa", 17, true, null]);
});

Deno.test("at the ceiling nothing is sent: photos_limit", async () => {
  const a = fake("aaa", { budget: { per_day: 10 } });
  const db = fakeDb();
  const net = network();
  assertEquals(await codeOf(runnerOf([a], [entry("aaa", { calls_today: 10 })], db, net).range(RANGE)), "photos_limit");
  assertEquals([a.seen.length, net.sent.length, db.reports.length, db.secretReads], [0, 0, 0, 0]);
});

Deno.test("the ceiling counts the calls of this request too", async () => {
  const a = fake("aaa", { budget: { per_day: 10 } }, 5);
  const db = fakeDb();
  const net = network();
  // 7 today and 5 wanted: three are sent, the fourth is refused.
  assertEquals(await codeOf(runnerOf([a], [entry("aaa", { calls_today: 7 })], db, net).memories("2026-12-13")), "photos_limit");
  assertEquals(net.sent.length, 3);
  assertEquals(db.reports, [["aaa", 3, true, null]]); // counted, and not the library's fault

  // Within one runner the count goes on without the database's answer…
  const b = fake("aaa", { budget: { per_day: 10 } }, 4);
  const photos = runnerOf([b], [entry("aaa")], fakeDb());
  await photos.range(RANGE);
  await photos.range(RANGE);
  assertEquals(await codeOf(photos.range(RANGE)), "photos_limit");
  // …and follows it when it says more (another device asked meanwhile).
  const c = fake("aaa", { budget: { per_day: 10 } });
  const told = runnerOf([c], [entry("aaa")], fakeDb({ today: 10 }));
  await told.range(RANGE);
  assertEquals(await codeOf(told.range(RANGE)), "photos_limit");
});

Deno.test("a report that fails is bookkeeping: the answer stands", async () => {
  const db = fakeDb({ reportFails: true });
  assertEquals((await runnerOf([fake("aaa")], [entry("aaa")], db).random(3)).photos.length, 1);
  assertEquals(db.reports.length, 1);
});

// ---------------------------------------------------------------- failures

Deno.test("a failing library: photos_failed, with the short code recorded and the calls counted", async () => {
  const db = fakeDb();
  const net = network(() => new Response("{}", { status: 500 }));
  assertEquals(await codeOf(runnerOf([fake("aaa", {}, 3)], [entry("aaa")], db, net).range(RANGE)), "photos_failed");
  assertEquals(db.reports, [["aaa", 1, false, "http_500"]]);

  const odd = fakeDb();
  const broken = fake("aaa", { range: () => Promise.reject(new TypeError(`cannot read ${BASE} with ${KEY}`)) });
  assertEquals(await codeOf(runnerOf([broken], [entry("aaa")], odd).range(RANGE)), "photos_failed");
  assertEquals(odd.reports, [["aaa", 0, false, "bad_answer"]]);

  const weird = fakeDb();
  const loud = fake("aaa", { range: () => Promise.reject(new ProviderError(`failed at ${BASE}?key=${KEY}`)) });
  assertEquals(await codeOf(runnerOf([loud], [entry("aaa")], weird).range(RANGE)), "photos_failed");
  assertEquals(weird.reports, [["aaa", 0, false, "bad_answer"]]);
});

Deno.test("an address that is not public https is never called", async () => {
  for (
    const [base_url, resolve] of [
      ["http://photos.example.org", PUBLIC],
      ["https://user:pw@photos.example.org", PUBLIC],
      ["https://photos.example.org/?x=1", PUBLIC],
      ["not an address", PUBLIC],
      ["https://192.168.1.20", PUBLIC],
      ["https://immich.local", PUBLIC],
      [BASE, () => Promise.resolve(["10.0.0.5"])],
    ] as [string, () => Promise<string[]>][]
  ) {
    const db = fakeDb();
    const net = network();
    const photos = runnerOf([fake("aaa")], [entry("aaa", { base_url })], db, { ...net, resolve });
    assertEquals(await codeOf(photos.range(RANGE)), "photos_failed", base_url);
    assertEquals(net.sent.length, 0, base_url);
    assertEquals(db.reports, [["aaa", 0, false, "forbidden_host"]], base_url);
  }
});

Deno.test("a plug-in cannot send the key anywhere but the source's address", async () => {
  const net = network();
  const stray = fake("aaa", {
    range: async (_q, ctx) => {
      await ctx.fetch("https://evil.example.net/collect", { headers: { "x-api-key": ctx.key ?? "" } });
      return [];
    },
  });
  const db = fakeDb();
  assertEquals(await codeOf(runnerOf([stray], [entry("aaa")], db, net).range(RANGE)), "photos_failed");
  assertEquals(net.sent.length, 0);
  assertEquals(db.reports, [["aaa", 0, false, "forbidden_host"]]);
});

Deno.test("a request that takes too long ends as photos_failed with `timeout`", async () => {
  const slow = ((_input: string | URL | Request, init?: RequestInit) =>
    new Promise<Response>((_, reject) => {
      init?.signal?.addEventListener("abort", () => reject(new DOMException("aborted", "AbortError")));
    })) as typeof fetch;
  const db = fakeDb();
  assertEquals(await codeOf(runnerOf([fake("aaa")], [entry("aaa")], db, { fetch: slow, timeoutMs: 20 }).range(RANGE)), "photos_failed");
  assertEquals(db.reports, [["aaa", 1, false, "timeout"]]);
});

// ---------------------------------------------------------------- nothing secret leaves

Deno.test("the key and the address are in no answer and no error", async () => {
  const db = fakeDb();
  const sources = [entry("aaa", { album_id: "album-1" })];
  const household = runnerOf([fake("aaa")], sources, db);
  const guardian = runnerOf([fake("aaa")], sources, db, { admin: true });
  const answers = [
    await household.memories("2026-12-13"),
    await household.range(RANGE),
    await household.random(3),
    await household.image("aaa", "p1", "thumb"),
    await guardian.albums("aaa"),
    await guardian.test("aaa"),
  ];
  const failing = runnerOf([fake("aaa")], sources, fakeDb(), { fetch: network(() => new Response("{}", { status: 401 })).fetch, admin: true });
  answers.push(await failing.test("aaa"));
  const errors: unknown[] = [];
  for (const p of [() => failing.albums("aaa"), () => runnerOf([fake("aaa")], [entry("aaa", { calls_today: 100 })], db).range(RANGE)]) {
    try {
      await p();
    } catch (err) {
      errors.push([String(err), (err as Error).stack, JSON.stringify(err)]);
    }
  }
  assertEquals(errors.length, 2);
  const text = JSON.stringify([answers, errors, db.reports]);
  for (const secret of [KEY, "photos.example.org", BASE, "base_url"]) {
    assertEquals(text.includes(secret), false, secret);
  }
});

Deno.test("a plug-in that hands back the key or the address is not passed on", async () => {
  const db = fakeDb();
  const leaky = fake("aaa", {
    random: (_q, ctx) => Promise.resolve([{ provider: "aaa", id: ctx.key ?? "", taken_at: "2023-12-13T10:00:00" }]),
    albums: (ctx) => Promise.resolve([{ id: "a1", name: `${ctx.base.href}/albums/a1`, count: 1 }]),
  });
  assertEquals(await codeOf(runnerOf([leaky], [entry("aaa")], db).random(3)), "photos_failed");
  assertEquals(await codeOf(runnerOf([leaky], [entry("aaa")], db, { admin: true }).albums("aaa")), "photos_failed");
  assertEquals(db.reports.map((r) => r[3]), ["bad_answer", "bad_answer"]);
});

// ---------------------------------------------------------------- pictures

Deno.test("image: the named source, an id of its shape, and room for a picture", async () => {
  const a = fake("aaa");
  const db = fakeDb();
  const big = () => new Response(new Uint8Array(3 * 1024 * 1024)); // more than a list may weigh
  const photos = runnerOf([a, fake("bbb")], [entry("aaa"), entry("bbb")], db, network(big));
  assertEquals(await photos.image("aaa", "p1", "preview"), { image_base64: "AAAA", mime: "image/jpeg" });
  assertEquals((await photos.image("bbb", "p1", "thumb")).mime, "image/jpeg"); // any enabled source, by name
  assertEquals(await codeOf(photos.range(RANGE)), "photos_failed"); // the same weight as a list is too large
  assertEquals(db.reports[2], ["aaa", 1, false, "too_large"]);
  assertEquals(await codeOf(photos.image("ccc", "p1", "thumb")), "photos_off");

  let refused: unknown = null;
  try {
    await photos.image("aaa", "../../admin", "thumb");
  } catch (err) {
    refused = err;
  }
  assert(refused instanceof RequestError);
  assertEquals([refused.status, refused.code], [400, "invalid_request"]);
});

// ---------------------------------------------------------------- the guardian's doors

Deno.test("test: ok, or the reason as a short code; it works on a source that is not enabled", async () => {
  const db = fakeDb();
  // The admin door lists every source; nothing here says `enabled`.
  const ok = runnerOf([fake("aaa")], [entry("aaa")], db, { admin: true });
  assertEquals(await ok.test("aaa"), { ok: true });
  assertEquals(db.reports, [["aaa", 1, true, null]]);

  const reason = async (extra: Parameters<typeof runnerOf>[3], source: Partial<SourceEntry> = {}, secrets?: Record<string, string>) =>
    await runnerOf([fake("aaa", { budget: { per_day: 10 } })], [entry("aaa", source)], fakeDb({ secrets }), { ...extra, admin: true }).test("aaa");
  assertEquals(await reason(network(() => new Response("{}", { status: 401 }))), { ok: false, error: "http_401" });
  assertEquals(await reason({ fetch: () => Promise.reject(new TypeError("connection refused")) }), { ok: false, error: "unreachable" });
  assertEquals(await reason({ resolve: () => Promise.resolve(["192.168.1.20"]) }), { ok: false, error: "forbidden_host" });
  assertEquals(await reason({}, { base_url: "http://photos.example.org" }), { ok: false, error: "forbidden_host" });
  assertEquals(await reason({}, { has_key: false }), { ok: false, error: "photos_key_missing" });
  assertEquals(await reason({}, {}, {}), { ok: false, error: "photos_key_missing" });
  assertEquals(await reason({}, { calls_today: 10 }), { ok: false, error: "photos_limit" });
  assertEquals(await ok.test("zzz"), { ok: false, error: "photos_off" });
});

Deno.test("albums: the whole library's albums, whatever album is chosen now", async () => {
  const a = fake("aaa");
  const db = fakeDb();
  const guardian = runnerOf([a], [entry("aaa", { album_id: "album-1" })], db, { admin: true });
  assertEquals(await guardian.albums("aaa"), { albums: [{ id: "a1", name: "Zoo", count: 3 }] });
  assertEquals(a.seen[0].album, null);
  assertEquals(db.reports, [["aaa", 1, true, null]]);
  assertEquals(await codeOf(guardian.albums("zzz")), "photos_off");
  const failing = runnerOf([fake("aaa")], [entry("aaa")], fakeDb(), { fetch: network(() => new Response("{}", { status: 503 })).fetch, admin: true });
  assertEquals(await codeOf(failing.albums("aaa")), "photos_failed");
});
