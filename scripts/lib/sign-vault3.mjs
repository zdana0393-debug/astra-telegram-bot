// Integrate the 3.0 vault into the existing Worker without changing 2.5.1.
// SQL guards compare the original encrypted sign byte for byte. Clear signs
// are only used for application logic and the shared, non-user forecast cache.
export function signVault3(source) {
  const replace=(code,anchor,after)=>{
    const chunks=code.split(anchor);
    if(chunks.length!==2)throw Error('SIGN_VAULT_3_ANCHOR '+anchor.slice(0,54));
    return chunks.join(after);
  };
  let code=replace(source,
    "const getUser = (env, id) => env.DB.prepare('SELECT * FROM astra_users WHERE telegram_id=?').bind(id).first();",
    `async function readProfileSign3(env,id,value){
  if(value===null)return null;
  const sign=await Astra3.openSign(env,{telegram_id:id},value);
  if(!zodiacName(sign))throw Error('DATA_VAULT_UNAVAILABLE');
  return sign;
}
async function getUser(env,id){
  const row=await env.DB.prepare('SELECT u.*,p.generation AS sign_generation FROM astra_users u LEFT JOIN astra_user_policy p USING(telegram_id) WHERE u.telegram_id=?').bind(id).first();
  if(!row)return row;
  return {...row,zodiac:await readProfileSign3(env,id,row.zodiac)};
}
async function storeFirstSign3(env,id,sign,profile){
  if(!zodiacName(sign)||profile?.telegram_id!==id||!profile.sign_generation||
    (env.v3Clock?.id===id&&env.v3Clock.generation!==profile.sign_generation))
    throw Error('PROFILE_SIGN_UNAVAILABLE');
  // Duplicate sign buttons must not rotate the ciphertext referenced by the
  // consented queue and an open questionnaire.
  if(profile.zodiac!==null)return {meta:{changes:0}};
  const raw=await Astra3.sealSign(env,{telegram_id:id},sign);
  const result=await env.DB.prepare('UPDATE astra_users SET zodiac=? WHERE telegram_id=? AND zodiac IS NULL AND EXISTS(SELECT 1 FROM astra_user_policy p WHERE p.telegram_id=astra_users.telegram_id AND p.generation=?)').bind(raw,id,profile.sign_generation).run();
  if(!result.meta.changes){
    const current=await getUser(env,id);
    if(!current?.zodiac||current.sign_generation!==profile.sign_generation)throw Error('PROFILE_SIGN_UNAVAILABLE');
  }
  return result;
}`);
  const update="await env.DB.prepare('UPDATE astra_users SET zodiac=? WHERE telegram_id=? AND zodiac IS NULL')";
  code=replace(code,update+'\n    .bind(sign,id).run();','await storeFirstSign3(env,id,sign,old);');
  code=replace(code,update+'.bind(sign,id).run();','await storeFirstSign3(env,id,sign,u);');
  // Activity is optional. An unreadable profile must not prevent /stop, but
  // its unverified day must not authorize a grant either.
  code=replace(code,'if(!row||!ACTIVITY_SIGNS.has(row.zodiac))return false;',
    'if(!row)return false;try{if(!ACTIVITY_SIGNS.has(await readProfileSign3(env,owner,row.zodiac)))return false;}catch{return false;}');
  code=replace(code,'await recordActivity(env,owner,e.day,e.source);await env.DB.prepare(`INSERT INTO astra_bonus_days26',
    'if(!await recordActivity(env,owner,e.day,e.source))return;await env.DB.prepare(`INSERT INTO astra_bonus_days26');
  // The 0034 scheduled handler verifies one additional D1 key pin before
  // starting maintenance. Keep the total SQL + HTTP ceiling at 50.
  code=replace(code,'stats.statements+stats.http+n>42','stats.statements+stats.http+n>41');
  code=replace(code,'stats.statements+stats.http+n+1<=42','stats.statements+stats.http+n+1<=41');

  // Restrict these replacements to the active consent-aware queue. Never
  // convert a cached shared forecast into a join between users and clear signs
  // when the vault is enabled. The claim and preflight keep the raw ciphertext.
  const start=code.indexOf('async function runBroadcast28(');
  const end=code.indexOf('const deliveryPause28=',start);
  if(start<0||end<0)throw Error('SIGN_VAULT_3_QUEUE');
  let queue=code.slice(start,end);
  queue=replace(queue,
    'const batch=await env.DB.prepare(`SELECT u.telegram_id,u.zodiac,p.generation,f.free_text FROM astra_users',
    "const useVault=env.ASTRA_DATA_KEY!==undefined,cache=new Map();\n  const batch=await env.DB.prepare(`SELECT u.telegram_id,u.zodiac,p.generation,${useVault?'NULL AS free_text':'f.free_text'} FROM astra_users");
  const cacheJoin="LEFT JOIN astra_forecast_daily f ON f.sign=u.zodiac AND f.day=? AND f.locale='ru'";
  queue=replace(queue,cacheJoin,'${useVault?\'\':"'+cacheJoin+'"}');
  const valid="u.zodiac IN('aries','taurus','gemini','cancer','leo','virgo','libra','scorpio','sagittarius','capricorn','aquarius','pisces')";
  queue=replace(queue,valid,'${useVault?"length(u.zodiac)=64 AND u.zodiac GLOB \'enc1.*\'":"'+valid+'"}');
  queue=replace(queue,'LIMIT 4`).bind(day,day,day,day,now).all();',
    'LIMIT 4`).bind(day,day,...(useVault?[]:[day]),day,now).all();');
  queue=replace(queue,
    `if(!canWork(user.free_text?5:8)){stats.reason='budget_yield';break;}
   let text=user.free_text;if(!text){try{text=(await load(env,user.zodiac,day)).free_text;}catch{stats.reason='forecast_unavailable';break;}}`,
    `let sign;
   try{sign=await readProfileSign3(env,user.telegram_id,user.zodiac);}catch{stats.skipped++;continue;}
   let text=user.free_text||cache.get(sign);
   if(!canWork(text?5:8)){stats.reason='budget_yield';break;}
   if(!text){try{text=(await load(env,sign,day)).free_text;cache.set(sign,text);}catch{stats.reason='forecast_unavailable';break;}}`);
  return code.slice(0,start)+queue+code.slice(end);
}
