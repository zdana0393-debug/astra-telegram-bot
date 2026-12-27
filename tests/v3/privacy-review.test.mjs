import {test} from 'node:test';
import assert from 'node:assert/strict';
import {scope251} from '../../src/astra251/schema.mjs';
import {cleanup3,store3} from '../../src/v3/store.mjs';
import {create3,withDay} from '../../src/v3/runtime.mjs';
import {setup3} from './helpers.mjs';

const report='Synthetic pair report for deletion tests';
async function fixture(t){
  const c=await setup3();
  t.after(()=>c.close());
  const {db,fake}=c;
  const one=(sql,...args)=>db.prepare(sql).get(...args);
  const dispatch=async update=>{
    const n=fake.calls.length;
    assert.equal((await fake.hook(update)).status,200);
    const m=fake.calls.slice(n).findLast(x=>x.method==='sendMessage')?.body;
    assert.ok(m);
    return m;
  };
  const click=(key,id=13)=>dispatch(fake.click(id,key));
  const message=text=>dispatch(c.message(13,text));
  const button=(m,prefix)=>{
    const b=m.reply_markup.inline_keyboard.flat().find(x=>x.callback_data.startsWith(prefix));
    assert.ok(b);
    return b.callback_data;
  };
  await dispatch(c.message(12,'/grant 13 60'));
  let now=Math.floor(Date.now()/1000);
  db.function('unixepoch',()=>now);
  const advance=seconds=>{now+=seconds;};
  const env=await withDay(scope251(fake.env),{message:{from:{id:13}},update_id:4000});
  const user=await store3(env,13);
  const prepare=async()=>{
    env.v3Clock.updateId++;
    const d=await user.begin('pair',{answers:[1,2]});
    env.v3Clock.updateId++;
    const q=await user.quote(d,{fingerprint:'a'.repeat(64),text:report});
    env.v3Clock.updateId++;
    return q;
  };
  const confirm=async()=>{
    const q=await prepare();
    return (await user.confirm(q.id,q.version)).result;
  };
  const replace=()=>db.exec("DELETE FROM astra_users WHERE telegram_id=13; INSERT INTO astra_users(telegram_id,zodiac) VALUES(13,'aries')");
  return {one,env,user,click,message,button,prepare,confirm,advance,replace};
}

test('V3 · deleting a profile and retrying old personal actions cannot register it again',async t=>{
  const f=await fixture(t);
  const snapshot=await f.confirm();
  const read='shell:v:read:'+snapshot.id;
  const save=f.button(await f.click(read),'shell:v:save:');
  await f.click('shell:v:begin:portrait:0');
  await f.click(f.button(await f.message('/delete'),'erase3:'));
  for(const action of [read,save,'shell:v:resume','shell:v:begin:pair:0','/cancel','/birth invalid']){
    const m=action.startsWith('/')?await f.message(action):await f.click(action);
    assert.doesNotMatch(m.text,/Synthetic pair/);
    assert.equal(f.one('SELECT count(*) n FROM astra_users WHERE telegram_id=13').n,0);
  }
  for(const table of ['astra3_drafts','astra3_results','astra_user_policy','astra_wallet_ledger']){
    assert.equal(f.one('SELECT count(*) n FROM '+table+' WHERE telegram_id=13').n,0);
  }
  await f.message('/start');
  await f.click('sign:aries');
  assert.equal(await store3(f.env,13),null);
  assert.equal(await f.user.result(snapshot.id),null);
  assert.doesNotMatch((await f.click(read)).text,/Synthetic pair/);
});

test('V3 · archive lists omit report bodies, old buttons cannot save a renewed pair report',async t=>{
  const f=await fixture(t);
  const first=await f.confirm(),read='shell:v:read:'+first.id;
  assert.equal(await store3(f.env,12),null);
  const entries=await f.user.results();
  assert.deepEqual(Object.keys(entries[0]).sort(),['created_at','extended','id','kind','saved']);
  assert.equal(Object.hasOwn(await f.user.result(first.id,true),'text'),false);
  const before=f.button(await f.click(read),'shell:v:save:');
  f.advance(86400);
  assert.equal(await f.user.readable(first),false);
  await cleanup3(f.env);
  assert.equal(f.one('SELECT snapshot FROM astra3_results').snapshot,null);
  const renewed=await f.confirm();
  assert.equal(renewed.id,first.id);
  const fresh=f.button(await f.click(read),'shell:v:save:');
  assert.notEqual(fresh,before);
  await f.click(before);
  await f.click(fresh,12); // Bot owner cannot consent for another user.
  assert.equal(f.one('SELECT saved FROM astra3_results').saved,0);
  assert.equal(f.button(await f.click(fresh),'shell:v:read:'),read);
  await f.click(fresh);
  f.advance(86400);
  assert.equal((await f.click(read)).text,report);
  assert.equal(f.one("SELECT count(*) n FROM astra_wallet_ledger WHERE reason='v3:pair'").n,1);
});

// Pause at the D1 response boundary to model expiry or a concurrent /delete.
function interrupt(env,pattern,method,action){
  const raw=env.DB;
  let fired=false;
  env.DB={...raw,prepare(sql){
    const query=raw.prepare(sql);
    if(!pattern.test(sql))return query;
    return {bind(...args){
      const statement=query.bind(...args);
      return {...statement,async [method](...params){
        const value=await statement[method](...params);
        if(!fired){fired=true;action();}
        return value;
      }};
    }};
  }};
  return ()=>assert.equal(fired,true);
}

for(const reason of ['expiry','deletion','confirmation'])test('V3 · withhold personal content after concurrent '+reason,async t=>{
  const f=await fixture(t);
  const confirm=reason==='confirmation';
  const row=confirm?await f.prepare():await f.confirm();
  const route=confirm?'v:ok:'+row.id+':'+row.version:'v:read:'+row.id;
  const fired=interrupt(f.env,confirm?/^INSERT INTO astra3_results/:/AS save_token FROM astra3_results/,
    confirm?'all':'first',reason==='expiry'?()=>f.advance(86400):f.replace);
  const ui=create3({
    screen:(_env,_id,header)=>header,
    send:()=>assert.fail('obsolete report sent')
  });
  const reply=await ui.page(f.env,13,route,{});
  fired();
  assert.match(reply,/Обновите экран|Профиль недоступен/);
  assert.equal(await f.user.result(row.id),null);
});
