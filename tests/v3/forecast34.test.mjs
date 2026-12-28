// Synthetic profiles, in-memory D1 and the offline Telegram adapter only.
import test from 'node:test';
import assert from 'node:assert/strict';
import {randomBytes} from 'node:crypto';
import {build3,schema3} from '../../scripts/build-3.mjs';
import {transition34} from '../../scripts/lib/schema34.mjs';
import {protectForecast,unlockForecast} from '../../src/v3/forecast-vault.mjs';
import {sealSign,sealZone,openZone} from '../../src/v3/payload.mjs';
import {dataPin} from '../../src/v3/vault.mjs';
import {localDay} from '../../src/v3/guard.mjs';
import {setup3} from './helpers.mjs';

const key=()=>randomBytes(32).toString('hex');

test('0034 · legacy edition preserves exact text and tags and rejects a different owner or day',async()=>{
  const env={ASTRA_DATA_KEY:key()};
  const old={telegram_id:12,day:'2026-01-06',sign:'pisces',price:4,
    result_text:'Старый выпуск\nПрежняя формулировка ✨',source_tags:'{ "version": 2, "blocks": [1,2,3] }'};
  const protectedRow={...old,...await protectForecast(env,old)};
  assert.deepEqual(Object.keys(JSON.parse(protectedRow.source_tags)),['vault']);
  assert.match(protectedRow.result_text,/^enc1\./);
  assert.deepEqual(await unlockForecast(env,protectedRow),old);
  for(const changes of [{telegram_id:13},{day:'2026-01-07'},{result_text:old.result_text},
      {source_tags:old.source_tags},{result_text:JSON.parse(protectedRow.source_tags).vault}]){
    await assert.rejects(unlockForecast(env,{...protectedRow,...changes}));
  }
  await assert.rejects(unlockForecast({ASTRA_DATA_KEY:key()},protectedRow));
});

test('0034 Worker · migrate a paid archive, change timezone, buy once, recover on replay and erase',async t=>{
  const {code}=await build3({vault:true});
  let worker;
  try{worker=(await import('data:text/javascript;base64,'+Buffer.from(code).toString('base64'))).default;}
  catch{throw Error('SYNTHETIC_FORECAST_WORKER_IMPORT_FAILED');}
  const c=await setup3();
  t.after(()=>c.close());
  const {fake,db}=c,env=fake.env;
  const one=(sql,...args)=>db.prepare(sql).get(...args);
  const wallet=id=>{
    const balance=one('SELECT balance FROM astra_users WHERE telegram_id=?',id).balance;
    assert.equal(one('SELECT sum(delta) n FROM astra_wallet_ledger WHERE telegram_id=?',id).n,balance);
    return balance;
  };
  let hook=fake.hook;
  async function send(update){
    const n=fake.calls.length;
    const response=await hook(update);
    assert.equal(response.status,200);
    const message=fake.calls.slice(n).findLast(call=>call.method==='sendMessage')?.body;
    assert.ok(message);
    assert.doesNotMatch(message.text,/enc1\./);
    return message;
  }
  const click=(id,data)=>send(fake.click(id,data));
  const button=(body,prefix)=>{
    const match=body.reply_markup.inline_keyboard.flat().find(b=>b.callback_data?.startsWith(prefix));
    assert.ok(match,'Missing '+prefix);
    return match.callback_data;
  };
  const pay=id=>click(id,'shell:forecast:extended').then(body=>button(body,'shell:forecast:pay:'));
  const read=async id=>click(id,button(await click(id,'shell:v:forecasts:0'),'shell:forecast:owned:'));
  const purchased=id=>one('SELECT * FROM astra_forecast_unlocks WHERE telegram_id=?',id);

  await send(c.message(12,'/grant 12 50'));
  await send(c.message(12,'/grant 13 50'));
  t.mock.timers.enable({apis:['Date'],now:Date.now()});
  await send(c.message(12,'/zone Asia/Tokyo'));
  const oldText=(await click(12,await pay(12))).text;
  const old=purchased(12);
  assert.equal(old.result_text,oldText);
  assert.equal(wallet(12),48);
  assert.equal(wallet(13),52);

  const {before,after}=transition34(schema3().full);
  env.ASTRA_DATA_KEY=key();
  db.exec('BEGIN IMMEDIATE');
  try{
    db.exec(before.join(';\n'));
    for(const id of [12,13]){
      const sign=await sealSign(env,{telegram_id:id},'aries');
      db.prepare('UPDATE astra_users SET zodiac=? WHERE telegram_id=?').run(sign,id);
      if(id===12){
        const fields=await protectForecast(env,old,sign);
        db.prepare('UPDATE move_astra_forecast_unlocks SET sign=?,result_text=?,source_tags=? WHERE telegram_id=12')
          .run(fields.sign,fields.result_text,fields.source_tags);
      }
    }
    const z=one('SELECT * FROM move_astra3_zones WHERE telegram_id=12');
    db.prepare('UPDATE move_astra3_zones SET zone=? WHERE telegram_id=12').run(await sealZone(env,z,z.zone));
    db.prepare('INSERT INTO astra3_vault(singleton,pin) VALUES(1,?)').run(await dataPin(env));
    db.exec(after.join(';\n')+';COMMIT');
  }catch(error){db.exec('ROLLBACK');throw error;}
  hook=update=>worker.fetch(new Request('https://synthetic.invalid/telegram-webhook',{
    method:'POST',headers:{'X-Telegram-Bot-Api-Secret-Token':env.ASTRA_WEBHOOK_SECRET,'Content-Type':'application/json'},
    body:JSON.stringify(update)
  }),env);
  assert.deepEqual(await unlockForecast(env,purchased(12)),{...old});
  assert.equal((await read(12)).text,oldText);
  assert.equal(wallet(12),48);
  const stale=await pay(13);
  const zone='Pacific/Kiritimati';
  await send(c.message(13,'/zone '+zone));
  const z=one('SELECT * FROM astra3_zones WHERE telegram_id=13');
  assert.equal(await openZone(env,z,z.zone),zone);
  assert.equal(z.zone.length,128);
  await click(13,stale);
  assert.equal(wallet(13),52);
  assert.equal(purchased(13),undefined);
  assert.ok((await click(13,'shell:forecast:read')).text.includes(zone));
  const fresh=await pay(13);
  c.setFault('sendMessage','network');
  assert.equal((await hook(fake.click(13,fresh))).status,500);
  c.setFault(null);
  const saved=purchased(13);
  assert.equal(saved.day,localDay(zone));
  assert.equal(saved.price,4);
  assert.equal(saved.sign,one('SELECT zodiac FROM astra_users WHERE telegram_id=13').zodiac);
  assert.match(saved.result_text,/^enc1\./);
  assert.equal(saved.source_tags.includes(zone),false);
  const tags=JSON.parse(saved.source_tags);
  assert.match(tags.vault,/^enc1\./);
  assert.equal(tags.astra3.zone,undefined);
  const card=JSON.parse(one('SELECT card FROM astra3_cards WHERE telegram_id=13').card);
  assert.deepEqual(tags.astra3.card,card);
  const material=await unlockForecast(env,saved);
  assert.equal(JSON.parse(material.source_tags).astra3.zone,zone);
  assert.ok(material.result_text.includes(zone));
  tags.astra3.card.rarity='changed';
  await assert.rejects(unlockForecast(env,{...saved,source_tags:JSON.stringify(tags)}));
  for(const retry of [fresh,'shell:forecast:repeat'])
    assert.equal((await click(13,retry)).text,material.result_text);
  assert.equal((await read(13)).text,material.result_text);
  assert.equal(wallet(13),48);
  assert.equal(one('SELECT count(*) n FROM astra3_cards WHERE telegram_id=13').n,1);
  assert.equal(one('SELECT count(*) n FROM astra_forecast_unlocks WHERE telegram_id=13').n,1);
  await click(13,button(await send(c.message(13,'/delete')),'erase3:'));
  assert.equal(purchased(13),undefined);
  assert.equal(one('SELECT count(*) n FROM astra3_cards WHERE telegram_id=13').n,0);
  assert.equal((await read(12)).text,oldText);
  assert.deepEqual(db.prepare('PRAGMA foreign_key_check').all(),[]);
});
