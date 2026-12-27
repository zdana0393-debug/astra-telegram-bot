// Apply after rewardsUI36. Only the advertised unclaimed gift changes.
// rewardView35 still reads the actual amount and debt repayment from the ledger.
export function rewardsUI37(code) {
  const once=(before,after)=>{
    const parts=code.split(before);
    if(parts.length!==2)throw Error('REWARDS_UI_37_ANCHOR '+before);
    code=parts.join(after);
  };
  once('return weekday===0||weekday>=4?3:2;','return weekday===0||weekday>=4?6:5;');
  once('Пн–ср · +2 ✨   Чт–вс · +3 ✨','Пн–ср · +5 ✨   Чт–вс · +6 ✨');
  return code;
}
