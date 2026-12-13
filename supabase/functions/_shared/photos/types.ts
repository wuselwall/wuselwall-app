// Photo sources (ADR-025, specs/32): the contract between a photo plug-in, the runner that asks
// the household's source, and the `photos` function.
//
// A plug-in is one file in ./providers/ that exports a `PhotoProvider`. It builds its requests
// from the `base` address the runner hands it and sends them with the injected `fetch`, which
// reaches nothing but that address; it never reads the environment or the database. The runner
// owns the household's choice, the key, the count of calls and the day's ceiling.
//
// Nothing here is kept: a list or a picture passes through the server to the device that asked.
import { ProviderError } from "../services/types.ts";

/**
 * A plug-in's failure with a short code that may be stored and shown: `unauthorized` (the key
 * was refused), `timeout`, `unreachable`, `forbidden_host` (the address is not a public https
 * one, or the call left it), `http_<status>`, `bad_answer`, `too_large`. The same class as the
 * opt-in services use (ADR-023), so one guarded fetch helper serves both.
 */
export { ProviderError };

/** What a library is sent. Shown to the guardian before the source is connected. */
export type PhotoReceives = "dates" | "album" | "picture_ids";

// ---------------------------------------------------------------- answers

/** One still picture of a source. */
export type Photo = {
  provider: string;
  /** The library's own id, opaque to the app; only the plug-in that gave it reads it. */
  id: string;
  /** The local date and time the picture was taken, `YYYY-MM-DDTHH:MM:SS`, without a zone. */
  taken_at: string;
  width?: number;
  height?: number;
};

/** The pictures taken on one date, some years ago. */
export type PhotoSet = { years_ago: number; photos: Photo[] };

export type PhotoImage = { image_base64: string; mime: string };

export type PhotoAlbum = { id: string; name: string; count: number };

// ---------------------------------------------------------------- questions

/** Local dates `YYYY-MM-DD`, both included; the pictures come oldest first. */
export type RangeQuery = { from: string; to: string; limit: number };
/** Today's date on the device, how many years to look back and the most pictures a year. */
export type OnThisDayQuery = { date: string; years: number; perYear: number };
export type RandomQuery = { count: number };
export type PhotoSize = "thumb" | "preview";
export const PHOTO_SIZES: readonly PhotoSize[] = ["thumb", "preview"];
export type ImageQuery = { id: string; size: PhotoSize };

// ---------------------------------------------------------------- a plug-in

/** What a plug-in gets for one request of a device. */
export type PhotoContext = {
  /** The household's key; null only for a plug-in with `needs_key: false`. */
  key: string | null;
  /** The library's address as the guardian typed it (https, no credentials, query or fragment). */
  base: URL;
  /** The album the guardian chose, or null for the whole library. */
  album: string | null;
  /** Reaches only `base` (see ./http.ts). Every call through it is counted by the runner. */
  fetch: typeof fetch;
  /** Aborts the request; the runner sets a timeout for all its calls together. */
  signal: AbortSignal;
};

export type PhotoProvider = {
  /** ^[a-z0-9-]{2,40}$, the value stored in app.photo_source.provider. */
  id: string;
  /** The library's own name; not translated. */
  name: string;
  homepage: string;
  /** Where a family gets a key, when that is one address for everyone; else null. */
  key_url: string | null;
  needs_key: boolean;
  /** The guardian types the library's address (a self-hosted library). */
  needs_address: boolean;
  receives: PhotoReceives[];
  /** The page a guardian is sent to for making a key. */
  docs_url: string;
  /** The polite ceiling the runner enforces: calls a day per household, pictures included. */
  budget: { per_day: number };
  /** The documentation pages this file was written from, with the date they were read. */
  docs: string[];

  /** Whether `id` has the shape of this library's ids; checked before a device's id is used. */
  validId(id: string): boolean;
  /** The pictures of the local dates from..to, oldest first, at most `limit`. */
  range(q: RangeQuery, ctx: PhotoContext): Promise<Photo[]>;
  /** One set per earlier year that has pictures of this date, the newest year first. */
  onThisDay(q: OnThisDayQuery, ctx: PhotoContext): Promise<PhotoSet[]>;
  random(q: RandomQuery, ctx: PhotoContext): Promise<Photo[]>;
  image(q: ImageQuery, ctx: PhotoContext): Promise<PhotoImage>;
  albums(ctx: PhotoContext): Promise<PhotoAlbum[]>;
  /** One small real call that proves the address and the key work. */
  test(ctx: PhotoContext): Promise<void>;
};

// ---------------------------------------------------------------- the runner

/** Why the runner has no answer. The function turns these into `{error: code}`. */
export type PhotoErrorCode =
  | "photos_off" // the module is off, or no enabled source has a plug-in
  | "photos_key_missing" // the source needs a key that is not stored
  | "photos_limit" // the day's ceiling is reached
  | "photos_failed"; // the library was asked and did not answer as expected

export class PhotoError extends Error {
  constructor(readonly code: PhotoErrorCode) {
    super(code);
    this.name = "PhotoError";
  }
}

export type TestResult = { ok: true } | { ok: false; error: string };

/**
 * Asks the household's photo source. Built once per request by `openPhotos` (./runner.ts) after
 * `api.photo_request` ran as the caller; a function that only holds a `Photos` cannot contact a
 * library for a caller the database refused. Every method but `test` throws PhotoError.
 */
export type Photos = {
  memories(date: string): Promise<{ sets: PhotoSet[] }>;
  range(q: RangeQuery): Promise<{ photos: Photo[] }>;
  random(count: number): Promise<{ photos: Photo[] }>;
  image(provider: string, id: string, size: PhotoSize): Promise<PhotoImage>;
  /** Guardian's doors (`openPhotos` with admin): they also work on a source that is not enabled. */
  albums(provider: string): Promise<{ albums: PhotoAlbum[] }>;
  test(provider: string): Promise<TestResult>;
};

/** Memories look this far back and show this many pictures a year (specs/32 "Memories"). */
export const MEMORY_YEARS = 15;
export const MEMORY_PER_YEAR = 12;
