// importAppData control flow copied from /home/user/taskflow/src/lib/sync/import.ts (read only),
// with Dexie tables replaced by Maps.
const fs = require('fs'), zlib = require('zlib');
class Table { constructor(){ this.m = new Map() }
  async get(id){ return this.m.get(id) } async put(i){ this.m.set(i.id,i); return i.id }
  async bulkPut(a){ for (const i of a) this.m.set(i.id,i) } async clear(){ this.m.clear() } }
const names = ['tasks','recurringTasks','taskSchedule','subtasks','badges','areas','projects','milestones','sections','pages','habits','financeAccounts'];
function mkdb(){ const db={}; for(const n of names) db[n]=new Table(); return db }
async function mergeTable(table, items){ for (const item of items){ const existing = await table.get(item.id)
  if (!existing || (item.updatedAt && existing.updatedAt && existing.updatedAt < item.updatedAt)) await table.put(item) } }
async function importAppData(db, data, mode){
  if (!data.version || !data.tasks) throw new Error('Invalid .taskflow file');
  let settingsWritten = false;
  if (mode==='replace') for (const n of names) await db[n].clear();
  for (const n of names){ const rows=data[n]; if(!rows?.length) continue;
    if(mode==='merge') await mergeTable(db[n],rows); else await db[n].bulkPut(rows) }
  if (data.settings) settingsWritten = true;
  return {settingsWritten};
}
(async()=>{
  const out = process.argv[2];
  const text = fs.readFileSync(out,'utf8'); const exp = JSON.parse(text);
  const gz = JSON.parse(zlib.gunzipSync(fs.readFileSync(out+'.gz')).toString());
  console.log('gz equals plain:', JSON.stringify(gz)===JSON.stringify(exp));
  const src = JSON.parse(fs.readFileSync(out+'.source.json','utf8'));
  // "old app" state = the original fixture, plus data in tables Flutter doesn't own
  const db = mkdb();
  await importAppData(db, {...src, version:2}, 'replace');
  await db.habits.put({id:'h1',name:'Run',updatedAt:'2026-01-01T00:00:00.000Z'});
  await db.financeAccounts.put({id:'f1',name:'Cash',updatedAt:'2026-01-01T00:00:00.000Z'});
  // simulate a newer edit made in the old app after the import
  const victim = src.tasks[1]; const t = await db.tasks.get(victim.id);
  t.name = 'Edited in OLD app later'; t.updatedAt = '2027-01-01T00:00:00.000Z'; await db.tasks.put(t);
  const before = {}; for (const n of names) before[n] = db[n].m.size;
  const r = await importAppData(db, exp, 'merge');
  console.log('merge: settings written?', r.settingsWritten);
  for (const n of names) console.log(' ', n, before[n], '->', db[n].m.size);
  console.log('habits kept:', db.habits.m.size===1, ' finance kept:', db.financeAccounts.m.size===1);
  console.log('old-app newer edit survived:', (await db.tasks.get(victim.id)).name==='Edited in OLD app later');
  const first = exp.tasks[0]; console.log('Flutter edit applied:', (await db.tasks.get(first.id)).name==='Edited in Flutter');
  console.log('new Flutter task present:', [...db.tasks.m.values()].some(x=>x.name==='Created in Flutter'));
  // idempotent
  const snap = JSON.stringify([...db.tasks.m.values()]);
  await importAppData(db, exp, 'merge');
  console.log('second merge identical:', snap===JSON.stringify([...db.tasks.m.values()]));
  // replace mode demonstrates the documented hazard
  await importAppData(db, exp, 'replace');
  console.log('REPLACE wipes habits:', db.habits.m.size===0, '(hence merge-only warning)');
})();
