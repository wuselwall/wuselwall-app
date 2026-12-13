// The photo libraries a server knows, and the catalogue the apps list (specs/32 "Edge Function
// `photos`"). A new library is one file in ./providers/ and one line here.
import type { PhotoProvider, PhotoReceives } from "./types.ts";
import { immich } from "./providers/immich.ts";

/** Every plug-in, in the order the settings page lists them. */
export const PROVIDERS: readonly PhotoProvider[] = [immich];

export function findPhotoProvider(
  id: string,
  registry: readonly PhotoProvider[] = PROVIDERS,
): PhotoProvider | undefined {
  return registry.find((p) => p.id === id);
}

/** One entry of the `catalogue` answer. */
export type CatalogueEntry = {
  id: string;
  name: string;
  homepage: string;
  key_url: string | null;
  needs_key: boolean;
  needs_address: boolean;
  receives: PhotoReceives[];
  docs_url: string;
};

export function catalogue(registry: readonly PhotoProvider[] = PROVIDERS): { providers: CatalogueEntry[] } {
  return {
    providers: registry.map((p) => ({
      id: p.id,
      name: p.name,
      homepage: p.homepage,
      key_url: p.key_url,
      needs_key: p.needs_key,
      needs_address: p.needs_address,
      receives: [...p.receives],
      docs_url: p.docs_url,
    })),
  };
}
