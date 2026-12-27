// Local migration fragments only. Keep the owner, generation, update ID,
// encrypted draft and sealed terms unchanged, including stale proposals.
function replace(sql,from,to) {
  const parts=sql.split(from);
  if(parts.length!==2)throw Error('PRICE36_ANCHOR');
  return parts.join(to);
}

function quotes36(sql) {
  sql=replace(sql,'r.price IN(49,55)','r.price IN(43,49,55)');
  sql=replace(sql,'THEN 10*d.extended','THEN 9*d.extended');
  sql=replace(sql,"WHEN d.kind='natal' THEN 49","WHEN d.kind='natal' THEN 43");
  sql=replace(sql,'CASE r.price WHEN 12 THEN 8 WHEN 14 THEN 6 ELSE -1 END',
    'CASE WHEN r.price IN(11,12,14) THEN 18-r.price ELSE -1 END');
  sql=replace(sql,'AND r.extended=0),20)','AND r.extended=0),18)');
  return replace(sql,'ELSE 12 END AS due','ELSE 11 END AS due');
}

const drafts='astra3_drafts',quotes='astra3_quotes';
const columns='telegram_id,generation,sign,id,started_update,kind,version,expires_at,data,sealed,extended,saved,price,fingerprint,snapshot,correction_of,key_tag';
function ddl(full,name) {
  const matches=full.filter(o=>o.name===name);
  if(matches.length!==1)throw Error('PRICE36_SOURCE');
  return matches[0].sql;
}
const requireSQL=condition=>`SELECT json_extract(CASE WHEN (${condition}) THEN '{}' ELSE 'PRICE36_INVALID' END,'$.ok')`;
const guards=full=>[drafts,quotes].map(name=>requireSQL(`EXISTS(SELECT 1 FROM sqlite_master
 WHERE name='${name}' AND sql='${ddl(full,name).replaceAll("'","''")}')`));

// An upgrade costing 6 is historical only if it followed a base costing 14.
// A new upgrade costing 6 after a base of 12 cannot be audited by 0035.
const compatible=table=>requireSQL(`NOT EXISTS(SELECT 1 FROM ${table} x WHERE
 (x.kind='portrait' AND x.price=9) OR (x.kind='natal' AND x.price=43)
 OR (x.kind='pair' AND (x.price IN(4,7,11,18) OR (x.price=6 AND NOT EXISTS(
   SELECT 1 FROM astra3_results b WHERE b.generation=x.generation AND b.kind='pair'
    AND b.fingerprint=x.fingerprint AND b.extended=0 AND b.price=14)))))`);

function install(full) {
  // Reattach the admission triggers after copying, so a restored draft does
  // not claim the same Telegram update twice or refresh its expiry.
  return ['DROP VIEW astra3_quotes',
    `CREATE TABLE move_astra3_drafts36 AS SELECT ${columns} FROM astra3_drafts`,
    'DROP TABLE astra3_drafts',ddl(full,drafts),
    `INSERT INTO astra3_drafts(${columns}) SELECT ${columns} FROM move_astra3_drafts36`,
    'DROP TABLE move_astra3_drafts36',ddl(full,'astra3_draft_expiry'),ddl(full,'astra3_draft_begin'),
    ddl(full,'astra3_draft_edit'),ddl(full,quotes)];
}

export function prices36(full35) {
  if(!ddl(full35,drafts).includes("length(sign)=64 AND sign GLOB 'enc1.*'"))throw Error('PRICE36_SOURCE');
  const full=full35.map(o=>{
    let sql=o.sql;
    if(o.name===drafts)sql=replace(sql,'CHECK(price IN(0,6,8,10,12,14,20,22,49,55))',
      'CHECK(price IN(0,4,6,7,8,9,10,11,12,14,18,20,22,43,49,55))');
    if(o.name===quotes)sql=quotes36(sql);
    return {...o,sql};
  });
  return {full,before:guards(full35),after:install(full),
    rollback:[...guards(full),compatible(drafts),compatible('astra3_results'),...install(full35)]};
}

export function priceChecks36(sql) {
  // The input already includes priceChecks35. Do not rewrite the manifest.
  const start=sql.indexOf("SELECT 'v3/invalid_price' AS check_name");
  const pair=sql.indexOf("SELECT 'v3/pair_total' AS check_name",start);
  const end=sql.indexOf(';',pair)+1;
  if(start<0||pair<start||end<pair)throw Error('PRICE36_CHECKS');
  let checks=sql.slice(start,end);
  checks=replace(checks,'r.price IN(10*r.extended,12*r.extended)','r.price IN(9*r.extended,10*r.extended,12*r.extended)');
  checks=replace(checks,'r.price IN(49,55)','r.price IN(43,49,55)');
  checks=replace(checks,'orig.price IN(49,55)','orig.price IN(43,49,55)');
  checks=replace(checks,'(r.extended=0 AND r.price IN(12,14)) OR (r.extended=1 AND r.price IN(20,22))',
    '(r.extended=0 AND r.price IN(11,12,14)) OR (r.extended=1 AND r.price IN(18,20,22))');
  checks=replace(checks,'(r.price=6 AND prior.price=14)',
    '(r.price=6 AND prior.price=14) OR (prior.price IN(11,12,14) AND r.price=18-prior.price)');
  checks=replace(checks,'prior.price IN(20,22)','prior.price IN(18,20,22)');
  checks=replace(checks,'sum(price) NOT IN(12,14)','sum(price) NOT IN(11,12,14)');
  checks=replace(checks,'WHEN max(CASE WHEN extended=0 THEN price ELSE 0 END)=12 THEN sum(price)<>20',
    `WHEN max(CASE WHEN extended=0 THEN price ELSE 0 END)=11 THEN sum(price)<>18
      WHEN max(CASE WHEN extended=0 THEN price ELSE 0 END)=12 THEN sum(price) NOT IN(18,20)`);
  checks=replace(checks,'ELSE sum(price) NOT IN(20,22)','ELSE sum(price) NOT IN(18,20,22)');
  return sql.slice(0,start)+checks+sql.slice(end);
}
