import {test} from 'node:test';
import assert from 'node:assert/strict';
import {questions, describe, collectible} from '../../src/v3/personal.mjs';
import catalog from '../../data/forecast/catalog.v1.json' with {type:'json'};

const three = n => Array.from({length:6},(_,i) => Math.floor(n/3**i)%3);
function editorial(text) {
  assert.ok(text.length<=3800);
  assert.doesNotMatch(text,/undefined|null|<|>|оккульт|гарант|диагноз|беремен|100%|исцел|измен[ау]|неизбежн/iu);
}

test('All 12 signs and every portrait combination render distinct, bounded readings', () => {
  const alternatives = new Set();
  for (const s of catalog.signs) {
    const form=questions('portrait',s.sign_id);
    assert.equal(form.length,6);
    assert.ok(form.every(({text,options}) => text.length>0 && options.length===3));
    const unique = new Set();
    for(let i=0;i<3**6;i++) {
      const answers=three(i);
      const brief=describe('portrait',s.sign_id,answers);
      const full=describe('portrait',s.sign_id,answers,true);
      unique.add(brief);
      editorial(brief);
      editorial(full);
      assert.ok(full.length>brief.length+300);
      assert.match(brief,/Палитра Астры/);
      assert.match(brief,/камень по зодиакальному перечню/);
      assert.doesNotMatch(brief,/Второй ракурс/);
      const second=full.match(/Второй ракурс · (.+?)\n/)[1];
      alternatives.add(second);
      assert.ok(!brief.includes(second));
    }
    assert.equal(unique.size,3**6);
  }
  assert.equal(alternatives.size,3);
});

test('Pair readings use only the voluntary A and B answers, including all sign and axis combinations', () => {
  const form = questions('pair','aries');
  assert.deepEqual(form.map(q=>q.options.length),[13,3,3,3,3,3,3,13,3,3,3,3,3,3]);
  for (let a=0;a<=12;a++) for (let b=0;b<=12;b++) {
    for(let i=0;i<9;i++) {
      const answers=[a,...Array(6).fill(i%3),b,...Array(6).fill(Math.floor(i/3))];
      const brief=describe('pair','libra',answers);
      const full=describe('pair','aries',answers,true);
      editorial(brief);
      editorial(full);
      assert.equal(brief,describe('pair','taurus',answers));
      assert.match(brief,/По представлению инициатора/);
      assert.match(full,/Три сцены/);
      assert.doesNotMatch(brief,/Три сцены|%/);
      assert.equal(brief.match(/• /g).length,6);
      if(!a && !b) assert.match(brief,/Знаки пропущены/);
      if(a) assert.ok(brief.includes(form[0].options[a]));
      if(b) assert.ok(brief.includes(form[7].options[b]));
    }
  }
});

test('Question objects are independent. Invalid or missing fields cannot reach the report', () => {
  questions('pair')[0].options[0]='changed';
  assert.equal(questions('pair')[0].options[0],'Пропустить');
  assert.throws(()=>questions('weather'),/PERSONAL_KIND/);
  for(const invalid of ['<i>x</i>','__proto__','Virgo',null,13]) {
    assert.throws(()=>questions('portrait',invalid),/PERSONAL_SIGN/);
  }
  for(const invalid of ['0','<i>x</i>','__proto__',-1,null,NaN,Infinity,0.5,3]) {
    assert.throws(()=>describe('portrait','aries',[invalid,1,1,1,1,1]),/PERSONAL_ANSWERS/);
  }
  for(const invalid of [[],{},new Array(14),Array(15).fill(0),[13,...Array(13).fill(0)]]) {
    assert.throws(()=>describe('pair','aries',invalid),/PERSONAL_ANSWERS/);
  }
  assert.throws(()=>describe('portrait','aries',three(1),'yes'),/PERSONAL_ANSWERS/);
});

test('Archive drawing is stable, versioned and independent of order or payment', () => {
  const today = collectible('2025-05-05','abc');
  assert.equal(today.rarity,'common');
  assert.equal(today.index,96);
  assert.equal(today.art_id,'astra.v3.1.advice-common');
  for(const date of ['2025-02-29','2025-2-9','2025-02-30',null,55,'2025-01-01T00:00:00Z']) {
    assert.throws(()=>collectible(date,'fixture'),/COLLECTION_KEY/);
  }
  for(const seed of ['', ' ', 'z'.repeat(500), null, NaN, {}]) {
    assert.throws(()=>collectible('2024-02-29',seed),/COLLECTION_KEY/);
  }
  assert.deepEqual(collectible('2025-05-05','abc'),today);
  assert.deepEqual(collectible('2024-02-29',24),collectible('2024-02-29','24'));
});

test('100k synthetic users follow both independent distributions and never exceed 98', () => {
  const counts = {common:0,rare:0,special:0}, bands=[0,0,0], notes=new Set();
  for (let i=1;i<=100000;i++) {
    const c=collectible('2025-12-31',i);
    assert.equal(c.asset_id,'advice-'+c.rarity);
    assert.ok(Number.isInteger(c.index) && c.index>=18 && c.index<=98);
    counts[c.rarity]++;
    bands[c.index>=82?0:c.index>=60?1:2]++;
    notes.add(c.quote);
  }
  assert.ok(Math.abs(counts.common-94000)<400 && Math.abs(counts.rare-5500)<400 && Math.abs(counts.special-500)<110);
  assert.ok(Math.abs(bands[0]-94500)<400 && Math.abs(bands[1]-5000)<400 && Math.abs(bands[2]-500)<110);
  assert.ok(notes.size>=39);
  notes.forEach(editorial);
});
