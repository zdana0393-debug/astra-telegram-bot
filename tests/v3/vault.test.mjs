import assert from 'node:assert/strict';
import { createCipheriv, createDecipheriv, createHash, randomBytes } from 'node:crypto';
import test from 'node:test';
import { dataPin, openField, sealField } from '../../src/v3/vault.mjs';

// Synthetic data and ephemeral, locally generated keys only.
const key = () => randomBytes(32).toString('hex');
const fresh = () => ({ASTRA_DATA_KEY: key()});
const context = 'results:body:owner12:generation3:row17';
const text = 'Тестовая запись · 42 🌌';
const raw = env => Buffer.from(env.ASTRA_DATA_KEY, 'hex');
const aad = row => Buffer.from('astra:field:enc1\0' + row, 'utf8');
const unpack = value => Buffer.from(value.slice(5), 'base64url');
const pack = bytes => 'enc1.' + bytes.toString('base64url');
const denied = promise => assert.rejects(promise, e => {
  assert.equal(e.name, 'Error');
  assert.equal(e.message, 'DATA_VAULT_UNAVAILABLE');
  assert.equal(e.cause, undefined);
  assert.deepEqual(Object.keys(e), []);
  return true;
});

test('v1 preserves UTF-8 text, empty strings, leading BOM and fields above JS spread limits', async () => {
  const env = fresh();
  for (const plain of ['', text, '\ufeffначало\0\r\nконец', 'e\u0301', 'enc1.plain', text.repeat(4500)]) {
    const sealed = await sealField(env, context, plain);
    assert.match(sealed, /^enc1\.[A-Za-z0-9_-]+$/);
    assert.equal(unpack(sealed).length, 12 + Buffer.byteLength(plain) + 16);
    assert.equal(await openField(env, context, sealed), plain);
  }
});

test('concurrent seals of one value use independent 96-bit IVs', async () => {
  const env = fresh();
  const packets = await Promise.all(Array.from({length: 32}, () => sealField(env, context, text)));
  const ivs = packets.map(s => unpack(s).subarray(0, 12).toString('hex'));
  assert.equal(new Set(ivs).size, packets.length);
  for (const s of packets) assert.equal(await openField(env, context, s), text);
});

test('v1 interoperates with independent Node AES-256-GCM encoding in both directions', async () => {
  const env = fresh(), row = 'результаты:описание:🌌:1';
  const bytes = unpack(await sealField(env, row, text));
  const decrypt = createDecipheriv('aes-256-gcm', raw(env), bytes.subarray(0, 12));
  decrypt.setAAD(aad(row));
  decrypt.setAuthTag(bytes.subarray(-16));
  const plain = Buffer.concat([decrypt.update(bytes.subarray(12, -16)), decrypt.final()]);
  assert.equal(plain.toString('utf8'), text);

  function encode(value) {
    const iv = randomBytes(12);
    const encrypt = createCipheriv('aes-256-gcm', raw(env), iv);
    encrypt.setAAD(aad(row));
    return pack(Buffer.concat([iv, encrypt.update(value), encrypt.final(), encrypt.getAuthTag()]));
  }
  assert.equal(await openField(env, row, encode(Buffer.from(text))), text);
  await denied(openField(env, row, encode(Buffer.from([0xc0, 0x80]))));
});

test('field binding rejects a different table, field, owner, generation, row or data key', async () => {
  const env = fresh();
  const sealed = await sealField(env, context, text);
  for (const other of ['drafts:body:owner12:generation3:row17', 'results:name:owner12:generation3:row17',
    'results:body:owner13:generation3:row17', 'results:body:owner12:generation4:row17',
    'results:body:owner12:generation3:row18', context + '\0']) {
    await denied(openField(env, other, sealed));
  }
  await denied(openField(fresh(), context, sealed));
  assert.equal(await openField(env, context, sealed), text);
});

test('only canonical authenticated v1 packets are accepted, never plaintext', async () => {
  const env = fresh();
  const sealed = await sealField(env, context, text);
  for (const i of [0, 11, 12, unpack(sealed).length - 1]) {
    const bytes = unpack(sealed);
    bytes[i] ^= 1;
    await denied(openField(env, context, pack(bytes)));
  }
  for (const invalid of [text, '', null, {}, 123, 'enc1.', 'enc1.A', 'enc1.abcd', 'enc2.' + sealed.slice(5),
    sealed.slice(0, -1), sealed + '=', sealed + '\n', ' ' + sealed, sealed + '+', sealed + '/']) {
    await denied(openField(env, context, invalid));
  }
  const empty = await sealField(env, context, '');
  const alphabet = 'ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789-_';
  const paddedAlias = empty.slice(0, -1) + alphabet[alphabet.indexOf(empty.at(-1)) + 1];
  assert.deepEqual(unpack(paddedAlias), unpack(empty));
  await denied(openField(env, context, paddedAlias));
});

test('absent or invalid data key never falls back to other credentials', async () => {
  const env = fresh(), sealed = await sealField(env, context, text);
  for (const invalid of [undefined, null, 123, '', 'a'.repeat(63), 'a'.repeat(65), 'A'.repeat(64),
    'g'.repeat(64), env.ASTRA_DATA_KEY + '\n', raw(env)]) {
    const other = {ASTRA_DATA_KEY: invalid, ASTRA_RESULT_KEY: env.ASTRA_DATA_KEY,
      ASTRA_BONUS_FENCE_KEY: env.ASTRA_DATA_KEY, ASTRA_BOT_TOKEN: env.ASTRA_DATA_KEY};
    await denied(dataPin(other));
    await denied(sealField(other, context, text));
    await denied(openField(other, context, sealed));
  }
  await denied(dataPin(undefined));
  await denied(dataPin({get ASTRA_DATA_KEY() {throw Error('sensitive fixture');}}));
});

test('invalid contexts and values cannot be silently coerced or normalized', async () => {
  const env = fresh(), sealed = await sealField(env, context, text);
  for (const invalid of [null, undefined, false, {}, 1, '\ud800', '\udfff']) {
    await denied(sealField(env, invalid, text));
    await denied(openField(env, invalid, sealed));
    await denied(sealField(env, context, invalid));
  }
  await denied(sealField(env, '', text));
  await denied(openField(env, '', sealed));
});

test('pin is domain separated and immediately reflects key changes in the same environment', async () => {
  const env = fresh(), old = env.ASTRA_DATA_KEY;
  const pin = await dataPin(env), sealed = await sealField(env, context, text);
  assert.match(pin, /^[a-f0-9]{64}$/);
  assert.equal(pin, createHash('sha256').update('astra:data-key-pin:v1\0').update(raw(env)).digest('hex'));
  assert.equal(await dataPin({...env, ASTRA_RESULT_KEY: key()}), pin);
  env.ASTRA_DATA_KEY = key();
  assert.notEqual(await dataPin(env), pin);
  await denied(openField(env, context, sealed));
  env.ASTRA_DATA_KEY = old;
  assert.equal(await dataPin(env), pin);
  assert.equal(await openField(env, context, sealed), text);
});
