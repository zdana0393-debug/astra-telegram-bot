import fs from 'node:fs';
import worker from '../../release/ASTRA_3_WORKER.js';
import {setup251} from '../astra251/helpers.mjs';

export async function setup3(options={}){
  const c=await setup251({enrolled:true,...options,worker,upgradeSQL:fs.readFileSync('migrations/0033_astra3.sql','utf8')});
  Object.assign(c.fake.env,{ASTRA_TAROT_ART_ENABLED:'false',ASTRA_ART3_ENABLED:'false'});
  c.fake.calls.length=0;
  return c;
}
