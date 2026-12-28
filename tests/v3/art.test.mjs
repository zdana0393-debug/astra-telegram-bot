import {test} from 'node:test';
import assert from 'node:assert/strict';
import {artFile,artInfo,artKeys} from '../../src/v3/art.mjs';
import {plates3} from '../../src/v3/plates.mjs';
import {illustrations,deck} from '../../scripts/art3.mjs';
import contract from '../../data/tarot25-art-contract07.json' with {type:'json'};

test('The 14 original embedded plates are valid, distinct, and fit the Worker budget',()=>{
  assert.deepEqual(Object.keys(plates3),artKeys);
  const entries=Object.values(plates3);
  assert.equal(new Set(entries).size,14);
  assert.ok(JSON.stringify(plates3).length<600000);
  for(const key of artKeys) {
    assert.ok(artInfo(key).alt_text.length>20);
    const data=Buffer.from(plates3[key],'base64');
    assert.equal(data.readUInt16BE(),0xffd8);
    assert.equal(data.readUInt16BE(data.length-2),0xffd9);
    assert.equal(data.includes(Buffer.from('Exif')),false);
  }
  assert.equal(artInfo('advice-special').rarity,'special');
  assert.equal(artInfo('archive').rarity,null);
});

test('Malformed, remote or inherited media identifiers never become Telegram input',()=>{
  const file='FIXTURE_ONLY_123456789';
  assert.equal(artFile({moon:file},'moon'),file);
  assert.equal(artFile(JSON.stringify({moon:file}),'moon'),file);
  for (const id of [null,'','https://example.invalid/x.png','../../file','<img src=1>','A'.repeat(513),[],true,12]) {
    assert.equal(artFile({moon:id},'moon'),null);
  }
  for (const registry of [undefined,'{}','{',' '.repeat(17000),Object.create({moon:file}),
    Object.defineProperty({},'moon',{get(){throw Error('getter');}})]) {
    assert.equal(artFile(registry,'moon'),null);
  }
  for (const key of ['__proto__','constructor','not_in_catalog',null]) {
    assert.equal(artInfo(key),null);
    assert.equal(artFile({[key]:file},key),null);
  }
});

test('14 decorative plates and 78 independent works have stable identifiers and no network references',()=>{
  const cards=deck(), all=[...illustrations(),...cards];
  assert.deepEqual(cards.map(({card_id,title})=>({card_id,name_ru:title})),contract);
  assert.equal(new Set(all.map(a=>a.asset_id)).size,92);
  assert.equal(new Set(all.map(a=>a.art_id)).size,92);
  assert.deepEqual(cards,deck());
  for (const item of all) {
    assert.ok(item.svg.includes('<title>'+item.title+'</title>'));
    assert.ok(item.svg.includes('<desc>'+item.alt_text+'</desc>'));
    assert.doesNotMatch(item.svg,/<script|href=|<image|<foreignObject|NaN|undefined|Infinity|onload=/i);
    assert.equal(item.svg.match(/<g /g)?.length,item.svg.match(/<\/g>/g)?.length);
  }
});
