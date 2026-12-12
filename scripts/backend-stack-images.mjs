#!/usr/bin/env node
// Puts every image the Supabase CLI needs for backend CI's disposable stack (`supabase
// start`, `db reset`, `test db`) on the Docker host before the CLI runs. The CLI uses an
// image that is already present and otherwise gives up after three refused GHCR pulls, as
// on a runner whose GHCR pulls keep answering `toomanyrequests`. Here each missing image
// is pulled by its pinned digest from GHCR, then from the same digest on ECR Public or
// Docker Hub (scripts/image-pull.mjs), and tagged with the name the CLI looks for. Any other
// pull error fails the step at once.
//
// The pins must name the versions this CLI release runs: the step fails when
// `supabase services` reports another one, so a CLI bump updates them in the same change.
// The digests are the multi-arch index each registry serves for the tag.
import { execFileSync } from 'node:child_process';
import { pathToFileURL } from 'node:url';
import { pullImage } from './image-pull.mjs';

export const registry = 'ghcr.io';
const ecr = (name) => `public.ecr.aws/supabase/${name}`;
const hub = (name) => `docker.io/supabase/${name}`;
const pin = (name, tag, digest, mirrors) => ({ ref: `${registry}/supabase/${name}:${tag}`, digest, mirrors });

export const stackImages = [
  pin('postgres', '15.20.0.004', 'sha256:49653bf383f8e932839ae2b4723c5d7b367b00b5f507a24267eee39352030e58',
    [ecr('postgres'), hub('postgres')]),
  pin('gotrue', 'v2.198.0', 'sha256:ba8c0c82c574756c835c696df2a2c698020cc408a42034013d3712e34de7964d',
    [ecr('gotrue'), hub('gotrue')]),
  pin('postgrest', 'v16.6', 'sha256:5ce030c153500fe90ba157da4da8ba99ab51d3bc7b95e071bd0b544b67a632f7',
    [ecr('postgrest')]),
  pin('realtime', 'v2.177.1', 'sha256:d7592d8b5dc9dff915ffe4494b32b55cd3e3453f8a60a36ca24e0a97d46b600d',
    [ecr('realtime'), hub('realtime')]),
  pin('storage-api', 'v1.98.8', 'sha256:67aa2fc7c589be6aa7d6508d700c654581691f11ac8f0e501994d58d56b33fbe',
    [ecr('storage-api'), hub('storage-api')]),
  pin('edge-runtime', 'v1.79.5', 'sha256:2b418245cc8298f109df3c905cfe9508f0ecc71a2e3a2aabcc495d893839d502',
    [ecr('edge-runtime'), hub('edge-runtime')]),
  pin('postgres-meta', 'v1.0.0', 'sha256:39adce2ebf7f435eff58fde29a2445bc019202b88d170db754041fac3428e6d1',
    [ecr('postgres-meta'), hub('postgres-meta')]),
  // Not listed by `supabase services`; a stale pin here only means the CLI pulls the new
  // tag itself, without a mirror.
  pin('kong', '2.8.1', 'sha256:1b53405d8680a09d6f44494b7990bf7da2ea43f84a258c59717d4539abf09f6d',
    [ecr('kong')]),
  pin('mailpit', 'v1.31.3', 'sha256:ed9b00c609e77e99c79b93f1178255ebc271868920f2c69a8d166bd5634ed10d',
    [ecr('mailpit')]),
  pin('pg_prove', '3.36', 'sha256:eda7c5e68719e9c8287e78c017118407b48df904a51c935f5ab6098b8c0bc6bc',
    [ecr('pg_prove'), hub('pg_prove')]),
];

const baseName = (name) => name.split('/').pop();
const nameAndTag = (ref) => {
  const [, name, tag] = ref.match(/\/([^/:]+):([^/:]+)$/);
  return { name, tag };
};

// Pins whose tag differs from the version the installed CLI runs (`supabase services`).
export function stalePins(services, images = stackImages) {
  const local = new Map(services.map((s) => [baseName(s.name), s.local]));
  return images.flatMap(({ ref }) => {
    const { name, tag } = nameAndTag(ref);
    const wanted = local.get(name);
    return wanted && wanted !== tag ? [`${ref} (CLI runs ${wanted})`] : [];
  });
}

export async function prepareStackImages({ env = process.env, services, docker, ...options }) {
  if (env.SUPABASE_INTERNAL_IMAGE_REGISTRY !== registry) {
    throw new Error(`SUPABASE_INTERNAL_IMAGE_REGISTRY must be ${registry}; the CLI would look for other image names`);
  }
  const stale = stalePins(services);
  if (stale.length) {
    throw new Error(`Update the pins in scripts/backend-stack-images.mjs for this Supabase CLI: ${stale.join(', ')}`);
  }
  for (const image of stackImages) await pullImage(image, { docker, ...options });
}

if (import.meta.url === pathToFileURL(process.argv[1]).href) {
  const run = (cmd, ...args) => execFileSync(cmd, args, { encoding: 'utf8', stdio: ['pipe', 'pipe', 'pipe'] }).trim();
  const services = JSON.parse(run('npx', '--no-install', 'supabase', 'services', '-o', 'json'));
  if (!Array.isArray(services)) throw new Error('Unexpected `supabase services -o json` output');
  await prepareStackImages({ services, docker: (...args) => run('docker', ...args) });
}
