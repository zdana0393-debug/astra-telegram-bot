import {test} from 'node:test';
import assert from 'node:assert/strict';
import {setup3} from './helpers.mjs';
import {invitationSummary3} from '../../src/v3/invites.mjs';

async function fixture(t){
  const c=await setup3();
  t.after(()=>c.close());
  async function send(update) {
    const start=c.fake.calls.length;
    const response=await c.fake.hook(update);
    assert.equal(response.status,200);
    const message=c.fake.calls.slice(start).find(x=>x.method==='sendMessage')?.body;
    assert.ok(message && message.text.length<=4096);
    return {text:message.text,buttons:message.reply_markup?.inline_keyboard?.flat()??[]};
  }
  return {...c,click:(data,id=12)=>send(c.fake.click(id,data)),msg:(text,id=12)=>send(c.message(id,text))};
}

test('Help links to the actual personal sections. FAQ includes birth, free services, Stars disputes and their limits',async t=>{
  const c=await fixture(t);
  const help=await c.msg('/help');
  assert.match(help.text,/\/zone/);
  assert.match(help.text,/\/cancel/);
  assert.match(help.text,/\/paysupport/);
  for(const route of ['shell:self','shell:dossier','shell:faq']){
    assert.ok(help.buttons.some(b=>b.callback_data===route));
    assert.doesNotMatch((await c.click(route)).text,/Раздел недоступен/);
  }
  const faq=await c.click('shell:faq');
  const detail=async caption=>{
    const button=faq.buttons.find(x=>x.text.includes(caption));
    assert.ok(button);
    return (await c.click(button.callback_data)).text;
  };
  assert.match(await detail('Дата рождения'),/без даты рождения/);
  assert.match(await detail('Без оплаты'),/покупка Stars для этого не требуются/);
  assert.match(await detail('Возврат Stars'),/\/payments.*\/paysupport/s);
  assert.match(await detail('Пыль и история'),/внутренняя единица доступа/);
});

test('Legacy bonus explains local date and the moving-zone guard while keeping the old amount',async t=>{
  const c=await fixture(t);
  await c.msg('/zone Australia/Perth');
  const first=await c.click('shell:gift');
  assert.match(first.text,/\+1 ✨/);
  assert.match(first.text,/местную дату/);
  assert.match(first.text,/20 часов/);
  assert.doesNotMatch(first.text,/за московскую дату/);
  await c.click('shell:gift');
  assert.equal(c.db.prepare("SELECT count(*) n FROM astra_bonus_awards26 WHERE telegram_id=12 AND kind='legacy_daily'").get().n,1);
});

test('Invitation counts reflect current contracts only, do not leak invitees and cannot reward the inviter by reading',async t=>{
  const c=await fixture(t);
  const invited=688011,waiting=688012;
  await c.msg('/start ref_12',invited);
  await c.msg('/start ref_12',waiting);
  await c.click('sign:cancer',invited);
  const amount=()=>c.db.prepare('SELECT balance FROM astra_users WHERE telegram_id=12').get().balance;
  const before=amount();
  const summary=await c.click('shell:invite');
  assert.match(summary.text,/В ожидании · 1/);
  assert.match(summary.text,/Подтверждено с начислением · 1/);
  assert.match(summary.text,/start=a3_[A-Za-z0-9_-]{59}$/);
  assert.doesNotMatch(summary.text,/start=ref_/);
  assert.doesNotMatch(summary.text,/688011|688012/);
  const repeat=await c.click('shell:invite');
  assert.equal(repeat.text.split('?start=')[0],summary.text.split('?start=')[0]);
  assert.notEqual(repeat.text,summary.text);
  const other=await c.click('shell:invite',13);
  assert.match(other.text,/В ожидании · 0/);
  assert.match(other.text,/Подтверждено с начислением · 0/);
  const erase=await c.msg('/delete',invited);
  const token=erase.buttons.find(b=>b.callback_data.startsWith('erase3:')).callback_data;
  await c.click(token,invited);
  const after=await c.click('shell:invite');
  assert.match(after.text,/В ожидании · 1/);
  assert.match(after.text,/Подтверждено с начислением · 0/);
  assert.equal(amount(),before);
});

test('An unavailable summary never discloses a database error or a different owner',async()=>{
  const failing={v3Clock:{id:12,generation:'owner'},DB:{prepare(){throw Error('PRIVATE_DETAIL');}}};
  assert.equal(await invitationSummary3(failing,13),'');
  const text=await invitationSummary3(failing,12);
  assert.match(text,/временно недоступны/);
  assert.doesNotMatch(text,/PRIVATE_DETAIL/);
});
