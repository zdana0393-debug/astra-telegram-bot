const zoneError = 'Укажите часовой пояс места рождения в формате Europe/Moscow или UTC.';
const inputError = 'Проверьте формат. Нужны дата, точное местное время, широта, долгота и пояс IANA.';
const dayError = 'Проверьте дату и время по календарю. Год должен быть от 1900 до 2099.';

export const birthHelp = [
  'Напишите одной строкой дату и точное местное время рождения, широту, долготу и часовой пояс места рождения.',
  'Например, для Москвы',
  '2000-01-01 15:00 55.7558 37.6173 Europe/Moscow',
  'Западную долготу и южную широту укажите со знаком минус. Проверьте соответствие зоны координатам. До 1970 года история часовых поясов может быть неполной.',
  'Если часы переводили назад, добавьте в конце смещение UTC, например +03:00. Если время неизвестно, вернитесь к расчёту позже. Имя и адрес не нужны.'
].join('\n');

function formatter(zone) {
  if (typeof zone !== 'string' || zone.length > 64 ||
      !/^(?:UTC|[A-Za-z]+(?:\/[A-Za-z0-9_+-]+){1,2})$/.test(zone)) throw Error(zoneError);
  try {
    return new Intl.DateTimeFormat('en-US', {
      timeZone: zone, calendar: 'gregory', numberingSystem: 'latn',
      year: 'numeric', month: '2-digit', day: '2-digit',
      hourCycle: 'h23', hour: '2-digit', minute: '2-digit', second: '2-digit'
    });
  } catch {
    throw Error(zoneError);
  }
}

// Represent a local wall clock as UTC milliseconds only for comparisons.
// Preserve historic offsets down to the second, including partial-hour zones.
function wallTime(fmt, utc) {
  const p = Object.create(null);
  for (const part of fmt.formatToParts(utc)) if (part.type !== 'literal') p[part.type] = +part.value;
  return Date.UTC(p.year, p.month - 1, p.day, p.hour, p.minute, p.second);
}
function offsetName(ms) {
  const n = Math.abs(ms) / 1000;
  const two = i => String(Math.floor(i)).padStart(2, '0');
  return (ms < 0 ? '-' : '+') + two(n / 3600) + ':' + two(n / 60 % 60) +
    (n % 60 ? ':' + two(n % 60) : '');
}

export function resolveLocal(date, time, zone, disambiguate) {
  if (typeof date !== 'string' || !/^(?:19|20)\d\d-\d\d-\d\d$/.test(date) ||
      !/^(?:[01]\d|2[0-3]):[0-5]\d$/.test(time)) throw Error(dayError);
  const iso = date + 'T' + time + ':00.000Z';
  const local = Date.parse(iso);
  if (!Number.isFinite(local) || new Date(local).toISOString() !== iso) throw Error(dayError);
  const fmt = formatter(zone);
  // Find offsets on both sides of local transitions, then verify each by
  // round-trip. Never silently map a gap or pick one of two repeated hours.
  const offsets = new Set();
  for (const hours of [-36, -12, 0, 12, 36]) {
    const candidate = local + hours * 3600000;
    offsets.add(wallTime(fmt, candidate) - candidate);
  }
  const valid = [...offsets].filter(offset => wallTime(fmt, local - offset) === local);
  if (!valid.length) throw Error('Такого местного времени в указанном поясе нет. Проверьте перевод часов и дату.');
  if (valid.length > 1 && disambiguate === undefined) {
    throw Error('Часы показывали это время дважды. Добавьте в конце строки нужное смещение UTC, ' +
      valid.map(offsetName).join(' или ') + '.');
  }
  const offset = disambiguate === undefined ? valid[0] : valid.find(i => offsetName(i) === disambiguate);
  if (offset === undefined) throw Error('Смещение UTC не совпадает с часовым поясом на эту дату.');
  return { utc: new Date(local - offset).toISOString(), zone: fmt.resolvedOptions().timeZone };
}

export function validateBirth(birth) {
  if (!birth || !Number.isFinite(birth.lat) || Math.abs(birth.lat) >= 90 ||
      !Number.isFinite(birth.lon) || Math.abs(birth.lon) > 180) {
    throw Error('Широта должна быть строго между −90° и 90°, долгота от −180° до 180°.');
  }
  const utc = birth.utc;
  if (typeof utc !== 'string' || utc.length !== 24 || !Number.isFinite(Date.parse(utc)) ||
      new Date(utc).toISOString() !== utc || Date.parse(utc) > Date.now()) {
    throw Error('Проверьте момент рождения. Время не может быть в будущем.');
  }
  const fmt = formatter(birth.zone);
  const local = wallTime(fmt, Date.parse(utc));
  if (local < Date.UTC(1900, 0, 1) || local >= Date.UTC(2100, 0, 1) ||
      local % 60000 !== 0) throw Error(dayError);
  return { offset: offsetName(local - Date.parse(utc)), historic: local < 0 };
}

export function parseBirth(text) {
  if (typeof text !== 'string' || text.length > 150 || /[\u0000-\u001f\u007f]/.test(text)) {
    throw Error(inputError);
  }
  const parts = text.trim().split(/ +/);
  if (parts.length < 5 || parts.length > 6) throw Error(inputError);
  const [date, time, latitude, longitude, zone, offset] = parts;
  const coordinate = value => {
    if (!/^[+-]?\d{1,3}(?:[.,]\d{1,6})?$/.test(value)) throw Error(inputError);
    return +value.replace(',', '.') || 0;
  };
  const result = {
    ...resolveLocal(date, time, zone, offset),
    lat: coordinate(latitude), lon: coordinate(longitude)
  };
  validateBirth(result);
  return result;
}
