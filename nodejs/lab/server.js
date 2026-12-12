import { createServer } from 'node:http';
import { readFile, stat } from 'node:fs/promises';
import { createReadStream } from 'node:fs';
import { fileURLToPath, pathToFileURL } from 'node:url';
import { join, resolve } from 'node:path';
import { randomBytes, createHash, X509Certificate } from 'node:crypto';
import { execFile, execFileSync } from 'node:child_process';
import tls from 'node:tls';
import yauzl from 'yauzl';
import { capabilities } from '../src/capabilities.js';
import { certificateFingerprint } from '../src/client.js';
import { discover } from '../src/discovery.js';
import { LabSession } from './session.js';
import { LabError, text } from './validation.js';

const publicDir = fileURLToPath(new URL('./public/', import.meta.url));
const defaultCaptures = fileURLToPath(new URL('../../captures/lab/', import.meta.url));
const sampleSha = '5ab847a37887f96ea47f23eaccba3749df754c1e0d781b78caeb588c0473e4fe';
export async function apkIdentity(path) {
  if (!path) return { available: false, packageName: 'com.mi.car.padapp', message: '可在连接表单填写客户端签名指纹' };
  try {
    const hash = createHash('sha256'); for await (const chunk of createReadStream(path)) hash.update(chunk);
    if (hash.digest('hex') !== sampleSha) throw new Error('此 APK 与已解析的1.8.1样本哈希不一致，请手动填写包名和签名');
    const signature = await new Promise((resolve, reject) => {
      yauzl.open(path, { lazyEntries: true }, (error, zip) => {
        if (error) return reject(error); let found = false;
        zip.on('error', reject); zip.on('end', () => { if (!found) reject(new Error('未找到 APK v1 签名容器')); });
        zip.on('entry', entry => {
          if (!/^META-INF\/[^/]+\.(RSA|DSA|EC)$/i.test(entry.fileName)) { zip.readEntry(); return; }
          found = true;
          if (entry.uncompressedSize > 1024 * 1024) { zip.close(); reject(new Error('签名容器过大')); return; }
          zip.openReadStream(entry, (error, stream) => {
            if (error) { zip.close(); reject(error); return; }
            const chunks = []; stream.on('error', reject); stream.on('data', b => chunks.push(b));
            stream.on('end', () => { zip.close(); resolve(Buffer.concat(chunks)); });
          });
        }); zip.readEntry();
      });
    });
    const pem = execFileSync('openssl', ['pkcs7', '-inform', 'DER', '-print_certs'], { input: signature, timeout: 5000, maxBuffer: 1024 * 1024, encoding: 'utf8', stdio: ['pipe', 'pipe', 'ignore'] });
    const certificate = pem.match(/-----BEGIN CERTIFICATE-----[\s\S]+?-----END CERTIFICATE-----/)?.[0];
    if (!certificate) throw new Error('无法读取 APK 证书');
    return { available: true, packageName: 'com.mi.car.padapp', signature: certificateFingerprint(new X509Certificate(certificate).raw), version: '1.8.1', source: '已核对哈希的 APK 公开签名证书' };
  } catch (error) { return { available: false, packageName: 'com.mi.car.padapp', message: error.message }; }
}

export function probeTls({ host, port = 46666 }) {
  host = text(host, '车机 IP', 253); port = Number(port);
  if (/[\s/\\?#@]/.test(host) || !Number.isInteger(port) || port < 1 || port > 65535) throw new LabError('请填写正确的车机 IP 和端口');
  return new Promise((resolve, reject) => {
    const socket = tls.connect({ host, port, minVersion: 'TLSv1.2', maxVersion: 'TLSv1.2', rejectUnauthorized: false });
    const timer = setTimeout(() => { socket.destroy(); reject(new LabError('TLS 探测超时，请检查热点和车机 IP')); }, 5000);
    socket.once('secureConnect', () => {
      clearTimeout(timer); const cert = socket.getPeerCertificate();
      const info = { fingerprint: cert.raw ? certificateFingerprint(cert.raw) : null, subject: cert.subject, issuer: cert.issuer, validFrom: cert.valid_from, validTo: cert.valid_to, protocol: socket.getProtocol() };
      socket.end(); resolve(info);
    });
    socket.once('error', error => { clearTimeout(timer); reject(error); });
  });
}

async function readJson(request) {
  const chunks = []; let length = 0;
  for await (const chunk of request) {
    length += chunk.length;
    if (length > 20 * 1024 * 1024) throw new LabError('请求超过20 MiB', 413);
    chunks.push(chunk);
  }
  try { return JSON.parse(Buffer.concat(chunks).toString('utf8') || '{}'); }
  catch { throw new LabError('请求不是有效的 JSON'); }
}

export async function startLab({ port = 17818, capturesDir = defaultCaptures, apkPath, session, discovery = discover, probe = probeTls } = {}) {
  const lab = session ?? new LabSession({ capturesDir }), token = randomBytes(32).toString('hex');
  const identity = await apkIdentity(apkPath);
  const registry = Object.entries(capabilities).map(([key, c]) => ({ key, name: c.name, iid: c.iid, kind: c.kind, deviceType: c.deviceType, dartType: c.dartType,
    ...(c.parameterNames ? { parameterNames: c.parameterNames } : {}) }));
  let address;
  const json = (response, code, data) => { response.writeHead(code, { 'Content-Type': 'application/json; charset=utf-8', 'Cache-Control': 'no-store' }); response.end(JSON.stringify(data)); };
  const server = createServer(async (request, response) => {
    response.setHeader('X-Content-Type-Options', 'nosniff'); response.setHeader('Referrer-Policy', 'no-referrer');
    response.setHeader('Content-Security-Policy', "default-src 'self'; script-src 'self'; style-src 'self'; img-src 'self' data: blob:; connect-src 'self'; frame-ancestors 'none'; form-action 'self'; base-uri 'none'");
    const allowedHosts = [`127.0.0.1:${address?.port}`, `localhost:${address?.port}`];
    if (!allowedHosts.includes(request.headers.host)) return json(response, 403, { error: '仅支持本机地址访问' });
    const url = new URL(request.url, 'http://' + request.headers.host);
    try {
      if (url.pathname.startsWith('/api/')) {
        if (request.headers.origin && request.headers.origin !== 'http://' + request.headers.host) throw new LabError('请求来源不匹配', 403);
        if (url.pathname === '/api/bootstrap' && request.method === 'GET') return json(response, 200, { token, identity, capabilities: registry, state: lab.state(), toolVersion: '0.4.0' });
        if (request.headers['x-lab-token'] !== token) throw new LabError('页面会话已过期，请刷新页面', 403);
        if (request.method === 'GET' && url.pathname === '/api/state') return json(response, 200, lab.state(Number(url.searchParams.get('after')) || 0));
        if (request.method === 'GET' && url.pathname === '/api/export') return json(response, 200, lab.exportReport());
        if (request.method === 'GET' && url.pathname === '/api/music') return json(response,200,lab.music.state(url.searchParams.get('did')));
        if (request.method === 'GET' && url.pathname === '/api/music/cover') {
          const cover=lab.music.cover(url.searchParams.get('did'),url.searchParams.get('track'));
          response.writeHead(200,{'Content-Type':cover.type,'Cache-Control':'no-store'});return response.end(cover.bytes);
        }
        if (request.method === 'GET' && url.pathname === '/api/ddf') {
          const document = lab.ddfs.get(url.searchParams.get('did'));
          if (!document) throw new LabError('尚无该设备的 DDF', 404);
          return json(response, 200, document.json);
        }
        if (request.method !== 'POST' || !request.headers['content-type']?.startsWith('application/json')) throw new LabError('请使用 JSON POST', 405);
        const body = await readJson(request); let result;
        switch (url.pathname) {
          case '/api/discover': result = { services: await discovery({ timeout: 4000 }) }; break;
          case '/api/probe': result = await probe(body); lab.log('system', 'TLS 证书探测完成（未发送 AUTH）', { host: body.host, protocol: result.protocol }); break;
          case '/api/connect': result = await lab.connect(body); break;
          case '/api/disconnect': await lab.disconnect(); result = { disconnected: true }; break;
          case '/api/sync-ddf': result = await lab.syncDdf(body); break;
          case '/api/import-ddf': result = await lab.importDdf(body); break;
          case '/api/auto-scan': result = await lab.autoScan.setEnabled(body.enabled === true); break;
          case '/api/rescan': lab.requireReady(); lab.autoScan.discover({ force: true }); result = lab.autoScan.state(); break;
          case '/api/music/start': result=await lab.music.start(body);break;
          case '/api/music/control': result=await lab.music.control(body);break;
          case '/api/write-mode': result = lab.setWriteEnabled(body.enabled); break;
          case '/api/read': result = await lab.read(body); break;
          case '/api/subscribe': result = await lab.subscribe(body); break;
          case '/api/preview': result = lab.preview(body); break;
          case '/api/execute': result = await lab.execute(body); break;
          default: throw new LabError('接口不存在', 404);
        }
        return json(response, 200, result);
      }
      if (!['GET', 'HEAD'].includes(request.method)) throw new LabError('不支持的方法', 405);
      if(url.pathname==='/favicon.ico'){response.writeHead(204);return response.end();}
      const files = { '/': ['index.html', 'text/html'], '/app.js': ['app.js', 'text/javascript'], '/style.css': ['style.css', 'text/css'],
        '/music':['music.html','text/html'],'/music.js':['music.js','text/javascript'],'/music.css':['music.css','text/css'] };
      const file = files[url.pathname]; if (!file) throw new LabError('文件不存在', 404);
      const data = await readFile(join(publicDir, file[0]));
      response.writeHead(200, { 'Content-Type': file[1] + '; charset=utf-8', 'Cache-Control': 'no-store' }); response.end(request.method === 'HEAD' ? undefined : data);
    } catch (error) {
      if (response.headersSent) { response.end(); return; }
      json(response, error.status ?? 400, { error: error.message });
    }
  });
  await new Promise((resolve, reject) => { server.once('error', reject); server.listen(port, '127.0.0.1', resolve); });
  address = server.address();
  return { server, session: lab, url: `http://127.0.0.1:${address.port}`, async close() { await lab.disconnect(); server.closeIdleConnections(); await new Promise(resolve => server.close(resolve)); } };
}

if (process.argv[1] && import.meta.url === pathToFileURL(resolve(process.argv[1])).href) {
  const args = process.argv.slice(2), option = (name, fallback) => { const i = args.indexOf(name); return i >= 0 ? args[i + 1] : fallback; };
  const knownApk = '/Users/jason/Downloads/xiaomi-car-padapp-1.8.1.apk';
  const apkPath = option('--apk', await stat(knownApk).then(() => knownApk).catch(() => undefined));
  try {
    const app = await startLab({ port: Number(option('--port', 17818)), apkPath });
    console.log(`小米汽车协议验证台：${app.url}\n浏览器打开上述地址。连接前可先选择“模拟车机”验证工具。\n按 Ctrl+C 停止。`);
    if (args.includes('--open') && process.platform === 'darwin') execFile('open', [app.url], () => {});
    for (const signal of ['SIGINT', 'SIGTERM']) process.once(signal, () => app.close().then(() => process.exit(0)));
  } catch (error) { console.error(error.code === 'EADDRINUSE' ? '端口被占用，可用 npm run lab -- --port 17819' : error.message); process.exitCode = 1; }
}
