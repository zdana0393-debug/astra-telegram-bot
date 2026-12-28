import test from 'node:test';
import assert from 'node:assert/strict';
import {randomBytes} from 'node:crypto';
import {build3,schema3} from '../../scripts/build-3.mjs';
import {transition34,schema34} from '../../scripts/lib/schema34.mjs';
import {transition35,schema35} from '../../scripts/lib/schema35.mjs';
import {transition36} from '../../scripts/lib/schema36.mjs';
import {transition37} from '../../scripts/lib/schema37.mjs';
import {dataPin} from '../../src/v3/vault.mjs';
import {sealSign} from '../../src/v3/payload.mjs';
import {setup3} from './helpers.mjs';

const base=schema3().full,encrypted=schema34(base);
const v34=transition34(base),v35=transition35(encrypted),v36=transition36(schema35(encrypted));
const v37=transition37(v36.full);
const workers=new Map();
const day=86400000;
async function compiled(daily){
  if(!workers.has(daily)){
    const {code}=await build3({vault:true,friendly:true,generous:true,daily});
    try{workers.set(daily,(await import('data:text/javascript;base64,'+Buffer.from(code).toString('base64'))).default);}
    catch{throw Error('SYNTHETIC_REWARD_WORKER_IMPORT_FAILED');}
  }
  return workers.get(daily);
}

// Exercise the same synthetic profile across the transition, including the
// previously posted 0036 boost, so the screen cannot infer credits from a date.
async function fixture(t,{older=false,automatic=false}={}){
  let worker=await compiled(!older);
  const c=await setup3({enrolled:true});
  t.after(()=>c.close());
  const {fake,db}=c,env=fake.env;
  env.ASTRA_DATA_KEY=randomBytes(32).toString('hex');
  db.exec('BEGIN IMMEDIATE');
  try{
    db.exec(v34.before.join(';\n'));
    for(const telegram_id of [12,13]){
      const sign=await sealSign(env,{telegram_id},'aries');
      db.prepare('UPDATE astra_users SET zodiac=? WHERE telegram_id=?').run(sign,telegram_id);
    }
    db.prepare('INSERT INTO astra3_vault(singleton,pin) VALUES(1,?)').run(await dataPin(env));
    db.exec([...v34.after,...v35.before,...v35.after,...v36.before,...v36.after].join(';\n'));
    db.exec('COMMIT');
  }catch(e){db.exec('ROLLBACK');throw e;}
  async function migrate(){
    worker=await compiled(true);
    db.exec('BEGIN IMMEDIATE');
    try{db.exec([...v37.before,...v37.after].join(';\n'));db.exec('COMMIT');}
    catch(e){db.exec('ROLLBACK');throw e;}
  }
  if(!older)await migrate();
  const get=(sql,...args)=>db.prepare(sql).get(...args);
  const balance=(id=12)=>get('SELECT balance FROM astra_users WHERE telegram_id=?',id).balance;
  const send=async (input,id=12)=>{
    const offset=fake.calls.length;
    const update=input.startsWith('/')?c.message(id,input):fake.click(id,input);
    const r=await worker.fetch(new Request('https://synthetic.invalid/telegram-webhook',{
      method:'POST',headers:{'X-Telegram-Bot-Api-Secret-Token':env.ASTRA_WEBHOOK_SECRET},body:JSON.stringify(update)
    }),env);
    assert.equal(r.status,200);
    const messages=fake.calls.slice(offset).filter(x=>x.method==='sendMessage').map(x=>x.body);
    assert.ok(messages.length,input);
    for(const m of messages)assert.ok(m.text.length<=4096);
    const text=messages.map(x=>x.text).join('\n');
    assert.doesNotMatch(text,/enc1\.|reward:boost35:|undefined|NaN/);
    return {text,buttons:messages.flatMap(x=>x.reply_markup?.inline_keyboard?.flat()||[])};
  };
  const now=new Date();
  now.setUTCHours(10,0,0,0);
  const friday=now.getTime()+((5-now.getUTCDay()+6)%7+8)*day;
  const move=n=>t.mock.timers.setTime(friday+n*day);
  t.mock.timers.enable({apis:['Date'],now:friday-3*day});
  if(automatic){
    env.ASTRA_ECONOMY_V2_ENABLED='true';
    env.ASTRA_ADMIN_KEY='SYNTHETIC_REWARDS_0037_OFFLINE_ADMIN';
    const r=await worker.fetch(new Request('https://synthetic.invalid/internal/economy/policy',{
      method:'POST',headers:{Authorization:'Bearer '+env.ASTRA_ADMIN_KEY,'Content-Type':'application/json'},
      body:JSON.stringify({action:'arm',start_day:new Date(friday-2*day).toISOString().slice(0,10)})
    }),env);
    assert.equal(r.status,200);
  }
  return {db,env,get,balance,send,migrate,move};
}


const schedule=/Пн–ср · \+5 ✨.*Чт–вс · \+6 ✨/;
async function faq(c,id){
  const menu=await c.send('shell:faq',id);
  const help=menu.buttons.find(x=>x.text.includes('Пыль и история'));
  assert.ok(help);
  return (await c.send(help.callback_data,id)).text;
}

test('0037 · manual gifts across a local week, registration unchanged and no duplicate clicks',async t=>{
  const c=await fixture(t);
  await c.send('/start',14);
  await c.send('sign:leo',14);
  assert.equal(c.balance(14),3);
  const help=await faq(c,14);
  assert.match(help,/Новому профилю — 3 ✨/);
  assert.match(help,schedule);
  for(const [offset,amount] of [[-2,5],[-1,6],[0,6],[1,6],[2,6],[3,5],[4,5]]){
    c.move(offset);
    const before=c.balance(14),view=await c.send('/dust',14);
    assert.ok(view.text.includes('Подарок сегодня · '+amount+' ✨. Пока не начислен.'));
    assert.match(view.text,schedule);
    assert.equal(c.balance(14),before);
    const gift=await c.send('/gift',14);
    assert.ok(gift.text.includes('Подарок за сегодня · +'+amount+' ✨.'));
    const again=await c.send('shell:gift',14);
    assert.match(again.text,/Повторного начисления нет/);
    assert.equal(c.balance(14),before+amount);
  }
  assert.equal(c.balance(14),42);
});

test('0037 · V2 daily awards use local Wednesday or Thursday, including the ledger supplement',async t=>{
  const c=await fixture(t,{automatic:true});
  await c.send('/zone Asia/Irkutsk',12);
  c.move(-2+1/3); // Wednesday, 18:00 UTC
  const east=await c.send('/dust',12),west=await c.send('/dust',13);
  assert.match(east.text,/Asia\/Irkutsk\nСегодня за вход · \+6 ✨/);
  assert.match(west.text,/Europe\/Moscow\nСегодня за вход · \+5 ✨/);
  assert.equal(c.balance(12)-c.balance(13),1);
  const eastHistory=await c.send('shell:dust:history',12);
  const westHistory=await c.send('shell:dust:history',13);
  assert.match(eastHistory.text,/Доплата за активный день · \+4 ✨/);
  assert.match(westHistory.text,/Доплата за активный день · \+3 ✨/);
});

test('0037 · V2 30 consecutive days add exactly 90 to each 0036 total without changing milestones',async t=>{
  const c=await fixture(t,{automatic:true});
  // Friday, Monday, Wednesday: three possible 30-day totals.
  const starts=[[14,0,129],[15,3,127],[16,5,128]];
  for(let day=0;day<=34;day++){
    c.move(day);
    for(const [id,start] of starts){
      const n=day-start;
      if(n<0||n>=30)continue;
      if(n===0){
        await c.send('/start',id);
        assert.equal(c.balance(id),7);
        await c.send('sign:leo',id);
      }
      const view=await c.send('/dust',id);
      const gift=[6,6,6,5,5,5,6][day%7];
      assert.ok(view.text.includes('Сегодня за вход · +'+gift+' ✨.'));
      if(n===0)assert.match(view.text,/Ещё 2 дня подряд.*\+6 ✨/);
      if(n===2)assert.match(view.text,/Ещё 4 дня подряд.*\+7 ✨/);
      if(n===28)assert.match(view.text,/Ещё 1 день с посещением.*\+10 ✨/);
    }
  }
  const help=await faq(c,16);
  assert.match(help,schedule);
  assert.match(help,/Новому профилю — 7 ✨.*3 дня подряд · \+6 ✨.*7-й день подряд · \+7 ✨.*30 разных дней · \+10 ✨/s);
  for(const [id,,prior] of starts)assert.equal(c.balance(id),prior+90);
});

for(const automatic of [false,true]){
  test('0037 · previous dates and a gift already booked today remain unchanged, automatic='+automatic,async t=>{
    const c=await fixture(t,{older:true,automatic});
    const before=c.balance();
    c.move(-2);
    await c.send('/gift');
    assert.equal(c.balance(),before+2);
    c.move(-1);
    await c.send('/gift');
    assert.equal(c.balance(),before+5);
    const ledger=()=>c.db.prepare('SELECT idempotency_key,delta,reason FROM astra_wallet_ledger ORDER BY rowid').all();
    const previous=ledger();
    await c.migrate();
    for(const route of ['/dust','/gift','shell:gift']){
      const current=await c.send(route);
      assert.match(current.text,/· \+3 ✨\. Повторного начисления нет/);
      assert.match(current.text,/по прежним условиям/);
      // The compact V2 balance shows streak progress. The gift screen lists both rates.
      if(route!=='/dust'||!automatic)assert.match(current.text,schedule);
      assert.deepEqual(ledger(),previous);
      assert.equal(c.balance(),before+5);
    }
    c.move(0);
    const next=await c.send('/gift');
    assert.match(next.text,/· \+6 ✨\./);
    assert.doesNotMatch(next.text,/по прежним условиям/);
    assert.equal(c.balance(),before+5+6+(automatic?6:0)); // V2 third active day
    assert.deepEqual(ledger().slice(0,previous.length),previous);
  });
}

test('0037 · full gift can repay a refund, paused rewards never advertise a new amount',async t=>{
  const c=await fixture(t);
  c.move(0);
  c.db.exec('INSERT INTO astra_refund_accounts(payer_id,debt) VALUES(12,6)');
  const before=c.balance();
  const gift=await c.send('/gift');
  assert.match(gift.text,/погашение долга по возврату ушло 6 ✨/);
  assert.equal(c.balance(),before);
  c.move(1);
  delete c.env.ASTRA_BONUS_FENCE_KEY;
  const paused=await c.send('/dust');
  assert.match(paused.text,/недоступны/);
  assert.doesNotMatch(paused.text,/Подарок сегодня|Чт–вс|до награды/);
});
