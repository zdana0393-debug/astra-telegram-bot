// Generate SQL locally. This command never opens a Cloudflare connection.
import { readFileSync, writeFileSync } from 'node:fs';
import { fileURLToPath } from 'node:url';
import { schema251, integrity251 } from './build-astra251-schema.mjs';
import { schema3,appTables3 } from './build-3.mjs';
import { splitSQL30 } from './lib/sql30-bounds.mjs';
import {schema34} from './lib/schema34.mjs';

const target = new URL('check_integrity_astra3.sql', import.meta.url);
const migration = new URL('../migrations/0033_astra3.sql', import.meta.url);
const count = (name, from) => `SELECT 'v3/` + name + `' AS check_name, count(*) AS violations FROM ` + from;
const checks = [
  // Preserve the 2.5.1 financial checks and check the 3.0 ledger in BOTH
  // directions. Matching totals alone can conceal two offsetting errors.
  count('missing_debits', `astra3_results r WHERE r.price>0 AND NOT EXISTS(
    SELECT 1 FROM astra_wallet_ledger l WHERE l.idempotency_key='v3:buy:'||r.id
      AND l.telegram_id=r.telegram_id AND l.delta=-r.price AND l.reason='v3:'||r.kind AND l.operation_id IS NULL)`),
  count('missing_grants', `astra3_secrets s WHERE NOT EXISTS(
    SELECT 1 FROM astra_wallet_ledger l WHERE l.idempotency_key='v3:secret:'||s.generation||':'||s.code
      AND l.telegram_id=s.telegram_id AND l.delta=s.amount AND l.reason='v3:'||s.code AND l.operation_id IS NULL)`),
  count('unexpected_ledger', `astra_wallet_ledger l WHERE (l.idempotency_key LIKE 'v3:%' OR l.reason LIKE 'v3:%')
    AND (l.operation_id IS NOT NULL OR (
     NOT EXISTS(SELECT 1 FROM astra3_results r WHERE r.id=substr(l.idempotency_key,8) AND l.idempotency_key='v3:buy:'||r.id
       AND r.telegram_id=l.telegram_id AND r.price>0 AND l.delta=-r.price AND l.reason='v3:'||r.kind)
     AND NOT EXISTS(SELECT 1 FROM astra3_secrets s WHERE s.telegram_id=l.telegram_id
       AND l.idempotency_key='v3:secret:'||s.generation||':'||s.code AND l.delta=s.amount AND l.reason='v3:'||s.code)))`),
  ...['results','drafts','zones','cards','secrets'].map(table =>
    count('orphan_' + table, 'astra3_' + table + ` a WHERE NOT EXISTS(
      SELECT 1 FROM astra_user_policy p JOIN astra_users u USING(telegram_id)
      WHERE p.telegram_id=a.telegram_id AND p.generation=a.generation)`)),
  count('unredacted_answers', `astra3_drafts WHERE sealed=1 AND data<>'{}'`),
  count('forecast_archive', `astra_forecast_unlocks f WHERE CASE
    WHEN NOT json_valid(f.source_tags) THEN 1
    WHEN json_extract(f.source_tags,'$.astra3.version')=1 AND json_extract(f.source_tags,'$.astra3.card.rarity') IN('rare','special')
    THEN NOT EXISTS(SELECT 1 FROM astra3_cards c WHERE c.telegram_id=f.telegram_id AND c.day=f.day
      AND c.card=json_extract(f.source_tags,'$.astra3.card')) ELSE 0 END`),
  `SELECT 'v3/missing_key_pin' AS check_name,
    (EXISTS(SELECT 1 FROM astra3_results) AND NOT EXISTS(SELECT 1 FROM astra3_result_key
      WHERE singleton=1 AND length(tag)=64 AND tag NOT GLOB '*[^a-f0-9]*')) AS violations`,
  count('invalid_receipt', `astra3_results WHERE length(id)<>24 OR id GLOB '*[^a-f0-9]*'
    OR length(fingerprint)<>64 OR fingerprint GLOB '*[^a-f0-9]*'
    OR (replay_id IS NULL)<>(replay_version IS NULL)
    OR (replay_id IS NOT NULL AND (length(replay_id)<>24 OR replay_id GLOB '*[^a-f0-9]*' OR replay_version NOT BETWEEN 1 AND 64))
    OR version NOT BETWEEN 1 AND 64 OR extended NOT IN(0,1) OR typeof(price)<>'integer'`),
  count('invalid_storage', `astra3_results WHERE NOT (
    (saved=1 AND expires_at=0 AND snapshot IS NOT NULL)
    OR (saved=0 AND kind='pair' AND expires_at>created_at AND (snapshot IS NOT NULL OR expires_at<=unixepoch())))
    OR (snapshot IS NOT NULL AND (typeof(snapshot)<>'text' OR length(snapshot) NOT BETWEEN 1 AND 4000
      OR length(CAST(snapshot AS BLOB))>16000 OR instr(snapshot,char(0))<>0))`),
  count('invalid_price', `astra3_results r WHERE NOT (
    (r.kind='portrait' AND r.price=12*r.extended AND r.correction_of IS NULL)
    OR (r.kind='natal' AND r.extended=0 AND ((r.price=55 AND r.correction_of IS NULL)
      OR (r.price=0 AND EXISTS(SELECT 1 FROM astra3_results orig WHERE orig.id=r.correction_of
        AND orig.generation=r.generation AND orig.kind='natal' AND orig.price=55 AND orig.fingerprint<>r.fingerprint
        AND orig.created_at<=r.created_at AND r.created_at<orig.created_at+86400))))
    OR (r.kind='pair' AND r.correction_of IS NULL AND (
      (r.extended=0 AND r.price=14) OR (r.extended=1 AND r.price=22)
      OR EXISTS(SELECT 1 FROM astra3_results prior WHERE prior.generation=r.generation
        AND prior.kind='pair' AND prior.fingerprint=r.fingerprint AND prior.created_at<=r.created_at
        AND ((r.extended=1 AND r.price=8 AND prior.extended=0 AND prior.price=14)
          OR (r.extended=0 AND r.price=0 AND prior.extended=1 AND prior.price=22))))))`),
  count('pair_total', `(SELECT generation,fingerprint FROM astra3_results WHERE kind='pair'
    GROUP BY generation,fingerprint HAVING sum(price)<>CASE WHEN max(extended)=1 THEN 22 ELSE 14 END)`)
];

export function statementBudget3(sql) {
  const statements = splitSQL30(sql);
  const maxBytes = Math.max(...statements.map(s => Buffer.byteLength(s, 'utf8')));
  if (!statements.length || maxBytes > 100000) throw Error('ASTRA3_D1_STATEMENT_BUDGET');
  return { statements: statements.length, max_statement_bytes: maxBytes };
}

export function integrity3(vault=false,objects=null) {
  const baseline = schema251();
  const { full } = schema3();
  let n = 0;
  const core = integrity251({ ...baseline, objects: objects??(vault?schema34(full):full) })
    .replace("name<>'_cf_KV'",appTables3)
    .replace("SELECT 'schema251/count' check_name", "SELECT 'schema3/count' check_name")
    .replaceAll("SELECT 'schema251/ddl' check_name", () => "SELECT 'schema3/ddl/" + (++n) + "' check_name");
  let sql = core + checks.map(item => item + ';\n').join('');
  if(vault)sql=sql.replace('length(snapshot) NOT BETWEEN 1 AND 4000','snapshot NOT GLOB \'enc1.*\' OR length(snapshot) NOT BETWEEN 43 AND 24000')
    .replace('length(CAST(snapshot AS BLOB))>16000','length(CAST(snapshot AS BLOB))>24000')
    +"SELECT 'v3/vault' check_name, (NOT EXISTS(SELECT 1 FROM astra3_vault WHERE singleton=1)) + (SELECT count(*) FROM astra_users WHERE zodiac IS NOT NULL AND (length(zodiac)<>64 OR zodiac NOT GLOB 'enc1.*')) + (SELECT count(*) FROM astra_broadcast_outbox03 WHERE sign NOT GLOB 'enc1.*') violations;\n";
  statementBudget3(sql);
  return sql;
}

if (process.argv[1] === fileURLToPath(import.meta.url)) {
  const sql = integrity3();
  const report = { audit: statementBudget3(sql), migration: statementBudget3(readFileSync(migration,'utf8')) };
  writeFileSync(target, sql);
  writeFileSync(new URL('check_integrity_astra34.sql',import.meta.url),integrity3(true));
  console.log(JSON.stringify({ ...report, remote_sql: false }));
}
