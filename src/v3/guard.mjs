// Only inspect Telegram's envelope here. Economic operations still check their own proofs.
const enc = new TextEncoder();
const isId = n => Number.isSafeInteger(n) && n>0 && n<2**52;
const clean = m => !(m.sender_chat || m.via_bot || m.forward_origin || m.forward_date ||
  m.forward_from || m.forward_from_chat || m.is_automatic_forward || m.business_connection_id);
const personal = (chat,from) => chat?.type==='private' && isId(chat.id) &&
  chat.id===from?.id && from.is_bot===false;

export function supportedUpdate(u) {
  if (!u || !Number.isSafeInteger(u.update_id) || u.update_id<0 ||
      [u.message,u.callback_query,u.pre_checkout_query].filter(Boolean).length!==1 ||
      u.edited_message || u.channel_post || u.business_message) return false;
  const q=u.callback_query, p=u.pre_checkout_query, m=u.message;
  if(p) return isId(p.from?.id) && !p.from.is_bot && typeof p.id==='string' && p.id.length>0 && p.id.length<=256;
  if(q) return personal(q.message?.chat,q.from) && clean(q.message) &&
      isId(q.message.message_id) && typeof q.id==='string' && q.id.length>0 && q.id.length<=256 &&
      typeof q.data==='string' && q.data.length>0 && enc.encode(q.data).length<=64 &&
      !/[\x00-\x1f\x7f]/.test(q.data) && !q.inline_message_id;
  if(!clean(m)) return false;
  // RefundedPayment may be emitted by Telegram as a service message without a user sender.
  if(m.refunded_payment) return !m.successful_payment && m.chat?.type==='private' && isId(m.chat.id);
  if(!personal(m.chat,m.from))return false;
  return !!m.successful_payment || (typeof m.text==='string' && m.text.length>0 &&
      m.text.length<=8192 && !m.text.includes('\0'));
}

export function matches(actual,expected) {
  if(typeof actual!=='string'||typeof expected!=='string'||!expected||actual.length>1024||expected.length>1024)return false;
  let diff=actual.length^expected.length;
  for(let i=0;i<expected.length;i++) diff|=(actual.charCodeAt(i)||0)^expected.charCodeAt(i);
  return diff===0;
}

export async function readJson(request,limit=128*1024) {
  const reject=status=>new Response('Invalid request',{status,headers:{'Cache-Control':'no-store'}});
  const length=request.headers.get('Content-Length');
  if(length && (!/^\d+$/.test(length)||Number(length)>limit))return reject(413);
  if(!request.body || request.headers.has('Content-Encoding'))return reject(400);
  const reader=request.body.getReader(),decoder=new TextDecoder('utf-8',{fatal:true});
  let text='',size=0;
  try {
    for(;;) {
      const {value,done}=await reader.read();
      if(done)break;
      size+=value.byteLength;
      if(size>limit){await reader.cancel();return reject(413);}
      text+=decoder.decode(value,{stream:true});
    }
    const data=JSON.parse(text+decoder.decode());
    return data && typeof data==='object' && !Array.isArray(data) ? data : reject(400);
  }catch{return reject(400);}
  finally{reader.releaseLock();}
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
  const zone=profile?.zone||moscow, now=Date.now();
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
     /^(?:erase3:|shell:(?:consent28:stop|notifications:disable|v:cancel:))/.test(u.callback_query?.data||''))return false;
  const id=u.message?.from?.id??u.callback_query?.from?.id;
  const key=await keyed({...env,ASTRA_RESULT_KEY:env.ASTRA_BONUS_FENCE_KEY},'astra3:rate',id);
  const verdict=await env.ASTRA_RATE_LIMIT.limit({key});
  if(typeof verdict?.success!=='boolean')throw Error('RATE_LIMIT_UNAVAILABLE');
  return !verdict.success;
}
