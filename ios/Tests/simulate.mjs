import assert from 'node:assert/strict';
import { execFileSync } from 'node:child_process';
import { writeFile, readFile, rm } from 'node:fs/promises';
import { join } from 'node:path';
import { fileURLToPath } from 'node:url';
import { setTimeout as delay } from 'node:timers/promises';
import { startMockVehicle } from '../../nodejs/lab/mock.js';
import { ProxyClient } from '../../nodejs/src/client.js';
import { ProxyType as T } from '../../nodejs/src/codec.js';

const [, , simulator, mode, bundleID] = process.argv;
// Standalone runs use the same built product as the simulator launcher.
const plist = new URL('../build/Build/Products/Debug-iphonesimulator/RoadLyrics.app/Info.plist', import.meta.url);
const app = bundleID ?? execFileSync('plutil', [
  '-extract', 'CFBundleIdentifier', 'raw', fileURLToPath(plist),
], {encoding:'utf8'}).trim();
const sim = (...args) => execFileSync('xcrun', ['simctl', ...args], {encoding:'utf8'}).trim();
const folder = join(sim('get_app_container', simulator, app, 'data'), 'Documents');
const profile = join(folder, 'demo.roadlyrics');
const report = join(folder, 'mock-check.txt');
const checking = mode === '--check';
const protocolPackage = 'com.mi.car.padapp';
const expectedSignature = 'b6:63:37:47:6b:a5:8a:70:c3:38:41:fb:c6:52:c6:7e:6a:38:5c:3d:16:6b:8a:e4:c9:14:21:09:24:5b:65:04';

async function run(denyAuth) {
  // Compare only the two startup messages from synthetic sessions in the loopback fixture.
  const frames = [];
  const mock = await startMockVehicle({
    music:true, expectedClient:protocolPackage, expectedSignature, denyAuth,
    normalizeVolume: value => value === 22 ? 21 : value,
    observeFrame(type, body) {
      if (checking && (type === T.AUTH || type === T.SUB_DEV)) frames.push(Buffer.from(body));
    },
  });
  const { host, port, serverFingerprint: fingerprint } = mock.options;
  try {
    assert.equal(host, '127.0.0.1');
    if (checking && !denyAuth) {
      const web = new ProxyClient({...mock.options, packageName:protocolPackage});
      try {
        await web.connect();
        await web.subscribeDevices(['micar.car']);
      } finally { web.close(); }
      assert.equal(frames.length, 2);
    }
    await rm(report, {force:true});
    await writeFile(profile, JSON.stringify({host, port, fingerprint, signature:'legacy-profile-value', relay:false}), {mode:0o600});
    const args = checking ? [denyAuth ? '-checkDenied' : '-checkMusic'] : [];
    sim('launch', '--terminate-running-process', simulator, app, '-importTest', ...args);
    if (!checking) {
      console.log('独立模拟车机已启动，按 Ctrl+C 结束。');
      await new Promise(resolve => {process.once('SIGINT',resolve);process.once('SIGTERM',resolve);});
      return;
    }
    let result;
    for(let n=0; n<100 && !result; n++) {
      await delay(500);
      result = await readFile(report,'utf8').catch(()=>null);
    }
    if(!result?.startsWith('PASS')) throw Error(result || '模拟器测试超时');
    if (denyAuth) {
      await delay(1500);
      assert.equal(frames.length, 1, '授权被拒后不应订阅或重发');
    } else {
      assert.equal(frames.length, 4);
      console.log('PASS App 发出指定的固定包名和指纹');
      assert.deepEqual(frames[2], frames[0], 'AUTH 编码不同');
      assert.deepEqual(frames[3], frames[1], '单车设备订阅编码不同');
      console.log('PASS 相同测试身份、相同订阅范围下，Node.js 与 iOS 的 AUTH 和 SUB_DEV 消息逐字节一致');
    }
    console.log(result);
  } finally {
    if (checking) {
      try { sim('terminate', simulator, app); } catch { /* The app may have exited already. */ }
    }
    await mock.close();
    await rm(profile, {force:true});
  }
}

if (checking) await run(true);
await run(false);
if (checking) sim('launch','--terminate-running-process',simulator,app,'-previewLyrics');
