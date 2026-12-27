import {sealField,openField,dataPin} from './vault.mjs';
import {openZone,openSign,sealSign} from './payload.mjs';

export async function correctKey(env){
 try{
  const pin=await dataPin(env);
  return !!(await env.DB.prepare('SELECT 1 AS ok FROM astra3_vault WHERE singleton=1 AND pin=?').bind(pin).first());
 }catch{return false}
}

function address(row,field){
 if(!Number.isSafeInteger(row.telegram_id)||row.telegram_id<=0||!/^\d{4}-\d\d-\d\d$/.test(row.day))throw Error('VAULT_FORECAST');
 return JSON.stringify(['astra3','forecast',row.telegram_id,row.day,field]);
}
// Keep only the public collectible available for the atomic archive trigger.
// Authenticate both the display text and the complete original source JSON.
function visible(tags){
 const v=JSON.parse(tags).astra3;
 return v?.version===1?{astra3:{version:1,card:v.card}}:{};
}
export async function protectForecast(env,row,storedSign){
 const sign=storedSign??await sealSign(env,row,row.sign);
 const result_text=await sealField(env,address(row,'body'),row.result_text);
 const vault=await sealField(env,address(row,'sources'),row.source_tags);
 return {sign,result_text,source_tags:JSON.stringify({vault,...visible(row.source_tags)})};
}
export async function unlockForecast(env,row){
 if(!row)return row;
 const {vault,...rest}=JSON.parse(row.source_tags);
 const source_tags=await openField(env,address(row,'sources'),vault);
 if(JSON.stringify(visible(source_tags))!==JSON.stringify(rest))throw Error('VAULT_FORECAST');
 const result_text=await openField(env,address(row,'body'),row.result_text);
 return {...row,sign:await openSign(env,row,row.sign),result_text,source_tags};
}
export async function buyForecast(env,id,day,sign,daily,edition){
 const current=await env.DB.prepare(`SELECT p.telegram_id,p.generation,u.zodiac,z.zone
 FROM astra_user_policy p JOIN astra_users u USING(telegram_id) LEFT JOIN astra3_zones z USING(telegram_id)
 WHERE p.telegram_id=? AND p.generation=?`).bind(id,env.v3Clock.generation).first();
 if(!current||daily.sign!==sign||await openSign(env,current,current.zodiac)!==sign)return;
 const zone=current.zone===null?'Europe/Moscow':await openZone(env,current,current.zone);
 if(edition.zone!==zone||zone!==env.v3Clock.zone)return;
 const fields=await protectForecast(env,{telegram_id:id,day,sign,
  result_text:daily.extended_text.replace('Europe/Moscow',zone)+edition.supplement,
  source_tags:JSON.stringify({...JSON.parse(daily.source_tags),astra3:{version:1,zone,card:edition.card}})
 },current.zodiac);
 // Only insert while the exact profile, zone and public cache entry still exist.
 await env.DB.prepare(`INSERT INTO astra_forecast_unlocks(telegram_id,day,sign,locale,price,result_text,engine_version,content_version,number_algorithm_version,source_tags)
  SELECT ?,?,?,'ru',4,?,?,?,?,? FROM astra_user_policy p JOIN astra_users u USING(telegram_id)
  LEFT JOIN astra3_zones z USING(telegram_id) WHERE p.telegram_id=? AND p.generation=? AND u.zodiac=? AND z.zone IS ?
  AND EXISTS(SELECT 1 FROM astra_forecast_daily WHERE sign=? AND day=? AND locale='ru' AND extended_text=? AND source_tags=?)
  ON CONFLICT(telegram_id,day) DO NOTHING`)
 .bind(id,day,fields.sign,fields.result_text,daily.engine_version,daily.content_version,daily.number_algorithm_version,fields.source_tags,
  id,current.generation,current.zodiac,current.zone,sign,day,daily.extended_text,daily.source_tags).run();
}
