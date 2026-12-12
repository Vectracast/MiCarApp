import { root } from '../nodejs/src/codec.js';
import { writeFileSync } from 'node:fs';
import { fileURLToPath } from 'node:url';

const messages = [], enums = [];
function walk(node) {
  if (node.fieldsArray) messages.push(node);
  if (node.values) enums.push(node);
  for (const child of node.nestedArray ?? []) walk(child);
}
walk(root);
const lines = ['# Protobuf 字段与枚举全集', '',
  '由 `npm run catalog` 从 schema 自动生成。字段名为 protobufjs 默认的 camelCase；原始拼写见 `.proto`。', '',
  '`recovered.mis.*` 来自内置 map810 APK 的 Nano Java writer 重建，包名为本项目命名；其余来自主 APK 原始 proto。', '',
  '这些定义证明包内包含对应格式，不能单独证明平板业务实际启用了每一种能力。', ''];
for (const type of messages) {
  lines.push(`## ${type.fullName.slice(1)}`, '', '| 标签 | 字段 | 类型 | 约束 |', '| --- | --- | --- | --- |');
  for (const f of type.fieldsArray) lines.push(`| ${f.id} | ${f.name} | ${f.map ? `map<${f.keyType}, ${f.type}>` : f.type} | ${f.repeated ? 'repeated' : ''}${f.partOf ? ` oneof ${f.partOf.name}` : ''} |`);
  lines.push('');
}
for (const type of enums) {
  lines.push(`## ${type.fullName.slice(1)}`, '', '| 数值 | 枚举 |', '| --- | --- |');
  for (const [name, number] of Object.entries(type.values)) lines.push(`| ${number} | ${name} |`);
  lines.push('');
}
const original = messages.filter(m => !m.fullName.startsWith('.recovered.'));
const recovered = messages.filter(m => m.fullName.startsWith('.recovered.') && m.fieldsArray.length);
writeFileSync(fileURLToPath(new URL('../docs/Protobuf字段全集.md', import.meta.url)), lines.join('\n'));
writeFileSync(fileURLToPath(new URL('../analysis/schema-descriptor.json', import.meta.url)), JSON.stringify(root.toJSON(), null, 2));
console.log(JSON.stringify({ originalMessages: original.length, recoveredMessagesWithFields: recovered.length,
  originalFields: original.reduce((n, m) => n + m.fieldsArray.length, 0), recoveredFields: recovered.reduce((n, m) => n + m.fieldsArray.length, 0), enums: enums.length }));
