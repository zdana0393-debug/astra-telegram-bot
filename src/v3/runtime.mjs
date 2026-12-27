import {store3,cleanup3,reportPrices,paidNatal,friendly35} from './store.mjs';
import {moon,natal,parseBirth,birthHelp} from './sky.mjs';
import {questions,describe,collectible} from './personal.mjs';
import {topics,team,regulations} from './editorial.mjs';
import {artInfo,artFile} from './art.mjs';
import {plates3} from './plates.mjs';
import {today,digest,matches} from './guard.mjs';
export * from './guard.mjs';
export {openSign,sealSign} from './payload.mjs';
export {buyForecast,unlockForecast,correctKey} from './forecast-vault.mjs';
export * from './sharing.mjs';
export {sendDeck3} from './deck.mjs';
export {cleanup3};

export const history={'v3:portrait':'Символический портрет','v3:pair':'Совместимость','v3:natal':'Натальная карта',
  'v3:orbit':'Архив орбиты','v3:meridian':'Архив меридиана','admin:grant':'Начисление владельца','tarot:v25':'Расклад Таро'};
export const privacy='Телефон, имя и фотографии не нужны. В досье хранятся часовой пояс, результаты и коллекция. Анкета добровольна. Черновик доступен 30 минут, ответы заменяются текстом при подготовке предложения. Для карты обрабатываются дата, время, координаты и пояс рождения. Исходная строка не записывается в D1. Она остаётся в чате Telegram, откуда её можно удалить вручную. Результат содержит пояс и положения светил. Портрет и карта хранятся до /delete. Совместимость доступна 24 часа, дольше только по вашему выбору. Для бесплатного повтора до /delete сохраняем защищённый отпечаток данных, цену и время. Истёкшие тексты и черновики очищаются порциями при работе Cron. Без него физическое удаление задерживается. Секретные награды защищены теми же 30-дневными отметками, что и бонусы. Новые ссылки приглашений скрывают ваш Telegram ID. В старых ссылках вида ref_ он виден. Возьмите новую ссылку через «Пригласить друга».';
const kindName={portrait:'Символический портрет',pair:'Совместимость',natal:'Натальная карта'};
const title=r=>kindName[r.kind]+(r.extended?' · подробнее':'');
const shortDate=r=>new Date(r.created_at*1000).toISOString().slice(0,10);
const zones=['Europe/Moscow','Europe/Kaliningrad','Europe/Samara','Asia/Yekaterinburg','Asia/Novosibirsk','Asia/Irkutsk','Asia/Vladivostok','Asia/Kamchatka','Europe/Minsk','Asia/Almaty','Europe/Berlin','UTC'];
const btn=(text,key)=>({text,callback_data:'shell:'+key});
const pairs=(items,n=2)=>Array.from({length:Math.ceil(items.length/n)},(_,i)=>items.slice(i*n,i*n+n));
const enabled=env=>env.ASTRA_NATAL_APPROVED==='SKY1_VALIDATED';
const now=()=>Math.floor(Date.now()/1000);
const stale='Эта кнопка больше не действует. Откройте текущую анкету или найдите готовый материал в досье.';
const key=d=>d.id+':'+d.version;
const cancel=d=>[btn('Отменить','v:cancel:'+d.id)];
const cancelFor=(d,target)=>[btn('Отменить и открыть раздел','v:cancel:'+d.id+':'+target)];
const nav=(route,page,more)=>[
  ...(page?[btn('‹ Новее',route+(page-1))]:[]),...(more?[btn('Старее ›',route+(page+1))]:[])
];
const notify=async(env,id,asset,tg)=>{
  const info=artInfo(asset);
  if(!info||env.ASTRA_ART3_ENABLED!=='true')return;
  try{
    const file=artFile(env.ASTRA_ART3,asset);
    if(file)return await tg(env,'sendPhoto',{chat_id:id,photo:file,caption:info.alt_text});
    if(!Object.hasOwn(plates3,asset))return;
    const form=new FormData();
    form.set('chat_id',String(id));
    form.set('protect_content','true');
    form.set('caption',info.alt_text);
    form.set('photo',new Blob([Uint8Array.from(atob(plates3[asset]),c=>c.charCodeAt(0))],{type:'image/jpeg'}),'astra.jpg');
    const test=env.ASTRA_TELEGRAM_TEST_MODE===true||env.ASTRA_TELEGRAM_TEST_MODE==='true';
    const res=await fetch('https://api.telegram.org/bot'+env.ASTRA_BOT_TOKEN+'/'+(test?'test/':'')+'sendPhoto',
      {method:'POST',body:form,signal:AbortSignal.timeout(3800),redirect:'manual'});
    await res.body?.cancel();
    if(!res.ok)return;
  }catch{/* An optional plate must never retry a purchase or suppress the text. */}
};
const noteText=c=>c.label+' выпуск · '+c.index+'% игрового резонанса\n'+c.quote;
function lunar(day,zone) {
  try{return moon(day,zone);}
  catch{return 'Расчёт для этой даты и зоны недоступен.';}
}

export function create3(host){
  // A stale personal button or an unkeyed /birth retry must never register
  // someone again after /delete. Registration belongs to the start flow.
  const missing=(env,id)=>host.screen(env,id,'Профиль недоступен','Чтобы продолжить, откройте /start и выберите знак.',[],'home');
  const current=async(env,user)=>!!await env.DB.prepare('SELECT 1 FROM astra_user_policy WHERE telegram_id=? AND generation=?')
    .bind(user.id,user.generation).first();
  async function page(env,id,route,q){
    if(!/^(?:v:|self$|dossier$|about$|trust(?:$|:)|team$|faq(?:$|:)|forecast(?:$|:))/.test(route))return false;
    let user;
    const show=async(header,body,rows=[],parent='home',art=null)=>{
      if(user&&!await current(env,user))return missing(env,id);
      const m=await host.screen(env,id,header,body,rows,parent);
      if(art)await notify(env,id,art,host.tg);
      return m;
    };
    if(route==='about')return show('🏛 Об Астре','Бюро символической навигации. Здесь хранятся наблюдения, методы и регламенты. Сведения о сотрудниках принадлежат легенде Астры.',[
      [btn('Об архиве','manifest'),btn('Почему доверяют','trust')],[btn('Команда','team'),btn('FAQ','faq')],
      [btn('Правила и данные','rules'),btn('Поддержка','stars:support')]],'home','bureau');
    if(route==='team')return show('Команда бюро',team.slice(0,4).map(t=>t[1]+' — '+t[2].split('.')[0].toLowerCase()+'.').join('\n')+
      '\n\nElias Voss — инженерная редакция.\nM. Ejaculatum — анонимный консультант.\n\nДействующие лица легенды Астры.',
      pairs(team.map(([k,label])=>btn(label,'v:team:'+k))),'about');
    if(route.startsWith('v:team:')){
      const member=team.find(a=>a[0]===route.slice(7));
      if(member)return show(member[1],member[2],[],'team',member[0]);
    }
    if(route==='trust'||route==='trust:future')return show('Почему Астре доверяют','Откройте метод и его ограничения.',pairs(topics.filter(row=>['forecast','tarot','portrait','pair','natal','moon','dust'].includes(row[0])).map(([k,t])=>btn(t,'trust:'+k))),'about');
    if(route==='faq')return show('Справка',topics.map((x,i)=>(i+1)+'. '+x[2]+'\n'+x[3]).join('\n\n'),[
      ...pairs(topics.map((x,i)=>btn((i+1)+' · '+x[1],'faq:'+i+':more'))),[btn('Регламент I','v:rules:0'),btn('Регламент II','v:rules:1')]],'about');
    if(/^v:rules:[01]$/.test(route))return show('Внутренний регламент',regulations[Number(route.at(-1))],[],'faq');
    const faq=/^faq:(\d{1,2})(:more)?$/.exec(route);
    if(faq||route.startsWith('trust:')){
      const item=faq?topics[Number(faq[1])]:topics.find(row=>row[0]===route.slice(6));
      if(item)return show(item[2],item[4],item[0]==='privacy'?[[btn('Мои данные','privacy')]]:item[0]==='stars'?[[btn('Условия','stars:terms'),btn('Помощь','stars:support')]]:[],faq?'faq':'trust');
    }
    user=await store3(env,id);
    if(!user||env.v3Clock?.generation!==user.generation)return missing(env,id);
    const day=today(env);
    const outdated=()=>show('Обновите экран',stale,[[btn('Продолжить','v:resume'),btn('Результаты','v:list:0')]],'self');
    const native=async(r)=>{
      if(!r||!await user.readable(r))return outdated();
      const rows=[];
      if(r.kind==='pair'&&!r.saved)rows.push([btn('Сохранить в досье','v:save:'+r.saveToken)]);
      if(enabled(env)&&r.kind==='natal'&&paidNatal(r.price)&&r.created_at+86400>now()&&!r.correctionOf&&!r.corrected)
        rows.push([btn('Исправить данные','v:fix:'+r.id)]);
      rows.push([btn('Все результаты','v:list:0')]);
      return host.send(env,id,r.text,rows,'dossier');
    };
    async function quote(d){
      if(!d)return outdated();
      if(d.stalePrice)return show('Предложение изменилось','Списания не было. Заполните анкету ещё раз, чтобы получить новое предложение.',
        [cancelFor(d,d.kind),cancel(d)],'self');
      return show(title(d),['К оплате · '+d.price+' ✨','Баланс · '+user.balance+' ✨',
        d.kind==='pair'&&!d.save?'Новый отчёт доступен 24 часа. Повтор в этот срок его не продлевает. Сохранённый отчёт остаётся в досье до /delete.':'Результат останется в досье до /delete.',
        d.correctionOf?'Одно бесплатное исправление в течение 24 часов.':'Повтор того же материала бесплатен.',
        'Срок предложения ограничен временем анкеты.'].join('\n\n'),[
        [btn(d.price?'Подтвердить за '+d.price+' ✨':'Открыть бесплатно','v:ok:'+key(d))],cancel(d)],'self');
    }
    async function question(d) {
      if(!d)return outdated();
      if(d.kind==='natal'&&!enabled(env))return page(env,id,'v:natal');
      if(d.sealed)return quote(d);
      if(d.kind==='natal')return show('Данные для расчёта',birthHelp+'\n\nПришлите команду /birth и данные через пробел. Строка останется в переписке Telegram. Удалите сообщение из чата после расчёта.',[cancel(d)],'v:natal');
      const list=questions(d.kind,user.sign),i=d.data.answers.length,item=list[i];
      if(!item)return outdated();
      const rows=pairs(item.options.map((s,n)=>btn(s,'v:a:'+key(d)+':'+n)),item.options.length>5?2:1);
      if(i)rows.push([btn('Исправить прошлый ответ','v:back:'+key(d))]);
      rows.push(cancel(d));
      return show(kindName[d.kind]+' · '+(i+1)+' из '+list.length,item.text,rows,'self');
    }
    if(route==='self')return show('🪞 Познай себя','Портрет объединяет архетип, камень, палитру и стиль. Для совместимости понадобятся две анкеты. Фотографии и реальные имена не нужны.',[
      [btn('Символический портрет','v:portrait')],[btn('Совместимость','v:pair')],[btn('Натальная карта','v:natal')],
      [btn('Продолжить','v:resume'),btn('Результаты','v:list:0')]]);
    if(route==='dossier')return show('🗂 Досье',host.zodiac(user.sign)+' · '+user.balance+' ✨\n'+day+' · '+user.zone,[
      [btn('Мои результаты','v:list:0'),btn('Натальная карта','v:natal')],
      [btn('Редкие карточки','v:cards:0'),btn('Достижения','v:awards')],
      [btn('История прогнозов','v:forecasts:0'),btn('Таро','tarot')],
      [btn('Активность','dossier:economy'),btn('История пыли','dossier:history')],
      [btn('Часовой пояс','v:zone'),btn('Уведомления','notifications')],[btn('Мои данные','privacy')]]);
    if(route==='v:zone')return show('Часовой пояс',user.zone+'\nДата · '+day+'\n\nПояс задаёт дату прогноза, Луны и карты дня. Менять его можно раз в 7 дней. После переезда новый дневной бонус может подождать до 20 часов от предыдущего. Время утренней рассылки и журнала — московское.\n\nДругой пояс можно задать командой /zone Europe/Paris.',pairs(zones.map((z,i)=>btn(z,'v:z:'+i))),'dossier');
    if(friendly35&&/^v:z:/.test(route)){
      const choice=/^v:z:(\d{1,2})(?::(\d{10}):([a-f0-9]{20}))?$/.exec(route);
      const zone=choice&&zones[Number(choice[1])];
      if(!q||!zone)return outdated();
      if(zone===user.zone)return show('Часовой пояс',zone+' уже выбран.',[],'settings35');
      const until=choice[2]?Number(choice[2]):now()+600;
      const seal=(await digest(env,['zone',user.generation,user.zone,zone,until])).slice(0,20);
      if(!choice[2])return show('Сменить часовой пояс?',user.zone+' → '+zone+'\n\nСледующая смена возможна через 7 дней. Дата подарка и гороскопа будет считаться по новому поясу.',
        [[btn('Подтвердить смену','v:z:'+choice[1]+':'+until+':'+seal)],[btn('Отмена','settings35')]],'v:zone');
      if(until<now()||seal!==choice[3])return show('Часовой пояс','Подтверждение устарело. Выберите пояс заново.',[],'v:zone');
      return setZone(env,user,zone);
    }
    if(/^v:z:\d{1,2}$/.test(route))return setZone(env,user,zones[Number(route.split(':')[2])]);
    if(route==='v:resume')return question(await user.draft());
    const canFix=async token=>{
      const r=await user.result(token,true);
      return r?.kind==='natal'&&!r.corrected&&paidNatal(r.price)&&r.created_at+86400>now();
    };
    const switchDraft=friendly35&&/^v:cancel:([a-f0-9]{24}):(portrait|pair|natal|[a-f0-9]{24})$/.exec(route);
    if(switchDraft){
      const [,token,target]=switchDraft;
      const correction=target.length===24;
      if(!q||(target==='natal'||correction)&&!enabled(env)||correction&&!await canFix(target))return outdated();
      if(!await user.cancel(token))return outdated();
      // Reopen the requested consent screen. The longest Telegram callback
      // (draft ID + correction receipt ID) uses exactly 64 ASCII bytes.
      return page(env,id,correction?'v:fix:'+target:'v:'+target,q);
    }
    if(/^v:cancel:[a-f0-9]{24}$/.test(route)){
      if(!await user.cancel(route.slice(9)))return outdated();
      return show('Анкета закрыта','Черновик удалён. Готовые материалы доступны в досье.',[],'self');
    }
    if(route==='v:portrait')return show('Символический портрет','Шесть вопросов о привычках. Базовый вариант бесплатен. В расширенном есть альтернативные акценты и подробный разбор.\n\nНачиная анкету, вы разрешаете обработать ответы и знак для портрета. '+(friendly35?'':'Новый черновик заменит прежний. ')+'На заполнение и подтверждение есть 30 минут. Готовый текст хранится до /delete.',[
      [btn('Начать бесплатно','v:begin:portrait:0')],[btn('Подробный · '+reportPrices.portrait+' ✨','v:begin:portrait:1')],[btn('Мои результаты','v:list:0')]],'self','portrait');
    if(route==='v:pair')return show('Совместимость','О двух людях отвечаете вы. A и B — условные имена. Указывайте только сведения, которыми вам разрешили делиться. Можно пропустить знаки. Подробный вариант добавляет сценарии общения.\n\nНачало означает согласие на '+(friendly35?'':'замену текущего черновика и ')+'обработку двух анкет. Ответы доступны до подготовки предложения, максимум 30 минут. Текст доступен 24 часа, сохранить его дольше можно отдельно. '+
      (typeof ASTRA_GENEROUS36 !== 'undefined' && ASTRA_GENEROUS36
        ? 'За расширение тех же ответов доплачиваете до 18 ✨. После покупки за 11 ✨ доплата составит 7 ✨, за 12 ✨ — 6 ✨, за 14 ✨ — 4 ✨.'
        : 'За расширение тех же ответов после базового отчёта — 8 ✨.'+(reportPrices.pair===12?' Если базовый отчёт стоил 14 ✨, доплата составит 6 ✨.':'')),[
      [btn('Начать · '+reportPrices.pair+' ✨','v:begin:pair:0')],[btn('Подробный · '+reportPrices.fullPair+' ✨','v:begin:pair:1')],[btn('Мои результаты','v:list:0')]],'self','pair');
    if(route==='v:natal'||/^v:fix:[a-f0-9]{24}$/.test(route)){
      if(!enabled(env))return show('Натальная карта','Расчёты проходят проверку. Ввод данных и покупка закрыты. Ранее сохранённые карты можно открыть в досье.',[[btn('Результаты','v:list:0')]],'dossier');
      const fix=route.startsWith('v:fix:')?route.slice(6):'';
      if(fix&&!await canFix(fix))return outdated();
      return show('Натальная карта','Положения планет, ASC, MC, дома Whole Sign и аспекты. Нужны точное местное время, дата, координаты и часовой пояс. Проверьте ввод до подтверждения. Одна поправка в течение суток бесплатна.\n\nНачав, вы разрешаете расчёт'+(friendly35?'':' и замену текущего черновика')+'. В D1 сохраняются текст карты и защищённый отпечаток до /delete. Исходную строку рождения в D1 не пишем. Подробности в /privacy.',[
        [btn(fix?'Согласен · исправить':'Согласен · расчёт за '+reportPrices.natal+' ✨','v:begin:natal:0'+(fix?':'+fix:''))],[btn('Мои результаты','v:list:0')]],'dossier','natal');
    }
    const begin=/^v:begin:(portrait|pair|natal):([01])(?::([a-f0-9]{24}))?$/.exec(route);
    if(begin){
      const [,kind,ext,fix]=begin;
      if(!q||kind==='natal'&&(!enabled(env)||ext!=='0')||fix&&kind!=='natal')return outdated();
      if(fix&&!await canFix(fix))return outdated();
      let draft;
      try{draft=await user.begin(kind,{extended:ext==='1',answers:[],correctionOf:fix||null});}
      catch(error){
        if(String(error?.message).includes('ASTRA3_STALE'))return outdated();
        throw error;
      }
      if(!draft&&friendly35){
        const active=await user.draft();
        if(active)return show('Уже есть открытая анкета','Можно продолжить анкету «'+kindName[active.kind]+'» или отменить её и открыть раздел «'+kindName[kind]+'». При отмене данные анкеты удалятся.',
          [[btn('Продолжить текущую','v:resume')],cancelFor(active,fix||kind)],'self');
      }
      return draft?question(draft):show('Хранилище временно недоступно','Списания нет. Готовые результаты доступны в досье.',[],'dossier');
    }
    const answer=/^v:(a|back|ok):([a-f0-9]{24}):(\d{1,2})(?::(\d{1,2}))?$/.exec(route);
    if(answer){
      const [,action,token,ver,n]=answer;
      if(!q)return outdated();
      const d=await user.draft(token);
      if(action==='ok'&&!n){
        if(d?.kind==='natal'&&!enabled(env))return outdated();
        if(d?.stalePrice)return quote(d);
        const {status,result}=await user.confirm(token,Number(ver));
        if(result)return native(result);
        if(status==='funds')return show('Не хватает пыли','Списания не было. Вернитесь к анкете после пополнения.',[[btn('Пыль','dust'),btn('К анкете','v:resume')]],'self');
        if(status==='storage')return show('Хранилище временно недоступно','Списания нет. Готовые результаты доступны в досье.',[],'dossier');
        if(status==='limit')return show('Лимит на сутки','За 24 часа можно получить до 20 новых личных результатов. Списания нет.',[[btn('Результаты','v:list:0')]],'self');
        return outdated();
      }
      if(!d||d.version!==Number(ver)||d.sealed||d.kind==='natal')return outdated();
      const answers=d.data.answers.slice(),list=questions(d.kind,user.sign);
      if(action==='back'&&!n&&answers.length)answers.pop();
      else if(action==='a'&&n!==undefined&&list[answers.length]?.options[Number(n)])answers.push(Number(n));
      else return outdated();
      if(answers.length!==list.length)return question(await user.edit(d,{...d.data,answers}));
      const extended=d.data.extended;
      const fingerprint=await digest(env,[user.generation,d.kind,d.kind==='portrait'?user.sign:null,answers]);
      const text=describe(d.kind,user.sign,answers,extended);
      return quote(await user.quote(d,{extended,fingerprint,text}));
    }
    const entry=/^v:(save|read):([a-f0-9]{24})$/.exec(route);
    if(entry){
      if(entry[1]==='save'){
        const receipt=await user.archive(entry[2]);
        if(!receipt)return outdated();
        return show('Отчёт в досье','Он доступен до удаления профиля.',[[btn('Открыть','v:read:'+receipt)]],'v:list:0');
      }
      return native(await user.result(entry[2]));
    }
    const list=/^v:(list|cards|forecasts):(\d{1,5})$/.exec(route);
    if(list){
      const type=list[1],p=Number(list[2]),offset=p*6;
      const items=type==='list'?await user.results(7,offset):type==='cards'?await user.cards(7,offset):
        (await env.DB.prepare('SELECT day FROM astra_forecast_unlocks WHERE telegram_id=? ORDER BY day DESC LIMIT 7 OFFSET ?').bind(id,offset).all()).results;
      const entries=items.slice(0,6),rows=type==='cards'?[]:entries.map(x=>[type==='list'?
        btn(title(x)+' · '+shortDate(x)+(x.saved?'':' · 24 ч'),'v:read:'+x.id):btn('Прогноз · '+x.day,'forecast:owned:'+x.day)]);
      const turn=nav('v:'+type+':',p,items.length>6);
      if(turn.length)rows.push(turn);
      if(type==='cards')return show('Архив редкого',entries.map(c=>c.day+'\n'+noteText(c)).join('\n\n')||'Редкие и архивные заметки появятся здесь. Обычные выпуски остаются в прогнозе.',rows,'dossier','archive');
      return show(type==='list'?'Личные результаты':'Расширенные прогнозы',entries.length?'Открыть повторно можно бесплатно.':'Пока нет записей.',rows,'dossier');
    }
    if(route==='v:awards'){
      const a=await user.achievements();
      const lines=[['tarot','Первый расклад'],['seven','Семь активных дней'],['portrait','Портрет в досье'],['rare','Редкая карточка'],['secret','Тайная запись']];
      return show('Знаки отличия',lines.map(([k,t])=>(a[k]?'✦ ':'○ ')+t).join('\n')+'\n\nОткрыто секретов · '+a.secrets.length+' из 3\n'+a.secrets.map(x=>({gpt6:'Шестое бюро',orbit:'Орбита',meridian:'Меридиан'})[x]).join('\n'),[[btn('Архив редкого','v:cards:0')]],'dossier');
    }
    if(route==='v:moon')return show('Луна сегодня',lunar(day,user.zone),[],'forecast','moon');
    if(route==='forecast'){
      const owned=await host.unlock(env,id,day);
      return show('🌙 Прогноз дня',day+' · '+user.zone+'\n\nТема, отношения, дела, финансы, настроение, число дня и совет открыты бесплатно. Расширенный прогноз добавляет практический сценарий, символ, цвет, руну, разбор числа и Совет Жирного.',[
        [btn('Открыть бесплатно','forecast:read')],[btn(owned?'Перечитать бесплатно':'Подробнее · 4 ✨','forecast:extended')],
        [btn('Луна сегодня','v:moon'),btn('История','v:forecasts:0')],[btn('Таро','tarot')]]);
    }
    if(route==='forecast:read')return host.free(env,id,user.sign,day);
    if(route.startsWith('forecast:'))return extended(env,user,route,show,q);
    return outdated();
  }

  async function extended(env,user,route,show,q){
    const id=user.id,day=today(env);
    const m=/^forecast:(offer|owned|pay):(\d{4}-\d\d-\d\d)(?::([0-9a-f]{20}))?$/.exec(route);
    const date=m?m[2]:day;
    const expired=()=>show('Обновите предложение','Списания нет. Откройте прогноз ещё раз.',[[btn('Прогноз дня','forecast')]],'forecast');
    if(!m&&!['forecast:extended','forecast:future','forecast:repeat'].includes(route))return expired();
    let row=await host.unlock(env,id,date);
    if(!row){
      if(date!==day||route==='forecast:repeat'||m?.[1]==='owned'||!host.active(env,day))return expired();
      const seal=(await digest(env,['forecast',user.generation,user.sign,date,user.zone,4])).slice(0,20);
      if(m?.[1]!=='pay'||!q||!matches(m[3],seal))
        return show('Расширенный прогноз',date+' · '+user.zone+'\n\nЦена за весь выпуск — 4 ✨. Повторное чтение за эту дату бесплатно. В выпуск входят практический разбор, цвет, символ, руна, число дня и Совет Жирного.',[[btn('Подтвердить за 4 ✨','forecast:pay:'+day+':'+seal)]],'forecast');
      const card=collectible(date,user.generation);
      row=await host.purchase(env,id,user.sign,day,{card,zone:user.zone,supplement:'\n\n'+noteText(card)+'\n\n'+lunar(date,user.zone)});
      if(!row)return host.insufficient(env,id,4,'forecast');
    }
    // Never regenerate a purchased edition. Pre-3.0 orders retain their original wording.
    if(!await current(env,user))return missing(env,id);
    await host.forecast(env,id,row.result_text,[[btn('Архив редкого','v:cards:0'),btn('Иные даты','v:forecasts:0')]]);
    const card=JSON.parse(row.source_tags).astra3?.card;
    if(card)await notify(env,id,card.asset_id,host.tg);
  }
  async function setZone(env,user,zone){
    const ok=await user.setZone(zone);
    return host.screen(env,user.id,'Часовой пояс',ok?'Сохранено · '+zone+'. Местная дата обновится при следующем обращении.':'Выбор не изменён. Проверьте название пояса и интервал в 7 дней между изменениями.',[],'dossier');
  }
  async function message(env,m){
    const t=m.text?.trim()||'',id=m.from.id;
    if(!/^(?:\/birth|\/zone|\/cancel)(?:\s|$)/.test(t)&&!['орбита','меридиан'].includes(t.toLowerCase()))return false;
    const user=await store3(env,id);
    if(!user||env.v3Clock?.generation!==user.generation)return missing(env,id);
    if(t.startsWith('/zone'))return t==='/zone'?page(env,id,'v:zone'):setZone(env,user,t.slice(5).trim());
    const draft=await user.draft();
    if(t.startsWith('/cancel')){
      const deleted=draft&&await user.cancel(draft.id);
      return host.screen(env,id,'Черновик',deleted?'Черновик удалён.':'Открытой анкеты нет.',[],'self');
    }
    if(t.startsWith('/birth')){
      if(!enabled(env)||!draft||draft.kind!=='natal'||draft.sealed)return page(env,id,'v:natal');
      let birth,text;
      try{birth=parseBirth(t.slice(6).trim());text=natal(birth);}
      catch(err){
        const msg=String(err.message||'');
        return host.screen(env,id,'Проверьте данные',/^[А-ЯЁ]/.test(msg)&&msg.length<280?msg:'Не удалось выполнить расчёт. Сверьте дату, время, зону и координаты.',[cancel(draft)],'v:natal');
      }
      const fingerprint=await digest(env,[user.generation,'natal',birth.utc,birth.lat,birth.lon]);
      const sealed=await user.quote(draft,{text,fingerprint,correctionOf:draft.data.correctionOf});
      if(!sealed)return host.screen(env,id,'Предложение недоступно','Проверьте срок исправления или откройте ранее рассчитанную карту. Списания не было.',[[btn('Результаты','v:list:0')]],'dossier');
      return page(env,id,'v:resume');
    }
    const code=t.toLowerCase()==='орбита'?'orbit':'meridian';
    const got=await user.secret(code);
    return host.screen(env,id,'Внутренняя сверка',got?'Архив подтвердил находку. Начислено '+(code==='orbit'?2:10)+' ✨.':'Новой награды нет. Запись уже учтена или начисления временно закрыты.',[[btn('Знаки отличия','v:awards')]],'dossier');
  }
  return {page,message};
}
