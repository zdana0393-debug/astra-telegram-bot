import assert from 'node:assert/strict';
import test from 'node:test';
import { readJson, supportedUpdate, throttled } from '../../src/v3/guard.mjs';

// Purely synthetic updates. These tests do not call any external service.
const userId=2**51+17, botId=901, date=1700000000;
const user={id:userId,is_bot:false,first_name:'Астра 🌙'};
const bot={id:botId,is_bot:true,first_name:'Test'};
const chat={id:userId,type:'private'};
const msg=(patch={})=>({update_id:31,message:{message_id:42,date,from:user,chat,text:'/start',...patch}});
const cb=(patch={})=>({update_id:32,callback_query:{
  id:'7531',from:user,message:{message_id:41,date,from:bot,chat},
  chat_instance:'314159',data:'shell:dossier',...patch
}});
const pre=(patch={})=>({update_id:33,pre_checkout_query:{id:'98765',from:user,
  invoice_payload:'a24:offline',currency:'XTR',total_amount:10,...patch}});
const proof={invoice_payload:'a24:offline',currency:'XTR',total_amount:10,
  telegram_payment_charge_id:'TEST_ONLY_10',provider_payment_charge_id:''};
const ok=u=>assert.equal(supportedUpdate(u,botId),true);
const no=u=>assert.equal(supportedUpdate(u,botId),false);
const encode=s=>new TextEncoder().encode(s);
const post=(body,headers={})=>new Request('https://synthetic.invalid/inbox',{method:'POST',body,headers});
async function invalid(req,status=400,limit){
  const response=await readJson(req,limit);
  assert.equal(response.status,status);
  assert.equal(response.headers.get('Cache-Control'),'no-store');
  assert.equal(await response.text(),'Invalid request');
}

test('private commands, Unicode and direct replies retain their normal limits',async()=>{
  for(const text of ['/start','/myid','/stop','/delete','/privacy','/paysupport','Мои данные',
    '/start context','текст\nвторая строка','я'.repeat(4096),'✨'.repeat(4096),'🪐'.repeat(4096)]){
    const update=msg({text,reply_to_message:{chat,from:bot,message_id:12,date}});
    ok(await readJson(post(JSON.stringify(update))));
  }
  for(const text of ['','x'.repeat(4097),'🪐'.repeat(4097),'/start\u0000','\ud800','\udc00',{},1])no(msg({text}));
  ok({...msg(),update_id:0});
  for(const value of [null,undefined,-1,7.5,2**53,'0'])no({...msg(),update_id:value});
  for(const patch of [
    {from:{id:userId}},{from:{...user,is_bot:true}},{from:{...user,id:userId+1}},
    {chat:{...chat,id:-userId}},{chat:{...chat,type:'group'}},{chat:{...chat,id:2**52}},
    {date:0},{date:'1700000000'},{message_id:null},{message_id:-1},{message_id:1.1},
    {sender_business_bot:bot},{business_connection_id:''},{forward_sender_name:'hidden'},
    {forward_date:0},{via_bot:bot},{forward_origin:null},{sender_chat:chat},{is_automatic_forward:true}
  ])no(msg(patch));
  for(const key of ['date','message_id','from','chat']){
    const u=msg();delete u.message[key];no(u);
  }
});

test('exactly one supported event may be present, including falsey or inherited fields',()=>{
  for(const key of ['edited_message','channel_post','edited_business_message','callback_query',
    'business_message','shipping_query','pre_checkout_query','message_reaction','poll','my_chat_member']){
    for(const value of [null,false,{},msg().message])no({...msg(),[key]:value});
  }
  for(const value of [null,[],true,0,'event',Object.create(msg()),{update_id:1,message:null},
    {update_id:2,callback_query:[]},{update_id:3,pre_checkout_query:'query'}])no(value);
});

test('callback is bound to the private user and the author of the keyboard',()=>{
  const m=cb().callback_query.message;
  ok(cb());ok(cb({data:'я'.repeat(32)}));ok(cb({data:'🪐'.repeat(16)}));
  ok(cb({message:{message_id:1,chat,date:0}})); // Telegram InaccessibleMessage
  ok(cb({message:{message_id:1,chat}}));        // existing offline click fixture
  for(const patch of [
    {id:''},{id:'q\n'},{id:4},{id:'x'.repeat(257)},{data:'\ud800'},{data:'я'.repeat(33)},
    {data:'🪐'.repeat(17)},{data:'x'.repeat(65)},{data:null},{data:'body\u0000'},
    {inline_message_id:''},{game_short_name:'other'},{from:{...user,is_bot:true}},
    {from:{...user,id:userId-1}},{message:{...m,chat:{...chat,type:'supergroup'}}},
    {message:{...m,from:user}},{message:{...m,from:{...bot,id:botId+1}}},
    {message:{...m,from:null}},{message:{chat,message_id:1,date}},
    {message:{...m,forward_from_chat:chat}},{message:{...m,message_id:0}}
  ])no(cb(patch));
  assert.equal(supportedUpdate(cb(),botId+1),false);
});

test('Stars service messages bind proof to the private chat and bypass throttling',async()=>{
  const pay=msg({successful_payment:proof});delete pay.message.text;
  const refund=msg({refunded_payment:proof});delete refund.message.text;delete refund.message.from;
  const env={ASTRA_RATE_LIMIT:{limit:()=>assert.fail('unexpected throttle')}};
  for(const value of [pay,refund,msg({text:'',refunded_payment:proof}),
    msg({text:'',from:bot,refunded_payment:proof}),pre(),pre({currency:'EUR'}),pre({from:{...user,id:34}}),
    ...['/delete','/stop','/privacy','/cancel','/paysupport'].map(text=>msg({text}))]){
    ok(value);
    assert.equal(await throttled(env,value),false);
  }
  for(const bad of [null,{},[],false,'XTR',{...proof,total_amount:0},{...proof,total_amount:'10'},
    {...proof,currency:'USD'},{...proof,invoice_payload:'я'.repeat(65)},
    {...proof,telegram_payment_charge_id:'\ud800'},{...proof,telegram_payment_charge_id:''}]){
    no(msg({text:'',successful_payment:bad}));no(msg({text:'',refunded_payment:bad}));
  }
  for(const from of [{...user,id:34},{...bot,id:999},{...user,is_bot:0},null]){
    no(msg({text:'',from,refunded_payment:proof}));no(msg({text:'',from,successful_payment:proof}));
  }
  no(msg({text:'',successful_payment:proof,refunded_payment:proof}));
  no(msg({text:'/delete',successful_payment:proof}));
  no(msg({text:'/start',refunded_payment:proof}));
  for(const patch of [{id:'bad\n'},{from:{id:userId}},{from:bot},{total_amount:1.5},
    {invoice_payload:[]},{invoice_payload:''},{invoice_payload:'🪐'.repeat(33)},{currency:3}])no(pre(patch));
});

test('ambiguous JSON, excessive nesting and malformed UTF-8 fail without echoing input',async()=>{
  const bodies=[
    '{"id":12,"id":13}', '{"message":{"from":{"id":12,"\\u0069d":13}}}',
    '{"text":"secret","text":null}', '{"__proto__":{"id":12}}',
    '{"update_id":31.000000000000000001}', '{"from":{"id":2e1}}',
    '{"total_amount":1.0000000000000001}', '{"text":"\\ud810"}', '{"\\udfff":1}',
    '{"x":'+'['.repeat(48)+'0'+']'.repeat(48)+'}', 'null','[]','false','{',
    new Uint8Array([...encode('{"text":"'),0xc0,0x80,...encode('"}')]),
    new Uint8Array([...encode('{"text":"'),0xed,0xa0,0x80,...encode('"}')]),
    new Uint8Array([...encode('{}'),0xf0,0x9f])
  ];
  for(const body of bodies)await invalid(post(body));
  const good='{"x":[{"id":1},{"id":2}],"test":"\\ud83c\\udf19","value":"a\\\"} : [ \\\\"}';
  assert.deepEqual(await readJson(post(good)),JSON.parse(good));
});

test('streaming JSON counts actual UTF-8 bytes, fragmented characters, headers and locked bodies',async()=>{
  const body=JSON.stringify(msg({text:'Свет 🪐'}));
  const content=encode(body);
  const fragments=()=>new ReadableStream({start(c){
    for(const b of content)c.enqueue(Uint8Array.of(b));c.close();
  }});
  const stream=body=>new Request('https://synthetic.invalid/hook',{method:'POST',body,duplex:'half'});
  ok(await readJson(stream(fragments()),content.length));
  await invalid(stream(fragments()),413,content.length-1);
  const valid=post(body,{'Content-Type':'application/json; charset="UTF-8"','Content-Length':String(content.length)});
  ok(await readJson(valid));await invalid(valid);
  for(const length of ['',String(content.length-1),String(content.length+1),'+1','5, 5']){
    await invalid(post(body,{'Content-Length':length}));
  }
  await invalid(post('x'.repeat(131073)),413);
  await invalid(post('{}',{'Content-Length':'131073'}),413);
  await invalid(post(body,{'Content-Encoding':'gzip'}));
  await invalid(post(body,{'Content-Type':'application/json;charset=iso-8859-1'}));
  const locked=post(body),reader=locked.body.getReader();
  await invalid(locked);reader.releaseLock();
  let cancelled=false;
  await invalid(stream(new ReadableStream({
    pull(c){c.enqueue(new Uint8Array());},cancel(){cancelled=true;}
  })));
  assert.equal(cancelled,true);
});

test('local Worker checks the bot id before any database access, while private commands still work',async t=>{
  const {setup3}=await import('./helpers.mjs');
  const c=await setup3({enrolled:true});
  t.after(()=>c.close());
  const {fake,trace}=c;
  const click=author=>{
    const update=fake.click(12,'shell:dossier');
    Object.assign(update.callback_query.message,{date,from:author});
    return update;
  };
  const send=async update=>{
    fake.calls.length=0;
    assert.equal((await fake.hook(update)).status,200);
    return fake.calls.filter(x=>x.method==='sendMessage').map(x=>x.body.text).join('\n');
  };
  const mark=trace.length;
  for(const author of [{...bot,id:902},{id:12,is_bot:false}]){
    assert.equal(await send(click(author)),'');
    assert.equal(fake.calls.length,0);
    assert.equal(trace.length,mark);
  }
  assert.ok(await send(click(bot)));
  for(const command of ['/start','/myid','/privacy','/stop','/delete']){
    assert.ok(await send(c.message(12,command)),command);
  }
  assert.ok(c.db.prepare('SELECT 1 FROM astra_users WHERE telegram_id=12').get());
});
