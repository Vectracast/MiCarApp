import protobuf from 'protobufjs';
import { readdirSync } from 'node:fs';
import { fileURLToPath } from 'node:url';
import { join } from 'node:path';

export const schemaDir = fileURLToPath(new URL('../../schemas/', import.meta.url));
export const root = new protobuf.Root();
root.loadSync(readdirSync(schemaDir).filter(n => n.endsWith('.proto')).map(n => join(schemaDir, n)));
root.loadSync(join(schemaDir, 'recovered/mis-nano.proto'));
root.resolveAll();
export const ProxyType = root.lookupEnum('com.xiaomi.mis.proxy_device.ProxyCmd.Type').values;

// JS field names use protobufjs's default camelCase; bytes stay Buffer.
export function encode(typeName, object) {
  const type = root.lookupType(typeName);
  const message = type.fromObject(object);
  const error = type.verify(message);
  if (error) throw new TypeError(`${typeName}: ${error}`);
  return Buffer.from(type.encode(message).finish());
}

export function decode(typeName, bytes, { json = false } = {}) {
  const type = root.lookupType(typeName);
  return type.toObject(type.decode(bytes), {
    longs: String, enums: json ? String : Number, bytes: json ? String : Buffer,
    defaults: true, oneofs: true,
  });
}

export const proxyName = 'com.xiaomi.mis.proxy_device.ProxyCmd';
export const encodeProxy = object => encode(proxyName, object);
export const decodeProxy = bytes => decode(proxyName, bytes);

export function frame(payload, maxSize = 16 * 1024 * 1024) {
  if (payload.length > maxSize) throw new RangeError('Frame exceeds configured limit');
  let n = payload.length;
  const prefix = [];
  do {
    const low = n % 128;
    n = Math.floor(n / 128);
    prefix.push(low | (n ? 128 : 0));
  } while (n);
  return Buffer.concat([Buffer.from(prefix), payload]);
}

// Incremental varint32 decoder: accepts any TCP chunk boundaries and batches.
// Allocates a payload only after checking its declared size.
export class FrameDecoder {
  constructor(maxSize = 16 * 1024 * 1024) { this.maxSize = maxSize; this.reset(); }
  reset() { this.length = 0; this.shift = 0; this.body = null; this.offset = 0; }
  push(chunk) {
    const frames = [];
    let i = 0;
    while (i < chunk.length) {
      if (this.body === null) {
        const b = chunk[i++];
        if (this.shift === 28 && (b & 0xf0)) { this.reset(); throw new Error('Invalid varint32 length'); }
        this.length += (b & 127) * 2 ** this.shift;
        if (b & 128) { this.shift += 7; continue; }
        if (this.length > this.maxSize) { this.reset(); throw new RangeError('Frame too large'); }
        if (this.length === 0) { frames.push(Buffer.alloc(0)); this.reset(); continue; }
        this.body = Buffer.allocUnsafe(this.length);
      }
      const count = Math.min(this.body.length - this.offset, chunk.length - i);
      chunk.copy(this.body, this.offset, i, i + count);
      i += count; this.offset += count;
      if (this.offset === this.body.length) { frames.push(this.body); this.reset(); }
    }
    return frames;
  }
  finish() {
    if (this.body !== null || this.shift !== 0) throw new Error('Truncated frame at end of stream');
  }
}
