// Only the 3.0 bundle is patched. Keep the reviewed 2.5.1 release closed.
export function deliveryReady3(source) {
  let code=source;
  function patch(from,to,count=1) {
    const parts=code.split(from);
    if(parts.length!==count+1) throw Error('DELIVERY_3_ANCHOR_MISMATCH '+from.slice(0,60));
    code=parts.join(to);
  }
  patch("require(!yes(env.ASTRA_DAILY_DELIVERY_ENABLED)&&base.broadcast_delivery_allowed===false,'BROADCAST_MUST_REMAIN_OFF');",
    "require(yes(env.ASTRA_DAILY_DELIVERY_ENABLED)===base.broadcast_delivery_allowed,'BROADCAST_NOT_READY');");
  patch('state.broadcast_batch_limit=8;', 'state.broadcast_batch_limit=4;');
  patch('&&state.broadcast_schema_ready&&state.manual_content_ready);',
    '&&state.broadcast_schema_ready&&state.manual_content_ready&&state.bonus_fence_ready&&deliveryInputs3(env));');
  patch("?'delivery_disabled':state.broadcast_prerequisite_blocker;",
    "?'delivery_disabled':state.broadcast_prerequisite_blocker||(state.broadcast_delivery_allowed?null:'delivery_prerequisites_unavailable');");
  patch('async function broadcast(env){return runBroadcast28(env);}',`
function deliveryInputs3(env){
  try{
    compactStartDay(env);
    return Boolean(env.ASTRA_BOT_TOKEN&&env.ASTRA_WEBHOOK_SECRET&&env.ASTRA_ADMIN_KEY&&engineActive(env,dayMSK()));
  }catch{return false;}
}
async function deliveryPolicy3(env){
  if(!deliveryInputs3(env))return false;
  const fence=await fenceContext26(env),p=fence.config;
  return Boolean(fence.ok&&p&&(!env.ASTRA_ECONOMY_V2_START_DAY||env.ASTRA_ECONOMY_V2_START_DAY===p.start_day)
    &&!(p.enabled&&p.start_day&&dayMSK()>=p.start_day&&!POLICY_TRUE(env.ASTRA_ECONOMY_V2_ENABLED)));
}
async function broadcast(env){return runBroadcast28(env);}`);
  const disabled="if(!POLICY_TRUE(env.ASTRA_DAILY_DELIVERY_ENABLED)||consent.quarantined){stats.reason='delivery_disabled';return stats;}";
  patch(disabled,disabled+"\n  if(!await deliveryPolicy3(original)){stats.reason='delivery_prerequisites_unavailable';return stats;}");

  // Reserve 8 operations outside the delivery budget: 1 fence purge, 2 schema
  // checks, 3 bounded cleanup statements, 2 fence context reads. A release
  // statement and 403/429 handling are included inside the remaining 42.
  patch('stats.statements+stats.http+n>46','stats.statements+stats.http+n>42');
  patch('stats.statements+stats.http+n+1<=46','stats.statements+stats.http+n+1<=42');

  // Reinforce the individual evidence at selection, claim and every send.
  // Older notifications_enabled rows and unconfirmed prompts grant no access.
  const proof="c.consent_version='daily-forecast-v1' AND c.consent_at IS NOT NULL AND c.revoked_at IS NULL";
  const from=code.indexOf('async function runBroadcast28(');
  const to=code.indexOf('const deliveryPause28=',from);
  if(from<0||to<=from)throw Error('DELIVERY_3_QUEUE_MISSING');
  const queue=code.slice(from,to);
  const parts=queue.split(proof);
  if(parts.length!==4)throw Error('DELIVERY_3_PROOF_MISMATCH');
  const stronger=proof+` AND c.source='explicit_private_button' AND c.revision>0
      AND u.telegram_id BETWEEN 1 AND 4503599627370495
      AND typeof(c.consent_at)='integer' AND c.consent_at BETWEEN 1 AND unixepoch()
      AND typeof(c.grant_update_id)='integer' AND c.grant_update_id>=0
      AND typeof(c.grant_message_id)='integer' AND c.grant_message_id>0`;
  code=code.slice(0,from)+parts.join(stronger)+code.slice(to);
  // The original AFTER UPDATE trigger already disables a blocked recipient.
  // Guard the transition atomically if a late 403 follows a new subscription.
  patch('async function finish28(env,user,day,token,state,parts,reason,code=null,next=0){\n return env.DB.prepare(`UPDATE astra_broadcast_outbox03 SET state=?,parts_sent=',
    `async function finish28(env,user,day,token,state,parts,reason,code=null,next=0){
 return env.DB.prepare(\`UPDATE astra_broadcast_outbox03 SET state=CASE WHEN ?='blocked' AND NOT EXISTS(
   SELECT 1 FROM astra_delivery_consent28 d JOIN astra_notification_consent28 c USING(telegram_id)
   WHERE d.telegram_id=astra_broadcast_outbox03.telegram_id AND d.day=astra_broadcast_outbox03.day
   AND c.generation=d.generation AND c.revision=d.revision AND c.revoked_at IS NULL
 ) THEN 'cancelled' ELSE ? END,parts_sent=`);
  patch("WHERE telegram_id=? AND day=? AND token=? AND state='sending'`).bind(state,parts,reason,code,next,user.telegram_id,day,token).run();\n}\nasync function runBroadcast28(",
    "WHERE telegram_id=? AND day=? AND token=? AND state='sending' RETURNING state`).bind(state,state,parts,reason,code,next,user.telegram_id,day,token).first();\n}\nasync function runBroadcast28(");
  const stale="if(code===403)await env.DB.prepare('UPDATE astra_users SET notifications_enabled=0 WHERE telegram_id=? AND EXISTS(SELECT 1 FROM astra_user_policy p WHERE p.telegram_id=astra_users.telegram_id AND p.generation=?)').bind(user.telegram_id,user.generation).run();";
  patch("await finish28(env,user,day,token,state,parts,code?'telegram_'+code:'network_or_unconfirmed',code||null);\n    "+stale+"\n    stats[state]++;",
    "const saved=await finish28(env,user,day,token,state,parts,code?'telegram_'+code:'network_or_unconfirmed',code||null);\n    stats[saved?.state||state]++;");
  return code;
}
