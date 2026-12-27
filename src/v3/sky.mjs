import { AstroTime, Illumination, MoonPhase } from './sky/astronomy-engine-2.1.19.mjs';
import { birthHelp, parseBirth, resolveLocal } from './sky/calendar.mjs';
import { angles, chart } from './sky/coordinates.mjs';

export { birthHelp, parseBirth };

const moonStages = [
  ['около новолуния', 'Выберите одну небольшую задачу для начала.'],
  ['растущий серп', 'Дайте новой идее место в расписании.'],
  ['около первой четверти', 'Примите одно решение, которое долго откладывали.'],
  ['растущая Луна', 'Попросите обратную связь по незавершённому делу.'],
  ['около полнолуния', 'Запишите, что уже удалось сделать.'],
  ['убывающая Луна', 'Поделитесь полезной находкой.'],
  ['около последней четверти', 'Отметьте, какие привычки пора пересмотреть.'],
  ['убывающий серп', 'Освободите вечер от одного необязательного дела.']
];

export function moon(isoDate, zone = 'Europe/Moscow') {
  const noon = resolveLocal(isoDate, '12:00', zone);
  const t = new AstroTime(new Date(noon.utc));
  const phase = MoonPhase(t);
  const lit = Illumination('Moon', t).phase_fraction;
  const [stage, focus] = moonStages[Math.round(phase / 45) % 8];
  return '🌙 ' + isoDate + ' · 12:00 (' + noon.zone + ')\n' +
    stage + ' · освещено около ' + Math.round(100 * lit) + '% диска.\n' +
    'Символический фокус дня. ' + focus;
}

const signs = ['Овен', 'Телец', 'Близнецы', 'Рак', 'Лев', 'Дева', 'Весы', 'Скорпион',
  'Стрелец', 'Козерог', 'Водолей', 'Рыбы'];
const names = ['Солнце', 'Луна', 'Меркурий', 'Венера', 'Марс',
  'Юпитер', 'Сатурн', 'Уран', 'Нептун', 'Плутон'];
const symbols = ['личная цель', 'эмоциональный ритм', 'обмен мыслями', 'взаимная симпатия',
  'готовность действовать', 'поиск возможностей', 'чувство меры', 'стремление к свободе',
  'воображение', 'глубокие перемены'];
const themes = ['самовыражение', 'личные ресурсы', 'общение и учёба', 'дом и корни',
  'творчество', 'повседневный ритм', 'партнёрство', 'общие обязательства',
  'расширение кругозора', 'дело жизни', 'сообщества', 'уединение'];
const starting = [
  'выбрать первый шаг самостоятельно', 'подготовить удобную опору', 'обсудить замысел',
  'найти знакомую обстановку', 'показать, чем дорога идея', 'сверить детали',
  'услышать другую сторону', 'понять, ради чего затевать перемены',
  'наметить дальний ориентир', 'сформулировать достижимую цель',
  'попробовать непривычный подход', 'прислушаться к первому впечатлению'
];
const connections = {
  0: 'Присмотритесь, как одна тема усиливает другую. Где их трудно разделить?',
  60: 'Найдите небольшой повод соединить эти темы в одном деле.',
  90: 'Когда эти темы спорят за внимание, попробуйте дать каждой отдельное время.',
  120: 'Вспомните случай, когда эти стороны дополняли друг друга без усилий.',
  180: 'В каком вопросе для вас важны обе стороны? Подберите решение, в котором слышны обе.'
};

function degree(n) {
  return n.toFixed(2).replace('.', ',') + '°';
}

function zodiac(angle) {
  // Do not display 30.00 degrees in the previous sign on rounding.
  const sign = Math.floor(angle / 30);
  const amount = angle % 30;
  return signs[sign] + ' ' + (amount >= 29.995 ? '≈30°' : degree(amount));
}

// Near the polar circles the rising point can turn rapidly or switch branches.
// The input is precise to one minute. Reject a drift above 1/6 of a sign
// within either half-minute before the bot can quote a price. Only recompute
// the angles, not the planets. A singularity at either endpoint also aborts.
function checkPolarAsc(birth, asc) {
  if (Math.abs(birth.lat) < 65) return false;
  const t = new AstroTime(new Date(birth.utc));
  let changesSign = false;
  for (const seconds of [-30, 30]) {
    const sample = angles(t.AddDays(seconds / 86400), birth.lat, birth.lon).asc;
    const drift = Math.abs((sample - asc + 540) % 360 - 180);
    if (!Number.isFinite(drift) || drift > 5) {
      throw Error('В этом месте даже полминуты сильно меняют восходящую точку. Надёжно определить дома нельзя. Карта не оформлена.');
    }
    if (Math.floor(sample / 30) !== Math.floor(asc / 30)) changesSign = true;
  }
  return changesSign;
}

export function natal(birth) {
  const { asc, mc, offset, historic, positions, aspects } = chart(birth);
  const unstableSign = checkPolarAsc(birth, asc);
  const nearEdge = ['ASC', 'MC', ...names].filter((name, index) => {
    const lon = index === 0 ? asc : index === 1 ? mc : positions[index - 2].lon;
    return (name === 'ASC' && unstableSign) || Math.min(lon % 30, 30 - lon % 30) < 0.05;
  });
  const rows = [
    '✦ Натальная карта · Astra Sky 1',
    'Тропический зодиак · Whole Sign · ' + birth.zone + ' (UTC' + offset + ')',
    'Геоцентрические расчёты · Astronomy Engine 2.1.19',
    'ASC · ' + zodiac(asc) + '\nMC · ' + zodiac(mc),
    'Первый дом начинается с 0° знака ASC. Далее каждый знак занимает один дом.',
    '',
    'Положения · долгота в знаке, широта β, дом',
    ...positions.map((p, i) => names[i] + ' · ' + zodiac(p.lon) + ' · β ' + degree(p.lat) +
      ' · ' + p.house + (p.motion === 'retrograde' ? ' ℞' : p.motion === 'stationary' ? ' ≈' : '')),
    '℞ — видимое обратное движение, ≈ — близко к остановке.',
    '',
    'Аспекты по долготе · ' + aspects.length + '. Сначала самые точные, до 10 пар.',
    ...aspects.slice(0, 10).map(a => names[a.i] + ' и ' + names[a.j] + ' · ' + a.name +
      ' ' + a.angle + '° · орбис ' + degree(a.orb)),
    '',
    'Чувствительность расчёта',
    'Время и часовой пояс особенно важны для ASC и домов. Округление до сотых не гарантирует такую точность.'
  ];
  if (historic) rows.push('До 1970 года данные часовых поясов могут быть неполными. Сверьте смещение UTC с историческими данными места рождения.');
  if (nearEdge.length) {
    rows.push('Положения у границы знака — ' + nearEdge.join(', ') + '. Небольшая погрешность может изменить знак.');
    if (nearEdge.includes('ASC')) rows.push('При смене знака ASC изменятся все дома.');
  }
  rows.push('', '✧ Символическая интерпретация',
    'В этом чтении Солнце задаёт тему «' + themes[positions[0].house - 1] +
    '», а Луна обращает внимание на тему «' + themes[positions[1].house - 1] + '».',
    'Восходящий знак подсказывает способ начать дело — ' + starting[Math.floor(asc / 30)] + '.');
  for (const a of aspects.slice(0, 2)) {
    rows.push(names[a.i] + ' и ' + names[a.j] + ' (' + a.name + ') — ' +
      symbols[a.i] + ' и ' + symbols[a.j] + '. ' + connections[a.angle]);
  }
  rows.push('Это вопросы для размышления. Они не определяют характер или будущее.');
  return rows.join('\n');
}
