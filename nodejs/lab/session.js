import { EventEmitter } from 'node:events';
import { randomUUID, createHash } from 'node:crypto';
import { mkdir, readFile, writeFile } from 'node:fs/promises';
import { join } from 'node:path';
import { ProxyClient } from '../src/client.js';
import { flattenDdf, ddfMd5 } from '../src/ddf.js';
import { ProxyType } from '../src/codec.js';
import { startMockVehicle } from './mock.js';
import { sanitize } from './redact.js';
import { LabError, text, connectionOptions, buildCommand } from './validation.js';
import { AutoScan } from './auto-scan.js';
import { MusicPlayer } from './music.js';

const typeNames = Object.fromEntries(Object.entries(ProxyType).map(([name, value]) => [value, name]));
export class LabSession extends EventEmitter {
  constructor({ capturesDir, clientFactory = options => new ProxyClient(options), mockFactory = startMockVehicle }) {
    super(); this.capturesDir = capturesDir; this.clientFactory = clientFactory; this.mockFactory = mockFactory;
    this.epoch = 0; this.seq = 0; this.specId = 0; this.records = []; this.previews = new Map();
    this.devices = new Map(); this.ddfs = new Map(); this.values = new Map();
    this.connection = 'disconnected'; this.phase = '尚未连接'; this.mode = null; this.writeEnabled = false;
    this.startedAt = new Date().toISOString();
    this.autoScan = new AutoScan(this); this.events = new Map();
    this.music = new MusicPlayer(this);
  }
  log(direction, label, message) {
    const entry = { seq: ++this.seq, time: new Date().toISOString(), direction, label, message: sanitize(message) };
    this.records.push(entry); if (this.records.length > 1000) this.records.shift();
    this.emit('record', entry); return entry;
  }
  state(after = 0) {
    return { mode: this.mode, connection: this.connection, phase: this.phase, host: this.host,
      version: this.client?.version ?? null, writeEnabled: this.writeEnabled, seq: this.seq,
      startedAt: this.startedAt, connectionId: this.connectionId, devices: [...this.devices.values()], automation: this.autoScan.state(), events: Object.fromEntries(this.events),
      ddfs: Object.fromEntries([...this.ddfs].map(([did, d]) => [did, { md5: d.md5, source: d.source, updatedAt: d.updatedAt, entries: d.entries, parseError: d.parseError }])),
      values: Object.fromEntries(this.values), records: this.records.filter(r => r.seq > after) };
  }
  async connect(input) {
    if (this.connection === 'connecting') throw new LabError('正在连接，请稍候或先断开', 409);
    const mode = input.mode === 'demo' ? 'demo' : 'vehicle';
    const options = mode === 'vehicle' ? connectionOptions(input) : null;
    await this.disconnect();
    const epoch = this.epoch;
    this.devices.clear(); this.ddfs.clear(); this.values.clear(); this.records = [];
    this.events.clear(); this.autoScan.reset(input.autoScan !== false);
    this.music.reset();
    this.connectionId = randomUUID();
    this.mode = mode; this.connection = 'connecting'; this.phase = mode === 'demo' ? '正在启动本地模拟车机' : '正在建立 TLS 连接';
    this.log('system', '连接开始', { mode, host: options?.host ?? '127.0.0.1' });
    let mock;
    try {
      if (mode === 'demo') {
        mock = await this.mockFactory({ music: input.musicDemo === true });
        if (epoch !== this.epoch) { await mock.close(); throw new LabError('连接已取消', 409); }
        this.mock = mock;
      }
      const client = this.clientFactory(mock?.options ?? options);
      this.client = client; this.host = client.options.host;
      const current = () => this.client === client && this.epoch === epoch;
      client.on('outgoing', message => {
        if (!current()) return;
        if (message.type === ProxyType.AUTH) this.phase = 'TLS 已建立，等待应用鉴权';
        this.log('out', typeNames[message.type] ?? 'UNKNOWN', message);
      });
      client.on('message', message => { if (current()) this.log('in', typeNames[message.type] ?? 'UNKNOWN', message); });
      client.on('devices', raw => { if (current()) this.acceptDevices(raw); });
      client.on('report', raw => { if (current()) this.acceptSpec(raw, 'report'); });
      client.on('disconnect', error => {
        if (!current()) return;
        this.connection = 'disconnected'; this.phase = '连接已断开'; this.writeEnabled = false; this.previews.clear();
        this.autoScan.reset();
        this.log('system', '断开连接', { message: error.message });
      });
      await client.connect();
      if (!current()) throw new LabError('连接已取消', 409);
      this.connection = 'ready'; this.phase = '鉴权成功，正在订阅设备';
      await client.subscribeDevices(['micar.car', 'cariot.cafridge', 'mirear.screen']);
      if (!current()) throw new LabError('连接已取消', 409);
      this.phase = '设备订阅成功'; this.log('system', '连接就绪', { mode, version: client.version });
      this.autoScan.discover();
      return this.state();
    } catch (error) {
      if (epoch === this.epoch) {
        this.client?.close(); this.client = null; this.connection = 'disconnected'; this.phase = `连接失败：${error.message}`;
        this.log('system', '连接失败', { message: error.message });
        if (this.mock === mock) this.mock = null;
      }
      if (mock && this.mock !== mock) await mock.close();
      throw error;
    }
  }
  async disconnect() {
    ++this.epoch; this.previews.clear(); this.writeEnabled = false;
    this.autoScan.reset();
    this.music.reset();
    const client = this.client, mock = this.mock;
    this.client = this.mock = null; client?.close();
    this.connection = 'disconnected'; this.phase = '尚未连接';
    if (mock) await mock.close();
    if (client) this.log('system', '连接已关闭，已恢复只读', {});
  }
  acceptDevices(raw) {
    try {
      const visit = (node, depth = 0) => {
        if (depth > 20 || !node || typeof node !== 'object') return;
        if (typeof node.did === 'string' && node.did) {
          const previous = this.devices.get(node.did);
          const device = { ...previous, ...node, status: node.status ?? previous?.status ?? null };
          device.deviceType = device.model?.startsWith('micar.car') ? 'carDevice' : device.model?.startsWith('cariot.cafridge') ? 'fridge' : device.model?.startsWith('mirear.screen') ? 'tv' : 'unknown';
          this.devices.set(node.did, device);
        }
        for (const child of Object.values(node)) visit(child, depth + 1);
      };
      visit(typeof raw === 'string' ? JSON.parse(raw) : raw);
      this.autoScan.discover();
    } catch (error) { this.log('system', '设备数据解析失败', { message: error.message, raw }); }
  }
  acceptSpec(raw, source) {
    let message;
    try { message = typeof raw === 'string' ? JSON.parse(raw) : raw; }
    catch { return { raw, parsed: false }; }
    if (!message || typeof message !== 'object') return { raw, parsed: true, message, business: 'unknown' };
    const update = items => {
      for (const item of items) {
        if (!item || typeof item.did !== 'string' || typeof item.iid !== 'string' || !Object.hasOwn(item, 'value')) continue;
        if (item.code !== undefined && item.code !== 200) continue;
        const device = this.values.get(item.did) ?? {};
        device[item.iid] = { value: item.value, at: new Date().toISOString(), source };
        this.values.set(item.did, device);
      }
    };
    if (Array.isArray(message.result)) update(message.result);
    if (message.method === 'properties_changed_v3' && Array.isArray(message.params)) update(message.params);
    if (message.method === 'event_occurred_v3' && message.params && typeof message.params.did === 'string' && typeof message.params.iid === 'string') {
      const event = message.params, device = this.events.get(event.did) ?? {};
      device[event.iid] = { value: event.arguments ?? [], at: new Date().toISOString(), source: 'event' }; this.events.set(event.did, device);
    }
    const results = Array.isArray(message.result) ? message.result : message.result ? [message.result] : [];
    // Real vehicle subscriptions return per-IID codes in result.sub_result.
    const outcomes = results.flatMap(r => [r, ...(Array.isArray(r?.sub_result) ? r.sub_result : [])]);
    const codes = outcomes.filter(r => typeof r?.code === 'number').map(r => r.code);
    this.music.accept(message);
    return { raw, parsed: true, message, business: codes.length ? codes.every(c => c === 200) ? 'success' : 'error' : 'unknown' };
  }
  requireReady() {
    if (!this.client || this.connection !== 'ready') throw new LabError('请先连接车机', 409);
    return this.client;
  }
  async loadDocument(did, bytes, source) {
    const json = JSON.parse(bytes.toString('utf8')); let entries = [], parseError;
    try { entries = flattenDdf(json); } catch (error) { parseError = error.message; }
    const document = { json, bytes, md5: ddfMd5(bytes), source, entries, parseError, updatedAt: new Date().toISOString() };
    this.ddfs.set(did, document); return document;
  }
  cachePath(did) { return join(this.capturesDir, this.mode === 'demo' ? 'demo' : 'vehicle', 'ddf', createHash('sha256').update(did).digest('hex') + '.json'); }
  async syncDdf(input) {
    const client = this.requireReady(), did = text(input.did, '目标设备 DID'), epoch = this.epoch;
    let cache = this.ddfs.get(did);
    if (!cache) {
      try { cache = await this.loadDocument(did, await readFile(this.cachePath(did)), 'cache'); }
      catch (error) { if (error.code !== 'ENOENT') this.log('system', '忽略不可读缓存', { did, message: error.message }); }
    }
    const response = await client.syncDdf(did, input.force === true ? '' : cache?.md5 ?? '');
    if (epoch !== this.epoch) throw new LabError('连接已变化，已忽略旧 DDF 回复', 409);
    if (response.state === 'updated') {
      cache = await this.loadDocument(did, response.document.bytes, 'vehicle');
      const path = this.cachePath(did);
      await mkdir(join(path, '..'), { recursive: true, mode: 0o700 }); await writeFile(path, cache.bytes, { mode: 0o600 });
    }
    if (response.state === 'unsupported') this.log('system', '对端版本不支持 DDF', { did, version: client.version });
    else if (response.state === 'cache' && !cache) this.log('system', 'DDF 空回复且无可用缓存', { did });
    else this.log('system', 'DDF 已加载', { did, state: response.state, entries: cache?.entries.length ?? 0, parseError: cache?.parseError });
    return { state: response.state, readable: Boolean(cache), count: cache?.entries.length ?? 0, parseError: cache?.parseError };
  }
  async importDdf(input) {
    const did = text(input.did, '目标设备 DID');
    if (!input.document || typeof input.document !== 'object' || Array.isArray(input.document)) throw new LabError('DDF 须为 JSON 对象');
    const document = await this.loadDocument(did, Buffer.from(JSON.stringify(input.document)), 'import');
    this.log('system', '已导入本地 DDF', { did, count: document.entries.length, parseError: document.parseError });
    return { count: document.entries.length, parseError: document.parseError };
  }
  setWriteEnabled(enabled) {
    this.requireReady(); this.writeEnabled = enabled === true;
    if (!this.writeEnabled) this.previews.clear();
    this.log('system', this.writeEnabled ? '本次会话已开启写入/动作' : '已恢复只读模式', {});
    return { enabled: this.writeEnabled };
  }
  assertCommand(command) {
    const mutable = ['set_properties_v3', 'action_v3'].includes(command.method);
    if (mutable && !this.writeEnabled) throw new LabError('当前为只读模式；请先开启本次会话的写入/动作', 403);
    const params = Array.isArray(command.params) ? command.params : [command.params];
    for (const p of params) {
      const device = this.devices.get(p.did);
      if (device?.status !== undefined && device.status !== null && device.status !== 1) throw new LabError('目标设备当前离线', 409);
      if (command.method === 'set_properties_v3') {
        const entry = this.ddfs.get(p.did)?.entries.find(e => e.iid === p.iid && e.kind === 'property');
        const access = entry?.definition.access;
        if (Array.isArray(access) && !access.some(a => ['write', 'w'].includes(a))) throw new LabError('DDF 声明该属性不可写');
      }
    }
    return mutable;
  }
  preview(input) {
    this.requireReady(); const command = buildCommand(input, ++this.specId);
    const mutable = this.assertCommand(command), token = randomUUID(), expiresAt = Date.now() + 60000;
    for (const [key, p] of this.previews) if (p.expiresAt < Date.now()) this.previews.delete(key);
    if (this.previews.size >= 64) this.previews.delete(this.previews.keys().next().value);
    this.previews.set(token, { command, epoch: this.epoch, expiresAt });
    return { token, command, mutable, mode: this.mode, expiresAt, hint: mutable ? '将向所选设备发送一次写入或动作请求' : '将发送只读/订阅请求' };
  }
  async execute(input) {
    const client = this.requireReady(), pending = this.previews.get(input.token);
    this.previews.delete(input.token);
    if (!pending || pending.epoch !== this.epoch || pending.expiresAt < Date.now()) throw new LabError('预览已过期或已发送，请重新预览', 409);
    this.assertCommand(pending.command);
    const epoch = this.epoch, raw = await client.publishSpec(pending.command);
    if (epoch !== this.epoch) throw new LabError('连接已变化，已忽略旧结果', 409);
    const result = this.acceptSpec(raw, 'response');
    this.log('system', '业务请求结果', { method: pending.command.method, business: result.business ?? 'unknown', result: result.message ?? raw });
    return result;
  }
  async read(input) {
    const preview = this.preview({ operation: 'get', did: input.did, iids: input.iids });
    return this.execute({ token: preview.token });
  }
  async subscribe(input) {
    const preview = this.preview({ ...input, operation: 'subscribe' });
    return this.execute({ token: preview.token });
  }
  exportReport() {
    const identifiers = new Set([...this.devices.keys(), this.host].filter(Boolean));
    return sanitize({ tool: 'xiaomi-pad-protocol-lab', exportedAt: new Date().toISOString(), sample: '1.8.1 / 26110201', ...this.state(),
      ddfDocuments: Object.fromEntries([...this.ddfs].map(([did, doc]) => [did, doc.json])) }, { anonymous: true, identifiers });
  }
}
