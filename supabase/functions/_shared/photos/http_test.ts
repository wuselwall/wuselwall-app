import { assert, assertEquals } from "jsr:@std/assert@1.0.19";
import { fetchBytes, fetchJson, MAX_BODY_BYTES, MAX_IMAGE_BYTES, parseBase, photoFetch, statusCode, under, USER_AGENT } from "./http.ts";
import { type PhotoContext, ProviderError } from "./types.ts";

const BASE = new URL("https://photos.example.org/immich");
const PUBLIC = () => Promise.resolve(["93.184.216.34"]);

function recorder(response: () => Response | Promise<Response> = () => new Response("{}")) {
  const calls: { url: string; init: RequestInit }[] = [];
  const fake = ((input: string | URL | Request, init?: RequestInit) => {
    calls.push({ url: String(input), init: init ?? {} });
    return Promise.resolve(response());
  }) as typeof fetch;
  return { fake, calls };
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

const ctxOf = (fetch: typeof globalThis.fetch): PhotoContext => ({
  key: "k",
  base: BASE,
  album: null,
  fetch,
  signal: new AbortController().signal,
});

Deno.test("parseBase: https with an optional port and path, nothing else", () => {
  for (const ok of ["https://photos.example.org", "https://photos.example.org/", "https://photos.example.org:8443/immich"]) {
    assertEquals(parseBase(ok).origin, new URL(ok).origin);
  }
  for (
    const bad of [
      "http://photos.example.org",
      "https://user:pw@photos.example.org",
      "https://user@photos.example.org",
      "https://photos.example.org/?a=1",
      "https://photos.example.org/?",
      "https://photos.example.org/#x",
      "ftp://photos.example.org",
      " https://photos.example.org",
      "photos.example.org",
      "",
      "https://photos.example.org/" + "a".repeat(200),
    ]
  ) {
    let code = "";
    try {
      parseBase(bad);
    } catch (err) {
      code = err instanceof ProviderError ? err.code : "other";
    }
    assertEquals(code, "forbidden_host", bad);
  }
});

Deno.test("under: the base's path comes first and query values are escaped", () => {
  assertEquals(under(BASE, "/api/albums"), "https://photos.example.org/immich/api/albums");
  assertEquals(under(new URL("https://photos.example.org/"), "/api/albums"), "https://photos.example.org/api/albums");
  assertEquals(
    under(new URL("https://photos.example.org:8443/a/"), "/api/x", { size: "preview", n: 1 }),
    "https://photos.example.org:8443/a/api/x?size=preview&n=1",
  );
});

Deno.test("photoFetch: only the base's origin under its path, https, no credentials; nothing else is sent or looked up", async () => {
  const { fake, calls } = recorder();
  let lookups = 0;
  const f = photoFetch(BASE, fake, {
    resolve: () => {
      lookups++;
      return PUBLIC();
    },
  });
  for (
    const url of [
      "https://evil.example.net/immich/api/albums", // another host
      "https://photos.example.org.evil.net/immich/api/albums",
      "https://sub.photos.example.org/immich/api/albums",
      "http://photos.example.org/immich/api/albums", // not https
      "https://photos.example.org:8443/immich/api/albums", // another port
      "https://user:pw@photos.example.org/immich/api/albums", // credentials
      "https://key@photos.example.org/immich/api/albums",
      "https://photos.example.org/api/albums", // outside the path
      "https://photos.example.org/immichx/api/albums",
      "https://photos.example.org/immich/../admin", // normalised to /admin
      "https://photos.example.org/immich/%2e%2e/admin",
      "https://photos.example.org/",
      "ftp://photos.example.org/immich/x",
      "not a url",
    ]
  ) {
    assertEquals(await codeOf(f(url)), "forbidden_host", url);
  }
  assertEquals(calls.length, 0);
  assertEquals(lookups, 0);
});

Deno.test("photoFetch: a call under the base is sent with no redirects, no cookies and our User-Agent", async () => {
  const { fake, calls } = recorder();
  const hosts: string[] = [];
  const f = photoFetch(BASE, fake, {
    resolve: (h) => {
      hosts.push(h);
      return PUBLIC();
    },
  });
  await f("https://PHOTOS.example.org/immich/api/albums?x=1#frag", {
    method: "POST",
    body: "{}",
    headers: { Cookie: "a=b", "x-api-key": "k" },
  });
  await f("https://photos.example.org/immich");
  assertEquals(hosts, ["photos.example.org", "photos.example.org"]); // looked up before every call
  assertEquals(calls.length, 2);
  const { url, init } = calls[0];
  assertEquals(url, "https://photos.example.org/immich/api/albums?x=1");
  assertEquals(init.method, "POST");
  assertEquals(init.body, "{}");
  assertEquals(init.redirect, "error");
  assertEquals(init.credentials, "omit");
  const headers = new Headers(init.headers);
  assertEquals(headers.get("user-agent"), USER_AGENT);
  assertEquals(headers.get("cookie"), null);
  assertEquals(headers.get("x-api-key"), "k");
});

Deno.test("photoFetch: a base with its own port and no path", async () => {
  const { fake, calls } = recorder();
  const f = photoFetch(new URL("https://photos.example.org:8443"), fake, { resolve: PUBLIC });
  await f("https://photos.example.org:8443/api/albums");
  assertEquals(calls.length, 1);
  assertEquals(await codeOf(f("https://photos.example.org/api/albums")), "forbidden_host");
});

Deno.test("photoFetch: a private, local or unresolvable address is refused before anything is sent", async () => {
  const { fake, calls } = recorder();
  const answers: Record<string, string[]> = {
    "home.example.org": ["192.168.1.20"],
    "mixed.example.org": ["93.184.216.34", "10.0.0.5"],
    "v6.example.org": ["fd00::1"],
    "loop.example.org": ["127.0.0.1"],
    "gone.example.org": [],
  };
  const resolve = (h: string) => Promise.resolve(answers[h] ?? ["93.184.216.34"]);
  const at = (host: string) => photoFetch(new URL(`https://${host}`), fake, { resolve })(`https://${host}/api/albums`);
  assertEquals(await codeOf(at("home.example.org")), "forbidden_host");
  assertEquals(await codeOf(at("mixed.example.org")), "forbidden_host");
  assertEquals(await codeOf(at("v6.example.org")), "forbidden_host");
  assertEquals(await codeOf(at("loop.example.org")), "forbidden_host");
  assertEquals(await codeOf(at("gone.example.org")), "unreachable");
  assertEquals(await codeOf(at("192.168.1.20")), "forbidden_host"); // literals, without a lookup
  assertEquals(await codeOf(at("[::1]")), "forbidden_host");
  assertEquals(await codeOf(at("immich")), "forbidden_host"); // a name of the local network
  assertEquals(await codeOf(at("immich.local")), "forbidden_host");
  assertEquals(await codeOf(at("localhost")), "forbidden_host");
  const failing = photoFetch(BASE, fake, { resolve: () => Promise.reject(new Error("dns down")) });
  assertEquals(await codeOf(failing("https://photos.example.org/immich/x")), "unreachable");
  assertEquals(calls.length, 0);
});

Deno.test("photoFetch: an address that turns private later is refused at that call", async () => {
  const { fake, calls } = recorder();
  let n = 0;
  const f = photoFetch(BASE, fake, { resolve: () => Promise.resolve(n++ === 0 ? ["93.184.216.34"] : ["10.0.0.5"]) });
  await f("https://photos.example.org/immich/a");
  assertEquals(await codeOf(f("https://photos.example.org/immich/b")), "forbidden_host");
  assertEquals(calls.length, 1);
});

Deno.test("photoFetch: a redirect is an error, and neither the key nor the address is in it", async () => {
  const f = photoFetch(
    BASE,
    (() => Promise.reject(new TypeError("redirect from https://photos.example.org/immich/x?key=SECRET to elsewhere"))) as typeof fetch,
    { resolve: PUBLIC },
  );
  try {
    await f("https://photos.example.org/immich/x?key=SECRET", { headers: { "x-api-key": "SECRET" } });
  } catch (err) {
    assert(err instanceof ProviderError);
    assertEquals(err.code, "unreachable");
    const text = String(err) + (err.stack ?? "") + JSON.stringify(err);
    assertEquals(text.includes("SECRET"), false);
    assertEquals(text.split("photos.example.org").length, 1); // the address is nowhere in the error
    return;
  }
  throw new Error("expected an error");
});

Deno.test("photoFetch: a redirect status that the transport hands back is not followed", async () => {
  const { fake, calls } = recorder(() => new Response(null, { status: 302, headers: { location: "https://evil.example.net/" } }));
  const res = await photoFetch(BASE, fake, { resolve: PUBLIC })("https://photos.example.org/immich/x");
  assertEquals(res.status, 302);
  assertEquals(calls.length, 1);
  assertEquals(await codeOf(fetchJson(ctxOf(photoFetch(BASE, fake, { resolve: PUBLIC })), "https://photos.example.org/immich/x")), "http_302");
});

Deno.test("photoFetch: a call that takes too long is a timeout", async () => {
  const slow = ((_input: string | URL | Request, init?: RequestInit) =>
    new Promise<Response>((_, reject) => {
      init?.signal?.addEventListener("abort", () => reject(new DOMException("aborted", "AbortError")));
    })) as typeof fetch;
  const f = photoFetch(BASE, slow, { resolve: PUBLIC, timeoutMs: 20 });
  assertEquals(await codeOf(f("https://photos.example.org/immich/x")), "timeout");

  // The caller's own signal ends it the same way.
  const controller = new AbortController();
  const waiting = codeOf(photoFetch(BASE, slow, { resolve: PUBLIC })("https://photos.example.org/immich/x", { signal: controller.signal }));
  controller.abort();
  assertEquals(await waiting, "timeout");

  // And a signal that is already aborted sends nothing.
  const { fake, calls } = recorder();
  assertEquals(await codeOf(photoFetch(BASE, fake, { resolve: PUBLIC })("https://photos.example.org/immich/x", { signal: controller.signal })), "timeout");
  assertEquals(calls.length, 0);
});

Deno.test("photoFetch: a body over the cap is refused, declared or not", async () => {
  const url = "https://photos.example.org/immich/x";
  const big = new Uint8Array(1000);
  const declared = photoFetch(BASE, recorder(() => new Response(big, { headers: { "content-length": "1000" } })).fake, { resolve: PUBLIC, maxBytes: 500 });
  assertEquals(await codeOf(declared(url)), "too_large");
  const stream = () =>
    new Response(
      new ReadableStream({
        start(c) {
          c.enqueue(new Uint8Array(400));
          c.enqueue(new Uint8Array(400));
          c.close();
        },
      }),
    );
  assertEquals(await codeOf(photoFetch(BASE, recorder(stream).fake, { resolve: PUBLIC, maxBytes: 500 })(url)), "too_large");
  const ok = await photoFetch(BASE, recorder(() => new Response("ok")).fake, { resolve: PUBLIC, maxBytes: 500 })(url);
  assertEquals(await ok.text(), "ok");
  assertEquals([MAX_BODY_BYTES, MAX_IMAGE_BYTES], [2 * 1024 * 1024, 6 * 1024 * 1024]);
});

Deno.test("statusCode, fetchJson and fetchBytes: a refused key, other statuses, a body that is not JSON", async () => {
  assertEquals(statusCode(200), null);
  assertEquals(statusCode(401), "unauthorized");
  assertEquals(statusCode(403), "unauthorized");
  assertEquals(statusCode(404), "http_404");
  assertEquals(statusCode(429), "http_429");
  const answer = (body: string, status = 200) => ctxOf(recorder(() => new Response(body, { status })).fake);
  assertEquals(await fetchJson(answer('{"a":1}'), "https://x/"), { a: 1 });
  assertEquals(await codeOf(fetchJson(answer("<html>"), "https://x/")), "bad_answer");
  assertEquals(await codeOf(fetchJson(answer("{}", 401), "https://x/")), "unauthorized");
  assertEquals(await codeOf(fetchJson(answer("{}", 500), "https://x/")), "http_500");
  assertEquals(await codeOf(fetchBytes(answer("", 403), "https://x/")), "unauthorized");
  const picture = ctxOf(recorder(() => new Response(new Uint8Array([1, 2, 3]), { headers: { "content-type": "Image/WebP; q=1" } })).fake);
  const out = await fetchBytes(picture, "https://x/");
  assertEquals([...out.bytes], [1, 2, 3]);
  assertEquals(out.contentType, "image/webp");
});
