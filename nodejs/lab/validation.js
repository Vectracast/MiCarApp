import { capabilities, actionNamed } from '../src/capabilities.js';
import { spec } from '../src/spec.js';

export class LabError extends Error {
  constructor(message, status = 400) { super(message); this.status = status; }
}
export function text(value, name, max = 512) {
  if (typeof value !== 'string' || !value.trim() || value.length > max) throw new LabError(`${name}不能为空，且须在${max}个字符以内`);
  return value.trim();
}
export function iids(values) {
  if (!Array.isArray(values) || !values.length || values.length > 50) throw new LabError('每次请选择1至50个 IID');
  return [...new Set(values.map(iid => { if (typeof iid !== 'string' || !/^\d{1,5}\.\d{1,5}\.\d{1,5}$/.test(iid)) throw new LabError('IID 格式应为 7.2.3'); return iid; }))];
}
export function connectionOptions(input) {
  const host = text(input.host, '车机 IP', 253);
  if (/[\s/\\?#@]/.test(host)) throw new LabError('车机地址只填写 IP 或主机名，不带协议和路径');
  const port = Number(input.port ?? 46666);
  if (!Number.isInteger(port) || port < 1 || port > 65535) throw new LabError('端口应为1至65535');
  const packageName = text(input.packageName, '客户端包名', 255), signature = text(input.signature, '客户端签名指纹', 128);
  if (!/^(?:[\da-f]{2}:){31}[\da-f]{2}$/i.test(signature)) throw new LabError('客户端签名须为冒号分隔的 SHA-256 指纹（32组）');
  const serverFingerprint = typeof input.serverFingerprint === 'string' ? input.serverFingerprint.trim() : '';
  if (serverFingerprint && !/^(?:[\da-f]{2}:){31}[\da-f]{2}$/i.test(serverFingerprint)) throw new LabError('TLS 证书指纹须为冒号分隔的 SHA-256 指纹');
  if (!serverFingerprint && input.insecureSkipVerify !== true) throw new LabError('请先检查 TLS 证书并填入指纹，或明确选择跳过证书校验');
  return { host, port, packageName, signature, serverFingerprint: serverFingerprint || undefined, insecureSkipVerify: input.insecureSkipVerify === true, timeout: 8000 };
}
export function buildCommand(input, id) {
  const did = text(input.did, '目标设备 DID');
  switch (input.operation) {
    case 'get': return spec.get(id, did, iids(input.iids));
    case 'set': {
      const iid = iids([input.iid])[0];
      if (!Object.hasOwn(input, 'value') || input.value === undefined) throw new LabError('请输入 JSON 格式的属性值');
      return spec.set(id, did, [{ iid, value: input.value }]);
    }
    case 'action': {
      if (!Array.isArray(input.inputs) || input.inputs.length > 32) throw new LabError('动作输入须为不超过32项的 JSON 数组');
      if (input.key) {
        if (!capabilities[input.key] || capabilities[input.key].kind !== 'action') throw new LabError('未知动作名称');
        return actionNamed(id, did, input.key, input.inputs);
      }
      return spec.action(id, did, iids([input.iid])[0], input.inputs);
    }
    case 'subscribe': return spec.subscribe(id, did, iids(input.iids), { events: input.events === true, unsubscribe: input.unsubscribe === true });
    default: throw new LabError('不支持的操作');
  }
}
