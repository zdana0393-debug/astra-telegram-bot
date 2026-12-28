import {readFileSync,writeFileSync} from 'node:fs';
import {fileURLToPath} from 'node:url';
import {createHash} from 'node:crypto';
import {build3,schema3} from './build-3.mjs';
import {integrity3,statementBudget3} from './check-3.mjs';
import {schema34} from './lib/schema34.mjs';
import {schema35} from './lib/schema35.mjs';
import {schema36} from './lib/schema36.mjs';
import {transition37} from './lib/schema37.mjs';
import {priceChecks35} from './lib/prices35.mjs';
import {priceChecks36} from './lib/prices36.mjs';
import {starChecks36} from './lib/stars36.mjs';
import {boostChecks37} from './lib/boost37.mjs';
import {releasePolicy3} from './security-3.mjs';

const sha=x=>createHash('sha256').update(x).digest('hex');
export function files37(){
 const {full,before,after,rollback}=transition37(schema36(schema35(schema34(schema3().full))));
 const join=statements=>statements.join(';\n')+';\n';
 const audit=starChecks36(priceChecks36(priceChecks35(integrity3(true,full)))+join(boostChecks37));
 const up=join([...before,...after]),down=join(rollback);
 for(const sql of [audit,up,down])statementBudget3(sql);
 return {audit,up,down};
}
export async function publishLocal37(){
 const {audit,up,down}=files37();
 const {code,stats}=await build3({vault:true,friendly:true,generous:true,daily:true});
 const manifest={...stats,schema:37,source_schema:36,migration_sha256:sha(up),rollback_sha256:sha(down),audit_sha256:sha(audit)};
 releasePolicy3(Buffer.from(code),manifest);
 for(const [file,data] of Object.entries({
  'release/ASTRA_3_DAILY.js':code,'release/ASTRA_3_DAILY.json':JSON.stringify(manifest,null,2)+'\n',
  'migrations/0037_daily.sql':up,'release/ASTRA_3_ROLLBACK_0037.sql':down,'scripts/check_integrity_astra37.sql':audit
 })){
  const dest=new URL('../'+file,import.meta.url);
  writeFileSync(dest,data);
  if(sha(readFileSync(dest))!==sha(data))throw Error('PACKAGE37');
 }
 return manifest;
}
if(process.argv[1]===fileURLToPath(import.meta.url))console.log(await publishLocal37());
