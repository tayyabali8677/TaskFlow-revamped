// Generates packages/tf_domain/test/oracle/analytics_oracle.json: 20 inputs
// each for the old app's mood-productivity formula and Pearson correlation.
//
// Those formulas live inside a React component (MoodProductivityChart.tsx), so
// they cannot be imported. The expressions below are copied from that file
// line for line (plan O-8: "port by hand with a table test of 20 inputs"); the
// script first checks the old source still contains them, so a change upstream
// fails loudly here instead of leaving a stale oracle.
//
//   OLD_APP=/home/user/taskflow node tool/make_analytics_oracle.mjs
import { readFileSync, writeFileSync, mkdirSync } from 'node:fs';
import { dirname, join } from 'node:path';
import { fileURLToPath } from 'node:url';

const old = process.env.OLD_APP ?? '/home/user/taskflow';
const src = readFileSync(
  join(old, 'src/components/analytics/MoodProductivityChart.tsx'), 'utf8');
for (const needle of [
  'Math.round(((focusByDay[m.date] ?? 0) / 60) * 5 + (doneByDay[m.date] ?? 0) * 2)',
  'const num = data.reduce((s, d) => s + (d.mood - xm) * (d.productivity - ym), 0)',
  'if (dx === 0 || dy === 0) return 0',
]) {
  if (!src.includes(needle)) throw new Error(`old source changed: ${needle}`);
}

const productivity = (focusMins, done) => Math.round((focusMins / 60) * 5 + done * 2);

function pearson(moods, prods) {
  const data = moods.map((mood, i) => ({ mood, productivity: prods[i] }));
  const n = data.length;
  const xm = data.reduce((s, d) => s + d.mood, 0) / n;
  const ym = data.reduce((s, d) => s + d.productivity, 0) / n;
  const num = data.reduce((s, d) => s + (d.mood - xm) * (d.productivity - ym), 0);
  const dx = Math.sqrt(data.reduce((s, d) => s + (d.mood - xm) ** 2, 0));
  const dy = Math.sqrt(data.reduce((s, d) => s + (d.productivity - ym) ** 2, 0));
  if (dx === 0 || dy === 0) return 0;
  return num / (dx * dy);
}

// A small deterministic generator so the fixture is reproducible.
let s = 12345;
const next = () => (s = (s * 1103515245 + 12345) % 2147483648);

const productivityRows = [];
for (let i = 0; i < 20; i++) {
  const focus = next() % 240;
  const done = next() % 9;
  productivityRows.push({ focus, done, value: productivity(focus, done) });
}
// Half-way cases: 7.5, 12.5 and so on must round up as Math.round does.
productivityRows.push({ focus: 90, done: 0, value: productivity(90, 0) });
productivityRows.push({ focus: 150, done: 0, value: productivity(150, 0) });

const pearsonRows = [];
for (let i = 0; i < 20; i++) {
  const n = 3 + (next() % 10);
  const moods = Array.from({ length: n }, () => 1 + (next() % 5));
  const prods = Array.from({ length: n }, () => next() % 30);
  pearsonRows.push({ moods, prods, r: pearson(moods, prods) });
}
pearsonRows.push({ moods: [3, 3, 3], prods: [1, 2, 3], r: 0 });

const here = dirname(fileURLToPath(import.meta.url));
const dest = join(here, '../packages/tf_domain/test/oracle/analytics_oracle.json');
mkdirSync(dirname(dest), { recursive: true });
writeFileSync(dest, JSON.stringify({ productivity: productivityRows, pearson: pearsonRows }, null, 1) + '\n');
console.log(`wrote ${dest}`);
