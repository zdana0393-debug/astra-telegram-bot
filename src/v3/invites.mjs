// Bundled verbatim by scripts/ux3.mjs. Only aggregate, surviving contracts.
// Retained ledger entries after the invitee deletes their profile are not names
// or contacts and must not be used to reconstruct a removed relationship.
export async function invitationSummary3(env,id){
  const clock=env.v3Clock;
  if(clock?.id!==id || !clock.generation)return '';
  try{
    const row=await env.DB.prepare(
      "SELECT count(*) FILTER(WHERE status='pending') AS pending, "+
      "count(*) FILTER(WHERE status='paid') AS paid "+
      "FROM astra_bonus_referrals26 WHERE inviter=? AND inviter_generation=? "+
      "AND EXISTS(SELECT 1 FROM astra_user_policy WHERE telegram_id=? AND generation=?)"
    ).bind(id,clock.generation,id,clock.generation).first();
    if(!Number.isSafeInteger(row?.pending)||!Number.isSafeInteger(row.paid))throw Error('INVITES_UNAVAILABLE');
    return '\n\nПриглашения в действующих профилях\nВ ожидании · '+row.pending+
      '\nПодтверждено с начислением · '+row.paid+
      '\nВсе начисления, включая прежние, видны в истории пыли.';
  }catch{
    return '\n\nСчётчики приглашений временно недоступны. Начисления можно проверить в истории пыли.';
  }
}
