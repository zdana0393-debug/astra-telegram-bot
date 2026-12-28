// enc1.<base64url(12-byte IV || ciphertext || 16-byte GCM tag)>.
// Supply a stable context identifying the table, column and owning row.
const utf8 = new TextEncoder();
const version = 'enc1.';
const ivSize = 12;
const tagSize = 16;

async function withKey(env, operation) {
  let raw;
  try {
    const hex = env?.ASTRA_DATA_KEY;
    if (typeof hex !== 'string' || !/^[0-9a-f]{64}$/.test(hex)) throw Error();
    raw = new Uint8Array(32);
    for (let i = 0; i < raw.length; i++) raw[i] = parseInt(hex.slice(2*i, 2*i+2), 16);
    return await operation(raw);
  } catch {
    // Do not disclose whether the key, envelope or row binding failed.
    throw Error('DATA_VAULT_UNAVAILABLE');
  } finally {
    raw?.fill(0);
  }
}

function validText(value) {
  // TextEncoder silently replaces lone surrogates, which could alias two contexts.
  return typeof value === 'string' && !/[\ud800-\udfff]/u.test(value);
}

function algorithm(iv, context) {
  if (!validText(context) || context.length === 0) throw Error();
  const additionalData = utf8.encode('astra:field:enc1\0' + context);
  return { name: 'AES-GCM', iv, additionalData, tagLength: tagSize * 8 };
}

function base64url(bytes) {
  let binary = '';
  for (let i = 0; i < bytes.length; i += 8192) {
    binary += String.fromCharCode(...bytes.subarray(i, i + 8192));
  }
  return btoa(binary).replace(/\+/g, '-').replace(/\//g, '_').replace(/=+$/, '');
}

function unpack(value) {
  if (typeof value !== 'string' || !value.startsWith(version)) throw Error();
  const text = value.slice(version.length);
  if (!/^[A-Za-z0-9_-]+$/.test(text) || text.length % 4 === 1) throw Error();
  const padded = text.replace(/-/g, '+').replace(/_/g, '/') + '='.repeat((4 - text.length % 4) % 4);
  const bytes = Uint8Array.from(atob(padded), char => char.charCodeAt(0));
  // Reject non-canonical trailing bits even if atob would decode the same bytes.
  if (bytes.length < ivSize + tagSize || base64url(bytes) !== text) throw Error();
  return bytes;
}

export async function sealField(env, context, value) {
  return withKey(env, async raw => {
    if (!validText(value)) throw Error();
    const iv = crypto.getRandomValues(new Uint8Array(ivSize));
    const params = algorithm(iv, context);
    const key = await crypto.subtle.importKey('raw', raw, 'AES-GCM', false, ['encrypt']);
    const plain = utf8.encode(value);
    try {
      const ciphertext = await crypto.subtle.encrypt(params, key, plain);
      const bytes = new Uint8Array(ivSize + ciphertext.byteLength);
      bytes.set(iv);
      bytes.set(new Uint8Array(ciphertext), ivSize);
      return version + base64url(bytes);
    } finally {
      plain.fill(0);
    }
  });
}

export async function openField(env, context, value) {
  return withKey(env, async raw => {
    const bytes = unpack(value);
    const params = algorithm(bytes.subarray(0, ivSize), context);
    const key = await crypto.subtle.importKey('raw', raw, 'AES-GCM', false, ['decrypt']);
    const plain = new Uint8Array(await crypto.subtle.decrypt(params, key, bytes.subarray(ivSize)));
    try {
      // A leading U+FEFF belongs to the stored string, just like any other code point.
      return new TextDecoder('utf-8', {fatal: true, ignoreBOM: true}).decode(plain);
    } finally {
      plain.fill(0);
    }
  });
}

// A domain-separated fingerprint for a uniformly random 256-bit data key.
// Never use the public pin itself to derive an encryption key.
export async function dataPin(env) {
  return withKey(env, async raw => {
    const prefix = utf8.encode('astra:data-key-pin:v1\0');
    const material = new Uint8Array(prefix.length + raw.length);
    material.set(prefix);
    material.set(raw, prefix.length);
    try {
      const digest = await crypto.subtle.digest('SHA-256', material);
      return Array.from(new Uint8Array(digest), b => b.toString(16).padStart(2, '0')).join('');
    } finally {
      material.fill(0);
    }
  });
}
