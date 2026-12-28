// Run from the repository root after installing pinned, offline-test tooling:
// npm ci --prefix tools/astra25-wrangler-offline --ignore-scripts --no-audit --no-fund
// node scripts/smoke-workerd3.mjs
// node scripts/smoke-workerd3.mjs --vault   (empty 0033 -> encrypted 0034)
// Nothing from the host environment is passed as a Worker binding.
import { randomBytes } from 'node:crypto';
import { createRequire } from 'node:module';
import { readFileSync, mkdtempSync, rmSync } from 'node:fs';
import { fileURLToPath } from 'node:url';
import { DatabaseSync } from 'node:sqlite';
import assert from 'node:assert/strict';
import { configureFence26, approveFenceNotice26 } from '../src/task01/bonus.mjs';
import { splitSQL30 } from './lib/sql30-bounds.mjs';

const require = createRequire(new URL('../tools/astra25-wrangler-offline/package.json', import.meta.url));
const { Miniflare, Response, convertV4MiniflareOptions } = require('miniflare');
const file = path => fileURLToPath(new URL('../' + path, import.meta.url));
const daily=process.argv.slice(2).includes('--daily');
const generous=daily||process.argv.slice(2).includes('--rewards');
const friendly=generous||process.argv.slice(2).includes('--friendly');
const vault = friendly||process.argv.slice(2).includes('--vault');
const chartCost=generous?43:friendly?49:55;
const newReading=friendly?'Новый расклад':'Новый вопрос';
const fields = vault ? await import('../src/v3/payload.mjs') : null;
const bindings = {
  ASTRA_BOT_TOKEN:'901:OFFLINE_NOT_REAL', ASTRA_TELEGRAM_TEST_MODE:'true',
  ASTRA_ADMIN_KEY:'TEST_ONLY_ADMIN_LOCAL_NOT_A_REAL_KEY_901',
  ASTRA_WEBHOOK_SECRET:'TEST_ONLY_LOCAL_WEBHOOK_901', ASTRA_BONUS_FENCE_KEY:'TEST_ONLY_LOCAL_FENCE_901_0123456789',
  ASTRA_BONUS_FENCE_NOTICE_ACK:'APPROVED_BONUS_FENCE_30_DAYS',
  ASTRA_FORECAST_START_DAY:'2026-01-01', ASTRA_FORECAST_COMPACT_START_DAY:'2026-01-01',
  ASTRA_TAROT25_ENABLED:'true', ASTRA_TAROT25_STORAGE_TEST_MODE:'true',
  ASTRA_TAROT25_INDEPENDENT_TEST_MODE:'true', ASTRA_TAROT_ART_ENABLED:'false',
  ASTRA_DECK3_ENABLED:'true', ASTRA_ART3_ENABLED:'true',
  ASTRA_NATAL_APPROVED:'SKY1_VALIDATED'
};
if (vault) bindings.ASTRA_DATA_KEY = randomBytes(32).toString('hex');
if(friendly)bindings.ASTRA_ECONOMY_V2_ENABLED='true';
if(generous)Object.assign(bindings,{STARS_SHOP_ENABLED:'true',
  ASTRA_PAYMENT_POLICY_ACCEPTED:'APPROVED_SUPPORT_TERMS_RETENTION',
  ASTRA_PAYMENT_ENVIRONMENT_ACK:'DEDICATED_TELEGRAM_TEST_ENVIRONMENT_CONFIRMED'});

const calls = [];
let unexpected = 0;
// Keep SQLite near the bundle to avoid long Windows TEMP paths.
const scratch = mkdtempSync(file('.smoke3-'));
const launch = () => new Miniflare({...convertV4MiniflareOptions({
  host:'127.0.0.1', port:0, modules:true,
  scriptPath:file(daily?'release/ASTRA_3_DAILY.js':generous?'release/ASTRA_3_REWARDS.js':friendly?'release/ASTRA_3_FRIENDLY.js':vault ? 'release/ASTRA_3_VAULT.js' : 'release/ASTRA_3_WORKER.js'),
  compatibilityDate:'2026-11-03', bindings, d1Databases:['DB'],
  ratelimits:{ASTRA_RATE_LIMIT:{namespace_id:'38721402',simple:{limit:40,period:10}}},
  // No network fallback. Only the synthetic bot and test methods are accepted.
  outboundService: async request => {
    const url = new URL(request.url);
    const verb = url.pathname.split('/').at(-1);
    if (url.origin !== 'https://api.telegram.org' || request.method !== 'POST' ||
        !url.pathname.startsWith('/bot' + bindings.ASTRA_BOT_TOKEN + '/') ||
        !['sendMessage', 'answerCallbackQuery', 'editMessageReplyMarkup','sendMediaGroup','sendPhoto',
          ...(generous?['getMe','sendInvoice','answerPreCheckoutQuery']:[])].includes(verb)) {
      unexpected++;
      return new Response('Blocked', { status:403 });
    }
    if (verb === 'sendMediaGroup' || verb === 'sendPhoto') {
      const form = await request.formData();
      const media = verb === 'sendMediaGroup' ? JSON.parse(form.get('media')) : [{media:'attach://photo'}];
      const files = media.map(item => form.get(item.media.slice('attach://'.length)));
      const valid = form.get('chat_id') === String(id) && media.length > 0 &&
        files.every(f => f?.type === 'image/jpeg' && f.size > 0);
      if (!valid) unexpected++;
      calls.push({verb,body:{media,valid}});
      const replies = media.map((_,i) => ({message_id:5000+calls.length*10+i,chat,
        photo:[{file_id:'SYNTHETIC_PHOTO'}]}));
      return Response.json({ok:true,result:verb === 'sendMediaGroup' ? replies : replies[0]});
    }
    const body = await request.json();
    calls.push({verb,body});
    if(verb==='getMe')return Response.json({ok:true,result:{id:901,is_bot:true,username:'SYNTHETIC_ASTRA_BOT'}});
    const result = ['sendMessage','sendInvoice'].includes(verb) ?
      {message_id:100 + calls.length, chat:{id:body.chat_id,type:'private'}} : true;
    return Response.json({ok:true,result});
  }
}),resourcePersistencePath:scratch});
let runtime = launch();
const fetchLocal = (path, options) => runtime.dispatchFetch('http://offline.invalid' + path, options);
const sqlFiles = ['release/ASTRA_2_5_CLEAN_SCHEMA.sql','release/ASTRA_3_UPGRADE_0032.sql','migrations/0033_astra3.sql'];
const reference = new DatabaseSync(':memory:');
const simulatedStars=generous&&bindings.ASTRA_TELEGRAM_TEST_MODE==='true';
const counts = [];
// Miniflare creates this internal storage row after the first write. Only
// accept this exact system schema, never a wildcard or a name-only exemption.
const metadata = "NOT (name='_cf_METADATA' AND type='table' AND sql='CREATE TABLE _cf_METADATA (\n        key INTEGER PRIMARY KEY,\n        value BLOB\n      )')";
async function installVault(DB) {
  const {schema3} = await import('./build-3.mjs');
  const {transition34,schema34} = await import('./lib/schema34.mjs');
  const {noPrivateQuestions34} = await import('./lib/questions34.mjs');
  const {dataPin} = await import('../src/v3/vault.mjs');
  const {full} = schema3();
  const {before,after} = transition34(full);
  const pin = await dataPin(bindings);
  // Fresh synthetic schema only. There must be no existing profiles to convert.
  assert.equal(await DB.prepare('SELECT count(*) AS n FROM astra_users').first('n'),0);
  assert.equal(await DB.prepare(noPrivateQuestions34).first('violations'),0);
  const migration = [
    ...before.map(s => DB.prepare(s)),
    DB.prepare('INSERT INTO astra3_vault(singleton,pin) VALUES(1,?)').bind(pin),
    ...after.map(s => DB.prepare(s))
  ];
  await DB.batch(migration);
  const expected = schema34(full);
  const actual = (await DB.prepare("SELECT name,type,trim(sql) AS sql FROM sqlite_master WHERE sql IS NOT NULL AND name NOT GLOB 'sqlite_*' AND name<>'_cf_KV' AND " + metadata + " ORDER BY name").all()).results;
  assert.equal(actual.length,expected.length);
  for (const [i,row] of actual.entries()) {
    assert.equal(row.name,expected[i].name);
    assert.equal(row.type,expected[i].type);
    assert.ok(row.sql === expected[i].sql,'0034 DDL mismatch in ' + row.name);
  }
  assert.equal(await DB.prepare('SELECT 1 AS ok FROM astra3_vault WHERE singleton=1 AND pin=?').bind(pin).first('ok'),1);
  counts.push(migration.length);
  console.log('Local D1 verified 0034',migration.length,'statements,',actual.length,'objects');
}
async function install(DB) {
  // Use SQLite's own parser to split scripts, including trigger bodies. Dispatch
  // the original statements to Miniflare D1 without bypassing D1 restrictions.
  for (const path of sqlFiles) {
    let text = readFileSync(file(path), 'utf8').trim();
    let pending = [], total = 0;
    while (text.length) {
      const statement = reference.prepare(text);
      const source = statement.sourceSQL;
      if (!source) throw Error('Empty statement');
      statement.all();
      text = text.slice(source.length).trimStart();
      pending.push(DB.prepare(source));
      if (pending.length === (path === sqlFiles[0] ? 12 : 1) || !text) {
        await DB.batch(pending);
        total += pending.length;
        pending = [];
      }
    }
    counts.push(total);
    console.log('Local D1 installed', path, total);
    const query = "SELECT name,trim(sql) AS sql FROM sqlite_master WHERE sql IS NOT NULL AND name NOT GLOB 'sqlite_*' AND name<>'_cf_KV' AND " + metadata + " ORDER BY name";
    const want = reference.prepare(query).all();
    const actual = (await DB.prepare(query).all()).results;
    const changed = actual.filter(a => !want.some(w => w.name === a.name && w.sql === a.sql));
    if (changed.length || actual.length !== want.length) {
      console.log('D1 schema mismatch', want.length, actual.length, changed.length,
        changed.slice(0,3).map(x => [x.name,x.sql.slice(0,180),want.find(w=>w.name===x.name)?.sql.slice(0,180)]));
      throw Error('D1 DDL mismatch');
    }
    // A single long migration session can hit workerd 1.20251011's Windows
    // statement-cache KJ assertion. Reopen the same local D1 between stages,
    // checking the complete DDL after each stage, like separate CLI invocations.
    await runtime.dispose();
    runtime = launch();
    DB = await runtime.getD1Database('DB');
    if (path !== sqlFiles[0]) {
      const audit = path === sqlFiles[1] ? 'release/ASTRA_3_PRECHECK_0032.sql' : 'scripts/check_integrity_astra3.sql';
      const statements = splitSQL30(readFileSync(file(audit),'utf8'));
      for (const sql of statements) {
        const result = await DB.prepare(sql).first();
        assert.equal(result?.violations, 0, result?.check_name);
      }
      console.log('Local D1 verified', audit, statements.length);
    }
  }
  if (vault) await installVault(DB);
  if(friendly){
    const sql=path=>splitSQL30(readFileSync(file(path),'utf8'));
    const install=async path=>DB.batch(sql(path).map(s=>DB.prepare(s)));
    await install('migrations/0035_friendly.sql');
    await install('release/ASTRA_3_ROLLBACK_0035.sql');
    for(const s of sql('scripts/check_integrity_astra34.sql'))assert.equal((await DB.prepare(s).first()).violations,0);
    await install('migrations/0035_friendly.sql');
    console.log('Encrypted D1 0035 rollback and reinstall verified');
    if(generous){
      await install('migrations/0036_rewards.sql');
      await install('release/ASTRA_3_ROLLBACK_0036.sql');
      for(const s of sql('scripts/check_integrity_astra35.sql'))assert.equal((await DB.prepare(s).first()).violations,0);
      await install('migrations/0036_rewards.sql');
      console.log('Encrypted D1 0036 rollback and reinstall verified');
      if(daily){
        await install('migrations/0037_daily.sql');
        await install('release/ASTRA_3_ROLLBACK_0037.sql');
        for(const s of sql('scripts/check_integrity_astra36.sql'))assert.equal((await DB.prepare(s).first()).violations,0);
        await install('migrations/0037_daily.sql');
        console.log('Encrypted D1 0037 rollback and reinstall verified');
      }
    }
  }
  return DB;
}
const id = 12;
const from = {id,is_bot:false};
const chat = {id,type:'private'};
let seq = 5000;
async function hook(value, messageId) {
  const start = calls.length;
  const update_id = ++seq;
  const message = {from,chat,message_id:messageId ?? seq,date:Math.floor(Date.now()/1000)};
  const update = value.startsWith('/') ? {message:{...message,text:value}} :
    {callback_query:{id:String(seq),from,message:{...message,from:{id:901,is_bot:true}},data:value}};
  const r = await fetchLocal('/telegram-webhook', {method:'POST',
    headers:{'X-Telegram-Bot-Api-Secret-Token':bindings.ASTRA_WEBHOOK_SECRET},
    body:JSON.stringify({update_id,...update})});
  assert.equal(r.status,200);
  return calls.slice(start).filter(c => c.verb==='sendMessage').at(-1)?.body;
}

function signedButton(label) {
  const screen = calls.filter(c => c.verb === 'editMessageReplyMarkup').at(-1)?.body;
  const button = screen?.reply_markup?.inline_keyboard.flat().find(b => b.text.includes(label));
  assert.ok(button, 'Missing signed Tarot button ' + label);
  assert.ok(Buffer.byteLength(button.callback_data) <= 64);
  return [button.callback_data, screen.message_id];
}
async function verifyStars36(DB,wallet){
  const before=await wallet();
  const shop=await hook('shell:dust:shop');
  const pick=(page,re)=>page.reply_markup.inline_keyboard.flat().find(button=>re.test(button.text))?.callback_data;
  const buy=pick(shop,/48\s*✨/);
  assert.ok(buy,'New 10 XTR offer missing');
  const offer=await hook(buy);
  const accept=pick(offer,/Принимаю|Подтвердить|Оплатить/);
  assert.ok(accept&&Buffer.byteLength(accept)<=64,'Consent missing');
  await hook(accept);
  const invoices=calls.filter(x=>x.verb==='sendInvoice');
  assert.equal(invoices.length,1);
  const {prices,payload,currency}=invoices[0].body;
  assert.equal(currency,'XTR');assert.equal(prices[0].amount,10);
  assert.match(prices[0].label,/48/);
  assert.equal(await wallet(),before);
  const send=async data=>{
    const r=await fetchLocal('/telegram-webhook',{method:'POST',headers:{'X-Telegram-Bot-Api-Secret-Token':bindings.ASTRA_WEBHOOK_SECRET},
      body:JSON.stringify({update_id:++seq,...data})});
    assert.equal(r.status,200);
  };
  const order={currency,total_amount:10,invoice_payload:payload};
  await send({pre_checkout_query:{id:'offline36',from,...order}});
  assert.equal(calls.filter(c=>c.verb==='answerPreCheckoutQuery').at(-1)?.body.ok,true);
  const receipt={...order,telegram_payment_charge_id:'SIMULATED_CHARGE_0036'};
  for(const kind of ['successful_payment','refunded_payment']){
    for(let i=0;i<2;i++){
      await send({message:{...(kind==='successful_payment'?{from}:{}),chat,message_id:seq+1,date:Math.floor(Date.now()/1000),[kind]:receipt}});
      assert.equal(await wallet(),before+(kind==='successful_payment'?48:0));
    }
  }
  assert.equal(await DB.prepare('SELECT count(*) AS n FROM astra_payment_receipts36').first('n'),1);
  console.log('Local Stars 0036 invoice, checkout, duplicate payment and refund verified');
}
const choose = label => hook(...signedButton(label));
const albums = () => calls.filter(c => c.verb === 'sendMediaGroup').map(c => c.body.media);
function encrypted(value,length) {
  assert.ok(typeof value === 'string' && /^enc1\.[A-Za-z0-9_-]+$/.test(value),'Missing encrypted field');
  if (length) assert.equal(value.length,length);
}
async function checkForecast(DB,wallet) {
  const {unlockForecast} = await import('../src/v3/forecast-vault.mjs');
  const button = (m,label) => {
    const target=m.reply_markup.inline_keyboard.flat().find(b=>b.text.includes(label));
    assert.ok(target?.callback_data,'Missing forecast button ' + label);
    return target.callback_data;
  };
  const before = await wallet();
  const free = await hook('shell:forecast:read');
  const quote = await hook(button(free,'Подробнее'));
  const paid = await hook(button(quote,'Подтвердить'));
  assert.match(paid.text,/Совет Жирного/);
  assert.equal(await wallet(),before-4);
  const row = await DB.prepare('SELECT * FROM astra_forecast_unlocks WHERE telegram_id=12').first();
  encrypted(row.sign,64);
  encrypted(row.result_text);
  encrypted(JSON.parse(row.source_tags).vault);
  const decoded = await unlockForecast(bindings,row);
  assert.equal(decoded.sign,'aries');
  assert.match(decoded.result_text,/Совет Жирного/);
  assert.equal(JSON.parse(decoded.source_tags).astra3.zone,'Asia/Irkutsk');
  const archive = await hook('shell:v:forecasts:0');
  assert.equal((await hook(button(archive,'Прогноз ·'))).text,paid.text);
  assert.equal(await wallet(),before-4);
  console.log('Local encrypted profile, zone, draft, result, forecast and archive OK');
}

try {
  await runtime.ready;
  const raw = await fetchLocal('/telegram-webhook',{method:'POST',body:'{}'});
  if (vault) {
    // An unauthenticated request must be denied before the key pin lookup.
    assert.equal(raw.status,403);
    assert.equal((await fetchLocal('/health')).status,503);
  } else assert.ok([401,403].includes(raw.status));
  assert.equal(calls.length,0);
  console.log('Local module and HTTP guard OK');
  const DB = await install(await runtime.getD1Database('DB'));
  if (vault) {
    const unauthorized = await fetchLocal('/telegram-webhook',{method:'POST',body:'{}'});
    assert.ok([401,403].includes(unauthorized.status));
    assert.equal(calls.length,0);
  }
  const env = {DB,...bindings};
  await configureFence26(env);
  await approveFenceNotice26(env,'bonus-fence-30d-v1',bindings.ASTRA_BONUS_FENCE_NOTICE_ACK);
  if(simulatedStars)await DB.prepare("UPDATE astra_policy SET stars_enabled=1,payment_scope='test',support='https://t.me/BAL1k_67',terms_version='astra-stars-2026-11-v1',retention_days=365,verified_bot_id=901").run();
  for (const s of ['UPDATE astra_tarot25_runtime29 SET enabled=1',
    'UPDATE astra_tarot30_policy SET write_enabled=1','UPDATE astra_tarot31_policy SET enabled=1']) {
    await DB.prepare(s).run();
  }
  const h = await fetchLocal('/health');
  const status = await h.json();
  console.log('Local health', h.status, status.blockers);
  assert.equal(h.status,200);
  assert.equal(status.rate_limit_ready,true);
  assert.equal(status.full_schema_ready,true);
  if (vault) assert.equal(status.data_vault_ready,true);
  if (friendly) assert.equal(status.friendly_economy,true);
  if (generous) assert.equal(status.reward_revision,daily?37:36);
  assert.equal(status.stars_shop_enabled,simulatedStars);
  assert.equal(status.broadcast_delivery_allowed,false);
  await hook('/start');
  await hook('sign:aries');
  if(friendly){
    const balance=()=>DB.prepare('SELECT balance FROM astra_users WHERE telegram_id=12').first('balance');
    assert.equal(await balance(),3);
    await hook('shell:gift');
    await hook('shell:gift');
    const award=await DB.prepare("SELECT day FROM astra_bonus_awards26 WHERE telegram_id=12 AND kind='legacy_daily'").first();
    const raised=generous&&[0,4,5,6].includes(new Date(award.day+'T12:00:00Z').getUTCDay());
    const total=(raised?6:5)+(daily?3:0);
    assert.equal(await balance(),total);
    const menu=await hook('/start');
    assert.equal(menu.reply_markup.keyboard.flat().length,8);
    for(const route of ['shell:settings35','shell:history35','shell:self','shell:dust','shell:dossier','shell:assist35'])
      assert.ok((await hook(route))?.reply_markup?.inline_keyboard?.flat().length);
    await DB.prepare("UPDATE astra_patch26 SET enabled=1,start_day='2026-01-01' WHERE singleton=1").run();
    await hook('/start');
    assert.equal(await balance(),total,'cross-over must not pay twice');
  }
  const invite=await hook('shell:invite');
  assert.match(invite.text,/\?start=a3_[a-zA-Z0-9_-]{59}$/);
  assert.equal(invite.protect_content,true);
  assert.equal(invite.link_preview_options.is_disabled,true);
  const registration = await DB.prepare('SELECT zodiac,balance FROM astra_users WHERE telegram_id=12').first();
  if (vault) {
    encrypted(registration.zodiac,64);
    assert.equal(await fields.openSign(bindings,{telegram_id:id},registration.zodiac),'aries');
  } else assert.equal(registration.zodiac,'aries');
  await hook('/start');
  assert.equal(await DB.prepare('SELECT balance FROM astra_users WHERE telegram_id=12').first('balance'),registration.balance);
  // This exercises the older signed-screen transport in workerd itself.
  // Node fetch accepts redirect:'error' here but this edge runtime rejects it.
  assert.match((await hook('shell:tarot')).text,/Карта дня/);
  assert.ok(signedButton(newReading));
  assert.match((await hook('shell:v:moon')).text,/Europe\/Moscow.*[\s\S]*освещено/);
  assert.ok(calls.some(c => c.verb === 'sendPhoto' && c.body.valid), 'Missing lunar illustration');
  assert.match((await hook('/zone Asia/Irkutsk')).text,/Сохранено/);
  assert.match((await hook('shell:v:moon')).text,/Asia\/Irkutsk/);
  if (vault) {
    const row = await DB.prepare('SELECT * FROM astra3_zones WHERE telegram_id=12').first();
    encrypted(row.zone,128);
    assert.equal(await fields.openZone(bindings,row,row.zone),'Asia/Irkutsk');
  }
  assert.match((await hook('shell:v:begin:natal:0')).text,/\/birth/);
  if (vault) {
    const row = await DB.prepare('SELECT * FROM astra3_drafts WHERE telegram_id=12').first();
    encrypted(row.sign,64);
    assert.equal(await fields.openSign(bindings,row,row.sign),'aries');
    encrypted(JSON.parse(row.data));
    assert.ok(JSON.parse(await fields.openData(bindings,row,row.data)));
  }
  const offer = await hook('/birth 2000-01-01 15:00 55.7558 37.6173 Europe/Moscow');
  const key = offer.reply_markup.inline_keyboard.flat().find(b => b.text.includes('Подтвердить за '+chartCost));
  assert.ok(key);
  if (vault) {
    const row = await DB.prepare('SELECT * FROM astra3_drafts WHERE telegram_id=12').first();
    assert.equal(row.data,'{}');
    encrypted(row.snapshot);
    assert.match(await fields.openSnapshot(bindings,row,row.snapshot),/Whole Sign/);
  }
  assert.match((await hook(key.callback_data)).text,/Не хватает пыли/);
  assert.equal((await DB.prepare('SELECT count(*) AS n FROM astra3_results').first()).n,0);
  // Synthetic local fixture only. Exercise the actual SQL debit and a repeated
  // confirmation without Telegram payments, admin authority or external calls.
  await DB.batch([
    DB.prepare('UPDATE astra_users SET balance=balance+100 WHERE telegram_id=12'),
    DB.prepare("INSERT INTO astra_wallet_ledger(idempotency_key,telegram_id,delta,reason) VALUES('smoke3:seed',12,100,'test')")
  ]);
  const wallet = () => DB.prepare('SELECT balance FROM astra_users WHERE telegram_id=12').first('balance');
  const before = await wallet();
  const chart = await hook(key.callback_data);
  assert.match(chart.text,/Whole Sign/);
  assert.equal((await hook(key.callback_data)).text,chart.text);
  assert.equal(await wallet(),before - chartCost);
  assert.equal(await DB.prepare("SELECT count(*) AS n FROM astra_wallet_ledger WHERE reason='v3:natal' AND delta=?").bind(-chartCost).first('n'),1);
  if (vault) {
    const row = await DB.prepare('SELECT * FROM astra3_results WHERE telegram_id=12').first();
    encrypted(row.snapshot);
    assert.match(await fields.openSnapshot(bindings,row,row.snapshot),/Whole Sign/);
  }
  const beforeTarot = await wallet();
  await hook('shell:tarot');
  await choose(newReading);
  await choose('Общий вопрос');
  await choose('Три карты');
  const confirm = signedButton('Подтвердить');
  assert.equal(await wallet(),beforeTarot);
  await hook(...confirm);
  const saved = await DB.prepare('SELECT result,price FROM astra_tarot25_purchases29 WHERE telegram_id=12').first();
  assert.equal(saved?.price,5);
  assert.equal(await wallet(),beforeTarot-saved.price);
  assert.equal(albums().length,1);
  assert.equal(albums()[0].length,3);
  await hook(...confirm);
  assert.equal(albums().length,1,'repeated confirmation must not replay media');
  await hook('shell:tarot');
  await choose('История');
  const mark = calls.length;
  await choose('Читать');
  assert.ok(calls.slice(mark).some(c => c.body.text?.includes(saved.result.slice(0,80))));
  assert.deepEqual(albums()[1],albums()[0]);
  assert.equal(await wallet(),beforeTarot-saved.price);
  assert.equal(await DB.prepare('SELECT count(*) AS n FROM astra_tarot25_purchases29 WHERE telegram_id=12').first('n'),1);
  if (vault) await checkForecast(DB,wallet);
  if(simulatedStars)await verifyStars36(DB,wallet);
  if(friendly){
    const revision=daily?37:generous?36:35;
    const checks=splitSQL30(readFileSync(file('scripts/check_integrity_astra'+revision+'.sql'),'utf8'));
    for (const sql of checks) {
      const row=await DB.prepare(sql).first();
      assert.equal(row?.violations,0,row?.check_name);
    }
    console.log('Verified 00'+revision+' after purchases',checks.length);
  }
  assert.equal(await DB.prepare('SELECT sum(delta) AS n FROM astra_wallet_ledger WHERE telegram_id=12').first('n'),await wallet());
  console.log('Local signed Tarot, media, duplicate confirmation and free history OK');
  assert.equal(unexpected,0);
  console.log('PASS · local workerd + D1 · simulated Telegram only', {counts, mockCalls:calls.length});
} finally {
  reference.close();
  await runtime.dispose();
  rmSync(scratch, {recursive:true, force:true, maxRetries:3});
}
