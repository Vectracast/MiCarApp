import { createHash } from 'node:crypto';

const secretKey = /signature|caller|secret|psk|password|authorization|sessionid|token|private.?data/i;
const identityKey = /^(did|uid|vin|deviceid|dev_id|name|username|account|identity|ip|host|addresses)$/i;
export function sanitize(value, { anonymous = false, identifiers = new Set() } = {}, depth = 0) {
  if (depth > 40) return '[深度限制]';
  if (typeof value === 'string') {
    try {
      if (/^\s*[\[{]/.test(value)) return JSON.stringify(sanitize(JSON.parse(value), { anonymous, identifiers }, depth + 1));
    } catch { /* Keep non-JSON text. */ }
    if (anonymous) for (const id of identifiers) if (id.length >= 4) value = value.replaceAll(id, pseudonym(id));
    return value.length > 24000 ? value.slice(0, 24000) + '…[已截断]' : value;
  }
  if (!value || typeof value !== 'object') return value;
  if (Buffer.isBuffer(value) || value instanceof Uint8Array) return { bytes: value.length, sha256: createHash('sha256').update(value).digest('hex') };
  if (Array.isArray(value)) return value.map(v => sanitize(v, { anonymous, identifiers }, depth + 1));
  return Object.fromEntries(Object.entries(value).map(([key, child]) => [anonymous && identifiers.has(key) ? pseudonym(key) : key, secretKey.test(key) ? '[已隐藏]' : anonymous && identityKey.test(key) ?
    (Array.isArray(child) ? child.map(v => pseudonym(String(v))) : pseudonym(String(child))) : sanitize(child, { anonymous, identifiers }, depth + 1)]));
}
function pseudonym(value) { return 'anon-' + createHash('sha256').update(value).digest('hex').slice(0, 12); }
