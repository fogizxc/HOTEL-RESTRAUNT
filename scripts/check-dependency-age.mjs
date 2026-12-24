// Fails if any locked npm dependency version was published less than MIN_AGE_DAYS ago (supply-chain rule SEC-65).
import { readFileSync, existsSync } from 'node:fs';
const MIN_AGE_DAYS = Number(process.env.MIN_AGE_DAYS ?? 14);
const lockPath = 'package-lock.json';
if (!existsSync(lockPath)) { console.log('deps:age skipped (no package-lock.json yet)'); process.exit(0); }
const lock = JSON.parse(readFileSync(lockPath, 'utf8'));
const seen = new Map();
for (const [path, meta] of Object.entries(lock.packages ?? {})) {
  if (!path.includes('node_modules/') || meta.link) continue;
  const name = path.slice(path.lastIndexOf('node_modules/') + 'node_modules/'.length);
  seen.set(`${name}@${meta.version}`, { name, version: meta.version });
}
const cutoff = Date.now() - MIN_AGE_DAYS * 864e5; const young = []; const failed = [];
const queue = [...seen.values()];
async function worker() {
  for (let p = queue.pop(); p; p = queue.pop()) {
    try {
      const res = await fetch(`https://registry.npmjs.org/${p.name.replace('/', '%2F')}`);
      const full = res.ok ? await res.json() : null;
      const t = full?.time?.[p.version];
      if (!t) { failed.push(`${p.name}@${p.version} (no publish time)`); continue; }
      if (Date.parse(t) > cutoff) young.push(`${p.name}@${p.version} published ${t}`);
    } catch (e) { failed.push(`${p.name}@${p.version} (${e.message})`); }
  }
}
await Promise.all(Array.from({ length: 8 }, worker));
if (young.length || failed.length) {
  console.error(`deps:age FAILED\n too new (<${MIN_AGE_DAYS}d):\n  ${young.join('\n  ') || '-'}\n unverifiable:\n  ${failed.join('\n  ') || '-'}`); process.exit(1);
}
console.log(`deps:age ok (${seen.size} packages older than ${MIN_AGE_DAYS} days)`);
