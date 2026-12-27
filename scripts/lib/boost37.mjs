import {boostSchedule35} from './boost35.mjs';
import {extra36} from './boost36.mjs';

// 0026 already pays 1 for manual and 2 for automatic daily rewards. Add
// three to the existing local-day supplement in either mode. Keep the
// original idempotency key, fence, debt handling and non-daily amounts.
const extra37=`(${extra36} + CASE WHEN a.kind IN('legacy_daily','daily') THEN 3 ELSE 0 END)`;
const credit37=`(SELECT ${extra37} FROM astra_bonus_awards26 a WHERE a.award_id=NEW.idempotency_key)`;
export const {triggers:boost37,checks:boostChecks37}=boostSchedule35(extra37,credit37,true,[extra36]);
