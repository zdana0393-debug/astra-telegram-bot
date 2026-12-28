import test from 'node:test';
import assert from 'node:assert/strict';
import { parseBirth, birthHelp, natal, moon } from '../../src/v3/sky.mjs';
import { chart, aspectsOf } from '../../src/v3/sky/coordinates.mjs';

const example = '2000-01-01 15:00 55.7558 37.6173 Europe/Moscow';

test('birth help example is valid, canonical and round-trippable', () => {
  assert.ok(birthHelp.includes(example));
  const b = parseBirth(example);
  assert.deepEqual(b, { utc:'2000-01-01T12:00:00.000Z', zone:'Europe/Moscow', lat:55.7558, lon:37.6173 });
  assert.deepEqual(parseBirth(' 2000-01-01   15:00 +55,755800 37.61730 Europe/Moscow +03:00 '), b);
  assert.equal(natal(JSON.parse(JSON.stringify(b))), natal(b));
});

test('Moscow uses the offset at birth, Nepal allows fractional hours, dates wrap', () => {
  assert.equal(parseBirth('2013-05-10 00:00 55.7 37.6 Europe/Moscow').utc, '2013-05-09T20:00:00.000Z');
  assert.equal(parseBirth('2015-05-10 00:00 55.7 37.6 Europe/Moscow').utc, '2015-05-09T21:00:00.000Z');
  assert.equal(parseBirth('2000-01-01 00:00 27.7 85.3 Asia/Kathmandu').utc, '1999-12-31T18:15:00.000Z');
  assert.equal(parseBirth('2000-02-29 23:55 34 -118 America/Los_Angeles').utc, '2000-03-01T07:55:00.000Z');
});

test('DST fold requires matching offset, including Lord Howe half-hour fold', () => {
  const ny = '2024-11-03 01:30 40.7128 -74.006 America/New_York';
  assert.throws(() => parseBirth(ny), /дважды.+-04:00.+-05:00/);
  assert.equal(parseBirth(ny + ' -04:00').utc, '2024-11-03T05:30:00.000Z');
  assert.equal(parseBirth(ny + ' -05:00').utc, '2024-11-03T06:30:00.000Z');
  assert.throws(() => parseBirth(ny + ' +00:00'), /не совпадает/);
  assert.throws(() => parseBirth('2024-04-07 01:35 -31.5 159.1 Australia/Lord_Howe'), /дважды/);
  assert.throws(() => parseBirth(example + ' +04:00'), /не совпадает/);
});

test('reject skipped clock times and dates with no silent repair', () => {
  assert.throws(() => parseBirth('2024-03-10 02:30 40 -74 America/New_York'), /времени/);
  assert.throws(() => parseBirth('2011-12-30 12:00 -13 -171 Pacific/Apia'), /времени/);
  assert.throws(() => moon('2011-12-30', 'Pacific/Apia'), /времени/);
  assert.throws(() => moon('2024-02-30', 'UTC'), /дату/);
});

test('bounded strict input, no PII in error messages or forged rendering', () => {
  for (const input of [
    null, 2, {}, '', 'x'.repeat(151), example + '\n', example + ' <b>secret</b>',
    '1900-02-29 12:00 1 1 UTC', '2099-01-01 01:01 0 0 UTC', '1899-12-31 23:59 0 0 UTC',
    '2000-01-01 24:00 12 12 UTC', '2000-01-01 23:60 0 0 UTC', '2000-01-01 35 40 UTC',
    '2000-01-01 09:00 0 0 +03:00', '2000-01-01 09:00 0 0 XXX/Unknown',
    ...['0 181', '-90 0', '90 0', '91 50', '0 1e2', '0 0x25', 'NaN 0', '1.0000001 0',
        '0 -180.001', 'Infinity 1'].map(p => '2000-01-01 12:00 ' + p + ' UTC')
  ]) {
    assert.throws(() => parseBirth(input), e => e instanceof Error && !/2000-01-01|secret|55\.7558|Unknown/.test(e.message));
  }
  const valid = parseBirth(example);
  for (const bad of [{lat:NaN}, {lon:181}, {zone:'<b>@name</b>'}, {utc:'2024-02-31T12:00:00.000Z'}]) {
    assert.throws(() => natal({...valid, ...bad}));
  }
});

test('aspects use short arc and inclusive orb thresholds', () => {
  const pair = (a,b) => aspectsOf([{lon:a},{lon:b}]);
  assert.deepEqual(pair(358, 1), [{i:0, j:1, angle:0, name:'соединение', orb:3}]);
  for (const [angle, limit] of [[0,8],[60,4],[90,6],[120,6],[180,8]]) {
    assert.equal(pair(0,angle + limit)[0].angle, angle);
    assert.deepEqual(pair(0,angle + limit + 0.001), []);
  }
});

test('all planets have Whole Sign houses and vary with location only in angles and houses', () => {
  const a = chart(parseBirth(example));
  const b = chart(parseBirth('2000-01-01 12:00 -33.86 151.2 UTC'));
  assert.notEqual(a.asc, b.asc);
  assert.notEqual(a.mc, b.mc);
  assert.deepEqual(a.positions.map(p => p.lon), b.positions.map(p => p.lon));
  assert.ok(a.positions.every(p => p.house >= 1 && p.house <= 12));
  assert.ok(a.aspects.every((p, i) => !i || a.aspects[i - 1].orb <= p.orb));
});

test('single Telegram page separates facts and symbolism, omits birth time and coordinates', () => {
  const text = natal(parseBirth(example));
  assert.ok(text.length < 3900);
  assert.match(text, /Whole Sign[\s\S]*ASC[\s\S]*MC[\s\S]*Плутон[\s\S]*Символическая интерпретация/);
  assert.match(text, /Сатурн.*℞/);
  assert.doesNotMatch(text, /2000-01-01|55\.7558|37\.6173|15:00|<|>|NaN|undefined/);
  assert.match(natal(parseBirth('1950-01-01 00:00 0 0 UTC')), /неполными/);
});

test('lunar display is for local noon and distinguishes primary phases from intervals', () => {
  assert.match(moon('2024-04-08'), /12:00 \(Europe\/Moscow\).*[\s\S]*около новолуния/);
  assert.match(moon('2024-04-15', 'UTC'), /первой четверти/);
  assert.match(moon('2024-04-23', 'UTC'), /полнолуния/);
  assert.match(moon('2024-05-01', 'UTC'), /последней четверти/);
  assert.match(moon('2024-04-12', 'UTC'), /растущий серп/);
  const light = zone => moon('2024-04-15', zone).match(/(\d+)%/)[1];
  assert.notEqual(light('Pacific/Kiritimati'), light('Pacific/Honolulu'));
  assert.throws(() => moon('2024-04-15', '../secret'));
  assert.doesNotMatch(moon('2024-04-15'), /лунный день|гарантия/i);
});
