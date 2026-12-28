import test from 'node:test';
import assert from 'node:assert/strict';
import { readFileSync } from 'node:fs';
import { setup251, quote251, press25 } from '../astra251/helpers.mjs';
import { enablePayments, proof251 } from '../astra251/payments.mjs';
import { createStarOrder, receiveStarPayment } from '../../src/task01/payments.mjs';
import { store3 } from '../../src/v3/store.mjs';

test('0033 preserves populated 2.5.1 receipts, ledger and frozen Tarot; replaying the old XTR proof is still free', async t => {
  // In-memory SQLite with the old compiled Worker and a synthetic Telegram endpoint.
  const c = await setup251({ enrolled: true });
  t.after(() => c.close());
  enablePayments(c);
  const order = await createStarOrder(c.fake.env, 12, 10, 'SYNTHETIC_REQUEST', 'astra-stars-2026-11-v1');
  const proof = proof251(order);
  await receiveStarPayment(c.fake.env, 12, proof);
  await press25(c.fake, await quote251(c), 12);

  const snapshot = () => Object.fromEntries([
    'astra_users', 'astra_wallet_ledger', 'astra_all_receipts26', 'astra_tarot25_purchases29'
  ].map(table => [table, c.db.prepare('SELECT * FROM ' + table).all()]));
  const before = snapshot();
  assert.equal(before.astra_all_receipts26.length, 1);
  assert.equal(before.astra_tarot25_purchases29.length, 1);
  c.db.exec(readFileSync(new URL('../../migrations/0033_astra3.sql', import.meta.url), 'utf8'));
  assert.deepEqual(snapshot(), before);
  await receiveStarPayment(c.fake.env, 12, proof);
  assert.deepEqual(snapshot(), before);
  const owner = await store3(c.fake.env, 12);
  assert.equal((await owner.achievements()).tarot, true);
});
