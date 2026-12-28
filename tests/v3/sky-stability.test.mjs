import assert from 'node:assert/strict';
import test from 'node:test';
import { natal, parseBirth } from '../../src/v3/sky.mjs';
import { setup3 } from './helpers.mjs';

// All controls are synthetic. No external services or real birth data.
const unstable = '2000-01-01 12:00 66.563 -10.457045 UTC';
const singular = '2000-01-01 12:00 66.562 -10.457045 UTC';
const privateFields = /2000-01-01|12:00|66\.56|10\.457045|169\.542955|55\.60315|UTC/;

test('unstable polar houses are refused without echoing birth details', () => {
  for (const input of [
    unstable, singular,
    '2000-01-01 12:00 -66.56 169.542955 UTC',
    // The eastern intersection switches by 180° within the minute.
    '2000-01-01 12:00 80 55.60315 UTC'
  ]) {
    const b = parseBirth(input);
    assert.throws(() => natal(b), err => {
      assert.match(err.message, /надёжно выделить|Надёжно определить дома нельзя/);
      assert.doesNotMatch(err.message, privateFields);
      return true;
    });
  }
});

test('stable locations remain available, including high latitudes and 0° wraparound', () => {
  for (const input of [
    '2000-01-01 15:00 55.7558 37.6173 Europe/Moscow',
    '2000-01-01 12:00 66.563 180 UTC',
    '2000-01-01 12:00 80 37 UTC',
    '2000-01-01 12:00 -80 -120 UTC'
  ]) {
    const result = natal(parseBirth(input));
    assert.match(result, /Whole Sign/);
    assert.ok(result.length < 3900);
  }
  const wrap = natal(parseBirth('2000-01-01 12:00 65 -10.457045 UTC'));
  assert.match(wrap, /у границы знака — ASC/);
  assert.match(wrap, /изменятся все дома/);
});

test('a borderline planet is identified even if rounding hides the sign boundary', () => {
  // Swiss Ephemeris 2.10.03 Mercury 330.001848°, local model 329.999672°.
  const text = natal(parseBirth('1922-02-09 04:21 0 0 UTC'));
  assert.match(text, /у границы знака — Меркурий/);
  assert.doesNotMatch(text, /изменятся все дома/);
});

test('local-year limits tolerate UTC day rollover and reject invalid calendar dates', t => {
  const early = parseBirth('1900-01-01 00:00 55.7558 37.6173 Europe/Moscow');
  assert.equal(early.utc, '1899-12-31T21:29:43.000Z');
  assert.match(natal(early), /неполными/);
  const last = '2099-12-31 23:59 0 -180 Etc/GMT+12';
  t.mock.method(Date, 'now', () => Date.UTC(2026, 0, 1));
  assert.throws(() => parseBirth(last), /будущем/);
  Date.now.mock.mockImplementation(() => Date.UTC(2100, 0, 3));
  const late = parseBirth(last);
  assert.equal(late.utc, '2100-01-01T11:59:00.000Z');
  assert.match(natal(late), /Плутон/);
  for (const date of ['1899-12-31', '1900-02-29', '2100-01-01']) {
    assert.throws(() => parseBirth(date + ' 12:00 0 0 UTC'), /календарю/);
  }
});

test('built Worker declines unsafe charts before offering payment or saving birth data', async t => {
  const c = await setup3({ enrolled: true });
  t.after(() => c.close());
  const { fake, db } = c;
  fake.env.ASTRA_NATAL_APPROVED = 'SKY1_VALIDATED';
  await fake.hook(c.message(12, '/grant 12 150'));
  await fake.hook(fake.click(12, 'shell:v:begin:natal:0'));
  const balance = () => db.prepare('SELECT balance FROM astra_users WHERE telegram_id=12').get().balance;
  const before = balance();
  for (const input of [unstable, singular]) {
    fake.calls.length = 0;
    await fake.hook(c.message(12, '/birth ' + input));
    const outgoing = JSON.stringify(fake.calls.map(call => call.body));
    assert.match(outgoing, /надёжно выделить|Надёжно определить дома нельзя/);
    assert.doesNotMatch(outgoing, privateFields);
    assert.doesNotMatch(outgoing, /Подтвердить за|Открыть бесплатно|Whole Sign/);
    const drafts = db.prepare("SELECT * FROM astra3_drafts WHERE kind='natal'").all();
    assert.doesNotMatch(JSON.stringify(drafts), privateFields);
    assert.equal(db.prepare("SELECT count(*) AS n FROM astra3_results WHERE kind='natal'").get().n, 0);
    assert.equal(db.prepare("SELECT count(*) AS n FROM astra_wallet_ledger WHERE reason='v3:natal'").get().n, 0);
    assert.equal(balance(), before);
  }
});
