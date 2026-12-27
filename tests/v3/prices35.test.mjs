// No live credentials or network. Exercise the encrypted store, actual button
// handlers and both SQL price schedules on the same in-memory database.
import test from 'node:test';
import assert from 'node:assert/strict';
import {randomBytes} from 'node:crypto';
import {readFileSync} from 'node:fs';
import {fileURLToPath} from 'node:url';
import {DatabaseSync} from 'node:sqlite';
import {build} from 'esbuild';
import {schema3} from '../../scripts/build-3.mjs';
import {integrity3} from '../../scripts/check-3.mjs';
import {schema34,transition34} from '../../scripts/lib/schema34.mjs';
import {executeLocal34} from '../../scripts/lib/migrate34.mjs';
import {prices35,priceChecks35} from '../../scripts/lib/prices35.mjs';
import {adapter25} from '../../scripts/lib/astra25-synthetic.mjs';
import {store3 as legacy} from '../../src/v3/store.mjs';
import {create3 as oldUI} from '../../src/v3/runtime.mjs';
import {sealSign} from '../../src/v3/payload.mjs';
import {dataPin} from '../../src/v3/vault.mjs';

const root=new URL('../../',import.meta.url);
const {outputFiles}=await build({
  stdin:{resolveDir:fileURLToPath(root),contents:`export {store3} from './src/v3/store.mjs';
    export {create3} from './src/v3/runtime.mjs';`},
  bundle:true,format:'esm',write:false,define:{ASTRA_FRIENDLY35:'true'}
});
const source=outputFiles[0].text+'\n//# sourceURL=synthetic-prices35.mjs';
const {store3,create3}=await import('data:text/javascript;base64,'+Buffer.from(source).toString('base64'));
const base=schema3().full, encrypted=schema34(base), p=prices35(encrypted);
const up=[...p.before,...p.after];
const oldAudit=integrity3(true), newAudit=priceChecks35(oldAudit);
const checks=sql=>['invalid_price','pair_total'].map(name=>{
  const start=sql.indexOf("SELECT 'v3/"+name+"' AS check_name");
  assert.ok(start>=0);
  return sql.slice(start,sql.indexOf(';',start)+1);
});
const audit=db=>checks(newAudit).map(sql=>db.prepare(sql).get().violations);
const host={
  screen:async(env,id,header,body,rows)=>({header,body,rows}),
  send:async(env,id,body,rows)=>({body,rows})
};
const labels=page=>page.rows.flat().map(b=>b.text).join(' ');
const action=(page,prefix)=>{
  const button=page.rows.flat().find(b=>b.callback_data.startsWith('shell:'+prefix));
  assert.ok(button);
  assert.ok(Buffer.byteLength(button.callback_data)<=64);
  return button.callback_data.slice(6);
};
const closeCurrent=async user=>assert.equal(await user.cancel((await user.draft()).id),true);

async function fixture(t){
  const db=new DatabaseSync(':memory:');
  t.after(()=>db.close());
  db.exec('PRAGMA foreign_keys=ON');
  for(const path of ['release/ASTRA_2_5_CLEAN_SCHEMA.sql','migrations/0032_astra251.sql','migrations/0033_astra3.sql'])
    db.exec(readFileSync(new URL(path,root),'utf8'));
  const {before,after}=transition34(base);
  executeLocal34(db,[...before,...after]);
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
    const amount=one('SELECT balance FROM astra_users WHERE telegram_id=12').balance;
    assert.equal(amount,one('SELECT sum(delta) n FROM astra_wallet_ledger WHERE telegram_id=12').n);
    return amount;
  };
  const offer=async(user,kind,n,extended=false,correctionOf=null)=>user.quote(await user.begin(kind),{
    text:'Синтетический отчёт '+n+' / '+extended,extended,correctionOf,fingerprint:n.toString(16).padStart(64,'0')
  });
  const buy=async(user,price,...args)=>{
    const amount=balance();
    const q=await offer(user,...args);
    assert.equal(q?.price,price);
    assert.equal(one('SELECT due FROM astra3_quotes').due,price);
    const {result,status}=await user.confirm(q.id,q.version);
    assert.ok(['ok','repeat'].includes(status),status);
    assert.equal((await user.confirm(q.id,q.version)).status,'repeat');
    assert.equal(balance(),amount-price);
    return result;
  };
  const ui=route=>create3(host).page(env,12,route,true);
  return {env,db,one,balance,offer,buy,ui,advance:s=>{time+=s;}};
}

function checkSchema(db,expected){
  const rows=db.prepare("SELECT name,type,trim(sql) sql FROM sqlite_master WHERE sql IS NOT NULL AND name NOT GLOB 'sqlite_*' AND name<>'_cf_KV' ORDER BY name").all();
  assert.equal(rows.length,expected.length);
  rows.forEach((row,i)=>{
    for(const k of ['name','type','sql'])assert.equal(row[k],expected[i][k],row.name+' '+k);
  });
  assert.deepEqual(db.prepare('PRAGMA foreign_key_check').all(),[]);
}

test('0035 · byte-preserving reversible transition and stale 8 → 6 proposal',async t=>{
  const {db,env,offer,buy,balance,one,ui}=await fixture(t);
  const old=await legacy(env,12);
  const previous=await buy(old,14,'pair',1);
  const q=await offer(old,'pair',1,true);
  assert.equal(q.price,8);
  const rows=()=>['astra3_results','astra3_drafts','astra_processed_updates','astra_wallet_ledger'].map(n=>db.prepare('SELECT * FROM '+n+' ORDER BY rowid').all());
  const original=rows();
  assert.throws(()=>prices35(base));
  assert.throws(()=>prices35(p.full));
  for(const [plan,expected] of [[up,p.full],[p.rollback,encrypted],[up,p.full]]){
    assert.ok(plan.every(s=>!s.trimEnd().endsWith(';')));
    executeLocal34(db,plan);
    checkSchema(db,expected);
    assert.deepEqual(rows(),original);
    assert.throws(()=>executeLocal34(db,plan));
  }
  const next=await store3(env,12);
  assert.equal((await next.draft(q.id)).stalePrice,true);
  assert.equal(one('SELECT due FROM astra3_quotes').due,6);
  assert.equal((await next.confirm(q.id,q.version)).status,'stale');
  assert.equal((await old.confirm(q.id,q.version)).status,'stale');
  for(const route of ['v:resume','v:ok:'+q.id+':'+q.version]){
    const screen=await ui(route);
    assert.match(screen.body,/Списания не было/);
    assert.doesNotMatch(labels(screen),/Подтвердить/);
  }
  assert.deepEqual(rows(),original);
  assert.equal((await next.result(previous.id)).text,previous.text);
  const reopen=action(await ui('v:resume'),'v:cancel:'+q.id+':pair');
  assert.equal((await ui(reopen)).header,'Совместимость');
  const upgrade=await offer(next,'pair',1,true);
  assert.equal(upgrade.price,6);
  assert.throws(()=>executeLocal34(db,p.rollback));
  assert.equal((await next.confirm(upgrade.id,upgrade.version)).status,'ok');
  assert.equal(balance(),480);
  assert.throws(()=>executeLocal34(db,p.rollback));
  checkSchema(db,p.full);
  assert.deepEqual(audit(db),[0,0]);
});

test('0035 · changed offers require new consent, a free offer and an unfinished form remain valid',async t=>{
  const {db,env,offer,balance}=await fixture(t);
  const old=await legacy(env,12);
  for(const [kind,extended,from,to] of [
    ['portrait',true,12,10],['pair',false,14,12],['pair',true,22,20],['natal',false,55,49]
  ]){
    const q=await offer(old,kind,1,extended);
    assert.equal(q.price,from);
    executeLocal34(db,up);
    const user=await store3(env,12);
    assert.equal(db.prepare('SELECT due FROM astra3_quotes').get().due,to);
    assert.equal((await user.confirm(q.id,q.version)).status,'stale');
    assert.equal(balance(),500);
    executeLocal34(db,p.rollback);
  }
  const draft=await old.begin('portrait',{answers:[0,1],extended:true});
  executeLocal34(db,up);
  const user=await store3(env,12);
  assert.deepEqual(await user.draft(draft.id),draft);
  executeLocal34(db,p.rollback);
  const free=await offer(old,'portrait',2);
  executeLocal34(db,up);
  assert.equal((await user.confirm(free.id,free.version)).status,'ok');
  assert.equal(balance(),500);
  assert.deepEqual(audit(db),[0,0]);
});

test('0035 · retained paid reports, free repeats and 24h correction under both tariffs',async t=>{
  const {env,db,buy,offer,ui,advance}=await fixture(t);
  const old=await legacy(env,12);
  const oldLabels=async route=>labels(await oldUI(host).page(env,12,route,true));
  assert.match(await oldLabels('v:portrait'),/12 ✨/);
  assert.match(await oldLabels('v:pair'),/14 ✨.*22 ✨/);
  assert.match(await oldLabels('v:natal'),/55 ✨/);
  const portrait=await buy(old,12,'portrait',1,true);
  const natal=await buy(old,55,'natal',2);
  await buy(old,14,'pair',3);
  const upgraded=await buy(old,8,'pair',3,true);
  const detailed=await buy(old,22,'pair',4,true);
  executeLocal34(db,up);
  const next=await store3(env,12);
  assert.match(labels(await ui('v:portrait')),/10 ✨/);
  const pair=await ui('v:pair');
  assert.match(labels(pair),/12 ✨.*20 ✨/);
  assert.match(pair.body,/8 ✨.*14 ✨.*6 ✨/);
  assert.match(labels(await ui('v:natal')),/49 ✨/);
  assert.equal((await buy(next,0,'portrait',1,true)).text,portrait.text);
  assert.equal((await buy(next,0,'natal',2)).id,natal.id);
  assert.equal((await buy(next,0,'pair',3,true)).id,upgraded.id);
  assert.equal((await buy(next,0,'pair',4,true)).text,detailed.text);
  await buy(next,0,'pair',4);
  await buy(next,0,'portrait',5);
  await buy(next,10,'portrait',5,true);
  await buy(next,12,'pair',6);
  const plus=await buy(next,8,'pair',6,true);
  await buy(next,20,'pair',7,true);
  await buy(next,0,'pair',7);
  const current=await buy(next,49,'natal',8);
  for(const [r,n] of [[natal,9],[current,10]]){
    assert.match(labels(await ui('v:read:'+r.id)),/Исправить данные/);
    assert.match(labels(await ui('v:fix:'+r.id)),/Согласен · исправить/);
    const correction=await buy(next,0,'natal',n,false,r.id);
    assert.equal(correction.correctionOf,r.id);
    assert.doesNotMatch(labels(await ui('v:read:'+r.id)),/Исправить данные/);
    assert.equal(await offer(next,'natal',n+10,false,r.id),null);
    await closeCurrent(next);
    assert.equal(await offer(next,'natal',n+20,false,correction.id),null);
    await closeCurrent(next);
  }
  const expires=await buy(next,49,'natal',11);
  advance(86400);
  assert.equal(await offer(next,'natal',12,false,expires.id),null);
  await closeCurrent(next);
  assert.equal(await next.result(plus.id),null);
  assert.equal((await buy(next,0,'pair',6,true)).id,plus.id);
  assert.equal((await buy(next,0,'pair',3,true)).id,upgraded.id);
  assert.deepEqual(audit(db),[0,0]);
});

test('0035 · protect a migrated draft and a new sealed offer from old start and cancel buttons',async t=>{
  const {env,db,ui,balance}=await fixture(t);
  const old=await legacy(env,12);
  const replaced=await old.begin('pair');
  const active=await old.begin('portrait',{answers:[0],extended:true});
  assert.notEqual(replaced.id,active.id);
  executeLocal34(db,up);
  const user=await store3(env,12);
  const warning=await ui('v:begin:pair:1');
  assert.match(labels(warning),/Продолжить текущую.*Отменить/);
  assert.match((await ui(action(warning,'v:resume'))).header,/2 из/);
  assert.equal(await user.begin('natal'),null);
  assert.deepEqual(await user.draft(),active);
  const swap=action(warning,'v:cancel:'+active.id+':pair');
  const intro=await ui(swap);
  assert.equal(await user.draft(),null);
  await ui(action(intro,'v:begin:pair:1'));
  const fresh=await user.draft();
  assert.equal(fresh.kind,'pair');
  assert.equal(fresh.data.extended,true);
  const sealed=await user.quote(fresh,{text:'Проверка',fingerprint:'c'.repeat(64),extended:true});
  for(const button of [swap,'v:cancel:'+active.id,'v:begin:pair:1','v:begin:portrait:0','v:begin:natal:0']){
    await ui(button);
    assert.deepEqual(await user.draft(),sealed);
  }
  assert.match((await ui('v:resume')).body,/К оплате · 20/);
  await ui('v:cancel:'+sealed.id);
  await ui('v:begin:pair:1');
  assert.notEqual((await user.draft()).id,sealed.id);
  assert.equal(balance(),500);
});

test('0035 · parallel starts keep one draft, expiry and correction consent still work',async t=>{
  const {env,db,ui,buy,advance,balance}=await fixture(t);
  const paid=await buy(await legacy(env,12),55,'natal',23);
  executeLocal34(db,up);
  const user=await store3(env,12);
  const starts=await Promise.all([user.begin('pair'),user.begin('portrait')]);
  assert.equal(starts.filter(Boolean).length,1);
  assert.deepEqual(await user.draft(),starts.find(Boolean));
  advance(1800);
  await ui('v:begin:portrait:0');
  const active=await user.draft();
  assert.equal(active.kind,'portrait');
  const warning=await ui('v:begin:natal:0:'+paid.id);
  const switchToCorrection=action(warning,'v:cancel:'+active.id+':'+paid.id);
  const clock=t.mock.method(Date,'now',()=>(paid.created_at+86400)*1000);
  try{
    assert.equal((await ui(switchToCorrection)).header,'Обновите экран');
    assert.deepEqual(await user.draft(),active);
  }finally{clock.mock.restore();}
  const consent=await ui(switchToCorrection);
  assert.match(labels(consent),/Согласен · исправить/);
  assert.equal(await user.draft(),null);
  await ui(action(consent,'v:begin:natal:0:'+paid.id));
  const fix=await user.draft();
  assert.equal(fix.data.correctionOf,paid.id);
  const q=await user.quote(fix,{text:'Поправка',fingerprint:'a'.repeat(64),correctionOf:paid.id});
  assert.equal(q.price,0);
  assert.equal((await user.confirm(q.id,q.version)).status,'ok');
  assert.equal(balance(),445);
});

test('0035 · only report audit statements change, invented rates and incorrect upgrades fail',()=>{
  const withoutPrices=sql=>checks(sql).reduce((s,check)=>s.replace(check,''),sql);
  assert.equal(withoutPrices(newAudit)===withoutPrices(oldAudit),true);
  assert.throws(()=>priceChecks35(newAudit));
  const db=new DatabaseSync(':memory:');
  try {
    db.exec('CREATE TABLE astra3_results(id,generation,kind,fingerprint,price,extended,correction_of,created_at)');
    const add=db.prepare("INSERT INTO astra3_results VALUES(NULL,'u','pair','x',?,?,NULL,1)");
    for(const [base,upgrade,ok] of [[14,8,true],[14,6,true],[12,8,true],[12,6,false],[12,10,false],[14,7,false],[12,20,false]]){
      db.exec('DELETE FROM astra3_results');
      add.run(base,0);
      add.run(upgrade,1);
      assert.equal(audit(db).every(n=>n===0),ok);
    }
    db.exec("DELETE FROM astra3_results; INSERT INTO astra3_results VALUES(NULL,'u','portrait','x',9,1,NULL,1),(NULL,'u','natal','y',48,0,NULL,1)");
    assert.deepEqual(audit(db),[2,0]);
  } finally {db.close();}
});
