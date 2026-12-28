// Supplemental awards only. The 0026 guards, amounts, HMAC rights, FK
// cascades and the immutable award history remain authoritative.
const extra35 = `CASE
 WHEN a.kind IN('legacy_initial','legacy_daily','initial','first3','weekly','invitee') THEN 1
 WHEN a.kind='daily' AND strftime('%w',a.day) IN ('0','6') THEN 1
 WHEN a.kind='thirty' THEN 2 ELSE 0 END`;
const trigger = (name, clause) => ({type:'trigger',name,sql:'CREATE TRIGGER '+name+' '+clause});
const supplemental = row => `(${row}.idempotency_key GLOB 'boost35:*' OR ${row}.reason GLOB 'reward:boost35:*')`;
const linked = row => `(${supplemental(row)} OR ${row}.idempotency_key GLOB 'grant26:*')`;
// Keep 0035 byte-identical. Later schedules can reuse the exact posting and
// debt protections. Only the offline audit accepts a historical amount.
export function boostSchedule35(extra,credit,includeOld=false,prior=[]) {
const match = (row,historical=false) => `a.award_id=substr(${row}.idempotency_key,9)
 AND ${row}.idempotency_key='boost35:'||a.award_id AND ${row}.operation_id IS NULL
 AND ${row}.telegram_id=a.telegram_id AND ${row}.reason='reward:boost35:'||a.kind
 AND ${row}.delta>0 AND ${row}.delta${historical ? ` IN(${[extra35,...prior,extra].join(',')})` : '='+extra}
 AND a.award_id='grant26:'||a.generation||':'||a.kind||':'||a.reference
 AND a.subject_generation=a.generation AND a.generation=p.generation`;

const triggers = [
  // The original award trigger has just written the fence and credited
  // the base amount. Post the supplement before the base ledger INSERT
  // completes, so an existing base ledger key can never be topped up.
  // astra_positive_debt sees the extra balance before its positive entry.
  trigger('astra3_boost_post35',`BEFORE INSERT ON astra_wallet_ledger
WHEN NEW.idempotency_key GLOB 'grant26:*' AND EXISTS(
 SELECT 1 FROM astra_bonus_awards26 a WHERE a.award_id=NEW.idempotency_key AND (${extra})>0)
BEGIN
 UPDATE astra_users SET balance=balance+${credit}
 WHERE telegram_id=NEW.telegram_id AND typeof(balance)='integer' AND balance>=NEW.delta
 AND balance<=9007199254740991-${credit}
 AND NEW.operation_id IS NULL AND EXISTS(SELECT 1 FROM astra_bonus_awards26 a
   WHERE a.award_id=NEW.idempotency_key AND a.telegram_id=NEW.telegram_id
   AND NEW.reason='reward:v3:'||a.kind AND NEW.delta=a.amount);
 SELECT CASE WHEN changes()<>1 THEN RAISE(ABORT,'BOOST35_BALANCE') END;
 INSERT INTO astra_wallet_ledger(idempotency_key,telegram_id,delta,reason)
 SELECT 'boost35:'||a.award_id,a.telegram_id,${extra},'reward:boost35:'||a.kind
 FROM astra_bonus_awards26 a WHERE a.award_id=NEW.idempotency_key;
 SELECT CASE WHEN changes()<>1 THEN RAISE(ABORT,'BOOST35_POST') END;
 SELECT CASE WHEN EXISTS(
   SELECT 1 FROM astra_refund_accounts r JOIN astra_user_policy p ON p.telegram_id=r.payer_id
   JOIN astra_wallet_ledger l ON l.idempotency_key='boost35:'||NEW.idempotency_key
   LEFT JOIN astra_debt_repayments d ON d.credit_key=p.generation||':'||l.idempotency_key
   WHERE r.payer_id=NEW.telegram_id AND ((r.debt>0 AND d.amount IS NOT l.delta)
     OR (d.amount IS NOT NULL AND NOT EXISTS(SELECT 1 FROM astra_wallet_ledger debit
       WHERE debit.idempotency_key='debt:'||d.credit_key AND debit.telegram_id=r.payer_id
       AND debit.delta=-d.amount AND debit.reason='refund:repayment' AND debit.operation_id IS NULL))))
 THEN RAISE(ABORT,'BOOST35_REPAYMENT') END;
END`),
  // Reject conflicting keys explicitly. OR IGNORE from the old outer
  // statement can propagate into nested ledger and repayment inserts.
  trigger('astra3_boost_guard35',`BEFORE INSERT ON astra_wallet_ledger WHEN ${supplemental('NEW')}
BEGIN
 SELECT CASE WHEN NOT EXISTS(
 SELECT 1 FROM astra_bonus_awards26 a
 JOIN astra_user_policy p ON p.telegram_id=a.telegram_id
 JOIN astra_bonus_profiles26 b ON b.telegram_id=a.telegram_id AND b.generation=a.generation AND b.seeded=1
 JOIN astra_bonus_aliases26 h ON h.telegram_id=a.telegram_id AND h.key_id=a.key_id
 JOIN astra_bonus_fences26 f ON f.key_id=a.key_id AND f.awarded_at=a.awarded_at
   AND f.subject_hash=CASE a.kind WHEN 'invitee' THEN h.invitee_hash ELSE h.owner_hash END
   AND f.purpose=CASE a.kind WHEN 'legacy_initial' THEN 'initial' WHEN 'legacy_daily' THEN 'daily'
     WHEN 'invitee' THEN 'invitee_welcome' ELSE a.kind END
   AND f.reference=CASE WHEN a.kind IN('daily','legacy_daily','weekly') THEN a.day ELSE 'once' END
 WHERE ${match('NEW')}
 AND NOT EXISTS(SELECT 1 FROM astra_wallet_ledger WHERE idempotency_key IN(
   a.award_id,NEW.idempotency_key,'debt:'||a.generation||':'||a.award_id,'debt:'||a.generation||':'||NEW.idempotency_key))
 AND NOT EXISTS(SELECT 1 FROM astra_debt_repayments WHERE credit_key IN(
   a.generation||':'||a.award_id,a.generation||':'||NEW.idempotency_key)))
 THEN RAISE(ABORT,'BOOST35_SOURCE') END;
END`),
  trigger('astra3_boost_update35',`BEFORE UPDATE ON astra_wallet_ledger
WHEN ${linked('OLD')} OR ${linked('NEW')}
BEGIN SELECT RAISE(ABORT,'BOOST35_IMMUTABLE'); END`),
  trigger('astra3_boost_delete35',`BEFORE DELETE ON astra_wallet_ledger
WHEN ${linked('OLD')} AND EXISTS(SELECT 1 FROM astra_users WHERE telegram_id=OLD.telegram_id)
BEGIN SELECT RAISE(ABORT,'BOOST35_IMMUTABLE'); END`),
  trigger('astra3_boost_award35',`BEFORE DELETE ON astra_bonus_awards26
WHEN EXISTS(SELECT 1 FROM astra_users WHERE telegram_id=OLD.telegram_id)
BEGIN SELECT RAISE(ABORT,'BOOST35_IMMUTABLE'); END`)
];

// Older awards have no supplement. Check the link from every supplement
// to the award and its base entry without requiring retroactive payments.
// Fences expire, and refund records can outlive a deleted profile.
const checks = [
  `SELECT 'v3/boost35_source' AS check_name,count(*) AS violations FROM astra_wallet_ledger l
 WHERE ${supplemental('l')} AND NOT EXISTS(
 SELECT 1 FROM astra_bonus_awards26 a
 JOIN astra_user_policy p ON p.telegram_id=a.telegram_id
 JOIN astra_bonus_profiles26 b ON b.telegram_id=a.telegram_id AND b.generation=a.generation
 JOIN astra_wallet_ledger base ON base.idempotency_key=a.award_id AND base.operation_id IS NULL
   AND base.telegram_id=a.telegram_id AND base.delta=a.amount AND base.reason='reward:v3:'||a.kind
 WHERE ${match('l',includeOld)})`,
  `SELECT 'v3/boost35_repayments' AS check_name,count(*) AS violations FROM astra_debt_repayments d
 JOIN astra_user_policy p ON p.generation=d.generation
 WHERE d.ledger_key GLOB 'boost35:*' AND NOT EXISTS(
 SELECT 1 FROM astra_wallet_ledger l JOIN astra_wallet_ledger r ON r.idempotency_key='debt:'||d.credit_key
 WHERE l.idempotency_key=d.ledger_key AND p.telegram_id=d.payer_id AND l.telegram_id=d.payer_id
 AND d.credit_key=d.generation||':'||d.ledger_key AND d.amount BETWEEN 1 AND l.delta
 AND r.telegram_id=d.payer_id AND r.delta=-d.amount AND r.reason='refund:repayment' AND r.operation_id IS NULL)`
];
return {triggers,checks};
}

export const {triggers:boost35,checks:boostChecks35}=boostSchedule35(
  extra35,"CASE NEW.reason WHEN 'reward:v3:thirty' THEN 2 ELSE 1 END");
