import { encryptNearby, decryptNearby } from './nearby.js';
import { encode, decode } from './codec.js';

export const CAST_ENCRYPTED_MAGIC = 1835627313;
export const CAST_PLAIN_MAGIC = 1414288945;

export function castBody({ type = 16, streamIndex = 0, flags = 0, sequence = 0,
  totalLength, fragmentIndex, fragmentCount, pts = 0n, businessSequence = 0 }, payload) {
  const fragmented = [3, 4, 5].includes(type), media = type === 6;
  if (![3, 4, 5, 6, 8, 16].includes(type)) throw new Error('Unsupported Cast packet type');
  const header = Buffer.alloc(fragmented ? 34 : media ? 26 : 10);
  header[0] = type; header[1] = streamIndex;
  header.writeUInt32BE(flags >>> 0, 2); header.writeInt32BE(sequence, 6);
  if (fragmented) {
    header.writeInt32BE(totalLength, 10); header.writeInt32BE(fragmentIndex, 14); header.writeInt32BE(fragmentCount, 18);
    header.writeBigInt64BE(BigInt(pts), 22); header.writeInt32BE(businessSequence, 30);
  } else if (media) {
    header.writeInt32BE(totalLength ?? payload.length, 10);
    header.writeBigInt64BE(BigInt(pts), 14); header.writeInt32BE(businessSequence, 22);
  }
  return Buffer.concat([header, payload]);
}
export function parseCastBody(bytes) {
  if (bytes.length < 10) throw new Error('Truncated Cast body');
  const type = bytes[0], fragmented = [3, 4, 5].includes(type), media = type === 6;
  const size = fragmented ? 34 : media ? 26 : 10;
  if (![3, 4, 5, 6, 8, 16].includes(type) || bytes.length < size) throw new Error('Invalid Cast header');
  const info = { type, streamIndex: bytes[1], flags: bytes.readUInt32BE(2), sequence: bytes.readInt32BE(6) };
  if (fragmented || media) info.totalLength = bytes.readInt32BE(10);
  if (fragmented) { info.fragmentIndex = bytes.readInt32BE(14); info.fragmentCount = bytes.readInt32BE(18); }
  if (fragmented || media) {
    info.pts = bytes.readBigInt64BE(fragmented ? 22 : 14);
    info.businessSequence = bytes.readInt32BE(fragmented ? 30 : 22);
  }
  return { ...info, payload: bytes.subarray(size) };
}
export function encodeCastPacket(body, key, iv) {
  if (key.length !== 32) throw new Error('Cast requires a 32-byte negotiated PSK');
  const encrypted = encryptNearby(body, key, iv), header = Buffer.alloc(8);
  header.writeUInt32BE(CAST_ENCRYPTED_MAGIC); header.writeUInt32BE(encrypted.length, 4);
  return Buffer.concat([header, encrypted]);
}
export function decodeCastPacket(bytes, key) {
  if (bytes.length < 8 || bytes.readUInt32BE(4) !== bytes.length - 8) throw new Error('Cast packet length mismatch');
  const magic = bytes.readUInt32BE(0);
  if (magic === CAST_ENCRYPTED_MAGIC) {
    if (key?.length !== 32) throw new Error('Cast requires a 32-byte negotiated PSK');
    return parseCastBody(decryptNearby(bytes.subarray(8), key));
  }
  if (magic === CAST_PLAIN_MAGIC) return parseCastBody(bytes.subarray(8));
  throw new Error('Unknown Cast magic');
}
export const encodeCastControl = (packet, key, options = {}) => encodeCastPacket(
  castBody({ ...options, type: 16 }, encode('control.ControlPacket', packet)), key, options.iv);
export const decodeCastControl = (bytes, key) => {
  const body = decodeCastPacket(bytes, key);
  if (body.type !== 16) throw new Error('Expected Cast control packet');
  return decode('control.ControlPacket', body.payload);
};

// TimeSyncPacket allocates 72 bytes, writes checksum at 60, leaves 68..71 zero.
const timeFields = ['nonce', 't1', 't2', 't3', 'w1', 'w2', 'w3'];
export function fnv1a64(bytes) {
  let hash = 14695981039346656037n;
  for (const b of bytes) hash = BigInt.asUintN(64, (hash ^ BigInt(b)) * 1099511628211n);
  return hash;
}
export function encodeTimeSync(packet) {
  const out = Buffer.alloc(72); out[0] = packet.version ?? 1; out[1] = packet.type ?? 1;
  timeFields.forEach((name, i) => out.writeBigInt64BE(BigInt(packet[name] ?? 0), 4 + i * 8));
  out.writeBigUInt64BE(fnv1a64(out.subarray(0, 64)), 60);
  return out;
}
export function decodeTimeSync(bytes) {
  if (bytes.length !== 72) throw new Error('TimeSync requires 72 bytes');
  const packet = { version: bytes[0], type: bytes[1] };
  timeFields.forEach((name, i) => packet[name] = bytes.readBigInt64BE(4 + i * 8));
  const canonical = encodeTimeSync(packet);
  packet.checksumValid = canonical.readBigUInt64BE(60) === bytes.readBigUInt64BE(60);
  return packet;
}
export function encodeUdpProbe({ type, nonce, reserved = 0n }) {
  const out = Buffer.alloc(24); out.writeUInt32BE(1296651075); out.writeInt32BE(type, 4);
  out.writeBigInt64BE(BigInt(nonce), 8); out.writeBigInt64BE(BigInt(reserved), 16); return out;
}
export function decodeUdpProbe(bytes) {
  if (bytes.length !== 24 || bytes.readUInt32BE(0) !== 1296651075) throw new Error('Invalid Cast UDP probe');
  return { type: bytes.readInt32BE(4), nonce: bytes.readBigInt64BE(8), reserved: bytes.readBigInt64BE(16) };
}
