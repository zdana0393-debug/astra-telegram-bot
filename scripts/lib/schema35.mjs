import {prices35} from './prices35.mjs';
import {boost35} from './boost35.mjs';

export function transition35(full34) {
  const price=prices35(full34);
  const full=price.full.concat(boost35).sort((a,b)=>a.name<b.name?-1:a.name>b.name?1:0);
  if(new Set(full.map(o=>o.name)).size!==full.length || !boost35.every(o=>o.type==='trigger'&&/^\w+$/.test(o.name)))throw Error('SCHEMA35');
  return {full,before:price.before,after:[...price.after,...boost35.map(o=>o.sql)],
    rollback:[...price.rollback,...boost35.map(o=>'DROP TRIGGER '+o.name)]};
}
export const schema35=full34=>transition35(full34).full;
