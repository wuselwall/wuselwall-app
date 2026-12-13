// The one way a photo plug-in reaches the network (ADR-025, point 5): a fetch for an address a
// guardian typed. It talks https only, to that address's origin and under its path, to a public
// address (looked up before every call, the rule of the calendar feeds), never follows a
// redirect, carries no cookies, reads at most a capped body and gives up after a timeout.
//
// A failure leaves here as a ProviderError with a short code and nothing else: the original
// error is dropped on purpose, so neither the key nor the library's address reaches a message
// or a log.
//
// Known limit, the same as _shared/safe_fetch.ts: the address is checked before the connection,
// not pinned to it (DNS rebinding). What holds is TLS: the certificate is verified for the name
// the guardian typed, so a rebind to an internal service fails the handshake.
import { assertPublicHost, denoResolver, FetchError, type Resolver } from "../safe_fetch.ts";
import { CALL_TIMEOUT_MS, MAX_BODY_BYTES, MAX_IMAGE_BYTES, readBytes, toBase64 } from "../services/http.ts";
import { type PhotoContext, ProviderError } from "./types.ts";

export { CALL_TIMEOUT_MS, MAX_BODY_BYTES, MAX_IMAGE_BYTES, toBase64 };

export const USER_AGENT = "WuselWall photos (+https://wuselwall.app)";

/** The longest address `api.photo_source_set` stores. */
export const MAX_BASE_LENGTH = 200;

function isAbort(err: unknown): boolean {
  return err instanceof Error && (err.name === "AbortError" || err.name === "TimeoutError");
}

/**
 * The library's address from the stored text: `https://host[:port][/path]`, no credentials, no
 * query, no fragment. Throws `forbidden_host` for anything else. The database checks the same
 * when a guardian saves it; this is the second lock, in front of the network.
 */
export function parseBase(text: string): URL {
  let url: URL;
  try {
    url = new URL(text);
  } catch {
    throw new ProviderError("forbidden_host");
  }
  if (
    text.length > MAX_BASE_LENGTH || text !== text.trim() || url.protocol !== "https:" || url.hostname === "" ||
    url.username !== "" || url.password !== "" || url.search !== "" || url.hash !== "" || text.includes("?") ||
    text.includes("#")
  ) {
    throw new ProviderError("forbidden_host");
  }
  return url;
}

/** The base's path without a slash at its end: '' for a library at the root of its host. */
function prefixOf(base: URL): string {
  return base.pathname.replace(/\/+$/, "");
}

/**
 * The address of one of the library's interface paths (`/api/albums`) under the base, with
 * query values set the URLSearchParams way, so nothing is escaped by hand.
 */
export function under(base: URL, path: string, params: Record<string, string | number> = {}): string {
  const url = new URL(base.origin + prefixOf(base) + path);
  for (const [k, v] of Object.entries(params)) url.searchParams.set(k, String(v));
  return url.href;
}

export type PhotoFetchOptions = {
  /** The DNS lookup; the tests pass a fake. */
  resolve?: Resolver;
  maxBytes?: number;
  /** For one call, the body included. */
  timeoutMs?: number;
};

/**
 * The fetch a plug-in gets. `raw` is the real fetch (or a fake in the tests). A URL is sent only
 * when it is https, has no credentials, has the base's origin (host and port) and lies under the
 * base's path; then the host must have public addresses only, now. The response is read
 * completely, within the cap, before the plug-in sees it.
 */
export function photoFetch(base: URL, raw: typeof fetch, opts: PhotoFetchOptions = {}): typeof fetch {
  const resolve = opts.resolve ?? denoResolver;
  const maxBytes = opts.maxBytes ?? MAX_BODY_BYTES;
  const timeoutMs = opts.timeoutMs ?? CALL_TIMEOUT_MS;
  const prefix = prefixOf(base);

  return (async (input: string | URL | Request, init?: RequestInit): Promise<Response> => {
    let url: URL;
    try {
      url = new URL(input instanceof Request ? input.url : String(input));
    } catch {
      throw new ProviderError("forbidden_host");
    }
    if (
      base.protocol !== "https:" || url.protocol !== "https:" || url.username !== "" || url.password !== "" ||
      url.origin !== base.origin || !(url.pathname === prefix || url.pathname.startsWith(prefix + "/"))
    ) {
      throw new ProviderError("forbidden_host");
    }
    url.hash = "";

    const headers = new Headers(init?.headers);
    if (!headers.has("User-Agent")) headers.set("User-Agent", USER_AGENT);
    headers.delete("Cookie");

    const controller = new AbortController();
    const timer = setTimeout(() => controller.abort(), timeoutMs);
    const signal = init?.signal ? AbortSignal.any([init.signal, controller.signal]) : controller.signal;
    try {
      if (signal.aborted) throw new ProviderError("timeout");
      try {
        await assertPublicHost(url, resolve);
      } catch (err) {
        throw new ProviderError(err instanceof FetchError ? err.code : "unreachable");
      }
      if (signal.aborted) throw new ProviderError("timeout");

      let res: Response;
      try {
        res = await raw(url.href, {
          method: init?.method ?? "GET",
          body: init?.body,
          headers,
          redirect: "error",
          credentials: "omit",
          signal,
        });
      } catch (err) {
        throw new ProviderError(isAbort(err) || signal.aborted ? "timeout" : "unreachable");
      }
      const bytes = await readBytes(res, maxBytes);
      const nullBody = res.status === 204 || res.status === 205 || res.status === 304;
      return new Response(nullBody ? null : bytes, { status: res.status, headers: res.headers });
    } finally {
      clearTimeout(timer);
    }
  }) as typeof fetch;
}

/** The code for a response that is not a success, or null for a 2xx. 401 and 403: the key was refused. */
export function statusCode(status: number): string | null {
  if (status >= 200 && status < 300) return null;
  if (status === 401 || status === 403) return "unauthorized";
  return `http_${status}`;
}

/** Sends the request and parses JSON; any failure is a ProviderError with a short code. */
export async function fetchJson(ctx: PhotoContext, url: string, init: RequestInit = {}): Promise<unknown> {
  const res = await ctx.fetch(url, { ...init, signal: init.signal ?? ctx.signal });
  const code = statusCode(res.status);
  if (code !== null) {
    await res.body?.cancel().catch(() => {});
    throw new ProviderError(code);
  }
  try {
    return await res.json();
  } catch {
    throw new ProviderError("bad_answer");
  }
}

/** The bytes of an answer that is a picture, with the content type the library named. */
export async function fetchBytes(
  ctx: PhotoContext,
  url: string,
  init: RequestInit = {},
): Promise<{ bytes: Uint8Array; contentType: string }> {
  const res = await ctx.fetch(url, { ...init, signal: init.signal ?? ctx.signal });
  const code = statusCode(res.status);
  if (code !== null) {
    await res.body?.cancel().catch(() => {});
    throw new ProviderError(code);
  }
  return {
    bytes: new Uint8Array(await res.arrayBuffer()),
    contentType: (res.headers.get("content-type") ?? "").split(";")[0].trim().toLowerCase(),
  };
}
