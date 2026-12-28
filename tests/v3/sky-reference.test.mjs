import test from 'node:test';
import assert from 'node:assert/strict';
import { chart, position } from '../../src/v3/sky/coordinates.mjs';
import { AstroTime, Ecliptic, GeoVector, MoonPhase } from '../../src/v3/sky/astronomy-engine-2.1.19.mjs';

// Independently generated control measurements. See docs/ASTRA_3_SKY.md.
// Swiss Ephemeris 2.10.03, swe_calc_ut flags 258 and swe_houses 'W'.
// Order: Sun, Moon, Mercury, Venus, Mars, Jupiter, Saturn, Uranus, Neptune, Pluto.
const reference = [
  { utc: '1900-01-01T00:00Z', lat: 51.48, lon: 0, first: 180,
    asc: 187.186203, mc: 99.362257,
    lonBody: [280.15336,272.41633,258.99777,306.37444,283.86774,241.13594,267.71681,250.1393,85.21865,75.25148],
    latBody: [0.00005,1.10826,1.12641,-1.6831,-0.92541,0.81429,1.00768,0.06339,-1.29964,-9.77695],
    speed: [1.01985,14.32285,1.2766,1.24351,0.77042,0.19562,0.11636,0.05536,-0.0272,-0.01727] },
  { utc: '1950-01-01T00:00Z', lat: -33.87, lon: 151.21, first: 330,
    asc: 344.227693, mc: 252.734779,
    lonBody: [280.00486,61.41543,299.44728,316.9795,182.21122,306.50536,169.43744,92.68279,197.26606,137.79839],
    latBody: [-0.00002,3.78183,-1.22438,0.63077,2.51249,-0.58401,2.00621,0.26893,1.59173,8.20144],
    speed: [1.01907,12.19912,1.07126,0.35411,0.36784,0.22519,-0.00334,-0.04259,0.01017,-0.01784] },
  { utc: '1970-01-01T00:00Z', lat: 0, lon: 0, first: 180,
    asc: 191.129425, mc: 99.401886,
    lonBody: [280.15628,190.69905,299.02147,274.45327,342.23625,212.32502,32.06231,188.72063,239.88587,177.39216],
    latBody: [-0.00001,-2.28781,-0.50858,-0.26058,-0.81085,1.20926,-2.52455,0.71968,1.65239,15.81062],
    speed: [1.01925,12.54759,0.56216,1.25832,0.74576,0.13676,-0.00542,0.01162,0.03046,-0.00094] },
  { utc: '2000-01-01T12:00Z', lat: 55.7558, lon: 37.6173, first: 60,
    asc: 87.788311, mc: 315.613373,
    lonBody: [280.36892,223.32375,271.88928,241.56579,327.9633,25.25309,40.39566,314.80919,303.19301,251.45478],
    latBody: [0.00023,5.17074,-0.99483,2.06635,-1.06779,-1.26219,-2.44485,-0.65833,0.23499,10.85523],
    speed: [1.01943,12.0213,1.55626,1.20904,0.77567,0.04076,-0.01995,0.05034,0.03557,0.03515] },
  { utc: '2024-04-08T18:00Z', lat: 40.7128, lon: -74.006, first: 120,
    asc: 135.486641, mc: 35.784388,
    lonBody: [19.3862,19.18321,24.8071,4.42721,343.04017,49.04255,344.45369,51.17039,358.18963,301.96749],
    latBody: [-0.00006,0.32924,2.83633,-1.49652,-1.24469,-0.80168,-1.68441,-0.27059,-1.22192,-2.96414],
    speed: [0.98299,14.99627,-0.63771,1.23531,0.77747,0.22134,0.10761,0.05125,0.03589,0.01129] },
  { utc: '2024-11-03T06:30Z', lat: 40.7128, lon: -74.006, first: 150,
    asc: 161.387871, mc: 68.257370,
    lonBody: [221.32999,240.59861,240.64837,259.83144,119.68868,80.3075,342.82534,55.81047,357.45926,299.76042],
    latBody: [-0.00011,-4.21667,-2.17991,-1.86355,1.46914,-0.71613,-2.13348,-0.26545,-1.31903,-3.26032],
    speed: [1.00193,12.21566,1.38542,1.20011,0.34824,-0.08075,-0.02139,-0.03996,-0.01802,0.01068] },
  { utc: '1999-12-31T22:00Z', lat: -45.4, lon: -77.6, first: 60,
    asc: 62.015031, mc: 351.597579,
    lonBody: [279.77427,216.28406,270.98236,240.86071,327.51083,25.22989,40.40761,314.7799,303.1723,251.43423],
    latBody: [0.00023,5.23579,-0.93743,2.08251,-1.07505,-1.26521,-2.44762,-0.65848,0.23513,10.8544],
    speed: [1.01937,12.11833,1.5532,1.20837,0.77565,0.03879,-0.02101,0.05008,0.03544,0.0353] },
  { utc: '2025-03-21T15:45Z', lat: 67, lon: 20, first: 150,
    asc: 172.277021, mc: 76.802586,
    lonBody: [1.27152,261.89464,7.01705,3.5268,110.57148,74.48668,353.23233,54.31278,359.66601,303.37069],
    latBody: [-0.00022,-5.2675,3.49176,8.49275,2.93836,-0.33493,-1.92285,-0.22559,-1.26261,-3.42078],
    speed: [0.9929,12.27987,-0.73401,-0.62722,0.2563,0.1329,0.12275,0.03985,0.03796,0.0198] }
];

function near(x, y, tolerance, label) {
  assert.ok(Math.abs(x - y) <= tolerance, label + ' expected ' + y + ', got ' + x);
}
for (const ref of reference) {
  test('Swiss Ephemeris control, ' + ref.utc, () => {
    const result = chart({ utc:new Date(ref.utc).toISOString(), zone:'UTC', lat:ref.lat, lon:ref.lon });
    near(result.asc, ref.asc, 0.01, 'ASC');
    near(result.mc, ref.mc, 0.01, 'MC');
    assert.deepEqual(result.houses, Array.from({length:12}, (_, i) => (ref.first + 30 * i) % 360));
    assert.equal(result.positions.length, 10);
    for (const [i, p] of result.positions.entries()) {
      near(p.lon, ref.lonBody[i], 0.02, p.body + ' longitude');
      near(p.lat, ref.latBody[i], 0.02, p.body + ' latitude');
      near(p.speed, ref.speed[i], 0.001, p.body + ' daily motion');
      const expected = Math.abs(ref.speed[i]) < 0.002 ? 'stationary' :
        ref.speed[i] < 0 ? 'retrograde' : 'direct';
      assert.equal(p.motion, expected, p.body);
      assert.equal(p.house, 1 + Math.floor((360 + ref.lonBody[i] - ref.first) % 360 / 30));
    }
  });
}

test('Pluto grid compared to original integration throughout 1900–2099', () => {
  for (let day = -36600; day <= 36600; day += 37) {
    const time = new AstroTime(day);
    const expected = Ecliptic(GeoVector('Pluto', time, true));
    const fast = position('Pluto', time);
    near(fast.elon, expected.elon, 0.00002, 'Pluto longitude');
    near(fast.elat, expected.elat, 0.00002, 'Pluto latitude');
  }
});

test('US Naval Observatory primary lunar phases, April–May 2024 UT', () => {
  for (const [instant, expected] of [
    ['2024-04-08T18:21Z', 0], ['2024-04-15T19:13Z', 90],
    ['2024-04-23T23:49Z', 180], ['2024-05-01T11:27Z', 270]
  ]) {
    const phase = MoonPhase(new Date(instant));
    near((phase - expected + 540) % 360 - 180, 0, 0.03, instant);
  }
});
