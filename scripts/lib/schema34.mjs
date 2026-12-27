// Generate both directions from the exact reviewed 0033 manifest.
// Only the migration runner may execute these fragments, in ONE batch
// with the corresponding bound row transforms and writers stopped.
const rebuild=['astra3_drafts','astra3_zones','astra_forecast_unlocks'];
const suspend=['astra_activity_guard','astra3_result_update','astra_broadcast_update_guard03','astra_broadcast_sync03'];
const extra=[
 ['table','astra3_vault',"CREATE TABLE astra3_vault(singleton INTEGER PRIMARY KEY CHECK(singleton=1),pin TEXT NOT NULL CHECK(length(pin)=64 AND pin NOT GLOB '*[^0-9a-f]*'))"],
 ...['INSERT','DELETE','UPDATE'].map(op=>{
   const name='astra3_pin_'+op.toLowerCase();
   return ['trigger',name,"CREATE TRIGGER "+name+" BEFORE "+op+" ON astra3_vault"+(op==='INSERT'?' WHEN EXISTS(SELECT 1 FROM astra3_vault)':'')+" BEGIN SELECT RAISE(ABORT,'VAULT_PIN'); END"];
 }),
 ...['INSERT','UPDATE OF zodiac'].map(op=>{
   const name='astra3_zodiac_'+op.split(' ')[0].toLowerCase();
   return ['trigger',name,"CREATE TRIGGER "+name+" BEFORE "+op+" ON astra_users WHEN NEW.zodiac IS NOT NULL AND (length(NEW.zodiac)<>64 OR NEW.zodiac NOT GLOB 'enc1.*') BEGIN SELECT RAISE(ABORT,'VAULT_SIGN'); END"];
 })
].map(([type,name,sql])=>({type,name,sql}));
function replace(sql,from,to){
 const next=sql.replace(from,()=>to);
 if(next===sql)throw Error('VAULT_SCHEMA_ANCHOR');
 return next;
}
export function schema34(full){
 if(full.length!==359)throw Error('VAULT_SOURCE');
 return full.map(o=>{
  let sql=o.sql;
  switch(o.name){
  case 'astra3_zones':
   sql=replace(sql,/length\(zone\) BETWEEN 3 AND 64 AND zone NOT GLOB '[^']*'/,"length(zone)=128 AND zone GLOB 'enc1.*'");break;
  case 'astra3_drafts':
   sql=replace(sql,'sign TEXT NOT NULL,',"sign TEXT NOT NULL CHECK(length(sign)=64 AND sign GLOB 'enc1.*'),");
   sql=replace(sql,'<=2048 AND json_valid(data)',`<=4096 AND json_valid(data) AND (sealed=1 OR (json_type(data)='text' AND json_extract(data,'$') GLOB 'enc1.*'))`);
   sql=replace(sql,'length(snapshot) BETWEEN 1 AND 4000 AND length(CAST(snapshot AS BLOB))<=16000',"snapshot GLOB 'enc1.*' AND length(CAST(snapshot AS BLOB)) BETWEEN 43 AND 24000");break;
  case 'astra_activity_guard':
   sql=replace(sql,/zodiac IN \([^)]*\)/,"length(zodiac)=64 AND zodiac GLOB 'enc1.*'");break;
  case 'astra_forecast_unlocks':
   // The daily cache has public signs. Its composite FK would expose the
   // owner's sign. Verify the daily source in the purchase SELECT instead.
   sql=replace(sql,'FOREIGN KEY(sign,day,locale) REFERENCES astra_forecast_daily(sign,day,locale)',"CHECK(length(sign)=64 AND sign GLOB 'enc1.*' AND result_text GLOB 'enc1.*' AND json_type(source_tags,'$.vault') IS 'text' AND json_extract(source_tags,'$.vault') GLOB 'enc1.*')");break;
  case 'astra_forecast_guard':
   sql=replace(sql,'SELECT 1 FROM astra_forecast_daily WHERE sign=NEW.sign AND day=NEW.day AND locale=NEW.locale',"SELECT 1 FROM astra_users WHERE telegram_id=NEW.telegram_id AND zodiac=NEW.sign");break;
  }
  return {...o,sql};
 }).concat(extra).sort((a,b)=>a.name<b.name?-1:a.name>b.name?1:0);
}
export function transition34(full,reverse=false){
 const encrypted=schema34(full),source=reverse?encrypted:full,dest=reverse?full:encrypted;
 const affected=o=>suspend.includes(o.name)||(['index','trigger'].includes(o.type)&&rebuild.includes(o.sql.match(/^[^'\n]+? ON (\w+)/)?.[1]))||extra.some(e=>e.name===o.name&&e.type==='trigger');
 const before=source.filter(affected).map(o=>'DROP '+o.type.toUpperCase()+' '+o.name);
 const after=[];
 if(!reverse)before.push(extra[0].sql);
 for(const n of rebuild){
  before.push('CREATE TABLE move_'+n+' AS SELECT rowid AS vault_row,* FROM '+n);
  after.push('DROP TABLE '+n,dest.find(o=>o.name===n).sql);
  // List columns explicitly. telegram_id aliases rowid in drafts and zones.
  const columns=n==='astra3_drafts'?'telegram_id,generation,sign,id,started_update,kind,version,expires_at,data,sealed,extended,saved,price,fingerprint,snapshot,correction_of,key_tag':
    n==='astra3_zones'?'telegram_id,generation,zone,changed_at':
    'telegram_id,day,sign,locale,price,result_text,engine_version,content_version,number_algorithm_version,source_tags,created_at';
  const names=(n==='astra_forecast_unlocks'?'rowid,':'')+columns;
  after.push('INSERT INTO '+n+'('+names+') SELECT '+names.replace('rowid,','vault_row,')+' FROM move_'+n,'DROP TABLE move_'+n);
 }
 if(reverse)after.push('DROP TABLE astra3_vault');
 after.push(...dest.filter(affected).map(o=>o.sql));
 return {before,after};
}
