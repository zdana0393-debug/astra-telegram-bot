import assert from 'node:assert/strict';
import {randomBytes} from 'node:crypto';
import {readFileSync} from 'node:fs';
import {DatabaseSync} from 'node:sqlite';
import test from 'node:test';
import {sealField,dataPin} from '../../src/v3/vault.mjs';
import {sealData,openData,sealSnapshot,openSnapshot,sealZone,openZone,sealSign,openSign} from '../../src/v3/payload.mjs';
import {store3,cleanup3} from '../../src/v3/store.mjs';
import {adapter25} from '../../scripts/lib/astra25-synthetic.mjs';
import {schema3} from '../../scripts/build-3.mjs';
import {transition34} from '../../scripts/lib/schema34.mjs';

const fresh=()=>({ASTRA_DATA_KEY:randomBytes(32).toString('hex')});
const row={telegram_id:12,generation:'a'.repeat(32),kind:'pair',extended:0,
  id:'1'.repeat(24),version:2,fingerprint:'b'.repeat(64)};
const denied=value=>assert.rejects(value,/^Error: DATA_VAULT_UNAVAILABLE$/);

test('V3 payload · signs and zones have fixed width, strict ASCII and exact space padding',async()=>{
  const env=fresh();
  for(const [value,seal,open,n] of [
    ['leo',sealSign,openSign,64],['sagittarius',sealSign,openSign,64],
    ['UTC',sealZone,openZone,128],['America/Argentina/Buenos_Aires',sealZone,openZone,128]
  ]){
    const text=await seal(env,row,value);
    assert.equal(text.length,n);
    assert.notEqual(await seal(env,row,value),text);
    assert.equal(await open(env,row,text),value);
    await denied(open(env,{...row,telegram_id:13},text));
    await denied(open(fresh(),row,text));
    await denied(open(env,row,value));
    await denied(open({},row,text));
    await denied(seal(env,row,value+' '));
  }
  const zone=await sealZone(env,row,'Asia/Tokyo');
  await denied(openZone(env,{...row,generation:'c'.repeat(32)},zone));
  const sign=await sealSign(env,{telegram_id:12},'leo');
  assert.equal(await openSign(env,row,sign),'leo');
  await denied(openZone(env,row,sign));
  const signContext=JSON.stringify(['astra3','sign',12]);
  const zoneContext=JSON.stringify(['astra3','zone',12,row.generation]);
  for(const bad of ['leo','leo'.padEnd(15)+'\t','leo'.padEnd(17),'bad'.padEnd(16)])
    await denied(openSign(env,row,await sealField(env,signContext,bad)));
  for(const bad of ['UTC','UTC'.padEnd(63)+'\n','A//B'.padEnd(64),'Мир'.padEnd(64)])
    await denied(openZone(env,row,await sealField(env,zoneContext,bad)));
});

test('V3 payload · answers bind to one draft version, reports to a stable entitlement',async()=>{
  const env=fresh();
  const answers=JSON.stringify({answers:[1,2,0,1],extended:false});
  const draft=await sealData(env,row,answers);
  assert.match(JSON.parse(draft),/^enc1\.[\w-]+$/);
  assert.equal(await openData(env,row,draft),answers);
  for(const changed of [{id:'2'.repeat(24)},{version:3},{kind:'portrait'},{generation:'other'},{telegram_id:13}])
    await denied(openData(env,{...row,...changed},draft));
  await denied(openData(env,row,answers));
  await denied(openData(env,row,'{}'));
  await denied(openData(env,row,' '+draft));
  await denied(openData({},row,draft));
  await denied(sealData({...env,ASTRA_DATA_KEY:null},row,answers));
  assert.equal(await sealData(env,{...row,sealed:1},'{}'),'{}');
  assert.equal(await openData(env,{...row,sealed:1},'{}'),'{}');
  await denied(sealData(env,{...row,sealed:1},answers));

  const report='Пример совместимости 🎴';
  const stored=await sealSnapshot(env,row,report);
  assert.equal(await openSnapshot(env,{...row,id:'2'.repeat(24),version:3,saved:1,price:0},stored),report);
  for(const changed of [{kind:'portrait'},{generation:'other'},{telegram_id:13},{extended:1},{fingerprint:'d'.repeat(64)}])
    await denied(openSnapshot(env,{...row,...changed},stored));
  await denied(openSnapshot(env,row,JSON.parse(draft)));
  await denied(openSnapshot(env,row,report));
  assert.equal(await openSnapshot(env,row,null),null);
  assert.equal(await openSign(env,row,null),null);
});

test('V3 payload · schema 0033 keeps clear values only when the key is absent',async()=>{
  for(const [seal,open,text] of [
    [sealSign,openSign,'legacy'],[sealZone,openZone,'Europe/Moscow'],
    [sealData,openData,'{"answers":[]}'],[sealSnapshot,openSnapshot,'Первый отчёт']
  ]){
    assert.equal(await seal({},row,text),text);
    assert.equal(await open({},row,text),text);
    await denied(seal({ASTRA_DATA_KEY:''},row,text));
    await denied(open({ASTRA_DATA_KEY:''},row,text));
  }
});

async function fixture(t){
  const db=new DatabaseSync(':memory:');
  t.after(()=>db.close());
  db.exec('PRAGMA foreign_keys=ON');
  for(const path of ['release/ASTRA_2_5_CLEAN_SCHEMA.sql','migrations/0032_astra251.sql','migrations/0033_astra3.sql'])
    db.exec(readFileSync(new URL('../../'+path,import.meta.url),'utf8'));
  const {before,after}=transition34(schema3().full);
  let update=0,time=Math.floor(Date.now()/1000);
  const env={...fresh(),DB:adapter25(db),ASTRA_RESULT_KEY:randomBytes(32).toString('hex'),
    v3Clock:{get updateId(){return ++update;}},
    [Symbol.for('astra251.storage-admission')]:async reserve=>assert.equal(reserve,65536)};
  db.exec('BEGIN;'+before.join(';\n'));
  db.prepare('INSERT INTO astra3_vault(singleton,pin) VALUES(1,?)').run(await dataPin(env));
  db.exec(after.join(';\n')+';COMMIT');
  db.function('unixepoch',()=>time);
  const sign=await sealSign(env,{telegram_id:12},'aries');
  db.prepare('INSERT INTO astra_users(telegram_id,zodiac) VALUES(12,?)').run(sign);
  db.exec("UPDATE astra_users SET balance=100 WHERE telegram_id=12; INSERT INTO astra_wallet_ledger(idempotency_key,telegram_id,delta,reason) VALUES('test-credit',12,100,'test')");
  const user=await store3(env,12);
  const one=query=>db.prepare(query).get();
  const balance=()=>{
    const {amount}=one('SELECT balance amount FROM astra_users WHERE telegram_id=12');
    assert.equal(amount,one('SELECT sum(delta) n FROM astra_wallet_ledger WHERE telegram_id=12').n);
    return amount;
  };
  const advance=seconds=>{time+=seconds;};
  return {env,db,sign,user,one,balance,advance};
}

test('0034 · encrypted paid pair, exact checkout, expiry, renewal and explicit save',async t=>{
  const {env,db,sign,user,one,balance,advance}=await fixture(t);
  assert.equal(user.sign,'aries');
  assert.equal(user.zone,'Europe/Moscow');
  assert.equal(await user.setZone('Asia/Tokyo'),true);
  assert.equal(await user.setZone('Asia/Tokyo'),false);
  assert.equal(one('SELECT zone FROM astra3_zones').zone.length,128);
  assert.equal((await store3(env,12)).zone,'Asia/Tokyo');
  await denied(store3({...env,...fresh()},12));
  const started=await user.begin('pair',{answers:[]});
  const first=one('SELECT * FROM astra3_drafts');
  assert.equal(first.sign,sign);
  assert.match(first.data,/^"enc1\./);
  const edited=await user.edit(started,{answers:[3,2,1]});
  assert.deepEqual((await user.draft()).data,{answers:[3,2,1]});
  assert.notEqual(first.data,one('SELECT data FROM astra3_drafts').data);
  const text='界'.repeat(4000);
  const quote=await user.quote(edited,{text,fingerprint:row.fingerprint});
  assert.equal(quote.price,14);
  const sealed=one('SELECT * FROM astra3_drafts');
  assert.equal(sealed.data,'{}');
  assert.match(sealed.snapshot,/^enc1\./);
  assert.ok(sealed.snapshot.length>4000&&sealed.snapshot.length<=24000);
  const pay=()=>user.confirm(quote.id,quote.version);
  assert.equal((await pay()).result.text,text);
  assert.equal((await pay()).status,'repeat');
  assert.equal(balance(),86);
  assert.equal(one('SELECT snapshot FROM astra3_results').snapshot,sealed.snapshot);
  assert.equal(one('SELECT count(*) n FROM astra3_drafts').n,0);
  advance(86400);
  assert.equal(await user.result(quote.id),null);
  await cleanup3(env);
  assert.equal(one('SELECT snapshot FROM astra3_results').snapshot,null);
  const replacement=await user.quote(await user.begin('pair'),{text,fingerprint:row.fingerprint});
  assert.equal(replacement.price,0);
  const renewed=await user.confirm(replacement.id,replacement.version);
  assert.equal(renewed.result.text,text);
  assert.equal(renewed.result.id,quote.id);
  assert.notEqual(one('SELECT snapshot FROM astra3_results').snapshot,sealed.snapshot);
  assert.equal(await user.save(quote.id),false);
  assert.equal(await user.save(renewed.result.saveToken),true);
  assert.equal((await user.result(quote.id)).text,text);
  assert.equal(balance(),86);
  db.exec('DELETE FROM astra_users WHERE telegram_id=12');
  assert.equal(await user.result(quote.id),null);
  assert.equal(one('SELECT count(*) n FROM astra3_zones').n,0);
  assert.deepEqual(db.prepare('PRAGMA foreign_key_check').all(),[]);
});

test('0034 · mismatched or unauthenticated data cannot debit before or after verification',async t=>{
  const {env,user,balance,one}=await fixture(t);
  const quote=await user.quote(await user.begin('natal'),{text:'Синтетическая карта',fingerprint:row.fingerprint});
  assert.equal(quote.price,55);
  const original=one('SELECT * FROM astra3_drafts');
  const alternate=await sealSnapshot(env,original,'Другой текст');
  const db=env.DB;
  // Simulate an inconsistent D1 read without disabling the production triggers.
  for(const [snapshot,expected] of [['enc1.invalid','storage'],['clear text','storage'],[alternate,'stale']]){
    let inspected=false;
    env.DB={...db,prepare(sql){
      const statement=db.prepare(sql);
      if(!sql.includes('FROM astra3_quotes WHERE'))return statement;
      if(sql.startsWith('INSERT'))return statement;
      return {bind(...values){
        const bound=statement.bind(...values);
        return {async first(){inspected=true;return {...await bound.first(),snapshot};}};
      }};
    }};
    assert.equal((await user.confirm(quote.id,quote.version)).status,expected);
    assert.ok(inspected);
    assert.equal(balance(),100);
    assert.equal(one('SELECT count(*) n FROM astra3_results').n,0);
    assert.equal(one('SELECT snapshot FROM astra3_drafts').snapshot,original.snapshot);
  }
  env.DB=db;
  assert.equal((await user.confirm(quote.id,quote.version)).result.text,'Синтетическая карта');
  assert.equal(balance(),45);
});
