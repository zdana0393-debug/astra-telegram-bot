// Only new invoices use the 0036 catalog. Keep every historical order, FK,
// receipt and tombstone in its original table. No DML in either migration.
const tables=['astra_payment_orders26','astra_payment_receipts26'];
const copies=[...tables,'idx_payment_orders26_owner','astra_orders_index_new26','astra_orders_unindex_new26',
  'astra_payment_erase26','astra_payment_order_snapshot26','astra_payment_purge26','astra_payment_purge_closed26',
  'astra_payment_receipt_guard26','astra_payment_receipt_immutable26','astra_payment_receipt_post26'];
const interfaces=['astra_all_orders26','astra_all_receipts26','astra_orders_insert26','astra_orders_update26',
  'astra_orders_delete26','astra_receipts_insert26'];
const target=s=>s.replaceAll('astra_payment_orders26','astra_payment_orders36')
  .replaceAll('astra_payment_receipts26','astra_payment_receipts36');
const check=condition=>"SELECT json_extract(CASE WHEN ("+condition+") THEN '{}' ELSE 'STARS36_INVALID' END,'$.ok')";
const requireDDL=objects=>objects.map(o=>check("EXISTS(SELECT 1 FROM sqlite_master WHERE name='"+o.name+
  "' AND type='"+o.type+"' AND sql='"+o.sql.replaceAll("'","''")+"')"));
function once(text,old,next) {
  const parts=text.split(old);
  if(parts.length!==2)throw Error('STARS36_ANCHOR '+old.slice(0,45));
  return parts.join(next);
}
function clone(o) {
  const name=o.name.replace('26','36');
  let sql=target(o.sql.replace(o.name,name));
  if(o.name===tables[0]){
    sql=once(sql,'stars-pack-v2','stars-pack-v3');
    for(const [old,next] of [[40,48],[110,132],[240,288]])sql=once(sql,'dust='+old,'dust='+next);
  }
  if(o.name==='astra_payment_order_snapshot26'){
    sql=once(sql,'WHEN NEW.order_id','WHEN (NEW.owner_id IS NOT NULL AND NEW.owner_id IS NOT OLD.owner_id) OR (OLD.precheckout_id IS NOT NULL AND NEW.precheckout_id IS NOT OLD.precheckout_id) OR NEW.order_id');
  }
  if(o.name==='astra_payment_receipt_guard26'){
    sql=once(sql,"SELECT CASE WHEN NEW.credited_dust<>",`SELECT CASE WHEN NEW.credited_dust>0 AND (
   EXISTS(SELECT 1 FROM astra_wallet_ledger WHERE idempotency_key='stars:'||NEW.charge_hash)
   OR NOT EXISTS(SELECT 1 FROM astra_users WHERE telegram_id=NEW.payer_id AND typeof(balance)='integer'
       AND balance BETWEEN 0 AND 9007199254740991-NEW.credited_dust))
   THEN RAISE(ABORT,'STARS36_BALANCE') END;
 SELECT CASE WHEN NEW.credited_dust<>`);
  }
  if(o.name==='astra_payment_receipt_post26'){
    sql=once(sql,' UPDATE astra_all_orders26 SET status=',` SELECT CASE WHEN NEW.credited_dust>0 AND changes()<>1 THEN RAISE(ABORT,'STARS36_LEDGER') END;
 UPDATE astra_all_orders26 SET status=`);
  }
  return {type:o.type,name,sql};
}
function expand(o){
  let sql=o.sql;
  if(o.type==='view'){
    const branch=sql.split(' UNION ALL ')[1];
    if(!branch||branch===target(branch))throw Error('STARS36_VIEW');
    sql+=' UNION ALL '+target(branch);
  }else if(o.name==='astra_orders_insert26'){
    // New writes only. The old views continue to read all historical prices.
    sql=target(sql);
  }else{
    const clause=sql.split('\n').at(-2);
    if(!clause||clause===target(clause))throw Error('STARS36_ROUTING');
    sql=once(sql,'\nEND','\n'+target(clause)+'\nEND');
    if(o.name==='astra_orders_update26'){
      sql=once(sql,' BEGIN\n',` BEGIN
 SELECT CASE WHEN NEW.precheckout_id IS NOT NULL AND NEW.precheckout_id IS NOT OLD.precheckout_id
   AND EXISTS(SELECT 1 FROM astra_all_orders26 WHERE precheckout_id=NEW.precheckout_id AND order_id<>OLD.order_id)
   THEN RAISE(ABORT,'STARS36_PRECHECKOUT') END;
`);
    }
  }
  return {type:o.type,name:o.name,sql};
}
const guard={name:'astra_payment_order_guard36',type:'trigger',sql:`CREATE TRIGGER astra_payment_order_guard36 BEFORE INSERT ON astra_payment_orders36 BEGIN
 SELECT CASE WHEN NEW.owner_id IS NOT NEW.payer_id OR NEW.status<>'created' OR NEW.delivery<>'pending'
  OR NEW.invoice_lease IS NOT NULL OR NEW.precheckout_id IS NOT NULL OR NEW.payload<>'a24:'||NEW.order_id
  OR NOT EXISTS(SELECT 1 FROM astra_user_policy WHERE telegram_id=NEW.payer_id)
  OR NOT EXISTS(SELECT 1 FROM astra_policy WHERE singleton=1 AND stars_enabled=1 AND payment_scope=NEW.scope
    AND terms_version=NEW.terms_version AND retention_days=NEW.retention_days)
  OR EXISTS(SELECT 1 FROM astra_all_orders26 WHERE order_id=NEW.order_id OR payload=NEW.payload
    OR (payer_id=NEW.payer_id AND request_key=NEW.request_key))
 THEN RAISE(ABORT,'STARS36_ORDER') END;
END`};
export function stars36(full35){
  const map=new Map(full35.map(o=>[o.name,o]));
  const from=names=>names.map(name=>{
    if(!map.has(name))throw Error('STARS36_SOURCE');
    return map.get(name);
  });
  const base=from(copies),old=from(interfaces),fresh=old.map(expand);
  const added=[...base.map(clone),guard];
  if(added.some(o=>map.has(o.name)))throw Error('STARS36_EXISTS');
  const full=full35.filter(o=>!interfaces.includes(o.name)).concat(fresh,added)
    .sort((a,b)=>a.name<b.name?-1:a.name>b.name?1:0);
  const views=objects=>[...interfaces.slice(0,2).map(name=>'DROP VIEW '+name),...objects.map(o=>o.sql)];
  return {full,before:requireDDL([...base,...old]),
    after:[...added.slice(0,2).map(o=>o.sql),...views(fresh),...added.slice(2).map(o=>o.sql)],
    rollback:[...requireDDL([...base,...fresh,...added]),check('NOT EXISTS(SELECT 1 FROM astra_payment_orders36) AND NOT EXISTS(SELECT 1 FROM astra_payment_receipts36)'),
      ...views(old),...added.slice().reverse().map(o=>'DROP '+o.type.toUpperCase()+' '+o.name)]};
}

export function starChecks36(sql){
  return sql.trimEnd()+`
SELECT 'v3/stars36_orders' AS check_name,count(*) AS violations FROM astra_payment_orders36 o
 WHERE o.price_version<>'stars-pack-v3' OR o.package<>o.xtr OR o.dust<>CASE o.xtr WHEN 10 THEN 48 WHEN 25 THEN 132 WHEN 50 THEN 288 ELSE -1 END
 OR NOT EXISTS(SELECT 1 FROM astra_payment_order_index26 i WHERE i.order_id=o.order_id)
 OR (o.owner_id IS NOT NULL AND o.owner_id<>o.payer_id)
 OR (SELECT count(*) FROM astra_all_orders26 x WHERE x.order_id=o.order_id OR x.payload=o.payload
    OR (x.payer_id=o.payer_id AND x.request_key=o.request_key))<>1;
SELECT 'v3/stars36_receipts' AS check_name,count(*) AS violations FROM astra_payment_receipts36 r
 WHERE NOT EXISTS(SELECT 1 FROM astra_payment_orders36 o JOIN astra_payment_tombstones t ON t.charge_hash=r.charge_hash
   WHERE o.order_id=r.order_id AND o.payer_id=r.payer_id AND o.xtr=r.xtr AND o.dust=r.dust
     AND t.xtr=r.xtr AND t.dust=r.dust AND t.credited_dust=r.credited_dust AND t.scope=o.scope
     AND r.currency='XTR' AND r.credited_dust IN(0,r.dust)
     AND (r.kind='paid' OR (r.kind='refunded' AND r.credited_dust=0 AND t.refunded=1))
     AND (o.owner_id IS NULL OR r.credited_dust=0 OR EXISTS(SELECT 1 FROM astra_wallet_ledger l
       WHERE l.idempotency_key='stars:'||r.charge_hash AND l.telegram_id=r.payer_id
         AND l.reason='payment:stars' AND l.delta=r.credited_dust AND l.operation_id IS NULL)));
`;
}

// A short-lived offer binds a single purchase to the profile, catalog and
// exact terms. Its key is independent of message delivery and retry IDs.
async function starConsent36(env,id,p,pack,nonce) {
  if(!pack||env.v3Clock?.id!==id||!env.v3Clock.generation)throw Error('STARS36_PROFILE');
  const signature=await Astra3.digest(env,['stars-pack-v3',id,env.v3Clock.generation,p.payment_scope,
    p.verified_bot_id,p.terms_version,p.support,p.retention_days,pack.xtr,pack.dust,nonce]);
  return nonce+signature.slice(0,24);
}

export function starWorker36(code){
  const swap=(from,to)=>{code=once(code,from,to);};
  for(const name of ['STAR_PACKAGES','STARS_PACKAGES26']){
    swap('const '+name+'=Object.freeze({10:{xtr:10,dust:40},25:{xtr:25,dust:110},50:{xtr:50,dust:240}});',
      'const '+name+'=Object.freeze({10:{xtr:10,dust:48},25:{xtr:25,dust:132},50:{xtr:50,dust:288}});');
  }
  code=code.replaceAll('10 XTR → 40 ✨','10 XTR → 48 ✨').replaceAll('25 XTR → 110 ✨','25 XTR → 132 ✨')
    .replaceAll('50 XTR → 240 ✨','50 XTR → 288 ✨').replaceAll('25 → 110; 50 → 240','25 → 132; 50 → 288')
    .replaceAll('stars:buy26:${key}','stars:buy36:${key}');
  swap('Пакеты Stars: 10 XTR → 48 ✨','Новые пакеты Stars (+20% пыли): 10 XTR → 48 ✨');
  swap('Одноразовые пакеты звёздной пыли.','В новых пакетах на 20% больше пыли за те же Stars. Старые счета сохраняют свою сумму.');
  swap('async function starsRoute(env,id,page,q){',starConsent36.toString()+'\nasync function starsRoute(env,id,page,q){');
  swap('const buy=/^stars:buy26:(10|25|50)$/.exec(page);','const buy=/^stars:buy(?:26|36)?:(10|25|50)$/.exec(page);');
  swap('if(buy){const token=(await chargeHash(p.terms_version)).slice(0,12),pack=STAR_PACKAGES[buy[1]];',
    `if(buy){const nonce=Math.floor(Date.now()/1000).toString(36).padStart(7,'0')+crypto.randomUUID().replaceAll('-','').slice(0,9),pack=STAR_PACKAGES[buy[1]],token=await starConsent36(env,id,p,pack,nonce);`);
  swap('stars:accept26:${buy[1]}:${token}','stars:accept36:${buy[1]}:${token}');
  const start=code.indexOf('  const consent=/^stars:accept26:'),end=code.indexOf('  const order=await createStarOrder(',start);
  if(start<0||end<start||end-start>1000)throw Error('STARS36_CONSENT');
  swap(code.slice(start,end),`  const consent=/^stars:accept36:(10|25|50):([a-z0-9]{7}[a-f0-9]{33})$/.exec(page);
  const stamp=consent&&parseInt(consent[2].slice(0,7),36),now36=Math.floor(Date.now()/1000);
  if(!consent||!Number.isSafeInteger(q?.message?.message_id)||q.message.message_id<1||
    stamp>now36||now36-stamp>900||!Astra3.matches(consent[2],await starConsent36(env,id,p,STAR_PACKAGES[consent[1]],consent[2].slice(0,16))))
    return screen(env,id,'Предложение обновилось','Новый счёт не создан. Уже выставленные счета сохраняют свои суммы. Проверьте историю перед новой покупкой.',[[button('Мои платежи','stars:history')],[button('Проверить пакеты','dust:shop')]],'dust');
  const key='stars-pack-v3:'+consent[1]+':'+consent[2];
`);
  swap('||/^stars:(?:buy26:',"||/^stars:(?:buy36:(?:10|25|50)|accept36:(?:10|25|50):[a-z0-9]{7}[a-f0-9]{33})$/.test(page||'')||/^stars:(?:buy26:");
  swap("'stars-pack-v2',?,?,?,? WHERE EXISTS(SELECT 1 FROM astra_users WHERE telegram_id=?)",
       "'stars-pack-v3',?,?,?,? WHERE EXISTS(SELECT 1 FROM astra_user_policy WHERE telegram_id=? AND generation=?)");
  const a=code.indexOf('async function createStarOrder('),b=code.indexOf('async function sendStarInvoice(',a);
  if(a<0||b<a)throw Error('STARS36_ORDER');
  const create=code.slice(a,b);
  swap(create,once(once(create,",owner).run();",",owner,env.v3Clock.generation).run();"),
    'if(saved.package!==Number(pack)',"if(saved.price_version!=='stars-pack-v3'||saved.xtr!==price.xtr||saved.dust!==price.dust||saved.owner_id!==owner||saved.package!==Number(pack)"));
  return code;
}
