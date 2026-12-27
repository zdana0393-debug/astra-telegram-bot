import {test} from 'node:test';
import assert from 'node:assert/strict';
import {DatabaseSync} from 'node:sqlite';
import {readFileSync} from 'node:fs';
import {gzipSync} from 'node:zlib';
import {deckPlates3} from '../../src/v3/deck-plates.mjs';
import {sendDeck3} from '../../src/v3/deck.mjs';
import {validateSnapshot} from '../../src/tarot25/reader-v2.mjs';
import {createReadingV2} from '../../src/tarot25/engine-v2.mjs';
import {seededRng} from '../../src/tarot25/engine.mjs';
import {SPREADS} from '../../src/tarot25/spreads.mjs';
import names from '../../data/tarot25-art-contract07.json' with {type:'json'};
import legacy from '../fixtures/tarot25/reading-v1.json' with {type:'json'};

function fixture(t,snapshot=legacy) {
  const db=new DatabaseSync(':memory:');
  t.after(()=>db.close());
  const owner={telegram_id:12,generation:'fixture-owner'};
  const material={...owner,snapshot:structuredClone(snapshot),result:snapshot.text,
    snapshot_json:JSON.stringify(snapshot),offer_id:'c'.repeat(32)};
  db.exec("CREATE TABLE astra_users(telegram_id INTEGER PRIMARY KEY);"+
    "CREATE TABLE astra_user_policy(telegram_id INTEGER PRIMARY KEY,generation TEXT);"+
    "CREATE TABLE astra_tarot25_purchases29(offer_id TEXT PRIMARY KEY,telegram_id INTEGER,generation TEXT,snapshot_json TEXT,result TEXT);"+
    "INSERT INTO astra_users VALUES(12);INSERT INTO astra_user_policy VALUES(12,'fixture-owner');");
  db.prepare('INSERT INTO astra_tarot25_purchases29 VALUES(?,?,?,?,?)').run(
    material.offer_id,owner.telegram_id,owner.generation,material.snapshot_json,material.result);
  const sent=[],trace=[];
  const env={ASTRA_DECK3_ENABLED:'true',DB:{prepare(sql){
    trace.push('query');
    const statement=db.prepare(sql);
    return {bind:(...values)=>({first:async()=>statement.get(...values)})};
  }}};
  const deliver=async(method,form)=>{
    trace.push('telegram');
    sent.push({method,form});
    return snapshot.cards.map((_,i)=>({message_id:i+1,chat:{type:'private',id:12},photo:[{file_id:'ACK_FIXTURE'}]}));
  };
  const run=(send=deliver)=>sendDeck3(env,owner,material,validateSnapshot,send);
  return {db,owner,material,env,trace,sent,run};
}

test('78 canonical upright JPEGs have distinct bytes, no camera metadata and fit the compressed budget',()=>{
  const source=readFileSync(new URL('../../src/v3/deck-plates.mjs',import.meta.url));
  assert.ok(gzipSync(source).length<1400000);
  assert.equal(Object.keys(deckPlates3).length,78);
  const seen=new Set();
  for(const card of names){
    const [label,image]=deckPlates3[card.card_id];
    assert.equal(label,card.name_ru);
    const bytes=Buffer.from(image,'base64');
    assert.equal(bytes.readUInt16BE(),0xffd8);
    assert.equal(bytes.readUInt16BE(bytes.length-2),0xffd9);
    assert.ok(!bytes.includes(Buffer.from('Exif')));
    seen.add(image);
  }
  assert.equal(seen.size,78);
});

for(const spread of SPREADS) test('Saved '+spread.spread_id+' has one protected album in exact snapshot order',async t=>{
  const snapshot=createReadingV2({spread_id:spread.spread_id,theme:spread.theme,rng:seededRng(spread.spread_id)});
  const c=fixture(t,snapshot);
  assert.deepEqual(await c.run(),{state:'sent',http:1,cards:snapshot.cards.length});
  assert.deepEqual(c.trace,['query','telegram']);
  const {method,form}=c.sent[0];
  assert.equal(method,'sendMediaGroup');
  assert.equal(form.get('chat_id'),'12');
  assert.equal(form.get('protect_content'),'true');
  const items=JSON.parse(form.get('media'));
  assert.equal(items.length,snapshot.cards.length);
  for(const [i,{card_id,reversed}] of snapshot.cards.entries()){
    const [name,image]=deckPlates3[card_id];
    assert.deepEqual(items[i],{type:'photo',media:'attach://plate'+i,
      caption:'Карта '+(i+1)+' · '+name+' · '+(reversed?'перевёрнутое':'прямое')+' положение'});
    const attachment=form.get('plate'+i);
    assert.equal(attachment.type,'image/jpeg');
    assert.equal(Buffer.from(await attachment.arrayBuffer()).toString('base64'),image);
  }
});

test('OFF, legacy text and mismatched snapshots do not even prepare ownership SQL',async t=>{
  const c=fixture(t);
  for(const flag of [false,undefined,1,'false',true]){
    c.env.ASTRA_DECK3_ENABLED=flag;
    assert.equal((await c.run()).state,'disabled');
  }
  c.env.ASTRA_DECK3_ENABLED='true';
  const pristine=structuredClone(c.material);
  for(const bad of [
    {snapshot:undefined},{offer_id:'unknown'},{telegram_id:13},{generation:'other'},
    {snapshot_json:'{}'},{result:'not purchased'}
  ]){
    Object.assign(c.material,pristine,bad);
    assert.equal((await c.run()).http,0);
  }
  Object.assign(c.material,pristine);
  c.material.snapshot.cards[0].card_id='__proto__';
  c.material.snapshot_json=JSON.stringify(c.material.snapshot);
  assert.equal((await c.run()).http,0);
  assert.deepEqual(c.trace,[]);
});

test('History snapshots from the original 2.5 reader remain valid. Wrong chat and transport failures never retry',async t=>{
  const c=fixture(t);
  assert.equal((await c.run()).state,'sent');
  for(const [code,state] of [[403,'rejected'],[429,'rate_limited'],[500,'unknown'],[null,'unknown']]){
    let attempts=0;
    const result=await c.run(async()=>{attempts++;throw Object.assign(Error('fixture'),{telegramCode:code});});
    assert.equal(attempts,1);
    assert.deepEqual(result,{state,http:1});
  }
  assert.deepEqual(await c.run(async()=>{throw Object.assign(Error('budget'),{code:'UI_OPERATION_BUDGET'});}),
    {state:'deferred',http:0});
  assert.equal((await c.run(async()=>legacy.cards.map((_,i)=>({message_id:i+1,chat:{id:99,type:'private'},photo:[{file_id:'ACK'}]})))).state,'unknown');
});

test('Deleted profile, changed generation, missing purchase or changed database result never send bytes',async t=>{
  for(const change of [
    'DELETE FROM astra_users',
    "UPDATE astra_user_policy SET generation='different'",
    'DELETE FROM astra_tarot25_purchases29',
    "UPDATE astra_tarot25_purchases29 SET result='changed'",
    "UPDATE astra_tarot25_purchases29 SET snapshot_json='{}'"
  ]){
    const c=fixture(t);
    c.db.exec(change);
    assert.deepEqual(await c.run(),{state:'unavailable',http:0});
    assert.deepEqual(c.trace,['query']);
  }
});
