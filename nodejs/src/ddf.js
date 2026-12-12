import yauzl from 'yauzl';
import { createHash } from 'node:crypto';

export const ddfMd5 = bytes => createHash('md5').update(bytes).digest('hex');

// Matches DdfFileUtils: first ZIP entry, no extraction to disk.
export function unpackDdf(zipBytes, { maxSize = 16 * 1024 * 1024, expectedMd5 } = {}) {
  return new Promise((resolve, reject) => {
    yauzl.fromBuffer(zipBytes, { lazyEntries: true, validateEntrySizes: true }, (error, zip) => {
      if (error) return reject(error);
      let settled = false;
      const fail = error => { if (!settled) { settled = true; zip.close(); reject(error); } };
      zip.on('error', fail);
      zip.on('end', () => { if (!settled) fail(new Error('DDF ZIP has no entry')); });
      zip.once('entry', entry => {
        if (entry.uncompressedSize > maxSize) return fail(new RangeError('DDF too large'));
        zip.openReadStream(entry, (error, stream) => {
          if (error) return fail(error);
          const chunks = []; let size = 0;
          stream.on('error', fail);
          stream.on('data', chunk => {
            size += chunk.length;
            if (size > maxSize) { stream.destroy(new RangeError('DDF too large')); return; }
            chunks.push(chunk);
          });
          stream.on('end', () => {
            if (settled) return;
            try {
              const bytes = Buffer.concat(chunks);
              const md5 = ddfMd5(bytes);
              if (expectedMd5 && expectedMd5.toLowerCase() !== md5) throw new Error('DDF MD5 mismatch');
              const json = JSON.parse(bytes.toString('utf8'));
              settled = true; zip.close(); resolve({ bytes, json, md5, entryName: entry.fileName });
            } catch (error) { fail(error); }
          });
        });
      });
      zip.readEntry();
    });
  });
}

// A structural index, not a guessed model-specific DDF schema.
export function indexDdf(json) {
  const result = [];
  const visit = (node, path) => {
    if (!node || typeof node !== 'object') return;
    if (!Array.isArray(node) && (Object.hasOwn(node, 'iid') || Object.hasOwn(node, 'siid') || Object.hasOwn(node, 'miid'))) {
      result.push({ path, definition: node });
    }
    for (const [key, child] of Object.entries(node)) visit(child, `${path}/${key.replaceAll('~', '~0').replaceAll('/', '~1')}`);
  };
  visit(json, '');
  return result;
}

// Structure recovered from Flutter Device/Module/Service codecs.
export function flattenDdf(device) {
  if (!device || typeof device !== 'object' || !Array.isArray(device.modules)) throw new TypeError('Expected a DDF device with modules[]');
  const result = [];
  for (const module of device.modules) {
    for (const service of module.services ?? []) {
      for (const [collection, kind] of [['properties', 'property'], ['actions', 'action'], ['events', 'event']]) {
        for (const definition of service[collection] ?? []) {
          const iid = [module.iid, service.iid, definition.iid].join('.');
          if (!/^\d+\.\d+\.\d+$/.test(iid)) throw new TypeError(`Invalid DDF IID: ${iid}`);
          result.push({ iid, kind, name: definition.name, description: definition.description,
            moduleType: module.type, serviceType: service.type, definition });
        }
      }
    }
  }
  return result;
}
