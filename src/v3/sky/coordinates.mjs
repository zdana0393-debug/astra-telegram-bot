import { AstroTime, CorrectLightTravel, Ecliptic, GeoVector, HelioVector, Rotation_EQD_ECT,
  SiderealTime, Vector } from './astronomy-engine-2.1.19.mjs';
import { pluto } from './pluto.mjs';
import { validateBirth } from './calendar.mjs';

const rad = Math.PI / 180;
const norm = angle => ((angle % 360) + 360) % 360;
const delta = (a, b) => norm(a - b + 180) - 180;
const bodies = ['Sun', 'Moon', 'Mercury', 'Venus', 'Mars', 'Jupiter', 'Saturn', 'Uranus', 'Neptune', 'Pluto'];

// Cubic Hermite interpolation of pre-integrated EQJ states, followed by the
// same light-time and aberration correction as GeoVector(body, time, true).
function plutoVector(time) {
  const pos = CorrectLightTravel(t => {
    const index = (t.ut + 37000) / 200;
    const i = Math.floor(index), s = index - i;
    const a = pluto[i], b = pluto[i + 1], earth = HelioVector('Earth', t);
    if (!a || !b) throw Error('Дата выходит за границы эфемерид.');
    const component = k => (1 + 2 * s) * (1 - s) ** 2 * a[k] +
      s * (1 - s) ** 2 * 200 * a[k + 3] +
      s ** 2 * (3 - 2 * s) * b[k] +
      s ** 2 * (s - 1) * 200 * b[k + 3];
    return new Vector(component(0) - earth.x, component(1) - earth.y, component(2) - earth.z, t);
  }, time);
  return new Vector(pos.x, pos.y, pos.z, time);
}

export function position(body, time) {
  return Ecliptic(body === 'Pluto' ? plutoVector(time) : GeoVector(body, time, true));
}

export function angles(time, latitude, longitude) {
  const theta = (15 * SiderealTime(time) + longitude) * rad;
  const phi = latitude * rad;
  const matrix = Rotation_EQD_ECT(time).rot;
  const cosE = matrix[1][1], sinE = matrix[2][1];
  const mc = norm(Math.atan2(Math.sin(theta), Math.cos(theta) * cosE) / rad);
  // In the ecliptic plane, dot(zenith, horizon point) = 0. Choose the
  // solution pointing east. Simply adding 180 degrees fails at high latitudes.
  const x = Math.cos(phi) * Math.cos(theta);
  const y = Math.cos(phi) * Math.sin(theta) * cosE + Math.sin(phi) * sinE;
  const candidate = Math.atan2(x, -y);
  const east = -Math.sin(theta) * Math.cos(candidate) + Math.cos(theta) * cosE * Math.sin(candidate);
  if (Math.hypot(x, y) < 1e-5 || Math.abs(east) < 1e-5) {
    throw Error('На этой широте в данный момент нельзя надёжно выделить восточную точку восхода.');
  }
  return { asc: norm(candidate / rad + (east < 0 ? 180 : 0)), mc };
}

// The orbs are editorial choices, not measured uncertainties.
export const aspectRules = [
  [0, 8, 'соединение'], [60, 4, 'секстиль'], [90, 6, 'квадрат'],
  [120, 6, 'трин'], [180, 8, 'оппозиция']
];

export function aspectsOf(positions) {
  const result = [];
  for (let i = 0; i < positions.length; i++) {
    for (let j = i + 1; j < positions.length; j++) {
      const separation = Math.abs(delta(positions[i].lon, positions[j].lon));
      for (const [angle, limit, name] of aspectRules) {
        const orb = Math.abs(separation - angle);
        if (orb <= limit) result.push({ i, j, angle, name, orb });
      }
    }
  }
  return result.sort((a, b) => a.orb - b.orb || a.i - b.i || a.j - b.j);
}

export function chart(birth) {
  const { offset, historic } = validateBirth(birth);
  const time = new AstroTime(new Date(birth.utc));
  const { asc, mc } = angles(time, birth.lat, birth.lon);
  const rising = Math.floor(asc / 30);
  const houses = Array.from({ length: 12 }, (_, i) => (rising + i) % 12 * 30);
  const before = time.AddDays(-1 / 24), after = time.AddDays(1 / 24);
  const positions = bodies.map(body => {
    const { elon: lon, elat: lat } = position(body, time);
    const speed = 12 * delta(position(body, after).elon, position(body, before).elon);
    if (![lon, lat, speed, asc, mc].every(Number.isFinite)) throw Error('Эфемериды недоступны.');
    const house = (12 + Math.floor(lon / 30) - rising) % 12 + 1;
    // Near a station the derivative can be smaller than model differences.
    const motion = Math.abs(speed) < 0.002 ? 'stationary' : speed < 0 ? 'retrograde' : 'direct';
    return { body, lon, lat, speed, motion, house };
  });
  return { offset, historic, asc, mc, houses, positions, aspects: aspectsOf(positions) };
}
