// Public 0033 Worker, synthetic profiles and an in-memory node:sqlite DatabaseSync.
import test from 'node:test';
import assert from 'node:assert/strict';
import {createHash,randomBytes} from 'node:crypto';
import {schema3} from '../../scripts/build-3.mjs';
import {schema34} from '../../scripts/lib/schema34.mjs';
import {plan34,executeLocal34} from '../../scripts/lib/migrate34.mjs';
import {scope251} from '../../src/astra251/schema.mjs';
import {store3} from '../../src/v3/store.mjs';
import {unlockForecast} from '../../src/v3/forecast-vault.mjs';
import {setup3} from './helpers.mjs';

const full=schema3().full;
const key=()=>randomBytes(32).toString('hex');
const digest=value=>createHash('sha256').update(JSON.stringify(value)).digest('hex');
const schemaDigest=schema=>digest(schema.map(({name,type,sql})=>[name,type,sql.trim()]));
const ddl=db=>db.prepare("SELECT name,type,trim(sql) sql FROM sqlite_master WHERE sql IS NOT NULL AND name NOT GLOB 'sqlite_*' AND name<>'_cf_KV' ORDER BY name").all();
function snapshot(db){
  const schema=ddl(db),state={schema:schemaDigest(schema)};
  for(const {name,type} of schema){
    if(type!=='table')continue;
    assert.match(name,/^[A-Za-z_0-9]+$/);
    // Digest each table separately so failures identify the affected table
    // without printing values, SQL statements or ciphertext.
    const rows=db.prepare('SELECT * FROM "'+name+'"').all();
    state[name]=digest(rows.map(digest).sort());
  }
  return state;
}

test('plan34 and executeLocal34 · round trip, bad key and full rollback including DDL',async t=>{
  const c=await setup3({denyPragma:false});
  t.after(()=>c.close());
  const {fake,db}=c;
  const one=(sql,...args)=>db.prepare(sql).get(...args);
  const send=async update=>{
    const i=fake.calls.length;
    assert.equal((await fake.hook(update)).status,200);
    return fake.calls.slice(i).findLast(x=>x.method==='sendMessage').body;
  };
  await send(c.message(12,'/grant 12 100'));
  await send(c.message(12,'/zone Asia/Tokyo'));
  await send(c.message(14,'/start')); // pending choice, no zodiac
  const offer=await send(fake.click(12,'shell:forecast:extended'));
  const pay=offer.reply_markup.inline_keyboard.flat().find(b=>b.callback_data.startsWith('shell:forecast:pay:'));
  await send(fake.click(12,pay.callback_data));
  const forecast=one('SELECT * FROM astra_forecast_unlocks WHERE telegram_id=12');
  const make=async(id,options={})=>{
    let update=id*100;
    return store3(scope251({...fake.env,...options,v3Clock:{get updateId(){return ++update;}}}),id);
  };
  const owner=await make(12);
  const text="Проверка 'кавычек', кириллицы и 🌙\nВторая строка";
  const q=await owner.quote(await owner.begin('pair'),{text,fingerprint:'a'.repeat(64)});
  assert.equal((await owner.confirm(q.id,q.version)).status,'ok');
  const quote=await owner.quote(await owner.begin('natal'),{text:'Тестовая карта',fingerprint:'b'.repeat(64)});
  const answers={answers:[3,2,1],extended:true};
  const draft=await (await make(13)).begin('portrait',answers);
  const env={ASTRA_DATA_KEY:key()};
  const before=snapshot(db);
  assert.equal(before.schema,schemaDigest(full));
  const protect=await plan34(db,full,env);
  assert.deepEqual(snapshot(db),before);
  const failLate=plan=>assert.throws(()=>executeLocal34(db,[...plan,'SELECT * FROM synthetic_missing_table']),/synthetic_missing_table/);
  failLate(protect);
  assert.deepEqual(snapshot(db),before);
  executeLocal34(db,protect);
  const encrypted=snapshot(db);
  assert.equal(encrypted.schema,schemaDigest(schema34(full)));
  assert.equal(encrypted.astra_wallet_ledger,before.astra_wallet_ledger);
  assert.equal(one('SELECT zodiac FROM astra_users WHERE telegram_id=14').zodiac,null);
  assert.equal(one('SELECT count(*) n FROM astra3_drafts d JOIN astra_users u USING(telegram_id) WHERE d.sign=u.zodiac').n,2);
  assert.match(one('SELECT data FROM astra3_drafts WHERE telegram_id=13').data,/^"enc1\./);
  assert.equal(one('SELECT data FROM astra3_drafts WHERE telegram_id=12').data,'{}');
  assert.match(one('SELECT snapshot FROM astra3_drafts WHERE telegram_id=12').snapshot,/^enc1\./);
  assert.match(one('SELECT snapshot FROM astra3_results').snapshot,/^enc1\./);
  const loaded=await make(12,env);
  assert.equal(loaded.zone,'Asia/Tokyo');
  assert.equal(loaded.sign,'aries');
  assert.equal((await loaded.result(q.id)).text,text);
  assert.deepEqual(await unlockForecast(env,one('SELECT * FROM astra_forecast_unlocks')),{...forecast});
  const resumed=async (id,token)=>{
    const actor=await store3({...fake.env,...env,v3Clock:{updateId:9000}},id);
    return actor.draft(token);
  };
  assert.deepEqual((await resumed(13,draft.id)).data,answers);
  assert.equal((await resumed(12,quote.id)).price,55);
  await assert.rejects(plan34(db,full,{ASTRA_DATA_KEY:key()},true),/VAULT_PRECONDITION/);
  assert.deepEqual(snapshot(db),encrypted);
  const restore=await plan34(db,full,env,true);
  failLate(restore);
  assert.deepEqual(snapshot(db),encrypted);
  executeLocal34(db,restore);
  assert.deepEqual(snapshot(db),before);
  assert.deepEqual(db.prepare('PRAGMA foreign_key_check').all(),[]);
  assert.equal((await owner.confirm(quote.id,quote.version)).status,'ok');
});

test('plan34 · changed set of profiles invalidates a pending plan before migration',async t=>{
  const c=await setup3({denyPragma:false});
  t.after(()=>c.close());
  const plan=await plan34(c.db,full,{ASTRA_DATA_KEY:key()});
  c.db.exec('INSERT INTO astra_users(telegram_id) VALUES(17)');
  const changed=snapshot(c.db);
  assert.throws(()=>executeLocal34(c.db,plan));
  assert.deepEqual(snapshot(c.db),changed);
});
