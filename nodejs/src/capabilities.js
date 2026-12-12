import { readFileSync } from 'node:fs';
import { spec } from './spec.js';

export const capabilities = JSON.parse(readFileSync(new URL('./capabilities.json', import.meta.url), 'utf8'));
export function capability(key, kind) {
  const entry = capabilities[key];
  if (!entry) throw new Error(`Unknown capability: ${key}`);
  if (kind && entry.kind !== kind) throw new Error(`Expected ${kind}, found ${entry.kind}`);
  return entry;
}
export const getNamed = (id, did, keys) => spec.get(id, did, keys.map(key => capability(key, 'property').iid));
export const setNamed = (id, did, values) => spec.set(id, did,
  Object.entries(values).map(([key, value]) => ({ iid: capability(key, 'property').iid, value })));
export function actionNamed(id, did, key, inputs = []) {
  const entry = capability(key, 'action');
  if (entry.dartType === 'AicrActionSpecModel') {
    if (inputs.length > entry.parameterNames.length) throw new Error('Too many AICR arguments');
    const pair = Object.fromEntries(inputs.map((value, i) => [entry.parameterNames[i], value]));
    return spec.action(id, did, entry.iid, [JSON.stringify({ ddfid: entry.ddfId, pair })]);
  }
  return spec.action(id, did, entry.iid, inputs);
}
