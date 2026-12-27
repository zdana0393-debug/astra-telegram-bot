import test from 'node:test';
import assert from 'node:assert/strict';
import { setup3 } from './helpers.mjs';
import { localDay } from '../../src/v3/guard.mjs';
import { moon, natal, parseBirth } from '../../src/v3/sky.mjs';

// These are synthetic controls, never real birth or Telegram data.
const input = '2000-01-01 15:00 55.7558 37.6173 Europe/Moscow';
const changed = '2000-01-01 15:40 55.7558 37.6173 Europe/Moscow';
const paid = 'Подтвердить за 55';
const zero = 'Открыть бесплатно';
const gate = 'SKY1_VALIDATED';
const raw = /2000-01-01|55\.7558|37\.6173|15:00|12:00:00\.000Z/;

async function flow(t, { open = true, credit = true } = {}) {
  const c = await setup3({ enrolled: true });
  t.after(() => c.close());
  const { fake, db } = c;
  if (open) fake.env.ASTRA_NATAL_APPROVED = gate;
  const one = (sql, ...args) => db.prepare(sql).get(...args);
  const balance = () => one('SELECT balance FROM astra_users WHERE telegram_id=12').balance;
  const receipts = () => db.prepare("SELECT delta FROM astra_wallet_ledger WHERE reason='v3:natal'").all().map(x => x.delta);
  const drafts = () => db.prepare("SELECT * FROM astra3_drafts WHERE kind='natal'").all();
  const results = () => db.prepare("SELECT * FROM astra3_results WHERE kind='natal' ORDER BY rowid").all();
  const run = async update => {
    const start = fake.calls.length;
    const response = await fake.hook(update);
    const calls = fake.calls.slice(start);
    const messages = calls.filter(x => x.method === 'sendMessage').map(x => x.body);
    const buttons = calls.flatMap(x => x.body.reply_markup?.inline_keyboard?.flat() || []);
    for (const m of messages) assert.ok(m.text.length <= 4096, 'Telegram message limit');
    for (const b of buttons) if (b.callback_data) assert.ok(Buffer.byteLength(b.callback_data) <= 64);
    return {
      status: response.status, text: messages.map(m => m.text).join('\n'), messages, buttons,
      button(label) {
        const b = buttons.find(b => b.text.includes(label));
        assert.ok(b?.callback_data, 'Missing button ' + label + ' on ' + messages.at(-1)?.text?.slice(0, 120));
        return b.callback_data;
      }
    };
  };
  const click = (route, id=12) => run(fake.click(id, route));
  const message = (text, id=12) => run(c.message(id, text));
  if (credit) await message('/grant 12 150');
  const start = async (route='shell:v:natal') => {
    const page = await click(route);
    const form = await click(page.button('Согласен'));
    assert.match(form.text, /\/birth/);
    assert.match(form.text, /Telegram/);
    return form;
  };
  const prepare = async (value=input, route) => {
    await start(route);
    return message('/birth ' + value);
  };
  return { ...c, one, balance, receipts, drafts, results, run, click, message, start, prepare };
}

test('sky Worker · closed by default even on stale consent, bad flag or direct command', async t => {
  const f = await flow(t, { open:false });
  assert.equal(f.fake.env.ASTRA_NATAL_APPROVED, undefined);
  const page = await f.click('shell:dossier');
  const locked = await f.click(page.button('Натальная карта'));
  assert.match(locked.text, /закрыты/);
  assert.ok(!locked.buttons.some(b => b.callback_data?.includes('begin:natal')));
  f.fake.env.ASTRA_NATAL_APPROVED = 'true';
  await f.click('shell:v:begin:natal:0');
  const direct = await f.message('/birth ' + input);
  assert.doesNotMatch(direct.text, raw);
  assert.deepEqual(f.drafts(), []);
  assert.deepEqual(f.receipts(), []);
});

test('sky Worker · consent and valid data are required, DST fold is resolved explicitly', async t => {
  const f = await flow(t);
  const direct = await f.message('/birth ' + input);
  assert.doesNotMatch(direct.text, raw);
  assert.deepEqual(f.drafts(), []);
  const self = await f.click('shell:self');
  await f.start(self.button('Натальная карта'));
  const fold = '2024-11-03 01:30 40.7128 -74.006 America/New_York';
  for (const invalid of [fold, '2024-03-10 02:30 40 -74 America/New_York', '<bad>secret</bad>', input + ' +04:00']) {
    const response = await f.message('/birth ' + invalid);
    assert.match(response.text, /Проверьте данные/);
    assert.doesNotMatch(response.text, /secret|40\.7128|74\.006|2000-01-01/);
    assert.equal(f.drafts()[0].sealed, 0);
    assert.deepEqual(f.receipts(), []);
  }
  const quote = await f.message('/birth ' + fold + ' -05:00');
  assert.match(quote.text, /55 ✨/);
  assert.ok(quote.button(paid));
  assert.doesNotMatch(JSON.stringify(f.drafts()), /2024-11-03|40\.7128|74\.006|06:30/);
  assert.deepEqual(f.results(), []);
  assert.deepEqual(f.receipts(), []);
});

test('sky Worker · consent alone does not authorize forwarded or cross-chat birth data', async t => {
  const f = await flow(t);
  await f.start();
  for (const patch of [{forward_origin:{type:'user'}}, {chat:{id:13,type:'private'}},
    {chat:{id:12,type:'group'}}, {via_bot:{id:999,is_bot:true}}]) {
    const update = f.fake.message(12, '/birth ' + input);
    Object.assign(update.message, {message_id:33,date:Math.floor(Date.now()/1000)}, patch);
    const response = await f.run(update);
    assert.doesNotMatch(response.text, raw);
    assert.equal(f.drafts()[0].sealed, 0);
  }
  await f.message('/birth ' + input, 13);
  assert.equal(f.drafts()[0].sealed, 0);
  assert.deepEqual(f.results(), []);
  assert.deepEqual(f.receipts(), []);
});

test('sky Worker · one confirmed chart, repeated callbacks and canonical equivalent input are free', async t => {
  const f = await flow(t);
  const quote = await f.prepare();
  assert.match(quote.text, /К оплате · 55 ✨/);
  assert.doesNotMatch(quote.text, raw);
  const b = f.balance(), [sealed] = f.drafts();
  assert.equal(sealed.data, '{}');
  assert.equal(sealed.price, 55);
  assert.match(sealed.fingerprint, /^[0-9a-f]{64}$/);
  assert.doesNotMatch(JSON.stringify(sealed), raw);
  assert.deepEqual(f.results(), []);
  assert.deepEqual(f.receipts(), []);
  const confirm = quote.button(paid);
  const delivered = await f.click(confirm);
  const result = f.results()[0];
  assert.equal(result.snapshot, natal(parseBirth(input)));
  assert.equal(result.saved, 1);
  assert.ok(delivered.text.includes(result.snapshot));
  assert.equal(delivered.messages.find(m => m.text.includes(result.snapshot)).protect_content, true);
  assert.doesNotMatch(JSON.stringify(result), raw);
  assert.equal(f.balance(), b - 55);
  await f.click(confirm);
  const same = await f.prepare('2000-01-01 12:00 +55,755800 37.61730 UTC');
  assert.match(same.text, /К оплате · 0 ✨/);
  const repeated = await f.click(same.button(zero));
  assert.ok(repeated.text.includes(result.snapshot));
  const [replayed]=f.results();
  assert.equal(f.results().length,1);
  assert.match(replayed.replay_id,/^[0-9a-f]{24}$/);
  assert.equal(replayed.replay_version,sealed.version);
  assert.deepEqual({...replayed},{...result,replay_id:replayed.replay_id,replay_version:replayed.replay_version});
  assert.deepEqual(f.receipts(), [-55]);
  assert.equal(f.balance(), b - 55);
});

test('sky Worker · personal receipt is bound to its owner, gate revocation blocks new charges', async t => {
  const f = await flow(t);
  const button = (await f.prepare()).button(paid);
  await f.click(button, 13);
  assert.deepEqual(f.results(), []);
  delete f.fake.env.ASTRA_NATAL_APPROVED;
  await f.click(button);
  assert.deepEqual(f.receipts(), []);
  f.fake.env.ASTRA_NATAL_APPROVED = gate;
  await f.click(button);
  const [row] = f.results();
  assert.ok(row);
  const list = await f.click('shell:v:list:0');
  const read = list.button('Натальная карта');
  const denied = await f.click(read, 13);
  assert.ok(!denied.text.includes(row.snapshot));
  assert.doesNotMatch(denied.text, /ASC|Whole Sign|Europe\/Moscow/);
  delete f.fake.env.ASTRA_NATAL_APPROVED;
  const saved = await f.click(read);
  assert.ok(saved.text.includes(row.snapshot), 'gate does not remove existing purchases');
  assert.ok(!saved.buttons.some(b => b.callback_data?.includes('v:fix:')));
  assert.deepEqual(f.receipts(), [-55]);
});

test('sky Worker · resume cannot solicit birth details or display a sale after approval is withdrawn', async t => {
  const f = await flow(t);
  await f.start();
  delete f.fake.env.ASTRA_NATAL_APPROVED;
  const resume = await f.click('shell:v:resume');
  assert.doesNotMatch(resume.text, /\/birth|2000-01-01|К оплате/);
  assert.ok(!resume.buttons.some(b => b.callback_data?.includes('v:ok:')));
  f.fake.env.ASTRA_NATAL_APPROVED = gate;
  const quoted = await f.prepare();
  const oldButton = quoted.button(paid);
  delete f.fake.env.ASTRA_NATAL_APPROVED;
  const blocked = await f.click('shell:v:resume');
  assert.doesNotMatch(blocked.text, /\/birth|2000-01-01|К оплате/);
  assert.ok(!blocked.buttons.some(b => b.callback_data?.includes('v:ok:')));
  await f.click(oldButton);
  assert.deepEqual(f.receipts(), []);
  assert.deepEqual(f.results(), []);
});

test('sky Worker · cancellation invalidates an old confirmation and does not spend dust', async t => {
  const f = await flow(t);
  const quoted = await f.prepare();
  await f.click(quoted.button('Отменить'));
  assert.deepEqual(f.drafts(), []);
  await f.click(quoted.button(paid));
  await f.start();
  await f.message('/cancel');
  assert.deepEqual(f.drafts(), []);
  assert.deepEqual(f.results(), []);
  assert.deepEqual(f.receipts(), []);
});

test('sky Worker · insufficient balance keeps a sealed offer for a later retry', async t => {
  const f = await flow(t, { credit:false });
  const button = (await f.prepare()).button(paid);
  assert.ok(f.balance() < 55);
  const denial = await f.click(button);
  assert.match(denial.text, /Не хватает пыли/);
  assert.deepEqual(f.results(), []);
  assert.deepEqual(f.receipts(), []);
  assert.equal(f.drafts()[0].sealed, 1);
  await f.message('/grant 12 150');
  const resumed = await f.click('shell:v:resume');
  assert.equal(resumed.button(paid), button);
  await f.click(button);
  assert.deepEqual(f.receipts(), [-55]);
});

test('sky Worker · exactly one correction within the window, no second paid claim', async t => {
  const f = await flow(t);
  const result = await f.click((await f.prepare()).button(paid));
  const fix = result.button('Исправить данные');
  const [original] = f.results();
  const oldConsent = (await f.click(fix)).button('Согласен');
  await f.click(oldConsent);
  const q = await f.message('/birth ' + changed);
  assert.match(q.text, /бесплатное исправление/i);
  await f.click(q.button(zero));
  const [, correction] = f.results();
  assert.equal(correction.correction_of, original.id);
  assert.equal(correction.price, 0);
  assert.equal(correction.snapshot, natal(parseBirth(changed)));
  assert.notEqual(correction.snapshot, original.snapshot);
  const reread = await f.click('shell:v:read:' + original.id);
  assert.ok(reread.text.includes(original.snapshot));
  assert.ok(!reread.buttons.some(b => b.callback_data?.includes('v:fix:')));
  const replay = await f.click(fix);
  assert.ok(!replay.buttons.some(b => b.text.includes('Согласен')));
  const stale = await f.click(oldConsent);
  assert.doesNotMatch(stale.text, /\/birth|2000-01-01/);
  assert.deepEqual(f.drafts(), []);
  assert.equal(f.results().length, 2);
  assert.deepEqual(f.receipts(), [-55]);
});

test('sky Worker · an interrupted delivery can be recovered unchanged from the dossier', async t => {
  const f = await flow(t);
  const button = (await f.prepare()).button(paid);
  f.setFault('sendMessage', 'network');
  try { await f.click(button); } finally { f.setFault(null); }
  const [saved] = f.results();
  assert.equal(saved.snapshot, natal(parseBirth(input)));
  const list = await f.click('shell:v:list:0');
  const retry = await f.click(list.button('Натальная карта'));
  assert.ok(retry.text.includes(saved.snapshot));
  assert.equal(f.results().length, 1);
  assert.deepEqual(f.receipts(), [-55]);
});

test('sky Worker · expired correction cannot become a new paid order', async t => {
  const f = await flow(t);
  const r = await f.click((await f.prepare()).button(paid));
  const [original] = f.results();
  // Quote one minute before the correction window closes, confirm on its boundary.
  let now = original.created_at + 86340;
  f.db.function('unixepoch', () => now);
  const q = await f.prepare(changed, r.button('Исправить данные'));
  assert.ok(q.button(zero));
  now += 60;
  await f.click(q.button(zero));
  assert.deepEqual(f.results(), [original]);
  assert.deepEqual(f.receipts(), [-55]);
});

test('sky Worker · deleting the profile erases its settings, chart and unconfirmed draft', async t => {
  const f = await flow(t);
  await f.message('/zone Asia/Irkutsk');
  const paidKey = (await f.prepare()).button(paid);
  await f.click(paidKey);
  const [saved] = f.results();
  const stale = (await f.prepare(changed)).button(paid);
  const ask = await f.message('/delete');
  assert.equal(f.results().length, 1);
  assert.equal(f.drafts().length, 1);
  await f.click(ask.button('Удалить без восстановления'));
  assert.deepEqual(f.drafts(), []);
  assert.deepEqual(f.results(), []);
  assert.equal(f.one('SELECT count(*) AS n FROM astra3_zones WHERE telegram_id=12').n, 0);
  await f.message('/start');
  await f.click('sign:aries');
  for (const key of [paidKey, stale, 'shell:v:read:' + saved.id]) {
    const response = await f.click(key);
    assert.ok(!response.text.includes(saved.snapshot));
  }
  assert.deepEqual(f.results(), []);
  assert.deepEqual(f.receipts(), []);
});

test('sky Worker · lunar calendar follows selected local date without billing or extra daily reward', async t => {
  const f = await flow(t, { open:false });
  const landing = await f.click('shell:forecast');
  const route = landing.button('Луна сегодня');
  const first = await f.click(route);
  const today = zone => moon(localDay(zone), zone);
  assert.ok(first.text.includes(today('Europe/Moscow')));
  const wallet = f.balance();
  const zone = localDay('Pacific/Kiritimati') !== localDay('Europe/Moscow') ? 'Pacific/Kiritimati' : 'Pacific/Pago_Pago';
  const set = await f.message('/zone ' + zone);
  assert.match(set.text, /Сохранено/);
  const now = await f.click(route);
  assert.ok(now.text.includes(today(zone)));
  const dossier = await f.click('shell:dossier');
  assert.ok(dossier.text.includes(localDay(zone)));
  const next = await f.click('shell:forecast');
  assert.ok(next.text.includes(localDay(zone)));
  assert.ok(next.text.includes(zone));
  assert.equal(f.balance(), wallet);
  assert.deepEqual(f.receipts(), []);
  assert.equal(f.one('SELECT count(*) AS n FROM astra_forecast_unlocks').n, 0);
});

test('sky Worker · timezone selector rejects invalid zones and enforces seven day cooldown', async t => {
  const f = await flow(t);
  const invalid = await f.message('/zone Not_A_Real/Zone');
  assert.match(invalid.text, /не изменён/);
  assert.equal(f.one('SELECT count(*) AS n FROM astra3_zones').n, 0);
  const menu = await f.click('shell:dossier');
  const zones = await f.click(menu.button('Часовой пояс'));
  const first = await f.click(zones.button('Asia/Irkutsk'));
  assert.match(first.text, /Сохранено · Asia\/Irkutsk/);
  const again = await f.message('/zone UTC');
  assert.match(again.text, /не изменён/);
  assert.equal(f.one('SELECT zone FROM astra3_zones WHERE telegram_id=12').zone,'Asia/Irkutsk');
  const other = await f.click('shell:v:moon', 13);
  assert.match(other.text, /Europe\/Moscow/);
});
