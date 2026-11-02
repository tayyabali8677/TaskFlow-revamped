// Runs the OLD app's real compiled src/lib/sync/import.ts (copied to a scratch
// dir by check.sh, never edited in place) against a Flutter export, with the
// Dexie database replaced by Map-backed tables. Usage: node run_real_import.js <scratch>
const fs = require('fs'), path = require('path'), zlib = require('zlib');
const scratch = process.argv[2];
const store = {};
class Table {
  constructor(n) { store[n] = this; this.m = new Map(); }
  async get(id) { return this.m.get(id); }
  async put(i) { this.m.set(i.id, i); return i.id; }
  async bulkPut(a) { for (const i of a) this.m.set(i.id, i); }
  async clear() { this.m.clear(); }
}
const tables = {};
global.__db = new Proxy({}, { get: (_, n) => (tables[n] ??= new Table(n)) });
global.__settingsWritten = 0;
const { importAppData } = require(path.join(scratch, 'out/lib/sync/import.js'));
const sizes = () => Object.fromEntries(Object.entries(tables).map(([k, t]) => [k, t.m.size]));
(async () => {
  const exp = JSON.parse(fs.readFileSync(path.join(scratch, 'export.taskflow'), 'utf8'));
  const gz = JSON.parse(zlib.gunzipSync(fs.readFileSync(path.join(scratch, 'export.taskflow.gz'))).toString());
  console.log('gz equals plain:', JSON.stringify(gz) === JSON.stringify(exp));
  const src = JSON.parse(fs.readFileSync(path.join(scratch, 'export.taskflow.source.json'), 'utf8'));
  // Old-app state: the original fixture plus rows in tables Flutter does not own.
  await importAppData({ ...src, version: 2 }, 'replace');
  await __db.habits.put({ id: 'h1', name: 'Run', updatedAt: '2026-01-01T00:00:00.000Z' });
  await __db.financeAccounts.put({ id: 'f1', name: 'Cash', updatedAt: '2026-01-01T00:00:00.000Z' });
  const victim = src.tasks[1];
  const t = await __db.tasks.get(victim.id);
  t.name = 'Edited in OLD app later'; t.updatedAt = '2027-01-01T00:00:00.000Z'; await __db.tasks.put(t);
  const before = sizes();
  const r = await importAppData(exp, 'merge');
  const after = sizes();
  console.log('real importAppData(merge) returned', JSON.stringify(r), 'settings written:', __settingsWritten);
  for (const k of Object.keys(after)) console.log(' ', k, before[k], '->', after[k]);
  const untouched = ['habits', 'financeAccounts', 'milestones', 'sections', 'pages'].every((k) => before[k] === after[k]);
  console.log('tables Flutter does not own untouched by merge:', untouched);
  console.log('old-app newer edit survived:', (await __db.tasks.get(victim.id)).name === 'Edited in OLD app later');
  console.log('Flutter edit applied:', (await __db.tasks.get(exp.tasks[0].id)).name === 'Edited in Flutter');
  console.log('new Flutter task present:', [...__db.tasks.m.values()].some((x) => x.name === 'Created in Flutter'));
  const snap = JSON.stringify([...__db.tasks.m.values()]);
  await importAppData(exp, 'merge');
  console.log('second merge identical:', snap === JSON.stringify([...__db.tasks.m.values()]));
  await importAppData(exp, 'replace');
  console.log('REPLACE wipes habits:', __db.habits.m.size === 0, '(hence merge-only warning)');
})();
