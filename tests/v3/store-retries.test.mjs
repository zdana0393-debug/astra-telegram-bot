import test from 'node:test';
import assert from 'node:assert/strict';
import { setup3 } from './helpers.mjs';

async function retryFixture(t) {
  const c = await setup3();
  t.after(() => c.close());
  c.fake.env.ASTRA_NATAL_APPROVED = 'SKY1_VALIDATED';
  const draft = () => c.db.prepare('SELECT * FROM astra3_drafts WHERE telegram_id=12').get();
  const start = kind => c.fake.click(12, 'shell:v:begin:' + kind + ':0');
  async function send(update, failDelivery = false) {
    if (failDelivery) c.setFault('sendMessage', 'network');
    try {
      const response = await c.fake.hook(update);
      assert.equal(response.status, failDelivery ? 500 : 200);
    } finally {
      c.setFault(null);
    }
  }
  const unchanged = async update => {
    const before = draft();
    await send(update);
    assert.deepEqual(draft(), before);
    assert.equal(c.db.prepare('SELECT count(*) n FROM astra3_results').get().n, 0);
    assert.equal(c.db.prepare("SELECT count(*) n FROM astra_wallet_ledger WHERE reason LIKE 'v3:%'").get().n, 0);
  };
  return { ...c, draft, start, send, unchanged };
}

test('retry of /birth after a network timeout never fills a new natal draft', async t => {
  const c = await retryFixture(t);
  await c.send(c.start('natal'));
  const old = c.message(12, '/birth 2000-01-01 15:00 55.7558 37.6173 Europe/Moscow');
  await c.send(old, true);
  assert.equal(c.draft().sealed, 1);
  const newer = c.start('natal');
  await c.send(newer);
  assert.equal(c.draft().started_update, newer.update_id);
  assert.equal(c.draft().sealed, 0);
  await c.unchanged(old);
});

test('retry of /cancel cannot erase the next questionnaire', async t => {
  const c = await retryFixture(t);
  await c.send(c.start('portrait'));
  const old = c.message(12, '/cancel');
  await c.send(old, true);
  assert.equal(c.draft(), undefined);
  await c.send(c.start('pair'));
  assert.equal(c.draft().kind, 'pair');
  await c.unchanged(old);
});

test('retry of v:begin cannot reset progress, replace a later form or resurrect a cancelled draft', async t => {
  const c = await retryFixture(t);
  const old = c.start('portrait');
  await c.send(old, true);
  const first = c.draft();
  assert.equal(first.started_update, old.update_id);
  assert.ok(c.db.prepare('SELECT 1 FROM astra_processed_updates WHERE update_id=?').get(old.update_id));
  await c.send(c.fake.click(12, 'shell:v:a:' + first.id + ':0:1'));
  assert.equal(c.draft().version, 1);
  await c.unchanged(old);
  const delayed = c.start('portrait');
  await c.send(c.start('pair'));
  await c.unchanged(delayed);
  await c.unchanged(old);
  await c.send(c.message(12, '/cancel'));
  assert.equal(c.draft(), undefined);
  await c.unchanged(old);
});
