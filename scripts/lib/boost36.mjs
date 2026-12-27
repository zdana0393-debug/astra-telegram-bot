import {boostSchedule35} from './boost35.mjs';

// The award carries the user's accepted local day. A delayed settlement
// must not change its Thursday–Sunday rate or use the server clock.
// The base from 0026 remains 1 for manual daily and 2 for automatic daily.
export const extra36 = `CASE
 WHEN a.kind IN('legacy_initial','invitee') THEN 1
 WHEN a.kind='initial' THEN 2
 WHEN a.kind IN('first3','weekly') THEN 3
 WHEN a.kind='thirty' THEN 4
 WHEN a.kind='legacy_daily' THEN CASE WHEN strftime('%w',a.day) IN ('0','4','5','6') THEN 2 ELSE 1 END
 WHEN a.kind='daily' AND strftime('%w',a.day) IN ('0','4','5','6') THEN 1
 ELSE 0 END`;

// Use the same indexed award and calculation for the balance, overflow
// check and ledger. No new key namespace, backfill or second charge path.
const credit36 = `(SELECT ${extra36} FROM astra_bonus_awards26 a WHERE a.award_id=NEW.idempotency_key)`;
export const {triggers:boost36,checks:boostChecks36}=boostSchedule35(extra36,credit36,true);
