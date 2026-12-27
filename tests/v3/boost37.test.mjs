// Synthetic SQLite accounts only. Start with the actual shipped migrations,
// including earlier encrypted profiles, invoices, payments and reward rules.
import test from 'node:test';
import assert from 'node:assert/strict';
import {DatabaseSync} from 'node:sqlite';
import {readFileSync} from 'node:fs';
import {createHash,randomBytes} from 'node:crypto';
import {schema3} from '../../scripts/build-3.mjs';
import {schema34,transition34} from '../../scripts/lib/schema34.mjs';
import {schema35} from '../../scripts/lib/schema35.mjs';
import {schema36} from '../../scripts/lib/schema36.mjs';
import {transition37,schema37} from '../../scripts/lib/schema37.mjs';
import {executeLocal34} from '../../scripts/lib/migrate34.mjs';
import {boost35,boostChecks35} from '../../scripts/lib/boost35.mjs';
import {boost36,boostChecks36} from '../../scripts/lib/boost36.mjs';
import {boost37,boostChecks37} from '../../scripts/lib/boost37.mjs';
import {adapter25} from '../../scripts/lib/astra25-synthetic.mjs';
import {bonusCommand26,configureFence26,approveFenceNotice26,syncBonusOwner26} from '../../src/task01/bonus.mjs';
import {dataPin} from '../../src/v3/vault.mjs';
import {sealSign} from '../../src/v3/payload.mjs';

const base=schema3().full,vault=transition34(base);
const previous=schema36(schema35(schema34(base))),next=transition37(previous);
const read=file=>readFileSync(new URL('../../'+file,import.meta.url),'utf8');
const sql35=[read('release/ASTRA_2_5_CLEAN_SCHEMA.sql'),read('migrations/0032_astra251.sql'),
  read('migrations/0033_astra3.sql'),...vault.before,...vault.after,read('migrations/0035_friendly.sql')].join(';\n');
const sql36=read('migrations/0036_rewards.sql');
const date=n=>new Date(Date.UTC(2026,0,n)).toISOString().slice(0,10);
const daily=n=>[6,5,5,5,6,6,6][new Date(date(n)).getUTCDay()];

async function fixture(t,{version=37,recursive=false}={}){
  const db=new DatabaseSync(':memory:');
  t.after(()=>db.close());
  db.exec('PRAGMA foreign_keys=ON; PRAGMA recursive_triggers='+(recursive?'ON':'OFF')+';'+sql35);
  const env={DB:adapter25(db),ASTRA_DATA_KEY:randomBytes(32).toString('hex'),
    ASTRA_BONUS_FENCE_KEY:randomBytes(32).toString('hex'),ASTRA_BONUS_FENCE_NOTICE_ACK:'APPROVED_BONUS_FENCE_30_DAYS'};
  const run=(sql,...args)=>db.prepare(sql).run(...args);
  const all=(sql,...args)=>db.prepare(sql).all(...args);
  const get=(sql,...args)=>db.prepare(sql).get(...args);
  run('INSERT INTO astra3_vault(singleton,pin) VALUES(1,?)',await dataPin(env));
  await configureFence26(env);
  await approveFenceNotice26(env,'bonus-fence-30d-v1',env.ASTRA_BONUS_FENCE_NOTICE_ACK);
  const migrate36=()=>executeLocal34(db,[sql36]);
  const upgrade=()=>executeLocal34(db,[...next.before,...next.after]);
  const rollback=()=>executeLocal34(db,next.rollback);
  if(version>=36)migrate36();
  if(version>=37)upgrade();
  const user=async(id,ref=null)=>{
    const sign=await sealSign(env,{telegram_id:id},'aries');
    run("INSERT INTO astra_users(telegram_id,referrer_id,zodiac,created_at) VALUES(?,?,?,'2026-01-01')",id,ref,sign);
    assert.ok(await syncBonusOwner26(env,id));
  };
  const activate=()=>{
    db.exec("UPDATE astra_patch26 SET enabled=1,activated=1,start_day='2026-01-01' WHERE singleton=1");
    env.ASTRA_ECONOMY_V2_ENABLED='true';
  };
  const command=(id,kind,n=1)=>bonusCommand26(env,id,kind,{day:date(n),channel:kind==='channel'?'@synthetic':null});
  const manual=(id,n)=>command(id,'legacy_daily',n);
  const visit=(id,n)=>{
    const uid=id*100+n;
    run("INSERT OR IGNORE INTO astra_policy_events(update_id,telegram_id,day,source,legacy) VALUES(?,?,?,'message',0)",uid,id,date(n));
    run(`INSERT INTO astra_bonus_days26(telegram_id,day,streak,event_id,awarded_at)
      SELECT ?,?,1+coalesce((SELECT streak FROM astra_bonus_days26 WHERE telegram_id=? AND day=date(?,'-1 day')),0),?,unixepoch()
      ON CONFLICT(telegram_id,day) DO NOTHING`,id,date(n),id,date(n),uid);
  };
  const balance=id=>get('SELECT balance FROM astra_users WHERE telegram_id=?',id).balance;
  const supplement=(id,kind,n)=>get(`SELECT l.delta FROM astra_bonus_awards26 a JOIN astra_wallet_ledger l
    ON l.idempotency_key='boost35:'||a.award_id WHERE a.telegram_id=? AND a.kind=? AND a.day=?`,id,kind,date(n))?.delta??0;
  const snapshot=()=>['astra_users','astra_user_policy','astra_wallet_ledger','astra_bonus_awards26','astra_bonus_fences26',
    'astra_bonus_days26','astra_refund_accounts','astra_debt_repayments','astra_policy','astra_patch26','astra3_vault','sqlite_sequence']
    .map(table=>all('SELECT * FROM '+table+' ORDER BY rowid'));
  const checkSchema=manifest=>{
    const rows=all("SELECT name,type,sql FROM sqlite_master WHERE sql IS NOT NULL AND name NOT GLOB 'sqlite_*' ORDER BY name");
    assert.equal(rows.length,383);
    manifest.forEach((o,i)=>assert.ok(rows[i].name===o.name&&rows[i].type===o.type&&rows[i].sql===o.sql,o.name));
  };
  const audit=(checks=boostChecks37)=>{
    for(const sql of checks){
      const {check_name,violations}=get(sql);
      assert.equal(violations,0,check_name);
    }
    assert.deepEqual(all('PRAGMA foreign_key_check'),[]);
    assert.equal(get('SELECT count(*) n FROM astra_users u WHERE balance<>(SELECT sum(delta) FROM astra_wallet_ledger WHERE telegram_id=u.telegram_id)').n,0);
  };
  return {db,get,run,user,activate,command,manual,visit,balance,supplement,snapshot,checkSchema,audit,migrate36,upgrade,rollback};
}

test('0037 changes two triggers only, keeps 0035/0036 bytes and leaves every stored reward untouched',async t=>{
  const hash=x=>createHash('sha256').update(JSON.stringify(x)).digest('hex');
  assert.equal(hash([boost35,boostChecks35]),'2742d53d183ce1a6ec7cd026455dbcfdca698d712a00c46d689edd87be09cdda');
  assert.equal(hash([boost36,boostChecks36]),'d55bc5acabbc7ac7082a4359dfa9c69523665d603e36ceabefea3c9cefb43b10');
  assert.deepEqual(boost37.filter((o,i)=>o.sql!==boost36[i].sql).map(o=>o.name),['astra3_boost_post35','astra3_boost_guard35']);
  assert.deepEqual(schema37(previous),next.full);
  assert.throws(()=>transition37(next.full),/SCHEMA37_SOURCE/);
  assert.throws(()=>transition37(previous.slice(1)),/SCHEMA37_SOURCE/);
  const c=await fixture(t,{version:36});
  c.checkSchema(previous);
  await c.user(1);
  await c.command(1,'initial');
  await c.manual(1,1);
  assert.equal(c.balance(1),6);
  const prior=c.snapshot();
  c.upgrade();
  c.checkSchema(next.full);
  assert.throws(c.upgrade);
  assert.deepEqual(c.snapshot(),prior);
  c.audit();
  c.rollback();
  c.checkSchema(previous);
  assert.deepEqual(c.snapshot(),prior);
  c.audit(boostChecks36);
});

test('0037 manual local day pays 5 or 6 once across Sunday, Monday, Wednesday and Thursday',async t=>{
  const c=await fixture(t);
  await c.user(1);
  let expected=0;
  for(const n of [1,2,3,4,5,6,7,8,29,30,31,32,33]){
    await c.manual(1,n);
    await c.manual(1,n);
    expected+=daily(n);
    assert.equal(c.balance(1),expected,date(n));
    assert.equal(c.supplement(1,'legacy_daily',n),daily(n)-1);
  }
  assert.equal(c.get(boostChecks36[0]).violations,13);
  const before=c.snapshot();
  // Prove that the SQL itself refuses a downgrade before the first DROP.
  assert.throws(()=>c.db.exec(next.rollback.join(';\n')));
  c.checkSchema(next.full);
  assert.deepEqual(c.snapshot(),before);
  c.audit();
});

test('0037 V2 pays the same 5/6 and preserves 7 initial, 6 first three, 7 weekly and 10 at day thirty',async t=>{
  const c=await fixture(t);
  c.activate();
  await c.user(1);
  await c.command(1,'initial');
  let expected=7;
  assert.equal(c.balance(1),expected);
  for(let n=1;n<=35;n++){
    c.visit(1,n);
    c.visit(1,n);
    expected+=daily(n)+(n===3?6:0)+(n%7===0?7:0)+(n===30?10:0);
    assert.equal(c.balance(1),expected,date(n));
    assert.equal(c.supplement(1,'daily',n),daily(n)-2);
    if(n===30)assert.equal(expected,219);
  }
  assert.throws(c.rollback);
  c.audit();
});

test('0035 and 0036 manual and automatic awards survive retries and coexist with the higher rates',async t=>{
  const c=await fixture(t,{version:35});
  await c.user(1);
  await c.manual(1,1);
  assert.equal(c.balance(1),2);
  c.migrate36();
  await c.manual(1,2);
  assert.equal(c.balance(1),5);
  c.activate();
  await c.user(2);
  c.visit(2,1);
  c.visit(2,5);
  assert.equal(c.balance(2),5);
  const old=c.snapshot();
  c.upgrade();
  c.visit(2,1);
  c.visit(2,5);
  await c.manual(1,2);
  assert.deepEqual(c.snapshot(),old);
  c.audit(boostChecks36);
  c.audit();
  c.visit(2,6);
  assert.equal(c.balance(2),10);
  assert.equal(c.get(boostChecks36[0]).violations,1);
  c.audit();
});

for(const recursive of [false,true])test('0037 partial, full and excess debt with recursive triggers '+recursive,async t=>{
  const c=await fixture(t,{recursive});
  for(const auto of [false,true]){
    if(auto)c.activate();
    for(const n of [1,5])for(const debt of [1,3,4,5,6,8]){
      const id=(auto?100:0)+10*n+debt;
      await c.user(id);
      c.run('INSERT INTO astra_refund_accounts(payer_id,debt) VALUES(?,?)',id,debt);
      for(let repeat=0;repeat<2;repeat++){
        if(auto)c.visit(id,n);
        else await c.manual(id,n);
      }
      assert.equal(c.balance(id),Math.max(0,daily(n)-debt));
      assert.equal(c.get('SELECT debt FROM astra_refund_accounts WHERE payer_id=?',id).debt,Math.max(0,debt-daily(n)));
      assert.equal(c.get('SELECT sum(amount) n FROM astra_debt_repayments WHERE payer_id=?',id).n,Math.min(debt,daily(n)));
      assert.equal(c.get("SELECT amount FROM astra_debt_repayments WHERE payer_id=? AND ledger_key GLOB 'boost35:*'",id).amount,
        Math.min(debt,daily(n)-(auto?2:1)));
    }
  }
  c.audit();
});

test('0037 fences cross mode changes and deletion. Referral, channel and secret rates do not change',async t=>{
  const c=await fixture(t);
  await c.user(1);
  await c.manual(1,1);
  assert.equal(c.balance(1),6);
  c.run('DELETE FROM astra_users WHERE telegram_id=1');
  c.activate();
  await c.user(1);
  c.visit(1,1);
  assert.equal(c.balance(1),0);
  await c.user(2,1);
  for(const kind of ['referral','channel','gpt6']){
    await c.command(2,kind);
    await c.command(2,kind);
  }
  assert.equal(c.balance(1),10+5);
  assert.equal(c.balance(2),4+15+5);
  c.audit();
});

test('0037 overflow and ignored supplement or repayment abort the whole award and leave the right intact',async t=>{
  const c=await fixture(t);
  await c.user(1);
  c.run('UPDATE astra_users SET balance=9007199254740986 WHERE telegram_id=1');
  await assert.rejects(c.manual(1,1),/BOOST35_BALANCE/);
  assert.equal(c.balance(1),9007199254740986);
  c.run('UPDATE astra_users SET balance=0 WHERE telegram_id=1');
  c.run('INSERT INTO astra_refund_accounts(payer_id,debt) VALUES(1,2)');
  const before=c.snapshot();
  for(const [target,code] of [["astra_wallet_ledger WHEN NEW.reason='reward:boost35:legacy_daily'",/BOOST35_POST/],
    ['astra_debt_repayments',/BOOST35_REPAYMENT/]]){
    c.db.exec('CREATE TRIGGER test_ignore BEFORE INSERT ON '+target+' BEGIN SELECT RAISE(IGNORE); END');
    await assert.rejects(c.manual(1,1),code);
    assert.deepEqual(c.snapshot(),before);
    c.db.exec('DROP TRIGGER test_ignore');
  }
  await c.manual(1,1);
  assert.equal(c.balance(1),4);
  c.audit();
  c.db.exec("DROP TRIGGER astra3_boost_update35; UPDATE astra_wallet_ledger SET delta=4 WHERE reason='reward:boost35:legacy_daily'");
  assert.equal(c.get(boostChecks37[0]).violations,1);
});
