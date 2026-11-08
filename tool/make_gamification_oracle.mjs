// Generates packages/tf_domain/test/oracle/gamification_oracle.json from the
// OLD app's own pure functions (plan O-8). Read-only on the old repo.
//
//   OLD_APP=/home/user/taskflow node tool/make_gamification_oracle.mjs
//
// The old functions live in files that import Dexie and window, so they cannot
// be imported. Each pure function is cut out of its source text, its TypeScript
// annotations are stripped by hand-written rules for the few shapes used here,
// and the result is evaluated. If a function changes shape upstream the
// extraction throws instead of silently producing a different oracle.
import { readFileSync, writeFileSync, mkdirSync } from 'node:fs';
import { dirname, join } from 'node:path';
import { fileURLToPath } from 'node:url';

const old = process.env.OLD_APP ?? '/home/user/taskflow';
const gam = readFileSync(join(old, 'src/lib/gamification.ts'), 'utf8');
const rpg = readFileSync(join(old, 'src/lib/db/rpg.ts'), 'utf8');

function cut(src, startMarker) {
  const i = src.indexOf(startMarker);
  if (i < 0) throw new Error(`missing ${startMarker}`);
  let depth = 0;
  let started = false;
  for (let j = src.indexOf('{', i); j < src.length; j++) {
    if (src[j] === '{') { depth++; started = true; }
    if (src[j] === '}') { depth--; }
    if (started && depth === 0) return src.slice(i, j + 1);
  }
  throw new Error(`unterminated ${startMarker}`);
}

function strip(fn) {
  return fn
    .replace(/^export /, '')
    .replace(/\(([^)]*)\)\s*:\s*[^{]+\{/, (m, args) =>
      `(${args.replace(/:\s*[A-Za-z<>\[\]{}|?,; ]+?(?=,|$)/g, '').replace(/\?/g, '')}) {`)
    ;
}

const xpToLevel = new Function(`${strip(cut(gam, 'export function xpToLevel'))}; return xpToLevel`)();
const statLevel = new Function(`${strip(cut(rpg, 'export function statLevel'))}; return statLevel`)();
const rankForRatio = new Function(`${strip(cut(rpg, 'function rankForRatio'))}; return rankForRatio`)();
const statForCategory = new Function(
  `${strip(cut(rpg, 'export function statForCategory'))}; return statForCategory`)();

function xpProgress(xp) {
  const level = xpToLevel(xp);
  let base = 0;
  for (let i = 1; i < level; i++) base += i * 50;
  return { level, current: xp - base, needed: level * 50 }; // as xpForNextLevel
}
function statProgress(xp) {
  const level = statLevel(xp);
  let base = 0;
  for (let i = 1; i < level; i++) base += i * 30;
  return { level, current: xp - base, needed: level * 30 }; // as statProgress
}

const xps = [];
for (let x = 0; x <= 1200; x += 7) xps.push(x);
for (const x of [49, 50, 51, 149, 150, 151, 299, 300, 499, 500, 749, 750,
  1000, 5000, 12475, 12500, 12525, 100000, 250000]) xps.push(x);
const unique = [...new Set(xps)].sort((a, b) => a - b);

const out = {
  generatedFrom: 'src/lib/gamification.ts and src/lib/db/rpg.ts',
  xp: unique.map((x) => ({ xp: x, level: xpToLevel(x), ...xpProgress(x) })),
  stat: unique.map((x) => ({ xp: x, level: statLevel(x), ...statProgress(x) })),
  rank: [0, 0.1, 0.49, 0.5, 0.74, 0.75, 0.99, 1, 1.19, 1.2, 1.49, 1.5, 3].map(
    (r) => ({ ratio: r, rank: rankForRatio(r) })),
  category: ['health', 'Growth', 'WORK', 'finance', 'home', 'other', '', null,
    undefined].map((c) => ({ category: c ?? null, stat: statForCategory(c) })),
};

const here = dirname(fileURLToPath(import.meta.url));
const dest = join(here, '../packages/tf_domain/test/oracle/gamification_oracle.json');
mkdirSync(dirname(dest), { recursive: true });
writeFileSync(dest, JSON.stringify(out, null, 1) + '\n');
console.log(`wrote ${dest}: ${out.xp.length} xp rows`);
