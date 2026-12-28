import {test} from 'node:test';
import assert from 'node:assert/strict';
import fs from 'node:fs';
import {splitSQL30} from '../../scripts/lib/sql30-bounds.mjs';
import {setup3} from './helpers.mjs';
import {quote251,press25,openTarot25,pick25} from '../astra251/helpers.mjs';
import {proof251,enablePayments} from '../astra251/payments.mjs';
import {createStarOrder} from '../../src/task01/payments.mjs';
import {localDay} from '../../src/v3/guard.mjs';
import {collectible} from '../../src/v3/personal.mjs';

async function session(t,options){
  const c=await setup3(options);
  t.after(()=>c.close());
  const {fake,db}=c;
  const one=(sql,...args)=>db.prepare(sql).get(...args);
  const wallet=(id=12)=>one('SELECT balance FROM astra_users WHERE telegram_id=?',id)?.balance;
  const audit=()=>assert.deepEqual(db.prepare('SELECT 1 FROM astra_users u WHERE balance<0 OR balance<>(SELECT coalesce(sum(delta),0) FROM astra_wallet_ledger l WHERE l.telegram_id=u.telegram_id)').all(),[]);
  const send=async update=>{
    const n=fake.calls.length;
    const response=await fake.hook(update);
    assert.equal(response.status,200);
    const calls=fake.calls.slice(n);
    const messages=calls.filter(x=>x.method==='sendMessage').map(x=>x.body);
    const buttons=calls.flatMap(x=>x.body.reply_markup?.inline_keyboard?.flat()??[]);
    for(const m of messages){
      assert.ok(m.text.length<=4096);
      assert.equal(m.parse_mode,undefined);
    }
    for(const b of buttons)if(b.callback_data)assert.ok(Buffer.byteLength(b.callback_data)<=64);
    return {text:messages.map(m=>m.text).join('\n'),buttons,button(label){
      const b=buttons.find(b=>b.text.includes(label));assert.ok(b,label);return b.callback_data;
    }};
  };
  const click=(data,id=12)=>send(fake.click(id,data)),msg=(text,id=12)=>send(c.message(id,text));
  return {...c,one,wallet,audit,click,msg,send};
}
test('3.0 · default health includes exact schema, no live purchases, no mandatory art',async t=>{
  const c=await session(t);
  const h=await c.health();
  assert.equal(h.status,200,JSON.stringify(h.state.blockers));
  assert.equal(h.state.natal_enabled,false);
  assert.equal(h.state.stars_ready,false);
  assert.equal(h.state.result_key,'unbound');
  assert.equal(h.state.art_enabled,false);
  assert.equal(c.denied(),0);
  const n=c.one("SELECT count(*) n FROM sqlite_master WHERE sql IS NOT NULL AND name NOT GLOB 'sqlite_*'").n;
  assert.equal(n,JSON.parse(fs.readFileSync('release/ASTRA_3_MANIFEST.json')).schema_objects);
  c.db.exec('DROP TRIGGER astra3_result_guard; CREATE TRIGGER astra3_result_guard BEFORE INSERT ON astra3_results BEGIN SELECT 1; END');
  assert.equal((await c.health()).status,503);
  assert.equal((await c.fake.hook(c.message(12,'/grant 12 99'))).status,503);
  assert.equal(c.wallet(),2);
});
test('3.0 · only the known local D1 metadata table is accepted in schema checks', async t=>{
  const c=await session(t);
  c.db.exec('CREATE TABLE _cf_METADATA (\n        key INTEGER PRIMARY KEY,\n        value BLOB\n      )');
  assert.equal((await c.health()).status,200);
  const count=splitSQL30(fs.readFileSync('scripts/check_integrity_astra3.sql','utf8')).find(s=>s.includes("'schema3/count'"));
  const audit=()=>c.db.prepare(count).get();
  assert.equal(audit().violations,0);
  c.db.exec('ALTER TABLE _cf_METADATA ADD COLUMN unexpected INTEGER');
  assert.equal((await c.health()).status,503);
  assert.equal(audit().violations,1);
});
test('3.0 · invalid/oversize webhook and internal routes are rejected before work',async t=>{
  const c=await session(t),env=c.fake.env;
  const post=(path,body,headers={})=>c.fake.bot.fetch(new Request('https://synthetic.invalid'+path,{method:'POST',headers,body}),env);
  const hook=(body,key=env.ASTRA_WEBHOOK_SECRET)=>post('/telegram-webhook',body,{'X-Telegram-Bot-Api-Secret-Token':key});
  const initial=c.trace.length;
  assert.equal((await hook('{}','not-the-secret')).status,403);
  assert.equal((await hook('{')).status,400);
  assert.equal((await hook('x'.repeat(131073))).status,413);
  assert.equal((await hook('[]')).status,400);
  assert.equal((await post('/internal/integrity','{}',{Authorization:'Bearer '+env.ASTRA_ADMIN_KEY})).status,403);
  env.ASTRA_ADMIN_KEY='TEST-ONLY-NONSECRET-ADMIN-FIXTURE-765432';
  const auth={Authorization:'Bearer '+env.ASTRA_ADMIN_KEY};
  assert.equal((await post('/internal/integrity?key=example','{}',auth)).status,403);
  assert.equal((await post('/internal/economy/fence','x'.repeat(16385),auth)).status,413);
  assert.equal(c.trace.length,initial);
  const report=await post('/internal/integrity','{}',auth);
  assert.deepEqual(await report.json(),{mismatches:0});
});
test('3.0 · nonprivate, forwarded, mixed and invalid updates cannot affect old or new features',async t=>{
  const c=await session(t);
  const invalid=[];
  for(const change of [{via_bot:{}},{is_automatic_forward:true},{forward_origin:{}},{sender_chat:{}},{chat:{type:'private',id:13}},{from:{id:12,is_bot:true}},{chat:{type:'group',id:12}}]){
    const u=c.message(12,'/grant 13 100');Object.assign(u.message,change);invalid.push(u);
  }
  const foreign=c.fake.click(12,'shell:v:begin:portrait:1');foreign.callback_query.message.chat.id=13;
  invalid.push(foreign,c.fake.click(12,'\x00'),c.fake.click(12,'Я'.repeat(33)),{...c.message(12,'/grant 13 100'),...c.fake.click(12,'shell:self')});
  const mark=c.trace.length;
  for(const u of invalid)await c.send(u);
  assert.equal(c.fake.calls.length,0);
  assert.equal(c.trace.length,mark);
  assert.equal(c.wallet(13),2);
  c.audit();
});
test('3.0 · signed daily payment, same local date, archive and failure recovery',async t=>{
  const c=await session(t);
  await c.msg('/grant 12 50');
  const f=await c.click('shell:forecast:read');
  assert.match(f.text,/🔢 Число дня: [1-9]/);
  const offer=await c.click(f.button('Подробнее'));
  const pay=offer.button('Подтвердить');
  await c.click('shell:forecast:pay:'+localDay());
  assert.equal(c.wallet(),52);
  await c.click(pay,13);
  assert.equal(c.wallet(13),2);
  c.setFault('sendMessage','network');
  assert.equal((await c.fake.hook(c.fake.click(12,pay))).status,500);
  c.setFault(null);
  const read=await c.click(pay);
  assert.match(read.text,/Совет Жирного/);assert.match(read.text,/игрового резонанса/);
  assert.equal(c.wallet(),48);
  assert.equal((await c.click((await c.click('shell:v:forecasts:0')).button('Прогноз ·'))).text,read.text);
  assert.equal(c.one('SELECT count(*) n FROM astra3_cards').n,1);
  const card=JSON.parse(c.one('SELECT card FROM astra3_cards').card);
  const generation=c.one('SELECT generation FROM astra_user_policy WHERE telegram_id=12').generation;
  assert.deepEqual(card,collectible(localDay(),generation));
  await c.msg('/zone Pacific/Kiritimati');
  assert.equal((await c.click((await c.click('shell:v:forecasts:0')).button('Прогноз ·'))).text,read.text);
  const archive=await c.click('shell:v:cards:0');
  assert.equal(archive.text.includes(card.quote),card.rarity!=='common');
  c.audit();
});
test('3.0 · simultaneous forecast presses with different updates debit once',async t=>{
  const c=await session(t);await c.msg('/grant 12 30');
  const pay=(await c.click('shell:forecast:extended')).button('Подтвердить');
  const results=await Promise.all(Array.from({length:12},()=>c.fake.hook(c.fake.click(12,pay))));
  assert.ok(results.every(x=>x.status===200));
  assert.equal(c.wallet(),28);
  assert.equal(c.one('SELECT count(*) n FROM astra_forecast_unlocks').n,1);
  c.audit();
});
test('3.0 · FAQ, staff, secrets and once-only achievement ledger',async t=>{
  const c=await session(t);
  const faq=await c.click('shell:faq');
  assert.match(faq.text,/96%/);
  for(const button of faq.buttons.filter(x=>x.callback_data.startsWith('shell:faq:'))){
    const detail=await c.click(button.callback_data);
    assert.ok(detail.text.length>85);
    assert.doesNotMatch(detail.text,/не подключены|пока не входят|находятся в разработке/i);
  }
  const team=await c.click('shell:team');
  assert.match(team.text,/Gideon.*\nPercival.*\nThalia.*\n6th/);
  for(const code of ['gPt6','ОрБиТа','МЕРИДИАН']){await c.msg(code);await c.msg(code);}
  assert.equal(c.wallet(),19);
  assert.match((await c.click('shell:v:awards')).text,/3 из 3/);
  c.audit();
});
test('3.0 · /delete requires a current, personal confirmation, revokes all old capabilities',async t=>{
  const c=await session(t);
  await c.msg('/grant 12 50');await c.msg('орбита');await c.msg('/zone UTC');
  await c.click('shell:v:begin:pair:0');
  const pay=(await c.click('shell:forecast:extended')).button('Подтвердить');
  const erase=(await c.msg('/delete')).button('Удалить без');
  assert.equal(c.wallet(),54);
  await c.click(erase,13);assert.equal(c.wallet(13),2);
  await c.click(erase);assert.equal(c.wallet(),undefined);
  for(const table of ['astra3_drafts','astra3_results','astra3_secrets','astra3_zones','astra3_cards','astra_wallet_ledger']){
    assert.equal(c.one('SELECT count(*) n FROM '+table+' WHERE telegram_id=12').n,0);
  }
  await c.msg('/start');await c.click('sign:aries');
  const after=c.wallet();
  await c.click(erase);await c.click(pay);await c.msg('орбита');
  assert.equal(c.wallet(),after);
  assert.equal(c.one('SELECT count(*) n FROM astra_forecast_unlocks').n,0);
  assert.equal((await c.health()).state.admin_ready,false);
  c.audit();
});
test('3.0 · old signed 78-card Tarot orders still work and survive repeated delivery',async t=>{
  const c=await session(t);await c.msg('/grant 12 80');
  const pay=await quote251(c);await press25(c.fake,pay,12);await press25(c.fake,pay,12);
  assert.equal(c.wallet(),77);
  await openTarot25(c.fake,12);await press25(c.fake,pick25(c.fake,'История'),12);
  await press25(c.fake,pick25(c.fake,'Читать'),12);
  assert.equal(c.wallet(),77);
  assert.match((await c.click('shell:v:awards')).text,/✦ Первый расклад/);
  c.audit();
});
test('3.0 · public card album follows purchased text, failure and free history cannot debit again',async t=>{
  const c=await session(t);
  c.fake.env.ASTRA_DECK3_ENABLED='true';
  const state=await c.health();
  assert.equal(state.state.public_deck_enabled,true);
  assert.equal(state.status,200);
  const old=globalThis.fetch, albums=[];
  globalThis.fetch=async(url,request)=>{
    if(!(request.body instanceof FormData))return old(url,request);
    albums.push({url:String(url),form:request.body,redirect:request.redirect});
    return Response.json({ok:false,error_code:429},{status:429});
  };
  try {
    await c.msg('/grant 12 80');
    const pay=await quote251(c);
    await press25(c.fake,pay,12);
    assert.equal(c.wallet(),77);
    assert.equal(albums.length,1);
    const {url,form,redirect}=albums[0];
    assert.equal(redirect,'manual');
    assert.equal(url,'https://api.telegram.org/bot901:OFFLINE_NOT_REAL/test/sendMediaGroup');
    assert.equal(form.get('chat_id'),'12');
    assert.equal(form.get('protect_content'),'true');
    const media=JSON.parse(form.get('media'));
    assert.equal(media.length,3);
    for(const card of media){
      assert.match(card.caption,/положение/);
      assert.match(card.media,/^attach:\/\/plate[0-2]$/);
      assert.equal(form.get(card.media.slice(9)).type,'image/jpeg');
    }
    await openTarot25(c.fake,12);
    await press25(c.fake,pick25(c.fake,'История'),12);
    await press25(c.fake,pick25(c.fake,'Читать'),12);
    assert.equal(albums.length,2);
    assert.equal(albums[1].form.get('media'),form.get('media'));
    assert.equal(c.wallet(),77);
    c.audit();
  }finally{globalThis.fetch=old;}
});
test('3.0 · XTR gates, wrong payer, late successful payment, duplicate refund, paused Cron',async t=>{
  const c=await session(t);
  const closed=await c.click('shell:dust:shop');
  assert.match(closed.text,/закрыт/);
  enablePayments(c);
  const order=await createStarOrder(c.fake.env,12,10,'SYNTHETIC_REQUEST','astra-stars-2026-11-v1');
  const proof=proof251(order);
  await c.send({update_id:2700001,pre_checkout_query:{id:'TEST',from:{id:13,is_bot:false},currency:'XTR',total_amount:10,invoice_payload:proof.invoice_payload}});
  assert.equal(c.fake.calls.at(-1).body.ok,false);
  c.fake.env.STARS_SHOP_ENABLED='false';c.db.exec('UPDATE astra_policy SET stars_enabled=0');
  const u=c.message(12,'');u.message.successful_payment=proof;
  await c.send(u);await c.send(u);
  assert.equal(c.wallet(),42);
  const r=c.message(12,'');r.message.refunded_payment=proof;delete r.message.from;
  await c.send(r);await c.send(r);
  assert.equal(c.wallet(),2);
  c.audit();
  const calls=c.fake.calls.length;
  await c.fake.bot.scheduled({},c.fake.env);
  assert.equal(c.fake.calls.length,calls);
});

test('3.0 · configured rate limit protects old and new commands but never drops payments or /stop',async t=>{
  const c=await session(t);
  const keys=[];
  c.fake.env.ASTRA_RATE_LIMIT={limit:async({key})=>{keys.push(key);return{success:false};}};
  const start=c.trace.length;
  await c.msg('/start');
  await c.click('shell:v:begin:portrait:0');
  await c.click('shell:tarot',13);
  assert.equal(keys.length,3);
  assert.equal(keys[0],keys[1]);
  assert.notEqual(keys[1],keys[2]);
  assert.match(keys[0],/^[0-9a-f]{64}$/);
  assert.equal(c.trace.length,start);
  const stop=await c.msg('/stop');
  assert.match(stop.text,/выключены/);
  enablePayments(c);
  const order=await createStarOrder(c.fake.env,12,10,'LIMITED_FIXTURE','astra-stars-2026-11-v1');
  const success=c.message(12,'');success.message.successful_payment=proof251(order);
  await c.send(success);
  assert.equal(keys.length,3);
  assert.equal(c.wallet(),42);
  c.audit();
});
