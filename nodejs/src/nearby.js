import { createHash, createCipheriv, createDecipheriv, hkdfSync,
  generateKeyPairSync, createPublicKey, diffieHellman, sign, verify, randomBytes, timingSafeEqual } from 'node:crypto';

export const nearbyGatt = Object.freeze({
  service: '567aaf01-a678-4664-b92c-40609941b772',
  legacyService: '0000fc46-0000-1000-8000-00805f9b34fb',
  write: '567aaf01-a678-4664-b92c-406099410000',
  notify: '567aaf01-a678-4664-b92c-406099410001',
});
const magic = Buffer.from('ffddffddffdd', 'hex');
export function crc32(bytes) {
  let crc = 0xffffffff;
  for (const b of bytes) { crc ^= b; for (let i = 0; i < 8; i++) crc = (crc >>> 1) ^ ((crc & 1) ? 0xedb88320 : 0); }
  return (crc ^ 0xffffffff) >>> 0;
}

// chunkSize is the GATT characteristic payload size; typically ATT MTU minus 3.
export function splitNearby(payload, chunkSize = 20) {
  if (!Number.isInteger(chunkSize) || chunkSize < 8) throw new RangeError('chunkSize must be >= 8');
  if (payload.length + 4 > 65535) throw new RangeError('Nearby payload too large');
  const crc = Buffer.alloc(4); crc.writeUInt32BE(crc32(payload));
  const data = Buffer.concat([payload, crc]), header = Buffer.alloc(8);
  magic.copy(header); header.writeUInt16BE(data.length, 6);
  const wire = Buffer.concat([header, data]), chunks = [];
  for (let i = 0; i < wire.length; i += chunkSize) chunks.push(wire.subarray(i, i + chunkSize));
  return chunks;
}
export class NearbyAssembler {
  constructor() { this.reset(); }
  reset() { this.data = null; this.received = 0; }
  feed(chunk) {
    try {
      if (!this.data) {
        if (chunk.length < 8 || !chunk.subarray(0, 6).equals(magic)) throw new Error('Invalid Nearby header');
        const size = chunk.readUInt16BE(6);
        if (size < 4) throw new Error('Nearby frame has no CRC');
        this.data = Buffer.allocUnsafe(size); chunk = chunk.subarray(8);
      }
      if (this.received + chunk.length > this.data.length) throw new Error('Nearby frame length overflow');
      chunk.copy(this.data, this.received); this.received += chunk.length;
      if (this.received !== this.data.length) return null;
      const data = this.data, payload = data.subarray(0, -4);
      if (crc32(payload) !== data.readUInt32BE(data.length - 4)) throw new Error('Nearby CRC mismatch');
      this.reset(); return payload;
    } catch (error) { this.reset(); throw error; }
  }
}

const timestampBytes = timestamp => { const out = Buffer.alloc(8); out.writeBigInt64BE(BigInt(timestamp)); return out; };
export const computeMisIdHash = (misId, nonce, timestamp) => createHash('sha256')
  .update(Buffer.concat([Buffer.from(misId, 'utf8'), nonce, timestampBytes(timestamp)])).digest();
export const pairCommitment = (publicKeyDer, nonce) => createHash('sha256').update(publicKeyDer).update(nonce).digest();
export const deriveNearbyKey = (sharedSecret, na, nb, { compare = false } = {}) =>
  Buffer.from(hkdfSync('sha256', sharedSecret, Buffer.from(compare ? 'salt:mis.compare' : 'salt:mis.verify'), Buffer.concat([na, nb]), 16));
export const compareCode = (sharedSecret, na, nb) => deriveNearbyKey(sharedSecret, na, nb, { compare: true }).toString('hex').slice(0, 6);
export const generateNearbyKeyPair = () => generateKeyPairSync('ec', { namedCurve: 'prime256v1' });
export const nearbyPublicKey = publicKey => publicKey.export({ type: 'spki', format: 'der' });
export const nearbySharedSecret = (privateKey, peerPublicKeyDer) => diffieHellman({ privateKey,
  publicKey: createPublicKey({ key: peerPublicKeyDer, type: 'spki', format: 'der' }) });
const authBytes = (nonce, timestamp, did, hash, publicKey) => Buffer.concat([nonce, timestampBytes(timestamp), Buffer.from(did, 'utf8'), hash, publicKey]);

// NewAuthHelper transcript primitives. The BLE workflow/consent UI is not emulated.
export function buildNearbyAuth({ privateKey, publicKey, misId, did, nonce = randomBytes(16), timestamp = Date.now(), response = false }) {
  const key = nearbyPublicKey(publicKey), hash = computeMisIdHash(misId, nonce, timestamp);
  const signature = sign('sha256', authBytes(nonce, timestamp, did, hash, key), privateKey);
  return response ? { nb: nonce, tsB: String(timestamp), didB: did, misIdHashB: hash, pb: key, signB: signature }
    : { na: nonce, tsA: String(timestamp), didA: did, misIdHashA: hash, pa: key, signA: signature };
}
export function verifyNearbyAuth(payload, misId, { response = false } = {}) {
  const nonce = payload[response ? 'nb' : 'na'], timestamp = payload[response ? 'tsB' : 'tsA'];
  const did = payload[response ? 'didB' : 'didA'], hash = payload[response ? 'misIdHashB' : 'misIdHashA'];
  const key = payload[response ? 'pb' : 'pa'], signature = payload[response ? 'signB' : 'signA'];
  const expected = computeMisIdHash(misId, nonce, timestamp);
  if (hash.length !== expected.length || !timingSafeEqual(expected, hash)) return false;
  return verify('sha256', authBytes(nonce, timestamp, did, hash, key), createPublicKey({ key, type: 'spki', format: 'der' }), signature);
}
export function encryptNearby(plaintext, key, iv = randomBytes(12)) {
  if (iv.length !== 12) throw new RangeError('GCM IV must be 12 bytes');
  const cipher = createCipheriv(`aes-${key.length * 8}-gcm`, key, iv);
  return Buffer.concat([iv, cipher.update(plaintext), cipher.final(), cipher.getAuthTag()]);
}
export function decryptNearby(wire, key) {
  if (wire.length < 28) throw new Error('Truncated AES-GCM payload');
  const decipher = createDecipheriv(`aes-${key.length * 8}-gcm`, key, wire.subarray(0, 12));
  decipher.setAuthTag(wire.subarray(-16));
  return Buffer.concat([decipher.update(wire.subarray(12, -16)), decipher.final()]);
}
