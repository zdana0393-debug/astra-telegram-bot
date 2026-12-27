import test from 'node:test';
import assert from 'node:assert/strict';
import {setup3} from './helpers.mjs';
import {enablePayments,proof251} from '../astra251/payments.mjs';
import {pendingConsent28,confirmConsent28,revokeConsent28} from '../../src/consent28/service.mjs';
import {createStarOrder} from '../../src/task01/payments.mjs';

// Worker fetch is intercepted by the 2.5.1 synthetic harness. Only the
// scheduled JS clock advances. SQLite timestamps stay on the real test clock.
async function session(t) {
  const c=await setup3();
  t.after(()=>c.close());
  const {db,fake,trace}=c,env=fake.env;
  const tomorrow=new Date(Date.now()+86400000);
  tomorrow.setUTCHours(6,0,0,0);
  const morning=tomorrow.getTime();
  t.mock.timers.enable({apis:['Date'],now:morning});
  const shift=ms=>t.mock.timers.setTime(morning+ms);
  const one=(sql,...args)=>db.prepare(sql).get(...args);
  const open=()=>{
    env.ASTRA_DAILY_DELIVERY_ENABLED='true';
    db.exec('UPDATE astra_consent_runtime28 SET delivery_quarantined=0 WHERE singleton=1');
  };
  async function cron(){
    const calls=fake.calls.length,statements=trace.length;
    await fake.bot.scheduled({cron:'* 6-7 * * *'},env);
    const sent=fake.calls.slice(calls);
    assert.ok(sent.every(x=>x.method==='sendMessage'));
    const used=trace.length-statements+sent.length;
    assert.ok(used<=50,'SQL + HTTP budget exceeded: '+used);
    assert.deepEqual(trace.slice(statements).filter(x=>typeof x!=='string'),[]);
    return sent.map(x=>x.body);
  }
  let nextId=4100;
  async function optIn(id) {
    const proof=await pendingConsent28(env,id);
    const mid=++nextId;
    db.prepare('UPDATE astra_notification_consent28 SET pending_message_id=? WHERE telegram_id=? AND pending_hash=?').run(mid,id,proof.hash);
    db.prepare("INSERT INTO astra_update_jobs(update_id,telegram_id,lease,lease_until) VALUES(?,?,'synthetic',?)").run(mid,id,Date.now()+60000);
    assert.equal(await confirmConsent28(env,id,proof.nonce,mid,mid),true);
    db.prepare("UPDATE astra_update_jobs SET status='done' WHERE update_id=?").run(mid);
  }
  return {...c,env,one,open,cron,optIn,shift};
}

test('delivery 3.0 · both switches, explicit private confirmation, one morning delivery, /stop and replay',async t=>{
  const c=await session(t),{db,fake,env,cron,one}=c;
  db.exec('UPDATE astra_users SET notifications_enabled=1');
  assert.equal((await c.health()).status,200);
  assert.deepEqual(await cron(),[]);
  env.ASTRA_DAILY_DELIVERY_ENABLED='true';
  const paused=await c.health();
  assert.equal(paused.status,503);
  assert.ok(paused.state.blockers.includes('BROADCAST_NOT_READY'));
  assert.equal(paused.state.broadcast_delivery_allowed,false);
  assert.deepEqual(await cron(),[]);
  c.open();
  const ready=await c.health();
  assert.equal(ready.status,200,JSON.stringify(ready.state.blockers));
  assert.equal(ready.state.broadcast_delivery_allowed,true);
  assert.equal(ready.state.broadcast_batch_limit,4);
  assert.deepEqual(await cron(),[],'legacy ON cannot serve as consent');
  assert.equal((await fake.hook(fake.click(12,'shell:notifications'))).status,200);
  const grant=fake.calls.flatMap(call=>call.body.reply_markup?.inline_keyboard?.flat()||[])
    .find(b=>b.callback_data?.startsWith('shell:consent28:grant:'))?.callback_data;
  assert.ok(grant);
  const mid=one('SELECT pending_message_id n FROM astra_notification_consent28 WHERE telegram_id=12').n;
  assert.deepEqual(await cron(),[]);
  await fake.hook(fake.click(13,grant,mid));
  await fake.hook(fake.click(12,grant,mid+1));
  assert.deepEqual(await cron(),[]);
  await fake.hook(fake.click(12,grant,mid));
  env.ASTRA_DAILY_DELIVERY_ENABLED='false';
  assert.deepEqual(await cron(),[]);
  assert.equal((await c.health()).status,200);
  env.ASTRA_DAILY_DELIVERY_ENABLED='true';
  c.shift(-1000);
  assert.deepEqual(await cron(),[]);
  c.shift(0);
  const messages=await cron();
  assert.ok(messages.length>=1&&messages.length<=2);
  assert.ok(messages.every(x=>x.chat_id===12));
  assert.equal(one('SELECT state FROM astra_broadcast_outbox03').state,'sent');
  assert.deepEqual(await cron(),[]);
  await fake.hook(c.message(12,'/stop'));
  await fake.hook(fake.click(12,grant,mid));
  c.shift(86400000);
  assert.deepEqual(await cron(),[]);
  assert.equal(one('SELECT notifications_enabled n FROM astra_users WHERE telegram_id=12').n,0);
});

test('delivery 3.0 · V2 with active Stars, cold and warm queue stay within budget and leave money and activity intact',async t=>{
  const c=await session(t),{db,env,cron,one}=c;
  enablePayments(c);
  env.ASTRA_ECONOMY_V2_ENABLED='true';
  env.ASTRA_ECONOMY_V2_START_DAY='2026-01-02';
  db.exec("UPDATE astra_patch26 SET start_day='2026-01-02',activated=1,enabled=1 WHERE singleton=1");
  c.open();
  const order=await createStarOrder(env,12,10,'SYNTHETIC_DELIVERY_ORDER','astra-stars-2026-11-v1');
  const payment=c.message(12,'');
  payment.message.successful_payment=proof251(order);
  assert.equal((await c.fake.hook(payment)).status,200);
  assert.equal(one('SELECT count(*) n FROM astra_payment_receipts26').n,1);
  for(let i=0;i<12;i++) {
    const id=100+i;
    db.prepare('INSERT INTO astra_users(telegram_id,zodiac) VALUES(?,?)').run(id,['aries','taurus','leo','libra'][i%4]);
    await c.optIn(id);
  }
  const before=()=>['astra_policy','astra_patch26','astra_wallet_ledger','astra_payment_orders26',
    'astra_payment_receipts26','astra_bonus_awards26','astra_activity_days','astra_policy_events'].map(name=>db.prepare('SELECT * FROM '+name+' ORDER BY rowid').all());
  const snapshot=before();
  const ready=await c.health();
  assert.equal(ready.status,200,JSON.stringify(ready.state.blockers));
  assert.ok(ready.state.stars_ready&&ready.state.stars_shop_enabled&&ready.state.broadcast_delivery_allowed);
  const recipients=new Set();
  for(let n=0;n<6&&recipients.size<12;n++) {
    const batch=await cron();
    const ids=new Set(batch.map(x=>x.chat_id));
    assert.ok(ids.size>0&&ids.size<=4);
    for(const id of ids){assert.ok(!recipients.has(id));recipients.add(id);}
  }
  assert.equal(recipients.size,12);
  assert.equal(one("SELECT count(*) n FROM astra_broadcast_outbox03 WHERE state='sent'").n,12);
  assert.deepEqual(before(),snapshot);
  assert.equal((await c.health()).state.stars_ready,true);
});

test('delivery 3.0 · Telegram 429 suspends claims, retry is bounded to three attempts',async t=>{
  const c=await session(t);
  c.open();
  await c.optIn(12);
  c.setFault('sendMessage',429);
  for(let attempt=1;attempt<=3;attempt++) {
    c.shift((attempt-1)*2000);
    assert.equal((await c.cron()).length,1);
    const row=c.one('SELECT state,attempts FROM astra_broadcast_outbox03');
    assert.equal(row.state,attempt===3?'failed':'retry');
    assert.equal(row.attempts,attempt);
    assert.deepEqual(await c.cron(),[]);
  }
  c.shift(10000);
  assert.deepEqual(await c.cron(),[]);
});

test('delivery 3.0 · /stop between two message parts prevents the second request',async t=>{
  const c=await session(t);
  c.open();
  await c.optIn(12);
  c.db.prepare(`INSERT INTO astra_forecast_daily(sign,day,locale,free_text,extended_text,number,engine_version,content_version,number_algorithm_version,source_tags)
    VALUES('aries',?,'ru',?,'synthetic',1,'test','test','legacy-hash-v1','{}')`).run(new Date().toISOString().slice(0,10),'т'.repeat(4600));
  const previous=globalThis.fetch;
  try {
    globalThis.fetch=async(...args)=>{
      const response=await previous(...args);
      await revokeConsent28(c.env,12);
      return response;
    };
    const requests=await c.cron();
    assert.equal(requests.length,1);
    assert.equal(requests[0].text.length,3800);
  } finally {globalThis.fetch=previous;}
  // The revision trigger cancels before the first HTTP acknowledgement
  // returns. parts_sent cannot attest to an already in-flight request.
  const row=c.one('SELECT state,last_reason FROM astra_broadcast_outbox03');
  assert.equal(row.state,'cancelled');
  assert.equal(row.last_reason,'consent_revision_changed');
  assert.deepEqual(await c.cron(),[]);
});

test('delivery 3.0 · no automatic HTTP if forecast, policy, secrets, full schema or delivery window unavailable',async t=>{
  const c=await session(t);
  c.open();
  await c.optIn(12);
  for(const [key,bad] of Object.entries({ASTRA_ADMIN_KEY:'',ASTRA_WEBHOOK_SECRET:'',ASTRA_BONUS_FENCE_KEY:'bad',
    ASTRA_FORECAST_START_DAY:'2099-01-01',ASTRA_FORECAST_COMPACT_START_DAY:'invalid',ASTRA_ECONOMY_V2_START_DAY:'2026-01-03'})){
    const saved=c.env[key];
    c.env[key]=bad;
    assert.deepEqual(await c.cron(),[],key);
    const h=await c.health();
    assert.equal(h.state.broadcast_delivery_allowed,false,key);
    assert.equal(h.status,503,key);
    c.env[key]=saved;
  }
  c.shift(7200000);
  assert.deepEqual(await c.cron(),[]);
  c.shift(0);
  c.db.exec('DROP TRIGGER astra_delivery_guard_update28');
  assert.deepEqual(await c.cron(),[]);
  assert.equal((await c.health()).status,503);
});

test('delivery 3.0 · uncertain transport is terminal, ordinary 403 disables delivery',async t=>{
  const c=await session(t);
  c.open();
  await c.optIn(12);
  c.setFault('sendMessage','network');
  assert.equal((await c.cron()).length,1);
  assert.equal(c.one('SELECT state FROM astra_broadcast_outbox03').state,'unknown');
  assert.deepEqual(await c.cron(),[]);
  await c.optIn(13);
  c.setFault('sendMessage',403);
  assert.equal((await c.cron()).length,1);
  assert.equal(c.one('SELECT state FROM astra_broadcast_outbox03 WHERE telegram_id=13').state,'blocked');
  assert.equal(c.one('SELECT notifications_enabled n FROM astra_users WHERE telegram_id=13').n,0);
});

test('delivery 3.0 · an old HTTP 403 cannot revoke a newly confirmed subscription',async t=>{
  const c=await session(t);
  c.open();
  await c.optIn(12);
  c.setFault('sendMessage',403);
  const previous=globalThis.fetch;
  try{
    globalThis.fetch=async(...args)=>{
      await revokeConsent28(c.env,12);
      await c.optIn(12);
      return previous(...args);
    };
    assert.equal((await c.cron()).length,1);
  }finally{globalThis.fetch=previous;}
  assert.equal(c.one('SELECT state FROM astra_broadcast_outbox03').state,'cancelled');
  assert.equal(c.one('SELECT notifications_enabled n FROM astra_users WHERE telegram_id=12').n,1);
  assert.deepEqual(await c.cron(),[]);
});
