// These functions are inserted into the Worker after the 0034 adapters.
// Keep the signed navigation, eligibility checks and wallet mutations there.
function rewardText04(active) {
  return active
    ? 'Новому профилю — 6 ✨. За первый активный вход по будням +2 ✨, в субботу и воскресенье +3 ✨ автоматически.'
    : 'Новому профилю — 3 ✨. Подарок дня по кнопке — 2 ✨ один раз за местную дату.';
}

function missingProfile35(env,id) {
  return screen(env,id,'Профиль недоступен','Откройте /start и выберите знак.',[],'home');
}

async function rewardView35(env,id) {
  const state=await rewardState04(env),day=Astra3.today(env);
  const row=await env.DB.prepare(`WITH claimed(kind) AS (
    SELECT kind FROM astra_bonus_awards26 WHERE telegram_id=?1 AND kind IN('first3','thirty','channel','legacy_channel')
    UNION ALL SELECT kind FROM astra_reward_claims WHERE telegram_id=?1 AND kind IN('first3','thirty')
    UNION ALL SELECT f.purpose FROM astra_bonus_aliases26 a JOIN astra_bonus_fences26 f
      ON f.key_id=a.key_id AND f.subject_hash=a.owner_hash
      WHERE a.telegram_id=?1 AND f.expires_at>?4 AND
        ((f.purpose IN('first3','thirty','channel') AND f.reference='once') OR (f.purpose='daily' AND f.reference=?2))
  )
  SELECT u.balance,u.channel_rewarded,
    coalesce((SELECT debt FROM astra_refund_accounts WHERE payer_id=?1),0) AS debt,
    (SELECT count(*) FROM astra_bonus_days26 WHERE telegram_id=?1) AS total,
    coalesce((SELECT streak FROM astra_bonus_days26 WHERE telegram_id=?1 AND day IN(?2,date(?2,'-1 day'))
      ORDER BY day DESC LIMIT 1),0) AS streak,
    EXISTS(SELECT 1 FROM claimed WHERE kind='first3') AS first3,
    EXISTS(SELECT 1 FROM claimed WHERE kind='thirty') AS thirty,
    EXISTS(SELECT 1 FROM claimed WHERE kind IN('channel','legacy_channel')) AS channel,
    EXISTS(SELECT 1 FROM claimed WHERE kind='daily') AS taken,
    (SELECT coalesce(sum(d.amount),0) FROM astra_bonus_awards26 a
      JOIN astra_debt_repayments d ON d.generation=a.generation AND d.payer_id=a.telegram_id
        AND d.ledger_key IN(a.award_id,'boost35:'||a.award_id)
      WHERE a.telegram_id=?1 AND a.day=?2 AND a.kind IN('daily','legacy_daily')) AS repaid,
    (SELECT coalesce(sum(a.amount+coalesce(b.delta,0)),0) FROM astra_bonus_awards26 a
      LEFT JOIN astra_wallet_ledger b ON b.idempotency_key='boost35:'||a.award_id
        AND b.telegram_id=a.telegram_id AND b.reason='reward:boost35:'||a.kind
      WHERE a.telegram_id=?1 AND a.day=?2 AND a.kind IN('daily','legacy_daily')) AS earned
  FROM astra_users u JOIN astra_user_policy p USING(telegram_id)
  WHERE u.telegram_id=?1 AND p.generation=?3`).bind(id,day,env.v3Clock?.generation??null,bonusNow26()).first();
  if(!row)return null;
  return {...state,...row,day,zone:env.v3Clock.zone,showRates:state.available&&row.debt===0,
    channelTaken:Boolean(row.channel_rewarded||row.channel),giftTaken:Boolean(row.earned||row.taken)};
}

function progress35(s) {
  if(!s.active||!s.showRates)return '';
  const steps=[{left:7-s.streak%7,amount:5,label:'за 7 дней подряд'}];
  if(!s.first3&&s.streak<3)steps.push({left:3-s.streak,amount:4,label:'за первые 3 дня подряд'});
  if(!s.thirty&&s.total<30)steps.push({left:30-s.total,amount:8,label:'за 30 разных дней'});
  const left=Math.min(...steps.map(x=>x.left));
  const next=steps.filter(x=>x.left===left);
  const suffix=left===1?'день':left<5?'дня':'дней';
  const consecutive=next.some(x=>x.amount!==8);
  return 'Ещё '+left+' '+suffix+(consecutive?' подряд':' с посещением')+' до награды '+
    next.map(x=>'+'+x.amount+' ✨ '+x.label).join(' и ')+'.';
}

function giftStatus35(s) {
  const lines=[s.day+' · '+s.zone];
  if(s.earned)lines.push((s.active?'Сегодня за вход':'Подарок за сегодня')+' · +'+s.earned+' ✨. Повторного начисления нет.');
  else if(s.taken)lines.push('Сегодняшний подарок уже учтён. Повторного начисления нет.');
  else if(s.showRates)lines.push(s.active?'За вход сегодня пока 0 ✨.':'Сегодня подарок ещё не начислен.');
  if(s.repaid)lines.push('Из подарка на погашение долга по возврату ушло '+s.repaid+' ✨.');
  if(!s.available)lines.push(rewardPause04(s).trim());
  if(s.debt>0)lines.push(debtText04(s.debt).trim());
  if(s.active)lines.push('Серия · '+s.streak+' дн.   Всего · '+s.total+' дн.');
  return [...lines,progress35(s)].filter(Boolean).join('\n');
}

function prices35() {
  return [
    'Бесплатно · гороскоп, число дня, фаза Луны, карта дня и базовый портрет.',
    '🌙 Расширенный гороскоп · 4 ✨ за дату',
    '🃏 Таро\n3 карты · 5 ✨ за базовый расклад или 8 ✨ за тематический\n5 карт · 14 ✨\n7 карт · 21 ✨\n10 карт · 32 ✨',
    '🪞 Подробный портрет · 10 ✨\nСовместимость · 12 ✨ за базовый отчёт или 20 ✨ за подробный. После базового отчёта с теми же ответами оплачивается только разница.',
    '🪐 Натальная карта · 49 ✨. Одна поправка в течение 24 часов бесплатна.'
  ].join('\n\n');
}

async function bonus(env,id) {
  const p=await readPolicy(env);
  if(!p.activated&&await legacyDay3(env,id))await bonusCommand26(env,id,'legacy_daily',{day:Astra3.today(env)});
  const s=await rewardView35(env,id);
  if(!s)return missingProfile35(env,id);
  const note=s.showRates?(s.active?'По будням за первый активный вход +2 ✨, в выходные +3 ✨. Начисляется автоматически.':
    'Один подарок в день по кнопке — 2 ✨.'):'';
  return screen(env,id,'🎁 Подарок дня',[giftStatus35(s),note,'Баланс · '+s.balance+' ✨',
    'После смены часового пояса возможна пауза до 20 часов с последнего подарка.'].filter(Boolean).join('\n\n'),
    [[button('История пыли','dust:history'),button('Активные дни','dust:activity')]],'dust');
}

async function invite(env,id) {
  const s=await rewardView35(env,id),code=await Astra3.inviteCode3(env,id);
  if(!s||!code)return screen(env,id,'Пригласить друга','Не удалось сформировать ссылку. Откройте /start и повторите попытку.',[],'dust');
  const link='https://t.me/'+botUsername(env)+'?start='+code;
  const terms=!s.showRates?rewardPause04(s).trim()+debtText04(s.debt):
    s.active?'Новый друг регистрируется по вашей ссылке и выбирает знак. Вам +10 ✨, ему +4 ✨.'+
      (channelName(env)?' За его первую подтверждённую подписку на канал вам ещё +5 ✨.':''):
      'За нового друга после регистрации по вашей ссылке и выбора знака вам +5 ✨.';
  return screen(env,id,'Пригласить друга',terms+'\n\nПовторный вход друга не считается приглашением. Ранее оформленные приглашения сохраняют свои условия.'+
    await invitationSummary3(env,id)+'\n\nВаша ссылка\n'+link,
    [[{text:'Поделиться ссылкой',url:'https://t.me/share/url?url='+encodeURIComponent(link)}],[button('История пыли','dust:history')]],'dust');
}

async function channelMenu(env,id) {
  const c=channelName(env);
  if(!c)return screen(env,id,'Канал Астры','Канал пока не подключён. Бесплатные материалы доступны без подписки.',[],'dust');
  const s=await rewardView35(env,id);
  if(!s)return missingProfile35(env,id);
  const terms=s.channelTaken?'Бонус за подписку уже учтён. Повторного начисления нет.':
    s.showRates?'Первая подтверждённая подписка · +'+(s.active?15:5)+' ✨.'+
      (s.active?' Если вы пришли по приглашению, вашему другу может добавиться ещё +5 ✨.':''):'';
  const rows=[[{text:'Открыть канал',url:'https://t.me/'+c.slice(1)}]];
  if(s.available&&!s.channelTaken)rows.push([{text:'Проверить подписку',callback_data:'channel:check'}]);
  rows.push([button('История пыли','dust:history')]);
  return screen(env,id,'Канал Астры',[c,terms,rewardPause04(s).trim(),debtText04(s.debt).trim(),
    'Бесплатные материалы доступны без подписки.'].filter(Boolean).join('\n\n'),rows,'dust');
}

async function economyDust(env,id,u) {
  const s=await rewardView35(env,id);
  if(!s)return missingProfile35(env,id);
  const social=[button('Пригласить друга','invite')];
  if(channelName(env))social.push(button('Подписка на канал','channel'));
  const rows=[[button('🎁 Подарок дня','gift'),button('Активные дни','dust:activity')],
    [button('История пыли','dust:history'),button('Цены в пыли','trust:dust')],social];
  if(await shopAvailable04(env))rows.push([button('Магазин Stars','dust:shop')]);
  rows.push([button('Мои платежи','stars:history'),button('Помощь с оплатой','stars:support')]);
  return screen(env,id,'✨ Баланс и бонусы',['Баланс · '+s.balance+' ✨',giftStatus35(s),
    s.showRates&&!s.active?rewardText04(false):''].filter(Boolean).join('\n\n'),rows);
}

async function economyDossier(env,id,u) {
  return activityScreen(env,id,'dossier');
}

async function activityScreen(env,id,parent) {
  const s=await rewardView35(env,id);
  if(!s)return missingProfile35(env,id);
  const details=['Баланс · '+s.balance+' ✨',giftStatus35(s)];
  if(!s.active){
    const a=await readActivity(env,id,s.day);
    details.push('Серия · '+a.streak+' дн.   Всего · '+a.total+' дн.\nЗа серии пока нет отдельных наград.');
  }else if(s.showRates){
    details.push('Первые 3 дня подряд · +4 ✨ один раз\nКаждый 7-й день подряд · +5 ✨\n30 разных дней · +8 ✨ один раз');
  }
  details.push('Считаем по вашему часовому поясу. Утреннее сообщение бота не считается входом. Пропуск прерывает серию, накопленная пыль остаётся.');
  return screen(env,id,'Активные дни',details.join('\n\n'),[[button('🎁 Подарок дня','gift'),button('История пыли',parent+':history')]],parent);
}

async function insufficient04(env,id,price,parent) {
  const s=await rewardView35(env,id);
  if(!s||s.balance>=price)return screen(env,id,'Предложение недоступно','Нового списания нет. Откройте нужный раздел заново.',[],parent);
  const text=['Нужно '+price+' ✨. У вас '+s.balance+' ✨. Не хватает '+(price-s.balance)+' ✨. Списания нет.',giftStatus35(s)];
  const rows=[[button('✨ Баланс и бонусы','dust')]];
  if(s.showRates&&!s.active&&!s.giftTaken)rows.push([button('🎁 Подарок дня','gift')]);
  if(await shopAvailable04(env))rows.push([button('Магазин Stars','dust:shop')]);
  rows.push([button('Прогноз бесплатно','forecast:read')]);
  return screen(env,id,'Не хватает пыли',text.join('\n\n'),rows,parent);
}

async function bonusFaq35(env,id,parent) {
  if(parent==='trust'){
    const note=env.ASTRA_NATAL_APPROVED==='SKY1_VALIDATED'?'':' Новые расчёты пока закрыты.';
    return screen(env,id,'Цены в пыли',prices35()+note+'\n\nПеречитывать купленное можно бесплатно.',
      [[button('✨ Баланс и бонусы','dust')],[button('Условия Stars','stars:terms'),button('Помощь с оплатой','stars:support')]]);
  }
  const s=await rewardView35(env,id);
  const text=[s?.showRates?rewardText04(s.active):s?rewardPause04(s).trim()+debtText04(s.debt):'Откройте /start, чтобы проверить доступные бонусы.',
    s?.showRates&&s.active?'Первые 3 дня подряд · +4 ✨ один раз. Каждый 7-й день подряд · +5 ✨. За 30 разных дней · +8 ✨ один раз.':'',
    'Купленное можно перечитать бесплатно. За те же ответы и тот же вариант отчёта повторной платы нет.',
    'Расходы и начисления видны в истории пыли. После удаления профиля защитные отметки о бонусах действуют до 30 дней.'];
  return screen(env,id,'Как получить и потратить пыль?',text.filter(Boolean).join('\n\n'),
    [[button('Баланс и бонусы','dust'),button('Цены в пыли','trust:dust')]],parent);
}

export function rewardsUI35(code){
  function once(anchor,target){
    const parts=code.split(anchor);
    if(!anchor||parts.length!==2)throw Error('REWARDS_UI_35_ANCHOR '+anchor.slice(0,44));
    code=parts.join(target);
  }
  const helpers=[missingProfile35,rewardView35,progress35,giftStatus35,prices35,bonusFaq35].join('\n');
  for(const fn of [rewardText04,bonus,invite,channelMenu,economyDust,economyDossier,activityScreen,insufficient04]){
    const anchor=(fn===rewardText04?'':'async ')+'function '+fn.name+'(';
    const start=code.indexOf(anchor);
    const end=code.indexOf(fn===invite?'\nasync function channelMenu(':'\n',start);
    if(start<0||end<=start)throw Error('REWARDS_UI_35_MISSING '+fn.name);
    once(code.slice(start,end),(fn===rewardText04?helpers+'\n':'')+fn.toString());
  }
  once('Нужно ли платить повторно?','Как получить и потратить пыль?');
  once('Сохранённое открывается из досье без повторной платы.','Бонусы, цены и история доступны в разделе «Баланс и бонусы».');
  const faq='if (item) return show(item[2], item[4],';
  once(faq,'if (item?.[0] === "dust") return bonusFaq35(env,id,faq ? "faq" : "trust");\n        '+faq);
  // The pre-3.0 fallback FAQ can still be reached from older screens.
  const old=code.indexOf(" ['Как получить и потратить пыль?','Начисления и расходы видны в истории.'");
  if(old<0)throw Error('REWARDS_UI_35_OLD_FAQ');
  once(code.slice(old,code.indexOf('\n',old)),
    " ['Как получить и потратить пыль?','Начисления и расходы видны в истории.','Условия подарков и начисления за сегодня доступны в /dust. '+prices35()],");
  const labels={
    legacy_initial:'Доплата за регистрацию',initial:'Доплата за регистрацию',
    legacy_daily:'Доплата к подарку дня',daily:'Доплата за выходной',
    first3:'Доплата за первые три дня',weekly:'Доплата за семь дней подряд',
    thirty:'Доплата за 30 активных дней',invitee:'Доплата за вход по приглашению'
  };
  const anchor='Object.assign(HISTORY_LABELS,HISTORY_UI_LABELS04);';
  const map=Object.fromEntries(Object.entries(labels).map(([k,v])=>['reward:boost35:'+k,v]));
  once(anchor,anchor+'\nObject.assign(HISTORY_LABELS,'+JSON.stringify(map)+');');
  return code;
}
