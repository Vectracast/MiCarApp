import tls from 'node:tls';
import { once } from 'node:events';
import { execFileSync } from 'node:child_process';
import { mkdtemp, readFile, rm } from 'node:fs/promises';
import { tmpdir } from 'node:os';
import { join } from 'node:path';
import { X509Certificate } from 'node:crypto';
import { FrameDecoder, encodeProxy, decodeProxy, frame, ProxyType as T } from '../src/codec.js';
import { certificateFingerprint } from '../src/client.js';
import { ddfMd5 } from '../src/ddf.js';
import { zipDocument } from './zip.js';
import { musicModules, mockMusic } from './mock-music.js';

export const mockDid = 'demo-car-001';
export const mockDdf = {
  type: 'urn:demo:device:car:1', description: '模拟车机 · 数据仅用于工具演示', 'protocol-version': '1.0',
  modules: [{ iid: 7, name: '空调', services: [
    { iid: 1, name: '开关', properties: [{ iid: 1, name: 'frontSwitchState', description: '前排空调开关', format: 'uint8', access: ['read', 'write', 'notify'], 'value-list': [{ value: 0, description: '关闭' }, { value: 1, description: '开启' }] }] },
    { iid: 2, name: '温度', properties: [
      { iid: 1, name: 'insideTemperature', description: '车内温度', format: 'int16', access: ['read', 'notify'] },
      { iid: 3, name: 'temperature', description: '主驾目标温度', format: 'float', access: ['read', 'write', 'notify'], unit: 'celsius', 'value-range': [18, 32, 0.5] },
      { iid: 4, name: 'rearACTemperature', description: '后排目标温度', format: 'float', access: ['read', 'write', 'notify'], unit: 'celsius', 'value-range': [18, 32, 0.5] },
    ], actions: [{ iid: 8, name: 'temperature', description: '调整模拟温度', in: [{ name: 'temperature', format: 'float' }], out: [] }] },
    { iid: 4, name: '风速', properties: [{ iid: 1, name: 'windSpeed', description: '前排风速', format: 'uint8', access: ['read', 'write', 'notify'], 'value-range': [0, 8, 1] }] },
  ] }],
};

export async function startMockVehicle({ music = false, expectedClient, expectedSignature = 'demo-signature', observeFrame, denyAuth = false, normalizeVolume = value => value } = {}) {
  const temp = await mkdtemp(join(tmpdir(), 'xiaomi-lab-demo-'));
  try {
    execFileSync('openssl', ['req', '-x509', '-newkey', 'rsa:2048', '-nodes', '-keyout', join(temp, 'key.pem'), '-out', join(temp, 'cert.pem'), '-days', '1', '-subj', '/CN=XiaomiProtocolLabDemo'], { stdio: 'ignore', timeout: 10000 });
    const key = await readFile(join(temp, 'key.pem')), cert = await readFile(join(temp, 'cert.pem'));
    const ddf = Buffer.from(JSON.stringify(music ? {...mockDdf,modules:[...mockDdf.modules,...musicModules]} : mockDdf)), md5 = ddfMd5(ddf), sockets = new Set();
    const values = { '7.1.1': 1, '7.2.1': 23, '7.2.3': 24, '7.2.4': 25, '7.4.1': 3, ...(music ? {'7.2.2':16,'7.1.5':1,'7.1.6':0,'7.1.10':0,'7.4.2':3,'7.7.5':0,'13.9.1':2,'14.1.15':23,'14.1.12':0,'6.4.2':1,'6.5.2':0,'6.6.2':0,'6.4.1':0,'6.6.1':0} : {}) };
    const device = { did: mockDid, name: '本地模拟车机', model: 'micar.car.demo', pid: 'demo', vid: 'demo', status: 1, ddfVersion: 'demo-1', protocol: 'spec_v3' };
    const server = tls.createServer({ key, cert, minVersion: 'TLSv1.2', maxVersion: 'TLSv1.2' }, socket => {
      sockets.add(socket); const parser = new FrameDecoder(); let authorized = false;
      socket.on('close', () => sockets.delete(socket)); socket.on('error', () => {});
      const send = message => { if (!socket.destroyed) socket.write(frame(encodeProxy({ version: 20, ...message }))); };
      const player=music?mockMusic(mockDid,params=>send({id:252,type:T.REPORT_SPEC,reportSpec:{spec:JSON.stringify({method:'event_occurred_v3',params})}}),(iid,value)=>{
        values[iid]=value;report([iid]);
      }):null;
      if(player)values['14.1.2']=player.status();
      socket.on('close',()=>player?.close());
      const report = items => send({ id: 254, type: T.REPORT_SPEC, reportSpec: { spec: JSON.stringify({ id: 0, method: 'properties_changed_v3', params: items.map(iid => ({ did: mockDid, iid, value: values[iid] })) }) } });
      const status = iid => ({ did: mockDid, iid, code: Object.hasOwn(values, iid) ? 200 : -4014, ...(Object.hasOwn(values, iid) ? { value: values[iid] } : {}) });
      const setValue = (iid, value) => {
        if (!Object.hasOwn(values, iid)) return -4014;
        if (iid === '7.2.1') return -4011;
        if (typeof value !== 'number' || !Number.isFinite(value)) return -4013;
        if (iid.startsWith('7.2.') && (value < 18 || value > 32 || value * 2 % 1)) return -4013;
        if (iid === '7.4.1' && (value < 0 || value > 8 || !Number.isInteger(value))) return -4013;
        if (iid === '7.1.1' && ![0, 1].includes(value)) return -4013;
        if (['7.1.5','7.1.6','7.1.10'].includes(iid) && ![0,1].includes(value))return -4013;
        if (iid==='14.1.15' && (!Number.isInteger(value)||value<0||value>100))return -4013;
        if (iid==='14.1.12' && ![0,1,2].includes(value))return -4013;
        if (['6.4.1','6.6.1'].includes(iid) && ![0,1,2,3].includes(value))return -4013;
        if (['7.2.2','6.4.2','6.5.2','6.6.2','13.9.1','7.7.5','7.4.2'].includes(iid))return -4011;
        values[iid] = iid === '14.1.15' ? normalizeVolume(value) : value; return 200;
      };
      socket.on('data', chunk => {
        try {
          for (const body of parser.push(chunk)) {
            const request = decodeProxy(body), id = request.id;
            observeFrame?.(request.type, body);
            if (request.type === T.AUTH) {
              if (denyAuth) {
                send({ id, type: T.AUTH, auth: {} });
                continue;
              }
              if (expectedClient && (request.caller !== expectedClient || request.auth?.signature !== expectedSignature)) {
                socket.destroy(); continue;
              }
              authorized = true; send({ id, type: T.AUTH, auth: { signature: 'local-demo-caller' } }); continue;
            }
            if (!authorized || (expectedClient && request.caller !== 'local-demo-caller')) { socket.destroy(); continue; }
            if (request.type === T.HEART_BEAT) send({ id, type: T.HEART_BEAT, heartBeat: { type: 2 } });
            else if (request.type === T.SUB_DEV) {
              send({ id, type: T.SUB_DEV_RSP, subDevRsp: { status: 0 } });
              send({ type: T.NOTIFY_DEVICE_CHANGED, notifyDeviceChanged: { deviceJson: JSON.stringify(device) } });
            } else if (request.type === T.SYNC_DDF_REQ) {
              const sameDid = Buffer.from(request.syncDdfReq.did).toString() === mockDid;
              send({ id, type: T.SYNC_DDF_RSP, syncDdfRsp: { did: request.syncDdfReq.did, code: sameDid ? 200 : -4014, ddfMd5: md5,
                ddfFile: sameDid && request.syncDdfReq.md5 !== md5 ? zipDocument(ddf) : Buffer.alloc(0) } });
            } else if(request.type===T.GET_MIS_DATA_REQ&&player){
              send({id,type:T.GET_MIS_DATA_RSP,getDataRsp:{code:200,stringKey:request.getDataReq.stringKey,data:player.cover(request.getDataReq.stringKey)}});
            } else if (request.type === T.PUBLISH_SPEC) {
              const spec = JSON.parse(request.publishSpec.spec), changed = [];
              let result;
              if (spec.method === 'get_properties_v3') result = spec.params.map(p => p.did === mockDid ? status(p.iid) : { did: p.did, iid: p.iid, code: -4014 });
              else if (spec.method === 'set_properties_v3') result = spec.params.map(p => {
                const code = p.did === mockDid ? setValue(p.iid, p.value) : -4014;
                if (code === 200) changed.push(p.iid);
                return { did: p.did, iid: p.iid, code };
              });
              else if (spec.method === 'action_v3') {
                const p = spec.params, media=p.did===mockDid?player?.action(p.iid,p.in?.map(v=>v.value)??[]):null;
                const code = p.did === mockDid && p.iid === '7.2.8' ? setValue('7.2.3', p.in?.[0]?.value) : -4014;
                if (code === 200) changed.push('7.2.3');
                result = media??{ did: p.did, iid: p.iid, code, out: [] };
              } else if (['subscribe_properties_v3', 'subscribe_events_v3', 'unsubscribe_properties_v3', 'unsubscribe_events_v3'].includes(spec.method)) {
                result = { code: 200 };
                if (spec.method === 'subscribe_properties_v3') changed.push(...(spec.params.iid.includes('255.255.255') ? Object.keys(values) : spec.params.iid.filter(iid => Object.hasOwn(values, iid))));
              } else result = { code: -4015 };
              send({ id, type: T.PUBLISH_SPEC_RSP, publishSpecRsp: { spec: JSON.stringify({ id: spec.id, result }) } });
              if (changed.length) report(changed);
            }
          }
        } catch { socket.destroy(); }
      });
    });
    server.on('tlsClientError', () => {});
    server.listen(0, '127.0.0.1'); await once(server, 'listening');
    let closed = false;
    return { options: { host: '127.0.0.1', port: server.address().port, packageName: 'local.demo', signature: expectedSignature, serverFingerprint: certificateFingerprint(new X509Certificate(cert).raw) },
      async close() { if (closed) return; closed = true; for (const socket of sockets) socket.destroy(); await new Promise(resolve => server.close(resolve)); await rm(temp, { recursive: true, force: true }); } };
  } catch (error) { await rm(temp, { recursive: true, force: true }); throw error; }
}
