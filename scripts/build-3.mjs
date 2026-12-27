// Offline single-file build. All replacements must match the reviewed parent exactly once.
import fs from 'node:fs';
import {fileURLToPath} from 'node:url';
import {createHash} from 'node:crypto';
import {gzipSync} from 'node:zlib';
import {DatabaseSync} from 'node:sqlite';
import {build} from 'esbuild';
import {deliveryReady3} from './lib/health-broadcast3.mjs';
import {httpPrivacy3} from './lib/http-privacy3.mjs';
import {sharing3} from './lib/sharing3.mjs';
import {publicParent251,build251,apply251,registryLiteral251} from './build-astra251.mjs';
import {buildWebhook251,applyWebhook251} from './build-astra251-webhook.mjs';
import {ux3} from './ux3.mjs';
import {signVault3} from './lib/sign-vault3.mjs';
import {schema34} from './lib/schema34.mjs';

const root=fileURLToPath(new URL('../',import.meta.url));
const read=file=>fs.readFileSync(root+file,'utf8');
const sha=x=>createHash('sha256').update(x).digest('hex');
// Miniflare creates this internal table on the first local D1 write.
export const appTables3="name<>'_cf_KV' AND NOT (name='_cf_METADATA' AND type='table' AND sql='CREATE TABLE _cf_METADATA (\n        key INTEGER PRIMARY KEY,\n        value BLOB\n      )')";
export function platform32(file='migrations/0032_astra251.sql'){
  const sql=read(file),before="name<>'_cf_KV'";
  if(sql.split(before).length!==2)throw Error('0032_QUERY_DRIFT');
  return sql.replace(before,appTables3);
}
export function schema3(){
  const db=new DatabaseSync(':memory:');
  const inspect=()=>db.prepare("SELECT name,type,trim(sql) sql FROM sqlite_master WHERE sql IS NOT NULL AND name NOT GLOB 'sqlite_*' AND name<>'_cf_KV' ORDER BY name").all();
  try{
    db.exec('PRAGMA foreign_keys=ON');
    db.exec(read('release/ASTRA_2_5_CLEAN_SCHEMA.sql'));
    db.exec(platform32());
    const base=inspect();
    if(base.length!==323)throw Error('BASE_SCHEMA');
    db.exec(read('migrations/0033_astra3.sql'));
    const full=inspect(),extra=full.filter(o=>!base.some(b=>b.name===o.name));
    if(extra.length<30||!extra.every(o=>o.name.startsWith('astra3_'))||
       !base.every(b=>full.some(o=>o.name===b.name&&o.type===b.type&&o.sql===b.sql)))throw Error('ADDITIVE_ONLY');
    if(Buffer.byteLength(JSON.stringify(full))>=2e6)throw Error('D1_PARAMETER_SIZE');
    return {full,extra};
  }finally{db.close();}
}
export async function build3({vault=false,friendly=false,generous=false,daily=false}={}){
  if(daily&&!generous)throw Error('REWARDS_REQUIRED');
  if(generous&&!friendly)throw Error('FRIENDLY_REQUIRED');
  if(friendly&&!vault)throw Error('ENCRYPTION_REQUIRED');
  const base=await build251(),patch=await buildWebhook251();
  if(base.package_sha256!==JSON.parse(read('release/ASTRA_2_5_1_PATCH.json')).package_sha256 ||
     patch.package_sha256!==JSON.parse(read('release/ASTRA_2_5_1_WEBHOOK_PATCH.json')).package_sha256)
    throw Error('BASE_251_DELTA_MISMATCH_CHECK_LF');
  let code=applyWebhook251(apply251(publicParent251(),base),patch);
  const {extra,full}=schema3();
  const added=await build({absWorkingDir:root,entryPoints:['src/v3/runtime.mjs'],bundle:true,platform:'browser',
    define:{ASTRA_FRIENDLY35:String(friendly),ASTRA_GENEROUS36:String(generous)},
    format:'iife',globalName:'Astra3',target:'es2022',charset:'utf8',legalComments:'eof',write:false});
  const once=(from,to)=>{
    if(code.split(from).length!==2)throw Error('AMBIGUOUS_BUILD_ANCHOR '+from.slice(0,75));
    code=code.replace(from,()=>to);
  };
  once("state.full_schema_ready=await schema251(env);","state.full_schema_ready=await schema251(env);state.result_key=await Astra3.resultKeyStatus(env);require(['ready','unbound'].includes(state.result_key),'RESULT_KEY_UNAVAILABLE');");
  once("AND name<>'_cf_KV') SELECT(SELECT count(*) FROM actual)", "AND "+appTables3+") SELECT(SELECT count(*) FROM actual)");
  // Text-only Tarot works without a registry. Private build may inject its verified deck offline.
  once(registryLiteral251(code).text,'null');
  once("const VERSION = 'ASTRA-2.5.1-stars-admin-webhook';","const VERSION = 'ASTRA-3.0.0-rc.1';");
  const baseSchema=friendly?(await import('./lib/schema35.mjs')).schema35(schema34(full)):vault?schema34(full):full;
  const rewards=generous?(await import('./lib/schema36.mjs')).schema36(baseSchema):baseSchema;
  const newer=daily?(await import('./lib/schema37.mjs')).schema37(rewards):rewards;
  const delta=newer.filter(o=>!full.some(b=>b.name===o.name&&b.sql===o.sql)||extra.some(e=>e.name===o.name));
  const replaced=delta.filter(o=>!o.name.startsWith('astra3_')).map(o=>o.name);
  const filter=vault?'.filter(o=>!'+JSON.stringify(replaced)+'.includes(o.name))':'';
  once('const expected=require("data/astra251-schema.json");','const expected=require("data/astra251-schema.json")'+filter+'.concat('+JSON.stringify(delta)+');');
  once("release_scope:'ASTRA_2_5_1'","release_scope:'ASTRA_3_0_RC1',natal_enabled:env.ASTRA_NATAL_APPROVED==='SKY1_VALIDATED',illustrations_enabled:env.ASTRA_ART3_ENABLED==='true',public_deck_enabled:!artOn(env)&&env.ASTRA_DECK3_ENABLED==='true'");
  once("require(state.art_registry_ready,'ART_BOT_OR_REGISTRY_MISMATCH');require(state.art_enabled,'ART_DISABLED');","if(state.art_enabled)require(state.art_registry_ready,'ART_BOT_OR_REGISTRY_MISMATCH');");
  once("const artOn=env=>env.ASTRA_TAROT_ART_ENABLED===true||env.ASTRA_TAROT_ART_ENABLED==='true';","const artOn=env=>!!privateTarotArtRegistry&&POLICY_TRUE(env.ASTRA_TAROT_ART_ENABLED);");
  once('return privateTarotArt.sendPurchasedArt({',`if(!artOn(env)){
   if(env.ASTRA_DECK3_ENABLED!=='true')return;
   return Astra3.sendDeck3(env,a,material,t25Modules.require('src/tarot25/reader-v2.mjs').validateSnapshot,
     (method,body)=>t25Modules.require('src/tarot25/runtime05.mjs').telegram25(env,method,body,undefined,true));
  }
  return privateTarotArt.sendPurchasedArt({`);
  once("{method:'POST',headers:{'Content-Type':'application/json'},body:JSON.stringify(body),signal:controller.signal}",
    "(body instanceof FormData && ['sendMediaGroup','sendPhoto'].includes(method))?{method:'POST',body,signal:controller.signal,redirect:'manual'}:{method:'POST',headers:{'Content-Type':'application/json'},body:JSON.stringify(body),signal:controller.signal,redirect:'manual'}");
  once('Телефон, дату рождения и фотографии мы не запрашиваем.',"'+Astra3.privacy+'");
  once('Ниже — полный бесплатный прогноз. Остальные разделы — в меню.','Ниже — полный бесплатный прогноз. По умолчанию дата московская. Выбрать свой часовой пояс можно в Досье.');
  once('const astraWorker = {',added.outputFiles[0].text+'\n'+read('src/v3/host.js')+'\nconst astraWorker = {');
  once('if(await astra251.message(env,m,updateId,{send}))return;', 'if(await astra251.message(env,m,updateId,{send}))return;if(await ui3.message(env,m,updateId)!==false)return;');
  once("if(page==='tarot')return t25Ui.menu(env,id);","if(page==='tarot')return t25Ui.menu(env,id);if(await ui3.page(env,id,page,q)!==false)return;");
  once("if (text==='/delete') {\n    await syncBonusOwner26(env,id);\n    await env.DB.prepare('DELETE FROM astra_users WHERE telegram_id=?').bind(id).run();\n    return send(env,id,DELETE_NOTICE04+' Доказательство утренней подписки и временные подтверждения удалены.',{reply_markup:{remove_keyboard:true}});\n  }",
       "if(text==='/delete')return erase3(env,id);");
  once("const data=String(q.data||'');\n  if(data.startsWith('shell:'))", "const data=String(q.data||'');\n  if(data.startsWith('erase3:'))return erase3(env,id,data);\n  if(data.startsWith('shell:'))");

  once('async function purchaseForecast(env,id,sign,day,generate=generateForecast) {','async function purchaseForecast(env,id,sign,day,edition,generate=generateForecast) {');
  once('id,day,daily.sign,daily.extended_text,daily.engine_version,daily.content_version,daily.number_algorithm_version,daily.source_tags).run();',
       "id,day,daily.sign,daily.extended_text.replace('Europe/Moscow',edition.zone)+edition.supplement,daily.engine_version,daily.content_version,daily.number_algorithm_version,JSON.stringify({...JSON.parse(daily.source_tags),astra3:{version:1,zone:edition.zone,card:edition.card}}),id,env.v3Clock.generation,sign,env.v3Clock.zone).run();");
  // Preserve all existing financial triggers and price snapshots. Bind purchase to current generation and zone.
  once("VALUES(?,?,?,'ru',4,?,?,?,?,?) ON CONFLICT(telegram_id,day) DO NOTHING`)",
       "SELECT ?,?,?,'ru',4,?,?,?,?,? FROM astra_user_policy p JOIN astra_users u USING(telegram_id) LEFT JOIN astra3_zones z USING(telegram_id) WHERE p.telegram_id=? AND p.generation=? AND u.zodiac=? AND coalesce(z.zone,'Europe/Moscow')=? ON CONFLICT(telegram_id,day) DO NOTHING`)");
  once("async function sendFreeForecast(env,id,sign,day=dayMSK()){","async function sendFreeForecast(env,id,sign,day=Astra3.today(env)){");
  once('return sendForecastText(env,id,f.free_text,forecastCta03(day,Boolean(owned)));',
       "return sendForecastText(env,id,f.free_text.replace('Europe/Moscow',env.v3Clock?.zone||'Europe/Moscow')+'\\n\\n'+(env.v3Clock?.zone||'Europe/Moscow'),[...forecastCta03(day,Boolean(owned)),[button('Луна сегодня','v:moon'),button('Таро','tarot')]]);");
  for(const anchor of ["const day=dayMSK(),text=dayCard(id,day)","const day=dayMSK(),text=host.dayCard(id,day)","const day=new Date(Date.now()+10800000).toISOString().slice(0,10),text=host.dayCard(id,day)"])
    once(anchor,'const day=Astra3.today(env),'+anchor.slice(anchor.indexOf('text=')));
  once('до следующей московской даты.', 'до следующей местной даты.');
  once('const recognized=/^consent28:',"const recognized=Astra3.activeButton(page)||/^consent28:");
  once("||text.toLowerCase()==='gpt6'||MAIN_SECTIONS", "||Astra3.activeMessage(text)||text.toLowerCase()==='gpt6'||MAIN_SECTIONS");
  once('if(!previous)await capturePolicyEvent(env,event,update.update_id,activityDay(),p,false);',
       'if(!previous&&await Astra3.eligibleDay(env,Astra3.today(env),p.start_day))await capturePolicyEvent(env,event,update.update_id,Astra3.today(env),p,false);');
  once('AND d.day=?) ON CONFLICT(update_id) DO NOTHING`).bind(updateId,day,event.source,event.id,event.signSelection?1:0,day).run();',
       'AND d.day>=?) AND NOT EXISTS(SELECT 1 FROM astra_policy_events later WHERE later.telegram_id=u.telegram_id AND later.day>?) ON CONFLICT(update_id) DO NOTHING`).bind(updateId,day,event.source,event.id,event.signSelection?1:0,day,day).run();');
  // Older Workers could commit the next day before an earlier update arrived.
  // Leave those events pending for review. The SQL guard forbids backdating a
  // missing day, but a committed day may still need its processed marker.
  const pending='e.legacy=0 AND e.processed=0 AND u.zodiac IS NOT NULL';
  const payable=pending+' AND e.day>=(SELECT start_day FROM astra_patch26 WHERE singleton=1) AND ('+
    'NOT EXISTS(SELECT 1 FROM astra_bonus_days26 later WHERE later.telegram_id=e.telegram_id AND later.day>e.day) OR '+
    'EXISTS(SELECT 1 FROM astra_bonus_days26 paid WHERE paid.telegram_id=e.telegram_id AND paid.day=e.day))';
  // Both the three-day batch and its retry check must apply the same rule.
  for(const tail of [' AND e.update_id IN(SELECT min(update_id)'," LIMIT 1').bind(owner).first())throw Error('Bonus backlog"])
    once(pending+tail,payable+tail);
  once('recordActivity(env,event.id,activityDay(new Date(acceptedAt)),event.source)','recordActivity(env,event.id,Astra3.today(env),event.source)');
  once('async function policySummary(env,owner,today=activityDay()){','async function policySummary(env,owner,today=Astra3.today(env)){');
  once("async function bonus(env,id){const p=await readPolicy(env);if(!p.activated)await bonusCommand26(env,id,'legacy_daily');","async function bonus(env,id){const p=await readPolicy(env);if(!p.activated&&await legacyDay3(env,id))await bonusCommand26(env,id,'legacy_daily',{day:Astra3.today(env)});");
  once("const update=await request.json();","const update=await Astra3.readJson(request);if(update instanceof Response)return update;if(!Astra3.supportedUpdate(update,Number(String(env.ASTRA_BOT_TOKEN||'').split(':',1)[0]))||await Astra3.throttled(env,update))return new Response('OK');");
  once("request.headers.get('X-Telegram-Bot-Api-Secret-Token')!==env.ASTRA_WEBHOOK_SECRET","!Astra3.matches(request.headers.get('X-Telegram-Bot-Api-Secret-Token'),env.ASTRA_WEBHOOK_SECRET)");
  once("const u=new URL(request.url);\n    if(u.pathname.startsWith('/internal/payments/')", "const u=new URL(request.url);\n    if(u.pathname.startsWith('/internal/')){const guarded=await protectInternal3(request,env,u);if(guarded instanceof Response)return guarded;request=guarded;}\n    if(u.pathname.startsWith('/internal/payments/')");
  once("async function schemaReady(env){if(!env.DB||!activationReady(env))return false;", "async function schemaReady(env){if(!env.DB||!activationReady(env)||!await env[Symbol.for('astra251.schema-check')]())return false;");
  once('await dispatch(astra251.authenticated(env),update);',"await dispatch(await Astra3.withDay(astra251.authenticated(env),update),update);");
  once('await broadcast(env);\n  },','await Astra3.cleanup3(env);await broadcast(env);\n  },');
  once("return astraWorker.scheduled(event,task01Env(scoped));","return astraWorker.scheduled(event,astra251.scope(t25Scope(task01Env(scoped))));");
  // workerd supports manual redirect handling. Do not forward bot traffic to another origin.
  for(const ms of ['10000','timeout','3500','2500']){
    const signal='signal:AbortSignal.timeout('+ms+')';
    once(signal,"redirect:'manual',"+signal);
  }
  // Include a precise declaration of which legacy code is preserved.
  code=httpPrivacy3(sharing3(deliveryReady3(ux3(code))));
  if(vault){
    code=signVault3(code);
    once("const getForecastUnlock=(env,id,day)=>env.DB.prepare('SELECT * FROM astra_forecast_unlocks WHERE telegram_id=? AND day=?').bind(id,day).first();",
     "const getForecastUnlock=async(env,id,day)=>Astra3.unlockForecast(env,await env.DB.prepare('SELECT * FROM astra_forecast_unlocks WHERE telegram_id=? AND day=?').bind(id,day).first());");
    const a=code.indexOf('  await env.DB.prepare(`INSERT INTO astra_forecast_unlocks('),b=code.indexOf('  return getForecastUnlock(env,id,day);',a);
    if(a<0||b<=a||b-a>1400)throw Error('FORECAST_VAULT_ANCHOR');
    once(code.slice(a,b),'  await Astra3.buyForecast(env,id,day,sign,daily,edition);\n');
    const gate="if(!await Astra3.correctKey(env))return Response.json({ready:false,data_vault_ready:false},{status:503});";
    once("if (request.method==='GET' && u.pathname==='/health') return health(env);","if (request.method==='GET' && u.pathname==='/health'){"+gate+"return health(env);}");
    once('if(guarded instanceof Response)return guarded;request=guarded;','if(guarded instanceof Response)return guarded;'+gate+'request=guarded;');
    once("if(update?.pre_checkout_query){",gate+"if(update?.pre_checkout_query){");
    once("scheduled(event,env){return measureInvocation(","async scheduled(event,env){if(!await Astra3.correctKey(env))throw Error('DATA_VAULT_UNAVAILABLE');return measureInvocation(");
    once("release_scope:'ASTRA_3_0_RC1',","release_scope:'ASTRA_3_0_RC1',data_vault_ready:true,");
    once("В досье хранятся часовой пояс, результаты и коллекция.","Знак, часовой пояс, ответы анкет, тексты персональных отчётов и купленных прогнозов зашифрованы в базе. Telegram ID, операции, время и коллекция нужны для работы бота и хранятся отдельно от этих текстов.");
  }
  code=vault?'// Astra 3.0 RC1 | encrypted 0034 only | see docs/ASTRA_3_VAULT.md\n'+code:'// Astra 3.0 RC1 | local build | 0032 + 0033 | see docs/ASTRA_3_RELEASE.md\n'+code;
  if(friendly){
    const {rewardsUI35}=await import('./lib/rewards-ui35.mjs');
    const {navigation35}=await import('./lib/navigation35.mjs');
    code=navigation35(rewardsUI35(code)).replace('encrypted 0034 only | see docs/ASTRA_3_VAULT.md','encrypted 0035 | see docs/ASTRA_3_ECONOMY.md');
    if(generous){
      const {rewardsUI36}=await import('./lib/rewards-ui36.mjs');
      const {starWorker36}=await import('./lib/stars36.mjs');
      code=starWorker36(rewardsUI36(code)).replace('encrypted 0035 |','encrypted 0036 |');
      once('friendly_economy:true,','friendly_economy:true,reward_revision:36,');
      once('Подробный портрет стоит 10 ✨','Подробный портрет стоит 9 ✨');
      once('подробный — 10 ✨','подробный — 9 ✨');
      once('Базовый отчёт — 12 ✨, подробный — 20 ✨','Базовый отчёт — 11 ✨, подробный — 18 ✨');
      once('Подробный портрет · 10 ✨','Подробный портрет · 9 ✨');
      once('12 ✨ за базовый отчёт или 20 ✨ за подробный','11 ✨ за базовый отчёт или 18 ✨ за подробный');
      once('Натальная карта · 49 ✨','Натальная карта · 43 ✨');
      // SQLite floors unixepoch() to a second. Never let a 429 Retry-After
      // window elapse early when a text delivery failed near a second boundary.
      once('not_before=CASE WHEN ?=429 THEN unixepoch()+? ELSE 0 END',
           'not_before=CASE WHEN ?=429 THEN unixepoch()+?+1 ELSE 0 END');
      // The paid text is already in history. A service message during a
      // Telegram flood wait would itself receive a 429 and requeue the webhook.
      once("return{state,parts,http};","return{state,parts,http,rateLimited:code===429};");
      once("if(result.state==='sent'&&result.http>0){if(host.paidArt)",
           "if(result.rateLimited)return; if(result.state==='sent'&&result.http>0){if(host.paidArt)");
      once("if(r.state==='sent'&&r.http>0&&host.paidArt)",
           "if(r.rateLimited)return; if(r.state==='sent'&&r.http>0&&host.paidArt)");
      once("if(row.delivery==='sent'&&!explicit)return{state:'sent',http:0};",
           "if(row.last_code===429&&row.not_before>Math.floor(Date.now()/1000)&&!explicit)return{state:row.delivery,http:0,rateLimited:true}; if(row.delivery==='sent'&&!explicit)return{state:'sent',http:0};");
    }
  }
  if(daily){
    const {rewardsUI37}=await import('./lib/rewards-ui37.mjs');
    code=rewardsUI37(code);
    once('encrypted 0036 |','encrypted 0037 |');
    once('reward_revision:36,','reward_revision:37,');
  }
  const stats={version:'3.0.0-rc.1',schema_objects:newer.length,base:base.package_sha256,
    worker_sha256:sha(code),migration_sha256:sha(read('migrations/0033_astra3.sql')),bytes:Buffer.byteLength(code),
    gzip_bytes:gzipSync(code).length};
  if(stats.gzip_bytes>3*1024*1024||code.includes('PUBLIC_TEMPLATE_UPRIGHT'))throw Error('BUDGET_OR_TEMPLATE');
  return {code,stats};
}
if(process.argv[1]===fileURLToPath(import.meta.url)){
  const {code,stats}=await build3();
  fs.writeFileSync(root+'release/ASTRA_3_UPGRADE_0032.sql',platform32());
  fs.writeFileSync(root+'release/ASTRA_3_PRECHECK_0032.sql',platform32('scripts/check_integrity_astra251.sql'));
  fs.writeFileSync(root+'release/ASTRA_3_WORKER.js',code);
  fs.writeFileSync(root+'release/ASTRA_3_MANIFEST.json',JSON.stringify(stats,null,2)+'\n');
  const secured=await build3({vault:true});
  fs.writeFileSync(root+'release/ASTRA_3_VAULT.js',secured.code);
  fs.writeFileSync(root+'release/ASTRA_3_VAULT.json',JSON.stringify(secured.stats,null,2)+'\n');
  console.log(stats);
}
