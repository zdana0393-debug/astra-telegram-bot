// Offline, in-memory planner. Writer exclusion and a freshly verified backup
// are required. The SQL contains private data. Never print it or add it to git.
import {transition34} from './schema34.mjs';
import {noPrivateQuestions34} from './questions34.mjs';
import {dataPin} from '../../src/v3/vault.mjs';
import {protectForecast,unlockForecast} from '../../src/v3/forecast-vault.mjs';
import * as fields from '../../src/v3/payload.mjs';

const need=x=>{if(!x)throw Error('VAULT_PRECONDITION')};
const literal=v=>{
 if(v===null)return 'NULL';
 if(Number.isSafeInteger(v))return String(v);
 need(typeof v==='string'&&!v.includes('\0'));
 return "'"+v.replaceAll("'","''")+"'";
};
const enforce=expr=>"SELECT json_extract(CASE WHEN ("+expr+") THEN '{}' ELSE 'VAULT_STALE' END,'$.ok')";
export async function plan34(db,full,env,reverse=false){
 const pin=await dataPin(env);
 need(db.prepare(noPrivateQuestions34).get().violations===0);
 if(reverse)need(db.prepare('SELECT pin FROM astra3_vault WHERE singleton=1').get()?.pin===pin);
 const {before,after}=transition34(full,reverse);
 const list=[],guards=[enforce('('+noPrivateQuestions34+')=0')];
 if(reverse)guards.push(enforce("EXISTS(SELECT 1 FROM astra3_vault WHERE pin='"+pin+"')"));
 else list.push("INSERT INTO astra3_vault(singleton,pin) VALUES(1,'"+pin+"')");
 const rows=(table)=>{
  const data=db.prepare('SELECT * FROM '+table).all();
  guards.push(enforce('(SELECT count(*) FROM '+table+')='+data.length));
  return data;
 };
 const update=(table,row,columns,keys=['telegram_id'])=>{
  const match=keys.map(k=>k+'='+literal(row[k])).join(' AND ');
  const set=Object.entries(columns).map(([key,value])=>key+'='+literal(value)).join(',');
  list.push('UPDATE '+table+' SET '+set+' WHERE '+match,enforce('changes()=1'));
 };
 const field=(kind,r,v)=>fields[(reverse?'open':'seal')+kind](env,r,v);
 const signs=new Map();
 for(const r of rows('astra_users')){
  if(r.zodiac===null)continue;
  const zodiac=await field('Sign',r,r.zodiac);
  signs.set(r.telegram_id,[r.zodiac,zodiac]);
  update('astra_users',r,{zodiac});
 }
 async function otherSign(r){
  const pair=signs.get(r.telegram_id);
  if(pair&&pair[0]===r.sign)return pair[1];
  // Old entries can belong to an earlier sign.
  return field('Sign',r,r.sign);
 }
 for(const r of rows('astra_broadcast_outbox03'))update('astra_broadcast_outbox03',r,{sign:await otherSign(r)},['telegram_id','day']);
 for(const r of rows('astra3_drafts'))update('move_astra3_drafts',r,{
  sign:await otherSign(r),data:await field('Data',r,r.data),snapshot:await field('Snapshot',r,r.snapshot)
 },['telegram_id','id','version']);
 for(const r of rows('astra3_zones'))update('move_astra3_zones',r,{zone:await field('Zone',r,r.zone)});
 for(const r of rows('astra3_results'))if(r.snapshot!==null)
  update('astra3_results',r,{snapshot:await field('Snapshot',r,r.snapshot)},['telegram_id','id']);
 for(const r of rows('astra_forecast_unlocks')){
  const {sign,result_text,source_tags}=reverse?await unlockForecast(env,r):await protectForecast(env,r,await otherSign(r));
  update('move_astra_forecast_unlocks',r,{sign,result_text,source_tags},['telegram_id','day']);
 }
 const statements=[...guards,...before,...list,...after,enforce('NOT EXISTS(SELECT 1 FROM pragma_foreign_key_check)')];
 for(const s of statements)need(Buffer.byteLength(s,'utf8')<99000);
 return statements;
}
export function executeLocal34(db,statements){
 db.exec('PRAGMA query_only=OFF; BEGIN IMMEDIATE');
 try{
  for(const s of statements)db.exec(s);
  db.exec('COMMIT');
 }catch(e){db.exec('ROLLBACK');throw e}
}
