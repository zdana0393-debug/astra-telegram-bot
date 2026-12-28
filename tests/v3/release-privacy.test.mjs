import test from 'node:test';
import assert from 'node:assert/strict';
import {readFileSync} from 'node:fs';
import {createHash} from 'node:crypto';
import {rejectFile3,secretInText3,releasePolicy3} from '../../scripts/security-3.mjs';
import {throttled} from '../../src/v3/guard.mjs';
import {setup3} from './helpers.mjs';

test('Public package rejects private registries, database dumps and signed deployment files',()=>{
  for(const name of ['tmp/private/data.json','ASTRA_3_SEC_PRIVATE.js','features-before.sql','backup.sql',
    'safe/telegram-registry.json','registry.key','db.sqlite','env/.dev.vars','roll1-new.sql',
    '.wrangler/config/default.toml','folder\\.env.local','run.bookmark','http.har'])
    assert.equal(rejectFile3(name),true,name);
  for(const name of ['release/ASTRA_3_WORKER.js','scripts/build-astra251.mjs','migrations/0033_astra3.sql'])
    assert.equal(rejectFile3(name),false,name);
  for(const text of ['123456789:'+ 'S'.repeat(35),'ASTRA_ADMIN_KEY="'+ 'E'.repeat(48)+'"',
    'oauth_token = "'+'F'.repeat(64)+'"','-----BEGIN '+'PRIVATE KEY-----',
    'INSERT INTO astra_users VALUES('+'1'.repeat(10)+',NULL)'])
    assert.equal(secretInText3(text),true);
});

test('The public file must contain the approved guard paths and an empty Tarot registry',()=>{
  const code=readFileSync('release/ASTRA_3_WORKER.js');
  const manifest=JSON.parse(readFileSync('release/ASTRA_3_MANIFEST.json'));
  releasePolicy3(code,manifest);
  const changed=Buffer.from(code.toString().replace('privateTarotArtRegistry=null','privateTarotArtRegistry={}'));
  assert.throws(()=>releasePolicy3(changed,manifest),/RELEASE_DIGEST/);
  assert.throws(()=>releasePolicy3(changed,{...manifest,bytes:changed.length,worker_sha256:createHash('sha256').update(changed).digest('hex')}),/PRIVATE_REGISTRY/);
});

test('A user can still stop delivery, view privacy or erase a profile after exhausting the quota',async()=>{
  const env={ASTRA_BONUS_FENCE_KEY:'A'.repeat(40),ASTRA_RATE_LIMIT:{limit:async()=>({success:false})}};
  const cb=data=>({callback_query:{data,from:{id:101}}});
  for(const k of ['shell:privacy','shell:consent28:stop','shell:notifications:disable',
    'shell:v:cancel:'+'e'.repeat(24),'erase3:1784000000:'+'c'.repeat(24)])assert.equal(await throttled(env,cb(k)),false);
  for(const k of ['shell:privacy:more','erase3:','shell:v:cancel:','shell:consent28:stopmore'])
    assert.equal(await throttled(env,cb(k)),true);
});

test('Each privacy section fits a message and the Worker never takes webhook keys from the URL',async t=>{
  const c=await setup3();
  t.after(()=>c.close());
  const {env,bot,calls}=c.fake;
  const before=c.trace.length;
  const msg=c.message(12,'/privacy');
  const response=await bot.fetch(new Request('https://synthetic.invalid/telegram-webhook?token=test',{
    method:'POST',headers:{'X-Telegram-Bot-Api-Secret-Token':env.ASTRA_WEBHOOK_SECRET},body:JSON.stringify(msg)}),env);
  assert.equal(response.status,403);
  assert.equal(c.trace.length,before);
  assert.equal((await c.fake.hook(msg)).status,200);
  const parts=calls.filter(x=>x.method==='sendMessage').map(x=>x.body);
  assert.ok(parts.every(body=>body.text.length<=4096&&body.protect_content===true));
  const text=parts.map(body=>body.text).join('\n');
  assert.match(text,/ref_/);
  assert.match(text,/24 часа/);
});
