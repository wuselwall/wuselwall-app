// How the `photos` function answers a failure: `{error: code}` with the status of specs/32
// "Edge Function `photos`", and the database's refusals passed through with their hint as the
// code (the shape the apps read, like the services function's refusals).
import { errorResponse, json } from "../client.ts";
import { PhotoError, type PhotoErrorCode } from "./types.ts";

export const PHOTO_ERROR_STATUS: Record<PhotoErrorCode, number> = {
  photos_off: 409,
  photos_key_missing: 409,
  photos_limit: 429,
  photos_failed: 502,
};

/** A response for any error the photos function can raise. */
export async function photoErrorResponse(err: unknown): Promise<Response> {
  if (err instanceof PhotoError) {
    return json({ error: err.code }, PHOTO_ERROR_STATUS[err.code]);
  }
  const res = errorResponse(err);
  const body = await res.clone().json() as { code?: string; hint?: string | null };
  const error = res.status >= 500 ? "internal" : (body.hint ?? body.code ?? "refused");
  return json({ error, ...body }, res.status);
}
