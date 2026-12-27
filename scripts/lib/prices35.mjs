// The encrypted payloads, result receipts and their fingerprints are unchanged.
// Callers run the complete transition as one transaction with writers stopped.
function replace(sql,from,to) {
  const parts=sql.split(from);
  if(parts.length!==2)throw Error('PRICE35_ANCHOR');
  return parts.join(to);
}

function quotes35(sql) {
  sql=replace(sql,'r.price=55','r.price IN(49,55)');
  sql=replace(sql,'THEN 12*d.extended','THEN 10*d.extended');
  sql=replace(sql,"WHEN d.kind='natal' THEN 55","WHEN d.kind='natal' THEN 49");
  sql=replace(sql,`  WHEN d.extended=1 THEN CASE WHEN EXISTS(SELECT 1 FROM astra3_results r WHERE r.generation=d.generation
       AND r.kind='pair' AND r.fingerprint=d.fingerprint AND r.extended=0 AND r.price=14) THEN 8 ELSE 22 END`,
    `  WHEN d.extended=1 THEN coalesce((SELECT CASE r.price WHEN 12 THEN 8 WHEN 14 THEN 6 ELSE -1 END
    FROM astra3_results r WHERE r.generation=d.generation
      AND r.kind='pair' AND r.fingerprint=d.fingerprint AND r.extended=0),20)`);
  return replace(sql,'ELSE 14 END AS due','ELSE 12 END AS due');
}

const drafts='astra3_drafts',quotes='astra3_quotes';
const columns='telegram_id,generation,sign,id,started_update,kind,version,expires_at,data,sealed,extended,saved,price,fingerprint,snapshot,correction_of,key_tag';
function get(full,name) {
  const matches=full.filter(o=>o.name===name);
  if(matches.length!==1)throw Error('PRICE35_SOURCE');
  return matches[0].sql;
}
const requireSQL=condition=>`SELECT json_extract(CASE WHEN (${condition}) THEN '{}' ELSE 'PRICE35_INVALID' END,'$.ok')`;
const checkDDL=(source,name)=>requireSQL(`EXISTS(SELECT 1 FROM sqlite_master WHERE name='${name}' AND sql='${get(source,name).replaceAll("'","''")}')`);
const incompatible="(kind='portrait' AND price=10) OR (kind='natal' AND price=49) OR (kind='pair' AND price IN(6,12,20))";

function transition(source,dest,reverse) {
  // Do not run draft_begin on existing rows. It reserves a new update_id.
  // Dropping the draft table removes its index and both attached triggers.
  const before=[checkDDL(source,drafts),checkDDL(source,quotes)];
  if(reverse)for(const table of [drafts,'astra3_results']) {
    before.push(requireSQL(`NOT EXISTS(SELECT 1 FROM ${table} WHERE ${incompatible})`));
  }
  before.push('DROP VIEW astra3_quotes',
    `CREATE TABLE move_astra3_drafts35 AS SELECT ${columns} FROM astra3_drafts`);
  const after=['DROP TABLE astra3_drafts',get(dest,drafts),
    `INSERT INTO astra3_drafts(${columns}) SELECT ${columns} FROM move_astra3_drafts35`,
    'DROP TABLE move_astra3_drafts35',get(dest,'astra3_draft_expiry'),get(dest,'astra3_draft_begin'),
    get(dest,'astra3_draft_edit'),get(dest,quotes)];
  return {before,after};
}

export function prices35(full34) {
  if(!get(full34,drafts).includes("length(sign)=64 AND sign GLOB 'enc1.*'"))throw Error('PRICE35_SOURCE');
  const full=full34.map(o=>{
    let sql=o.sql;
    if(o.name===drafts)sql=replace(sql,'CHECK(price IN(0,8,12,14,22,55))','CHECK(price IN(0,6,8,10,12,14,20,22,49,55))');
    if(o.name===quotes)sql=quotes35(sql);
    return {...o,sql};
  });
  const back=transition(full,full34,true);
  return {full,...transition(full34,full,false),rollback:[...back.before,...back.after]};
}

export function priceChecks35(sql) {
  // Restrict substitutions to the two report checks. The schema manifest may
  // contain identical SQL fragments and is maintained by the build separately.
  const start=sql.indexOf("SELECT 'v3/invalid_price' AS check_name");
  const pair=sql.indexOf("SELECT 'v3/pair_total' AS check_name",start);
  const end=sql.indexOf(';',pair)+1;
  if(start<0||pair<start||end<pair)throw Error('PRICE35_CHECKS');
  let checks=sql.slice(start,end);
  checks=replace(checks,'r.price=12*r.extended','r.price IN(10*r.extended,12*r.extended)');
  checks=replace(checks,'r.price=55','r.price IN(49,55)');
  checks=replace(checks,'orig.price=55','orig.price IN(49,55)');
  checks=replace(checks,'(r.extended=0 AND r.price=14) OR (r.extended=1 AND r.price=22)',
    '(r.extended=0 AND r.price IN(12,14)) OR (r.extended=1 AND r.price IN(20,22))');
  checks=replace(checks,'r.price=8 AND prior.extended=0 AND prior.price=14',
    'prior.extended=0 AND ((r.price=8 AND prior.price IN(12,14)) OR (r.price=6 AND prior.price=14))');
  checks=replace(checks,'prior.price=22','prior.price IN(20,22)');
  checks=replace(checks,'sum(price)<>CASE WHEN max(extended)=1 THEN 22 ELSE 14 END',
    `CASE WHEN max(extended)=0 THEN sum(price) NOT IN(12,14)
      WHEN max(CASE WHEN extended=0 THEN price ELSE 0 END)=12 THEN sum(price)<>20
      ELSE sum(price) NOT IN(20,22) END`);
  return sql.slice(0,start)+checks+sql.slice(end);
}
