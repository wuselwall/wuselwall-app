import { assert, assertEquals } from "jsr:@std/assert@1.0.19";
import {
  assistantsOff,
  isAssistantsOffError,
  type Rpc,
} from "./assistants_switch.ts";
import { mcpMessagesFor } from "./mcp_family.ts";
import { type Lang, messagesFor } from "./shortcuts.ts";

/** An rpc that records its calls and answers [answer]. */
function fakeRpc(
  answer: { data: unknown; error: { code?: string } | null } | Error,
) {
  const calls: { fn: string; args: Record<string, unknown> }[] = [];
  const rpc: Rpc = (fn, args) => {
    calls.push({ fn, args });
    return answer instanceof Error
      ? Promise.reject(answer)
      : Promise.resolve(answer);
  };
  return { rpc, calls };
}

Deno.test("off: the family's locale comes back, for the key and its kind", async () => {
  const { rpc, calls } = fakeRpc({ data: "fr-FR", error: null });
  assertEquals(await assistantsOff(rpc, "wws_key", "shortcut"), {
    locale: "fr-FR",
  });
  assertEquals(calls, [{
    fn: "assistants_off",
    args: { p_token: "wws_key", p_kind: "shortcut" },
  }]);
});

Deno.test("on, or a key that does not work: nothing stops the request", async () => {
  const { rpc } = fakeRpc({ data: null, error: null });
  assertEquals(await assistantsOff(rpc, "wwa_key", "assistant"), null);
});

Deno.test("a failed check lets the key's own call decide", async () => {
  const failed = fakeRpc({ data: null, error: { code: "PGRST202" } });
  assertEquals(await assistantsOff(failed.rpc, "wws_key", "shortcut"), null);
  const thrown = fakeRpc(new Error("network"));
  assertEquals(await assistantsOff(thrown.rpc, "wws_key", "shortcut"), null);
});

Deno.test("only this module's WW-MOD-001 is this module's refusal", () => {
  assert(isAssistantsOffError({
    hint: "module_off",
    message: "WW-MOD-001 module assistants is switched off",
  }));
  assert(
    !isAssistantsOffError({
      hint: "module_off",
      message: "WW-MOD-001 module meals is switched off",
    }),
  );
  assert(
    !isAssistantsOffError({
      hint: "shortcut_token_invalid",
      message: "WW-SHC-001 shortcut token invalid",
    }),
  );
  assert(!isAssistantsOffError(null));
});

Deno.test("the answer says so in every language and names where to switch it on", () => {
  const where: Record<Lang, string> = {
    de: "Einstellungen → Familie → Funktionen",
    en: "Settings → Family → Functions",
    fr: "Paramètres → Famille → Fonctions",
    es: "Ajustes → Familia → Funciones",
  };
  for (const lang of ["de", "en", "fr", "es"] as const) {
    assert(messagesFor(lang).switchedOff.includes(where[lang]), lang);
    assert(mcpMessagesFor(lang).switchedOff.includes(where[lang]), lang);
  }
});
