// POST {action, ...} → the household's own photo library (ADR-025, specs/32 "Edge Function
// `photos`"): `catalogue`, `test`, `albums`, `memories`, `range`, `random`, `image`.
//
// The caller is verified by Auth, then by the database as the caller (`api.photo_request`: a
// live device of the household with the module on, the wall and children included; a guardian
// and no kiosk for `test` and `albums`). Only after that does the service role read the
// family's key (see _shared/photos/runner.ts, the documented exception of the same kind as the
// services function). Nothing is kept: a list or a picture passes through. No answer carries
// the library's address or the key. Errors are `{error: code}`.
import { json, preflight, readBody, requirePost } from "../_shared/client.ts";
import { verifiedCaller } from "../_shared/caller.ts";
import { photoErrorResponse } from "../_shared/photos/errors.ts";
import {
  actorOf,
  dateOf,
  integer,
  invalid,
  pictureIdOf,
  providerOf,
  RANDOM_COUNT,
  rangeOf,
  sizeOf,
} from "../_shared/photos/input.ts";
import { catalogue } from "../_shared/photos/registry.ts";
import { openPhotos } from "../_shared/photos/runner.ts";

async function handle(req: Request): Promise<Response> {
  requirePost(req);
  await verifiedCaller(req); // 401 for a token Auth does not accept
  const body = await readBody(req);
  const action = body.action;

  if (action === "catalogue") return json(catalogue());

  const actor = actorOf(body);

  switch (action) {
    case "test": {
      const provider = providerOf(body.provider);
      const photos = await openPhotos(req, true, actor);
      return json(await photos.test(provider.id));
    }
    case "albums": {
      const provider = providerOf(body.provider);
      const photos = await openPhotos(req, true, actor);
      return json(await photos.albums(provider.id));
    }
    case "memories": {
      const date = dateOf(body.date, "date");
      const photos = await openPhotos(req, false, actor);
      return json(await photos.memories(date));
    }
    case "range": {
      const q = rangeOf(body);
      const photos = await openPhotos(req, false, actor);
      return json(await photos.range(q));
    }
    case "random": {
      const count = integer(body.count, "count", RANDOM_COUNT);
      const photos = await openPhotos(req, false, actor);
      return json(await photos.random(count));
    }
    case "image": {
      const provider = providerOf(body.provider);
      const id = pictureIdOf(body.id, provider);
      const size = sizeOf(body.size);
      const photos = await openPhotos(req, false, actor);
      return json(await photos.image(provider.id, id, size));
    }
    default:
      throw invalid("action is unknown");
  }
}

Deno.serve(async (req: Request): Promise<Response> => {
  if (req.method === "OPTIONS") return preflight();
  try {
    return await handle(req);
  } catch (err) {
    return await photoErrorResponse(err);
  }
});
