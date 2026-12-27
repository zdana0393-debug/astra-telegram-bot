import {readFileSync,writeFileSync} from 'node:fs';
import {fileURLToPath} from 'node:url';
import {createHash} from 'node:crypto';
import {build3,schema3} from './build-3.mjs';
import {integrity3,statementBudget3} from './check-3.mjs';
import {schema34} from './lib/schema34.mjs';
import {schema35} from './lib/schema35.mjs';
import {transition36} from './lib/schema36.mjs';
import {priceChecks35} from './lib/prices35.mjs';
import {priceChecks36} from './lib/prices36.mjs';
import {starChecks36} from './lib/stars36.mjs';
import {boostChecks36} from './lib/boost36.mjs';
import {releasePolicy3} from './security-3.mjs';

const sha=x=>createHash('sha256').update(x).digest('hex');
export function files36(){
 const {full,before,after,rollback}=transition36(schema35(schema34(schema3().full)));
 const join=statements=>statements.join(';\n')+';\n';
 const audit=starChecks36(priceChecks36(priceChecks35(integrity3(true,full)))+join(boostChecks36));
 const up=join([...before,...after]),down=join(rollback);
 for(const sql of [audit,up,down])statementBudget3(sql);
 return {audit,up,down};
}
export async function publishLocal36(){
 const {audit,up,down}=files36();
 const {code,stats}=await build3({vault:true,friendly:true,generous:true});
 const manifest={...stats,schema:36,source_schema:35,migration_sha256:sha(up),rollback_sha256:sha(down),audit_sha256:sha(audit)};
 releasePolicy3(Buffer.from(code),manifest);
 for(const [file,data] of Object.entries({
  'release/ASTRA_3_REWARDS.js':code,'release/ASTRA_3_REWARDS.json':JSON.stringify(manifest,null,2)+'\n',
  'migrations/0036_rewards.sql':up,'release/ASTRA_3_ROLLBACK_0036.sql':down,'scripts/check_integrity_astra36.sql':audit
 })){
  const dest=new URL('../'+file,import.meta.url);
  writeFileSync(dest,data);
  if(sha(readFileSync(dest))!==sha(data))throw Error('PACKAGE36');
 }
 return manifest;
}
if(process.argv[1]===fileURLToPath(import.meta.url))console.log(await publishLocal36());
