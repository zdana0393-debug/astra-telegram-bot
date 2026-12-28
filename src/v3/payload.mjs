// Storage formats shared by the Worker and the local migration. The caller
// checks the schema/key pin before selecting the legacy (0033) path.
import {sealField,openField} from './vault.mjs';

const unavailable=()=>{throw Error('DATA_VAULT_UNAVAILABLE');};
const keyPresent=env=>env.ASTRA_DATA_KEY!==undefined;
const token=name=>typeof name==='string' && name.length>0 && name.length<=128;
function context(field,row){
  const {telegram_id:id,generation,kind}=row;
  if(!Number.isSafeInteger(id)||id<=0)unavailable();
  // A sign can be chosen before the SQL registration trigger creates a generation.
  const parts=['astra3',field,id];
  if(field==='sign')return JSON.stringify(parts);
  if(!token(generation))unavailable();
  parts.push(generation);
  if(field==='zone')return JSON.stringify(parts);
  if(!['portrait','pair','natal'].includes(kind))unavailable();
  parts.push(kind);
  if(field==='data'){
    if(typeof row.id!=='string'||!/^[a-f0-9]{24}$/.test(row.id)||
       !Number.isInteger(row.version)||row.version<0||row.version>64)unavailable();
    parts.push(row.id,row.version);
  }else{
    // SQL moves the quote unchanged into the receipt. A renewed pair report
    // keeps the original receipt ID and amount but uses the new quote's text.
    if(![0,1,false,true].includes(row.extended)||typeof row.fingerprint!=='string'||
       !/^[a-f0-9]{64}$/.test(row.fingerprint))unavailable();
    parts.push(Number(row.extended),row.fingerprint);
  }
  return JSON.stringify(parts);
}

async function seal(env,field,row,text){
  if(!keyPresent(env))return text;
  return sealField(env,context(field,row),text);
}
async function open(env,field,row,value){
  if(!keyPresent(env)){
    if(typeof value==='string'&&value.startsWith('enc1.'))unavailable();
    return value;
  }
  return openField(env,context(field,row),value);
}

export async function sealData(env,row,jsonText){
  // A sealed quote must have literal '{}' in SQL. No answers survive sealing.
  if(row.sealed)return jsonText==='{}'?jsonText:unavailable();
  if(!keyPresent(env))return jsonText;
  return JSON.stringify(await seal(env,'data',row,jsonText));
}
export async function openData(env,row,dbText){
  if(row.sealed)return dbText==='{}'?dbText:unavailable();
  if(!keyPresent(env)){
    if(typeof dbText==='string'&&dbText.startsWith('"enc1.'))unavailable();
    return dbText;
  }
  let value;
  try{value=JSON.parse(dbText);}catch{unavailable();}
  if(typeof value!=='string'||JSON.stringify(value)!==dbText)unavailable();
  return open(env,'data',row,value);
}

// NULL is a genuinely absent (or physically expired) value, never a ciphertext.
export const sealSnapshot=async(env,row,text)=>text===null?null:seal(env,'snapshot',row,text);
export const openSnapshot=async(env,row,text)=>text===null?null:open(env,'snapshot',row,text);

// Restrict symbols before padEnd so code units and UTF-8 bytes agree. A
// fixed-width envelope avoids identifying a profile by its sign/zone length.
const signs=new Set('aries taurus gemini cancer leo virgo libra scorpio sagittarius capricorn aquarius pisces'.split(' '));
function padded(field,value){
  if(typeof value!=='string')unavailable();
  if(field==='sign'){
    if(!signs.has(value))unavailable();
    return value.padEnd(16,' ');
  }
  if(value.length<3||value.length>64||!/^[A-Za-z_]+(?:\/[A-Za-z0-9_+-]+){0,2}$/.test(value))unavailable();
  return value.padEnd(64,' ');
}
async function openPadded(env,field,row,value){
  const text=await open(env,field,row,value);
  if(!keyPresent(env))return text;
  const plain=text.trimEnd();
  if(text!==padded(field,plain))unavailable();
  return plain;
}
export const sealZone=async(env,row,zone)=>seal(env,'zone',row,keyPresent(env)?padded('zone',zone):zone);
export const openZone=async(env,row,value)=>openPadded(env,'zone',row,value);
export const sealSign=async(env,row,sign)=>sign===null?null:seal(env,'sign',row,keyPresent(env)?padded('sign',sign):sign);
export const openSign=async(env,row,value)=>value===null?null:openPadded(env,'sign',row,value);
