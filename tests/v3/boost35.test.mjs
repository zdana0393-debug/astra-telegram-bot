import test from 'node:test';
import assert from 'node:assert/strict';
import {DatabaseSync} from 'node:sqlite';
import {readFileSync} from 'node:fs';
import {randomBytes} from 'node:crypto';
import {schema3} from '../../scripts/build-3.mjs';
import {schema34,transition34} from '../../scripts/lib/schema34.mjs';
import {boost35,boostChecks35} from '../../scripts/lib/boost35.mjs';
import {adapter25} from '../../scripts/lib/astra25-synthetic.mjs';
import {bonusCommand26,configureFence26,approveFenceNotice26,syncBonusOwner26} from '../../src/task01/bonus.mjs';
import {dataPin} from '../../src/v3/vault.mjs';
import {sealSign} from '../../src/v3/payload.mjs';

const schema=schema3().full;
const {before,after}=transition34(schema);
const manifest=schema34(schema);
const read=file=>readFileSync(new URL('../../'+file,import.meta.url),'utf8');
const old=[read('release/ASTRA_2_5_CLEAN_SCHEMA.sql'),read('migrations/0032_astra251.sql'),
  read('migrations/0033_astra3.sql'),...before,...after].join(';\n');
const key=()=>randomBytes(32).toString('hex');
const day=i=>'2026-01-'+String(i).padStart(2,'0');

async function fixture(t,{oldOnly=false,recursive=false}={}){
  const db=new DatabaseSync(':memory:');
  t.after(()=>db.close());
  db.exec('PRAGMA foreign_keys=ON;PRAGMA recursive_triggers='+(recursive?'ON':'OFF')+';'+old);
  const env={DB:adapter25(db),ASTRA_DATA_KEY:key(),ASTRA_BONUS_FENCE_KEY:key(),
    ASTRA_BONUS_FENCE_NOTICE_ACK:'APPROVED_BONUS_FENCE_30_DAYS'};
  db.prepare('INSERT INTO astra3_vault(singleton,pin) VALUES(1,?)').run(await dataPin(env));
  await configureFence26(env);
  await approveFenceNotice26(env,'bonus-fence-30d-v1',env.ASTRA_BONUS_FENCE_NOTICE_ACK);
  const all=(sql,...values)=>db.prepare(sql).all(...values);
  const scalar=(sql,...values)=>Object.values(db.prepare(sql).get(...values))[0];
  const install=()=>db.exec(boost35.map(o=>o.sql).join(';\n'));
  if(!oldOnly)install();
  const user=async(id,ref=null)=>{
    const sign=await sealSign(env,{telegram_id:id},'aries');
    db.prepare("INSERT INTO astra_users(telegram_id,referrer_id,zodiac,created_at) VALUES(?,?,?,'2026-01-01')").run(id,ref,sign);
    assert.ok(await syncBonusOwner26(env,id));
  };
  const activate=()=>{
    db.exec("UPDATE astra_patch26 SET enabled=1,activated=1,start_day='2026-01-01' WHERE singleton=1");
    env.ASTRA_ECONOMY_V2_ENABLED='true';
  };
  const command=(id,kind,n=1)=>bonusCommand26(env,id,kind,{day:day(n),channel:kind==='channel'?'@synthetic':null});
  const visit=(id,n)=>{
    const uid=id*100+n;
    db.prepare("INSERT OR IGNORE INTO astra_policy_events(update_id,telegram_id,day,source,legacy) VALUES(?,?,?,'message',0)").run(uid,id,day(n));
    db.prepare(`INSERT INTO astra_bonus_days26(telegram_id,day,streak,event_id,awarded_at)
      SELECT ?,?,1+coalesce((SELECT streak FROM astra_bonus_days26 WHERE telegram_id=? AND day=date(?,'-1 day')),0),?,unixepoch()
      ON CONFLICT(telegram_id,day) DO NOTHING`).run(id,day(n),id,day(n),uid);
  };
  const balance=id=>scalar('SELECT balance FROM astra_users WHERE telegram_id=?',id);
  const boosts=id=>scalar("SELECT count(*) FROM astra_wallet_ledger WHERE telegram_id=? AND idempotency_key GLOB 'boost35:*'",id);
  const audit=()=>{
    for(const sql of boostChecks35){
      const {check_name,violations}=db.prepare(sql).get();
      assert.equal(violations,0,check_name);
    }
    assert.deepEqual(all('PRAGMA foreign_key_check'),[]);
    assert.equal(scalar('SELECT count(*) FROM astra_users u WHERE balance<>(SELECT sum(delta) FROM astra_wallet_ledger WHERE telegram_id=u.telegram_id)'),0);
  };
  return {db,all,scalar,user,activate,command,visit,balance,boosts,audit,install};
}

test('0035 is additive on 0034 and never tops up an old award, even on a retry',async t=>{
  const {db,all,scalar,user,command,balance,boosts,audit,install}=await fixture(t,{oldOnly:true});
  await user(1);
  await command(1,'initial');
  await command(1,'legacy_daily');
  db.exec('INSERT INTO astra_refund_accounts(payer_id,debt) VALUES(1,1)');
  const snapshot=()=>all('SELECT * FROM astra_wallet_ledger ORDER BY rowid');
  const oldRows=snapshot();
  install();
  const actual=all("SELECT type,name,trim(sql) AS sql FROM sqlite_master WHERE sql IS NOT NULL AND name NOT GLOB 'sqlite_*'");
  assert.deepEqual(new Map(actual.map(o=>[o.name,o.sql])),new Map([...manifest,...boost35].map(o=>[o.name,o.sql])));
  await command(1,'initial');
  await command(1,'legacy_daily');
  assert.deepEqual(snapshot(),oldRows);
  assert.equal(scalar('SELECT debt FROM astra_refund_accounts'),1);
  assert.throws(()=>db.exec(`INSERT OR IGNORE INTO astra_wallet_ledger(idempotency_key,telegram_id,delta,reason)
    SELECT 'boost35:'||award_id,telegram_id,1,'reward:boost35:'||kind FROM astra_bonus_awards26`),/BOOST35_SOURCE/);
  await command(1,'legacy_daily',2);
  await command(1,'legacy_daily',2);
  assert.equal(balance(1),4);
  assert.equal(boosts(1),1);
  assert.equal(scalar('SELECT debt FROM astra_refund_accounts'),0);
  audit();
});

test('legacy earns 3 and 2, fences survive profile deletion and stop the same bonus after cutover',async t=>{
  const {db,user,activate,command,balance,boosts,audit,visit}=await fixture(t);
  await user(1);
  for(const kind of ['initial','legacy_daily'])for(let i=0;i<2;i++)await command(1,kind);
  assert.equal(balance(1),5);
  assert.equal(boosts(1),2);
  db.exec('DELETE FROM astra_users WHERE telegram_id=1');
  assert.equal(boosts(1),0);
  activate();
  await user(1);
  await command(1,'initial');
  visit(1,1);
  assert.equal(balance(1),0);
  visit(1,2);
  assert.equal(balance(1),2);
  audit();
});

test('V2 rewards the stored local Saturday and Sunday, first 3, every 7, and 30 distinct days',async t=>{
  const {user,activate,visit,command,balance,boosts,audit}=await fixture(t);
  activate();
  await user(1);
  await command(1,'initial');
  await command(1,'initial');
  assert.equal(balance(1),6);
  let expected=6;
  for(let n=1;n<=31;n++){
    visit(1,n);
    visit(1,n);
    const weekend=[3,4,10,11,17,18,24,25,31].includes(n);
    expected+=2+Number(weekend)+(n===3?4:0)+(n%7===0?5:0)+(n===30?8:0);
    assert.equal(balance(1),expected,day(n));
  }
  assert.equal(boosts(1),16);
  assert.equal(balance(1),109);
  audit();
});

test('referral pays 10 and 4 just once, with unchanged channel, inviter and secret amounts',async t=>{
  const {user,activate,command,balance,boosts,audit}=await fixture(t);
  activate();
  await user(1);
  await user(2,1);
  for(let i=0;i<2;i++)await command(2,'referral');
  assert.equal(balance(1),10);
  assert.equal(balance(2),4);
  for(const kind of ['channel','gpt6'])for(let i=0;i<2;i++)await command(2,kind);
  assert.equal(balance(1),15);
  assert.equal(balance(2),24);
  assert.equal(boosts(1),0);
  assert.equal(boosts(2),1);
  audit();
});

for(const recursive of [false,true])test('positive ledger entries repay partial or excess debt with recursive triggers '+recursive,async t=>{
  const {db,scalar,user,command,balance,audit}=await fixture(t,{recursive});
  for(const debt of [1,2,3,8]){
    await user(debt);
    db.prepare('INSERT INTO astra_refund_accounts(payer_id,debt) VALUES(?,?)').run(debt,debt);
    await command(debt,'initial');
    await command(debt,'initial');
    assert.equal(balance(debt),Math.max(0,3-debt));
    assert.equal(scalar('SELECT debt FROM astra_refund_accounts WHERE payer_id=?',debt),Math.max(0,debt-3));
    assert.equal(scalar('SELECT sum(amount) FROM astra_debt_repayments WHERE payer_id=?',debt),Math.min(3,debt));
  }
  audit();
  db.exec('DELETE FROM astra_users WHERE telegram_id=8');
  await user(8);
  await command(8,'initial');
  assert.equal(balance(8),0);
  audit();
});

test('ignored supplemental writes and unsafe balances roll back the base credit, fence and command',async t=>{
  const {db,scalar,user,command,balance,audit}=await fixture(t);
  await user(1);
  db.exec(`CREATE TRIGGER test_ignore BEFORE INSERT ON astra_wallet_ledger WHEN NEW.idempotency_key GLOB 'boost35:*'
           BEGIN SELECT RAISE(IGNORE); END`);
  await assert.rejects(command(1,'initial'),/BOOST35_POST/);
  assert.equal(balance(1),0);
  db.exec('DROP TRIGGER test_ignore; UPDATE astra_users SET balance=9007199254740989 WHERE telegram_id=1');
  await assert.rejects(command(1,'initial'),/BOOST35_BALANCE/);
  assert.equal(balance(1),9007199254740989);
  for(const table of ['astra_bonus_awards26','astra_bonus_fences26','astra_bonus_commands26']){
    assert.equal(scalar('SELECT count(*) FROM '+table),0);
  }
  db.exec('UPDATE astra_users SET balance=0 WHERE telegram_id=1');
  await command(1,'initial');
  assert.equal(balance(1),3);
  audit();
});

test('pre-existing ledger and repayment keys abort the entire award despite INSERT OR IGNORE',async t=>{
  const {db,scalar,user,command,balance,install}=await fixture(t,{oldOnly:true});
  for(let id=1;id<=4;id++){
    await user(id);
    const gen=scalar('SELECT generation FROM astra_bonus_profiles26 WHERE telegram_id=?',id);
    const grant='grant26:'+gen+':legacy_initial:once';
    const ledger=id%2?'boost35:'+grant:grant;
    const collision=id>2?'debt:'+gen+':'+ledger:ledger;
    db.prepare('INSERT INTO astra_refund_accounts(payer_id,debt) VALUES(?,5)').run(id);
    db.prepare("INSERT INTO astra_wallet_ledger(idempotency_key,telegram_id,delta,reason) VALUES(?,?,0,'synthetic')").run(collision,id);
  }
  install();
  for(let id=1;id<=4;id++){
    await assert.rejects(command(id,'initial'),/BOOST35_SOURCE/);
    assert.equal(balance(id),0);
    assert.equal(scalar('SELECT debt FROM astra_refund_accounts WHERE payer_id=?',id),5);
  }
  assert.equal(scalar('SELECT count(*) FROM astra_bonus_awards26'),0);
  assert.equal(scalar('SELECT count(*) FROM astra_bonus_fences26'),0);
  assert.equal(scalar('SELECT count(*) FROM astra_debt_repayments'),0);
});

test('a suppressed repayment or debit rolls back the full credit and keeps the debt outstanding',async t=>{
  const {db,scalar,user,command,balance,audit}=await fixture(t);
  await user(1);
  db.exec('INSERT INTO astra_refund_accounts(payer_id,debt) VALUES(1,1)');
  for(const target of ["astra_debt_repayments WHEN NEW.ledger_key GLOB 'boost35:*'",
                      "astra_wallet_ledger WHEN NEW.reason='refund:repayment'"]){
    db.exec('CREATE TRIGGER test_ignore BEFORE INSERT ON '+target+' BEGIN SELECT RAISE(IGNORE); END');
    await assert.rejects(command(1,'initial'),/BOOST35_REPAYMENT/);
    assert.equal(balance(1),0);
    assert.equal(scalar('SELECT debt FROM astra_refund_accounts'),1);
    assert.equal(scalar('SELECT count(*) FROM astra_debt_repayments'),0);
    db.exec('DROP TRIGGER test_ignore');
  }
  await command(1,'initial');
  assert.equal(balance(1),2);
  audit();
  db.exec("DELETE FROM astra_wallet_ledger WHERE reason='refund:repayment'");
  assert.equal(scalar('SELECT violations FROM ('+boostChecks35[1]+')'),1);
});

test('supplement failure for an invitee also rolls back the inviter and leaves the pair eligible',async t=>{
  const {db,scalar,activate,user,command,balance,audit}=await fixture(t);
  activate();
  await user(1);
  await user(2,1);
  db.exec(`CREATE TRIGGER test_ignore BEFORE INSERT ON astra_wallet_ledger WHEN NEW.reason='reward:boost35:invitee'
           BEGIN SELECT RAISE(IGNORE); END`);
  await assert.rejects(command(2,'referral'),/BOOST35_POST/);
  assert.equal(balance(1),0);
  assert.equal(balance(2),0);
  assert.equal(scalar('SELECT status FROM astra_bonus_referrals26'),'pending');
  assert.equal(scalar('SELECT count(*) FROM astra_bonus_fences26'),0);
  db.exec('DROP TRIGGER test_ignore');
  await command(2,'referral');
  assert.equal(balance(1),10);
  assert.equal(balance(2),4);
  audit();
});

test('forged, replaced and edited supplements fail, audit detects corruption without exposing profile data',async t=>{
  const {db,user,command,scalar,audit}=await fixture(t);
  await user(1);
  await user(2);
  await command(1,'initial');
  for(const cols of ["'boost35:fake',1,1,'other'","'other',1,1,'reward:boost35:weekly'"]){
    assert.throws(()=>db.exec('INSERT OR IGNORE INTO astra_wallet_ledger(idempotency_key,telegram_id,delta,reason) VALUES('+cols+')'),/BOOST35_SOURCE/);
  }
  const boost="idempotency_key GLOB 'boost35:*'";
  assert.throws(()=>db.exec('INSERT OR REPLACE INTO astra_wallet_ledger SELECT * FROM astra_wallet_ledger WHERE '+boost),/BOOST35_SOURCE/);
  assert.throws(()=>db.exec('DELETE FROM astra_wallet_ledger WHERE '+boost),/BOOST35_IMMUTABLE/);
  assert.throws(()=>db.exec('DELETE FROM astra_bonus_awards26'),/BOOST35_IMMUTABLE/);
  assert.throws(()=>db.exec('UPDATE astra_wallet_ledger SET telegram_id=2 WHERE '+boost),/BOOST35_IMMUTABLE/);
  audit();
  db.exec('DROP TRIGGER astra3_boost_update35; UPDATE astra_wallet_ledger SET telegram_id=2 WHERE '+boost);
  assert.equal(scalar('SELECT violations FROM ('+boostChecks35[0]+')'),1);
});
