import {test} from 'node:test';
import assert from 'node:assert/strict';
import {setup3} from './helpers.mjs';
import {inviteCode3,openInvite3,outgoing3} from '../../src/v3/sharing.mjs';

async function fixture(t){
  const c=await setup3();
  t.after(()=>c.close());
  const run=async u=>{
    const start=c.fake.calls.length;
    const r=await c.fake.hook(u);
    assert.equal(r.status,200);
    const out=c.fake.calls.slice(start).filter(x=>x.method==='sendMessage');
    assert.ok(out.length);
    for(const {body} of out){
      assert.equal(body.protect_content,true);
      assert.equal(body.link_preview_options?.is_disabled,true);
      assert.equal(body.parse_mode,undefined);
      assert.equal(body.chat_id,u.message?.from.id??u.callback_query.from.id);
    }
    return out.at(-1).body;
  };
  const message=(id,s)=>run(c.message(id,s));
  const click=(id,key)=>run(c.fake.click(id,key));
  const profile=id=>c.db.prepare('SELECT referrer_id FROM astra_users WHERE telegram_id=?').get(id);
  const invite=async id=>{
    const m=await click(id,'shell:invite');
    const url=m.text.split('\n').at(-1);
    const share=new URL(m.reply_markup.inline_keyboard.flat().find(b=>b.url?.startsWith('https://t.me/share/')).url);
    assert.equal(share.searchParams.get('url'),url);
    assert.equal([...share.searchParams].length,1);
    assert.doesNotMatch(url,/start=ref_|telegram_id|generation/);
    const payload=new URL(url).searchParams.get('start');
    assert.match(payload,/^a3_[a-zA-Z0-9_-]{59}$/);
    assert.ok(payload.length<=64);
    return payload;
  };
  return {...c,profile,click,message,invite};
}

test('New invitation resolves an active generation only, then expires on deletion',async t=>{
  const c=await fixture(t);
  const inviter=900142996;
  await c.message(inviter,'/start');
  await c.click(inviter,'sign:aries');
  const code=await c.invite(inviter);
  assert.notEqual(code,await c.invite(inviter));
  await c.message(5011,'/start '+code);
  assert.equal(c.profile(5011).referrer_id,inviter);
  await c.message(5011,'/start ref_12');
  assert.equal(c.profile(5011).referrer_id,inviter);
  const confirm=await c.message(inviter,'/delete');
  await c.click(inviter,confirm.reply_markup.inline_keyboard.flat().find(b=>b.callback_data?.startsWith('erase3:')).callback_data);
  assert.equal(c.profile(inviter),undefined);
  for(const key of ['shell:invite','sign:aries','shell:home','shell:tarot']){
    const reply=await c.click(inviter,key);
    assert.match(reply.text,/\/start/);
    assert.equal(c.profile(inviter),undefined);
  }
  await c.message(inviter,'/start');
  await c.click(inviter,'sign:taurus');
  await c.message(5012,'/start '+code);
  assert.equal(c.profile(5012).referrer_id,null);
  await c.message(5013,'/start '+await c.invite(inviter));
  assert.equal(c.profile(5013).referrer_id,inviter);
});

test('Invitation errors cannot prevent registration or assign an unrelated referrer',async t=>{
  const c=await fixture(t);
  const good=await c.invite(12);
  for(const [i,key] of [good.slice(0,-1),good+'x','a3_X','a3_'+(good[3]==='X'?'Y':'X')+good.slice(4),'ref_0'].entries()){
    await c.message(810+i,'/start '+key);
    assert.equal(c.profile(810+i).referrer_id,null);
  }
  await c.message(711,'/start ref_12');
  assert.equal(c.profile(711).referrer_id,12);
  const env={...c.fake.env,v3Clock:{id:12,generation:'a'.repeat(32)}};
  const token=await inviteCode3(env,12);
  assert.equal(await openInvite3(env,token),env.v3Clock.generation);
  assert.equal(await openInvite3({...env,ASTRA_BONUS_FENCE_KEY:'B'.repeat(32)},token),null);
  assert.equal(await inviteCode3({...env,ASTRA_BONUS_FENCE_KEY:''},12),null);
  assert.equal(await inviteCode3(env,13),null);
  c.fake.env.ASTRA_BONUS_FENCE_KEY='';
  const unavailable=await c.click(12,'shell:invite');
  assert.doesNotMatch(unavailable.text,/t\.me|start=ref_/);
});

test('Outbound privacy applies to receipts, albums and text without changing payment proofs',()=>{
  const payload={chat_id:1,text:'<plain>',parse_mode:'HTML',entities:[],protect_content:false};
  for(const method of ['sendInvoice','sendPhoto','sendMediaGroup','sendMessage']){
    const data=outgoing3(method,payload);
    assert.equal(data.protect_content,true);
    assert.equal(data.parse_mode,undefined);
    assert.equal(data.entities,undefined);
    assert.equal(data.chat_id,1);
  }
  const form=new FormData();
  assert.equal(outgoing3('sendPhoto',form).get('protect_content'),'true');
  assert.equal(outgoing3('answerPreCheckoutQuery',payload),payload);
  assert.equal(outgoing3('refundStarPayment',payload),payload);
});
