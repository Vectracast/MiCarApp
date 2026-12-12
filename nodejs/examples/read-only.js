import { ProxyClient, spec, getNamed } from '../src/index.js';
import { mkdir, writeFile } from 'node:fs/promises';
import { createHash } from 'node:crypto';
import { join } from 'node:path';
import { fileURLToPath } from 'node:url';

const env = process.env;
for (const key of ['CAR_HOST', 'MIS_PACKAGE', 'MIS_SIGNATURE', 'MIS_SERVER_FINGERPRINT']) {
  if (!env[key]) throw new Error(`Set ${key} before connecting`);
}
const client = new ProxyClient({ host: env.CAR_HOST, packageName: env.MIS_PACKAGE,
  signature: env.MIS_SIGNATURE, serverFingerprint: env.MIS_SERVER_FINGERPRINT });
const seen = new Set();
const output = fileURLToPath(new URL('../../captures/ddf/', import.meta.url));
client.on('devices', raw => {
  // Preserve unknown wrappers. The app expects one or more device objects;
  // only consume objects that explicitly contain did and an online status.
  let data;
  try { data = JSON.parse(raw); } catch { console.error('Invalid device JSON'); return; }
  const visit = node => {
    if (!node || typeof node !== 'object') return;
    if (typeof node.did === 'string' && node.did && node.status === 1 && !seen.has(node.did)) {
      seen.add(node.did);
      inspectDevice(node).catch(error => console.error(error.message));
    }
    for (const value of Object.values(node)) visit(value);
  };
  visit(data);
});
async function inspectDevice(device) {
  const ddf = await client.syncDdf(device.did);
  console.log('DDF:', ddf.state);
  if (ddf.state !== 'updated') return;
  const filename = createHash('sha256').update(device.did).digest('hex') + '.json';
  await mkdir(output, { recursive: true });
  await writeFile(join(output, filename), ddf.document.bytes);
  console.log('Saved DDF:', filename);
  // Only explicitly identified car devices; other device types use other IIDs.
  if (!device.model?.startsWith('micar.car')) return;
  await client.publishSpec(spec.subscribe(1, device.did));
  console.log(await client.publishSpec(getNamed(2, device.did, ['device_const.PropsConst.temperature'])));
}
client.on('report', raw => console.log('Spec report:', raw));
client.on('disconnect', error => console.error('Disconnected:', error.message));
process.on('SIGINT', () => { client.close(); process.exitCode = 0; });
try {
  await client.connect();
  await client.subscribeDevices();
} catch (error) {
  console.error(error.message); client.close(); process.exitCode = 1;
}
