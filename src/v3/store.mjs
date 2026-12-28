// Worker-local storage boundary. Identity always comes from a verified private
// update. Never pass an ID from callback_data or a questionnaire as the owner.
import { fenceContext26, syncBonusOwner26 } from '../task01/bonus.mjs';
import { validDay } from '../forecast/engine.mjs';
import { resultKeyTag } from './guard.mjs';
import { sealData, openData, sealSnapshot, openSnapshot, sealZone, openZone, openSign } from './payload.mjs';

// The selected tariff must match the SQL view in this build's schema.
export const friendly35 = (typeof ASTRA_GENEROUS36 !== 'undefined' && ASTRA_GENEROUS36) ||
  (typeof ASTRA_FRIENDLY35 !== 'undefined' && ASTRA_FRIENDLY35);
export const reportPrices = Object.freeze(typeof ASTRA_GENEROUS36 !== 'undefined' && ASTRA_GENEROUS36
  ? {portrait:9,pair:11,fullPair:18,natal:43}
  : friendly35
  ? {portrait:10,pair:12,fullPair:20,natal:49}
  : {portrait:12,pair:14,fullPair:22,natal:55});
export const paidNatal = typeof ASTRA_GENEROUS36 !== 'undefined' && ASTRA_GENEROUS36
  ? price => price===55 || price===49 || price===reportPrices.natal
  : price => price===55 || price===reportPrices.natal;

const kinds = new Set(['portrait', 'pair', 'natal']);
const validId = id => typeof id === 'string' && /^[0-9a-f]{24}$/.test(id);
const validVersion = v => Number.isSafeInteger(v) && v >= 0 && v <= 64;
const newId = () => Array.from(crypto.getRandomValues(new Uint8Array(12)), n => n.toString(16).padStart(2, '0')).join('');
const draftFields = 'id,kind,version,expires_at,data,sealed,extended,saved,price,correction_of';
const summaryFields = `id,kind,extended,price,saved,created_at,expires_at,correction_of,
 EXISTS(SELECT 1 FROM astra3_results correction WHERE correction.correction_of=astra3_results.id) AS corrected`;
const resultFields = summaryFields + ',snapshot,fingerprint,coalesce(replay_id,id) AS save_token';
const visible = `snapshot IS NOT NULL AND (saved=1 OR expires_at>unixepoch())
 AND EXISTS(SELECT 1 FROM astra_user_policy p WHERE p.telegram_id=astra3_results.telegram_id
  AND p.generation=astra3_results.generation)`;
const page = (limit, offset) => [
  Number.isSafeInteger(limit) ? Math.min(25, Math.max(1, limit)) : 10,
  Number.isSafeInteger(offset) && offset >= 0 ? offset : 0
];

function dataJSON(value) {
  if (value === null || typeof value !== 'object') throw Error('ASTRA3_INPUT');
  const text = JSON.stringify(value);
  if (!text || new TextEncoder().encode(text).length > 2048) throw Error('ASTRA3_INPUT');
  return text;
}

async function draftView(env, owner, row) {
  if (!row) return null;
  return {
    id: row.id, kind: row.kind, version: row.version,
    data: JSON.parse(await openData(env, { ...row, ...owner }, row.data)),
    ...(row.stale_price ? {stalePrice:true} : {}),
    expires_at: row.expires_at, sealed: !!row.sealed, extended: !!row.extended,
    save: !!row.saved, price: row.price, correctionOf: row.correction_of
  };
}

async function resultView(env, owner, row) {
  if (!row) return null;
  return {
    id: row.id, kind: row.kind, extended: !!row.extended, price: row.price,
    ...(row.snapshot === undefined ? {} : {text:await openSnapshot(env,{...row,...owner},row.snapshot)}),
    ...(row.kind==='pair' && !row.saved && row.save_token ? {saveToken:row.save_token} : {}),
    saved: !!row.saved, created_at: row.created_at, expires_at: row.expires_at, correctionOf: row.correction_of,
    corrected: !!row.corrected
  };
}

// The single write below is the transaction boundary. SQL checks the current
// quote and its price again before INSERT. The AFTER INSERT trigger debits and
// records the ledger entry. ON CONFLICT only refreshes a previously paid
// transient snapshot or promotes it to a saved one. It cannot debit the wallet.
const liveQuote = 'FROM astra3_quotes WHERE telegram_id=? AND generation=? AND id=? AND version=? AND key_tag=? AND started_update<? AND sign=?'
  + (friendly35 ? ' AND price=due' : '');
const confirmSQL = verified => `INSERT INTO astra3_results
 (telegram_id,generation,id,kind,version,extended,price,fingerprint,snapshot,saved,expires_at,correction_of)
 SELECT telegram_id,generation,id,kind,version,extended,price,fingerprint,snapshot,saved,
        CASE WHEN saved=1 THEN 0 ELSE unixepoch()+86400 END,correction_of
 ${liveQuote}${verified ? ' AND snapshot=? AND kind=? AND extended=? AND fingerprint=? AND price=? AND saved=? AND correction_of IS ?' : ''}
 ON CONFLICT(generation,kind,fingerprint,extended) DO UPDATE SET
  replay_id=excluded.id,replay_version=excluded.version,
  saved=max(astra3_results.saved,excluded.saved),
  snapshot=CASE WHEN astra3_results.saved=0 AND astra3_results.expires_at<=unixepoch()
    THEN excluded.snapshot ELSE astra3_results.snapshot END,
  expires_at=CASE WHEN max(astra3_results.saved,excluded.saved)=1 THEN 0
    WHEN astra3_results.expires_at<=unixepoch() THEN excluded.expires_at ELSE astra3_results.expires_at END
 RETURNING ` + resultFields;

export async function store3(env, telegramId) {
  if (!Number.isSafeInteger(telegramId) || telegramId <= 0) return null;
  const clock = env.v3Clock;
  if (clock?.id !== undefined && clock.id !== telegramId) return null;
  const sql = (query, ...args) => env.DB.prepare(query).bind(...args);
  const account = await sql(`SELECT u.telegram_id AS id,p.generation,u.zodiac AS storedSign,u.balance,
      (SELECT soft_cap_bytes FROM astra_tarot30_policy WHERE singleton=1) AS capacity,
      z.zone AS storedZone
    FROM astra_users u JOIN astra_user_policy p USING(telegram_id)
    LEFT JOIN astra3_zones z ON z.telegram_id=u.telegram_id AND z.generation=p.generation
    WHERE u.telegram_id=? AND u.zodiac IS NOT NULL`, telegramId).first();
  if (!account || (clock?.id !== undefined && clock.generation !== account.generation)) return null;
  const { capacity, storedSign, storedZone, ...profile } = account;
  const { id, generation } = profile;
  const owner = {telegram_id:id,generation};
  profile.sign = await openSign(env,owner,storedSign);
  profile.zone = storedZone === null ? 'Europe/Moscow' : await openZone(env,owner,storedZone);
  let previousZone = storedZone;
  const owned = (query, ...args) => sql(query, id, generation, ...args);
  const writeOne = async statement => (await statement.all()).results[0] ?? null;
  // Telegram update_id is ordered within this 30-minute draft. Check it in
  // both the read and the actual mutation, especially for unkeyed /birth and
  // /cancel messages. No comparison is made with a previous expired draft.
  function currentUpdate() {
    const value = env.v3Clock?.updateId;
    if (!Number.isSafeInteger(value) || value < 0) throw Error('ASTRA3_UPDATE_ID');
    return value;
  }

  // Native D1 size_after is captured per invocation by schema251. Keep the
  // old high-water counter and storage headroom without redefining its ledger.
  async function canGrow() {
    const admit = env[Symbol.for('astra251.storage-admission')];
    if (typeof admit !== 'function' || !Number.isSafeInteger(capacity)) return false;
    try {
      await admit(65536, capacity);
      return true;
    } catch { return false; }
  }

  async function begin(kind, data = {}) {
    if (!kinds.has(kind)) throw Error('ASTRA3_KIND');
    if (!await canGrow()) return null;
    const token = newId();
    const encoded = await sealData(env,{...owner,id:token,kind,version:0},dataJSON(data));
    // A concurrent start cannot replace a still usable draft. A sign change
    // invalidates the old one, as in the draft() and confirm() predicates.
    const replaceable = friendly35 ? 'WHERE astra3_drafts.expires_at<=unixepoch() OR astra3_drafts.sign<>excluded.sign' : '';
    const row = await writeOne(owned(`INSERT INTO astra3_drafts
      (telegram_id,generation,sign,id,kind,data,started_update,version,expires_at)
      VALUES(?,?,?,?,?,?,?,0,unixepoch()+1800)
      ON CONFLICT(telegram_id) DO UPDATE SET sign=excluded.sign,id=excluded.id,kind=excluded.kind,
       data=excluded.data,started_update=excluded.started_update,version=0,expires_at=excluded.expires_at,sealed=0,extended=0,saved=0,
       price=0,fingerprint=NULL,snapshot=NULL,correction_of=NULL,key_tag=NULL
      ${replaceable} RETURNING ` + draftFields, storedSign, token, kind, encoded, currentUpdate()));
    return draftView(env,owner,row);
  }

  async function draft(token = null) {
    if (token !== null && !validId(token)) return null;
    const stalePrice = friendly35 ? `,sealed=1 AND NOT EXISTS(SELECT 1 FROM astra3_quotes q
      WHERE q.id=astra3_drafts.id AND q.price=q.due) AS stale_price` : '';
    return draftView(env,owner,await owned('SELECT ' + draftFields + stalePrice + ` FROM astra3_drafts
      WHERE telegram_id=? AND generation=? AND sign=? AND (id=? OR ? IS NULL)
       AND expires_at>unixepoch() AND started_update<?`, storedSign, token, token, currentUpdate()).first());
  }

  async function edit(current, data) {
    if (!validId(current?.id) || !validVersion(current.version) || current.version>=63 || current.sealed || !kinds.has(current.kind)) return null;
    const encoded = await sealData(env,{...owner,id:current.id,kind:current.kind,version:current.version+1},dataJSON(data));
    return draftView(env,owner,await writeOne(sql(`UPDATE astra3_drafts SET data=?,version=version+1
      WHERE telegram_id=? AND generation=? AND sign=? AND id=? AND version=? AND kind=? AND sealed=0
       AND expires_at>unixepoch() AND version<63 AND started_update<? RETURNING ` + draftFields,
      encoded, id, generation, storedSign, current.id, current.version, current.kind, currentUpdate())));
  }

  async function cancel(token) {
    if (!validId(token)) return false;
    return (await owned('DELETE FROM astra3_drafts WHERE telegram_id=? AND generation=? AND id=? AND started_update<?',
      token, currentUpdate()).run()).meta.changes === 1;
  }

  async function quote(current, { extended = false, fingerprint, text, save = false, correctionOf = null }) {
    if (!validId(current?.id) || !validVersion(current.version) || current.sealed || !kinds.has(current.kind)
        || typeof extended !== 'boolean' || typeof save !== 'boolean'
        || typeof fingerprint !== 'string' || !/^[a-f0-9]{64}$/.test(fingerprint)
        || typeof text !== 'string' || text.length > 4000 || !text.trim() || text.includes('\0')
        || (current.kind === 'natal' && extended)
        || (correctionOf !== null && (current.kind !== 'natal' || !validId(correctionOf)))) return null;
    if (!await canGrow()) return null;
    const tag = await resultKeyTag(env);
    const prior = (await owned(`SELECT extended,price FROM astra3_results
      WHERE telegram_id=? AND generation=? AND kind=? AND fingerprint=?`, current.kind, fingerprint).all()).results;
    let price = 0;
    if (correctionOf !== null) {
      if (prior.length || !await owned(`SELECT 1 FROM astra3_results r
        WHERE r.telegram_id=? AND r.generation=? AND r.id=? AND r.kind='natal' AND r.price IN(55,${typeof ASTRA_GENEROUS36 !== 'undefined' && ASTRA_GENEROUS36 ? '49,' : ''}?)
         AND r.created_at+86400>unixepoch() AND NOT EXISTS(SELECT 1 FROM astra3_results WHERE correction_of=r.id)`,
        correctionOf,reportPrices.natal).first()) return null;
    } else if (!prior.some(r => r.extended === Number(extended))) {
      if (current.kind === 'portrait') price = extended ? reportPrices.portrait : 0;
      if (current.kind === 'natal') price = reportPrices.natal;
      if (current.kind === 'pair') {
        // A historical base is credited in full, even after a tariff change.
        const paid = prior.find(r => r.extended===0)?.price;
        if (paid!==undefined && paid!==14 && paid!==reportPrices.pair &&
            !(typeof ASTRA_GENEROUS36 !== 'undefined' && ASTRA_GENEROUS36 && paid===12)) return null;
        price = extended ? reportPrices.fullPair-(paid??0) : (prior.length ? 0 : reportPrices.pair);
      }
    }
    const snapshot = await sealSnapshot(env,{...owner,kind:current.kind,extended,fingerprint},text);
    const row = await writeOne(sql(`UPDATE astra3_drafts SET data='{}',version=version+1,sealed=1,
      price=?,extended=?,saved=?,fingerprint=?,snapshot=?,correction_of=?,key_tag=?
      WHERE telegram_id=? AND generation=? AND sign=? AND id=? AND version=? AND kind=?
       AND NOT EXISTS(SELECT 1 FROM astra3_result_key WHERE tag<>?)
       AND expires_at>unixepoch() AND version<64 AND sealed=0 AND started_update<? RETURNING ` + draftFields,
      price, Number(extended), Number(current.kind !== 'pair' || save), fingerprint, snapshot, correctionOf, tag,
      id, generation, storedSign, current.id, current.version, current.kind, tag, currentUpdate()));
    return draftView(env,owner,row);
  }

  async function confirm(token, version) {
    if (!validId(token) || !validVersion(version)) return { status: 'stale' };
    const replay = async fallback => {
      // A committed result is readable without reserving space or signing again.
      const prior = await owned('SELECT ' + resultFields + ` FROM astra3_results
        WHERE telegram_id=? AND generation=? AND ((id=? AND version=?) OR (replay_id=? AND replay_version=?))
        AND ` + visible, token, version, token, version).first();
      return prior ? { status: 'repeat', result: await resultView(env,owner,prior) } : { status: fallback };
    };
    if (!await canGrow()) return replay('storage');
    try {
      const args = [token, version, await resultKeyTag(env), currentUpdate(), storedSign];
      const verify = env.ASTRA_DATA_KEY !== undefined;
      if (verify) {
        // Authenticate before debit, then compare the same bytes and terms in
        // the INSERT. A replacement, cancellation or expiry loses the race.
        const q = await owned('SELECT snapshot,kind,extended,fingerprint,price,saved,correction_of ' + liveQuote, ...args).first();
        if (!q) return replay('stale');
        try {
          const plain = await openSnapshot(env,{...q,...owner},q.snapshot);
          if (!plain?.trim() || plain.length>4000 || plain.includes('\0')) return {status:'storage'};
        } catch { return {status:'storage'}; }
        args.push(q.snapshot,q.kind,q.extended,q.fingerprint,q.price,q.saved,q.correction_of);
      }
      const row = await writeOne(owned(confirmSQL(verify), ...args));
      if (row) return { status: row.id === token ? 'ok' : 'repeat', result: await resultView(env,owner,row) };
    } catch (error) {
      const msg = String(error?.message || '');
      if (msg.includes('ASTRA3_FUNDS')) return { status: 'funds' };
      if (msg.includes('ASTRA3_LIMIT')) return { status: 'limit' };
      if (msg.includes('ASTRA3_STALE')) return { status: 'stale' };
      if (msg.includes('ASTRA3_STORAGE') || msg.includes('KEY_UNAVAILABLE')) return replay('storage');
      throw error;
    }
    return replay('stale');
  }

  async function results(limit = 10, offset = 0) {
    // A page needs only titles and dates. Do not transfer report bodies to the Worker.
    const query = 'SELECT id,kind,extended,saved,created_at FROM astra3_results WHERE telegram_id=? AND generation=? AND '
      + visible + ' ORDER BY created_at DESC,rowid DESC LIMIT ? OFFSET ?';
    return (await owned(query, ...page(limit, offset)).all()).results.map(row=>({
      ...row,extended:!!row.extended,saved:!!row.saved
    }));
  }

  async function result(token, summaryOnly = false) {
    if (!validId(token)) return null;
    return resultView(env,owner,await owned('SELECT ' + (summaryOnly ? summaryFields : resultFields) + ` FROM astra3_results
      WHERE telegram_id=? AND generation=? AND id=? AND ` + visible, token).first());
  }

  async function readable(row) {
    if (!validId(row?.id)) return false;
    return !!await owned(`SELECT 1 FROM astra3_results WHERE telegram_id=? AND generation=?
      AND id=? AND expires_at=? AND ` + visible, row.id, row.expires_at).first();
  }

  async function archive(token) {
    if (!validId(token)) return null;
    // Recreating an expired pair report reuses its receipt ID. Consent must
    // identify the current quote, never a button from an earlier lifetime.
    const row = await writeOne(owned(`UPDATE astra3_results SET saved=1,expires_at=0
      WHERE telegram_id=? AND generation=? AND kind='pair' AND coalesce(replay_id,id)=?
      AND ` + visible + ' RETURNING id', token));
    return row?.id ?? null;
  }
  const save = async token => !!await archive(token);

  async function setZone(zone) {
    if (typeof zone !== 'string' || zone.length > 64 || !/^(?:UTC|[A-Za-z_]+(?:\/[A-Za-z0-9_+-]+){1,2})$/.test(zone)) return false;
    try {
      zone = new Intl.DateTimeFormat('en', { timeZone: zone }).resolvedOptions().timeZone;
    } catch { return false; }
    if (zone === profile.zone) return false;
    const encoded = await sealZone(env,owner,zone);
    const wrote = await owned(`INSERT INTO astra3_zones(telegram_id,generation,zone) VALUES(?,?,?)
      ON CONFLICT(telegram_id) DO UPDATE SET zone=excluded.zone,changed_at=unixepoch()
       WHERE astra3_zones.generation=excluded.generation AND astra3_zones.zone IS ?
       AND astra3_zones.changed_at+604800<=unixepoch()`, encoded, previousZone).run();
    if (wrote.meta.changes === 1) { previousZone = encoded; profile.zone = zone; }
    return wrote.meta.changes === 1;
  }

  async function card(day, value) {
    if (!validDay(day) || !['common','rare','special'].includes(value?.rarity)) throw Error('ASTRA3_CARD');
    const written = await canGrow() && await writeOne(owned(`INSERT INTO astra3_cards(telegram_id,generation,day,rarity,card)
      VALUES(?,?,?,?,?) ON CONFLICT(telegram_id,day) DO NOTHING RETURNING card`,
      day, value.rarity, JSON.stringify(value)));
    const stored = written || await owned(`SELECT card FROM astra3_cards WHERE telegram_id=? AND generation=? AND day=?`, day).first();
    return stored ? JSON.parse(stored.card) : null;
  }

  async function cards(limit = 10, offset = 0) {
    const rows = await owned(`SELECT day,card FROM astra3_cards WHERE telegram_id=? AND generation=?
      AND rarity<>'common' ORDER BY day DESC LIMIT ? OFFSET ?`, ...page(limit, offset)).all();
    return rows.results.map(row => ({ ...JSON.parse(row.card), day: row.day }));
  }

  async function secret(code) {
    if (code !== 'orbit' && code !== 'meridian') return false;
    const ctx = await fenceContext26(env);
    if (!ctx.ok || !await syncBonusOwner26(env, id, ctx)) return false;
    const wrote = await owned(`INSERT INTO astra3_secrets(telegram_id,generation,code,amount)
      VALUES(?,?,?,?) ON CONFLICT(telegram_id,code) DO NOTHING`, code, code === 'orbit' ? 2 : 10).run();
    return wrote.meta.changes === 1;
  }

  async function achievements() {
    const row = await owned(`SELECT
      EXISTS(SELECT 1 FROM astra_wallet_ledger WHERE telegram_id=p.telegram_id AND reason IN('tarot','tarot:v2','tarot:v25') AND delta<0) AS tarot,
      EXISTS(SELECT 1 FROM astra_activity_days WHERE telegram_id=p.telegram_id LIMIT 1 OFFSET 6) AS seven,
      EXISTS(SELECT 1 FROM astra3_results WHERE generation=p.generation AND kind='portrait') AS portrait,
      EXISTS(SELECT 1 FROM astra3_cards WHERE telegram_id=p.telegram_id AND rarity<>'common') AS rare,
      (EXISTS(SELECT 1 FROM astra_shell_rewards WHERE telegram_id=p.telegram_id AND code='gpt6')
       OR EXISTS(SELECT 1 FROM astra_bonus_awards26 WHERE generation=p.generation AND kind='gpt6')) AS gpt6,
      EXISTS(SELECT 1 FROM astra3_secrets WHERE telegram_id=p.telegram_id AND code='orbit') AS orbit,
      EXISTS(SELECT 1 FROM astra3_secrets WHERE telegram_id=p.telegram_id AND code='meridian') AS meridian
     FROM astra_user_policy p WHERE p.telegram_id=? AND p.generation=?`).first();
    const secrets = ['gpt6','orbit','meridian'].filter(key => row?.[key]);
    return {
      tarot: !!row?.tarot, seven: !!row?.seven, portrait: !!row?.portrait,
      rare: !!row?.rare, secret: secrets.length > 0, secrets
    };
  }

  return { ...profile, begin, draft, edit, quote, confirm, cancel, result, results, readable, archive, save, setZone, card, cards, secret, achievements };
}

// Expiration is enforced on every read, even between cleanup invocations.
// Physical cleanup is incremental so a large backlog cannot monopolize a tick.
export async function cleanup3(env) {
  return env.DB.batch([
    env.DB.prepare(`DELETE FROM astra3_drafts WHERE rowid IN(SELECT rowid FROM astra3_drafts
      WHERE expires_at<=unixepoch() ORDER BY expires_at LIMIT 40)`),
    env.DB.prepare(`UPDATE astra3_results SET snapshot=NULL WHERE rowid IN(SELECT rowid FROM astra3_results
      WHERE saved=0 AND snapshot IS NOT NULL AND expires_at<=unixepoch() ORDER BY expires_at LIMIT 40)`),
    env.DB.prepare(`DELETE FROM astra3_cards WHERE rowid IN(SELECT rowid FROM astra3_cards
      WHERE rarity='common' AND day<date('now','-3 days') ORDER BY day LIMIT 40)`)
  ]);
}
