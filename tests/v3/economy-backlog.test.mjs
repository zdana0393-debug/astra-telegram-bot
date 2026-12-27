import {test} from 'node:test';
import assert from 'node:assert/strict';
import {setup3} from './helpers.mjs';
import {localDay} from '../../src/v3/guard.mjs';

const day=86400000;
async function fixture(t){
  const c=await setup3();
  t.after(()=>c.close());
  const {fake,db}=c;
  const now=Date.now();
  t.mock.timers.enable({apis:['Date'],now});
  fake.env.ASTRA_ECONOMY_V2_ENABLED='true';
  const date=n=>localDay(undefined,now+n*day);
  const advance=n=>t.mock.timers.setTime(now+n*day);
  const addEvent=db.prepare("INSERT INTO astra_policy_events(update_id,telegram_id,day,source,legacy) VALUES(?,13,?,'message',0)");
  const balance=id=>db.prepare('SELECT balance FROM astra_users WHERE telegram_id=?').get(id).balance;
  const reply=async (id,text)=>{
    const update=text.startsWith('sign:')?fake.click(id,text):c.message(id,text);
    const n=fake.calls.length;
    assert.equal((await fake.hook(update)).status,200);
    assert.ok(fake.calls.slice(n).some(x=>x.method==='sendMessage'&&x.body.chat_id===id));
  };
  return {fake,db,date,advance,addEvent,balance,reply};
}

test('V2 cutover keeps legacy profiles usable and gives each new right only once',async t=>{
  const {fake,db,date,advance,addEvent,balance,reply}=await fixture(t);
  const key='synthetic admin key for offline tests only';
  fake.env.ASTRA_ADMIN_KEY=key;
  const response=await fake.bot.fetch(new Request('https://synthetic.invalid/internal/economy/policy',{
    method:'POST',headers:{Authorization:'Bearer '+key,'Content-Type':'application/json'},
    body:JSON.stringify({action:'arm',start_day:date(1)})
  }),fake.env);
  assert.equal(response.status,200);
  assert.deepEqual(await response.json(),{start_day:date(1),enabled:true});
  await reply(14,'/start');
  assert.equal(balance(14),2);
  // An event predating this policy is ineligible even without later awards.
  addEvent.run(71,date(0));
  advance(1);
  await reply(13,'/start');
  await reply(13,'/start');
  assert.equal(balance(13),4);
  assert.equal(db.prepare('SELECT processed FROM astra_policy_events WHERE update_id=71').get().processed,0);
  await reply(14,'sign:aries');
  assert.equal(balance(14),4);
  await reply(15,'/start');
  assert.equal(balance(15),5);
  await reply(15,'sign:taurus');
  await reply(15,'sign:taurus');
  await reply(15,'/start');
  assert.equal(balance(15),7);
  assert.equal(db.prepare("SELECT count(*) n FROM astra_bonus_awards26 WHERE kind='daily'").get().n,3);
});

test('V2 inherited late events do not block /start, /stop or future awards',async t=>{
  const {db,date,advance,addEvent,balance,reply}=await fixture(t);
  db.prepare('UPDATE astra_patch26 SET enabled=1,activated=1,start_day=? WHERE singleton=1').run(date(-8));
  await reply(13,'/start');
  advance(1);
  await reply(13,'/start');
  assert.equal(balance(13),6);
  // 2.5.1 could receive yesterday's event after today's day was committed.
  // Include more than the three-row batch and a committed day lacking its marker.
  for(let n=1;n<=4;n++)addEvent.run(80+n,date(-n));
  db.prepare('UPDATE astra_policy_events SET processed=0 WHERE telegram_id=13 AND day=?').run(date(0));
  await reply(13,'/start');
  await reply(13,'/stop');
  assert.equal(balance(13),6);
  assert.equal(db.prepare('SELECT processed FROM astra_policy_events WHERE telegram_id=13 AND day=?').get(date(0)).processed,1);
  assert.equal(db.prepare('SELECT count(*) n FROM astra_policy_events WHERE update_id BETWEEN 81 AND 84 AND processed=0').get().n,4);
  assert.equal(db.prepare('SELECT count(*) n FROM astra_bonus_days26 WHERE telegram_id=13 AND day<?').get(date(0)).n,0);
  advance(2);
  await reply(13,'/start');
  await reply(13,'/help');
  assert.equal(balance(13),11); // Opening 2, three active days at 2 each, first streak 3.
  assert.equal(db.prepare('SELECT sum(delta) n FROM astra_wallet_ledger WHERE telegram_id=13').get().n,balance(13));
});
