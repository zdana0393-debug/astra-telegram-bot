import {test} from 'node:test';
import assert from 'node:assert/strict';
import fs from 'node:fs';
import path from 'node:path';
import {tmpdir} from 'node:os';
import {pathToFileURL} from 'node:url';
import {spawnSync} from 'node:child_process';
import {createHash} from 'node:crypto';
import names from '../../data/tarot25-art-contract07.json' with {type:'json'};
import {assemblePrivate3,writePrivate3} from '../../scripts/private-art3.mjs';
import {writePrivateArtCandidate} from '../../scripts/build-tarot-art-private.mjs';
import {fixtureFolders} from '../astra251/private-fixture.mjs';

const sha=data=>createHash('sha256').update(data).digest('hex');
const base={
  worker:fs.readFileSync('release/ASTRA_3_WORKER.js'),
  manifest:JSON.parse(fs.readFileSync('release/ASTRA_3_MANIFEST.json')),
  migration:fs.readFileSync('migrations/0033_astra3.sql')
};
const registry={
  version:'astra-telegram-art-v1',deck_version:'rws78-v1',art_version:'synthetic-verification',
  realm:'test',bot_id:901,source_manifest_sha256:'a'.repeat(64),
  cards:names.map(({card_id})=>({card_id,
    upright:{file_id:'SYNTHETIC_UPRIGHT_'+card_id},reversed:{file_id:'SYNTHETIC_REVERSED_'+card_id}}))
};
const json=JSON.stringify(registry);
function workspace(t){
  const dir=fs.mkdtempSync(path.join(fs.realpathSync(tmpdir()),'astra-fixture-'));
  t.after(()=>fs.rmSync(dir,{recursive:true,force:true}));
  return dir;
}

test('Private 3.0 delta changes only the null literal. It also supports the Python loader JSON spacing',()=>{
  const output=assemblePrivate3(JSON.stringify(registry,null,2));
  assert.equal(output.toString().replace('const privateTarotArtRegistry='+json+';',
    'const privateTarotArtRegistry=null;'),base.worker.toString());
  assert.equal(output.length,base.worker.length+Buffer.byteLength(json)-4);
  assert.equal(sha(base.worker),base.manifest.worker_sha256);
  assert.equal(spawnSync(process.execPath,['--input-type=module','--check'],{input:output}).status,0);
});

test('Manifest refuses modified Worker, SQL, version, missing or repeated anchor',()=>{
  assert.throws(()=>assemblePrivate3(json,{...base,worker:Buffer.concat([base.worker,Buffer.from(' ')])}),/PUBLIC_MANIFEST/);
  assert.throws(()=>assemblePrivate3(json,{...base,migration:Buffer.from('changed')}),/PUBLIC_MANIFEST/);
  assert.throws(()=>assemblePrivate3(json,{...base,manifest:{...base.manifest,version:'2.5'}}),/PUBLIC_MANIFEST/);
  for(const worker of [Buffer.from('const other=null;'),Buffer.concat([base.worker,Buffer.from('const privateTarotArtRegistry=null;')])]){
    const manifest={...base.manifest,worker_sha256:sha(worker),bytes:worker.length};
    assert.throws(()=>assemblePrivate3(json,{...base,worker,manifest}),/PUBLIC_ANCHOR/);
  }
});

test('Reject incomplete, extra, duplicate, mismatched and malformed registry fields before writing',()=>{
  for(const change of [
    r=>r.cards.pop(),
    r=>r.cards[2].card_id=r.cards[1].card_id,
    r=>r.cards[2].reversed.file_id=r.cards[7].upright.file_id,
    r=>r.cards[2].upright.file_id='https://example.invalid/',
    r=>r.cards[2].upright.extra='private',
    r=>r.cards[0].upright.file_id='with.dots',
    r=>r.source_manifest_sha256='z'.repeat(64),
    r=>r.bot_id=2**52,
    r=>r.realm='staging',
    r=>r.token='SHOULD_NEVER_APPEAR',
    r=>r.art_version=['ARRAY']
  ]){
    const item=structuredClone(registry);
    change(item);
    assert.throws(()=>assemblePrivate3(JSON.stringify(item),base),/STOP_REGISTRY/);
  }
  for(const text of ['not JSON',json.slice(0,-1),json.replace('"bot_id":','"bot_id":2,"bot_id":'),json+' '.repeat(131072)])
    assert.throws(()=>assemblePrivate3(text,base),/STOP_REGISTRY/);
});

test('Both local assemblers refuse overwrite and in-repo output without reading private data', t=>{
  const dir=workspace(t),input=path.join(dir,'registry.json'),output=path.join(dir,'out.js');
  fs.writeFileSync(input,json,{mode:0o600});
  fs.writeFileSync(output,'original');
  for(const build of [writePrivateArtCandidate,writePrivate3]) {
    assert.throws(()=>build(input,output),/NEW_PRIVATE_OUTPUT/);
    assert.throws(()=>build(input,path.resolve('private-leak.js')),/OUTSIDE_GIT/);
    assert.throws(()=>build('registry.json',output),/ABSOLUTE/);
  }
  assert.equal(fs.readFileSync(output,'utf8'),'original');
  assert.equal(fs.readFileSync(input,'utf8'),json);
});

test('CLI does not print the private path, unrecognized arguments, IDs or malformed JSON',t=>{
  const folder=workspace(t);
  const input=path.join(folder,'SYNTHETIC_PRIVATE_LABEL.json');
  for(const args of [[],['--local-only','--registry',input,'--output',path.join(folder,'new.js')],['--network',input]]){
    const r=spawnSync(process.execPath,['scripts/private-art3.mjs',...args],{encoding:'utf8'});
    assert.equal(r.status,1);
    assert.equal(r.stdout,'');
    assert.match(r.stderr.trim(),/^STOP_[A-Z0-9_:]+$/);
    assert.ok(!r.stderr.includes('SYNTHETIC'));
  }
});

test('The assembled Worker only sends a matching synthetic card and respects the separate Tarot gate',async t=>{
  const folder=workspace(t);
  const module=path.join(folder,'worker.mjs');
  fs.writeFileSync(module,assemblePrivate3(json),{mode:0o600});
  const {default:worker}=await import(pathToFileURL(module));
  const {setup251}=await import('../astra251/helpers.mjs');
  const c=await setup251({worker,enrolled:true,upgradeSQL:base.migration.toString()});
  t.after(()=>c.close());
  const photos=()=>c.fake.calls.filter(x=>x.method==='sendPhoto');
  const send=()=>c.fake.hook(c.fake.click(12,'tarot:day'));
  c.fake.env.ASTRA_TAROT_ART_ENABLED='false';
  await send();
  assert.equal(photos().length,0);
  c.fake.env.ASTRA_TAROT_ART_ENABLED='true';
  c.fake.env.ASTRA_TELEGRAM_TEST_MODE='false';
  await send();
  assert.equal(photos().length,0);
  c.fake.env.ASTRA_TELEGRAM_TEST_MODE='true';
  await send();
  assert.equal(photos().length,1);
  assert.match(photos()[0].body.photo,/^SYNTHETIC_(UPRIGHT|REVERSED)_major-/);
});

// Windows AppContainer cannot create protected DACLs. Explicitly opt into a
// Windows desktop-only check on a new empty TEMP directory with synthetic IDs.
if(process.platform!=='win32'||process.env.ASTRA_PRIVATE_ACL_TEST==='1')
test('Private file roundtrip uses the existing ACL helper, keeps registry intact and preserves 2.5 output',()=>{
  const {dir,output}=fixtureFolders();
  try {
    const input=path.join(dir,'telegram-registry.json'),target=path.join(output,'ASTRA3.js');
    fs.writeFileSync(input,json,{mode:0o600});
    const receipt=writePrivate3(input,target);
    assert.equal(receipt.sha256,sha(fs.readFileSync(target)));
    assert.equal(receipt.deployed,false);
    assert.equal(receipt.art_default,'OFF');
    assert.equal(JSON.stringify(receipt).includes('SYNTHETIC_'),false);
    assert.deepEqual(fs.readFileSync(target),assemblePrivate3(json));
    assert.equal(fs.readFileSync(input,'utf8'),json);
    if(process.platform!=='win32') assert.equal(fs.statSync(target).mode&0o777,0o600);
    const old=path.join(output,'ASTRA25.js');
    assert.equal(writePrivateArtCandidate(input,old).release_profile,'local-candidate');
    assert.ok(fs.readFileSync(old,'utf8').includes('ASTRA-2.5-private-art-local'));
    fs.linkSync(input,path.join(dir,'second.json'));
    for (const build of [writePrivateArtCandidate,writePrivate3])
      assert.throws(()=>build(input,path.join(dir,'new.js')),/UNSAFE_REGISTRY/);
  }finally{fs.rmSync(dir,{recursive:true,force:true});}
});
