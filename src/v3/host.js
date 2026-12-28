// Build-time adapter to the original 2.5.1 lexical scope.
Object.assign(HISTORY_LABELS,Astra3.history);
const ui3=Astra3.create3({
  screen,tg,welcome,zodiac:zodiacName,unlock:getForecastUnlock,purchase:purchaseForecast,
  active:engineActive,free:sendFreeForecast,forecast:sendForecastText,insufficient:insufficient04,
  send:(env,id,text,rows,parent)=>send(shellEnv(env,parent),id,text,{protect_content:true,reply_markup:{inline_keyboard:rows}})
});
async function erase3(env,id,token=null){
  const gen=env.v3Clock?.generation;
  if(!gen)return send(env,id,'Профиль не найден. Для нового профиля используйте /start.');
  const ts=token?Number(token.split(':')[1]):Math.floor(Date.now()/1000);
  const expected='erase3:'+ts+':'+(await Astra3.digest({...env,ASTRA_RESULT_KEY:env.ASTRA_BONUS_FENCE_KEY},['erase',id,gen,ts])).slice(0,24);
  if(!token)return screen(env,id,'Удалить профиль?','Исчезнут баланс, результаты, коллекция и настройки. Защитные и платёжные записи имеют отдельные сроки в /privacy. Вернуть материалы нельзя. Подтверждение действует 5 минут.',[
    [{text:'Удалить без восстановления',callback_data:expected}],[button('Оставить профиль','home')]],'dossier');
  if(!Astra3.matches(token,expected)||!Number.isSafeInteger(ts)||ts*1000>Date.now()||Date.now()-ts*1000>300000)
    return send(env,id,'Подтверждение недействительно. Для удаления начните с /delete.');
  await syncBonusOwner26(env,id);
  const done=await env.DB.prepare('DELETE FROM astra_users WHERE telegram_id=? AND EXISTS(SELECT 1 FROM astra_user_policy WHERE telegram_id=? AND generation=?)').bind(id,id,gen).run();
  if(!done.meta.changes)return;
  return send(env,id,DELETE_NOTICE04+' Доказательство утренней подписки и временные подтверждения удалены.',{reply_markup:{remove_keyboard:true}});
}
async function legacyDay3(env,id){
  if(!env.v3Clock?.changed)return true;
  const latest=await env.DB.prepare("SELECT day,awarded_at FROM astra_bonus_awards26 WHERE telegram_id=? AND kind='legacy_daily' ORDER BY day DESC LIMIT 1").bind(id).first();
  return !latest||(latest.day<Astra3.today(env)&&(latest.awarded_at>env.v3Clock.changed||Date.now()/1000-latest.awarded_at>=72000));
}
async function protectInternal3(request,env,url){
  const key=env.ASTRA_ADMIN_KEY;
  if(request.method!=='POST'||url.search||typeof key!=='string'||key.length<32||
     key!==key.trim()||/[\x00-\x1f\x7f]/.test(key)||
     !Astra3.matches(request.headers.get('Authorization'),'Bearer '+key))
    return new Response('Forbidden',{status:403});
  const target=url.pathname;
  const invalid=()=>new Response('Invalid request',{status:400});
  if(!/^\/internal\/(?:integrity|economy\/(?:policy|fence)|payments\/(?:configure|shop|status|refund|reconcile|purge|retry-refund))$/.test(target))
    return new Response('Not found',{status:404});
  if(!request.body&&(target!=='/internal/integrity'||request.headers.has('Content-Encoding')||
      Number(request.headers.get('Content-Length'))!==0))return invalid();
  if(request.body){
    const data=await Astra3.readJson(request,16384);
    if(data instanceof Response)return data;
    // The pre-3.0 shop treated a missing or mistyped "enabled" as false.
    // Require explicit types before reaching any mutation or Telegram API.
    if(target==='/internal/payments/shop'&&typeof data.enabled!=='boolean')return invalid();
    if(target==='/internal/payments/refund'&&(typeof data.charge_id!=='string'||!data.charge_id.trim()||data.charge_id.length>512))return invalid();
    if(target==='/internal/payments/retry-refund'&&
       (typeof data.charge_hash!=='string'||!/^[a-f0-9]{64}$/.test(data.charge_hash)))return invalid();
    if(target==='/internal/payments/purge'&&data.dry_run!==undefined&&typeof data.dry_run!=='boolean')return invalid();
    if(target==='/internal/payments/reconcile'&&(
       (data.offset!==undefined&&(!Number.isSafeInteger(data.offset)||data.offset<0||data.offset>Number.MAX_SAFE_INTEGER-5))||
       (data.recover_archived!==undefined&&typeof data.recover_archived!=='boolean')))return invalid();
    request=new Request(request.url,{method:'POST',headers:{Authorization:request.headers.get('Authorization'),
      'Content-Type':'application/json'},body:JSON.stringify(data)});
  }
  if(!await env[Symbol.for('astra251.schema-check')]())return new Response('Unavailable',{status:503});
  return request;
}

// Uniform response headers also cover authentication failures, legacy routes
// and empty-body requests. Never propagate runtime errors to public callers.
async function privateHttp3(request,run){
  let response;
  try{
    response=await run();
    if(!(response instanceof Response))throw Error('MISSING_RESPONSE');
  }catch{
    response=request.method==='GET'&&new URL(request.url).pathname==='/health'?
      Response.json({ready:false,public_ready:false,full_schema_ready:false,blockers:['HEALTH_UNAVAILABLE']},{status:503}):
      new Response('Service unavailable',{status:503});
  }
  const headers=new Headers(response.headers);
  headers.set('Cache-Control','no-store');
  headers.set('Referrer-Policy','no-referrer');
  headers.set('X-Content-Type-Options','nosniff');
  headers.set('X-Robots-Tag','noindex, nofollow');
  headers.set('Content-Security-Policy',"default-src 'none'; frame-ancestors 'none'; base-uri 'none'");
  return new Response(response.body,{status:response.status,statusText:response.statusText,headers});
}
