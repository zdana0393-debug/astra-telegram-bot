import {readFileSync,writeFileSync} from 'node:fs';
import {fileURLToPath} from 'node:url';
import {createHash} from 'node:crypto';
import {build3,schema3} from './build-3.mjs';
import {integrity3,statementBudget3} from './check-3.mjs';
import {schema34} from './lib/schema34.mjs';
import {transition35} from './lib/schema35.mjs';
import {priceChecks35} from './lib/prices35.mjs';
import {boostChecks35} from './lib/boost35.mjs';
import {releasePolicy3} from './security-3.mjs';

const sha=x=>createHash('sha256').update(x).digest('hex');
export function files35(){
 const {full,before,after,rollback}=transition35(schema34(schema3().full));
 const join=statements=>statements.join(';\n')+';\n';
 const audit=priceChecks35(integrity3(true,full))+join(boostChecks35);
 const up=join([...before,...after]),down=join(rollback);
 for(const sql of [audit,up,down])statementBudget3(sql);
 return {audit,up,down};
}
export async function publishLocal35(){
 const {audit,up,down}=files35();
 const {code,stats}=await build3({vault:true,friendly:true});
 const manifest={...stats,schema:35,source_schema:34,migration_sha256:sha(up),rollback_sha256:sha(down),audit_sha256:sha(audit)};
 releasePolicy3(Buffer.from(code),manifest);
 for(const [file,data] of Object.entries({
  'release/ASTRA_3_FRIENDLY.js':code,'release/ASTRA_3_FRIENDLY.json':JSON.stringify(manifest,null,2)+'\n',
  'migrations/0035_friendly.sql':up,'release/ASTRA_3_ROLLBACK_0035.sql':down,'scripts/check_integrity_astra35.sql':audit
 })){
  const dest=new URL('../'+file,import.meta.url);
  writeFileSync(dest,data);
  if(sha(readFileSync(dest))!==sha(data))throw Error('PACKAGE35');
 }
 return manifest;
}
if(process.argv[1]===fileURLToPath(import.meta.url))console.log(await publishLocal35());
