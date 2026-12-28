import test from 'node:test';
import assert from 'node:assert/strict';
import {randomBytes} from 'node:crypto';
import {build3,schema3} from '../../scripts/build-3.mjs';
import {transition34,schema34} from '../../scripts/lib/schema34.mjs';
import {transition35} from '../../scripts/lib/schema35.mjs';
import {dataPin} from '../../src/v3/vault.mjs';
import {sealSign} from '../../src/v3/payload.mjs';
import {setup3} from './helpers.mjs';

const source=schema3().full,upgrade34=transition34(source),upgrade35=transition35(schema34(source));
const day=86400000;
let worker;
async function fixture(t){
  if(!worker){
    const {code}=await build3({vault:true,friendly:true});
    try{worker=(await import('data:text/javascript;base64,'+Buffer.from(code).toString('base64'))).default;}
    catch{throw Error('SYNTHETIC_0035_IMPORT_FAILED');}
  }
  const c=await setup3({enrolled:true});
  t.after(()=>c.close());
  const {fake,db}=c,env=fake.env;
  env.ASTRA_DATA_KEY=randomBytes(32).toString('hex');
  env.CHANNEL_USERNAME='@synthetic_only';
  db.exec('BEGIN IMMEDIATE');
  try{
    db.exec(upgrade34.before.join(';\n'));
    for(const id of [12,13]){
      const zodiac=await sealSign(env,{telegram_id:id},'aries');
      db.prepare('UPDATE astra_users SET zodiac=? WHERE telegram_id=?').run(zodiac,id);
    }
    db.prepare('INSERT INTO astra3_vault(singleton,pin) VALUES(1,?)').run(await dataPin(env));
    db.exec([...upgrade34.after,...upgrade35.before,...upgrade35.after].join(';\n'));
    db.exec('COMMIT');
  }catch(e){db.exec('ROLLBACK');throw e;}
  const get=(sql,...args)=>db.prepare(sql).get(...args);
  const balance=id=>get('SELECT balance FROM astra_users WHERE telegram_id=?',id).balance;
  const send=async update=>{
    const n=fake.calls.length;
    const res=await worker.fetch(new Request('https://synthetic.invalid/telegram-webhook',{
      method:'POST',headers:{'X-Telegram-Bot-Api-Secret-Token':env.ASTRA_WEBHOOK_SECRET},
      body:JSON.stringify(update)
    }),env);
    const msgs=fake.calls.slice(n).filter(x=>x.method==='sendMessage').map(x=>x.body);
    assert.equal(res.status,200);
    assert.ok(msgs.length);
    const text=msgs.map(x=>x.text).join('\n');
    const buttons=msgs.flatMap(x=>x.reply_markup?.inline_keyboard?.flat()||[]);
    for(const m of msgs)assert.ok(m.text.length<=4096);
    for(const b of buttons)if(b.callback_data)assert.ok(Buffer.byteLength(b.callback_data)<=64);
    assert.doesNotMatch(text,/enc1\.|reward:boost35:|undefined|NaN/);
    const keyboard=msgs.find(x=>x.reply_markup?.keyboard)?.reply_markup;
    const signed=fake.calls.slice(n).filter(x=>x.method==='editMessageReplyMarkup').at(-1)?.body;
    return {text,buttons,keyboard,signed};
  };
  const msg=(text,id=12)=>send(c.message(id,text));
  const click=(route,id=12)=>send(fake.click(id,route));
  async function activate(){
    const now=new Date();
    now.setUTCHours(10,0,0,0);
    const friday=now.getTime()+((5-now.getUTCDay()+6)%7+1)*day;
    t.mock.timers.enable({apis:['Date'],now:friday-day});
    env.ASTRA_ECONOMY_V2_ENABLED='true';
    env.ASTRA_ADMIN_KEY='SYNTHETIC_ADMIN_FOR_OFFLINE_REWARD_TESTS';
    const res=await worker.fetch(new Request('https://synthetic.invalid/internal/economy/policy',{
      method:'POST',headers:{Authorization:'Bearer '+env.ASTRA_ADMIN_KEY,'Content-Type':'application/json'},
      body:JSON.stringify({action:'arm',start_day:new Date(friday).toISOString().slice(0,10)})
    }),env);
    assert.equal(res.status,200);
    const move=n=>t.mock.timers.setTime(friday+n*day);
    move(0);
    return move;
  }
  return {fake,env,db,get,balance,msg,click,send,activate};
}

test('0035 · old zone buttons only offer a change and the confirmation is specific to the user',async t=>{
  const c=await fixture(t);
  const choice=await c.click('shell:v:z:5');
  assert.match(choice.text,/Europe\/Moscow → Asia\/Irkutsk/);
  const accept=choice.buttons.find(x=>x.text.includes('Подтвердить смену')).callback_data;
  assert.match((await c.msg('/settings')).text,/Europe\/Moscow/);
  assert.match((await c.click(accept,13)).text,/устарело/);
  assert.match((await c.click(accept)).text,/Сохранено/);
  assert.match((await c.msg('/settings')).text,/Asia\/Irkutsk/);
});

test('0035 · full repayment from a daily gift remains visible even after debt reaches zero',async t=>{
  const c=await fixture(t);
  c.db.exec('INSERT INTO astra_refund_accounts(payer_id,debt) VALUES(12,2)');
  const before=c.balance(12);
  const gift=await c.msg('/gift');
  assert.equal(c.balance(12),before);
  assert.match(gift.text,/погашение долга по возврату ушло 2 ✨/);
});

test('0035 · legacy registration, local manual gift, duplicate and human-readable ledger',async t=>{
  const c=await fixture(t);
  await c.msg('/start',14);
  await c.click('sign:leo',14);
  assert.equal(c.balance(14),3);
  await c.msg('/zone Asia/Irkutsk',14);
  for(const command of ['/dust','✨ Баланс и бонусы']){
    const view=await c.msg(command,14);
    assert.match(view.text,/Баланс и бонусы/);
    assert.match(view.text,/Asia\/Irkutsk/);
    assert.match(view.text,/профилю — 3 ✨/);
    assert.ok(view.text.length<250);
    assert.doesNotMatch(view.text,/расклад|Совместимость/);
    assert.ok(view.buttons.some(b=>b.text==='Цены в пыли'&&b.callback_data==='shell:trust:dust'));
    assert.ok(view.buttons.some(b=>b.callback_data==='shell:gift'));
    assert.ok(!view.buttons.some(b=>b.callback_data==='shell:dust:shop'));
  }
  const prices=await c.click('shell:trust:dust',14);
  assert.match(prices.text,/5 ✨ за базовый.*8 ✨ за тематический/);
  assert.match(prices.text,/5 карт · 14 ✨\n7 карт · 21 ✨\n10 карт · 32 ✨/);
  assert.match(prices.text,/гороскоп · 4 ✨/);
  const back=prices.buttons.find(b=>b.text.includes('Баланс и бонусы'));
  assert.equal(back?.callback_data,'shell:dust');
  assert.match((await c.click(back.callback_data,14)).text,/Баланс · 3 ✨/);
  assert.equal(c.balance(14),3);
  const gift=await c.msg('/gift',14);
  assert.match(gift.text,/Подарок за сегодня · \+2 ✨/);
  assert.match(gift.text,/20 часов/);
  const repeat=await c.click('shell:gift',14);
  assert.match(repeat.text,/Повторного начисления нет/);
  assert.match((await c.msg('🎁 Бонус дня',14)).text,/Повторного начисления нет/);
  assert.equal(c.balance(14),5);
  const history=await c.click('shell:dust:history',14);
  assert.match(history.text,/Доплата за регистрацию/);
  assert.match(history.text,/Доплата к подарку дня/);
  assert.doesNotMatch(history.text,/Прочая операция/);
  const activity=await c.click('shell:dossier:economy',14);
  assert.match(activity.text,/Asia\/Irkutsk/);
  assert.doesNotMatch(activity.text,/День считается по Москве/);
});

test('0035 · automatic rewards show booked weekday, weekend and next unclaimed milestones',async t=>{
  const c=await fixture(t);
  const move=await c.activate();
  await c.msg('/start',15);
  assert.equal(c.balance(15),6);
  await c.click('sign:leo',15);
  const fri=await c.click('shell:dust',15);
  assert.match(fri.text,/за вход · \+2 ✨/);
  assert.match(fri.text,/Ещё 2 дня подряд.*\+4 ✨/);
  assert.equal(c.balance(15),8);
  move(1);
  const sat=await c.click('shell:gift',15);
  assert.match(sat.text,/за вход · \+3 ✨/);
  assert.match(sat.text,/Ещё 1 день подряд.*\+4 ✨/);
  await c.msg('/gift',15);
  assert.equal(c.balance(15),11);
  move(2);
  const sun=await c.click('shell:dust:activity',15);
  assert.match(sun.text,/Ещё 4 дня подряд.*\+5 ✨/);
  assert.equal(c.balance(15),18);
  const ledger=await c.click('shell:dust:history',15);
  assert.match(ledger.text,/Доплата за первые три дня/);
  assert.match(ledger.text,/Доплата за выходной/);
  for(let n=3;n<=5;n++){move(n);await c.msg('/start',15);}
  move(6);
  const week=await c.click('shell:dossier:economy',15);
  assert.match(week.text,/Ещё 7 дней подряд.*\+5 ✨/);
  assert.equal(c.balance(15),31);
  move(8);
  const reset=await c.msg('/dust',15);
  assert.match(reset.text,/Ещё 6 дней подряд.*\+5 ✨/);
  assert.equal(c.balance(15),34); // Saturday again
  for(let n=9;n<=28;n++){move(n);await c.msg('/start',15);}
  move(29);
  assert.match((await c.msg('/dust',15)).text,/Ещё 1 день с посещением.*\+8 ✨/);
  move(30);
  const previous=c.balance(15);
  const thirty=await c.msg('/dust',15);
  assert.equal(c.balance(15),previous+3+8);
  assert.doesNotMatch(thirty.text,/до награды \+8 ✨/);
  // SQL timestamps have second resolution. A month mocked within the same
  // real second can place the boost on an older history page.
  let page=await c.click('shell:dust:history',15);
  for(let i=0;i<8&&!page.text.includes('Доплата за 30 активных дней');i++){
    const older=page.buttons.find(b=>b.text.includes('Старее'));
    if(!older)break;
    page=await c.click(older.callback_data,15);
  }
  assert.match(page.text,/Доплата за 30 активных дней/);
});

test('0035 · local Saturday already counts as a weekend while it is still Friday in Moscow',async t=>{
  const c=await fixture(t);
  await c.msg('/zone Asia/Irkutsk');
  const move=await c.activate();
  move(1/3); // Friday 18:00 UTC
  const irkutsk=await c.msg('/dust',12),moscow=await c.msg('/dust',13);
  assert.match(irkutsk.text,/Asia\/Irkutsk\nСегодня за вход · \+3 ✨/);
  assert.match(moscow.text,/Europe\/Moscow\nСегодня за вход · \+2 ✨/);
});

test('0035 · active referral, channel and prices use the same rates. Pausing stops promises',async t=>{
  const c=await fixture(t);await c.activate();
  const invite=await c.click('shell:invite');
  assert.match(invite.text,/\+10 ✨.*\+4 ✨/);
  assert.match(invite.text,/\?start=a3_[a-zA-Z0-9_-]{59}$/);
  assert.match((await c.click('shell:channel')).text,/\+15 ✨/);
  const prices=await c.click('shell:trust:dust');
  assert.match(prices.text,/10 ✨.*12 ✨.*20 ✨.*49 ✨/s);
  const help=await c.click('shell:faq');
  const rates=help.buttons.find(b=>b.text.includes('Пыль и история'));
  assert.match((await c.click(rates.callback_data)).text,/Первые 3 дня подряд · \+4 ✨/);
  c.env.ASTRA_ECONOMY_V2_ENABLED='false';
  const previous=c.balance(12);
  for(const route of ['shell:gift','shell:invite','shell:channel','shell:dust:activity']){
    const m=await c.click(route);
    assert.match(m.text,/недоступны/);
    assert.doesNotMatch(m.text,/Ещё \d+ (дня|день|дней)|вам \+10|подписка · \+15|автоматически/);
    assert.ok(m.buttons.every(b=>b.callback_data!=='channel:check'));
  }
  assert.equal(c.balance(12),previous);
});

test('0035 · outstanding refunds and a prior subscription suppress offers of new rewards',async t=>{
  const c=await fixture(t);
  c.db.exec('INSERT INTO astra_refund_accounts(payer_id,debt) VALUES(12,15)');
  for(const route of ['shell:dust','shell:invite','shell:channel','shell:gift']){
    const m=await c.click(route);
    assert.match(m.text,/возместить/);
    assert.doesNotMatch(m.text,/можно получить|Первая подтверждённая подписка|вам \+5|Ещё \d+ дня/);
  }
  c.db.exec('UPDATE astra_users SET channel_rewarded=1 WHERE telegram_id=13');
  const prior=await c.click('shell:channel',13);
  assert.match(prior.text,/уже учтён/);
  assert.ok(prior.buttons.every(b=>b.callback_data!=='channel:check'));
});

const mainKeyboard=[
  ['🌙 Гороскоп','🃏 Таро'],
  ['🪐 Натальная карта','🪞 О себе и паре'],
  ['✨ Баланс и бонусы','🗂 Моя история'],
  ['👤 Мой профиль','⚙️ Настройки']
];

// Check both sides of the balance. A coincident reward must not hide a debit.
function watchNavigation(c){
  const snapshot=()=>({
    user:c.get('SELECT balance,zodiac,notifications_enabled FROM astra_users WHERE telegram_id=12'),
    ledger:c.db.prepare('SELECT idempotency_key,delta FROM astra_wallet_ledger WHERE telegram_id=12 ORDER BY rowid').all(),
    drafts:c.get('SELECT count(*) n FROM astra3_drafts WHERE telegram_id=12').n,
    purchases:c.get('SELECT count(*) n FROM astra3_results WHERE telegram_id=12').n,
    tarot:c.get('SELECT count(*) n FROM astra_tarot25_purchases29 WHERE telegram_id=12').n,
    forecasts:c.get('SELECT count(*) n FROM astra_forecast_unlocks WHERE telegram_id=12').n
  });
  const before=snapshot();
  return ()=>{
    assert.deepEqual(snapshot(),before);
    assert.ok(!c.fake.calls.some(x=>x.method==='sendInvoice'));
  };
}

async function follow(c,page,route,expected){
  const b=page.buttons.find(x=>x.callback_data==='shell:'+route);
  assert.ok(b,'Missing navigation to '+route+' from '+page.text.split('\n')[0]);
  const result=await c.click(b.callback_data);
  assert.match(result.text,expected,route+' opened '+result.text.slice(0,100));
  return result;
}

test('0035 · /start exposes eight real menu buttons and each opens the expected section without a charge',async t=>{
  const c=await fixture(t),unchanged=watchNavigation(c);
  c.env.ASTRA_NATAL_APPROVED='SKY1_VALIDATED';
  const start=await c.msg('/start');
  assert.equal(start.keyboard?.is_persistent,true);
  assert.equal(start.keyboard.resize_keyboard,true);
  const labels=start.keyboard.keyboard.map(row=>row.map(b=>b.text));
  assert.deepEqual(labels,mainKeyboard);
  const titles=[/Гороскоп/,/Таро/,/Натальная карта/,/О себе и паре/,/Баланс и бонусы/,/Моя история/,/Мой профиль/,/Настройки/];
  const sections=[];
  for(const [i,label] of labels.flat().entries()){
    const section=await c.msg(label);
    assert.match(section.text,titles[i],label);
    assert.ok(section.buttons.length||section.signed?.reply_markup?.inline_keyboard?.length,label);
    sections.push(section);
    unchanged();
  }
  const [forecast,tarot,natal,personal,dust,history,profile,settings]=sections;
  await follow(c,forecast,'forecast:read',/Число дня/);
  await follow(c,forecast,'forecast:extended',/4 ✨/);
  await follow(c,forecast,'v:moon',/освещено/);
  await follow(c,forecast,'v:forecasts:0',/прогнозы/i);
  await follow(c,forecast,'notifications',/утренн/i);
  const signed=tarot.signed.reply_markup.inline_keyboard.flat();
  const archive=signed.find(b=>b.text.includes('История раскладов'));
  assert.ok(archive?.callback_data&&Buffer.byteLength(archive.callback_data)<=64);
  const old=await c.send(c.fake.click(12,archive.callback_data,tarot.signed.message_id));
  assert.match(old.text,/История Таро/);
  assert.ok(natal.buttons.some(b=>b.text.includes('49 ✨')));
  await follow(c,personal,'v:portrait',/портрет/i);
  await follow(c,personal,'v:pair',/Совместимость/);
  await follow(c,personal,'v:natal',/Натальная карта/);
  await follow(c,personal,'v:list:0',/Карты и отчёты/);
  await follow(c,dust,'dust:activity',/Активные дни/);
  await follow(c,history,'dust:history',/История пыли/);
  await follow(c,profile,'v:cards:0',/Коллекция/);
  await follow(c,profile,'v:awards',/Достижения/);
  await follow(c,profile,'history35',/Моя история/);
  await follow(c,profile,'settings35',/Настройки/);
  await follow(c,profile,'dust',/Баланс и бонусы/);
  await follow(c,settings,'home',/Астра/);
  unchanged();
});

test('0035 · history, settings and help open their real subpages without buying or erasing anything',async t=>{
  const c=await fixture(t),unchanged=watchNavigation(c);
  const history=await c.msg('/history');
  const personal=await follow(c,history,'v:list:0',/Карты и отчёты/);
  await follow(c,personal,'history35',/Моя история/);
  const forecasts=await follow(c,history,'v:forecasts:0',/прогнозы/i);
  await follow(c,forecasts,'history35',/Моя история/);
  await follow(c,history,'tarot-history35',/История Таро/);
  await follow(c,history,'dust:history',/История пыли/);
  await follow(c,history,'stars:history',/Мои платежи/);
  const settings=await c.msg('/settings');
  assert.match(settings.text,/Europe\/Moscow/);
  await follow(c,settings,'notifications',/утренн/i);
  const zone=await follow(c,settings,'v:zone',/Часовой пояс/);
  await follow(c,zone,'settings35',/Настройки/);
  await follow(c,settings,'privacy',/данные/i);
  await follow(c,settings,'rules',/Правила/);
  await follow(c,settings,'about',/Об Астре/);
  const warning=await follow(c,settings,'delete35',/Удалить профиль/);
  assert.ok(warning.buttons.some(b=>b.callback_data?.startsWith('erase3:')));
  await follow(c,warning,'home',/Астра/);
  const help=await c.msg('/help');
  assert.equal((await follow(c,settings,'assist35',/Помощь/)).text,help.text);
  for(const label of mainKeyboard.flat())assert.ok(help.text.includes(label),label);
  for(const command of ['/start','/cancel','/stop','/privacy','/delete','/terms','/payments','/paysupport']){
    assert.ok(help.text.includes(command),command);
  }
  await follow(c,help,'faq',/Справка/);
  await follow(c,help,'stars:support',/Помощь с оплатой/);
  await follow(c,help,'about',/Об Астре/);
  await follow(c,help,'settings35',/Настройки/);
  unchanged();
});

test('0035 · previous reply keys, inline links and shortcut commands remain usable without spending',async t=>{
  const c=await fixture(t),unchanged=watchNavigation(c);
  const commands=[
    ['🌙 Прогноз дня',/Гороскоп/],['🪞 Познай себя',/О себе и паре/],['🗂 Досье',/Мой профиль/],
    ['✨ Звёздная пыль',/Баланс и бонусы/],['🏛 Об Астре',/Об Астре/],['⚙️ Помощь',/Помощь/],
    ['🔮 Гороскоп',/Число дня/],['✨ Баланс',/Баланс и бонусы/],['👥 Пригласить друга',/Пригласить друга/],
    ['🌟 Канал',/Канал Астры/],['🔔 Рассылка',/утренн/i],['Главное меню',/Астра/],['Назад',/Астра/],
    ['/horoscope',/Гороскоп/],['/tarot',/Таро/],['/moon',/освещено/],['/portrait',/портрет/i],
    ['/pair',/Совместимость/],['/natal',/Натальная карта/],['/balance',/Баланс и бонусы/],['/profile',/Мой профиль/]
  ];
  for(const [label,title] of commands){
    const page=await c.msg(label);
    assert.match(page.text,title,label+' opened '+page.text.slice(0,90));
  }
  for(const [route,title] of [['self',/О себе и паре/],['dossier',/Мой профиль/],['dust',/Баланс и бонусы/],
    ['dossier:economy',/Активные дни/],['dossier:history',/История пыли/],['forecast',/Гороскоп/]]){
    assert.match((await c.click('shell:'+route)).text,title,route);
  }
  const menu=await c.msg('/menu');
  assert.deepEqual(menu.keyboard.keyboard.map(row=>row.map(b=>b.text)),mainKeyboard);
  unchanged();
});
