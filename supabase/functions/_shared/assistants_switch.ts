// Siri und Assistenten behind the family's switch (ADR-024, specs/12 "Switching the module
// off"). The `shortcuts` and `mcp` functions act with the service role, so no RLS stops them:
// they ask here first, before any of the key's own calls, whether the key's family switched the
// module `assistants` off, and if so answer that and do nothing else.
//
// api.assistants_off (migrations/20261130117000_module_assistants.sql) answers the household's
// locale for a working key of such a family and null for every other key, unknown ones
// included, so it tells nobody more than the key's own call would. It counts no use.

/** What a key is: a shortcut's ("wws_…") or an assistant's ("wwa_…"). */
export type KeyKind = "shortcut" | "assistant";

/** The service-role client's rpc, narrowed to what this file needs (and a test can fake). */
export type Rpc = (
  fn: string,
  args: Record<string, unknown>,
) => PromiseLike<{ data: unknown; error: { code?: string } | null }>;

/** The module is off for the key's family; its locale chooses the answer's language. */
export type SwitchedOff = { locale: string };

/**
 * Whether [token]'s family switched Siri und Assistenten off: the household's locale when so,
 * null when the module is on, the key does not work, or the check itself fails. A failed check
 * lets the request go on: the key's own call (app.key_actor) refuses it again, with WW-MOD-001.
 */
export async function assistantsOff(
  rpc: Rpc,
  token: string,
  kind: KeyKind,
): Promise<SwitchedOff | null> {
  try {
    const { data, error } = await rpc("assistants_off", {
      p_token: token,
      p_kind: kind,
    });
    if (error) {
      console.error("assistants_off failed with", error.code ?? "no code");
      return null;
    }
    return typeof data === "string" && data !== "" ? { locale: data } : null;
  } catch (err) {
    console.error(
      "assistants_off failed with",
      (err as { code?: unknown } | null)?.code ?? "no code",
    );
    return null;
  }
}

/**
 * Whether a database error is the module's own refusal (WW-MOD-001 for `assistants`), raised
 * when the family switched it off between the entry check and the key's call. Another module's
 * WW-MOD-001 (the meal plan off, say) is not this one.
 */
export function isAssistantsOffError(err: unknown): boolean {
  return moduleOffOf(err) === "assistants";
}

/**
 * The module whose switch refused a database call (WW-MOD-001, hint `module_off`, raised by
 * app.module_guard_row, app.require_module and the modules' own checks as "WW-MOD-001 module
 * <id> is switched off"), or null for any other error. A key's write can meet another module's
 * switch: Siri adding to the shopping list while the family switched the list off.
 */
export function moduleOffOf(err: unknown): string | null {
  const e = err as { hint?: unknown; message?: unknown } | null;
  if (e?.hint !== "module_off" || typeof e.message !== "string") return null;
  return /\bmodule ([a-z_]+) /.exec(e.message)?.[1] ?? null;
}
