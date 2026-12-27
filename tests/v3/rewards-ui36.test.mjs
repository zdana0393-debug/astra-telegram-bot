import test from 'node:test';
import assert from 'node:assert/strict';
import {randomBytes} from 'node:crypto';
import {build3,schema3} from '../../scripts/build-3.mjs';
import {transition34,schema34} from '../../scripts/lib/schema34.mjs';
import {transition35,schema35} from '../../scripts/lib/schema35.mjs';
import {transition36} from '../../scripts/lib/schema36.mjs';
import {dataPin} from '../../src/v3/vault.mjs';
import {sealSign} from '../../src/v3/payload.mjs';
import {setup3} from './helpers.mjs';

const base=schema3().full,encrypted=schema34(base);
const v34=transition34(base),v35=transition35(encrypted),v36=transition36(schema35(encrypted));
const workers=new Map();
const day=86400000;
async function compiled(generous){
  if(!workers.has(generous)){
    const {code}=await build3({vault:true,friendly:true,generous});
    try{workers.set(generous,(await import('data:text/javascript;base64,'+Buffer.from(code).toString('base64'))).default);}
    catch{throw Error('SYNTHETIC_REWARD_WORKER_IMPORT_FAILED');}
  }
  return workers.get(generous);
}

// Exercise the same synthetic profile across the transition, including the
// previously posted 0035 boost, so the screen cannot infer credits from a date.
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
    db.exec([...v34.after,...v35.before,...v35.after].join(';\n'));
    db.exec('COMMIT');
  }catch(e){db.exec('ROLLBACK');throw e;}
  async function migrate(){
    worker=await compiled(true);
    db.exec('BEGIN IMMEDIATE');
    try{db.exec([...v36.before,...v36.after].join(';\n'));db.exec('COMMIT');}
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
    env.ASTRA_ADMIN_KEY='SYNTHETIC_REWARDS_0036_OFFLINE_ADMIN';
    const r=await worker.fetch(new Request('https://synthetic.invalid/internal/economy/policy',{
      method:'POST',headers:{Authorization:'Bearer '+env.ASTRA_ADMIN_KEY,'Content-Type':'application/json'},
      body:JSON.stringify({action:'arm',start_day:new Date(friday-2*day).toISOString().slice(0,10)})
    }),env);
    assert.equal(r.status,200);
  }
  return {db,env,get,balance,send,migrate,move,fake};
}

test('0036 · price list, descriptions and current consent buttons agree before any charge',async t=>{
  const c=await fixture(t);
  c.env.ASTRA_NATAL_APPROVED='SKY1_VALIDATED';
  const start=c.balance();
  const rates=await c.send('shell:trust:dust');
  assert.match(rates.text,/Подробный портрет · 9 ✨.*11 ✨ за базовый отчёт или 18 ✨.*Натальная карта · 43 ✨/s);
  const summary=await c.send('shell:self');
  assert.match(summary.text,/подробный — 9 ✨.*11 ✨, подробный — 18 ✨/s);
  for(const [route,prices] of [['portrait',[9]],['pair',[11,18]],['natal',[43]]]){
    const page=await c.send('shell:v:'+route);
    for(const price of prices)assert.ok(page.buttons.some(b=>b.text.includes(price+' ✨')),route);
  }
  assert.equal(c.balance(),start);
});

test('0036 · manual gift shows today’s local amount before claiming and the actual amount after',async t=>{
  const c=await fixture(t);
  await c.send('/start',14);
  await c.send('sign:leo',14);
  assert.equal(c.balance(14),3);
  for(const [offset,amount] of [[-2,2],[-1,3],[0,3],[1,3],[2,3],[3,2],[4,2]]){
    c.move(offset);
    const before=c.balance(14),view=await c.send('/dust',14);
    assert.ok(view.text.includes('Подарок сегодня · '+amount+' ✨. Пока не начислен.'));
    assert.match(view.text,/Пн–ср · \+2 ✨.*Чт–вс · \+3 ✨/);
    assert.equal(c.balance(14),before);
    const gift=await c.send('/gift',14);
    assert.ok(gift.text.includes('Подарок за сегодня · +'+amount+' ✨.'));
    await c.send('shell:gift',14);
    assert.equal(c.balance(14),before+amount);
  }
});

test('0036 · Wednesday in Moscow and Thursday in Irkutsk use different rates at the same instant',async t=>{
  const c=await fixture(t,{automatic:true});
  await c.send('/zone Asia/Irkutsk',12);
  c.move(-2+1/3); // Wednesday, 18:00 UTC
  const east=await c.send('/dust',12),west=await c.send('/dust',13);
  assert.match(east.text,/Asia\/Irkutsk\nСегодня за вход · \+3 ✨/);
  assert.match(west.text,/Europe\/Moscow\nСегодня за вход · \+2 ✨/);
  assert.equal(c.balance(12)-c.balance(13),1);
  const history=await c.send('shell:dust:history');
  assert.match(history.text,/Доплата за активный день · \+1 ✨/);
  assert.doesNotMatch(history.text,/выходной/i);
});

test('0036 · automatic entry and milestone displays follow the actual ledger for 30 local days',async t=>{
  const c=await fixture(t,{automatic:true});
  c.move(0);
  await c.send('/start',14);
  assert.equal(c.balance(14),7);
  await c.send('sign:leo',14);
  let expected=7;
  for(let n=0;n<30;n++){
    c.move(n);
    const entry=[3,3,3,2,2,2,3][n%7]; // Fri–Thu
    expected+=entry+(n===2?6:0)+((n+1)%7===0?7:0)+(n===29?10:0);
    const view=await c.send('/dust',14);
    assert.ok(view.text.includes('Сегодня за вход · +'+entry+' ✨.'));
    assert.equal(c.balance(14),expected,'day '+(n+1));
    if(n===0)assert.match(view.text,/Ещё 2 дня подряд.*\+6 ✨/);
    if(n===2)assert.match(view.text,/Ещё 4 дня подряд.*\+7 ✨/);
    if(n===28)assert.match(view.text,/Ещё 1 день с посещением.*\+10 ✨/);
    if(n===29)assert.doesNotMatch(view.text,/до награды \+10 ✨/);
  }
  assert.equal(c.balance(14),129);
  const activity=await c.send('shell:dust:activity',14);
  assert.match(activity.text,/3 дня подряд · \+6 ✨.*7-й день подряд · \+7 ✨.*30 разных дней · \+10 ✨/s);
  const faq=await c.send('shell:faq',14);
  const detail=await c.send(faq.buttons.find(x=>x.text.includes('Пыль и история')).callback_data,14);
  assert.match(detail.text,/7 ✨.*Чт–вс · \+3 ✨.*3 дня подряд · \+6 ✨.*7-й день подряд · \+7 ✨.*30 разных дней · \+10 ✨/s);
  assert.equal(c.balance(14),expected);
});

test('0036 · 30 daily visits from Monday and Wednesday earn 127 and 128 including registration',async t=>{
  const c=await fixture(t,{automatic:true});
  for(let n=3;n<=34;n++){
    c.move(n);
    for(const [id,start] of [[14,3],[15,5]]){
      if(n===start){
        await c.send('/start',id);
        await c.send('sign:leo',id);
      }
      if(n>=start&&n<start+30)await c.send('/dust',id);
    }
  }
  assert.equal(c.balance(14),127);
  assert.equal(c.balance(15),128);
});

for(const automatic of [false,true]){
  test('0036 · a Friday gift booked by 0035 is not recalculated or duplicated, automatic='+automatic,async t=>{
    const c=await fixture(t,{older:true,automatic});
    c.move(0);
    const before=c.balance();
    await c.send('/gift');
    assert.equal(c.balance(),before+2);
    const ledger=()=>c.db.prepare('SELECT idempotency_key,delta,reason FROM astra_wallet_ledger ORDER BY rowid').all();
    const previous=ledger();
    await c.migrate();
    const current=await c.send('/gift');
    assert.match(current.text,/· \+2 ✨\. Повторного начисления нет/);
    assert.match(current.text,/по прежним условиям/);
    assert.deepEqual(ledger(),previous);
    assert.equal(c.balance(),before+2);
    c.move(1);
    await c.send('/gift');
    assert.equal(c.balance(),before+5);
  });
}

test('0036 · repayment reflects the full gift and paused rewards show no new promises',async t=>{
  const c=await fixture(t);
  c.move(0);
  c.db.exec('INSERT INTO astra_refund_accounts(payer_id,debt) VALUES(12,3)');
  const before=c.balance();
  const gift=await c.send('/gift');
  assert.match(gift.text,/погашение долга по возврату ушло 3 ✨/);
  assert.equal(c.balance(),before);
  c.move(1);
  delete c.env.ASTRA_BONUS_FENCE_KEY;
  const paused=await c.send('/dust');
  assert.match(paused.text,/недоступны/);
  assert.doesNotMatch(paused.text,/Подарок сегодня|Чт–вс|до награды/);
});

test('0036 · paid Tarot respects the entire 429 retry_after second without another debit or album',async t=>{
  const {pick25}=await import('../astra251/helpers.mjs');
  const c=await fixture(t),{fake,env}=c,worker=await compiled(true);
  t.mock.timers.reset(); // Match the signed quote clock to SQLite.
  env.ASTRA_DECK3_ENABLED='true';
  await c.send('/grant 12 100');
  const before=c.balance();
  assert.ok(before>=100);
  const press=async ({data,mid})=>{
    const r=await worker.fetch(new Request('https://synthetic.invalid/telegram-webhook',{
      method:'POST',headers:{'X-Telegram-Bot-Api-Secret-Token':env.ASTRA_WEBHOOK_SECRET},
      body:JSON.stringify(fake.click(12,data,mid))
    }),env);
    assert.equal(r.status,200);
  };
  await c.send('shell:tarot');
  for(const label of ['Новый расклад','Общий вопрос','Три карты'])await press(pick25(fake,label));
  const confirm=pick25(fake,'Подтвердить');
  assert.equal(c.balance(),before);
  // Control the second boundary even when the test runner stalls.
  const start=c.get('SELECT unixepoch() AS now').now;
  let now=start;
  c.db.function('unixepoch',()=>now);
  const purchase=()=>c.get('SELECT offer_id,price,result,delivery,attempts,parts_sent,last_code,not_before FROM astra_tarot25_purchases29 WHERE telegram_id=12');
  const synthetic=globalThis.fetch;
  let albums=0,failures=0;
  // Count multipart attempts before the existing JSON-only Telegram stub.
  globalThis.fetch=async (url,options)=>{
    if(String(url).endsWith('/sendMediaGroup')){albums++;throw Error('UNEXPECTED_ALBUM');}
    if(String(url).endsWith('/sendMessage')){
      failures++;
      return Response.json({ok:false,error_code:429,parameters:{retry_after:1}},{status:429});
    }
    return synthetic(url,options);
  };
  try{
    await press(confirm);
    assert.equal(failures,1);
    const saved=purchase();
    assert.equal(saved?.price,5);
    assert.ok(saved.result);
    assert.equal(saved.delivery,'retry');
    assert.equal(saved.last_code,429);
    assert.equal(saved.attempts,1);
    assert.equal(saved.parts_sent,0);
    assert.ok(saved.not_before>=start+2);
    assert.equal(c.balance(),before-saved.price);
    now=start+1; // This boundary can be less than a second after the 429.
    await press(confirm);
    assert.equal(c.balance(),before-saved.price);
    assert.equal(c.get('SELECT count(*) AS n FROM astra_tarot25_purchases29 WHERE telegram_id=12').n,1);
    assert.deepEqual(purchase(),saved);
    assert.equal(failures,1);
    assert.equal(albums,0);
  }finally{globalThis.fetch=synthetic;}
});
