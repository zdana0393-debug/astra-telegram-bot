// Public schemas and synthetic D1 only. Compile the two tariffs side by side
// without writing or reading a generated Worker.
import test from 'node:test';
import assert from 'node:assert/strict';
import {DatabaseSync} from 'node:sqlite';
import {randomBytes} from 'node:crypto';
import {readFileSync} from 'node:fs';
import {fileURLToPath} from 'node:url';
import {build} from 'esbuild';
import {schema3} from '../../scripts/build-3.mjs';
import {integrity3} from '../../scripts/check-3.mjs';
import {schema34,transition34} from '../../scripts/lib/schema34.mjs';
import {transition35} from '../../scripts/lib/schema35.mjs';
import {executeLocal34} from '../../scripts/lib/migrate34.mjs';
import {priceChecks35} from '../../scripts/lib/prices35.mjs';
import {prices36,priceChecks36} from '../../scripts/lib/prices36.mjs';
import {adapter25} from '../../scripts/lib/astra25-synthetic.mjs';
import {store3 as store34} from '../../src/v3/store.mjs';
import {sealSign} from '../../src/v3/payload.mjs';
import {dataPin} from '../../src/v3/vault.mjs';

const root=new URL('../../',import.meta.url);
async function compile(version){
  const {outputFiles}=await build({stdin:{resolveDir:fileURLToPath(root),
    contents:"export {store3} from './src/v3/store.mjs'; export {create3} from './src/v3/runtime.mjs';"},
    bundle:true,format:'esm',write:false,define:{ASTRA_FRIENDLY35:'true',ASTRA_GENEROUS36:String(version===36)}});
  const source=outputFiles[0].text+'\n//# sourceURL=synthetic-report-'+version+'.mjs';
  return import('data:text/javascript;base64,'+Buffer.from(source).toString('base64'));
}
const [old,current]=await Promise.all([compile(35),compile(36)]);
const base=schema3().full,p34=transition34(base),p35=transition35(schema34(base)),p36=prices36(p35.full);
const audit35=priceChecks35(integrity3(true,p36.full)),audit36=priceChecks36(audit35);
const statements=sql=>['invalid_price','pair_total'].map(name=>{
  const start=sql.indexOf("SELECT 'v3/"+name+"' AS check_name");
  assert.ok(start>=0);
  return sql.slice(start,sql.indexOf(';',start)+1);
});
const checks=db=>statements(audit36).map(s=>db.prepare(s).get().violations);
const host={screen:async(env,id,header,body,rows)=>({header,body,rows}),send:async(env,id,body,rows)=>({body,rows})};
const labels=page=>page.rows.flat().map(b=>b.text).join(' ');

async function fixture(t){
  const db=new DatabaseSync(':memory:');
  t.after(()=>db.close());
  db.exec('PRAGMA foreign_keys=ON');
  for(const path of ['release/ASTRA_2_5_CLEAN_SCHEMA.sql','migrations/0032_astra251.sql','migrations/0033_astra3.sql'])
    db.exec(readFileSync(new URL(path,root),'utf8'));
  const up=p=>executeLocal34(db,[...p.before,...p.after]);
  const back=()=>executeLocal34(db,p36.rollback);
  up(p34);
  let time=Math.floor(Date.now()/1000),update=0;
  db.function('unixepoch',()=>time);
  const env={DB:adapter25(db),ASTRA_DATA_KEY:randomBytes(32).toString('hex'),ASTRA_RESULT_KEY:randomBytes(32).toString('hex'),
    ASTRA_NATAL_APPROVED:'SKY1_VALIDATED',v3Clock:{get updateId(){return ++update;}},
    [Symbol.for('astra251.storage-admission')]:async reserve=>assert.equal(reserve,65536)};
  db.prepare('INSERT INTO astra3_vault(singleton,pin) VALUES(1,?)').run(await dataPin(env));
  db.prepare('INSERT INTO astra_users(telegram_id,zodiac) VALUES(12,?)').run(await sealSign(env,{telegram_id:12},'aries'));
  db.exec("UPDATE astra_users SET balance=500 WHERE telegram_id=12; INSERT INTO astra_wallet_ledger(idempotency_key,telegram_id,delta,reason) VALUES('test-credit',12,500,'test')");
  const one=query=>db.prepare(query).get();
  Object.assign(env.v3Clock,{id:12,generation:one('SELECT generation FROM astra_user_policy WHERE telegram_id=12').generation});
  const balance=()=>{
    const n=one('SELECT balance FROM astra_users WHERE telegram_id=12').balance;
    assert.equal(n,one('SELECT sum(delta) n FROM astra_wallet_ledger WHERE telegram_id=12').n);
    return n;
  };
  const offer=async(user,kind,n,extended=false,correctionOf=null)=>user.quote(await user.begin(kind),{
    fingerprint:n.toString(16).padStart(64,'0'),text:'Отчёт '+n+' / '+extended,extended,correctionOf
  });
  const buy=async(user,price,...args)=>{
    const before=balance(),q=await offer(user,...args);
    assert.equal(q?.price,price);
    assert.equal(one('SELECT due FROM astra3_quotes').due,price);
    const {result,status}=await user.confirm(q.id,q.version);
    assert.ok(['ok','repeat'].includes(status),status);
    assert.equal((await user.confirm(q.id,q.version)).status,'repeat');
    assert.equal(balance(),before-price);
    return result;
  };
  const ui=(route,api=current)=>api.create3(host).page(env,12,route,true);
  return {db,env,up,back,offer,buy,balance,ui,one,advance:n=>{time+=n;}};
}

function schema(db,expected){
  const rows=db.prepare("SELECT name,type,trim(sql) sql FROM sqlite_master WHERE sql IS NOT NULL AND name NOT GLOB 'sqlite_*' AND name<>'_cf_KV' ORDER BY name").all();
  assert.equal(rows.length,expected.length);
  rows.forEach((row,i)=>{
    for(const k of ['name','type','sql'])assert.equal(row[k],expected[i][k],row.name+' '+k);
  });
  assert.deepEqual(db.prepare('PRAGMA foreign_key_check').all(),[]);
}

test('0036 · old 14+6 stays reversible, new 12+6 rejects rollback before and after payment',async t=>{
  const {db,env,up,back,buy,offer,ui,balance}=await fixture(t);
  await buy(await store34(env,12),14,'pair',1);
  up(p35);
  const user35=await old.store3(env,12);
  await buy(user35,6,'pair',1,true);
  await buy(user35,12,'pair',2);
  const stale=await offer(user35,'pair',2,true);
  assert.equal(stale.price,8);
  const records=()=>['astra3_results','astra3_drafts','astra_processed_updates','astra_wallet_ledger']
    .map(table=>db.prepare('SELECT * FROM '+table+' ORDER BY rowid').all());
  const original=records();
  assert.throws(()=>prices36(schema34(base)));
  assert.throws(()=>prices36(p36.full));
  assert.ok([...p36.before,...p36.after,...p36.rollback].every(s=>!s.trimEnd().endsWith(';')));
  for(const plan of [p36,p35,p36]){
    if(plan===p36)up(p36);else back();
    schema(db,plan.full);
    assert.deepEqual(records(),original);
    assert.throws(()=>plan===p36?up(p36):back());
  }
  const user36=await current.store3(env,12);
  for(const owner of [user35,user36])assert.equal((await owner.confirm(stale.id,stale.version)).status,'stale');
  assert.match((await ui('v:ok:'+stale.id+':'+stale.version)).body,/Списания не было/);
  assert.deepEqual(records(),original);
  assert.equal(await user36.cancel(stale.id),true);
  const q=await offer(user36,'pair',2,true);
  assert.equal(q.price,6);
  assert.throws(back);
  assert.equal((await user36.confirm(q.id,q.version)).status,'ok');
  assert.throws(back);
  schema(db,p36.full);
  assert.equal(balance(),462);
  assert.deepEqual(checks(db),[0,0]);
});

test('0036 · old sealed tariffs demand new consent, unfinished and free drafts survive',async t=>{
  const {db,env,up,back,offer,balance,one,ui}=await fixture(t);
  up(p35);
  const user35=await old.store3(env,12);
  for(const [kind,extended,from,to] of [
    ['portrait',true,10,9],['pair',false,12,11],['pair',true,20,18],['natal',false,49,43]
  ]){
    const q=await offer(user35,kind,1,extended);
    assert.equal(q.price,from);
    up(p36);
    const user=await current.store3(env,12);
    assert.equal(one('SELECT due FROM astra3_quotes').due,to);
    assert.equal((await user.draft()).stalePrice,true);
    assert.equal((await user.confirm(q.id,q.version)).status,'stale');
    assert.doesNotMatch(labels(await ui('v:resume')),/Подтвердить/);
    assert.equal(balance(),500);
    assert.equal(await user.cancel(q.id),true);
    back();
  }
  const active=await user35.begin('portrait',{answers:[0,2],extended:true});
  up(p36);
  const user=await current.store3(env,12);
  await ui('v:begin:pair:0');
  assert.deepEqual(await user.draft(),active);
  assert.equal(await user.cancel(active.id),true);
  back();
  const free=await offer(user35,'portrait',2);
  up(p36);
  assert.equal((await user.confirm(free.id,free.version)).status,'ok');
  assert.equal(balance(),500);
  assert.deepEqual(checks(db),[0,0]);
});

test('0036 · old entitlements, three upgrade differences and one free correction on 55, 49 and 43',async t=>{
  const {db,env,up,buy,offer,ui,advance}=await fixture(t);
  const u34=await store34(env,12);
  const first=await buy(u34,55,'natal',1);
  const portrait=await buy(u34,12,'portrait',2,true);
  await buy(u34,14,'pair',3);
  const oldFull=await buy(u34,22,'pair',4,true);
  up(p35);
  const u35=await old.store3(env,12);
  assert.match(labels(await ui('v:pair',old)),/12 ✨.*20 ✨/);
  const second=await buy(u35,49,'natal',5);
  const previous=await buy(u35,10,'portrait',6,true);
  await buy(u35,12,'pair',7);
  const former=await buy(u35,20,'pair',8,true);
  up(p36);
  const user=await current.store3(env,12);
  assert.match(labels(await ui('v:portrait')),/9 ✨/);
  assert.match(labels(await ui('v:natal')),/43 ✨/);
  const pair=await ui('v:pair');
  assert.match(labels(pair),/11 ✨.*18 ✨/);
  assert.match(pair.body,/11 ✨.*7 ✨.*12 ✨.*6 ✨.*14 ✨.*4 ✨/);
  for(const [r,n] of [[first,1],[portrait,2],[oldFull,4],[second,5],[previous,6],[former,8]]){
    const repeat=await buy(user,0,r.kind,n,r.extended);
    assert.equal(repeat.id,r.id);
    assert.equal(repeat.text,r.text);
    assert.equal(repeat.price,r.price);
  }
  await buy(user,4,'pair',3,true);
  await buy(user,6,'pair',7,true);
  await buy(user,11,'pair',9);
  const extended=await buy(user,7,'pair',9,true);
  await buy(user,18,'pair',10,true);
  await buy(user,0,'pair',10);
  await buy(user,9,'portrait',11,true);
  const third=await buy(user,43,'natal',12);
  for(const [r,n] of [[first,13],[second,14],[third,15]]){
    assert.match(labels(await ui('v:read:'+r.id)),/Исправить данные/);
    assert.match(labels(await ui('v:fix:'+r.id)),/Согласен · исправить/);
    const correction=await buy(user,0,'natal',n,false,r.id);
    assert.equal(correction.correctionOf,r.id);
    assert.doesNotMatch(labels(await ui('v:read:'+r.id)),/Исправить данные/);
    for(const token of [r.id,correction.id]){
      assert.equal(await offer(user,'natal',31,false,token),null);
      assert.equal(await user.cancel((await user.draft()).id),true);
    }
  }
  const expires=await buy(user,43,'natal',16);
  advance(86400);
  assert.equal(await offer(user,'natal',32,false,expires.id),null);
  assert.equal(await user.cancel((await user.draft()).id),true);
  assert.equal(await user.result(extended.id),null);
  assert.equal((await buy(user,0,'pair',9,true)).id,extended.id);
  assert.equal((await buy(user,0,'pair',4,true)).id,oldFull.id);
  assert.deepEqual(checks(db),[0,0]);
});

test('0036 · manifest unchanged by checks, valid historical totals only and no invented upgrades',()=>{
  const omit=sql=>statements(sql).reduce((s,stmt)=>s.replace(stmt,''),sql);
  assert.equal(omit(audit36)===omit(audit35),true);
  assert.throws(()=>priceChecks36(audit36));
  const db=new DatabaseSync(':memory:');
  try{
    db.exec('CREATE TABLE astra3_results(id,generation,kind,fingerprint,price,extended,correction_of,created_at)');
    const add=db.prepare("INSERT INTO astra3_results VALUES(NULL,'u','pair','x',?,?,NULL,1)");
    for(const [base,valid] of [[14,[4,6,8]],[12,[6,8]],[11,[7]]]){
      for(const extra of [0,4,5,6,7,8,9,10,18,20,22]){
        db.exec('DELETE FROM astra3_results');
        add.run(base,0);
        add.run(extra,1);
        assert.equal(checks(db).every(n=>n===0),valid.includes(extra),base+'+'+extra);
      }
    }
    db.exec("DELETE FROM astra3_results; INSERT INTO astra3_results VALUES(NULL,'u','portrait','x',8,1,NULL,1),(NULL,'u','natal','y',42,0,NULL,1)");
    assert.deepEqual(checks(db),[2,0]);
  }finally{db.close();}
});
