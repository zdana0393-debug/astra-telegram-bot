import {invitationSummary3} from '../src/v3/invites.mjs';

// Keep reviewed reward amounts and the inherited invitation deep link unchanged.
export function ux3(code){
  const once=(before,after)=>{
    if(code.split(before).length!==2)throw Error('AMBIGUOUS_UX_ANCHOR '+before.slice(0,42));
    code=code.replace(before,()=>after);
  };
  const invite='async function invite(env,id){const s=await rewardState04(env);';
  once(invite,invitationSummary3.toString()+'\n'+invite);
  const rule='Ранее оформленные приглашения сохраняют свои условия.';
  once(rule,rule+"'+await invitationSummary3(env,id)+'");
  once('один раз за московскую дату. Уже полученный бонус повторно не начисляется.',
    'один раз за местную дату по часовому поясу из досье. После смены пояса возможна пауза до 20 часов с последнего бонуса.');
  once('За первый вход сегодня начисляется +2 ✨ автоматически. Повторное открытие не даёт второй бонус.',
    'За первый активный вход в местную дату начисляется +2 ✨ автоматически. После смены пояса возможна пауза до 20 часов с последнего бонуса. Повторный вход не даёт второй бонус.');
  const help='async function help(env,id){return screen(env,id,';
  const begin=code.indexOf(help);
  if(begin<0)throw Error('MISSING_HELP');
  const text=[
    'Бесплатно доступны гороскоп с числом дня, фаза Луны и карта дня. Расширенный прогноз стоит 4 ✨, базовый расклад на три карты — 5 ✨.',
    'В «Познай себя» можно бесплатно составить портрет или выбрать совместимость за пыль. Перед списанием вы увидите цену и сможете отказаться.',
    'В «Досье» хранятся результаты, коллекция, настройки и история. Доступные материалы можно перечитать без повторной оплаты.',
    '/start — главное меню\n/zone — часовой пояс\n/cancel — закрыть личную анкету\n/stop — отключить утренние уведомления\n/privacy — данные и сроки хранения\n/delete — удалить профиль с подтверждением\n/terms — условия покупок\n/payments — мои платежи\n/paysupport — помощь с оплатой'
  ].join('\n\n');
  once(code.slice(begin,code.indexOf('\n',begin)),help+"'Помощь',"+JSON.stringify(text)+
    ",[[button('Познай себя','self'),button('Досье','dossier')],[button('Справка','faq'),button('Об Астре','about')]]);}");
  return code;
}
