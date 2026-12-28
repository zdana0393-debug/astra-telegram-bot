// Apply only after navigation35(rewardsUI35(code)). The booked amounts in
// rewardView35 are authoritative, including on the day of the transition.
function giftAmount36(day) {
  // day already represents the user's local date. Do not apply another offset.
  const weekday=new Date(day+'T12:00:00Z').getUTCDay();
  return weekday===0||weekday>=4?3:2;
}
function giftRules36(active) {
  return (active?'Подарок начисляется за первый активный вход в местную дату.':
    'Подарок выдаётся по кнопке один раз за местную дату.')+
    '\nПн–ср · +2 ✨   Чт–вс · +3 ✨';
}
function progress36(s) {
  if(!s.active||!s.showRates)return '';
  const goals=[{left:7-s.streak%7,amount:7,why:'за 7 дней подряд'}];
  if(!s.first3&&s.streak<3)goals.push({left:3-s.streak,amount:6,why:'за первые 3 дня подряд'});
  if(!s.thirty&&s.total<30)goals.push({left:30-s.total,amount:10,why:'за 30 разных дней',total:true});
  const left=Math.min(...goals.map(x=>x.left));
  const next=goals.filter(x=>x.left===left);
  const days=left===1?'день':left<5?'дня':'дней';
  return 'Ещё '+left+' '+days+(next.some(x=>!x.total)?' подряд':' с посещением')+' до награды '+
    next.map(x=>'+'+x.amount+' ✨ '+x.why).join(' и ')+'.';
}

export function rewardsUI36(code) {
  const once=(before,after)=>{
    const parts=code.split(before);
    if(!before||parts.length!==2)throw Error('REWARDS_UI_36_ANCHOR '+before.slice(0,45));
    code=parts.join(after);
  };
  const a=code.indexOf('function progress35(s) {');
  const b=code.indexOf('function giftStatus35(s) {',a);
  if(a<0||b<=a)throw Error('REWARDS_UI_36_PROGRESS');
  once(code.slice(a,b),[giftAmount36,giftRules36,progress36].join('\n')+'\n');
  once('return [...lines,progress35(s)]','return [...lines,progress36(s)]');
  // Never recompute a previously claimed gift from the current schedule.
  once("else if(s.showRates)lines.push(s.active?'За вход сегодня пока 0 ✨.':'Сегодня подарок ещё не начислен.');",
    "else if(s.showRates)lines.push('Подарок сегодня · '+giftAmount36(s.day)+' ✨. Пока не начислен.');");
  once("if(s.repaid)lines.push(",
    "if(s.earned&&s.earned!==giftAmount36(s.day))lines.push('Подарок за эту дату сохранён по прежним условиям.');\n  if(s.repaid)lines.push(");
  once("Новому профилю — 6 ✨. За первый активный вход по будням +2 ✨, в субботу и воскресенье +3 ✨ автоматически.'",
    "Новому профилю — 7 ✨. '+giftRules36(true)");
  once("Новому профилю — 3 ✨. Подарок дня по кнопке — 2 ✨ один раз за местную дату.'",
    "Новому профилю — 3 ✨. '+giftRules36(false)");
  once("const note=s.showRates?(s.active?'По будням за первый активный вход +2 ✨, в выходные +3 ✨. Начисляется автоматически.':\n    'Один подарок в день по кнопке — 2 ✨.'):'';",
    "const note=s.showRates?giftRules36(s.active):'';");
  once('Первые 3 дня подряд · +4 ✨ один раз\\nКаждый 7-й день подряд · +5 ✨\\n30 разных дней · +8 ✨ один раз',
    'Первые 3 дня подряд · +6 ✨ один раз\\nКаждый 7-й день подряд · +7 ✨\\n30 разных дней · +10 ✨ один раз');
  once('Первые 3 дня подряд · +4 ✨ один раз. Каждый 7-й день подряд · +5 ✨. За 30 разных дней · +8 ✨ один раз.',
    'Первые 3 дня подряд · +6 ✨ один раз. Каждый 7-й день подряд · +7 ✨. За 30 разных дней · +10 ✨ один раз.');
  once('"reward:boost35:daily":"Доплата за выходной"','"reward:boost35:daily":"Доплата за активный день"');
  return code;
}
