// The invite identifies a random, indexed profile generation, never an account
// number. A new profile for the same Telegram ID gets a different generation.
const encoder=new TextEncoder();
const label=encoder.encode('astra/invite/v3');
async function inviteKey(env){
  const raw=env.ASTRA_BONUS_FENCE_KEY;
  if(typeof raw!=='string'||raw.length>512||encoder.encode(raw).length<32)throw Error('INVITE_UNAVAILABLE');
  const secret=await crypto.subtle.importKey('raw',encoder.encode(raw),'HKDF',false,['deriveKey']);
  return crypto.subtle.deriveKey({name:'HKDF',hash:'SHA-256',salt:label,info:encoder.encode('profile-link')},
    secret,{name:'AES-GCM',length:256},false,['encrypt','decrypt']);
}
const pack=bytes=>btoa(String.fromCharCode(...bytes)).replaceAll('+','-').replaceAll('/','_').replace(/=+$/,'');

export async function inviteCode3(env,id){
  const c=env.v3Clock;
  if(c?.id!==id||typeof c.generation!=='string'||!/^[0-9a-f]{32}$/.test(c.generation))return null;
  try{
    const iv=crypto.getRandomValues(new Uint8Array(12));
    const generation=Uint8Array.from(c.generation.match(/../g),x=>parseInt(x,16));
    const data=await crypto.subtle.encrypt({name:'AES-GCM',iv,additionalData:label},await inviteKey(env),generation);
    return 'a3_'+pack([...iv,...new Uint8Array(data)]);
  }catch{return null;}
}

export async function openInvite3(env,code){
  if(typeof code!=='string'||!/^a3_[A-Za-z0-9_-]{59}$/.test(code))return null;
  try{
    const encoded=code.slice(3);
    const bytes=Uint8Array.from(atob(encoded.replaceAll('-','+').replaceAll('_','/')+'='),c=>c.charCodeAt(0));
    if(bytes.length!==44||pack(bytes)!==encoded)return null;
    const raw=await crypto.subtle.decrypt({name:'AES-GCM',iv:bytes.subarray(0,12),additionalData:label},
      await inviteKey(env),bytes.subarray(12));
    return Array.from(new Uint8Array(raw),b=>b.toString(16).padStart(2,'0')).join('');
  }catch{return null;}
}

// Telegram receives plain text, never markup templated from profile data.
// No link previews, even when displaying support, payment or invitation URLs.
export function outgoing3(method,args){
  if(!['sendMessage','sendPhoto','sendMediaGroup','sendInvoice'].includes(method))return args;
  if(args instanceof FormData){args.set('protect_content','true');return args;}
  const body={...args,protect_content:true};
  delete body.parse_mode;
  delete body.entities;
  delete body.caption_entities;
  if(method==='sendMessage')body.link_preview_options={is_disabled:true};
  return body;
}
