import { test } from 'node:test';
import assert from 'node:assert/strict';
import { DatabaseSync } from 'node:sqlite';
import { once } from 'node:events';
import { Worker } from 'node:worker_threads';
import { mkdtempSync, readFileSync, rmSync } from 'node:fs';
import { tmpdir } from 'node:os';
import { join } from 'node:path';
import { store3, cleanup3 } from '../../src/v3/store.mjs';
import { digest, resultKeyStatus, resultKeyTag } from '../../src/v3/guard.mjs';
import { adapter25 } from '../../scripts/lib/astra25-synthetic.mjs';
import { scope251 } from '../../src/astra251/schema.mjs';
import { configureFence26, approveFenceNotice26, bonusCommand26 } from '../../src/task01/bonus.mjs';

const source = name => readFileSync(new URL('../../' + name, import.meta.url), 'utf8');
const clean = source('release/ASTRA_2_5_CLEAN_SCHEMA.sql');
const sql32 = source('migrations/0032_astra251.sql');
const sql33 = source('migrations/0033_astra3.sql');
const register = db => db.exec("INSERT INTO astra_users(telegram_id,zodiac) VALUES(12,'aries')");
const fingerprint = n => n.toString(16).padStart(64, '0');
const quote = async (s, kind, n = 0, opts = {}) => s.quote(await s.begin(kind, { answers: [1,2,3] }),
  { fingerprint: fingerprint(n), text: 'Текст №' + n, ...opts });
const confirm = (s, q) => s.confirm(q.id, q.version);

async function fixture(t, { balance = 100, fk = true, file = ':memory:' } = {}) {
  const db = new DatabaseSync(file);
  t.after(() => db.close());
  db.exec('PRAGMA foreign_keys=' + (fk ? 'ON' : 'OFF'));
  db.exec(clean);
  db.exec(sql32);
  register(db);
  db.exec("INSERT INTO astra_users(telegram_id,zodiac) VALUES (13,'leo'),(14,NULL)");
  db.prepare('UPDATE astra_users SET balance=? WHERE telegram_id=12').run(balance);
  db.prepare("INSERT INTO astra_wallet_ledger(idempotency_key,telegram_id,delta,reason) VALUES('test-credit',12,?,'test')").run(balance);
  db.exec(sql33);
  let nextUpdate = 0;
  const env = { DB: adapter25(db), ASTRA_BONUS_FENCE_KEY: 'FAKE_TEST_ONLY_BONUS_FENCE_0000000000',
    v3Clock: { get updateId() { return ++nextUpdate; } },
    [Symbol.for('astra251.storage-admission')]: async (reserve,cap) => {
      if (reserve !== 65536 || cap !== 350000000) throw Error('UNEXPECTED_ADMISSION');
    } };
  const owner = await store3(env, 12);
  const other = await store3(env, 13);
  const one = (query, ...args) => db.prepare(query).get(...args);
  const wallet = () => {
    const row = one(`SELECT u.balance,sum(l.delta) AS total FROM astra_users u
      JOIN astra_wallet_ledger l USING(telegram_id) WHERE u.telegram_id=12 GROUP BY u.telegram_id`);
    assert.equal(row.balance, row.total);
    return row.balance;
  };
  const clock = () => {
    let now = Math.floor(Date.now()/1000);
    db.function('unixepoch', () => now);
    return seconds => { now += seconds; };
  };
  const enableFence = async () => {
    env.ASTRA_BONUS_FENCE_NOTICE_ACK = 'APPROVED_BONUS_FENCE_30_DAYS';
    await configureFence26(env);
    await approveFenceNotice26(env, 'bonus-fence-30d-v1', env.ASTRA_BONUS_FENCE_NOTICE_ACK);
  };
  return { db, env, owner, other, one, wallet, enableFence, clock };
}

test('0033 refuses an empty or repeated migration before mutation, keeps the old profile and balance', async t => {
  const empty = new DatabaseSync(':memory:');
  assert.throws(() => empty.exec(sql33));
  assert.equal(empty.prepare('SELECT count(*) n FROM sqlite_master').get().n, 0);
  empty.close();
  const { db, env, owner, wallet } = await fixture(t);
  assert.throws(() => db.exec(sql33));
  assert.equal(wallet(), 100);
  assert.equal(owner.sign, 'aries');
  assert.equal(owner.zone, 'Europe/Moscow');
  assert.equal(await store3(env, 14), null);
  assert.equal(await store3(env, '12'), null);
  assert.equal(await store3(env, -1), null);
  assert.deepEqual(db.prepare('PRAGMA foreign_key_check').all(), []);
});

test('one 30-minute questionnaire, ownership and compare-and-swap per answer, seal drops raw input', async t => {
  const { owner: s, other, db, one } = await fixture(t);
  const a = await s.begin('portrait');
  assert.match(a.id, /^[a-f0-9]{24}$/);
  assert.equal(await other.draft(a.id), null);
  assert.equal(await other.edit(a, { answers: [] }), null);
  const changes = await Promise.all([s.edit(a, [0]), s.edit(a, [1])]);
  assert.equal(changes.filter(Boolean).length, 1);
  const b = await s.draft();
  assert.equal(b.version, 1);
  assert.equal(await s.quote(a, { text: 'старое', fingerprint: fingerprint(1) }), null);
  const q = await s.quote(b, { text: 'образ', fingerprint: fingerprint(2) });
  assert.equal(q.sealed, true);
  assert.equal(q.version, 2);
  assert.equal(q.price, 0);
  assert.equal(one('SELECT data FROM astra3_drafts').data, '{}');
  assert.throws(() => db.exec('UPDATE astra3_drafts SET price=55'), /ASTRA3_STALE/);
  assert.equal(await s.edit(q, [5]), null);
  assert.equal((await s.confirm(a.id, 1)).status, 'stale');
  assert.equal((await confirm(other, q)).status, 'stale');
  const result = (await confirm(s, q)).result;
  assert.equal((await other.result(result.id)), null);
  assert.equal((await other.results()).length, 0);
  assert.equal((await s.achievements()).portrait, true);
  assert.equal((await s.result(result.id)).text, 'образ');
});

test('cancel, replacement, expiry and profile sign changes invalidate confirmations', async t => {
  const { db, env, owner: s, other, wallet, clock } = await fixture(t);
  const advance = clock();
  const a = await quote(s, 'pair');
  assert.equal(await other.cancel(a.id), false);
  assert.equal(await s.cancel(a.id), true);
  assert.equal((await confirm(s, a)).status, 'stale');
  const b = await quote(s, 'pair');
  const c = await quote(s, 'pair');
  assert.equal((await confirm(s, b)).status, 'stale');
  advance(1800);
  assert.equal(await s.draft(), null);
  assert.equal((await confirm(s, c)).status, 'stale');
  await cleanup3(env);
  const d = await quote(s, 'pair');
  db.exec("UPDATE astra_users SET zodiac='leo' WHERE telegram_id=12");
  assert.equal((await confirm(s, d)).status, 'stale');
  assert.equal(wallet(), 100);
});

test('20 concurrent callbacks and same-input repurchase return one frozen paid result', async t => {
  const { owner: s, wallet, one } = await fixture(t);
  const q = await quote(s, 'portrait', 2, { extended: true });
  assert.equal(q.price, 12);
  const responses = await Promise.all(Array.from({length:20}, () => confirm(s, q)));
  assert.equal(responses.filter(r => r.status === 'ok').length, 1);
  assert.ok(responses.every(r => r.result.id === q.id));
  const repeat = await quote(s, 'portrait', 2, { extended: true, text: 'нельзя заменить' });
  assert.equal(repeat.price, 0);
  const read = await confirm(s, repeat);
  assert.equal(read.status, 'repeat');
  assert.equal(read.result.text, 'Текст №2');
  assert.equal(await s.draft(), null);
  const later = await s.begin('pair');
  assert.equal((await confirm(s, repeat)).result.id, q.id);
  assert.equal((await s.draft()).id, later.id);
  assert.equal(one("SELECT count(*) n FROM astra_wallet_ledger WHERE reason='v3:portrait'").n, 1);
  assert.equal(wallet(), 88);
});

test('D1 growth admission is mandatory, SQL rechecks the soft cap, old receipts remain readable', async t => {
  const { owner: s, env, db, wallet } = await fixture(t);
  const first = await quote(s, 'pair', 1);
  await confirm(s, first);
  const second = await quote(s, 'pair', 2);
  db.exec('UPDATE astra_storage251 SET overhead_bytes=350000000 WHERE singleton=1');
  assert.equal((await confirm(s, second)).status, 'storage');
  assert.equal((await s.draft()).id, second.id);
  delete env[Symbol.for('astra251.storage-admission')];
  assert.equal(await s.begin('portrait'), null);
  assert.equal((await confirm(s, second)).status, 'storage');
  assert.equal((await confirm(s, first)).result.text, 'Текст №1');
  assert.equal((await s.results()).length, 1);
  assert.equal(wallet(), 86);
});

test('native storage gate rejects missing or full D1 metadata before writing, and admits a measured profile', async t => {
  const { env, db, one } = await fixture(t);
  const clocked = async size => {
    const DB = { prepare(query) {
      const statement = env.DB.prepare(query);
      if (query.includes('SELECT used_bytes,overhead_bytes FROM astra_storage251')) {
        const read = statement.all.bind(statement);
        statement.all = async () => ({ ...await read(), meta: { size_after: size } });
      }
      return statement;
    } };
    return store3(scope251({ ...env, DB }), 12);
  };
  assert.equal(await (await clocked(undefined)).begin('pair'), null);
  assert.equal(await (await clocked(350000000)).begin('pair'), null);
  assert.equal(one('SELECT count(*) n FROM astra3_drafts').n, 0);
  const owner = await clocked(2000000);
  const q = await quote(owner,'pair',1);
  assert.equal(one('SELECT overhead_bytes FROM astra_storage251').overhead_bytes, 2000000);
  assert.equal((await confirm(await clocked(350000000), q)).status,'storage');
  assert.equal((await confirm(owner, q)).status,'ok');
  db.exec('DELETE FROM astra_users WHERE telegram_id=12');
  assert.equal(one('SELECT overhead_bytes FROM astra_storage251').overhead_bytes, 2000000);
});

test('independent SQLite writers race the same confirmation without a JS lock', { timeout: 45000 }, async t => {
  const dir = mkdtempSync(join(tmpdir(), 'astra3-race-'));
  const file = join(dir, 'race.sqlite');
  const workers = [];
  const { owner: s, wallet, db } = await fixture(t, { balance: 14, file });
  t.after(async () => {
    await Promise.all(workers.map(w => w.terminate()));
    rmSync(dir, { recursive: true, force: true, maxRetries: 3 });
  });
  db.exec('PRAGMA journal_mode=WAL');
  const { id, version } = await quote(s, 'pair');
  await Promise.all(Array.from({ length: 4 }, async () => {
    const w = new Worker(new URL('store-race.mjs', import.meta.url), { workerData: { id, version, file } });
    workers.push(w);
    assert.deepEqual(await once(w,'message'), ['ready']);
  }));
  const replies = await Promise.all(workers.map(async w => {
    const response = once(w,'message');
    w.postMessage('go');
    return (await response)[0];
  }));
  assert.equal(replies.filter(r => r.status === 'ok').length, 1);
  assert.equal(replies.filter(r => r.status === 'repeat').length, 3);
  assert.equal(wallet(), 0);
});

test('pair upgrade costs 8 after 14, advanced-to-basic is free, archive by explicit choice only', async t => {
  const { owner: s, other, wallet } = await fixture(t);
  const a = await quote(s, 'pair', 1);
  assert.equal(a.price, 14);
  assert.equal((await confirm(s, a)).result.saved, false);
  assert.equal(await other.save(a.id), false);
  assert.equal(await s.save(a.id), true);
  assert.equal((await s.result(a.id)).saved, true);
  const b = await quote(s, 'pair', 1, { extended: true, save: true });
  assert.equal(b.price, 8);
  assert.equal((await confirm(s, b)).result.saved, true);
  const c = await quote(s, 'pair', 2, { extended: true });
  assert.equal(c.price, 22);
  await confirm(s, c);
  const d = await quote(s, 'pair', 2);
  assert.equal(d.price, 0);
  await confirm(s, d);
  assert.equal(wallet(), 56);
  assert.equal((await s.results(2, 1)).length, 2);
});

test('expired pair is unreadable before cleanup, can only be restored by resupplying matching inputs', async t => {
  const { owner: s, env, wallet, one, clock } = await fixture(t);
  const advance = clock();
  const a = await quote(s, 'pair', 1);
  await confirm(s, a);
  await s.begin('pair', [1,2]);
  advance(86400);
  assert.equal(await s.result(a.id), null);
  assert.equal(await s.save(a.id), false);
  assert.equal((await confirm(s, a)).status, 'stale');
  await cleanup3(env);
  assert.equal(one('SELECT count(*) n FROM astra3_drafts').n, 0);
  assert.equal(one('SELECT snapshot FROM astra3_results').snapshot, null);
  const b = await quote(s, 'pair', 1);
  assert.equal(b.price, 0);
  const restored = await confirm(s, b);
  assert.equal(restored.result.id, a.id);
  assert.equal(restored.result.text, 'Текст №1');
  assert.equal(wallet(), 86);
});

test('one free correction per paid natal result within 24h, no correction chaining or late repricing', async t => {
  const { owner: s, other, clock, wallet } = await fixture(t, { balance: 110 });
  const advance = clock();
  const original = await quote(s, 'natal', 1);
  assert.equal(original.price, 55);
  await confirm(s, original);
  assert.equal(await quote(other, 'natal', 2, { correctionOf: original.id }), null);
  const correction = await quote(s, 'natal', 2, { correctionOf: original.id });
  assert.equal(correction.price, 0);
  assert.equal((await s.result(original.id)).corrected, false);
  assert.equal((await confirm(s, correction)).result.correctionOf, original.id);
  assert.equal((await s.result(original.id)).corrected, true);
  assert.equal(await quote(s, 'natal', 3, { correctionOf: original.id }), null);
  assert.equal(await quote(s, 'natal', 3, { correctionOf: correction.id }), null);
  const same = await quote(s, 'natal', 1);
  assert.equal(same.price, 0);
  const repeated = (await confirm(s, same)).result;
  assert.equal(repeated.id, original.id);
  assert.equal(repeated.corrected, true);
  assert.equal(wallet(), 55);
  const next = await quote(s, 'natal', 4);
  await confirm(s, next);
  advance(86399);
  const delayed = await quote(s, 'natal', 5, { correctionOf: next.id });
  advance(1);
  assert.equal((await confirm(s, delayed)).status, 'stale');
  assert.equal(await quote(s, 'natal', 6, { correctionOf: next.id }), null);
  assert.equal(wallet(), 0);
});

test('first confirmed result pins the key; rotating the bonus key cannot re-price an existing result', async t => {
  const { env, owner: s, db, wallet } = await fixture(t);
  const data = [s.generation, 'pair', null, [0,1]];
  const originalKey = env.ASTRA_BONUS_FENCE_KEY;
  assert.equal(await resultKeyStatus(env), 'unbound');
  const a = await quote(s,'pair',1,{ fingerprint: await digest(env,data) });
  assert.equal(await resultKeyStatus(env), 'unbound');
  assert.equal((await confirm(s,a)).status, 'ok');
  assert.equal(await resultKeyStatus(env), 'ready');
  const b = await quote(s,'pair',2);
  env.ASTRA_BONUS_FENCE_KEY = 'DIFFERENT_SYNTHETIC_BONUS_KEY_123456';
  assert.equal(await resultKeyStatus(env), 'changed');
  assert.equal((await confirm(s,b)).status,'stale');
  assert.equal(await quote(s, 'pair',1,{ fingerprint: await digest(env,data) }), null);
  assert.equal((await s.result(a.id)).text,'Текст №1');
  env.ASTRA_RESULT_KEY = originalKey;
  assert.equal(await resultKeyStatus(env),'ready');
  const c = await quote(s,'pair',3,{ fingerprint: await digest(env,data) });
  assert.equal(c.price, 0);
  assert.equal((await confirm(s,c)).result.id, a.id);
  assert.equal(wallet(), 86);
  env.ASTRA_RESULT_KEY = '';
  assert.equal(await resultKeyStatus(env),'unavailable');
  await assert.rejects(digest(env, data), /KEY_UNAVAILABLE/);
  env.ASTRA_RESULT_KEY = originalKey;
  db.exec('DELETE FROM astra_users');
  assert.equal(await resultKeyStatus(env),'ready');
  assert.throws(() => db.exec('DELETE FROM astra3_result_key'), /KEY_PINNED/);
  assert.throws(() => db.exec('UPDATE astra3_result_key SET tag=lower(hex(randomblob(32)))'), /KEY_PINNED/);
  assert.throws(() => db.exec('INSERT OR REPLACE INTO astra3_result_key VALUES(1,lower(hex(randomblob(32))))'), /KEY_PINNED/);
});

test('stale deployment cannot install a different key with a previously sealed quote', async t => {
  const { env, owner: s, other, wallet } = await fixture(t);
  const originalKey = env.ASTRA_BONUS_FENCE_KEY;
  const a = await quote(s,'pair',1);
  env.ASTRA_RESULT_KEY = 'DIFFERENT_SYNTHETIC_RESULT_KEY_123456';
  const b = await quote(other,'portrait',2);
  assert.equal((await confirm(other,b)).status,'ok');
  env.ASTRA_RESULT_KEY = originalKey;
  assert.equal((await confirm(s,a)).status,'stale');
  assert.equal(wallet(), 100);
});

test('ledger failure rolls back debit and preserves the unconsumed quote', async t => {
  const { owner: s, db, wallet } = await fixture(t);
  const q = await quote(s, 'pair');
  db.exec(`CREATE TRIGGER injected BEFORE INSERT ON astra_wallet_ledger WHEN NEW.reason='v3:pair'
    BEGIN SELECT RAISE(ABORT,'FAULT'); END;`);
  await assert.rejects(confirm(s, q), /FAULT/);
  assert.equal(wallet(), 100);
  assert.equal(await s.result(q.id), null);
  assert.equal((await s.draft()).id, q.id);
  db.exec('DROP TRIGGER injected');
  assert.equal((await confirm(s, q)).status, 'ok');
  assert.equal(wallet(), 86);
  assert.throws(() => db.exec("UPDATE astra_wallet_ledger SET delta=50 WHERE reason='v3:pair'"), /ASTRA3_IMMUTABLE/);
  assert.throws(() => db.exec("DELETE FROM astra_wallet_ledger WHERE reason='v3:pair'"), /ASTRA3_RECEIPT_REQUIRED/);
  assert.throws(() => db.exec("UPDATE astra3_results SET snapshot='new'"), /ASTRA3_IMMUTABLE/);
  assert.throws(() => db.exec('DELETE FROM astra3_results'), /ASTRA3_RECEIPT_REQUIRED/);
  assert.throws(() => db.exec("INSERT INTO astra_wallet_ledger(idempotency_key,telegram_id,delta,reason) VALUES('v3:buy:forged',12,12,'v3:orbit')"), /ASTRA3_LEDGER/);
});

test('funds, refund debt and invalid discounts are checked inside SQL', async t => {
  const { owner: s, env, db, wallet } = await fixture(t, { balance: 14 });
  const q = await quote(s, 'pair', 1, { extended: true });
  assert.equal((await confirm(s, q)).status, 'funds');
  const a = await s.begin('pair');
  db.prepare(`UPDATE astra3_drafts SET sealed=1,price=8,version=1,extended=1,snapshot='bad',fingerprint=lower(hex(randomblob(32))),key_tag=?`).run(await resultKeyTag(env));
  assert.equal((await s.confirm(a.id, 1)).status, 'stale');
  db.exec('INSERT INTO astra_refund_accounts(payer_id,debt) VALUES(12,30)');
  assert.equal((await confirm(s, await quote(s, 'pair', 2))).status, 'funds');
  assert.equal(wallet(), 14);
});

test('secret grants use the 30-day fence, are atomic and settle refund debt first', async t => {
  const { owner: s, env, db, wallet, one, enableFence } = await fixture(t, { balance: 0 });
  assert.equal(await s.secret('orbit'), false);
  await enableFence();
  db.exec('INSERT INTO astra_refund_accounts(payer_id,debt) VALUES(12,6)');
  const claimed = await Promise.all(Array.from({length:8}, () => s.secret('meridian')));
  assert.equal(claimed.filter(Boolean).length, 1);
  assert.equal(one('SELECT debt FROM astra_refund_accounts').debt, 0);
  assert.equal(wallet(), 4);
  assert.equal(await s.secret('orbit'), true);
  assert.equal(await s.secret('orbit'), false);
  assert.equal(await s.secret('arbitrary'), false);
  assert.equal(wallet(), 6);
  assert.deepEqual((await s.achievements()).secrets, ['orbit','meridian']);
  db.exec('DELETE FROM astra_users WHERE telegram_id=12');
  register(db);
  const again = await store3(env, 12);
  assert.equal(await again.secret('meridian'), false);
  assert.equal(await again.secret('orbit'), false);
  assert.equal(wallet(), 0);
});

test('existing GPT6 discovery shares neither the award nor a fence reference with the 3.0 secrets', async t => {
  const { owner: s, env, wallet, one, enableFence } = await fixture(t, { balance: 0 });
  await enableFence();
  await s.secret('orbit');
  await bonusCommand26(env, 12, 'gpt6');
  await bonusCommand26(env, 12, 'gpt6');
  assert.equal(one("SELECT count(*) n FROM astra_bonus_awards26 WHERE kind='gpt6'").n, 1);
  assert.equal(one("SELECT count(*) n FROM astra_shell_rewards WHERE code='gpt6'").n, 1);
  assert.equal(await s.secret('meridian'), true);
  assert.deepEqual((await s.achievements()).secrets, ['gpt6','orbit','meridian']);
  assert.equal(wallet(), 17);
});

test('seven distinct days, stable rarity per day, archive excludes ordinary cards, zone cooldown', async t => {
  const { owner: s, env, db, clock } = await fixture(t);
  const advance = clock();
  assert.equal(await s.setZone('+04:00'), false);
  assert.equal(await s.setZone('No/Such_City'), false);
  assert.equal(await s.setZone('Europe/Berlin'), true);
  assert.equal(await s.setZone('Asia/Tokyo'), false);
  advance(7 * 86400);
  assert.equal(await s.setZone('Asia/Tokyo'), true);
  assert.equal((await store3(env, 12)).zone, 'Asia/Tokyo');
  const card = { rarity: 'common', quote: '№1' };
  assert.deepEqual(await s.card('2026-10-01', card), card);
  assert.deepEqual(await s.card('2026-10-01', { rarity: 'rare' }), card);
  await s.card('2026-10-02', { rarity: 'special' });
  assert.deepEqual(await s.cards(), [{ day: '2026-10-02', rarity: 'special' }]);
  for (let n = 1; n <= 7; n++) db.prepare("INSERT INTO astra_activity_days(telegram_id,day,source) VALUES(12,?,'message')").run('2026-10-0' + n);
  assert.deepEqual(await s.achievements(), { tarot:false, portrait:false, seven:true, rare:true, secrets:[], secret:false });
});

test('20 distinct daily results limit both free and paid growth, never blocks replay', async t => {
  const { owner: s, wallet } = await fixture(t);
  for (let n = 0; n < 20; n++) assert.equal((await confirm(s, await quote(s, 'portrait', n))).status, 'ok');
  assert.equal((await confirm(s, await quote(s, 'portrait', 20))).status, 'limit');
  assert.equal((await confirm(s, await quote(s, 'portrait', 10))).status, 'repeat');
  assert.equal(wallet(), 100);
});

for (const fk of [true, false]) test('profile purge and generation isolation, foreign keys ' + fk, async t => {
  const { owner: s, db, env, one, enableFence } = await fixture(t, { fk });
  await enableFence();
  await s.secret('orbit');
  await s.setZone('UTC');
  await s.card('2026-12-01', { rarity: 'rare' });
  const q = await quote(s, 'pair', 1);
  await confirm(s, q);
  const draft = await quote(s, 'portrait', 1);
  db.exec('DELETE FROM astra_users WHERE telegram_id=12');
  const tables = ['zones','results','drafts','cards','secrets'];
  for (const table of tables) assert.equal(one('SELECT count(*) n FROM astra3_' + table).n, 0);
  register(db);
  const again = await store3(env, 12);
  assert.notEqual(again.generation, s.generation);
  assert.equal((await confirm(again, draft)).status, 'stale');
  assert.equal((await confirm(again, q)).status, 'stale');
  assert.equal(await again.result(q.id), null);
  await assert.rejects(s.begin('pair'), /ASTRA3_STALE/);
  assert.deepEqual(await again.results(), []);
});
