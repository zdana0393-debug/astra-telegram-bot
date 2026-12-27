import {readFileSync} from 'node:fs';
export const tabs35=[
 [['🌙 Гороскоп','forecast'],['🃏 Таро','tarot']],
 [['🪐 Натальная карта','v:natal'],['🪞 О себе и паре','self']],
 [['✨ Баланс и бонусы','dust'],['🗂 Моя история','history35']],
 [['👤 Мой профиль','dossier'],['⚙️ Настройки','settings35']]
];
export const shortcuts35=[['/menu','home'],['/natal','v:natal'],['/portrait','v:portrait'],['/pair','v:pair'],
 ['/tarot','tarot'],['/moon','v:moon'],['/horoscope','forecast'],['/balance','dust'],['/gift','gift'],
 ['/history','history35'],['/settings','settings35'],['/profile','dossier'],['/dust','dust']];

export function navigation35(code){
 const once=(before,next)=>{
  const chunks=code.split(before);
  if(chunks.length!==2)throw Error('NAV_ANCHOR '+before.slice(0,65)+' '+(chunks.length-1));
  code=chunks.join(next);
 };
 const replaceLine=(start,next)=>{
  const at=code.indexOf(start);
  if(at<0)throw Error('NAV_LINE '+start);
  once(code.slice(at,code.indexOf('\n',at)),next);
 };
 const range=(left,right,action)=>{
  const a=code.indexOf(left),b=code.indexOf(right,a+left.length);
  if(a<0||b<a)throw Error('NAV_RANGE '+left);
  const source=code.slice(a,b);
  once(source,action(source));
 };
 const adapter=readFileSync(new URL('../../src/v3/navigation35.js',import.meta.url),'utf8');
 const labels=tabs35.map(r=>r.map(([text])=>({text})));
 range('const keyboard = {','const signKeyboard =',()=> 'const keyboard = '+JSON.stringify({
   keyboard:labels, resize_keyboard:true,is_persistent:true,input_field_placeholder:'Выберите раздел или введите /help'
 })+';\n');
 // Keep the original aliases in the event classifier and routing map.
 once('const MAIN_SECTIONS = [','const MAIN_SECTIONS = [\n ...'+JSON.stringify([...tabs35.flat(),...shortcuts35])+',');
 once("const pages=new Set(['home','about'", "const pages=new Set(['history35','settings35','tarot-history35','assist35','home','about'");
 once('const navRows=parent=>', "const navRows=parent=>parent==='home'?[[button('🏠 Главное меню','home')]]:");
 once('async function shellPage(env,id,page,q=null,updateId=null){',adapter+"\nasync function shellPage(env,id,page,q=null,updateId=null){if(await menu35(env,id,page)!==false)return;");
 once('return{menu,callback,message};',"return{menu,callback,message,async saved(env,id){return compat.list(env,await actor(env,id));}};");
 once('data_vault_ready:true,','data_vault_ready:true,friendly_economy:true,');
 replaceLine('async function help(env,id){return screen(env,id,','async function help(env,id){return guide35(env,id);}');
 const welcome="async function policyWelcome(env,id,ref=''){const u=await createUser(env,id,ref);if(u.zodiac)return ";
 const home="send(env,id,'✨ Астра  ·  '+zodiacName(u.zodiac)+'  ·  '+u.balance+' ✨\\n\\nБесплатно сегодня — гороскоп, Луна и карта дня.\\nЛичные отчёты и расклады ищите в «Моя история».\\nПодарок дня — в «Баланс и бонусы».',{reply_markup:keyboard});";
 range(welcome,'return send(env,id,`Добро пожаловать',()=>welcome+home);
 replaceLine('async function home(env,id){const u=await getUser(env,id);',"async function home(env,id){const u=await getUser(env,id);if(!u?.zodiac)return welcome(env,id);return "+home+'}');
 replaceLine('async function home25(env,id){const u=await getUser(env,id);',"async function home25(env,id){const u=await getUser(env,id);if(!u?.zodiac)return send(env,id,'Откройте /start для входа.');return "+home+'}');
 code=code.replaceAll('проверьте подписку в «Досье»','проверьте подписку в «Настройках»')
  .replaceAll('Выбрать свой часовой пояс можно в Досье.', 'Сменить часовой пояс можно в «Настройках».')
  .replaceAll('в «Досье → Уведомления»','в «Настройках» → «Утренний прогноз»')
  .replaceAll('готовый материал в досье','готовый материал в «Моей истории»')
  .replaceAll('Сохранённый отчёт остаётся в досье','Сохранённый отчёт остаётся в «Моей истории»')
  .replaceAll('включить их можно позже в «Досье»','их можно включить в «Настройках»')
  .replaceAll('в «Досье» → «Уведомления»','в «Настройках» → «Утренний прогноз»');
 // Keep the signed Tarot actions; no direct route creates an order or a charge.
 once("[[['Карта дня','d','0']],[['Новый вопрос','n','0']],[['Текущий заказ','c','0']],[['История','i','0']]",
  "[[['Карта дня · бесплатно','d','0']],[['Новый расклад · от 5 ✨','n','0']],[['История раскладов','i','0']],[['Текущий заказ','c','0']]");
 once('Карта дня — короткий ориентир. Каждый новый вопрос — отдельное символическое чтение. Купленное остаётся в истории.',
  'Карта дня бесплатна. Для расклада выберите тему, затем количество карт. Цену вы увидите до подтверждения.');
 once('Новый вопрос\\n\\nВыберите тему. Личный текст необязателен. Не указывайте имена, контакты, данные здоровья или подробности о третьих лицах.',
  'Новый расклад · 1 из 2\\n\\nВыберите тему. Указывать имена, контакты и личные данные не нужно.');
 once('Выберите глубину чтения. Цена будет ещё раз показана перед оплатой.', 'Шаг 2 из 2 · выберите расклад. Затем подтвердите цену или отмените заказ.');
 code=code.replaceAll("['Новый вопрос','n','0']","['Новый расклад','n','0']").replaceAll("['Новый независимый вопрос','n','0']","['Другой расклад','n','0']");
 range('async function consentScreen28(env,id){','async function pre25_incoming(env,m,updateId){',s=>s.replaceAll(",'dossier');",",'settings35');"));
 // Send artwork first, so reply buttons remain at the bottom on mobile.
 once('const m = await host.screen(env, id, header, body, rows, parent);\n        if (art) await notify(env, id, art, host.tg);\n        return m;',
  'if(art){await notify(env,id,art,host.tg);if(user&&!await current(env,user))return missing(env,id);}\n        return host.screen(env,id,header,body,rows,parent);');
 range('if (route === "v:zone")','if (route === "v:resume")',s=>s.replaceAll('"dossier"','"settings35"'));
 range('async function setZone(env, user, zone)', 'async function message(env, m)',s=>s.replaceAll('"dossier"','"settings35"'));
 once('return show("🌙 Прогноз дня", day +','return show("🌙 Гороскоп", day +');
 once('btn("Открыть бесплатно", "forecast:read")','btn("Прогноз и число дня · бесплатно", "forecast:read")');
 once('"Перечитать бесплатно" : "Подробнее · 4 ✨"','"Перечитать прогноз" : "Расширенный прогноз · 4 ✨"');
 once('btn("Луна сегодня", "v:moon"), btn("История", "v:forecasts:0")','btn("Луна сегодня", "v:moon"), btn("Мои прогнозы", "v:forecasts:0")');
 once('[btn("Таро", "tarot")]\n        ]);','[btn("Утренний прогноз", "notifications")]\n        ]);');
 once('return show(type === "list" ? "Личные результаты" : "Расширенные прогнозы", entries.length ? "Открыть повторно можно бесплатно." : "Пока нет записей.", rows, "dossier");',
   'if(!entries.length&&!p)rows.push(type==="list"?[btn("Личные анкеты","self"),btn("Натальная карта","v:natal")]:[btn("Гороскоп","forecast")]); return show(type==="list"?"Карты и отчёты":"Мои прогнозы",entries.length?"Повторное чтение бесплатно.":type==="list"?"Здесь появятся ваши портреты, совместимость и натальные карты.":"Здесь появятся купленные расширенные прогнозы.",rows,"history35");');
 code=code.replaceAll('Готовые материалы доступны в досье.', 'Готовые материалы доступны в «Моей истории».')
    .replaceAll('Готовые результаты доступны в досье.', 'Готовые результаты доступны в «Моей истории».')
    .replaceAll('Сохранённое открывается из досье','Сохранённое открывается из раздела «Моя история»')
    .replaceAll('Доступность расчёта указана в досье.', 'Откройте «Натальная карта» в главном меню.')
    .replaceAll('Ранее сохранённые карты можно открыть в досье.', 'Сохранённые карты можно открыть в «Моей истории».')
    .replaceAll('Сохранить в досье','Сохранить в историю').replaceAll('Отчёт в досье','Отчёт сохранён')
    .replaceAll('Результат останется в досье','Результат останется в истории')
    .replaceAll('Портрет в досье','Первый портрет')
    .replaceAll('В «Прогнозе дня» выберите «Открыть бесплатно».','В разделе «Гороскоп» выберите бесплатный прогноз.')
    .replaceAll('В «Познай себя»','В разделе «О себе и паре»')
    .replaceAll('Расширенная версия стоит до 12 ✨.','Подробный портрет стоит 10 ✨.')
    .replaceAll('Архив редкого','Коллекция').replaceAll('Знаки отличия','Достижения');
 return code;
}
