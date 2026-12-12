import tls from 'node:tls';
import { EventEmitter } from 'node:events';
import { createHash } from 'node:crypto';
import { encodeProxy, decodeProxy, frame, FrameDecoder, ProxyType as T } from './codec.js';
import { unpackDdf } from './ddf.js';

const normalized = s => s.replaceAll(':', '').toLowerCase();
export const certificateFingerprint = der => createHash('sha256').update(der).digest('hex').match(/../g).join(':');

export class ProxyClient extends EventEmitter {
  constructor({ host, port = 46666, packageName, signature, ca, servername,
    serverFingerprint, insecureSkipVerify = false, timeout = 5000, maxFrameSize,
    socketFactory = options => tls.connect(options) } = {}) {
    super();
    if (!host || !packageName || !signature) throw new TypeError('host, packageName and signature are required');
    this.options = { host, port, packageName, signature, ca, servername, serverFingerprint, insecureSkipVerify, timeout };
    this.socketFactory = socketFactory;
    this.decoder = new FrameDecoder(maxFrameSize);
    this.pending = new Map(); this.nextId = 0; this.state = 'disconnected';
    this.version = null; this.caller = ''; this.socket = null;
  }
  allocateId() {
    for (let i = 0; i < 255; i++) {
      const id = this.nextId; this.nextId = (id + 1) % 255;
      if (!this.pending.has(id)) return id;
    }
    throw new Error('All 255 message IDs are in use');
  }
  connect() {
    if (this.state !== 'disconnected') return Promise.reject(new Error('Client already connecting or connected'));
    this.state = 'connecting'; this.decoder.reset();
    this.lastRead = this.lastWrite = Date.now(); this.probed = false;
    return new Promise((resolve, reject) => {
      const options = this.options;
      this.connectResolve = resolve; this.connectReject = reject;
      this.connectTimer = setTimeout(() => this.fail(new Error('TLS/AUTH timeout')), options.timeout);
      try {
        const socket = this.socketFactory({ host: options.host, port: options.port,
          minVersion: 'TLSv1.2', maxVersion: 'TLSv1.2',
          rejectUnauthorized: !(options.insecureSkipVerify || options.serverFingerprint),
          ...(options.ca ? { ca: options.ca } : {}), ...(options.servername ? { servername: options.servername } : {}) });
        this.socket = socket;
        socket.on('secureConnect', () => {
          if (this.socket !== socket) return;
          try {
            if (options.serverFingerprint) {
              const raw = this.socket.getPeerCertificate()?.raw;
              if (!raw || normalized(certificateFingerprint(raw)) !== normalized(options.serverFingerprint)) throw new Error('Server certificate pin mismatch');
            }
            this.state = 'authenticating';
            this.write({ id: this.allocateId(), version: 20, caller: options.packageName,
              type: T.AUTH, auth: { signature: options.signature } });
          } catch (error) { this.fail(error); }
        });
        socket.on('data', chunk => {
          if (this.socket !== socket) return;
          try {
            for (const body of this.decoder.push(chunk)) this.receive(decodeProxy(body));
          } catch (error) { this.fail(error); }
        });
        socket.on('error', error => { if (this.socket === socket) this.fail(error); });
        socket.on('end', () => { if (this.socket === socket) { try { this.decoder.finish(); } catch (error) { this.fail(error); } } });
        socket.on('close', () => { if (this.socket === socket) this.cleanup(new Error('Connection closed')); });
      } catch (error) { this.fail(error); }
    });
  }
  write(message) {
    if (!this.socket || this.socket.destroyed) throw new Error('Socket unavailable');
    this.socket.write(frame(encodeProxy(message), this.decoder.maxSize));
    this.lastWrite = Date.now();
    this.emit('outgoing', message);
  }
  send(type, field, payload) {
    if (this.state !== 'ready') throw new Error('AUTH not complete');
    const id = this.allocateId();
    this.write({ id, type, version: 20, caller: this.caller, [field]: payload });
    return id;
  }
  request(type, field, payload, responseType, timeout = this.options.timeout) {
    if (this.state !== 'ready') return Promise.reject(new Error('AUTH not complete'));
    let id;
    try { id = this.allocateId(); } catch (error) { return Promise.reject(error); }
    return new Promise((resolve, reject) => {
      const timer = setTimeout(() => { this.pending.delete(id); reject(new Error(`Request ${id} timed out`)); }, timeout);
      this.pending.set(id, { resolve, reject, timer, responseType });
      try { this.write({ id, type, version: 20, caller: this.caller, [field]: payload }); }
      catch (error) { clearTimeout(timer); this.pending.delete(id); reject(error); }
    });
  }
  receive(message) {
    this.lastRead = Date.now(); this.probed = false;
    if (message.type === T.AUTH && this.state === 'authenticating') {
      if (!message.auth?.signature) return this.fail(new Error('AUTH response has empty signature'));
      this.version = message.version; this.caller = message.auth.signature;
      this.state = 'ready'; clearTimeout(this.connectTimer);
      this.lastWrite ??= Date.now();
      this.heartbeatTimer = setInterval(() => this.tick(), 250); this.heartbeatTimer.unref();
      const resolve = this.connectResolve; this.connectResolve = this.connectReject = null;
      resolve(this); this.emit('ready', { version: this.version });
    } else if (message.type === T.HEART_BEAT) {
      if (this.state === 'ready' && this.version >= 18 && message.heartBeat.type !== 2) {
        this.send(T.HEART_BEAT, 'heartBeat', { type: 2 });
      }
    } else {
      const pending = this.pending.get(message.id);
      if (pending && pending.responseType === message.type) {
        this.pending.delete(message.id); clearTimeout(pending.timer); pending.resolve(message);
      } else if (message.type === T.REPORT_SPEC) this.emit('report', message.reportSpec.spec);
      else if (message.type === T.NOTIFY_DEVICE_CHANGED) this.emit('devices', message.notifyDeviceChanged.deviceJson);
      else this.emit('unsolicited', message);
    }
    this.emit('message', message);
  }
  tick(now = Date.now()) {
    if (this.state !== 'ready') return;
    try {
      if (this.version < 18) {
        if (now - this.lastRead >= 6000) throw new Error('Legacy heartbeat timeout');
        if (now - this.lastWrite >= 5000) this.send(T.HEART_BEAT, 'heartBeat', {});
      } else if (now - this.lastRead >= 35000) {
        if (this.probed && now - this.probeAt >= 35000) throw new Error('Heartbeat timeout');
        if (!this.probed) { this.send(T.HEART_BEAT, 'heartBeat', { type: 1 }); this.probed = true; this.probeAt = now; }
      }
    } catch (error) { this.fail(error); }
  }
  async subscribeDevices(devType = ['micar.car', 'cariot.cafridge']) {
    const response = await this.request(T.SUB_DEV, 'subDev', { devType }, T.SUB_DEV_RSP);
    if (response.subDevRsp.status !== 0) throw new Error(`SUB_DEV failed: ${response.subDevRsp.status}`);
    return response;
  }
  async unsubscribeDevices() {
    // The APK's e.q() sets type SUB_DEV with unsubDev. Use the schema's UNSUB_DEV.
    const response = await this.request(T.UNSUB_DEV, 'unsubDev', {}, T.UNSUB_DEV_RSP);
    if (response.unsubDevRsp.status !== 0) throw new Error('UNSUB_DEV failed');
    return response;
  }
  async publishSpec(spec) {
    const response = await this.request(T.PUBLISH_SPEC, 'publishSpec',
      { spec: typeof spec === 'string' ? spec : JSON.stringify(spec) }, T.PUBLISH_SPEC_RSP);
    return response.publishSpecRsp.spec;
  }
  async syncDdf(did, md5 = '') {
    if (this.version < 20) return { state: 'unsupported', code: -7 };
    const response = await this.request(T.SYNC_DDF_REQ, 'syncDdfReq', { did: Buffer.from(did, 'utf8'), md5 }, T.SYNC_DDF_RSP);
    const result = response.syncDdfRsp;
    if (result.code !== 200) throw new Error(`DDF synchronization failed: ${result.code}`);
    if (!Buffer.from(result.did).equals(Buffer.from(did, 'utf8'))) throw new Error('DDF response DID mismatch');
    if (!result.ddfFile.length) return { state: 'cache', ...result };
    return { state: 'updated', ...result, document: await unpackDdf(result.ddfFile, { expectedMd5: result.ddfMd5 }) };
  }
  async getData(type, stringKey) {
    if (this.version < 17) throw new Error('GET_MIS_DATA requires peer version >= 17');
    const response = await this.request(T.GET_MIS_DATA_REQ, 'getDataReq', { type, stringKey }, T.GET_MIS_DATA_RSP, 3000);
    return response.getDataRsp;
  }
  fail(error) { const socket = this.socket; this.cleanup(error); socket?.destroy(); }
  cleanup(error) {
    if (this.state === 'disconnected') return;
    this.state = 'disconnected';
    clearTimeout(this.connectTimer); clearInterval(this.heartbeatTimer);
    this.connectReject?.(error); this.connectResolve = this.connectReject = null;
    for (const request of this.pending.values()) { clearTimeout(request.timer); request.reject(error); }
    this.pending.clear(); this.caller = ''; this.socket = null;
    this.emit('disconnect', error);
  }
  close() { this.fail(new Error('Client closed')); }
}
