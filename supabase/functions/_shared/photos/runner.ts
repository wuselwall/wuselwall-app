// The photos runner (ADR-025, specs/32 "Edge Function `photos`"): asks the household's photo
// source and passes the answer on. The `photos` function gets a `Photos` from `openPhotos` and
// nothing else, so no library is contacted for a caller the database refused.
//
// The one use of the service-role key with a user in the request (like the services runner and
// calendar-import): `api.photo_request` runs AS THE CALLER first (a live device of the
// household with the module on; a guardian and no kiosk for the admin door). Only when it
// succeeded does the service role read the key (`photo_secrets`) and count the calls
// (`photo_report`).
//
// The source is the first enabled one whose plug-in this server has. Every call to the library
// is counted, a picture like a list; one request of a device is reported once, with the number
// of calls it made (the memories of a day are many). Past the plug-in's `per_day` nothing more
// is sent. The library's address and the key stay here: no answer and no error carries them.
//
// Everything stateful is injected into `makePhotos` (database, fetch, DNS lookup), so the tests
// run without a network or a database; `openPhotos` wires the real ones.
import { RequestError, serviceClient, userClient } from "../client.ts";
import type { Resolver } from "../safe_fetch.ts";
import { CALL_TIMEOUT_MS, MAX_BODY_BYTES, MAX_IMAGE_BYTES, parseBase, photoFetch } from "./http.ts";
import { findPhotoProvider, PROVIDERS } from "./registry.ts";
import {
  MEMORY_PER_YEAR,
  MEMORY_YEARS,
  type PhotoContext,
  PhotoError,
  type PhotoProvider,
  type Photos,
  ProviderError,
} from "./types.ts";

// ---------------------------------------------------------------- the injected pieces

/** One source of the household, as `api.photo_request` lists them. */
export type SourceEntry = {
  provider: string;
  /** Never leaves the runner. */
  base_url: string;
  album_id: string | null;
  has_key: boolean;
  calls_today: number;
};

/** The service-role side: the two service-only `api.photo_*` functions. */
export type PhotoDb = {
  /** `{provider: key}` of the household's sources. */
  secrets(): Promise<Record<string, string>>;
  /** Adds the calls and records the outcome; the new count of today, or null when unknown. */
  report(provider: string, calls: number, ok: boolean, error: string | null): Promise<number | null>;
};

export type PhotoRunnerDeps = {
  household: string;
  /** The enabled sources in their order; for the admin door every source. */
  sources: SourceEntry[];
  /** The guardian's door: `test` and `albums`, also for a source that is not enabled. */
  admin: boolean;
  registry: readonly PhotoProvider[];
  db: PhotoDb;
  fetch: typeof fetch;
  /** The DNS lookup of the guarded fetch; the real one when left out. */
  resolve?: Resolver;
  /** For all calls of one request together; defaults to REQUEST_TIMEOUT_MS. */
  timeoutMs?: number;
  /** For one call; defaults to CALL_TIMEOUT_MS. */
  callTimeoutMs?: number;
};

/** How long all the calls of one request may take together. */
export const REQUEST_TIMEOUT_MS = 30_000;

// ---------------------------------------------------------------- the runner

/** The plug-in's own sign that the ceiling stopped a call; never stored. */
const LIMIT = "limit";

function failureCode(err: unknown): string {
  if (err instanceof ProviderError) {
    return /^[a-z0-9_]{1,40}$/.test(err.code) ? err.code : "bad_answer";
  }
  if (err instanceof Error && (err.name === "AbortError" || err.name === "TimeoutError")) {
    return "timeout";
  }
  // Anything else is a plug-in reading an answer it did not expect. The message is not kept:
  // it could name the library's address.
  return "bad_answer";
}

type Source = { entry: SourceEntry; provider: PhotoProvider };
type Outcome<T> = { data: T } | { code: string };

export function makePhotos(deps: PhotoRunnerDeps): Photos {
  const { sources, db, registry } = deps;
  const calls = new Map(sources.map((s) => [s.provider, s.calls_today]));
  let secrets: Promise<Record<string, string>> | null = null;

  const withPlugin = (entry: SourceEntry): Source[] => {
    const provider = findPhotoProvider(entry.provider, registry);
    return provider ? [{ entry, provider }] : [];
  };
  /** The source that answers: the first whose plug-in exists. */
  const first = (): Source | undefined => sources.flatMap(withPlugin)[0];
  const named = (id: string): Source | undefined =>
    sources.filter((s) => s.provider === id).flatMap(withPlugin)[0];

  /** Read once, and only when a library is about to be called. */
  const keyOf = async (provider: PhotoProvider): Promise<string | null> => {
    if (!provider.needs_key) return null;
    secrets ??= db.secrets();
    const key = (await secrets)[provider.id];
    return typeof key === "string" && key !== "" ? key : null;
  };

  const report = async (provider: PhotoProvider, made: number, ok: boolean, code: string | null) => {
    const before = calls.get(provider.id) ?? 0;
    calls.set(provider.id, before + made);
    try {
      // api.photo_report takes 0 to 1000 calls; one request never comes near that.
      const today = await db.report(provider.id, Math.min(made, 1000), ok, code);
      if (typeof today === "number") calls.set(provider.id, today);
    } catch {
      // The count is bookkeeping; the answer stands.
    }
  };

  /**
   * Runs one plug-in function with the guarded, counting fetch and reports once. The outcome
   * is the data or a short code: `photos_key_missing` and `photos_limit` from here, anything
   * else from the library's side.
   */
  const ask = async <T>(
    { entry, provider }: Source,
    fn: (ctx: PhotoContext) => Promise<T>,
    picture = false,
  ): Promise<Outcome<T>> => {
    if (provider.needs_key && !entry.has_key) return { code: "photos_key_missing" };
    const before = calls.get(provider.id) ?? 0;
    if (before >= provider.budget.per_day) return { code: "photos_limit" };
    const key = await keyOf(provider);
    if (provider.needs_key && key === null) return { code: "photos_key_missing" };

    let base: URL;
    try {
      base = parseBase(entry.base_url);
    } catch {
      await report(provider, 0, false, "forbidden_host");
      return { code: "forbidden_host" };
    }

    let started = 0; // calls the plug-in asked for; the ceiling counts these
    let made = 0; // calls that were sent; the report counts these
    let limited = false;
    const sent = ((input: string | URL | Request, init?: RequestInit) => {
      made++;
      return deps.fetch(input, init);
    }) as typeof fetch;
    const guarded = photoFetch(base, sent, {
      resolve: deps.resolve,
      maxBytes: picture ? MAX_IMAGE_BYTES : MAX_BODY_BYTES,
      timeoutMs: deps.callTimeoutMs ?? CALL_TIMEOUT_MS,
    });
    const counted = ((input: string | URL | Request, init?: RequestInit) => {
      if (before + started >= provider.budget.per_day) {
        limited = true;
        return Promise.reject(new ProviderError(LIMIT));
      }
      started++;
      return guarded(input, init);
    }) as typeof fetch;

    const controller = new AbortController();
    const timer = setTimeout(() => controller.abort(), deps.timeoutMs ?? REQUEST_TIMEOUT_MS);
    let outcome: Outcome<T>;
    try {
      const data = await fn({ key, base, album: entry.album_id, fetch: counted, signal: controller.signal });
      // A plug-in bug must not hand the household's key or the library's address to a device.
      const leaks = !picture && (() => {
        const text = JSON.stringify(data) ?? "";
        return (key !== null && key.length >= 8 && text.includes(key)) || text.includes(base.origin);
      })();
      outcome = leaks ? { code: "bad_answer" } : { data };
    } catch (err) {
      outcome = { code: limited ? "photos_limit" : failureCode(err) };
    } finally {
      clearTimeout(timer);
      controller.abort(); // calls a failed plug-in left running end here
    }

    if ("data" in outcome) {
      await report(provider, made, true, null);
    } else if (outcome.code === "photos_limit") {
      // The ceiling is ours, not the library's fault: the calls count, no error is recorded.
      if (made > 0) await report(provider, made, true, null);
    } else {
      await report(provider, made, false, outcome.code);
    }
    return outcome;
  };

  /** The data, or the PhotoError of specs/32 for the outcome's code. */
  const answer = <T>(outcome: Outcome<T>): T => {
    if ("data" in outcome) return outcome.data;
    if (outcome.code === "photos_key_missing" || outcome.code === "photos_limit") {
      throw new PhotoError(outcome.code);
    }
    throw new PhotoError("photos_failed");
  };

  /** A request through the wrong door is a mistake of the function, not of the caller. */
  const door = (admin: boolean) => {
    if (deps.admin !== admin) throw new Error("photos: opened through the other door");
  };

  /** The household's source for the lists, or `photos_off`. */
  const source = (): Source => {
    door(false);
    const s = first();
    if (!s) throw new PhotoError("photos_off");
    return s;
  };

  return {
    async memories(date) {
      const s = source();
      const sets = answer(
        await ask(s, (ctx) => s.provider.onThisDay({ date, years: MEMORY_YEARS, perYear: MEMORY_PER_YEAR }, ctx)),
      );
      return { sets };
    },

    async range(q) {
      const s = source();
      return { photos: answer(await ask(s, (ctx) => s.provider.range(q, ctx))) };
    },

    async random(count) {
      const s = source();
      return { photos: answer(await ask(s, (ctx) => s.provider.random({ count }, ctx))) };
    },

    async image(providerId, id, size) {
      door(false);
      const s = named(providerId);
      if (!s) throw new PhotoError("photos_off");
      // An id of another shape is not this library's; nothing is sent for it.
      if (!s.provider.validId(id)) throw new RequestError(400, "invalid_request", "id is unknown", "invalid_request");
      return answer(await ask(s, (ctx) => s.provider.image({ id, size }, ctx), true));
    },

    async albums(providerId) {
      door(true);
      const s = named(providerId);
      if (!s) throw new PhotoError("photos_off");
      // The guardian is choosing the album: the whole library's albums, whatever is chosen now.
      const all: Source = { ...s, entry: { ...s.entry, album_id: null } };
      return { albums: answer(await ask(all, (ctx) => s.provider.albums(ctx))) };
    },

    async test(providerId) {
      door(true);
      const s = named(providerId);
      if (!s) return { ok: false, error: "photos_off" };
      const outcome = await ask(s, (ctx) => s.provider.test(ctx));
      return "data" in outcome ? { ok: true } : { ok: false, error: outcome.code };
    },
  };
}

// ---------------------------------------------------------------- the real wiring

/** Refusals of `api.photo_request` that travel as 403, and the one that is a 400. */
const FORBIDDEN_HINTS = new Set(["guardian_required", "kiosk_forbidden", "device_revoked"]);

function refusalOf(error: { message?: unknown; hint?: unknown }): unknown {
  const hint = typeof error.hint === "string" ? error.hint : null;
  const message = typeof error.message === "string" ? error.message : "refused";
  if (hint === "photo_invalid") return new RequestError(400, "photo_invalid", message, hint);
  if (hint !== null && FORBIDDEN_HINTS.has(hint)) return new RequestError(403, hint, message, hint);
  return error;
}

/** Whether `api.photo_request` refused because the family has Fotos off (WW-MOD-001, `module_off`). */
export function isModuleOff(error: { hint?: unknown } | null | undefined): boolean {
  return error?.hint === "module_off";
}

/** A database for a runner that must never reach it. */
const NO_DB: PhotoDb = {
  secrets: () => Promise.reject(new Error("photos are off")),
  report: () => Promise.reject(new Error("photos are off")),
};

/**
 * The runner of a family that has the module off: no source, so every list answers
 * `photos_off` and the test says so. It reads no key and contacts nobody.
 */
export function photosOff(admin: boolean): Photos {
  return makePhotos({
    household: "",
    sources: [],
    admin,
    registry: PROVIDERS,
    db: NO_DB,
    fetch: () => Promise.reject(new Error("photos are off")),
  });
}

/** `api.photo_request` answered; the shape the runner relies on. */
export function sourcesOf(data: unknown): { household: string; sources: SourceEntry[] } {
  const d = data as { household_id?: unknown; sources?: unknown } | null;
  if (!d || typeof d.household_id !== "string" || !Array.isArray(d.sources)) {
    throw new Error("photo_request answered with an unexpected shape");
  }
  const sources: SourceEntry[] = [];
  for (const raw of d.sources) {
    const e = raw as Record<string, unknown> | null;
    if (!e || typeof e.provider !== "string" || typeof e.base_url !== "string") continue;
    sources.push({
      provider: e.provider,
      base_url: e.base_url,
      album_id: typeof e.album_id === "string" && e.album_id !== "" ? e.album_id : null,
      has_key: e.has_key === true,
      calls_today: typeof e.calls_today === "number" ? e.calls_today : 0,
    });
  }
  return { household: d.household_id, sources };
}

/**
 * The service-role database access of one request. The client is made on first use, after the
 * caller was verified by `photo_request`.
 */
function realDb(household: string): PhotoDb {
  let client: ReturnType<typeof serviceClient> | null = null;
  // Service role: only reached from a runner that `openPhotos` built after `api.photo_request`
  // admitted the caller, and only for that caller's household.
  const svc = () => (client ??= serviceClient());
  return {
    async secrets() {
      const { data, error } = await svc().rpc("photo_secrets", { p_household: household });
      if (error) throw error;
      return (data ?? {}) as Record<string, string>;
    },
    async report(provider, calls, ok, error) {
      const { data, error: err } = await svc().rpc("photo_report", {
        p_household: household,
        p_provider: provider,
        p_calls: calls,
        p_ok: ok,
        p_error: error,
      });
      if (err) throw err;
      const today = (data as { calls_today?: unknown } | null)?.calls_today;
      return typeof today === "number" ? today : null;
    },
  };
}

/**
 * Verifies the caller with the database (`api.photo_request`, as the caller: a live device of
 * the household, the wall and children included; with `admin` a guardian and no kiosk) and
 * returns the runner for that household. Throws the refusal (a RequestError 403/400 with the
 * hint, or the database error). A family with the module off gets `photosOff`.
 */
export async function openPhotos(req: Request, admin: boolean, actorProfileId: string | null): Promise<Photos> {
  const user = userClient(req);
  const { data, error } = await user.rpc("photo_request", { p_actor: actorProfileId, p_admin: admin });
  if (error && isModuleOff(error)) return photosOff(admin);
  if (error) throw refusalOf(error);
  const { household, sources } = sourcesOf(data);
  return makePhotos({
    household,
    sources,
    admin,
    registry: PROVIDERS,
    db: realDb(household),
    fetch: globalThis.fetch.bind(globalThis),
  });
}
