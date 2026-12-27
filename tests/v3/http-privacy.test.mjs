import test from 'node:test';
import assert from 'node:assert/strict';
import {setup3} from './helpers.mjs';
import {enablePayments} from '../astra251/payments.mjs';
import {createStarOrder} from '../../src/task01/payments.mjs';

const secret='SYNTHETIC_SECRET_NOT_FOR_OUTPUT_81249376';
const auth={Authorization:'Bearer '+secret};
async function fixture(t) {
  const c=await setup3();
  t.after(()=>c.close());
  const env=c.fake.env;
  env.ASTRA_ADMIN_KEY=secret;
  const request=(url,method='GET',headers={},body)=>c.fake.bot.fetch(
    new Request('https://synthetic.invalid'+url,{method,headers,body}),env);
  const admin=(path,body,headers=auth)=>request('/internal/'+path,'POST',headers,
    typeof body==='object'?JSON.stringify(body):body);
  return {...c,env,request,admin};
}
function protectedResponse(r){
  assert.equal(r.headers.get('Cache-Control'),'no-store');
  assert.equal(r.headers.get('X-Content-Type-Options'),'nosniff');
  assert.equal(r.headers.get('Referrer-Policy'),'no-referrer');
  assert.match(r.headers.get('Content-Security-Policy'),/frame-ancestors 'none'/);
}
function withheld(text,env){
  for(const hidden of [env.ASTRA_ADMIN_KEY,env.ASTRA_BOT_TOKEN,env.ASTRA_WEBHOOK_SECRET,env.ASTRA_BONUS_FENCE_KEY,
    'PRIVATE_FAILURE_MARKER','SYNTHETIC_OWNER_PROOF'])assert.equal(text.includes(hidden),false);
}
test('3.0 HTTP · headers cover old endpoints, administrative denial and health without changing readiness',async t=>{
  const c=await fixture(t),start=c.trace.length;
  for(const r of [
    await c.admin('integrity',{},{}),await c.admin('integrity',{}, {Authorization:'Bearer '+secret+'X'}),
    await c.admin('integrity?token=sample',{}),await c.request('/internal/integrity','GET',auth),
    await c.request('/telegram-webhook','POST',auth,'{}')
  ]){
    assert.equal(r.status,403);
    protectedResponse(r);
    withheld(await r.text(),c.env);
  }
  assert.equal(c.trace.length,start);
  for(const [path,status] of [['/',200],['/activate',410],['/other',404],['/health',200]]){
    const response=await c.request(path);
    protectedResponse(response);
    assert.equal(response.status,status);
    const text=await response.text();
    withheld(text,c.env);
    if(path==='/health'){
      const report=JSON.parse(text);
      assert.ok(Buffer.byteLength(text)<4096);
      assert.equal(report.ready,true);
      assert.equal(report.full_schema_ready,true);
      assert.equal(report.admin_ready,true);
      assert.deepEqual(report.blockers,[]);
      assert.equal(typeof report.broadcast_cooldown_until,'number');
      assert.equal(typeof report.broadcast_delivery_allowed,'boolean');
    }
  }
  for(const body of [undefined,'{}']){
    const valid=await c.admin('integrity',body);
    protectedResponse(valid);
    assert.deepEqual(await valid.json(),{mismatches:0});
  }
  const legacy=await c.admin('economy/fence',{action:'status'},{...auth,'Content-Type':'text/plain'});
  assert.equal(legacy.status,200);
  assert.equal((await legacy.json()).keys_ready,true);
  assert.equal(c.fake.calls.length,0);
});
test('3.0 HTTP · malformed operator requests do not toggle Stars or start a refund or reconciliation',async t=>{
  const c=await fixture(t);
  enablePayments(c);
  const n=c.trace.length;
  for(const [route,body] of [
    ['shop',{}],['shop',{enabled:0}],['shop',{enabled:'false'}],['shop',{enabled:null}],
    ['refund',{charge_id:[]}],['refund',{charge_id:' '}],['retry-refund',{charge_hash:'invalid'}],
    ['purge',{dry_run:0}],['reconcile',{offset:null}],['reconcile',{recover_archived:1}],
    ['reconcile',{offset:-1}],['reconcile',{offset:Number.MAX_SAFE_INTEGER}],['shop',undefined]
  ]){
    const r=await c.admin('payments/'+route,body);
    protectedResponse(r);
    assert.equal(r.status,400);
  }
  assert.equal((await c.admin('payments/other',{})).status,404);
  assert.equal(c.trace.length,n);
  assert.equal(c.fake.calls.length,0);
  assert.equal((await c.health()).state.stars_ready,true);
  const order=await createStarOrder(c.env,12,10,'PRIVATE_TEST_STATUS_ONLY','astra-stars-2026-11-v1');
  const status=await c.admin('payments/status',{order_id:order.order_id});
  protectedResponse(status);
  assert.equal((await status.json()).order.order_id,order.order_id);
  const disabled=await c.admin('payments/shop',{enabled:false});
  assert.deepEqual(await disabled.json(),{enabled:false});
  const enabled=await c.admin('payments/shop',{enabled:true});
  assert.deepEqual(await enabled.json(),{enabled:true});
  assert.equal((await c.health()).state.stars_ready,true);
});
test('3.0 HTTP · WebCrypto failures cannot escape in health, admin status or diagnostic telemetry',async t=>{
  const c=await fixture(t);
  c.env.ASTRA_D1_DIAGNOSTICS=true;
  const logs=[];
  for(const method of ['log','error','warn','trace'])t.mock.method(console,method,(...a)=>logs.push(a.join(' ')));
  t.mock.method(crypto.subtle,'importKey',async()=>{throw Error('PRIVATE_FAILURE_MARKER:'+secret);});
  const health=await c.request('/health');
  assert.equal(health.status,503);
  const state=await health.json();
  assert.equal(state.bonus_fence_blocker,'BONUS_FENCE_UNAVAILABLE');
  assert.equal(state.ready,false);
  const status=await c.admin('economy/fence',{action:'status'});
  assert.equal(status.status,200);
  const body=await status.json();
  assert.equal(body.blocker,'BONUS_FENCE_UNAVAILABLE');
  assert.ok(logs.some(x=>x.includes('astra_d1_invocation')));
  withheld(JSON.stringify({state,body,logs}),c.env);
});
test('3.0 HTTP · uncaught configuration and scheduled storage errors use safe fixed failures',async t=>{
  const c=await fixture(t);
  const fail=()=>{throw Error('PRIVATE_FAILURE_MARKER:'+secret);};
  const db=c.env.DB;
  c.env.DB={...db,prepare(sql){return sql.includes('DELETE FROM astra3_drafts')?fail():db.prepare(sql);}};
  await assert.rejects(c.fake.bot.scheduled({},c.env),{message:'ASTRA_CRON_UNAVAILABLE'});
  Object.defineProperty(c.env,'ASTRA_D1_DIAGNOSTICS',{get:fail});
  for(const path of ['/health','/']){
    const r=await c.request(path);
    protectedResponse(r);
    assert.equal(r.status,503);
    const text=await r.text();
    withheld(text,c.env);
    if(path==='/health')assert.deepEqual(JSON.parse(text).blockers,['HEALTH_UNAVAILABLE']);
  }
});

// The URL is compared only as a Bot API result. The network is never used.
const expectedUrl='https://opel-astra-bot.zdana0393.workers.dev/telegram-webhook';
async function repairFixture(t) {
  const c=await fixture(t),prior=globalThis.fetch;
  c.env.ASTRA_TELEGRAM_TEST_MODE='false';
  const state={calls:[],types:['message','callback_query','inline_query'],fault:false};
  globalThis.fetch=async(url,options)=>{
    const method=String(url).split('/').at(-1);
    if(!['getMe','getWebhookInfo','setWebhook'].includes(method))return prior(url,options);
    state.calls.push({method,body:JSON.parse(options.body),redirect:options.redirect});
    if(method==='setWebhook'){
      if(state.fault)throw Error('PRIVATE_FAILURE_MARKER:'+secret);
      state.types=JSON.parse(options.body).allowed_updates;
    }
    const result=method==='getMe'?{id:901,is_bot:true}:method==='setWebhook'?true:
      {url:expectedUrl,has_custom_certificate:false,allowed_updates:state.types,max_connections:35,pending_update_count:3};
    return Response.json({ok:true,result});
  };
  return {...c,state,sets:()=>state.calls.filter(x=>x.method==='setWebhook'),
    command:()=>c.message(12,'/stars_webhook_enable'),
    check:()=>c.fake.hook(c.message(12,'/stars_webhook_check'))};
}
test('3.0 webhook · one owner operation preserves delivery, secret and queue, marks the job done once',async t=>{
  const c=await repairFixture(t);
  await c.fake.hook(c.message(13,'/stars_webhook_enable'));
  assert.equal(c.state.calls.length,0);
  await c.check();
  assert.equal(c.sets().length,0);
  const u=c.command();
  assert.equal((await c.fake.hook(u)).status,200);
  assert.equal((await c.fake.hook(u)).status,200);
  assert.equal((await c.fake.hook(c.command())).status,200);
  assert.equal(c.sets().length,1);
  assert.ok(c.state.calls.every(x=>x.redirect==='manual'));
  assert.deepEqual(c.sets()[0].body,{url:expectedUrl,secret_token:c.env.ASTRA_WEBHOOK_SECRET,max_connections:35,
    allowed_updates:['message','callback_query','inline_query','pre_checkout_query'],drop_pending_updates:false});
  const record=c.db.prepare('SELECT count(*) n FROM astra_processed_updates p JOIN astra_update_jobs j USING(update_id) WHERE update_id=? AND j.status=\'done\'').get(u.update_id);
  assert.equal(record.n,1);
  withheld(JSON.stringify(c.fake.calls),c.env);
});
test('3.0 webhook · read-only status recovers a lost reservation acknowledgement before the POST',async t=>{
  const c=await repairFixture(t),u=c.command(),raw=c.env.DB;
  let lost=false;
  c.env.DB={...raw,async batch(statements){
    const result=await raw.batch(statements);
    if(!lost&&c.db.prepare('SELECT 1 FROM astra_processed_updates WHERE update_id=?').get(u.update_id)){
      lost=true;
      throw Error('PRIVATE_FAILURE_MARKER:'+secret);
    }
    return result;
  }};
  assert.equal((await c.fake.hook(u)).status,200);
  assert.equal(lost,true);
  assert.match(c.fake.calls.at(-1).body.text,/\/stars_webhook_check/);
  await c.fake.hook(u);
  assert.equal(c.sets().length,0);
  assert.equal((await c.check()).status,200);
  assert.match(c.fake.calls.at(-1).body.text,/\/stars_webhook_enable/);
  assert.equal(c.sets().length,0);
  assert.equal((await c.fake.hook(c.command())).status,200);
  assert.equal(c.sets().length,1);
  withheld(JSON.stringify(c.fake.calls),c.env);
});
test('3.0 webhook · ambiguous POST plus failed owner reply does not authorize an automatic second POST',async t=>{
  const c=await repairFixture(t),u=c.command();
  c.state.fault=true;
  c.setFault('sendMessage','network');
  assert.equal((await c.fake.hook(u)).status,500);
  c.setFault(null);
  assert.equal((await c.fake.hook(u)).status,200);
  assert.equal(c.sets().length,1);
  assert.equal((await c.check()).status,200);
  assert.match(c.fake.calls.at(-1).body.text,/\/stars_webhook_enable/);
  assert.equal(c.sets().length,1);
  withheld(JSON.stringify(c.fake.calls),c.env);
});
test('3.0 webhook · an incomplete or malformed mask never triggers a reset or a false all-clear',async t=>{
  const c=await repairFixture(t);
  for(const types of [['message','pre_checkout_query'],['callback_query'],['message','callback_query','PRIVATE_FAILURE_MARKER']]){
    c.state.types=types;
    await c.fake.hook(c.command());
    assert.match(c.fake.calls.at(-1).body.text,/WEBHOOK_CONFIGURATION_UNEXPECTED/);
  }
  assert.equal(c.sets().length,0);
  withheld(JSON.stringify(c.fake.calls),c.env);
});
