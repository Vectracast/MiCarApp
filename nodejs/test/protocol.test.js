import test from 'node:test';
import assert from 'node:assert/strict';
import { EventEmitter, once } from 'node:events';
import tls from 'node:tls';
import { execFileSync } from 'node:child_process';
import { mkdtempSync, readFileSync, rmSync } from 'node:fs';
import { tmpdir } from 'node:os';
import { join } from 'node:path';
import { deflateRawSync } from 'node:zlib';
import * as api from '../src/index.js';

const T = api.ProxyType;
test('AUTH golden bytes match schema field tags and proto3 zero omission', () => {
  const message = { id: 1, type: 1, version: 20, caller: 'p', auth: { signature: 's' } };
  assert.equal(api.encodeProxy(message).toString('hex'), '08011001181422017042030a0173');
  assert.equal(api.frame(api.encodeProxy(message)).toString('hex'), '0e08011001181422017042030a0173');
});

test('varint TCP decoder handles byte-at-a-time headers, bodies and coalesced frames', () => {
  const bodies = [Buffer.alloc(0), Buffer.alloc(300, 0xa5), api.encodeProxy({ type: T.HEART_BEAT })];
  const wire = Buffer.concat(bodies.map(b => api.frame(b))), parser = new api.FrameDecoder();
  const actual = [];
  for (const byte of wire) actual.push(...parser.push(Buffer.from([byte])));
  parser.finish(); assert.deepEqual(actual, bodies);
  assert.deepEqual(new api.FrameDecoder().push(wire), bodies);
});
test('varint rejects malformed, oversized and truncated frames', () => {
  assert.throws(() => new api.FrameDecoder().push(Buffer.from('ffffffff10', 'hex')), /varint/);
  assert.throws(() => new api.FrameDecoder(10).push(Buffer.from([11])), /large/);
  const parser = new api.FrameDecoder(); parser.push(Buffer.from([3, 1]));
  assert.throws(() => parser.finish(), /Truncated/);
});
test('oneof bytes, negative codes and 64-bit integer precision are preserved', () => {
  const name = 'com.xiaomi.mis.proxy_device.GetMisDataRsp';
  const data = api.decode(name, api.encode(name, { code: -4102, longKey: '9007199254740993', data: Buffer.from('abc') }));
  assert.equal(data.code, -4102); assert.equal(data.longKey, '9007199254740993');
  assert.equal(data.key, 'longKey'); assert.equal(data.data.toString(), 'abc');
});
test('recovered MIP schema golden tags include numeric value oneof', () => {
  const name = 'recovered.mis.MipSpecProto.MipSpec.GetPropertyRsp';
  const type = api.root.lookupType(name);
  const field = type.fields.intVal;
  assert.equal(field.id, 8);
  assert.equal(api.encode(name, { intVal: 23 }).toString('hex'), '4017');
  assert.equal(api.decode(name, Buffer.from('4017', 'hex')).intVal, 23);
});
test('all extracted and reconstructed message descriptors encode/decode default instances', () => {
  let count = 0;
  const visit = node => {
    if (node.fieldsArray) { api.decode(node.fullName, api.encode(node.fullName, {})); count++; }
    for (const child of node.nestedArray ?? []) visit(child);
  };
  visit(api.root); assert.equal(count, 343);
});
test('Spec builders reproduce V3 shapes and preserve false/zero/binary', () => {
  assert.deepEqual(api.spec.get(8, 'd', ['13.9.1']), { id: 8, method: 'get_properties_v3', params: [{ did: 'd', iid: '13.9.1' }] });
  assert.deepEqual(api.spec.action(2, 'd', '15.4.1', ['{}']).params.in, [{ value: '{}' }]);
  assert.deepEqual(api.spec.set(3, 'd', [{ iid: '1.2.3', value: false }, { iid: '1.2.4', value: 0 }, { iid: '1.2.5', value: Buffer.from('x') }]).params.map(p => p.value), [false, 0, 'eA==']);
  assert.deepEqual(api.spec.subscribe(4, 'd').params.iid, ['255.255.255']);
  assert.equal(api.specV2.get(1, 'd', 2, 3).topic, 'local/appMsg/get');
  assert.equal(api.specV2.set(1, 'd', []).spec_v2.params.RPC.method, 'set_properties');
  assert.throws(() => api.spec.get(1, 'd', ['bad']), /IID/);
});

// Minimal deterministic ZIP fixture. Exercises real raw-deflate, CRC and sizes.
function zipFirst(bytes) {
  const compressed = deflateRawSync(bytes), name = Buffer.from('ddf.json'), local = Buffer.alloc(30), central = Buffer.alloc(46), end = Buffer.alloc(22);
  local.writeUInt32LE(0x04034b50); local.writeUInt16LE(20, 4); local.writeUInt16LE(8, 8);
  local.writeUInt32LE(api.crc32(bytes), 14); local.writeUInt32LE(compressed.length, 18); local.writeUInt32LE(bytes.length, 22); local.writeUInt16LE(name.length, 26);
  central.writeUInt32LE(0x02014b50); central.writeUInt16LE(20, 4); central.writeUInt16LE(20, 6); central.writeUInt16LE(8, 10);
  central.writeUInt32LE(api.crc32(bytes), 16); central.writeUInt32LE(compressed.length, 20); central.writeUInt32LE(bytes.length, 24); central.writeUInt16LE(name.length, 28);
  end.writeUInt32LE(0x06054b50); end.writeUInt16LE(1, 8); end.writeUInt16LE(1, 10);
  end.writeUInt32LE(central.length + name.length, 12); end.writeUInt32LE(local.length + name.length + compressed.length, 16);
  return Buffer.concat([local, name, compressed, central, name, end]);
}
test('DDF unpacks ZIP first entry, validates JSON, MD5 and size limit', async () => {
  const bytes = Buffer.from('{"modules":[{"iid":1}]}'), zip = zipFirst(bytes);
  const document = await api.unpackDdf(zip, { expectedMd5: api.ddfMd5(bytes) });
  assert.deepEqual(document.bytes, bytes); assert.equal(api.indexDdf(document.json)[0].path, '/modules/0');
  await assert.rejects(api.unpackDdf(zip, { expectedMd5: 'bad' }), /MD5/);
  await assert.rejects(api.unpackDdf(zip, { maxSize: 2 }), /large/);
  await assert.rejects(api.unpackDdf(Buffer.from('not a ZIP')));
});
test('Nearby BLE header/length/CRC golden and fragment reassembly', () => {
  assert.equal(api.crc32(Buffer.from('123456789')), 0xcbf43926);
  const chunks = api.splitNearby(Buffer.from('123456789'), 10);
  assert.equal(chunks[0].toString('hex'), 'ffddffddffdd000d3132');
  const parser = new api.NearbyAssembler(); let result;
  for (const chunk of chunks) result = parser.feed(chunk);
  assert.equal(result.toString(), '123456789');
  const broken = Buffer.concat(api.splitNearby(Buffer.from('test'))); broken[8] ^= 1;
  assert.throws(() => new api.NearbyAssembler().feed(broken), /CRC/);
});
test('Nearby EC auth validates signature and MIS identity; derived keys agree', () => {
  const a = api.generateNearbyKeyPair(), b = api.generateNearbyKeyPair();
  const secretA = api.nearbySharedSecret(a.privateKey, api.nearbyPublicKey(b.publicKey));
  const secretB = api.nearbySharedSecret(b.privateKey, api.nearbyPublicKey(a.publicKey));
  assert.deepEqual(secretA, secretB);
  const auth = api.buildNearbyAuth({ ...a, misId: 'owned-test-id', did: 'test-device', timestamp: 1 });
  assert.equal(api.verifyNearbyAuth(auth, 'owned-test-id'), true);
  assert.equal(api.verifyNearbyAuth(auth, 'wrong-id'), false);
  const derived = api.deriveNearbyKey(secretA, auth.na, Buffer.alloc(16));
  assert.equal(derived.length, 16); assert.equal(api.compareCode(secretA, auth.na, Buffer.alloc(16)).length, 6);
});
test('AES-GCM uses IV||ciphertext||tag and rejects tampering (NIST zero vector)', () => {
  const key = Buffer.alloc(16), iv = Buffer.alloc(12);
  const wire = api.encryptNearby(Buffer.alloc(16), key, iv);
  assert.equal(wire.subarray(12).toString('hex'), '0388dace60b6a392f328c2b971b2fe78ab6e47d42cec13bdf53a67b21257bddf');
  assert.deepEqual(api.decryptNearby(wire, key), Buffer.alloc(16));
  wire[15] ^= 1; assert.throws(() => api.decryptNearby(wire, key));
});
test('Cast encrypted packet carries control protobuf and exact outer length', () => {
  const key = Buffer.alloc(32, 3), packet = { type: 'TYPE_HANDSHAKE', handshake: { clientId: 'test', clientProtocolVersion: 1 } };
  const wire = api.encodeCastControl(packet, key, { sequence: 9, iv: Buffer.alloc(12) });
  assert.equal(wire.readUInt32BE(0), 1835627313); assert.equal(wire.readUInt32BE(4), wire.length - 8);
  assert.equal(api.decodeCastControl(wire, key).handshake.clientId, 'test');
  wire[wire.length - 1] ^= 1; assert.throws(() => api.decodeCastPacket(wire, key));
});
test('TimeSync checksum padding and UDP probe fields', () => {
  assert.equal(api.fnv1a64(Buffer.from('hello')), 0xa430d84680aabd0bn);
  const wire = api.encodeTimeSync({ nonce: 123n, t1: 999n, w1: 1000n });
  assert.equal(wire.length, 72); assert.equal(wire.subarray(68).toString('hex'), '00000000');
  assert.equal(api.decodeTimeSync(wire).checksumValid, true);
  wire[10] ^= 1; assert.equal(api.decodeTimeSync(wire).checksumValid, false);
  assert.deepEqual(api.decodeUdpProbe(api.encodeUdpProbe({ type: 1, nonce: 55n })), { type: 1, nonce: 55n, reserved: 0n });
});
test('Sentry envelope, layout order, resolution and key length', () => {
  const message = api.sentryMessage('stream.open.request', api.sentryOpen(['front', 'back', 'left', 'right']), { senderDeviceId: 'a', receiverDeviceId: 'b', timestamp: 42 });
  assert.equal(message.version, '1.0'); assert.equal(message.timestamp, 42);
  assert.deepEqual(message.payload.layout.streams[2].position, { x: 0, y: 0.5, width: 0.5, height: 0.5 });
  assert.equal(api.decodeSentryPsk(Buffer.alloc(32).toString('base64')).length, 32);
  assert.throws(() => api.decodeSentryPsk('AA=='), /32/);
});
test('AOT registry named properties and AICR parameter envelope', () => {
  assert.equal(Object.keys(api.capabilities).length, 253);
  const read = api.getNamed(10, 'car', ['device_const.PropsConst.temperature', 'device_const.PropsConst.rearACTemperature']);
  assert.deepEqual(read.params.map(p => p.iid), ['7.2.3', '7.2.4']);
  assert.equal(api.setNamed(11, 'car', { 'device_const.PropsConst.temperature': 24 }).params[0].value, 24);
  const action = api.actionNamed(12, 'tv', 'iot_device_const.TVSettingAction.setTvBrightness', [50]);
  assert.equal(action.params.iid, '1.2.2');
  assert.deepEqual(JSON.parse(action.params.in[0].value), { ddfid: '8978435', pair: { brightness_value: 50 } });
  assert.throws(() => api.getNamed(1, 'car', ['device_const.ActionConst.temperature']), /property/);
});
test('DDF hierarchy joins member IIDs while preserving definitions', () => {
  const document = { modules: [{ iid: 7, services: [{ iid: 2,
    properties: [{ iid: 3, name: 'temperature', format: 'float' }], actions: [{ iid: 8, in: [] }] }] }] };
  const entries = api.flattenDdf(document);
  assert.deepEqual(entries.map(e => [e.iid, e.kind]), [['7.2.3', 'property'], ['7.2.8', 'action']]);
  assert.equal(entries[0].definition, document.modules[0].services[0].properties[0]);
});

class FakeSocket extends EventEmitter {
  writes = []; destroyed = false;
  write(bytes) { this.writes.push(bytes); return true; }
  destroy() { this.destroyed = true; queueMicrotask(() => this.emit('close')); }
  getPeerCertificate() { return { raw: Buffer.from('test certificate') }; }
}
async function mockClient(version = 20) {
  const socket = new FakeSocket(), client = new api.ProxyClient({ host: 'test', packageName: 'test.app', signature: 'test-signature', socketFactory: () => socket });
  const connecting = client.connect(); socket.emit('secureConnect');
  socket.emit('data', api.frame(api.encodeProxy({ type: T.AUTH, version, auth: { signature: 'server-caller-token' } })));
  await connecting; return { socket, client };
}
function lastRequest(socket) { return api.decodeProxy(new api.FrameDecoder().push(socket.writes.at(-1))[0]); }
test('AUTH caller token, response correlation, unsolicited reports, close cleanup', async () => {
  const { client, socket } = await mockClient();
  const requested = client.subscribeDevices(), sent = lastRequest(socket);
  assert.equal(sent.caller, 'server-caller-token'); assert.deepEqual(sent.subDev.devType, ['micar.car', 'cariot.cafridge']);
  socket.emit('data', api.frame(api.encodeProxy({ id: sent.id, type: T.SUB_DEV_RSP, subDevRsp: { status: 0 } })));
  await requested;
  const report = once(client, 'report');
  socket.emit('data', api.frame(api.encodeProxy({ type: T.REPORT_SPEC, reportSpec: { spec: '{}' } })));
  assert.deepEqual(await report, ['{}']);
  const pending = client.publishSpec(api.spec.get(1, 'd', ['13.9.1'])); client.close();
  await assert.rejects(pending, /closed/); assert.equal(client.pending.size, 0);
});
test('DDF success uses 200, mismatched DID and legacy versions handled', async () => {
  const { client, socket } = await mockClient();
  const pending = client.syncDdf('d'); const sent = lastRequest(socket);
  socket.emit('data', api.frame(api.encodeProxy({ id: sent.id, type: T.SYNC_DDF_RSP, syncDdfRsp: { did: Buffer.from('d'), code: 200 } })));
  assert.equal((await pending).state, 'cache');
  const wrong = client.syncDdf('d'); const sent2 = lastRequest(socket);
  socket.emit('data', api.frame(api.encodeProxy({ id: sent2.id, type: T.SYNC_DDF_RSP, syncDdfRsp: { did: Buffer.from('other'), code: 200 } })));
  await assert.rejects(wrong, /DID/); client.close();
  const old = await mockClient(19); assert.equal((await old.client.syncDdf('d')).state, 'unsupported'); old.client.close();
});
test('modern and legacy heartbeat timing matches app branches', async () => {
  const { client, socket } = await mockClient(); const start = client.lastRead;
  client.tick(start + 35001); assert.equal(lastRequest(socket).heartBeat.type, 1);
  client.tick(start + 70002); assert.equal(client.state, 'disconnected');
  const old = await mockClient(17); old.client.lastWrite = start;
  old.client.tick(start + 5001); assert.equal(lastRequest(old.socket).heartBeat.type, 0);
  old.client.tick(old.client.lastRead + 6001); assert.equal(old.client.state, 'disconnected');
});
test('request ID allocator wraps without colliding with pending calls', async () => {
  const { client } = await mockClient(); client.nextId = 254; client.pending.set(0, {});
  assert.equal(client.allocateId(), 254); assert.equal(client.allocateId(), 1);
  client.pending.delete(0); client.close();
});
test('old socket events cannot disconnect a reconnected client', async () => {
  const first = await mockClient(), secondSocket = new FakeSocket();
  first.client.close(); first.client.socketFactory = () => secondSocket;
  const connected = first.client.connect();
  secondSocket.emit('secureConnect');
  secondSocket.emit('data', api.frame(api.encodeProxy({ type: T.AUTH, version: 20, auth: { signature: 'new-token' } })));
  await connected;
  first.socket.emit('close'); first.socket.emit('error', new Error('stale'));
  assert.equal(first.client.state, 'ready'); assert.equal(first.client.caller, 'new-token');
  first.client.close();
});
test('certificate pin mismatch rejects before sending AUTH', async () => {
  const socket = new FakeSocket(), client = new api.ProxyClient({ host: 'test', packageName: 'p', signature: 's', serverFingerprint: '00', socketFactory: () => socket });
  const connected = client.connect(); socket.emit('secureConnect');
  await assert.rejects(connected, /pin mismatch/); assert.equal(socket.writes.length, 0);
});
test('TLS 1.2 integration: local server, certificate pin, AUTH and subscription', async t => {
  const temp = mkdtempSync(join(tmpdir(), 'padapp-tls-'));
  t.after(() => rmSync(temp, { recursive: true, force: true }));
  execFileSync('openssl', ['req', '-x509', '-newkey', 'rsa:2048', '-nodes', '-keyout', join(temp, 'key.pem'), '-out', join(temp, 'cert.pem'), '-days', '1', '-subj', '/CN=localhost'], { stdio: 'ignore' });
  const certificate = readFileSync(join(temp, 'cert.pem'));
  const { X509Certificate } = await import('node:crypto');
  const fingerprint = api.certificateFingerprint(new X509Certificate(certificate).raw);
  const sockets = new Set();
  const server = tls.createServer({ key: readFileSync(join(temp, 'key.pem')), cert: certificate, minVersion: 'TLSv1.2', maxVersion: 'TLSv1.2' }, socket => {
    sockets.add(socket); socket.on('close', () => sockets.delete(socket));
    const parser = new api.FrameDecoder();
    socket.on('data', chunk => {
      for (const body of parser.push(chunk)) {
        const request = api.decodeProxy(body);
        const response = request.type === T.AUTH ? { id: request.id, type: T.AUTH, version: 20, auth: { signature: 'tls-token' } }
          : { id: request.id, type: T.SUB_DEV_RSP, subDevRsp: { status: 0 } };
        socket.write(api.frame(api.encodeProxy(response)));
      }
    });
  });
  t.after(() => { for (const socket of sockets) socket.destroy(); server.close(); });
  server.listen(0, '127.0.0.1'); await once(server, 'listening');
  const client = new api.ProxyClient({ host: '127.0.0.1', port: server.address().port, packageName: 'test.app', signature: 'test-signature', serverFingerprint: fingerprint });
  t.after(() => client.close());
  await client.connect(); await client.subscribeDevices();
  assert.equal(client.caller, 'tls-token'); assert.equal(client.socket.getProtocol(), 'TLSv1.2');
});
