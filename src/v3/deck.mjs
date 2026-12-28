import {deckPlates3} from './deck-plates.mjs';

// A single read at the last possible moment. A paid result may become inaccessible
// between text delivery and this optional album (profile deletion, generation change).
const owned = 'SELECT 1 AS ok FROM astra_tarot25_purchases29 p '+
  'JOIN astra_users u ON u.telegram_id=p.telegram_id '+
  'JOIN astra_user_policy g ON g.telegram_id=u.telegram_id AND g.generation=p.generation '+
  'WHERE p.offer_id=? AND p.telegram_id=? AND p.generation=? AND p.snapshot_json=? AND p.result=?';

function jpeg(base64) {
  if (typeof Uint8Array.fromBase64==='function') return Uint8Array.fromBase64(base64);
  const data=atob(base64), bytes=new Uint8Array(data.length);
  for(let i=0;i<data.length;i++)bytes[i]=data.charCodeAt(i);
  return bytes;
}

function album(id,cards){
  if(!Array.isArray(cards)||!cards.length||cards.length>10)throw Error('DECK_SIZE');
  const form=new FormData(), seen=new Set();
  form.set('chat_id',String(id));
  form.set('protect_content','true');
  const items=cards.map(({card_id,reversed},index)=>{
    if(!Object.hasOwn(deckPlates3,card_id)||seen.has(card_id)||typeof reversed!=='boolean')throw Error('DECK_CARD');
    seen.add(card_id);
    const [name,encoded]=deckPlates3[card_id];
    const key=cards.length===1?'photo':'plate'+index;
    const caption='Карта '+(index+1)+' · '+name+' · '+(reversed?'перевёрнутое положение':'прямое положение');
    form.set(key,new Blob([jpeg(encoded)],{type:'image/jpeg'}),key+'.jpg');
    return {type:'photo',media:'attach://'+key,caption};
  });
  if(items.length===1)form.set('caption',items[0].caption);
  else form.set('media',JSON.stringify(items));
  return form;
}

function accepted(response,id,count){
  const replies=count===1?[response]:response;
  if(!Array.isArray(replies)||replies.length!==count)return false;
  const mids=new Set();
  for(const m of replies) {
    if(!Number.isSafeInteger(m?.message_id)||m.message_id<1||mids.has(m.message_id)||
       m.chat?.id!==id||m.chat?.type!=='private'||!Array.isArray(m.photo)||!m.photo.length||
       m.photo.some(p=>typeof p?.file_id!=='string'||!p.file_id))return false;
    mids.add(m.message_id);
  }
  return true;
}

// Called by paidArtHost only if the private deck is inactive. The host passes
// the frozen snapshot reader and the metered Telegram transport. No writes,
// URL inputs, question text, substituting another deck, or automatic retry.
export async function sendDeck3(env,actor,material,validateSnapshot,send){
  if(env?.ASTRA_DECK3_ENABLED!=='true')return {state:'disabled',http:0};
  if(!material?.snapshot)return {state:'legacy_text_only',http:0};
  let attempted=false;
  try {
    const id=actor?.telegram_id, generation=actor?.generation;
    const {snapshot,snapshot_json:json,result,offer_id:offer}=material;
    if(!Number.isSafeInteger(id)||id<=0||id>=2**52||typeof generation!=='string'||!generation||
       id!==material.telegram_id||generation!==material.generation||typeof offer!=='string'||
       !/^[a-f0-9]{32}$/.test(offer)||typeof send!=='function'||typeof json!=='string'||json.length>300000||
       result!==snapshot.text||validateSnapshot(snapshot)!==true||JSON.stringify(snapshot)!==json)
      return {state:'unavailable',http:0};
    const form=album(id,snapshot.cards), count=snapshot.cards.length;
    const row=await env.DB.prepare(owned).bind(offer,id,generation,json,result).first();
    if(row?.ok!==1)return {state:'unavailable',http:0};
    attempted=true;
    const ack=await send(count===1?'sendPhoto':'sendMediaGroup',form);
    return accepted(ack,id,count)?{state:'sent',http:1,cards:count}:{state:'unknown',http:1};
  } catch(err) {
    if(err?.code==='UI_OPERATION_BUDGET')return {state:'deferred',http:0};
    if(!attempted)return {state:'unavailable',http:0};
    const code=err?.telegramCode;
    return {state:code===429?'rate_limited':code>=400&&code<500?'rejected':'unknown',http:1};
  }
}
