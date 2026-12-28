// Offline-only assembler. It consumes the completed local registry, never a token.
import fs from 'node:fs';
import path from 'node:path';
import {fileURLToPath} from 'node:url';
import {createHash} from 'node:crypto';
import {gzipSync} from 'node:zlib';
import {composePrivateArtFile} from './build-tarot-art-private.mjs';
import {validateTelegramArt} from '../src/tarot25/art-delivery.mjs';

const hash = data => createHash('sha256').update(data).digest('hex');
const read = relative => fs.readFileSync(new URL('../'+relative,import.meta.url));
const start='const privateTarotArtRegistry=';
const marker=start+'null;\nconst privateTarotArt=';
function loadPublic() {
  return {
    worker:read('release/ASTRA_3_WORKER.js'),
    manifest:JSON.parse(read('release/ASTRA_3_MANIFEST.json')),
    migration:read('migrations/0033_astra3.sql')
  };
}

function exact(object,keys){
  if (!object || typeof object!=='object' || Array.isArray(object) ||
      Object.keys(object).length!==keys.length || keys.some(key=>!Object.hasOwn(object,key)))
    throw Error('STOP_REGISTRY_FIELDS');
}

function parseRegistry(text){
  // The Windows loader emits an ASCII-only schema. No field accepts a colon,
  // escape sequence, path or URL, so the exact colon count detects duplicate keys
  // even if JSON.parse would silently retain just the last value.
  if(typeof text!=='string' || text.length>131072 ||
      !/^[\t\n\r A-Za-z0-9{}\[\]":,._-]+$/.test(text) || text.split(':').length!==1+7+78*5)
    throw Error('STOP_REGISTRY_FORMAT');
  let registry;
  try{registry=JSON.parse(text);}catch{throw Error('STOP_REGISTRY_FORMAT');}
  exact(registry,['version','deck_version','art_version','source_manifest_sha256','bot_id','realm','cards']);
  if(typeof registry.source_manifest_sha256!=='string' || registry.bot_id>=2**52 ||
     !Array.isArray(registry.cards) || registry.cards.length!==78)
    throw Error('STOP_REGISTRY_SCOPE');
  for(const card of registry.cards){
    exact(card,['card_id','upright','reversed']);
    for(const side of ['upright','reversed']) exact(card[side],['file_id']);
  }
  try{validateTelegramArt(registry);}catch{throw Error('STOP_REGISTRY_INVALID');}
  return registry;
}

export function assemblePrivate3(text,bundle=loadPublic()){
  const {worker,manifest,migration}=bundle;
  if(!Buffer.isBuffer(worker) || manifest?.version!=='3.0.0-rc.1' ||
     hash(worker)!==manifest.worker_sha256 || worker.length!==manifest.bytes ||
     hash(migration)!==manifest.migration_sha256)
    throw Error('STOP_PUBLIC_MANIFEST');
  const source=worker.toString('utf8');
  if(!Buffer.from(source).equals(worker) || source.split(start).length!==2 || !source.includes(marker))
    throw Error('STOP_PUBLIC_ANCHOR');
  const offset=worker.indexOf(marker)+Buffer.byteLength(start);
  const literal=Buffer.from(JSON.stringify(parseRegistry(text)));
  // Replace only the four ASCII bytes "null". Do not apply search/replace to user input.
  const result=Buffer.concat([worker.subarray(0,offset),literal,worker.subarray(offset+4)]);
  if(gzipSync(result).length>3*1024*1024) throw Error('STOP_PRIVATE_SIZE');
  return result;
}

export function writePrivate3(input,output){
  if(!/\.json$/i.test(input) || !/\.m?js$/i.test(output)) throw Error('STOP_PRIVATE_EXTENSION');
  const receipt=composePrivateArtFile(input,output,assemblePrivate3,{strict:true});
  return {...receipt,release_profile:'astra-3.0-private',cards:78,orientations:156};
}

if(process.argv[1] && fileURLToPath(import.meta.url)===path.resolve(process.argv[1])){
  const args=process.argv.slice(2);
  try {
    if(args.length!==5 || args[0]!=='--local-only' || args[1]!=='--registry' || args[3]!=='--output')
      throw Error('STOP_ARGUMENTS');
    console.log(JSON.stringify(writePrivate3(args[2],args[4])));
  } catch(error) {
    // Node's native exceptions can contain private paths or part of a JSON document.
    console.error(/^STOP_[A-Z0-9_:]+$/.test(error.message)?error.message:'STOP_PRIVATE_BUILD');
    process.exitCode=1;
  }
}
