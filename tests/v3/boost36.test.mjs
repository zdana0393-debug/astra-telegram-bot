// Synthetic users and events in SQLite memory only. Always start from the
// shipped 0035 migration, including its historical ledger constraints.
import test from 'node:test';
import assert from 'node:assert/strict';
import {DatabaseSync} from 'node:sqlite';
import {readFileSync} from 'node:fs';
import {createHash,randomBytes} from 'node:crypto';
import {schema3} from '../../scripts/build-3.mjs';
import {schema34,transition34} from '../../scripts/lib/schema34.mjs';
import {schema35} from '../../scripts/lib/schema35.mjs';
import {transition36} from '../../scripts/lib/schema36.mjs';
import {executeLocal34} from '../../scripts/lib/migrate34.mjs';
import {boost35,boostChecks35} from '../../scripts/lib/boost35.mjs';
import {boost36,boostChecks36} from '../../scripts/lib/boost36.mjs';
import {adapter25} from '../../scripts/lib/astra25-synthetic.mjs';
import {bonusCommand26,configureFence26,approveFenceNotice26,syncBonusOwner26} from '../../src/task01/bonus.mjs';
import {dataPin} from '../../src/v3/vault.mjs';
import {sealSign} from '../../src/v3/payload.mjs';

const base=schema3().full;
const vault=transition34(base);
const schema=schema35(schema34(base)),next=transition36(schema);
const read=file=>readFileSync(new URL('../../'+file,import.meta.url),'utf8');
const previous=[read('release/ASTRA_2_5_CLEAN_SCHEMA.sql'),read('migrations/0032_astra251.sql'),
  read('migrations/0033_astra3.sql'),...vault.before,...vault.after,read('migrations/0035_friendly.sql')].join(';\n');
const key=()=>randomBytes(32).toString('hex');
const day=n=>new Date(Date.UTC(2026,0,n)).toISOString().slice(0,10);
const baseDaily=n=>[0,4,5,6].includes(new Date(day(n)).getUTCDay())?3:2;

async function fixture(t,{old=false,recursive=false}={}){
  const db=new DatabaseSync(':memory:');
  t.after(()=>db.close());
  db.exec('PRAGMA foreign_keys=ON; PRAGMA recursive_triggers='+(recursive?'ON':'OFF')+';'+previous);
  const env={DB:adapter25(db),ASTRA_DATA_KEY:key(),ASTRA_BONUS_FENCE_KEY:key(),
    ASTRA_BONUS_FENCE_NOTICE_ACK:'APPROVED_BONUS_FENCE_30_DAYS'};
  db.prepare('INSERT INTO astra3_vault(singleton,pin) VALUES(1,?)').run(await dataPin(env));
  await configureFence26(env);
  await approveFenceNotice26(env,'bonus-fence-30d-v1',env.ASTRA_BONUS_FENCE_NOTICE_ACK);
  const upgrade=()=>executeLocal34(db,[...next.before,...next.after]);
  const downgrade=()=>executeLocal34(db,next.rollback);
  if(!old)upgrade();
  const get=(sql,...args)=>db.prepare(sql).get(...args);
  const all=(sql,...args)=>db.prepare(sql).all(...args);
  const run=(sql,...args)=>db.prepare(sql).run(...args);
  const user=async(id,ref=null)=>{
    const sign=await sealSign(env,{telegram_id:id},'aries');
    run("INSERT INTO astra_users(telegram_id,referrer_id,zodiac,created_at) VALUES(?,?,?,'2026-01-01')",id,ref,sign);
    assert.ok(await syncBonusOwner26(env,id));
  };
  const activate=()=>{
    db.exec("UPDATE astra_patch26 SET enabled=1,activated=1,start_day='2026-01-01' WHERE singleton=1");
    env.ASTRA_ECONOMY_V2_ENABLED='true';
  };
  const command=(id,kind,n=1)=>bonusCommand26(env,id,kind,{day:day(n),channel:kind==='channel'?'@synthetic':null});
  const visit=(id,n)=>{
    const uid=id*100+n;
    run("INSERT OR IGNORE INTO astra_policy_events(update_id,telegram_id,day,source,legacy) VALUES(?,?,?,'message',0)",uid,id,day(n));
    run(`INSERT INTO astra_bonus_days26(telegram_id,day,streak,event_id,awarded_at)
      SELECT ?,?,1+coalesce((SELECT streak FROM astra_bonus_days26 WHERE telegram_id=? AND day=date(?,'-1 day')),0),?,unixepoch()
      ON CONFLICT(telegram_id,day) DO NOTHING`,id,day(n),id,day(n),uid);
  };
  const balance=id=>get('SELECT balance FROM astra_users WHERE telegram_id=?',id).balance;
  const ledger=()=>all('SELECT * FROM astra_wallet_ledger ORDER BY rowid');
  const boost=(id,kind,n)=>get(`SELECT l.delta FROM astra_bonus_awards26 a JOIN astra_wallet_ledger l
    ON l.idempotency_key='boost35:'||a.award_id WHERE a.telegram_id=? AND a.kind=? AND a.day=?`,id,kind,day(n))?.delta??0;
  const audit=(checks=boostChecks36)=>{
    for(const sql of checks){
      const {check_name,violations}=get(sql);
      assert.equal(violations,0,check_name);
    }
    assert.deepEqual(all('PRAGMA foreign_key_check'),[]);
    assert.equal(get('SELECT count(*) n FROM astra_users u WHERE balance<>(SELECT sum(delta) FROM astra_wallet_ledger WHERE telegram_id=u.telegram_id)').n,0);
  };
  return {db,get,all,run,user,activate,command,visit,balance,ledger,boost,audit,upgrade,downgrade};
}

test('0036 rewards only replace posting and validation. Original 0035 outputs and rollback remain exact',async t=>{
  assert.equal(createHash('sha256').update(JSON.stringify([boost35,boostChecks35])).digest('hex'),
    '2742d53d183ce1a6ec7cd026455dbcfdca698d712a00c46d689edd87be09cdda');
  assert.deepEqual(boost36.filter((o,i)=>o.sql!==boost35[i].sql).map(o=>o.name),
    ['astra3_boost_post35','astra3_boost_guard35']);
  const {all,user,command,activate,visit,upgrade,downgrade,audit}=await fixture(t,{old:true});
  const check=expected=>{
    const actual=all("SELECT name,sql FROM sqlite_master WHERE sql IS NOT NULL AND name NOT GLOB 'sqlite_*' ORDER BY name");
    assert.equal(actual.length,expected.length);
    expected.forEach((o,i)=>assert.ok(o.name===actual[i].name&&o.sql===actual[i].sql,o.name));
  };
  check(schema);
  upgrade();
  check(next.full);
  assert.throws(upgrade);
  await user(1);
  await command(1,'initial');
  await command(1,'legacy_daily',5); // Monday is still 2
  activate();
  await user(2);
  visit(2,3); // Saturday is still 3
  audit();
  downgrade();
  check(schema);
  audit(boostChecks35);
});

test('manual day 2/3 crosses Thursday, Friday, Sunday, Monday and month boundaries, once per day',async t=>{
  const {user,command,balance,boost,audit,downgrade}=await fixture(t);
  await user(1);
  await command(1,'initial');
  let expected=3;
  for(const n of [1,2,3,4,5,6,7,8,9,29,30,31,32,33]){
    await command(1,'legacy_daily',n);
    await command(1,'legacy_daily',n);
    expected+=baseDaily(n);
    assert.equal(balance(1),expected,day(n));
    assert.equal(boost(1,'legacy_daily',n),baseDaily(n)-1);
    if(n===2)assert.throws(downgrade);
  }
  audit();
});

test('V2 books local Thursday through Sunday plus exactly 6/7/10 at milestones, including combined days',async t=>{
  const {user,command,activate,balance,boost,visit,audit,downgrade}=await fixture(t);
  activate();
  await user(1);
  await command(1,'initial');
  let expected=7;
  for(let n=1;n<=36;n++){
    visit(1,n);
    visit(1,n);
    expected+=baseDaily(n)+(n===3?6:0)+(n%7===0?7:0)+(n===30?10:0);
    assert.equal(balance(1),expected,day(n));
    assert.equal(boost(1,'daily',n),baseDaily(n)-2);
    assert.equal(boost(1,'first3',n),n===3?3:0);
    assert.equal(boost(1,'weekly',n),n%7===0?3:0);
    assert.equal(boost(1,'thirty',n),n===30?4:0);
    if(n===2)assert.throws(downgrade);
    if(n===7)assert.equal(balance(1),38);
    if(n===30)assert.equal(balance(1),129);
  }
  visit(1,38); // missed a day
  assert.equal(balance(1),expected+baseDaily(38));
  audit();
});

test('0035 rewards are untouched by upgrade and retries, and the mixed ledger passes only the new audit',async t=>{
  const {user,command,activate,visit,get,balance,ledger,boost,upgrade,audit,downgrade}=await fixture(t,{old:true});
  await user(1);
  await command(1,'legacy_daily',2);
  assert.equal(balance(1),2);
  upgrade();
  await command(1,'legacy_daily',2);
  assert.equal(balance(1),2);
  downgrade();
  activate();
  await user(2);
  for(let n=1;n<=30;n++)visit(2,n);
  assert.equal(boost(2,'daily',2),0);
  assert.equal(boost(2,'first3',3),1);
  assert.equal(boost(2,'weekly',7),1);
  assert.equal(boost(2,'thirty',30),2);
  const old=ledger();
  upgrade();
  for(let n=1;n<=30;n++)visit(2,n);
  assert.deepEqual(ledger(),old);
  audit(boostChecks35);
  audit();
  for(let n=31;n<=35;n++)visit(2,n);
  assert.equal(boost(2,'weekly',35),3);
  assert.equal(get(boostChecks35[0]).violations,1);
  const mixed=ledger();
  assert.throws(downgrade);
  assert.deepEqual(ledger(),mixed);
  audit();
});

for(const recursive of [false,true])test('0036 pays debt from a multi-unit supplement before the base, recursive triggers '+recursive,async t=>{
  const {user,command,activate,visit,run,get,balance,ledger,audit}=await fixture(t,{recursive});
  for(const id of [1,2,3,4]){
    await user(id);
    run('INSERT INTO astra_refund_accounts(payer_id,debt) VALUES(?,?)',id,id);
    await command(id,'legacy_daily',2);
    await command(id,'legacy_daily',2);
    assert.equal(balance(id),Math.max(0,3-id));
    assert.equal(get('SELECT debt FROM astra_refund_accounts WHERE payer_id=?',id).debt,Math.max(0,id-3));
    assert.equal(get("SELECT amount FROM astra_debt_repayments WHERE payer_id=? AND ledger_key GLOB 'boost35:*'",id).amount,Math.min(2,id));
  }
  activate();
  await user(5);
  run('INSERT INTO astra_refund_accounts(payer_id,debt) VALUES(5,115)');
  for(let n=1;n<=30;n++)visit(5,n);
  assert.equal(balance(5),7);
  assert.equal(get("SELECT amount FROM astra_debt_repayments WHERE payer_id=5 AND ledger_key GLOB 'boost35:*:thirty:once'").amount,3);
  assert.equal(get('SELECT debt FROM astra_refund_accounts WHERE payer_id=5').debt,0);
  const paid=ledger();
  visit(5,30);
  assert.deepEqual(ledger(),paid);
  audit();
});

test('0036 keeps invitation, channel and secret rates and prevents duplicate grants after erasure',async t=>{
  const {user,command,activate,visit,run,balance,audit}=await fixture(t);
  activate();
  await user(1);
  await user(2,1);
  for(const kind of ['initial','referral','channel','gpt6']){
    await command(2,kind);
    await command(2,kind);
  }
  assert.equal(balance(1),10+5);
  assert.equal(balance(2),7+4+15+5);
  visit(2,2);
  assert.equal(balance(2),34);
  run('DELETE FROM astra_users WHERE telegram_id=2');
  await user(2);
  await command(2,'initial');
  visit(2,2);
  assert.equal(balance(2),0);
  audit();
});

test('0036 rolls back a failed posting, overflow or missing repayment without consuming the day',async t=>{
  const {db,user,command,balance,run,get,ledger,audit}=await fixture(t);
  await user(1);
  const before=ledger();
  db.exec(`CREATE TRIGGER test_ignore BEFORE INSERT ON astra_wallet_ledger
    WHEN NEW.reason='reward:boost35:legacy_daily' BEGIN SELECT RAISE(IGNORE); END`);
  await assert.rejects(command(1,'legacy_daily',2),/BOOST35_POST/);
  db.exec('DROP TRIGGER test_ignore; UPDATE astra_users SET balance=9007199254740989 WHERE telegram_id=1');
  await assert.rejects(command(1,'legacy_daily',2),/BOOST35_BALANCE/);
  assert.equal(balance(1),9007199254740989);
  run('UPDATE astra_users SET balance=0 WHERE telegram_id=1');
  run('INSERT INTO astra_refund_accounts(payer_id,debt) VALUES(1,1)');
  db.exec(`CREATE TRIGGER test_ignore BEFORE INSERT ON astra_debt_repayments BEGIN SELECT RAISE(IGNORE); END`);
  await assert.rejects(command(1,'legacy_daily',2),/BOOST35_REPAYMENT/);
  assert.deepEqual(ledger(),before);
  assert.equal(get('SELECT count(*) n FROM astra_bonus_awards26').n,0);
  assert.equal(get('SELECT count(*) n FROM astra_bonus_fences26').n,0);
  db.exec('DROP TRIGGER test_ignore');
  await command(1,'legacy_daily',2);
  assert.equal(balance(1),2);
  audit();
  db.exec("DROP TRIGGER astra3_boost_update35; UPDATE astra_wallet_ledger SET delta=3 WHERE reason='reward:boost35:legacy_daily'");
  assert.equal(get(boostChecks36[0]).violations,1);
});
