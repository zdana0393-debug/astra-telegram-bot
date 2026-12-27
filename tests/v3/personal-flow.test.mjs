import { test } from 'node:test';
import assert from 'node:assert/strict';
import { setup3 } from './helpers.mjs';
import { scope251 } from '../../src/astra251/schema.mjs';
import { collectible, describe } from '../../src/v3/personal.mjs';
import { cleanup3, store3 } from '../../src/v3/store.mjs';
import { plates3 } from '../../src/v3/plates.mjs';

const portrait = [0,2,1,1,2,0];
const pair = [12,0,2,1,1,2,0,0,1,0,0,1,2,2];

async function ui(t,grant=100) {
  const c=await setup3();
  t.after(()=>c.close());
  const {fake,db}=c;
  if(grant) await fake.hook(c.message(12,'/grant 12 '+grant));
  const sql=(query,...args)=>db.prepare(query).get(...args);
  const balance=()=>sql('SELECT balance FROM astra_users WHERE telegram_id=12').balance;
  const payments=()=>db.prepare("SELECT delta FROM astra_wallet_ledger WHERE telegram_id=12 AND reason LIKE 'v3:%' ORDER BY rowid").all().map(r=>r.delta);
  const screen=()=>fake.calls.findLast(call=>call.method==='sendMessage')?.body;
  const buttons=()=>screen()?.reply_markup?.inline_keyboard?.flat()??[];
  const pick=key=>{
    const found=buttons().find(b=>typeof key==='string'?b.callback_data===key:key.test(b.callback_data));
    assert.ok(found, 'Button '+key+' missing on '+screen()?.text?.slice(0,100));
    return found.callback_data;
  };
  const hit=async(key,id=12)=>{
    const start=fake.calls.length;
    const response=await fake.hook(fake.click(id,key));
    assert.equal(response.status,200);
    const body=fake.calls.slice(start).findLast(call=>call.method==='sendMessage')?.body;
    assert.equal(body?.chat_id,id,'expected an answer for '+key);
    assert.ok(body.text.length<=4096);
    for (const b of body.reply_markup?.inline_keyboard.flat()??[]) {
      assert.ok(Buffer.byteLength(b.callback_data)<=64);
    }
    return body.text;
  };
  const press=(key,id)=>hit(pick(key),id);
  const begin=async(kind,extended=false)=>{
    await hit('shell:self');
    await press('shell:v:'+kind);
    await press('shell:v:begin:'+kind+':'+Number(extended));
  };
  const offer=async(kind,answers,extended,price)=>{
    await begin(kind,extended);
    for (const answer of answers) {
      const choice=buttons().find(b=>b.callback_data.startsWith('shell:v:a:')&&b.callback_data.endsWith(':'+answer));
      assert.ok(choice,'answer '+answer+' on '+screen()?.text?.slice(0,90));
      await hit(choice.callback_data);
    }
    assert.ok(screen().text.includes('К оплате · '+price+' ✨'),screen().text);
    const row=sql('SELECT sealed,data,price FROM astra3_drafts WHERE telegram_id=12');
    assert.equal(row.sealed,1);
    assert.equal(row.data,'{}');
    assert.equal(row.price,price);
    return pick(/shell:v:ok:/);
  };
  return {c,db,sql,balance,payments,screen,buttons,pick,hit,press,begin,offer};
}

test('Bundled portrait from menu to archive. Free baseline, paid upgrade, exact replay and no duplicate charge',async t=>{
  const {hit,press,offer,balance,payments,sql,c}=await ui(t);
  const before=balance();
  const free=await offer('portrait',portrait,false,0);
  const brief=await hit(free);
  assert.equal(brief,describe('portrait','aries',portrait));
  assert.equal(balance(),before);
  const pay=await offer('portrait',portrait,true,12);
  const update=c.fake.click(12,pay);
  await c.fake.hook(update);
  await c.fake.hook(update);
  const replay=await hit(pay);
  assert.equal(replay,describe('portrait','aries',portrait,true));
  assert.equal(balance(),before-12);
  assert.deepEqual(payments(),[-12]);
  await press('shell:v:list:0');
  assert.equal(await press(/shell:v:read:/),replay);
  const own=await offer('portrait',portrait,true,0);
  assert.equal(await hit(own),replay);
  assert.equal(sql('SELECT COUNT(*) AS n FROM astra3_results').n,2);
  assert.equal(sql('SELECT COUNT(*) AS n FROM astra3_drafts').n,0);
  assert.deepEqual(payments(),[-12]);
});

test('Pair reports charge 14 + 8, persist only with consent, and never expose a report to another profile', async t=>{
  const {hit,offer,pick,press,payments,sql}=await ui(t);
  const confirm=await offer('pair',pair,false,14);
  assert.match(await hit(confirm,13),/Обновите экран/);
  assert.deepEqual(payments(),[]);
  const out=await hit(confirm);
  assert.equal(out,describe('pair','aries',pair));
  const save=pick(/shell:v:save:/);
  const base=sql('SELECT * FROM astra3_results WHERE kind=?','pair');
  assert.equal(base.saved,0);
  assert.equal(base.expires_at-base.created_at,86400);
  assert.ok(!JSON.stringify(base).includes(JSON.stringify(pair)));
  assert.equal(sql('SELECT count(*) n FROM astra3_drafts').n,0);
  for(const key of [save,'shell:v:read:'+base.id,confirm]) {
    const result=await hit(key,13);
    assert.match(result,/Обновите экран/);
    assert.ok(!result.includes('По представлению инициатора'));
  }
  assert.equal(sql('SELECT saved FROM astra3_results').saved,0);
  await hit(save);
  assert.equal(sql('SELECT saved FROM astra3_results').saved,1);
  assert.equal(await press('shell:v:read:'+base.id),out);
  const extra=await offer('pair',pair,true,8);
  assert.equal(await hit(extra),describe('pair','aries',pair,true));
  await hit(extra);
  assert.deepEqual(payments(),[-14,-8]);
});

test('Direct pair purchase covers the same baseline. Expired results are hidden and can be recreated for free',async t=>{
  const {c,db,sql,hit,offer,pick,payments}=await ui(t);
  let now=Math.floor(Date.now()/1000);
  db.function('unixepoch',()=>now);
  const purchase=await offer('pair',pair,true,22);
  const report=await hit(purchase);
  const save=pick(/shell:v:save:/);
  const row=sql('SELECT id FROM astra3_results');
  now+=86401;
  assert.match(await hit('shell:v:read:'+row.id),/Обновите экран/);
  assert.match(await hit(save),/Обновите экран/);
  await cleanup3(c.fake.env);
  assert.equal(sql('SELECT snapshot FROM astra3_results').snapshot,null);
  const renewed=await offer('pair',pair,true,0);
  assert.equal(await hit(renewed),report);
  const base=await offer('pair',pair,false,0);
  assert.equal(await hit(base),describe('pair','aries',pair));
  assert.deepEqual(payments(),[-22]);
});

test('Stale, wrong-profile and out-of-range choices do not advance drafts. Expired and cancelled prices cannot be charged',async t=>{
  const {db,begin,press,pick,hit,offer,payments,sql}=await ui(t);
  let now=Math.floor(Date.now()/1000);
  db.function('unixepoch',()=>now);
  await begin('portrait');
  const first=pick(/shell:v:a:/);
  for (const [wrong,id] of [[first,13],[first.slice(0,-1)+'9',12]]) {
    assert.match(await hit(wrong,id),/Обновите экран/);
    assert.equal(sql('SELECT version FROM astra3_drafts').version,0);
  }
  await hit(first);
  const back=pick(/shell:v:back:/);
  assert.match(await hit(first),/Обновите экран/);
  assert.equal(sql('SELECT version FROM astra3_drafts').version,1);
  await hit(back);
  assert.deepEqual(JSON.parse(sql('SELECT data FROM astra3_drafts').data).answers,[]);
  const cancelled=await offer('portrait',portrait,true,12);
  await press(/shell:v:cancel:/);
  assert.match(await hit(cancelled),/Обновите экран/);
  const expired=await offer('portrait',portrait,true,12);
  now+=1801;
  assert.match(await hit(expired),/Обновите экран/);
  assert.deepEqual(payments(),[]);
  assert.equal(sql('SELECT count(*) n FROM astra3_results').n,0);
});

test('A failed Telegram response leaves exactly one paid result and a free history replay',async t=>{
  const {c,hit,press,offer,payments,sql}=await ui(t);
  const pay=await offer('portrait',portrait,true,12);
  c.setFault('sendMessage','network');
  await c.fake.hook(c.fake.click(12,pay));
  c.setFault(null);
  const row=sql('SELECT id,snapshot FROM astra3_results');
  assert.equal(row.snapshot,describe('portrait','aries',portrait,true));
  await hit('shell:dossier');
  await press('shell:v:list:0');
  assert.equal(await press('shell:v:read:'+row.id),row.snapshot);
  assert.deepEqual(payments(),[-12]);
});

test('Insufficient funds preserves the offer and makes no debit',async t=>{
  const {balance,offer,hit,payments,sql}=await ui(t,0);
  const before=balance();
  const pay=await offer('pair',pair,true,22);
  assert.match(await hit(pay),/Не хватает пыли/);
  assert.equal(balance(),before);
  assert.deepEqual(payments(),[]);
  assert.equal(sql('SELECT sealed FROM astra3_drafts').sealed,1);
});

test('Seven reports and seven rare cards paginate independently and exclude ordinary cards and foreign profiles',async t=>{
  const {c,offer,hit,press,buttons}=await ui(t);
  for(let i=0;i<7;i++){
    const answers=[i%3,Math.floor(i/3),0,1,2,0];
    await hit(await offer('portrait',answers,false,0));
  }
  await hit('shell:dossier');
  await press('shell:v:list:0');
  const first=buttons().filter(x=>x.callback_data.startsWith('shell:v:read:'));
  assert.equal(first.length,6);
  await press('shell:v:list:1');
  const next=buttons().filter(x=>x.callback_data.startsWith('shell:v:read:'));
  assert.equal(next.length,1);
  assert.equal(new Set([...first,...next].map(b=>b.callback_data)).size,7);
  await press('shell:v:list:0');
  const owner=await store3(scope251(c.fake.env),12), rare=[];
  let ordinary='';
  for(let i=0;i<2000 && rare.length<7;i++){
    const day=new Date(Date.UTC(2020,0,i+1)).toISOString().slice(0,10);
    const card=collectible(day,'fixture-for-archive');
    if(card.rarity==='common'){
      if(ordinary)continue;
      ordinary=day;
    }else rare.push(day);
    await owner.card(day,card);
    await owner.card(day,card);
  }
  assert.equal(rare.length,7);
  await hit('shell:dossier');
  const pageOne=await press('shell:v:cards:0');
  for(const date of rare.slice(1))assert.ok(pageOne.includes(date));
  assert.ok(!pageOne.includes(rare[0])&&!pageOne.includes(ordinary));
  const pageTwo=await press('shell:v:cards:1');
  assert.ok(pageTwo.includes(rare[0])&&!pageTwo.includes(ordinary));
  assert.match(await hit('shell:v:cards:0',13),/Редкие и архивные заметки/);
  const awards=await hit('shell:v:awards');
  assert.match(awards,/✦ Портрет в досье/);
  assert.match(awards,/✦ Редкая карточка/);
});

test('Optional art uses local JPEG FormData or a private file ID. Failure does not block the questionnaire',async t=>{
  const {c,hit,press}=await ui(t);
  const intercepted=[],mock=globalThis.fetch;
  globalThis.fetch=async(url,options)=>{
    if(!(options.body instanceof FormData))return mock(url,options);
    intercepted.push({url,options});
    return new Response('',{status:500});
  };
  await hit('shell:v:portrait');
  assert.equal(intercepted.length,0);
  c.fake.env.ASTRA_ART3_ENABLED='true';
  assert.match(await hit('shell:v:portrait'),/Шесть вопросов/);
  assert.equal(intercepted.length,1);
  const {url,options}=intercepted[0];
  assert.equal(url,'https://api.telegram.org/bot901:OFFLINE_NOT_REAL/test/sendPhoto');
  assert.equal(options.body.get('chat_id'),'12');
  const photo=options.body.get('photo');
  assert.equal(photo.type,'image/jpeg');
  assert.equal(Buffer.from(await photo.arrayBuffer()).toString('base64'),plates3.portrait);
  await press('shell:v:begin:portrait:0');
  c.fake.env.ASTRA_ART3=JSON.stringify({pair:'SYNTHETIC_PRIVATE_FILE_ID'});
  await hit('shell:v:pair');
  assert.equal(c.fake.calls.findLast(x=>x.method==='sendPhoto').body.photo,'SYNTHETIC_PRIVATE_FILE_ID');
  assert.equal(intercepted.length,1);
});
