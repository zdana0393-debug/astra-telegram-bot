import {boost35,boostChecks35} from './boost35.mjs';
import {boost36} from './boost36.mjs';
import {prices36} from './prices36.mjs';
import {stars36} from './stars36.mjs';

// SQL import must be atomic. All preconditions precede the first DDL change.
const check=condition=>"SELECT json_extract(CASE WHEN ("+condition+") THEN '{}' ELSE 'REWARD36_MISMATCH' END,'$.ok')";
const guard=objects=>objects.map(o=>check("EXISTS(SELECT 1 FROM sqlite_master WHERE type='trigger' AND name='"+
  o.name+"' AND sql='"+o.sql.replaceAll("'","''")+"')"));
const install=objects=>objects.flatMap(o=>['DROP TRIGGER '+o.name,o.sql]);

export function transition36(full35){
  const prior=new Map(full35.map(o=>[o.name,o]));
  const updated=new Map(boost36.map(o=>[o.name,o]));
  if(prior.size!==370||prior.size!==full35.length||updated.size!==boost35.length||
    boost35.some(o=>prior.get(o.name)?.sql!==o.sql||updated.get(o.name)?.type!=='trigger'||!/^\w+$/.test(o.name)))
    throw Error('SCHEMA36_SOURCE');
  const changed=boost35.filter(o=>updated.get(o.name).sql!==o.sql);
  if(changed.map(o=>o.name).sort().join(',')!=='astra3_boost_guard35,astra3_boost_post35')throw Error('SCHEMA36_SCOPE');
  const price=prices36(full35);
  const stars=stars36(price.full);
  const full=stars.full.map(o=>updated.get(o.name)??o);
  if(new Set(full.map(o=>o.name)).size!==full.length)throw Error('SCHEMA36_DUPLICATE');
  // A 0035 audit must still accept all credits. Never lower a booked reward
  // or discard intervening traffic just to make a downgrade possible.
  const compatible=boostChecks35.map(s=>check('NOT EXISTS(SELECT 1 FROM ('+s+') WHERE violations<>0)'));
  const guards=parts=>parts.filter(s=>s.startsWith('SELECT json_extract('));
  const ddl=parts=>parts.filter(s=>!s.startsWith('SELECT json_extract('));
  return {
    full,before:[...guard(boost35),...price.before,...stars.before],
    after:[...price.after,...stars.after,...install(changed.map(o=>updated.get(o.name)))],
    rollback:[...guard(boost36),...compatible,...guards(stars.rollback),...guards(price.rollback),
      ...ddl(stars.rollback),...ddl(price.rollback),...install(changed)]
  };
}
export const schema36=full35=>transition36(full35).full;
