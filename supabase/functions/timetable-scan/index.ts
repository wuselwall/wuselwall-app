// POST /functions/v1/timetable-scan → a timetable payload read from a photo (specs/24
// "Scanning"). The app sends the picture; this function hands it to the family's own OCR
// service (OCR_URL, an optional container of the stack: infra/ocr) and turns the text boxes
// it gets back into the grid (_shared/timetable_ocr.ts). Nothing is stored: the answer goes
// back to the caller, who reviews it on the import preview and applies it with their own
// writes. No third party is contacted (NFR-9); without OCR_URL the answer says so.
//
// The caller is a signed-in member: the JWT is verified with Auth, and the database confirms
// that it belongs to a live device of a household and allows at most ten scans per account
// in ten minutes (api.timetable_scan_claim, called as the caller; security review
// 2026-11-01, F14). Reading a sheet changes nothing, so no guardian check here; applying it
// needs a guardian, in the app's own writes.
//
// Body: {image: <base64>, mime: "image/jpeg" | "image/png" | "image/webp" | "image/heic" | "application/pdf"}.
// At most 6 MB of picture; the request is refused as soon as it exceeds 9 MB, before it is
// read whole (guard.ts).
// Answer: {payload, placed, unplaced, columns, rows, lines}.
// Errors (code, HTTP): unauthorized 401 (no valid token) or 403 (no household device),
// scan_rate_limited 429, ocr_not_configured 503, image_invalid 400, image_too_large 413,
// ocr_failed 502, scan_nothing_found 422.
import { verifiedCaller } from "../_shared/caller.ts";
import {
  errorResponse,
  json,
  preflight,
  RequestError,
  requirePost,
  userClient,
} from "../_shared/client.ts";
import { claimRefusal, readBoundedBody } from "./guard.ts";
import {
  type OcrLine,
  parseTimetableScan,
  type ScanHints,
} from "../_shared/timetable_ocr.ts";

const MAX_IMAGE_BYTES = 6 * 1024 * 1024;
const OCR_TIMEOUT_MS = 60_000;
const MAX_LINES = 2000;
// A photo, a shared original from an iPhone, or the PDF a school hands out: the OCR service
// reads a PDF's text layer directly and renders a scanned one.
const MIMES = new Set([
  "image/jpeg",
  "image/png",
  "image/webp",
  "image/heic",
  "image/heif",
  "application/pdf",
]);

/** The OCR service's answer: `{lines: [{text, box, score}]}` (infra/ocr/server.py). */
function linesOf(data: unknown): OcrLine[] {
  const lines = (data as { lines?: unknown } | null)?.lines;
  if (!Array.isArray(lines)) {
    throw new RequestError(
      502,
      "ocr_failed",
      "the OCR service answered without lines",
    );
  }
  const out: OcrLine[] = [];
  for (const l of lines.slice(0, MAX_LINES)) {
    const text = (l as { text?: unknown })?.text;
    const box = (l as { box?: unknown })?.box;
    const score = (l as { score?: unknown })?.score;
    if (typeof text !== "string" || !Array.isArray(box) || box.length < 8) {
      continue;
    }
    if (!box.every((n) => typeof n === "number" && Number.isFinite(n))) {
      continue;
    }
    out.push({
      text,
      box: box as number[],
      score: typeof score === "number" ? score : undefined,
    });
  }
  return out;
}

/** Posts the picture to the OCR service as multipart form data. */
export async function recognise(
  url: string,
  image: Uint8Array,
  mime: string,
): Promise<OcrLine[]> {
  const form = new FormData();
  form.append(
    "image",
    new Blob([new Uint8Array(image)], { type: mime }),
    "sheet",
  );
  const controller = new AbortController();
  const timer = setTimeout(() => controller.abort(), OCR_TIMEOUT_MS);
  let response: Response;
  try {
    response = await fetch(url, {
      method: "POST",
      body: form,
      signal: controller.signal,
    });
  } catch {
    throw new RequestError(502, "ocr_failed", "the OCR service did not answer");
  } finally {
    clearTimeout(timer);
  }
  if (!response.ok) {
    throw new RequestError(
      502,
      "ocr_failed",
      `the OCR service answered ${response.status}`,
    );
  }
  let data: unknown;
  try {
    data = await response.json();
  } catch {
    throw new RequestError(
      502,
      "ocr_failed",
      "the OCR service answered no JSON",
    );
  }
  return linesOf(data);
}

/** The family's language(s) and subjects, so the parser reads the sheet with the right words
 *  (specs/24): bounded, text only, anything else ignored. */
function hintsOf(body: Record<string, unknown>): ScanHints {
  const texts = (value: unknown, max: number, length: number): string[] =>
    Array.isArray(value)
      ? value.filter((v): v is string =>
        typeof v === "string" && v.length <= length
      ).slice(0, max)
      : [];
  const subjectList = Array.isArray(body.subjectList)
    ? body.subjectList.slice(0, 150).flatMap((item: unknown) => {
      if (typeof item !== "object" || item === null) return [];
      const o = item as Record<string, unknown>;
      if (typeof o.short !== "string" || typeof o.name !== "string") return [];
      if (o.short.length > 12 || o.name.length > 60) return [];
      return [{
        short: o.short,
        name: o.name,
        aliases: texts(o.aliases, 20, 40),
      }];
    })
    : undefined;
  return {
    languages: texts(body.languages, 8, 10),
    subjects: texts(body.subjects, 150, 60),
    subjectList,
    // A newer app reads the named rows and breaks of the sheet (`payload.slots`).
    slots: body.slots === true,
  };
}

function decodeImage(
  body: Record<string, unknown>,
): { image: Uint8Array; mime: string } {
  const mime = typeof body.mime === "string" ? body.mime : "image/jpeg";
  if (!MIMES.has(mime)) {
    throw new RequestError(
      400,
      "image_invalid",
      "mime must be jpeg, png, webp, heic or pdf",
    );
  }
  const encoded = body.image;
  if (typeof encoded !== "string" || encoded.length === 0) {
    throw new RequestError(400, "image_invalid", "image must be base64 text");
  }
  // 4 base64 characters carry 3 bytes; refuse before decoding what is clearly too big.
  if (encoded.length > MAX_IMAGE_BYTES * 4 / 3 + 4) {
    throw new RequestError(
      413,
      "image_too_large",
      "the picture is larger than 6 MB",
    );
  }
  let bytes: Uint8Array;
  try {
    bytes = Uint8Array.from(atob(encoded), (c) => c.charCodeAt(0));
  } catch {
    throw new RequestError(400, "image_invalid", "image is not base64");
  }
  if (bytes.length > MAX_IMAGE_BYTES) {
    throw new RequestError(
      413,
      "image_too_large",
      "the picture is larger than 6 MB",
    );
  }
  return { image: bytes, mime };
}

Deno.serve(async (req: Request): Promise<Response> => {
  if (req.method === "OPTIONS") return preflight();
  try {
    requirePost(req);
    await verifiedCaller(req);
    const url = Deno.env.get("OCR_URL");
    if (!url) {
      throw new RequestError(
        503,
        "ocr_not_configured",
        "this server has no OCR service",
        "ocr_not_configured",
      );
    }
    // A live household device, and one of its ten scans in ten minutes; a PostgREST error
    // (42501 for any other account) is mapped by errorResponse.
    const { data: claim, error } = await userClient(req).rpc(
      "timetable_scan_claim",
    );
    if (error) throw error;
    const refusal = claimRefusal(claim);
    if (refusal) throw refusal;
    const body = await readBoundedBody(req);
    const { image, mime } = decodeImage(body);
    const lines = await recognise(url, image, mime);
    const result = parseTimetableScan(lines, hintsOf(body));
    if (!result) {
      throw new RequestError(
        422,
        "scan_nothing_found",
        "no timetable grid in the picture",
        "scan_nothing_found",
      );
    }
    return json({ ...result, lines: lines.length });
  } catch (err) {
    return errorResponse(err);
  }
});
