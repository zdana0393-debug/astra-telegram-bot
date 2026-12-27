// No payment credentials or network. The fixture intercepts all Bot API
// methods. Use the actual encrypted Worker, SQLite schema and migrations.
import test from 'node:test';
import assert from 'node:assert/strict';
import {randomBytes} from 'node:crypto';
import {build3,schema3} from '../../scripts/build-3.mjs';
import {transition34,schema34} from '../../scripts/lib/schema34.mjs';
import {transition35} from '../../scripts/lib/schema35.mjs';
import {transition36} from '../../scripts/lib/schema36.mjs';
import {starChecks36} from '../../scripts/lib/stars36.mjs';
import {executeLocal34} from '../../scripts/lib/migrate34.mjs';
import {dataPin} from '../../src/v3/vault.mjs';
import {sealSign} from '../../src/v3/payload.mjs';
import {setup3} from './helpers.mjs';
import {enablePayments,proof251} from '../astra251/payments.mjs';
import {createStarOrder as order26,receiveStarPayment as pay26} from '../../src/task01/payments.mjs';
import {createStarOrder as order24} from '../../src/payments/service.mjs';
import {chargeHash} from '../../src/payments/transport.mjs';

const base=schema3().full, vault=transition34(base);
const friendly=transition35(schema34(base)),update36=transition36(friendly.full);
const catalogs=[[10,40,48],[25,110,132],[50,240,288]];
const terms='astra-stars-2026-11-v1';
let worker;
async function fixture(t,{before=false}={}){
  if(!worker){
    const {code}=await build3({vault:true,friendly:true,generous:true});
    try{worker=(await import('data:text/javascript;base64,'+Buffer.from(code).toString('base64'))).default;}
    catch{throw Error('SYNTHETIC_STARS36_IMPORT');}
  }
  const c=await setup3();
  t.after(()=>c.close());
  const {db,fake}=c,env=fake.env;
  const get=(sql,...args)=>db.prepare(sql).get(...args);
  const all=(sql,...args)=>db.prepare(sql).all(...args);
  const count=table=>get('SELECT count(*) n FROM '+table).n;
  const balance=(id=12)=>get('SELECT balance FROM astra_users WHERE telegram_id=?',id).balance;
  env.ASTRA_DATA_KEY=randomBytes(32).toString('hex');
  db.exec('BEGIN IMMEDIATE');
  try{
    db.exec(vault.before.join(';\n'));
    for(const id of [12,13])db.prepare('UPDATE astra_users SET zodiac=? WHERE telegram_id=?')
      .run(await sealSign(env,{telegram_id:id},'aries'),id);
    db.prepare('INSERT INTO astra3_vault(singleton,pin) VALUES(1,?)').run(await dataPin(env));
    db.exec([...vault.after,...friendly.before,...friendly.after].join(';\n'));
    db.exec('COMMIT');
  }catch(e){db.exec('ROLLBACK');throw e;}
  const upgrade=()=>executeLocal34(db,[...update36.before,...update36.after]);
  const rollback=()=>executeLocal34(db,update36.rollback);
  if(!before)upgrade();
  const send=async update=>{
    const start=fake.calls.length;
    const response=await worker.fetch(new Request('https://synthetic.invalid/telegram-webhook',{
      method:'POST',headers:{'X-Telegram-Bot-Api-Secret-Token':env.ASTRA_WEBHOOK_SECRET},
      body:JSON.stringify(update)
    }),env);
    assert.equal(response.status,200,c.trace.filter(x=>x?.error).map(x=>x.error).join(','));
    const calls=fake.calls.slice(start),messages=calls.filter(x=>x.method==='sendMessage').map(x=>x.body);
    const buttons=messages.flatMap(x=>x.reply_markup?.inline_keyboard?.flat()||[]);
    for(const button of buttons)if(button.callback_data)assert.ok(Buffer.byteLength(button.callback_data)<=64);
    return {calls,buttons,text:messages.map(x=>x.text).join('\n')};
  };
  const click=(data,id=12)=>send(fake.click(id,data));
  const offer=async(pack=10,id=12)=>{
    const msg=await click('shell:stars:buy36:'+pack,id);
    const accept=msg.buttons.find(x=>x.callback_data?.startsWith('shell:stars:accept36:'))?.callback_data;
    assert.ok(accept,msg.text);
    return {accept,text:msg.text};
  };
  const invoice=async(pack=10,id=12)=>{
    const q=await offer(pack,id);
    const {calls,text}=await click(q.accept,id);
    const invoices=calls.filter(x=>x.method==='sendInvoice');
    assert.equal(invoices.length,1,text);
    const api=invoices[0].body;
    const order=get('SELECT * FROM astra_all_orders26 WHERE payload=?',api.payload);
    return {...q,api,order};
  };
  const notice=(proof,refund=false,id=12)=>{
    const m=c.message(id,'');
    m.message[refund?'refunded_payment':'successful_payment']=proof;
    if(refund)delete m.message.from;
    return send(m);
  };
  let seq=3100000;
  const checkout=async(order,token,id=12,price=order.xtr)=>{
    const {calls}=await send({update_id:++seq,pre_checkout_query:{id:token,from:{id,is_bot:false},currency:'XTR',
      total_amount:price,invoice_payload:order.payload}});
    return calls.find(x=>x.method==='answerPreCheckoutQuery')?.body.ok;
  };
  const audit=()=>{
    assert.deepEqual(all('PRAGMA foreign_key_check'),[]);
    assert.equal(get('SELECT count(*) n FROM astra_users u WHERE balance<>(SELECT sum(delta) FROM astra_wallet_ledger WHERE telegram_id=u.telegram_id)').n,0);
    for(const q of starChecks36('').trim().split(';').filter(x=>x.trim())){
      const {check_name,violations}=get(q);
      assert.equal(violations,0,check_name);
    }
  };
  return {...c,get,all,count,balance,env,upgrade,rollback,click,offer,invoice,checkout,notice,audit};
}

test('0036 replaces the catalog without enabling Stars or rewriting any historical payment data',async t=>{
  const c=await fixture(t,{before:true});
  enablePayments(c);
  const a=await order24(c.env,12,10,'legacy-24',terms);
  const b=await order26(c.env,12,10,'legacy-26',terms);
  assert.deepEqual([a.dust,b.dust],[100,40]);
  const snapshot=()=>['astra_payment_orders','astra_payment_orders26','astra_payment_receipts',
    'astra_payment_receipts26','astra_payment_order_index26','astra_policy','astra_wallet_ledger','sqlite_sequence']
    .map(x=>c.all('SELECT * FROM '+x+' ORDER BY rowid'));
  const prior=snapshot();
  c.upgrade();
  assert.deepEqual(snapshot(),prior);
  assert.equal(c.count('astra_all_orders26'),2);
  assert.throws(c.upgrade);
  c.audit();
  c.rollback();
  assert.deepEqual(snapshot(),prior);
  assert.equal(c.get("SELECT count(*) n FROM sqlite_master WHERE name='astra_payment_orders36'").n,0);
  c.upgrade();
  c.env.STARS_SHOP_ENABLED='false';
  const closed=await c.click('shell:dust:shop');
  assert.match(closed.text,/закрыт/);
  assert.equal(c.count('astra_payment_orders36'),0);
});

test('0036 packages, invoice, credit and refund use the same exact amounts, once per proof',async t=>{
  const c=await fixture(t);
  enablePayments(c);
  const shop=await c.click('shell:dust:shop');
  const info=await c.click('shell:stars:terms');
  const start=c.balance();
  for(const [pack,,dust] of catalogs){
    const label=pack+' XTR → '+dust+' ✨';
    assert.ok(shop.buttons.some(b=>b.text===label&&b.callback_data==='shell:stars:buy36:'+pack));
    assert.ok(info.text.includes(label));
    const {accept,order,text,api}=await c.invoice(pack);
    assert.ok(text.includes(dust+' ✨ за '+pack+' XTR'));
    assert.deepEqual(api.prices,[{amount:pack,label:dust+' ✨'}]);
    assert.equal(api.chat_id,12);
    assert.equal(api.currency,'XTR');
    assert.equal(order.dust,dust);
    assert.equal(order.price_version,'stars-pack-v3');
    assert.equal(order.status,'invoiced');
    assert.equal(c.balance(),start);
    assert.equal((await c.click(accept)).calls.some(x=>x.method==='sendInvoice'),false);
    assert.equal(await c.checkout(order,'wrong-owner-'+pack,13),false);
    assert.equal(await c.checkout(order,'wrong-price-'+pack,12,pack+1),false);
    assert.equal(await c.checkout(order,'owner-'+pack),true);
    assert.equal(await c.checkout(order,'owner-'+pack),true);
    assert.equal(await c.checkout(order,'other-'+pack),false);
    const proof=proof251(order,'SYNTHETIC_NEW_'+pack);
    await c.notice(proof);
    await c.notice(proof);
    assert.equal(c.balance(),start+dust);
    assert.equal(c.get('SELECT credited_dust FROM astra_payment_receipts36 WHERE order_id=?',order.order_id).credited_dust,dust);
    assert.equal(await c.checkout(order,'after-'+pack),false);
    await c.notice(proof,true);
    await c.notice(proof,true);
    await c.notice(proof);
    assert.equal(c.balance(),start);
    c.audit();
  }
  assert.equal(c.count('astra_payment_orders36'),3);
  assert.equal(c.count('astra_payment_receipts36'),3);
  assert.equal(c.count('astra_payment_tombstones'),3);
  assert.throws(c.rollback);
  c.audit();
});

test('legacy invoices remain payable at their quoted rate while legacy buttons cannot create an invoice',async t=>{
  const c=await fixture(t,{before:true});
  enablePayments(c);
  const old=[await order24(c.env,12,10,'old-v1',terms)];
  for(const [pack] of catalogs)old.push(await order26(c.env,12,pack,'old-v2-'+pack,terms));
  c.upgrade();
  const button=await c.click('shell:stars:buy26:10');
  assert.match(button.text,/48 ✨ за 10 XTR/);
  const validOldToken=(await chargeHash(terms)).slice(0,12);
  for(const version of ['','26']){
    const stale=await c.click('shell:stars:accept'+version+':10:'+validOldToken);
    assert.match(stale.text,/Новый счёт не создан/);
    assert.ok(!stale.calls.some(x=>x.method==='sendInvoice'));
  }
  assert.equal(c.count('astra_payment_orders36'),0);
  const start=c.balance();
  for(const o of old){
    assert.equal(await c.checkout(o,'legacy-'+o.order_id),true);
    const proof=proof251(o,'SYNTHETIC_LEGACY_'+o.order_id);
    await c.notice(proof);
    await c.notice(proof);
    assert.equal(c.balance(),start+o.dust);
    await c.notice(proof,true);
    await c.notice(proof,true);
    assert.equal(c.balance(),start);
  }
  assert.equal(c.count('astra_payment_receipts36'),0);
  const {order}=await c.invoice(25);
  const history=await c.click('shell:stars:history');
  assert.match(history.text,/25 XTR → 110 ✨/);
  assert.match(history.text,/25 XTR → 132 ✨/);
  assert.ok(history.text.includes(order.order_id));
  c.audit();
});

test('previously credited 0035 receipts retain their amount on replay, refund and another replay',async t=>{
  const c=await fixture(t,{before:true});
  enablePayments(c);
  const start=c.balance();
  const order=await order26(c.env,12,25,'v2-settled',terms);
  const proof=proof251(order,'SYNTHETIC_SETTLED_26');
  assert.equal((await pay26(c.env,12,proof)).status,'credited');
  assert.equal(c.balance(),start+110);
  const receipt=c.get('SELECT * FROM astra_payment_receipts26');
  c.upgrade();
  await c.notice(proof);
  assert.equal(c.balance(),start+110);
  await c.notice(proof,true);
  await c.notice(proof,true);
  await c.notice(proof);
  assert.equal(c.balance(),start);
  assert.equal(c.get('SELECT reversed_dust FROM astra_refund_settlements').reversed_dust,110);
  assert.deepEqual(c.get('SELECT * FROM astra_payment_receipts26'),receipt);
  assert.equal(c.count('astra_payment_receipts36'),0);
  c.audit();
});

test('uncertain invoice delivery cannot issue two bills for the same consent',async t=>{
  const c=await fixture(t);
  enablePayments(c);
  const start=c.balance(),{accept}=await c.offer(25);
  c.setFault('sendInvoice','network');
  const first=await c.click(accept);
  c.setFault(null);
  assert.match(first.text,/Отправка счёта не подтверждена/);
  assert.equal(first.calls.filter(x=>x.method==='sendInvoice').length,1);
  const order=c.get('SELECT * FROM astra_payment_orders36');
  assert.equal(order.delivery,'unknown');
  assert.equal(c.balance(),start);
  const retry=await c.click(accept);
  assert.ok(!retry.calls.some(x=>x.method==='sendInvoice'));
  assert.equal(c.count('astra_payment_orders36'),1);
  assert.equal(await c.checkout(order,'uncertain-checkout'),true);
  const proof=proof251(order,'SYNTHETIC_UNCERTAIN_36');
  await c.notice(proof);
  await c.notice(proof);
  assert.equal(c.balance(),start+132);
  c.audit();
});

test('consent is scoped to the current profile, terms, package and 15-minute offer',async t=>{
  const c=await fixture(t);
  enablePayments(c);
  const now=Date.now();
  t.mock.timers.enable({apis:['Date'],now});
  const {accept}=await c.offer();
  for(const [route,id] of [[accept,13],[accept.replace(':10:',':25:'),12]]){
    assert.match((await c.click(route,id)).text,/Новый счёт не создан/);
  }
  c.db.exec("UPDATE astra_policy SET terms_version='synthetic-revised'");
  // The inherited approval gate disables all sales on an unfamiliar version.
  assert.match((await c.click(accept)).text,/Магазин пока закрыт/);
  enablePayments(c);
  const second=await c.offer();
  t.mock.timers.setTime(now+901000);
  assert.match((await c.click(second.accept)).text,/Новый счёт не создан/);
  const third=await c.offer(10,13);
  c.db.exec('DELETE FROM astra_users WHERE telegram_id=13');
  c.db.prepare('INSERT INTO astra_users(telegram_id,zodiac) VALUES(13,?)').run(await sealSign(c.env,{telegram_id:13},'aries'));
  assert.match((await c.click(third.accept,13)).text,/Новый счёт не создан/);
  assert.equal(c.count('astra_payment_orders36'),0);
});

test('actual purchase survives a paused shop, refund debt and profile deletion, with no duplicate balance',async t=>{
  const c=await fixture(t);
  enablePayments(c);
  const {order}=await c.invoice(50,13);
  const proof=proof251(order,'SYNTHETIC_SPENT');
  c.env.STARS_SHOP_ENABLED='false';
  c.db.exec('UPDATE astra_policy SET stars_enabled=0');
  await c.notice(proof,false,13);
  await c.notice(proof,false,13);
  assert.equal(c.balance(13),290);
  c.db.exec("UPDATE astra_users SET balance=3 WHERE telegram_id=13; INSERT INTO astra_wallet_ledger(idempotency_key,telegram_id,delta,reason) VALUES('synthetic-spend',13,-287,'fixture')");
  await c.notice(proof,true,13);
  await c.notice(proof,true,13);
  assert.equal(c.balance(13),0);
  assert.equal(c.get('SELECT debt FROM astra_refund_accounts WHERE payer_id=13').debt,285);
  c.db.exec('DELETE FROM astra_users WHERE telegram_id=13');
  assert.equal(c.get('SELECT owner_id FROM astra_payment_orders36').owner_id,null);
  assert.equal(c.count('astra_payment_receipts36'),1);
  c.audit();
});

test('refund before payment issues no credit. A second charge for one invoice is recorded for review',async t=>{
  const c=await fixture(t);
  enablePayments(c);
  const start=c.balance();
  const {order}=await c.invoice();
  const proof=proof251(order,'SYNTHETIC_EARLY_REFUND');
  await c.notice(proof,true);
  await c.notice(proof);
  assert.equal(c.balance(),start);
  assert.equal(c.get('SELECT credited_dust FROM astra_payment_receipts36').credited_dust,0);
  const second=await c.invoice();
  await c.notice(proof251(second.order,'SYNTHETIC_PAID'));
  await c.notice(proof251(second.order,'SYNTHETIC_EXTRA'));
  assert.equal(c.balance(),start+48);
  assert.equal(c.get('SELECT reason FROM astra_payment_anomalies').reason,'second_charge_for_order');
  assert.throws(()=>c.db.exec('UPDATE astra_payment_orders36 SET dust=40'));
  assert.throws(()=>c.db.exec('UPDATE astra_payment_receipts36 SET credited_dust=40'));
  c.audit();
});
