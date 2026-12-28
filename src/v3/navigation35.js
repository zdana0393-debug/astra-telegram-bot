// Included inside the Worker, using the same scoped DB and private update as the existing routes.
async function menu35(env,id,page) {
  if(page==='assist35')return help(env,id);
  if(!['dossier','settings35','history35','tarot-history35','self','delete35'].includes(page))return false;
  const u=await getUser(env,id);
  if(!u?.zodiac||env.v3Clock?.id!==id||u.sign_generation!==env.v3Clock.generation)
    return send(env,id,'Откройте /start и выберите знак, чтобы продолжить.');
  const day=Astra3.today(env);
  if(page==='delete35')return erase3(env,id);
  if(page==='tarot-history35')return t25Ui.saved(env,id);
  if(page==='dossier')return screen(env,id,'👤 Мой профиль',
    zodiacName(u.zodiac)+'  ·  '+u.balance+' ✨\n'+day+'  ·  '+env.v3Clock.zone,[
    [button('Мои результаты','v:list:0'),button('Натальная карта','v:natal')],
    [button('Коллекция','v:cards:0'),button('Достижения','v:awards')],
    [button('Вся история','history35'),button('Баланс и бонусы','dust')],
    [button('Настройки','settings35'),button('Помощь','assist35')]
  ]);
  if(page==='settings35'){
    const schema=await schemaConsent28(env);
    const active=schema.ready&&u.notifications_enabled&&await env.DB.prepare("SELECT 1 AS ok FROM astra_notification_consent28 WHERE telegram_id=? AND generation=? AND consent_version='daily-forecast-v1' AND consent_at IS NOT NULL AND revoked_at IS NULL").bind(id,u.sign_generation).first();
    const status=!schema.ready?'временно недоступна':!active?'выключена':deliveryPause28(env,schema)?'доставка приостановлена':'включена';
    return screen(env,id,'⚙️ Настройки','Часовой пояс · '+env.v3Clock.zone+
      '\nПодписка на утренний прогноз · '+status+
      '\n\nОткройте настройку, чтобы её изменить.',[
      [button('🔔 Утренний прогноз','notifications')],
      [button('🕐 Часовой пояс','v:zone')],
      [button('Мои данные','privacy'),button('Правила','rules')],
      [button('Помощь','assist35'),button('Об Астре','about')],
      [button('Удаление профиля…','delete35')]
    ]);
  }
  if(page==='history35')return screen(env,id,'🗂 Моя история',
    'Выберите, что открыть. За повторное чтение доступных материалов пыль не списывается.',[
    [button('🪐 Натальные карты и отчёты','v:list:0')],
    [button('🃏 Расклады Таро','tarot-history35')],
    [button('🌙 Мои прогнозы','v:forecasts:0')],
    [button('История пыли','dust:history'),button('Платежи Stars','stars:history')]
  ]);
  const draft=await env.DB.prepare('SELECT d.kind FROM astra3_drafts d JOIN astra_users p USING(telegram_id) WHERE d.telegram_id=? AND d.generation=? AND d.sign=p.zodiac AND d.expires_at>unixepoch()')
    .bind(id,u.sign_generation).first();
  const names={portrait:'портрет',pair:'совместимость',natal:'натальная карта'};
  return screen(env,id,'🪞 О себе и паре',
    'Портрет · 6 вопросов о ваших привычках. Базовый вариант бесплатный, подробный — 10 ✨.\n\n'+
    'Совместимость · две анкеты о вашей паре. Базовый отчёт — 12 ✨, подробный — 20 ✨.',[
    ...(draft?[[button('Продолжить · '+names[draft.kind],'v:resume')]]:[]),
    [button('Составить портрет','v:portrait')],
    [button('Проверить совместимость','v:pair')],
    [button('Натальная карта','v:natal'),button('Мои результаты','v:list:0')]
  ]);
}
async function guide35(env,id){
  return screen(env,id,'❔ Помощь',
    '🌙 Гороскоп · прогноз, число дня и Луна.\n🃏 Таро · бесплатная карта дня и расклады.\n🪐 Натальная карта · расчёт по времени и месту рождения.\n🪞 О себе и паре · портрет и совместимость.\n\n'+
    '✨ Баланс и бонусы · подарок дня, приглашения и пополнение.\n🗂 Моя история · карты, отчёты, прогнозы, пыль и платежи.\n👤 Мой профиль · знак, коллекция и достижения.\n⚙️ Настройки · уведомления, часовой пояс и данные.\n\n'+
    '/start — обновить меню\n/cancel — закрыть анкету\n/stop — отключить рассылку\n/privacy — мои данные\n/delete — удалить профиль с подтверждением\n/terms — условия покупок\n/payments — платежи\n/paysupport — помощь с оплатой',[
    [button('Частые вопросы','faq'),button('Помощь с оплатой','stars:support')],
    [button('Об Астре','about'),button('Настройки','settings35')]
  ]);
}
