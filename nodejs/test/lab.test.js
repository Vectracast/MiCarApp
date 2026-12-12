import test from 'node:test';
import assert from 'node:assert/strict';
import { mkdtemp, rm, access } from 'node:fs/promises';
import { tmpdir } from 'node:os';
import { join } from 'node:path';
import { startLab, probeTls } from '../lab/server.js';
import { mockDid } from '../lab/mock.js';
import { sanitize } from '../lab/redact.js';
import { LabSession } from '../lab/session.js';

test('local lab HTTP and real TLS mock vehicle workflow', async t => {
  const temp = await mkdtemp(join(tmpdir(), 'protocol-lab-test-'));
  const app = await startLab({ port: 0, capturesDir: temp, discovery: async () => [{ addresses: ['192.168.1.2'], proxyPort: 46666 }] });
  t.after(async () => { await app.close(); await rm(temp, { recursive: true, force: true }); });
  const bootstrap = await (await fetch(app.url + '/api/bootstrap')).json();
  const request = async (path, body, extraHeaders = {}) => {
    const response = await fetch(app.url + '/api/' + path, { method: body === undefined ? 'GET' : 'POST', headers: { 'X-Lab-Token': bootstrap.token, ...(body === undefined ? {} : { 'Content-Type': 'application/json' }), ...extraHeaders }, ...(body === undefined ? {} : { body: JSON.stringify(body) }) });
    return { status: response.status, data: await response.json() };
  };
  await t.test('serves local UI and rejects cross-origin/missing-token requests', async () => {
    const page = await fetch(app.url); assert.equal(page.status, 200); assert.match(await page.text(), /协议验证台/);
    assert.match(page.headers.get('content-security-policy'), /frame-ancestors 'none'/);
    assert.equal(bootstrap.capabilities.length, 253);
    assert.equal((await fetch(app.url + '/api/state')).status, 403);
    assert.equal((await request('disconnect', {}, { Origin: 'https://another-origin.test' })).status, 403);
    assert.equal((await request('read', { did: mockDid, iids: ['7.2.3'] })).status, 409);
  });
  await t.test('connects to mock using actual TLS/AUTH and receives model-based device identity', async () => {
    const result = await request('connect', { mode: 'demo', autoScan: false });
    assert.equal(result.status, 200); assert.equal(result.data.connection, 'ready');
    assert.equal(result.data.mode, 'demo'); assert.equal(result.data.version, 20);
    // Device notifications are asynchronous and need not precede SUB_DEV_RSP.
    for (let i = 0; i < 20 && !app.session.devices.size; i++) await new Promise(resolve => setTimeout(resolve, 10));
    const devices = (await request('state')).data.devices;
    assert.equal(devices[0].did, mockDid); assert.equal(devices[0].deviceType, 'carDevice');
    assert.equal(result.data.writeEnabled, false);
    assert.ok(result.data.records.some(r => r.direction === 'out' && r.label === 'AUTH'));
    assert.equal(JSON.stringify(result.data).includes('local-demo-caller'), false);
    assert.equal(JSON.stringify(result.data).includes('demo-signature'), false);
  });
  await t.test('TLS probe reads certificate without the application handshake', async () => {
    const result = await probeTls(app.session.mock.options);
    assert.equal(result.protocol, 'TLSv1.2'); assert.equal(result.fingerprint, app.session.mock.options.serverFingerprint);
  });
  await t.test('downloads ZIP DDF, flattens definitions, persists cache and handles empty cache response', async () => {
    const result = await request('sync-ddf', { did: mockDid });
    assert.equal(result.data.state, 'updated'); assert.equal(result.data.count, 6);
    await access(app.session.cachePath(mockDid));
    const cached = await request('sync-ddf', { did: mockDid });
    assert.equal(cached.data.state, 'cache'); assert.equal(cached.data.readable, true);
    const doc = await request('ddf?did=' + mockDid); assert.equal(doc.data.modules[0].iid, 7);
  });
  await t.test('read result and property subscription populate observations', async () => {
    const result = await request('read', { did: mockDid, iids: ['7.2.3'] });
    assert.equal(result.data.business, 'success'); assert.equal(result.data.message.result[0].value, 24);
    const subscribed = await request('subscribe', { did: mockDid, iids: ['7.4.1'] });
    assert.equal(subscribed.status, 200);
    await new Promise(resolve => setTimeout(resolve, 30));
    const state = (await request('state')).data;
    assert.equal(state.values[mockDid]['7.4.1'].value, 3);
    assert.equal(state.values[mockDid]['7.4.1'].source, 'report');
  });
  await t.test('write gate is enforced by server and DDF read-only access is respected', async () => {
    const input = { operation: 'set', did: mockDid, iid: '7.2.3', value: 25 };
    assert.equal((await request('preview', input)).status, 403);
    await request('write-mode', { enabled: true });
    assert.equal((await request('preview', { ...input, iid: '7.2.1' })).status, 400);
    const preview = (await request('preview', input)).data;
    assert.equal(preview.command.params[0].value, 25);
    assert.equal((await request('state')).data.values[mockDid]['7.2.3'].value, 24);
    const result = await request('execute', { token: preview.token });
    assert.equal(result.data.business, 'success');
    assert.equal((await request('execute', { token: preview.token })).status, 409);
    const read = await request('read', { did: mockDid, iids: ['7.2.3'] }); assert.equal(read.data.message.result[0].value, 25);
  });
  await t.test('invalid values return car-side errors without optimistic state changes', async () => {
    const preview = (await request('preview', { operation: 'set', did: mockDid, iid: '7.2.3', value: 200 })).data;
    const result = await request('execute', { token: preview.token });
    assert.equal(result.data.business, 'error'); assert.equal(result.data.message.result[0].code, -4013);
    assert.equal((await request('state')).data.values[mockDid]['7.2.3'].value, 25);
    const action = (await request('preview', { operation: 'action', did: mockDid, iid: '7.2.8', inputs: [26] })).data;
    assert.equal((await request('execute', { token: action.token })).data.business, 'success');
  });
  await t.test('malformed input and unknown command types never reach publishSpec', async () => {
    const before = app.session.records.filter(r => r.direction === 'out').length;
    assert.equal((await request('preview', { operation: 'delete_all', did: mockDid })).status, 400);
    assert.equal((await request('read', { did: mockDid, iids: ['not-iid'] })).status, 400);
    assert.equal(app.session.records.filter(r => r.direction === 'out').length, before);
  });
  await t.test('anonymous export removes identities even in dictionary keys and nested JSON strings', async () => {
    const report = await request('export'), serialized = JSON.stringify(report.data);
    assert.equal(serialized.includes(mockDid), false); assert.equal(serialized.includes('127.0.0.1'), false);
    assert.equal(serialized.includes('local-demo-caller'), false); assert.equal(serialized.includes('demo-signature'), false);
    assert.match(serialized, /anon-/); assert.ok(report.data.ddfDocuments);
  });
  await t.test('disconnect invalidates all previews and disables writes', async () => {
    const preview = (await request('preview', { operation: 'set', did: mockDid, iid: '7.2.3', value: 27 })).data;
    await request('disconnect', {});
    assert.equal((await request('state')).data.writeEnabled, false);
    assert.equal((await request('execute', { token: preview.token })).status, 409);
  });
});

test('log sanitizer redacts secrets inside Spec JSON without destroying scalar observations', () => {
  const raw = { auth: { signature: 'private' }, spec: JSON.stringify({ params: { token: 'private', did: 'car-123', value: 24 } }), 'car-123': { value: false } };
  const report = sanitize(raw, { anonymous: true, identifiers: new Set(['car-123']) });
  assert.equal(JSON.stringify(report).includes('private'), false); assert.equal(JSON.stringify(report).includes('car-123'), false);
  assert.equal(JSON.parse(report.spec).params.value, 24);
});

test('real vehicle nested subscription codes and partial read failures stay distinct', () => {
  const lab = new LabSession({ capturesDir: tmpdir() });
  const subscription = code => ({ result: { did: 'car-test', sub_result: [{ iid: '7.2.1', code: 200 }, { iid: '7.2.3', code }] } });
  assert.equal(lab.acceptSpec(subscription(200), 'response').business, 'success');
  assert.equal(lab.acceptSpec(subscription(205), 'response').business, 'error');
  assert.equal(lab.acceptSpec({ result: { did: 'car-test', sub_result: [] } }, 'response').business, 'unknown');
  const read = { result: [{ did: 'car-test', iid: '7.2.1', code: 200, value: 23 }, { did: 'car-test', iid: '1.3.3', code: 205, value: -1 }] };
  assert.equal(lab.acceptSpec(read, 'response').business, 'error');
  assert.equal(lab.values.get('car-test')['7.2.1'].value, 23);
  assert.equal(lab.values.get('car-test')['1.3.3'], undefined);
});
