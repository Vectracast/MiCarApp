#!/usr/bin/env python3
from pathlib import Path
import re, json, hashlib, zipfile, collections

ROOT = Path(__file__).resolve().parents[1]
SOURCES = ROOT / 'analysis/decompiled/sources'
PLUGIN = ROOT / 'analysis/plugins/map810/sources'
data = {'iidOccurrences': [], 'urls': [], 'sentryFields': {}, 'flutter': {}, 'nanoComparison': {}}
for base in [SOURCES / 'com/mi/car/padapp', PLUGIN / 'com/mi/car/padapp']:
    for p in sorted(base.rglob('*.java')):
        for number, line in enumerate(p.read_text().splitlines(), 1):
            if line.startswith('@Metadata'): continue
            for iid in re.findall(r'"(\d{1,3}\.\d{1,3}\.\d{1,3})"', line):
                data['iidOccurrences'].append({'iid': iid, 'path': str(p.relative_to(ROOT)), 'line': number, 'evidence': line.strip()})
            for url in re.findall(r'https?://[^\s"<>]+', line):
                data['urls'].append({'url': url, 'path': str(p.relative_to(ROOT)), 'line': number, 'level': 'string occurrence'})
for p in sorted((SOURCES / 'com/mi/car/padapp/sentry/protocol').glob('*.java')):
    s = p.read_text()
    fields = re.findall(r'@o6\.c\(([^\n]+)\)\s*private final ([\w<>?, ]+) (\w+);', s)
    if fields: data['sentryFields'][p.stem] = [{'jsonKeyExpression': k, 'javaType': t, 'javaField': f} for k, t, f in fields]
strings = (ROOT / 'analysis/native/libapp.strings.txt').read_text()
data['flutter']['iidStringCandidates'] = sorted(set(re.findall(r'^\d{1,3}\.\d{1,3}\.\d{1,3}$', strings, re.M)))
data['flutter']['ddfParserPaths'] = sorted(set(line for line in strings.splitlines() if 'dynamic_ddf_parse' in line))
for number, line in enumerate(strings.splitlines(), 1):
    for url in re.findall(r'https?://[^\s"<>]+', line):
        if 'xiaomiev.com' in url or 'apifox' in url:
            data['urls'].append({'url': url, 'path': 'analysis/native/libapp.strings.txt', 'line': number, 'level': 'AOT string only; method/body not recovered'})
    if any(x in line for x in ['get_properties_v3', 'set_properties_v3', 'action_v3', 'subscribe_properties_v3']):
        data['flutter'].setdefault('specMethodStrings', []).append({'line': number, 'text': line})

# Compare the multiset of writer wire tags/types for each Nano source family.
# Main R8 may remove unused messages, so a match is supportive, not a proof of names.
families = collections.defaultdict(collections.Counter)
for p in (SOURCES / 'ic').glob('*.java'):
    text = p.read_text()
    source = re.search(r'compiled from: (\w+)\.java', text)
    if source:
        for kind, tag in re.findall(r'codedOutputByteBufferNano\.write(\w+)\((\d+),', text): families[source[1]][(kind, int(tag))] += 1
for p in (PLUGIN / 'com/xiaomi/mis/mip/proto/nano').glob('*.java'):
    plugin = collections.Counter((kind, int(tag)) for kind, tag in re.findall(r'codedOutputByteBufferNano\.write(\w+)\((\d+),', p.read_text()))
    main = families.get(p.stem, collections.Counter())
    data['nanoComparison'][p.stem] = {'mainWriterCalls': sum(main.values()), 'pluginWriterCalls': sum(plugin.values()),
        'sameTagTypeMultiset': main == plugin, 'mainOnly': [list(k) + [v] for k, v in (main-plugin).items()], 'pluginOnly': [list(k) + [v] for k, v in (plugin-main).items()]}

(ROOT / 'analysis/protocol-evidence.json').write_text(json.dumps(data, ensure_ascii=False, indent=2))
lines = ['# 字符串与源码证据索引', '', '自动摘录的字符串不等同于完整接口文档。URL 未请求；候选 IID 不等同于已确认能力。', '', '## Java 层 IID 出现位置', '', '| IID | 源码与行号 | 代码 |', '| --- | --- | --- |']
for row in data['iidOccurrences']:
    path, n = row['path'], row['line']
    lines.append(f'| {row["iid"]} | [{path}:{n}](../{path}) | `{row["evidence"].replace("|", "∣")}` |')
lines += ['', '## 云端及资源 URL', '', '| URL | 证据 |', '| --- | --- |']
for row in data['urls']:
    lines.append(f'| `{row["url"].replace("|", "∣")}` | {row["path"]}:{row["line"]}；{row["level"]} |')
lines += ['', '## 主包与插件的 Nano writer 对照', '', '只比较写出字段标签与类型的多重集合；不证明调用启用状态，不证明同名字段语义。', '', '| 家族 | 主包字段写调用 | 插件字段写调用 | 集合相同 |', '| --- | --- | --- | --- |']
for family, row in data['nanoComparison'].items(): lines.append(f'| {family} | {row["mainWriterCalls"]} | {row["pluginWriterCalls"]} | {row["sameTagTypeMultiset"]} |')
(ROOT / 'docs/证据索引.md').write_text('\n'.join(lines) + '\n')
print(json.dumps({'iidOccurrences': len(data['iidOccurrences']), 'urls': len(data['urls']), 'sentryModels': len(data['sentryFields']), 'nanoFamilies': len(data['nanoComparison']), 'sameNanoFamilies': sum(r['sameTagTypeMultiset'] for r in data['nanoComparison'].values())}, ensure_ascii=False))
