// What the `photos` function accepts (specs/32 "Edge Function `photos`"), apart from the
// function so the tests can read it without starting a server. Every refusal is a 400
// `invalid_request`.
import { RequestError } from "../client.ts";
import { findPhotoProvider } from "./registry.ts";
import { PHOTO_SIZES, type PhotoProvider, type PhotoSize, type RangeQuery } from "./types.ts";

export const invalid = (message: string) => new RequestError(400, "invalid_request", message, "invalid_request");

/** The longest range of one request, in days, both ends counted. */
export const MAX_RANGE_DAYS = 60;
export const RANGE_LIMIT = { min: 1, max: 200, fallback: 60 };
export const RANDOM_COUNT = { min: 1, max: 50, fallback: 30 };

const DAY_MS = 24 * 3600 * 1000;

/** Midnight UTC of a real calendar date `YYYY-MM-DD` from 1900 to 2199, in ms. */
function dayMs(value: unknown, name: string): number {
  if (typeof value !== "string" || !/^(19|20|21)\d{2}-\d{2}-\d{2}$/.test(value)) {
    throw invalid(`${name} must be a date YYYY-MM-DD`);
  }
  const ms = Date.parse(`${value}T00:00:00Z`);
  if (Number.isNaN(ms) || new Date(ms).toISOString().slice(0, 10) !== value) {
    throw invalid(`${name} is not a calendar date`);
  }
  return ms;
}

export function dateOf(value: unknown, name: string): string {
  dayMs(value, name);
  return value as string;
}

export function integer(
  value: unknown,
  name: string,
  { min, max, fallback }: { min: number; max: number; fallback: number },
): number {
  if (value === undefined) return fallback;
  if (typeof value !== "number" || !Number.isInteger(value) || value < min || value > max) {
    throw invalid(`${name} must be a whole number from ${min} to ${max}`);
  }
  return value;
}

export function rangeOf(body: Record<string, unknown>): RangeQuery {
  const from = dayMs(body.from, "from");
  const to = dayMs(body.to, "to");
  if (from > to) throw invalid("from must not be after to");
  if ((to - from) / DAY_MS + 1 > MAX_RANGE_DAYS) throw invalid(`a range has at most ${MAX_RANGE_DAYS} days`);
  return { from: body.from as string, to: body.to as string, limit: integer(body.limit, "limit", RANGE_LIMIT) };
}

export function providerOf(value: unknown, registry?: readonly PhotoProvider[]): PhotoProvider {
  const provider = typeof value === "string" ? findPhotoProvider(value, registry) : undefined;
  if (!provider) throw invalid("provider is unknown");
  return provider;
}

export function sizeOf(value: unknown): PhotoSize {
  if (typeof value !== "string" || !(PHOTO_SIZES as readonly string[]).includes(value)) {
    throw invalid("size must be thumb or preview");
  }
  return value as PhotoSize;
}

/** A picture's id: short, of plain characters, and of the shape its library gives. */
export function pictureIdOf(value: unknown, provider: PhotoProvider): string {
  if (typeof value !== "string" || !/^[A-Za-z0-9_-]{1,200}$/.test(value) || !provider.validId(value)) {
    throw invalid("id is unknown");
  }
  return value;
}

export function actorOf(body: Record<string, unknown>): string | null {
  const a = body.actor_profile_id;
  if (a === undefined || a === null) return null;
  if (typeof a !== "string" || !/^[0-9a-f-]{36}$/i.test(a)) {
    throw invalid("actor_profile_id must be a uuid");
  }
  return a;
}
