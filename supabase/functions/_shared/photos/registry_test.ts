import { assert, assertEquals } from "jsr:@std/assert@1.0.19";
import { RequestError } from "../client.ts";
import { PHOTO_ERROR_STATUS, photoErrorResponse } from "./errors.ts";
import { actorOf, dateOf, integer, pictureIdOf, providerOf, RANDOM_COUNT, RANGE_LIMIT, rangeOf, sizeOf } from "./input.ts";
import { catalogue, findPhotoProvider, PROVIDERS } from "./registry.ts";
import { PhotoError } from "./types.ts";

Deno.test("registry: ids are unique and storable, addresses are https, every plug-in has a ceiling and its sources", () => {
  const ids = PROVIDERS.map((p) => p.id);
  assertEquals(new Set(ids).size, ids.length);
  for (const p of PROVIDERS) {
    assert(/^[a-z0-9-]{2,40}$/.test(p.id), p.id);
    for (const url of [p.homepage, p.docs_url, ...(p.key_url ? [p.key_url] : [])]) {
      assertEquals(new URL(url).protocol, "https:", url);
    }
    assert(Number.isInteger(p.budget.per_day) && p.budget.per_day > 0, p.id);
    assert(p.receives.length > 0 && p.docs.length > 0, p.id);
  }
  assertEquals(findPhotoProvider("immich")?.name, "Immich");
  assertEquals(findPhotoProvider("google-photos"), undefined);
});

Deno.test("catalogue: what the settings page lists, and nothing of a household", () => {
  assertEquals(catalogue().providers, [{
    id: "immich",
    name: "Immich",
    homepage: "https://immich.app",
    key_url: null,
    needs_key: true,
    needs_address: true,
    receives: ["dates", "album", "picture_ids"],
    docs_url: "https://api.immich.app/getting-started",
  }]);
});

Deno.test("errors: the four codes with their statuses, a refusal with its hint as the code", async () => {
  for (const code of ["photos_off", "photos_key_missing", "photos_limit", "photos_failed"] as const) {
    const res = await photoErrorResponse(new PhotoError(code));
    assertEquals(res.status, PHOTO_ERROR_STATUS[code]);
    assertEquals(await res.json(), { error: code });
  }
  assertEquals([PHOTO_ERROR_STATUS.photos_off, PHOTO_ERROR_STATUS.photos_limit, PHOTO_ERROR_STATUS.photos_failed], [409, 429, 502]);
  const refused = await photoErrorResponse(new RequestError(403, "guardian_required", "guardians only", "guardian_required"));
  assertEquals(refused.status, 403);
  assertEquals((await refused.json()).error, "guardian_required");
  const db = await photoErrorResponse({ code: "42501", message: "not allowed on a kiosk", hint: "kiosk_forbidden" });
  assertEquals([db.status, (await db.json()).error], [403, "kiosk_forbidden"]);
  const crash = await photoErrorResponse(new Error("boom"));
  assertEquals([crash.status, (await crash.json()).error], [500, "internal"]);
});

function refused(fn: () => unknown): boolean {
  try {
    fn();
  } catch (err) {
    return err instanceof RequestError && err.status === 400 && err.code === "invalid_request";
  }
  return false;
}

Deno.test("input: dates are real calendar dates", () => {
  assertEquals(dateOf("2026-12-13", "date"), "2026-12-13");
  assertEquals(dateOf("2024-02-29", "date"), "2024-02-29");
  for (const bad of ["2023-02-29", "2026-13-01", "2026-00-10", "2026-12-32", "2026-1-5", "13.12.2026", "2026-12-13T10:00:00", "1026-12-13", "", null, undefined, 20261213]) {
    assert(refused(() => dateOf(bad, "date")), String(bad));
  }
});

Deno.test("input: a range is from..to in order, at most 60 days, with a limit of 1 to 200", () => {
  assertEquals(rangeOf({ from: "2025-07-12", to: "2025-07-26" }), { from: "2025-07-12", to: "2025-07-26", limit: 60 });
  assertEquals(rangeOf({ from: "2025-07-12", to: "2025-07-12", limit: 200 }).limit, 200);
  assertEquals(rangeOf({ from: "2025-07-01", to: "2025-08-29", limit: 1 }).limit, 1); // 60 days, both ends counted
  assert(refused(() => rangeOf({ from: "2025-07-01", to: "2025-08-30" }))); // 61
  assert(refused(() => rangeOf({ from: "2025-07-13", to: "2025-07-12" })));
  assert(refused(() => rangeOf({ from: "2025-07-12" })));
  assert(refused(() => rangeOf({ from: "2025-02-30", to: "2025-03-01" })));
  for (const limit of [0, 201, 1.5, "60", null, NaN]) {
    assert(refused(() => rangeOf({ from: "2025-07-12", to: "2025-07-12", limit })), String(limit));
  }
  assertEquals([RANGE_LIMIT.fallback, RANDOM_COUNT.fallback, RANDOM_COUNT.max], [60, 30, 50]);
  assertEquals(integer(undefined, "count", RANDOM_COUNT), 30);
  assertEquals(integer(50, "count", RANDOM_COUNT), 50);
  assert(refused(() => integer(51, "count", RANDOM_COUNT)));
  assert(refused(() => integer(0, "count", RANDOM_COUNT)));
});

Deno.test("input: the provider is one this server knows, the size one of two, the id of the library's shape", () => {
  const immich = providerOf("immich");
  assertEquals(immich.id, "immich");
  for (const bad of ["Immich", "google-photos", "", 1, null, undefined, ["immich"]]) {
    assert(refused(() => providerOf(bad)), String(bad));
  }
  assertEquals([sizeOf("thumb"), sizeOf("preview")], ["thumb", "preview"]);
  for (const bad of ["fullsize", "original", "thumbnail", "", null, undefined]) {
    assert(refused(() => sizeOf(bad)), String(bad));
  }
  const id = "00000002-0000-4000-8000-000000000002";
  assertEquals(pictureIdOf(id, immich), id);
  for (const bad of ["2", "../../admin", `${id}/original`, `${id}?size=fullsize`, "", null, 5, "a".repeat(201)]) {
    assert(refused(() => pictureIdOf(bad, immich)), String(bad));
  }
});

Deno.test("input: the acting profile is optional (the wall has none) and a uuid when given", () => {
  assertEquals(actorOf({}), null);
  assertEquals(actorOf({ actor_profile_id: null }), null);
  const id = "00000002-0000-4000-8000-000000000002";
  assertEquals(actorOf({ actor_profile_id: id }), id);
  assert(refused(() => actorOf({ actor_profile_id: "me" })));
  assert(refused(() => actorOf({ actor_profile_id: 5 })));
});
