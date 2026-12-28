import assert from 'node:assert/strict';
import test from 'node:test';
import { readFileSync } from 'node:fs';
import { DatabaseSync } from 'node:sqlite';
import { integrity3, statementBudget3 } from '../../scripts/check-3.mjs';
import { splitSQL30 } from '../../scripts/lib/sql30-bounds.mjs';
import { adapter25 } from '../../scripts/lib/astra25-synthetic.mjs';
import { configureFence26, approveFenceNotice26 } from '../../src/task01/bonus.mjs';
import { store3 } from '../../src/v3/store.mjs';

const read = path => readFileSync(new URL('../../' + path, import.meta.url), 'utf8');
const audit = read('scripts/check_integrity_astra3.sql');
const migration = read('migrations/0033_astra3.sql');
const statements = splitSQL30(audit);

function inspect(db) {
  const rows = {};
  const before = db.prepare('SELECT total_changes() n').get().n;
  db.exec('PRAGMA query_only=ON');
  try {
    for (const statement of statements) {
      const all = db.prepare(statement).all();
      assert.equal(all.length, 1);
      const [row] = all;
      assert.deepEqual(Object.keys(row), ['check_name','violations']);
      assert.match(row.check_name, /^[a-z0-9_/]+$/);
      assert.equal(Object.hasOwn(rows, row.check_name), false);
      assert.ok(Number.isSafeInteger(row.violations) && row.violations >= 0);
      rows[row.check_name] = row.violations;
    }
  } finally {
    db.exec('PRAGMA query_only=OFF');
  }
  assert.equal(db.prepare('SELECT total_changes() n').get().n, before);
  return rows;
}

async function populated(t) {
  const db = new DatabaseSync(':memory:');
  t.after(() => db.close());
  db.exec('PRAGMA foreign_keys=ON');
  db.exec(read('release/ASTRA_2_5_CLEAN_SCHEMA.sql'));
  db.exec(read('migrations/0032_astra251.sql'));
  db.exec(migration);
  db.exec(`INSERT INTO astra_users(telegram_id,zodiac) VALUES(12,'aries');
    UPDATE astra_users SET balance=200 WHERE telegram_id=12;
    INSERT INTO astra_wallet_ledger(idempotency_key,telegram_id,delta,reason) VALUES('seed',12,200,'test');`);
  let nextUpdate = 0;
  const env = {
    v3Clock: { get updateId() { return ++nextUpdate; } },
    DB: adapter25(db), ASTRA_BONUS_FENCE_KEY:'SYNTHETIC_AUDIT_FIXTURE_ONLY_00000000000',
    ASTRA_BONUS_FENCE_NOTICE_ACK:'APPROVED_BONUS_FENCE_30_DAYS',
    [Symbol.for('astra251.storage-admission')]: async () => {}
  };
  await configureFence26(env);
  await approveFenceNotice26(env, 'bonus-fence-30d-v1', env.ASTRA_BONUS_FENCE_NOTICE_ACK);
  const user = await store3(env,12);
  const buy = async (kind, n, options = {}) => {
    const draft = await user.begin(kind);
    const quote = await user.quote(draft, { text: 'Тестовый материал', fingerprint: String(n).padStart(64,'0'), ...options });
    const {result} = await user.confirm(quote.id, quote.version);
    assert.ok(result);
    return result;
  };
  await buy('portrait',1, {extended:true});
  await buy('portrait',1, {extended:true});
  await buy('pair',2);
  await buy('pair',2, {extended:true,save:true});
  await buy('pair',3, {extended:true});
  await buy('pair',3);
  const natal = await buy('natal',4);
  await buy('natal',5,{correctionOf:natal.id});
  assert.ok(await user.secret('orbit'));
  assert.ok(await user.setZone('Europe/Berlin'));
  await user.card('2025-01-01',{rarity:'rare'});
  await user.begin('portrait');
  return db;
}

test('generated aggregate SQL is reproducible and every D1 statement fits 100000 UTF-8 bytes', () => {
  assert.equal(integrity3(), audit);
  for (const script of [audit,migration]) {
    const budget = statementBudget3(script);
    assert.equal(budget.max_statement_bytes, Math.max(...splitSQL30(script).map(s => Buffer.byteLength(s))));
    assert.ok(budget.max_statement_bytes <= 100000);
  }
  assert.throws(() => statementBudget3("SELECT '" + 'я'.repeat(50000) + "';"), /BUDGET/);
});

test('read-only audit returns aggregate zeros for populated 3.0 data and after profile erasure', async t => {
  const db = await populated(t);
  const clean = () => Object.entries(inspect(db)).filter(([,n]) => n !== 0);
  assert.deepEqual(clean(), []);
  db.exec('DELETE FROM astra_users WHERE telegram_id=12');
  assert.deepEqual(clean(), []);
});

test('audit detects a same-name DDL replacement, missing credit and debit, and an orphan entry even at equal balance', async t => {
  const db = await populated(t);
  // Fault injection in an ephemeral in-memory database only.
  db.exec(`DROP TRIGGER astra3_ledger_keep;
    CREATE TRIGGER astra3_ledger_keep BEFORE DELETE ON astra_wallet_ledger BEGIN SELECT 1; END;
    DELETE FROM astra_wallet_ledger WHERE reason IN ('v3:portrait','v3:orbit');
    DROP TRIGGER astra3_ledger_guard;
    CREATE TRIGGER astra3_ledger_guard BEFORE INSERT ON astra_wallet_ledger BEGIN SELECT 1; END;
    INSERT INTO astra_wallet_ledger(idempotency_key,telegram_id,delta,reason) VALUES('v3:buy:missing',12,-10,'v3:pair');`);
  const rows = inspect(db);
  assert.equal(rows['schema3/count'],0);
  assert.equal(Object.keys(rows).filter(k => k.startsWith('schema3/ddl/')).reduce((n,k) => n + rows[k],0),2);
  assert.equal(rows['wallet/balance'],0);
  assert.equal(rows['v3/missing_debits'],1);
  assert.equal(rows['v3/missing_grants'],1);
  assert.equal(rows['v3/unexpected_ledger'],1);
});

test('audit detects missing key pin, profile leakage, invalid correction, and inconsistent price', async t => {
  const db = await populated(t);
  db.exec(`DROP TRIGGER astra3_key_keep;
    DELETE FROM astra3_result_key;
    DROP TRIGGER astra3_result_update;
    UPDATE astra3_results SET correction_of='missing' WHERE correction_of IS NOT NULL;
    UPDATE astra3_results SET price=12 WHERE price=8;
    DROP TRIGGER astra3_card_update;
    UPDATE astra3_cards SET generation='other';`);
  const rows = inspect(db);
  assert.equal(rows['schema3/count'],3);
  assert.equal(rows['v3/missing_key_pin'],1);
  assert.equal(rows['v3/orphan_cards'],1);
  assert.equal(rows['v3/invalid_price'],2);
  assert.equal(rows['v3/pair_total'],1);
});
