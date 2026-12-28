import { test } from 'node:test';
import assert from 'node:assert/strict';
import { setup3 } from './helpers.mjs';
import { generateForecastForEnv } from '../../src/forecast/editorial/configured.mjs';
import { activeButton, activeMessage, localDay } from '../../src/v3/guard.mjs';
import { legacyHash } from '../../src/forecast/engine.mjs';

const signs='aries taurus gemini cancer leo virgo libra scorpio sagittarius capricorn aquarius pisces'.split(' ');
const control={ASTRA_FORECAST_COMPACT_START_DAY:'2026-01-01'};
test('3.0 · signed forecast buttons and personal results count as activity, unrelated commands do not',async t=>{
  const c=await setup3();t.after(()=>c.close());
  const {fake,db}=c;
  fake.env.ASTRA_ECONOMY_V2_ENABLED='true';
  db.exec("UPDATE astra_patch26 SET start_day='2026-01-02',activated=1,enabled=1 WHERE singleton=1");
  const token='a'.repeat(24);
  for(const page of ['v:read:'+token,'v:a:'+token+':5:1','v:ok:'+token+':6','forecast:pay:2026-03-08:'+'b'.repeat(20)])assert.ok(activeButton(page));
  for(const page of ['v:ok:no:1','v:read','v:cancel:'+token,'erase3:1','stars:refund'])assert.ok(!activeButton(page));
  for(const cmd of ['/delete','/grant 12 80','/birth','/zones','/cancel'])assert.ok(!activeMessage(cmd));
  assert.equal((await fake.hook(c.message(12,'/zone'))).status,200);
  assert.equal((await fake.hook(fake.click(12,'shell:v:list:0'))).status,200);
  assert.equal(db.prepare("SELECT count(*) n FROM astra_bonus_awards26 WHERE telegram_id=12 AND kind='daily'").get().n,1);
});
test('editorial · 12 signs over 31 dates, all free blocks, same number and no duplicate text for a date',()=>{
  for(let n=1;n<=31;n++){
    const day='2026-12-'+String(n).padStart(2,'0');
    const bodies=new Set();
    for(const sign of signs){
      const f=generateForecastForEnv(control,sign,day);
      assert.equal(f.number,legacyHash(sign+day)%9+1);
      assert.match(f.free_text,/🔢 Число дня: [1-9]/);
      assert.ok(f.extended_text.includes('Глубже о числе '+f.number));
      assert.match(f.extended_text,/Совет Жирного/);
      assert.match(f.extended_text,/Руна ·/);
      assert.equal(f.document.sections.length,6);
      assert.ok(f.free_text.length<3900&&f.extended_text.length<3900);
      const key=f.document.sections.map(b=>b.text).join('|');
      assert.ok(!bodies.has(key));bodies.add(key);
      assert.doesNotMatch(f.free_text+f.extended_text,/гарантированн|точно умр|прокляти|неизбежная катастрофа|диагноз|оккультн/iu);
    }
  }
});
test('load · 120 concurrent deliveries, 12 registered sign profiles, duplicate update IDs and one bonus per profile',async t=>{
  const c=await setup3();t.after(()=>c.close());
  const {fake,db}=c;
  fake.env.ASTRA_ECONOMY_V2_ENABLED='true';
  db.exec("UPDATE astra_patch26 SET start_day='2026-01-02',activated=1,enabled=1 WHERE singleton=1");
  for(const [i,sign] of signs.entries()){
    assert.equal((await fake.hook(c.message(100+i,'/start'))).status,200);
    assert.equal((await fake.hook(fake.click(100+i,'sign:'+sign))).status,200);
  }
  const updates=Array.from({length:60},(_,i)=>fake.click(100+i%12,'shell:forecast:read'));
  const before=fake.calls.length;
  // Competing duplicate deliveries can respond with a temporary error until the winner commits.
  for(let i=0;i<60;i+=12){
    const group=updates.slice(i,i+12);
    const results=await Promise.all(group.concat(group).map(u=>fake.hook(u)));
    for(const r of results)assert.ok([200,500].includes(r.status));
    for(let j=0;j<12;j++){
      assert.ok(results[j].ok||results[j+12].ok);
      if(!results[j].ok||!results[j+12].ok)assert.equal((await fake.hook(group[j])).status,200);
    }
  }
  const sent=fake.calls.slice(before).filter(c=>c.method==='sendMessage');
  assert.equal(sent.length,60);
  assert.ok(sent.every(c=>c.body.text.includes('Число дня')));
  assert.equal(db.prepare('SELECT count(*) n FROM astra_users WHERE telegram_id>=100 AND balance=7').get().n,12);
  assert.equal(db.prepare("SELECT count(*) n FROM astra_bonus_awards26 WHERE kind='daily'").get().n,12);
  assert.equal(db.prepare("SELECT count(*) n FROM astra_users u WHERE u.balance<>(SELECT sum(delta) FROM astra_wallet_ledger l WHERE l.telegram_id=u.telegram_id)").get().n,0);
});
test('3.0 · actual 2.5.1 referral contract, duplicated sign choice, self referral, one daily award across zone change',async t=>{
  const c=await setup3();t.after(()=>c.close());
  const {fake,db}=c;
  fake.env.ASTRA_ECONOMY_V2_ENABLED='true';
  db.exec("UPDATE astra_patch26 SET start_day='2026-01-02',activated=1,enabled=1 WHERE singleton=1");
  const call=async u=>assert.equal((await fake.hook(u)).status,200);
  await call(c.message(14,'/start ref_12'));await call(fake.click(14,'sign:pisces'));await call(fake.click(14,'sign:pisces'));
  await call(c.message(15,'/start ref_15'));await call(fake.click(15,'sign:taurus'));
  const bonus=(id,k)=>db.prepare('SELECT sum(amount) value FROM astra_bonus_awards26 WHERE telegram_id=? AND kind=?').get(id,k).value;
  assert.equal(bonus(12,'referrer'),10);assert.equal(bonus(14,'invitee'),3);assert.equal(bonus(15,'invitee'),null);
  assert.equal(bonus(14,'daily'),2);
  const zone=localDay('Pacific/Kiritimati')!==localDay()?'Pacific/Kiritimati':'Pacific/Pago_Pago';
  await call(c.message(14,'/zone '+zone));
  await call(fake.click(14,'shell:forecast:read'));
  assert.equal(bonus(14,'daily'),2);
  assert.ok(fake.calls.at(-1).body.text.includes(zone));
});
