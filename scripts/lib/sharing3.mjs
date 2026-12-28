// Adapt the pinned 2.x functions without changing the historical releases.
export function sharing3(source){
  let code=source;
  const patch=(from,to,n=1)=>{
    if(code.split(from).length!==n+1)throw Error('SHARING_3_ANCHOR '+from.slice(0,55));
    code=code.split(from).join(to);
  };
  const invite='async function invite(env,id){const s=await rewardState04(env);';
  patch(invite,invite+`
    const code=await Astra3.inviteCode3(env,id);
    if(!code)return screen(env,id,'Пригласить друга','Не удалось сформировать ссылку. Откройте /start и повторите попытку.',[],'dust');
    const link='https://t.me/'+botUsername(env)+'?start='+code;`);
  patch("https://t.me/'+botUsername(env)+'?start=ref_'+id,[[button('История пыли','dust:history')]]",
    "'+link,[[{text:'Поделиться ссылкой',url:'https://t.me/share/url?url='+encodeURIComponent(link)}],[button('История пыли','dust:history')]]");
  // Historical helper functions must not emit an old-style link either.
  patch('https://t.me/${botUsername(env)}?start=ref_${id}',
    "${await privateInviteUrl3(env,id)}",3);
  patch('async function legacyInvite(env,id) {',`async function privateInviteUrl3(env,id){
    const token=await Astra3.inviteCode3(env,id);
    return token?'https://t.me/'+botUsername(env)+'?start='+token:'Ссылка временно недоступна.';
  }
  async function legacyInvite(env,id) {`);
  // Retain already issued ref_ links. Check eligibility atomically with the
  // first INSERT and never transfer a new link to a re-registered inviter.
  const begin=code.indexOf("async function createUser(env,id,referral=''){");
  const end=code.indexOf(' await syncBonusOwner26(env,id);await bonusCommand26',begin);
  if(begin<0||end<=begin||end-begin>850)throw Error('SHARING_3_REGISTRATION');
  patch(code.slice(begin,end),`async function createUser(env,id,referral=''){
    let u=await getUser(env,id);
    if(!u){
      const old=/^ref_[0-9]{1,17}$/.test(referral)?Number(referral.slice(4)):0;
      const generation=await Astra3.openInvite3(env,referral);
      const validOld=Number.isSafeInteger(old)&&old>0&&old<2**52?old:null;
      await env.DB.prepare(\`INSERT OR IGNORE INTO astra_users(telegram_id,referrer_id,created_at,notifications_enabled)
        VALUES(?,(SELECT u.telegram_id FROM astra_users u JOIN astra_user_policy p USING(telegram_id)
          WHERE u.telegram_id=coalesce(?,(SELECT telegram_id FROM astra_user_policy WHERE generation=?))
          AND u.telegram_id<>? AND u.zodiac IS NOT NULL),?,0)\`)
        .bind(id,validOld,generation,id,new Date().toISOString().slice(0,19).replace('T',' ')).run();
    }
`);
  patch("async function tg(env, method, args) {","async function tg(env, method, args) {\n  args=Astra3.outgoing3(method,args);");
  patch('async function starsApi(env,method,args,timeout=4000){',
    'async function starsApi(env,method,args,timeout=4000){args=Astra3.outgoing3(method,args);');
  patch('const ops=env[OPS25];if(ops&&ops.count>=(material?42:45))',
    'body=Astra3.outgoing3(method,body);const ops=env[OPS25];if(ops&&ops.count>=(material?42:45))');
  patch("JSON.stringify({chat_id:id,text,...(rows.length?{reply_markup:{inline_keyboard:rows}}:{})})",
    "JSON.stringify(Astra3.outgoing3('sendMessage',{chat_id:id,text,...(rows.length?{reply_markup:{inline_keyboard:rows}}:{})}))");
  patch('if (!response.ok || !data.ok) {',"if (!response.ok || data?.ok!==true) {");
  patch('error.telegramCode = data.error_code || response.status;','error.telegramCode = Number(data?.error_code) || response.status;');
  patch('async function callback(env,q,updateId){',`async function callback(env,q,updateId){
    if(!env.v3Clock?.generation){
      try{await tg(env,'answerCallbackQuery',{callback_query_id:q.id})}catch{}
      return send(env,q.from.id,'Профиль недоступен. Для создания профиля отправьте /start.');
    }`);
  return code;
}
