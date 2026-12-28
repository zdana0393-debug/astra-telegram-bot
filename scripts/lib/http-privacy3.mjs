// Applied only to the 3.0 Worker, after the reviewed 2.5.1 integrations.
export function httpPrivacy3(source) {
  let code=source;
  function change(before,after,n=1) {
    const parts=code.split(before);
    if(parts.length!==n+1)throw Error('HTTP_PRIVACY_3_ANCHOR_MISMATCH '+before.slice(0,46));
    code=parts.join(after);
  }
  const http="measureInvocation(env,'http',scoped=>astraWorker.fetch(request,astra251.scope(t25Scope(task01Env(scoped)))))";
  change(http,'privateHttp3(request,()=>'+http+')');
  change('state.full_schema_ready=await schema251(env);',
    "state.rate_limit_ready=typeof env.ASTRA_RATE_LIMIT?.limit==='function';state.full_schema_ready=await schema251(env);");
  change("if (!env.ASTRA_WEBHOOK_SECRET || !Astra3.matches(",
    "if (u.search || !env.ASTRA_WEBHOOK_SECRET || !Astra3.matches(");
  const service='return astraWorker.scheduled(event,astra251.scope(t25Scope(task01Env(scoped))));';
  change(service,"try{"+service.replace('return ','return await ')+"}catch{throw Error('ASTRA_CRON_UNAVAILABLE');}");

  // The original catch also includes WebCrypto failures. Neither public
  // /health nor the protected fence status should echo arbitrary exceptions.
  change('ok:false,keys_ready:false,blocker:e.message,config,now',
    "ok:false,keys_ready:false,blocker:['BONUS_FENCE_KEY_MISSING','BONUS_FENCE_KEY_ID_INVALID','BONUS_FENCE_KEY_RING_INVALID'].includes(e?.message)?e.message:'BONUS_FENCE_UNAVAILABLE',config,now");
  change('state.broadcast_cooldown_until=schema?.cooldown_until||0;',
    'state.broadcast_cooldown_until=Number.isSafeInteger(schema?.cooldown_until)&&schema.cooldown_until>0?schema.cooldown_until:0;');
  // Avoid stack traces on rejected astronomy inputs in the compiled bundle.
  change('      console.trace();\n      throw `Value is not','      throw `Value is not',2);

  // Owner repair is a narrow extension to an existing webhook. A custom or
  // incomplete delivery mask is never silently reconfigured.
  change('const types=i.allowed_updates??[];',
    `const types=i.allowed_updates??[];
  if(types.length>64||types.some(x=>!/^[_a-z0-9]{1,64}$/.test(x))||
    (types.length&&(!types.includes('message')||!types.includes('callback_query'))))
    throw fail('WEBHOOK_CONFIGURATION_UNEXPECTED');`);
  // Consume just this owner's update before the external mutation. The normal
  // dispatcher uses INSERT OR IGNORE and can safely finish the same job again.
  // A lost response, including a crash before the POST, must never authorize
  // an automatic repeat. /stars_webhook_check performs a fresh read-only check.
  change("let ack=false;\n  try{ack=await api(env,'setWebhook',",
    `if(m.date<latest.config.db_now-300||m.date>latest.config.db_now+30||m.date<latest.config.claimed_at)
    throw fail('WEBHOOK_MESSAGE_EXPIRED');
  try{
    const claimed=await env.DB.batch([
      env.DB.prepare(\`INSERT OR IGNORE INTO astra_processed_updates(update_id)
        SELECT j.update_id FROM astra_update_jobs j
        JOIN astra_owner251 o ON o.singleton=1 AND o.owner_id=j.telegram_id AND o.state='enrolled'
        JOIN astra_user_policy p ON p.telegram_id=o.owner_id AND p.generation=o.owner_generation
        WHERE j.update_id=? AND j.telegram_id=? AND j.status='working' AND j.lease_until>unixepoch()*1000
          AND o.owner_generation=? AND o.proof_mac=? AND ? BETWEEN unixepoch()-300 AND unixepoch()+30\`)
        .bind(uid,m.from.id,latest.config.owner_generation,latest.config.proof_mac,m.date),
      env.DB.prepare(\`UPDATE astra_update_jobs SET status='done',lease_until=0
        WHERE update_id=? AND telegram_id=? AND status='working'
        AND EXISTS(SELECT 1 FROM astra_processed_updates WHERE update_id=?)\`).bind(uid,m.from.id,uid)
    ]);
    if(claimed[0]?.meta?.changes!==1||claimed[1]?.meta?.changes!==1)throw fail('WEBHOOK_CHANGE_UNCONFIRMED');
  }catch{throw fail('WEBHOOK_CHANGE_UNCONFIRMED');}
  let ack=false;
  try{ack=await api(env,'setWebhook',`);
  return code;
}
