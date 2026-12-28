// Offline release checks. Never log matching snippets, user data or a supplied path.
import fs from 'node:fs';
import {join,resolve} from 'node:path';
import {fileURLToPath} from 'node:url';
import {createHash} from 'node:crypto';
import {execFileSync} from 'node:child_process';
const root=fileURLToPath(new URL('../',import.meta.url));
const sha=b=>createHash('sha256').update(b).digest('hex');
const highRisk=/(?:^|\/)(?:\.wrangler|\.private|private|\.smoke3-[^/]+|build-astra[^/]*|wrangler-logs)\/|(?:^|\/)(?:\.env(?:\..*)?|\.dev\.vars(?:\..*)?|ASTRA[^/]*PRIVATE[^/]*\.m?js|[^/]*telegram-registry[^/]*\.json|[^/]*(?:backup|dump|export)[^/]*\.sql|[^/]*-before\.sql|roll\d+-[^/]+\.sql|[^/]+\.(?:har|p12|pfx|key|pem|bookmark|sqlite3?|db|log|dump|backup|sql\.gz))$/i;
export const rejectFile3=path=>highRisk.test(path.replaceAll('\\','/'));
export function secretInText3(text){
  return /\b\d{7,15}:[\w-]{32,64}\b/.test(text)||
    /-----BEGIN (?:RSA |EC |OPENSSH |ENCRYPTED )?PRIVATE KEY-----/.test(text)||
    /\b(?:gh[pousr]_[a-zA-Z0-9]{36,}|github_pat_[A-Za-z0-9_]{55,})\b/.test(text)||
    /(?:oauth_token|refresh_token|CLOUDFLARE_API_TOKEN|ASTRA_(?:WEBHOOK_SECRET|ADMIN_KEY|BONUS_FENCE_KEY|BOT_TOKEN|RESULT_KEY|DATA_KEY))["']?\s*[:=]\s*["'](?!TEST_|SYNTHETIC_)[A-Za-z0-9_+/.=-]{32,}["']/.test(text)||
    /"file_id"\s*:\s*"(?:AgAC|BQAC|BAAC)[A-Za-z0-9_-]{40,}"/.test(text)||
    /^INSERT INTO ["`\[]?astra_(?:users|wallet_ledger|payment_orders|notification_consent28)["`\]]?\s+VALUES\s*\(\s*['"]?\d{7,}/im.test(text);
}
function ensure(value,code){if(!value)throw Error(code)}
export function releasePolicy3(bytes,manifest){
  const code=bytes.toString('utf8');
  ensure(sha(bytes)===manifest.worker_sha256&&bytes.length===manifest.bytes,'RELEASE_DIGEST');
  ensure(code.split('const privateTarotArtRegistry=null;').length===2,'PRIVATE_REGISTRY');
  ensure(!secretInText3(code),'RELEASE_SECRET');
  ensure(!code.includes('?start=ref_')&&code.includes('Astra3.inviteCode3('),'INVITE_PRIVACY');
  ensure(code.includes('privateHttp3(request,')&&code.includes('Astra3.outgoing3(')&&
    code.includes('Astra3.supportedUpdate(update,')&&code.includes('protectInternal3(request,env,u)'),'RUNTIME_GUARDS');
  for(const call of code.matchAll(/await fetch\s*\([\s\S]{1,1300}?\);/g)){
    ensure(/redirect:\s*['"]manual['"]/.test(call[0]),'REDIRECT_POLICY');
  }
  for(const item of code.matchAll(/console\.(?:error|warn|log)\(([^\n]{0,240})/g)){
    ensure(!/\b(?:telegram_id|apiToken|charge_id|ASTRA_BOT_TOKEN|headers|request\.url|update\.message|stack)\b/.test(item[1].split(');')[0]),'LOG_POLICY');
  }
}
export function security3(){
  const files=fs.existsSync(join(root,'.git'))?
    execFileSync('git',['ls-files','--cached','--others','--exclude-standard','-z'],{cwd:root,encoding:'utf8'}).split('\0').filter(Boolean):
    ['release/ASTRA_3_WORKER.js','package.json','package-lock.json','tools/astra25-wrangler-offline/package-lock.json'];
  for(const f of files){
    ensure(!rejectFile3(f),'PRIVATE_PATH');
    const path=join(root,f);
    if(!fs.existsSync(path))continue;
    const stat=fs.lstatSync(path);
    ensure(!stat.isSymbolicLink(),'UNREVIEWED_LINK');
    if(!stat.isFile()||!/(?:\.(?:[cm]?js|ts|toml|jsonc?|py|txt|md|sql|html|yml|ps1|sh)|^\.gitignore)$/i.test(f))continue;
    const text=fs.readFileSync(path,'utf8');
    const inspected=f.startsWith('tests/')?
      text.replace(/(ASTRA_(?:ADMIN|BONUS_FENCE|RESULT)_KEY\s*[:=]\s*)(["'])([\w./+-]{32,130})\2/g,
        (match,field,quote,value)=>/(?:^|[_-])(?:SYNTHETIC|FAKE|TEST)(?:[_-]|$)/i.test(value)?field+"''":match):text;
    if(secretInText3(inspected))throw Error('REVIEW_SECRET_'+sha(f).slice(0,10));
  }
  const json=f=>JSON.parse(fs.readFileSync(join(root,f),'utf8'));
  for(const dir of ['','tools/astra25-wrangler-offline/']){
    const pkg=json(dir+'package.json'),lock=json(dir+'package-lock.json');
    for(const [name,v] of Object.entries({...pkg.dependencies,...pkg.devDependencies})){
      ensure(/^\d+\.\d+\.\d+$/.test(v)&&lock.packages['node_modules/'+name]?.version===v,'PIN_MISMATCH');
    }
    for(const [key,entry] of Object.entries(lock.packages)){
      if(key)ensure(entry.resolved?.startsWith('https://registry.npmjs.org/')&&/^sha512-[A-Za-z0-9+/]+=*$/.test(entry.integrity),'DEPENDENCY_SOURCE');
    }
  }
  const manifest=json('release/ASTRA_3_MANIFEST.json');
  releasePolicy3(fs.readFileSync(join(root,'release/ASTRA_3_WORKER.js')),manifest);
  const vault=fs.readFileSync(join(root,'release/ASTRA_3_VAULT.js'));
  releasePolicy3(vault,json('release/ASTRA_3_VAULT.json'));
  ensure(vault.includes('Astra3.correctKey(env)')&&vault.includes('data_vault_ready:true'),'VAULT_BUILD');
  const current=json('release/ASTRA_3_FRIENDLY.json');
  const friendly=fs.readFileSync(join(root,'release/ASTRA_3_FRIENDLY.js'));
  releasePolicy3(friendly,current);
  ensure(friendly.includes('Astra3.correctKey(env)')&&friendly.includes('friendly_economy:true,')&&current.schema===35,'FRIENDLY_BUILD');
  for(const [field,path] of [['migration','migrations/0035_friendly.sql'],['rollback','release/ASTRA_3_ROLLBACK_0035.sql'],['audit','scripts/check_integrity_astra35.sql']])
    ensure(current[field+'_sha256']===sha(fs.readFileSync(join(root,path))),'SQL_DIGEST');
  ensure(manifest.migration_sha256===sha(fs.readFileSync(join(root,'migrations/0033_astra3.sql'))),'MIGRATION_DIGEST');
  const rewards=json('release/ASTRA_3_REWARDS.json');
  const revised=fs.readFileSync(join(root,'release/ASTRA_3_REWARDS.js'));
  releasePolicy3(revised,rewards);
  ensure(revised.includes('Astra3.correctKey(env)')&&revised.includes('friendly_economy:true,reward_revision:36,')&&
    rewards.schema===36&&rewards.source_schema===35,'REWARDS_BUILD');
  for(const [field,path] of [['migration','migrations/0036_rewards.sql'],['rollback','release/ASTRA_3_ROLLBACK_0036.sql'],['audit','scripts/check_integrity_astra36.sql']])
    ensure(rewards[field+'_sha256']===sha(fs.readFileSync(join(root,path))),'REWARDS_DIGEST');
  const daily=json('release/ASTRA_3_DAILY.json');
  const dailyCode=fs.readFileSync(join(root,'release/ASTRA_3_DAILY.js'));
  releasePolicy3(dailyCode,daily);
  ensure(dailyCode.includes('Astra3.correctKey(env)')&&dailyCode.includes('friendly_economy:true,reward_revision:37,')&&
    daily.schema===37&&daily.source_schema===36,'DAILY_BUILD');
  for(const [field,path] of [['migration','migrations/0037_daily.sql'],['rollback','release/ASTRA_3_ROLLBACK_0037.sql'],['audit','scripts/check_integrity_astra37.sql']])
    ensure(daily[field+'_sha256']===sha(fs.readFileSync(join(root,path))),'DAILY_DIGEST');
  return files.length;
}
if(process.argv[1]&&resolve(process.argv[1])===fileURLToPath(import.meta.url)){
  try{console.log('Public release policy OK. Files inventoried:',security3())}
  catch(e){console.error(/^\w+$/.test(e.message)?e.message:'SECURITY_CHECK_FAILED');process.exitCode=1}
}
