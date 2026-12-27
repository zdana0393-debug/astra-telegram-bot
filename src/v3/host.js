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
     !Astra3.matches(request.headers.get('Authorization'),'Bearer '+key))
    return new Response('Forbidden',{status:403});
  if(request.body){
    const data=await Astra3.readJson(request,16384);
    if(data instanceof Response)return data;
    request=new Request(request.url,{method:'POST',headers:request.headers,body:JSON.stringify(data)});
  }
  if(!await env[Symbol.for('astra251.schema-check')]())return new Response('Unavailable',{status:503});
  return request;
}
