# Node.js 使用说明

车上验证优先使用 [本地浏览器验证台](../docs/车上验证工具.md)：运行 `npm run lab`，打开 `http://127.0.0.1:17818`，连接后自动扫描各设备DDF、读取并订阅属性/事件，无需逐项勾选；保留手动读写验证、导出记录和模拟车机模式。

[音乐播放器](http://127.0.0.1:17818/music) 已接入歌曲、封面、歌词与播放控制，详见 [使用说明](../docs/音乐播放器.md)。

需要 Node.js 22 及以上。本次在 Node.js 24.19.0 上验证。工程使用 ESM；`package-lock.json` 固定依赖版本。测试中的真实 TLS 本地联调需要 `openssl`。

```sh
cd nodejs
npm ci
npm test
```

## 离线解码

已拆分的一条 ProxyCmd：

```sh
node src/cli.js decode packet.bin
```

TLS 解密后、仍含 varint 帧前缀的连续代理字节流：

```sh
node src/cli.js decode plaintext-stream.bin --framed
```

CLI 不会自动解密抓包中的 TLS record，输入类型必须正确。输出每条为一行 JSON；bytes转Base64，int64转字符串。

其他 schema 使用完整消息名：

```sh
node src/cli.js decode nearby.bin com.xiaomi.mis.JoinApFrame
node src/cli.js decode mip.bin recovered.mis.MipProto.MipPacket
node src/cli.js decode cast-control.bin control.ControlPacket
```

`cast-control.bin` 此处指去除 Cast 外层头、完成解密并去除10字节内部控制头后的 Protobuf；完整 Cast 包使用 `decodeCastControl(bytes,psk)`。

## 局域网发现

```sh
npm run discover -- 5000
```

输出 instance、addresses、TXT、SRV advertisedPort 和固定 proxyPort。此命令会查询当前局域网 mDNS。macOS 需要允许终端/Node 的本地网络访问；若已有车机IP，也可直接配置 host。

## 只读连接示例

```sh
CAR_HOST=192.168.x.x \
MIS_PACKAGE=your.authorized.package \
MIS_SIGNATURE=aa:bb:cc:... \
MIS_SERVER_FINGERPRINT=11:22:33:... \
node examples/read-only.js
```

`MIS_SIGNATURE` 为获准客户端应用的签名证书 SHA-256 指纹，格式见主协议文档；`MIS_SERVER_FINGERPRINT` 为你独立确认的目标 TLS 证书指纹。它们含义不同。代理是否接受该身份由车机决定；发现服务或连通46666不等于授权通过。

示例只订阅设备/属性和读取状态，不自动发送属性写入或动作。没有 DDF 时会报告当前能力不可用状态；缓存空载荷也不代表本地已有可用DDF。

## 按名称构造业务请求

```js
import { ProxyClient, getNamed, setNamed, actionNamed, capabilities } from './src/index.js';

const read = getNamed(101, carDid, [
  'device_const.PropsConst.temperature',
  'device_const.PropsConst.rearACTemperature',
  'device_const.PropsConst.windSpeed',
]);
const rawResult = await client.publishSpec(read);
const result = JSON.parse(rawResult); // 继续检查业务 code / result
```

`capabilities` 有253个条目。可按 `kind/deviceType/name` 检索，完整表见 [Flutter业务IID全表](../docs/Flutter业务IID全表.md)。`getNamed` 用于属性，`actionNamed` 用于动作；动作和属性相似的名称可能对应不同IID。

确认目标 DDF 允许写入且取值有效后，可显式构造：

```js
const write = setNamed(102, carDid, {
  'device_const.PropsConst.temperature': 24,
});
// await client.publishSpec(write);

const tvAction = actionNamed(103, tvDid,
  'iot_device_const.TVSettingAction.setTvBrightness', [50]);
// AICR 子类自动生成 ddfid/pair JSON 字符串输入。
```

这里的24/50只是构造示例，不证明目标车型/设备接受这些取值。函数不会绕过 DDF 权限检查或车端鉴权。跨设备应分别用 carDid、fridgeDid、tvDid。

## API 对照

| API | 功能 |
| --- | --- |
| `encode(type,object)` / `decode(type,bytes)` | 全部schema编解码；字段名camelCase、bytes为Buffer、int64字符串 |
| `frame(body)` / `FrameDecoder.push(chunk)` | MIS varint TCP帧；结束时调用finish检测残包 |
| `discover(options)` | 收集局域网MIS服务 |
| `ProxyClient.connect()` | TLS + AUTH完成才resolve |
| `subscribeDevices(types)` | 默认micar.car、cariot.cafridge |
| `publishSpec(object|string)` | 返回原始Spec结果字符串，业务成功需另判断 |
| `syncDdf(did,md5)` | `updated/cache/unsupported`三种状态；错误throw |
| `getData(type,stringKey)` | 返回code、key、data；type1封面、2车型图片 |
| `close()` | 关闭连接并拒绝所有等待请求 |
| `spec.get/set/action/subscribe` | Spec v3通用构造 |
| `specV2.get/set/action/subscribe` | SDK v2兼容格式 |
| `getNamed/setNamed/actionNamed` | 253项内置业务映射 |
| `unpackDdf/flattenDdf/indexDdf` | DDF ZIP解包、模块/服务/成员平铺及结构索引 |
| `splitNearby/NearbyAssembler` | Nearby特定BLE分片和CRC |
| `buildNearbyAuth/verifyNearbyAuth` | 新版近场鉴权transcript签名与验证 |
| `deriveNearbyKey/compareCode` | HKDF通信密钥及六字符比对码 |
| `encodeCastPacket/decodeCastPacket` | Cast头 + AES-256-GCM |
| `encodeCastControl/decodeCastControl` | Cast控制包 |
| `encodeTimeSync/decodeTimeSync` | 72字节时间同步格式 |
| `encodeUdpProbe/decodeUdpProbe` | 24字节UDP探测格式 |
| `sentryMessage/sentryCapabilities/sentryOpen` | 哨兵控制JSON构造 |

ProxyClient事件：`ready`、`devices`（deviceJson字符串）、`report`（Spec字符串）、`message`（所有解码消息）、`unsolicited`、`disconnect`。先监听，再调用connect/subscribe。原始message事件可能含会话数据，记录时由调用者去标识。

版本门槛：GET_MIS_DATA至少17，DDF至少20；心跳在18分支切换。客户端不自动重放请求、不实现完整重连策略。断线后重新建立AUTH、设备订阅和属性订阅；不要自动重放已有结果不确定的写入/动作。

## 验证范围

测试覆盖固定Protobuf字节、分帧错误、64位精度、schema加载、Spec构造、DDF解包、Nearby分片、P-256鉴权、NIST GCM向量、Cast、时钟、Sentry、请求关联、心跳、TLS证书pin与真实本地TLS握手。此结果不等同于实车测试。

库使用方法参考 [Node TLS](https://nodejs.org/api/tls.html)、[protobuf.js](https://github.com/protobufjs/protobuf.js)、[yauzl](https://github.com/thejoshwolfe/yauzl)。本项目协议参数来自给定APK，与依赖文档分开核对。
