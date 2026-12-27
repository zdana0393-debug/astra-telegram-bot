// Only inspect Telegram's envelope here. Economic operations still check their own proofs.
import {openZone} from './payload.mjs';
const enc = new TextEncoder();
const isId = n => Number.isSafeInteger(n) && n>0 && n<2**52;
const record = o => o!==null && typeof o==='object' && !Array.isArray(o) &&
  (Object.getPrototypeOf(o)===Object.prototype || Object.getPrototypeOf(o)===null);
const token = (s,n) => typeof s==='string' && s.length>0 && s.length<=n &&
  !/[\x00-\x1f\x7f-\x9f\ud800-\udfff]/u.test(s);
const bytes = (s,n) => token(s,n) && enc.encode(s).length<=n;
const human = from => record(from) && isId(from.id) && from.is_bot===false;
const ownBot = (from,botId) => record(from) && from.is_bot===true && isId(from.id) && from.id===botId;
const personal = (chat,from) => human(from) && chat.id===from.id;
const indirect = ['sender_chat','via_bot','forward_origin','forward_date','forward_from',
  'forward_from_chat','forward_from_message_id','forward_signature','forward_sender_name',
  'is_automatic_forward','business_connection_id','sender_business_bot','is_from_offline'];
const clean = m => record(m) && isId(m.message_id) && record(m.chat) &&
  m.chat.type==='private' && isId(m.chat.id) && !indirect.some(key=>Object.hasOwn(m,key));
const invoice = p => record(p) && typeof p.currency==='string' && /^[A-Z]{3}$/.test(p.currency) &&
  Number.isSafeInteger(p.total_amount) && p.total_amount>0 && bytes(p.invoice_payload,128);
const receipt = p => invoice(p) && p.currency==='XTR' && token(p.telegram_payment_charge_id,512);

export function supportedUpdate(u,botId) {
  // Telegram sends exactly one event alongside update_id. Never select a handler
  // by truthiness when another (even null) event is also present.
  if (!record(u) || !Object.hasOwn(u,'update_id') || Object.keys(u).length!==2 ||
      !Number.isSafeInteger(u.update_id) || u.update_id<0) return false;
  if(Object.hasOwn(u,'pre_checkout_query')){
    const p=u.pre_checkout_query;
    // A well-formed but ineligible order still needs an explicit negative answer.
    return invoice(p) && human(p.from) && token(p.id,256);
  }
  if(Object.hasOwn(u,'callback_query')){
    const q=u.callback_query;
    if(!record(q) || !token(q.id,256) || !bytes(q.data,64) ||
       Object.hasOwn(q,'inline_message_id') || Object.hasOwn(q,'game_short_name'))return false;
    const m=q.message;
    if(!clean(m) || !personal(m.chat,q.from))return false;
    // Telegram's InaccessibleMessage has date=0 and no author. If the original
    // message is available, the author of its keyboard must be this bot.
    if(Object.hasOwn(m,'from'))return ownBot(m.from,botId) && isId(m.date);
    return !Object.hasOwn(m,'date') || m.date===0;
  }
  if(!Object.hasOwn(u,'message'))return false;
  const m=u.message;
  if(!clean(m) || !isId(m.date))return false;
  const paid=Object.hasOwn(m,'successful_payment'), refunded=Object.hasOwn(m,'refunded_payment');
  if(paid || refunded){
    if((paid && refunded) || (Object.hasOwn(m,'text') && m.text!==''))return false;
    // The private chat identifies the owner of a refund service message.
    // Telegram may omit the sender. Never use a different user's identity.
    if(refunded)return receipt(m.refunded_payment) &&
      (!Object.hasOwn(m,'from') || personal(m.chat,m.from) || ownBot(m.from,botId));
    return personal(m.chat,m.from) && receipt(m.successful_payment);
  }
  if(!personal(m.chat,m.from) || typeof m.text!=='string' || !m.text.length ||
     m.text.length>8192 || /[\x00-\x08\x0b\x0c\x0e-\x1f\x7f-\x9f\ud800-\udfff]/u.test(m.text))return false;
  // The 4096-character limit counts an astral character once.
  return m.text.length<=4096 || Array.from(m.text).length<=4096;
}

export function matches(actual,expected) {
  if(typeof actual!=='string'||typeof expected!=='string'||!expected||actual.length>1024||expected.length>1024)return false;
  let diff=actual.length^expected.length;
  for(let i=0;i<expected.length;i++) diff|=(actual.charCodeAt(i)||0)^expected.charCodeAt(i);
  return diff===0;
}

// JSON.parse keeps only the last of two identically named fields. Inspect the
// already valid JSON tokens as well, including escaped keys and nested objects.
function unambiguous(text){
  const tokens=/"[^"\\]*(?:\\.[^"\\]*)*"(\s*:)?|[{}\[\]]/g;
  const stack=[];
  for(let part;(part=tokens.exec(text));){
    const ch=part[0][0];
    if(ch==='{' || ch==='['){
      if(stack.length>=48)return false;
      stack.push(ch==='{'?new Set():null);
    }else if(ch==='}' || ch===']'){
      stack.pop();
    }else if(part[1]){
      const raw=part[0].slice(0,-part[1].length);
      const key=raw.includes('\\')?JSON.parse(raw):raw.slice(1,-1);
      const keys=stack[stack.length-1];
      if(keys.has(key) || key==='__proto__' || /[\ud800-\udfff]/u.test(key))return false;
      keys.add(key);
      // A fractional spelling can round to a different user's exact integer.
      if(/^(?:id|update_id|message_id|total_amount|date)$/.test(key)){
        let at=tokens.lastIndex;
        while(/\s/.test(text[at]))at++;
        if(/[-\d]/.test(text[at])){
          while(/[-\d]/.test(text[at]))at++;
          if(/[.eE]/.test(text[at]))return false;
        }
      }
    }else if(/\\u[dD][89a-fA-F]/.test(part[0]) && /[\ud800-\udfff]/u.test(JSON.parse(part[0]))){
      return false;
    }
  }
  return true;
}

export async function readJson(request,limit=128*1024) {
  const reject=status=>new Response('Invalid request',{status,headers:{'Cache-Control':'no-store'}});
  const length=request.headers.get('Content-Length');
  if(!Number.isSafeInteger(limit) || limit<1 || limit>128*1024)return reject(413);
  if(length!==null && !/^\d+$/.test(length))return reject(400);
  if(Number(length)>limit)return reject(413);
  const type=request.headers.get('Content-Type')||'';
  if(!request.body || request.bodyUsed || request.body.locked || request.headers.has('Content-Encoding') ||
     type.split(';').some(p=>/^\s*charset\b/i.test(p) && !/^\s*charset\s*=\s*(?:"utf-?8"|utf-?8)\s*$/i.test(p)))return reject(400);
  let reader,text='',size=0,complete=false,empty=0;
  try {
    reader=request.body.getReader();
    const decoder=new TextDecoder('utf-8',{fatal:true});
    for(;;) {
      const {value,done}=await reader.read();
      if(done){complete=true;break;}
      if(!(value instanceof Uint8Array))return reject(400);
      if(!value.byteLength){if(++empty>32)return reject(400);continue;}
      empty=0;
      size+=value.byteLength;
      if(size>limit)return reject(413);
      if(length!==null && size>Number(length))return reject(400);
      text+=decoder.decode(value,{stream:true});
    }
    if(length!==null && size!==Number(length))return reject(400);
    text+=decoder.decode();
    const data=JSON.parse(text);
    return record(data) && unambiguous(text) ? data : reject(400);
  }catch{return reject(400);}
  finally{
    if(reader){
      if(!complete)void reader.cancel().catch(()=>{});
      reader.releaseLock();
    }
  }
}

export const moscow='Europe/Moscow';
export function localDay(zone=moscow,now=Date.now()) {
  const fields=new Intl.DateTimeFormat('en-CA',{year:'numeric',month:'2-digit',day:'2-digit',timeZone:zone})
    .formatToParts(now);
  return ['year','month','day'].map(k=>fields.find(v=>v.type===k).value).join('-');
}
export async function withDay(env,u) {
  const id=u.message?.from?.id??u.callback_query?.from?.id;
  if(!id||u.message?.successful_payment||u.message?.refunded_payment)return env;
  const profile=await env.DB.prepare('SELECT p.generation,z.zone,z.changed_at FROM astra_user_policy p LEFT JOIN astra3_zones z ON z.telegram_id=p.telegram_id AND z.generation=p.generation WHERE p.telegram_id=?').bind(id).first();
  const zone=profile?.zone==null?moscow:await openZone(env,{...profile,telegram_id:id},profile.zone), now=Date.now();
  return {...env,v3Clock:{id,zone,day:localDay(zone,now),generation:profile?.generation,changed:profile?.changed_at,updateId:u.update_id}};
}
export const today=env=>env.v3Clock?.day||localDay();

// Regular visits via deep buttons count just like opening the main section.
// Receipts, owner actions and profile deletion never create activity.
export function activeButton(page){
  return /^(?:forecast:pay:\d{4}-\d\d-\d\d:[0-9a-f]{20}|trust:(?:portrait|pair|natal|moon)|faq:(?:[0-9]|1[0-4])(?::more)?)$/.test(page) ||
    /^v:(?:resume|awards|zone|moon|pair|portrait|natal|z:(?:[0-9]|1[01])|rules:[01]|(?:list|forecasts|cards):\d{1,5})$/.test(page) ||
    /^v:(?:(?:read|save|fix):[a-f0-9]{24}|begin:(?:(?:portrait|pair):[01]|natal:0(?::[a-f0-9]{24})?))$/.test(page) ||
    /^v:(?:a:[a-f0-9]{24}:\d{1,2}:\d{1,2}|(?:ok|back):[a-f0-9]{24}:\d{1,2})$/.test(page);
}
export const activeMessage=text=>/^(?:\/zone(?:\s+\S{3,64})?|\/birth\s+.{1,140}|орбита|меридиан)$/iu.test(text);

// Keep a changed clock from minting another active day immediately or backdating a streak.
export async function eligibleDay(env,day,startDay) {
  if(startDay && day<startDay)return false;
  const c=env.v3Clock;
  if(!c?.changed)return true;
  const last=await env.DB.prepare('SELECT day,awarded_at FROM astra_bonus_days26 WHERE telegram_id=? ORDER BY day DESC LIMIT 1').bind(c.id).first();
  if(!last)return true;
  if(last.day>=day)return false;
  return last.awarded_at>c.changed || Date.now()/1000-last.awarded_at>=72000;
}

async function keyed(env,domain,value) {
  // Pin a distinct, long-lived secret independently of the rotating bonus keys.
  // An explicitly set but invalid key must never silently select another one.
  const secret=env.ASTRA_RESULT_KEY===undefined ? env.ASTRA_BONUS_FENCE_KEY : env.ASTRA_RESULT_KEY;
  if(typeof secret!=='string'||secret.length>512||enc.encode(secret).length<32)throw Error('KEY_UNAVAILABLE');
  const k=await crypto.subtle.importKey('raw',enc.encode(secret),{name:'HMAC',hash:'SHA-256'},false,['sign']);
  const bytes=await crypto.subtle.sign('HMAC',k,enc.encode(JSON.stringify([domain,value])));
  return Array.from(new Uint8Array(bytes),b=>b.toString(16).padStart(2,'0')).join('');
}

export const digest=(env,value)=>keyed(env,'astra3',value);
export const resultKeyTag=env=>keyed(env,'astra3-result-key-pin','v1');
export async function resultKeyStatus(env) {
  try {
    const tag=await resultKeyTag(env);
    const row=await env.DB.prepare('SELECT tag FROM astra3_result_key WHERE singleton=1').first();
    if(row)return matches(row.tag,tag)?'ready':'changed';
    return await env.DB.prepare('SELECT 1 FROM astra3_results LIMIT 1').first()?'unavailable':'unbound';
  }catch{return 'unavailable';}
}

// Optional Cloudflare binding. Always admit payment proofs, cancellation and privacy commands.
// Rate keys are domain-separated and do not expose raw Telegram IDs.
export async function throttled(env,u){
  if(!env.ASTRA_RATE_LIMIT||u.pre_checkout_query||u.message?.successful_payment||u.message?.refunded_payment)return false;
  const text=u.message?.text?.trim();
  if(['/stop','/cancel','/delete','/privacy','/paysupport'].includes(text)||
     /^(?:erase3:\d{1,12}:[a-f0-9]{24}|shell:(?:privacy|consent28:stop|notifications:disable|v:cancel:[a-f0-9]{24}))$/.test(u.callback_query?.data||''))return false;
  const id=u.message?.from?.id??u.callback_query?.from?.id;
  const key=await keyed({...env,ASTRA_RESULT_KEY:env.ASTRA_BONUS_FENCE_KEY},'astra3:rate',id);
  const verdict=await env.ASTRA_RATE_LIMIT.limit({key});
  if(typeof verdict?.success!=='boolean')throw Error('RATE_LIMIT_UNAVAILABLE');
  return !verdict.success;
}
