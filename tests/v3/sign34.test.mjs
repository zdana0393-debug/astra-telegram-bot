// Public synthetic Worker and private in-memory SQLite fixtures only.
import test from 'node:test';
import assert from 'node:assert/strict';
import {randomBytes} from 'node:crypto';
import {build3,schema3} from '../../scripts/build-3.mjs';
import {transition34} from '../../scripts/lib/schema34.mjs';
import {dataPin} from '../../src/v3/vault.mjs';
import {sealSign,openSign} from '../../src/v3/payload.mjs';
import {setup3} from './helpers.mjs';

let compiled;
async function worker34(){
  if(!compiled){
    const {code}=await build3({vault:true});
    // Import the exact bundle. No source rewriting or exported test hooks.
    const uri='data:text/javascript;base64,'+Buffer.from(code).toString('base64');
    try{compiled=(await import(uri)).default;}catch{throw Error('SYNTHETIC_0034_IMPORT_FAILED');}
  }
  return compiled;
}
const key=()=>randomBytes(32).toString('hex');
const transition=transition34(schema3().full);

async function fixture(t) {
  const worker=await worker34();
  const c=await setup3();
  t.after(()=>c.close());
  const {fake,db,trace}=c,env=fake.env;
  const get=(sql,...args)=>db.prepare(sql).get(...args);
  const stored=id=>get('SELECT zodiac FROM astra_users WHERE telegram_id=?',id)?.zodiac;
  // Exercise the original 0033 path before switching the test Worker.
  assert.equal(stored(12),'aries');
  assert.equal(stored(13),'aries');
  env.ASTRA_DATA_KEY=key();
  db.exec('BEGIN IMMEDIATE');
  try{
    db.exec(transition.before.join(';\n'));
    for(const id of [12,13]){
      const raw=await sealSign(env,{telegram_id:id},stored(id));
      db.prepare('UPDATE astra_users SET zodiac=? WHERE telegram_id=?').run(raw,id);
    }
    db.exec(transition.after.join(';\n'));
    db.prepare('INSERT INTO astra3_vault(singleton,pin) VALUES(1,?)').run(await dataPin(env));
    db.exec('COMMIT');
  }catch(error){db.exec('ROLLBACK');throw error;}
  const health=async()=>{
    const response=await worker.fetch(new Request('https://synthetic.invalid/health'),env);
    return {status:response.status,body:await response.json()};
  };
  const ok=await health();
  assert.equal(ok.status,200,JSON.stringify(ok.body.blockers));
  assert.equal(ok.body.full_schema_ready,true);
  const hook=async update=>worker.fetch(new Request('https://synthetic.invalid/telegram-webhook',{
    method:'POST',headers:{'X-Telegram-Bot-Api-Secret-Token':env.ASTRA_WEBHOOK_SECRET},body:JSON.stringify(update)
  }),env);
  async function send(update){
    const start=fake.calls.length;
    const response=await hook(update);
    assert.equal(response.status,200);
    const messages=fake.calls.slice(start).filter(x=>x.method==='sendMessage').map(x=>x.body);
    assert.ok(messages.length>0);
    for(const m of messages)assert.ok(!m.text.includes('enc1.'));
    return messages;
  }
  const choose=(id,sign)=>send(fake.click(id,'sign:'+sign));
  const register=async(id,sign)=>{
    await send(c.message(id,'/start'));
    assert.equal(stored(id),null);
    await choose(id,sign);
    const raw=stored(id);
    assert.match(raw,/^enc1\.[A-Za-z0-9_-]{59}$/);
    assert.equal(await openSign(env,{telegram_id:id},raw),sign);
    return raw;
  };
  const subscribe=async id=>{
    const [notice]=await send(fake.click(id,'shell:notifications'));
    const grant=notice.reply_markup.inline_keyboard.flat().find(x=>x.callback_data.startsWith('shell:consent28:grant:'));
    assert.ok(grant);
    const mid=get('SELECT pending_message_id n FROM astra_notification_consent28 WHERE telegram_id=?',id).n;
    await send(fake.click(id,grant.callback_data,mid));
    assert.equal(get('SELECT notifications_enabled n FROM astra_users WHERE telegram_id=?',id).n,1);
  };
  const delivery=()=>{
    env.ASTRA_DAILY_DELIVERY_ENABLED='true';
    db.exec('UPDATE astra_consent_runtime28 SET delivery_quarantined=0 WHERE singleton=1');
    const date=new Date(Date.now()+86400000);
    date.setUTCHours(6,10,0,0);
    t.mock.timers.enable({apis:['Date'],now:date.getTime()});
    return date.toISOString().slice(0,10);
  };
  const cron=async()=>{
    fake.calls.length=0;trace.length=0;
    await worker.scheduled({cron:'* 6-7 * * *'},env);
    assert.ok(trace.length+fake.calls.length<=50);
    assert.ok(fake.calls.every(x=>x.method==='sendMessage'));
    return fake.calls.map(x=>x.body);
  };
  return {...c,env,get,stored,health,hook,send,choose,register,subscribe,delivery,cron};
}

test('0034 · old and new users see the original sign, activation and repeated buttons keep one encrypted value',async t=>{
  const c=await fixture(t);
  assert.notEqual(c.stored(12),c.stored(13));
  const [old]=await c.send(c.message(12,'/start'));
  assert.match(old.text,/Овен/);
  const raw=await c.register(14,'leo');
  const other=await c.register(15,'sagittarius');
  assert.equal(raw.length,other.length);
  assert.equal(c.get('SELECT count(*) n FROM astra_activity_days WHERE telegram_id=14').n,1);
  const wallet=c.get('SELECT balance FROM astra_users WHERE telegram_id=14').balance;
  await c.choose(14,'leo');
  await c.choose(14,'sagittarius');
  assert.equal(c.stored(14),raw);
  assert.equal(c.get('SELECT balance FROM astra_users WHERE telegram_id=14').balance,wallet);
  const [newUser]=await c.send(c.message(14,'/start'));
  assert.match(newUser.text,/Лев/);
  assert.throws(()=>c.db.prepare('UPDATE astra_users SET zodiac=? WHERE telegram_id=14').run('leo'),/VAULT_SIGN/);
  assert.deepEqual(c.db.prepare('PRAGMA foreign_key_check').all(),[]);
});

test('0034 · encrypted delivery uses the public daily cache once, scopes outbox and excludes invalid signs and old ON flags',async t=>{
  const c=await fixture(t);
  const raw=await c.register(14,'leo');
  const second=await c.register(15,'leo');
  await c.register(16,'libra');
  assert.notEqual(raw,second);
  for(const id of [14,15,16])await c.subscribe(id);
  c.db.prepare('UPDATE astra_users SET zodiac=? WHERE telegram_id=16').run(raw);
  c.db.exec('UPDATE astra_users SET notifications_enabled=1 WHERE telegram_id=12');
  const day=c.delivery();
  const batch=await c.cron();
  assert.deepEqual([...new Set(batch.map(m=>m.chat_id))],[14,15]);
  assert.ok(batch.every(m=>!m.text.includes('enc1.')));
  assert.ok(c.trace.every(s=>typeof s==='string'&&!s.includes('f.sign=u.zodiac')));
  const rows=c.db.prepare('SELECT telegram_id,sign,state FROM astra_broadcast_outbox03 WHERE day=? ORDER BY telegram_id').all(day);
  assert.equal(rows.length,2);
  for(const r of rows){
    assert.equal(r.state,'sent');
    assert.equal(r.sign,c.stored(r.telegram_id));
  }
  const cache=c.db.prepare("SELECT sign,free_text FROM astra_forecast_daily WHERE day=? AND locale='ru'").all(day);
  assert.equal(cache.length,1);
  assert.equal(cache[0].sign,'leo');
  assert.equal(batch.filter(m=>m.chat_id===14).map(m=>m.text).join(''),cache[0].free_text);
  assert.deepEqual(await c.cron(),[]);
});

test('0034 · wrong or missing encryption key prevents reads, writes and automatic delivery until restored',async t=>{
  const c=await fixture(t);
  const raw=await c.register(14,'leo');
  await c.subscribe(14);
  c.delivery();
  const saved=c.env.ASTRA_DATA_KEY;
  for(const invalid of [key(),undefined]){
    if(invalid===undefined)delete c.env.ASTRA_DATA_KEY;
    else c.env.ASTRA_DATA_KEY=invalid;
    const h=await c.health();
    assert.equal(h.status,503);
    assert.equal(h.body.ready,false);
    assert.ok(!JSON.stringify(h.body).includes(saved));
    c.fake.calls.length=0;
    for(const update of [c.message(14,'/start'),c.fake.click(14,'sign:pisces'),c.message(15,'/start')]){
      assert.equal((await c.hook(update)).status,503);
    }
    assert.equal(c.fake.calls.length,0);
    await assert.rejects(c.cron(),{message:'DATA_VAULT_UNAVAILABLE'});
    assert.equal(c.fake.calls.length,0);
    assert.equal(c.stored(14),raw);
    assert.equal(c.stored(15),undefined);
    assert.equal(c.get('SELECT count(*) n FROM astra_broadcast_outbox03').n,0);
  }
  c.env.ASTRA_DATA_KEY=saved;
  const [reply]=await c.send(c.message(14,'/start'));
  assert.match(reply.text,/Лев/);
  assert.equal((await c.cron())[0].chat_id,14);
});

test('0034 · an invalid profile cannot earn the V2 daily reward or prevent /stop',async t=>{
  const c=await fixture(t);
  const raw=await c.register(14,'leo');
  await c.register(15,'aries');
  await c.subscribe(15);
  c.db.prepare('UPDATE astra_users SET zodiac=? WHERE telegram_id=15').run(raw);
  c.env.ASTRA_ECONOMY_V2_ENABLED='true';
  c.env.ASTRA_ECONOMY_V2_START_DAY='2026-01-02';
  c.db.exec("UPDATE astra_patch26 SET start_day='2026-01-02',activated=1,enabled=1 WHERE singleton=1");
  const before=c.get('SELECT balance FROM astra_users WHERE telegram_id=15').balance;
  await c.send(c.message(15,'/stop'));
  const row=c.get('SELECT notifications_enabled,balance FROM astra_users WHERE telegram_id=15');
  assert.equal(row.notifications_enabled,0);
  assert.equal(row.balance,before);
  assert.equal(c.get('SELECT count(*) n FROM astra_bonus_days26 WHERE telegram_id=15').n,0);
});

test('0034 · unauthenticated messages never probe the key pin or profile data',async t=>{
  const c=await fixture(t),worker=await worker34();
  c.trace.length=0;
  for(const path of ['/telegram-webhook','/internal/integrity','/internal/payments/status']){
    const response=await worker.fetch(new Request('https://synthetic.invalid'+path,{method:'POST',body:'{}'}),c.env);
    assert.equal(response.status,403);
  }
  assert.equal(c.trace.length,0);
});
