import {boost36,boostChecks36} from './boost36.mjs';
import {boost37} from './boost37.mjs';

// Run each direction in a single batch with writers stopped. Reject a
// mismatched source or incompatible rollback before dropping any trigger.
const check=condition=>"SELECT json_extract(CASE WHEN ("+condition+") THEN '{}' ELSE 'REWARD37_MISMATCH' END,'$.ok')";
const guard=objects=>objects.map(o=>check("EXISTS(SELECT 1 FROM sqlite_master WHERE type='trigger' AND name='"+
  o.name+"' AND sql='"+o.sql.replaceAll("'","''")+"')"));
const install=objects=>objects.flatMap(o=>['DROP TRIGGER '+o.name,o.sql]);

export function transition37(full36){
  const prior=new Map(full36.map(o=>[o.name,o]));
  const updated=new Map(boost37.map(o=>[o.name,o]));
  if(prior.size!==383||prior.size!==full36.length||updated.size!==boost36.length||
    boost36.some(o=>prior.get(o.name)?.type!=='trigger'||prior.get(o.name)?.sql!==o.sql||
      updated.get(o.name)?.type!=='trigger'||!/^\w+$/.test(o.name)))
    throw Error('SCHEMA37_SOURCE');
  const changed=boost36.filter(o=>updated.get(o.name).sql!==o.sql);
  if(changed.map(o=>o.name).sort().join(',')!=='astra3_boost_guard35,astra3_boost_post35')throw Error('SCHEMA37_SCOPE');
  const full=full36.map(o=>updated.get(o.name)??o);
  const compatible=boostChecks36.map(s=>check('NOT EXISTS(SELECT 1 FROM ('+s+') WHERE violations<>0)'));
  return {
    full,before:guard(boost36),after:install(changed.map(o=>updated.get(o.name))),
    rollback:[...guard(boost37),...compatible,...install(changed)]
  };
}
export const schema37=full36=>transition37(full36).full;
