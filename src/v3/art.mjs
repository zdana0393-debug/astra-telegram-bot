// Public keys only. Telegram file identifiers belong in a private Worker binding.
const plates = {
  bureau: ['Астра', 'На гербе бюро золотая звезда над полумесяцем.'],
  portrait: ['Символический портрет', 'Зеркало в гранёной оправе отражает созвездие.'],
  pair: ['Совместимость', 'Две орбиты сходятся у одной звезды.'],
  natal: ['Натальная карта', 'Круг из двенадцати секторов со стрелой горизонта. Декоративная эмблема.'],
  moon: ['Лунный календарь', 'Серп Луны и цепочка фаз на тёмном небе.'],
  archive: ['Архив редкого', 'Открытая книга с золотой печатью под аркой архива.'],
  gideon: ['Gideon Vale', 'Силуэт архивариуса в круглых очках на фоне книжных полок.'],
  percival: ['Percival North', 'Силуэт куратора с высоким воротником на фоне компаса.'],
  thalia: ['Thalia Wren', 'Силуэт хранительницы с заколкой в виде звезды на фоне веера карт.'],
  registry: ['6th Registry', 'Шестигранная ведомственная печать с римской цифрой VI.'],
  consultant: ['M. Ejaculatum', 'Лицо консультанта скрыто под полями шляпы.'],
  'advice-common': ['Дежурная запись', 'Чашка на блюдце под одной золотой звездой.'],
  'advice-rare': ['Редкий экземпляр', 'Чайник под двумя звёздами, вокруг него бирюзовые лучи.'],
  'advice-special': ['Архивный экземпляр', 'Сахарница под тремя звёздами в венке из золотых листьев.'],
};

export const artKeys = Object.freeze(Object.keys(plates));

export function artInfo(asset_id) {
  if (typeof asset_id !== 'string' || !Object.hasOwn(plates, asset_id)) return null;
  const [title, alt_text] = plates[asset_id];
  const rarity = asset_id.startsWith('advice-') ? asset_id.slice(7) : null;
  return {asset_id, art_id: 'astra.v3.1.' + asset_id, title, alt_text, rarity};
}

// Never accept URLs, paths, inherited properties, or untrusted caption text.
export function artFile(registry, asset_id) {
  if (!artInfo(asset_id)) return null;
  try {
    if (typeof registry === 'string') {
      if (!registry.length || registry.length > 16384) return null;
      registry = JSON.parse(registry);
    }
    if (!registry || typeof registry !== 'object' || Array.isArray(registry)) return null;
    const file = Object.getOwnPropertyDescriptor(registry, asset_id)?.value;
    return typeof file === 'string' && /^[A-Za-z0-9_-]{16,512}$/.test(file) ? file : null;
  } catch {
    return null;
  }
}
