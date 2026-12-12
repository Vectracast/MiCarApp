#!/usr/bin/env python3
"""Recover wire schemas from the APK's unminified embedded map810 Nano writers.

Names and scalar encodings come from generated Java, not inferred vehicle semantics.
The audit JSON records unresolved fields; generation fails if any writer is unresolved.
"""
from pathlib import Path
import re
import json

ROOT = Path(__file__).resolve().parents[1]
BASE = ROOT / 'analysis/plugins/map810/sources/com/xiaomi/mis/mip/proto/nano'
OUT = ROOT / 'schemas/recovered'

def end_brace(s, opening):
    depth = 0
    for m in re.finditer(r'"(?:\\.|[^"\\])*"|\'(?:\\.|[^\'\\])*\'|//[^\n]*|/\*[\s\S]*?\*/|[{}]', s[opening:]):
        token = m[0]
        if token == '{': depth += 1
        elif token == '}':
            depth -= 1
            if depth == 0: return opening + m.start()
    raise ValueError('unbalanced braces')

def classes(s):
    result = []
    for m in re.finditer(r'\b(class|interface) (\w+)(?: extends MessageNano)?\s*\{', s):
        opening = s.index('{', m.start())
        result.append({'name': m[2], 'start': m.start(), 'open': opening, 'end': end_brace(s, opening), 'children': []})
    for c in result:
        parents = [p for p in result if p['open'] < c['start'] < p['end']]
        c['parent'] = max(parents, key=lambda p: p['open']) if parents else None
        c['full'] = (c['parent']['full'] + '.' if c['parent'] else '') + c['name']
        if c['parent']: c['parent']['children'].append(c)
    return result

def own_body(s, c):
    body = s[c['open'] + 1:c['end']]
    for child in reversed(c['children']):
        begin = child['start'] - c['open'] - 1
        end = child['end'] - c['open']
        body = body[:begin] + ' ' * (end - begin) + body[end:]
    return body

audit, all_classes = [], set()
files = []
for path in sorted(BASE.glob('*.java')):
    source = path.read_text()
    cls = classes(source)
    files.append((path, source, cls))
    all_classes.update(c['full'] for c in cls)

def type_name(t, c):
    if t in all_classes: return '.recovered.mis.' + t
    context = c
    while context:
        candidate = context['full'] + '.' + t
        if candidate in all_classes: return '.recovered.mis.' + candidate
        context = context['parent']
    raise ValueError(f'Unknown type {t} in {c["full"]}')

for path, source, cls in files:
    for c in cls:
        body = own_body(source, c)
        c['fields'] = []
        c['constants'] = dict(re.findall(r'public static final int (\w+) = (-?\d+);', body))
        declared = dict((name, typ) for typ, name in re.findall(r'public (?!static)([\w.]+(?:\[\])*) (\w+);', body))
        write = re.search(r'public void writeTo\([^)]*\)[^{]*\{', body)
        if not write: continue
        opening = body.index('{', write.start())
        writer = body[opening + 1:end_brace(body, opening)]
        aliases = dict((name, name) for name in declared)
        assignments = re.findall(r'\b(\w+) = (?:this\.)?(\w+)(?:\[[^;]+\])?;', writer)
        for _ in range(8):
            for local, origin in assignments:
                if origin in aliases: aliases[local] = aliases[origin]
        oneofs = {}
        for m in re.finditer(r'public ([\w.]+(?:\[\])*) get(\w+)\(\)\s*\{\s*(?:if \(this\.(\w+Case_) == (\d+)\)|return this\.(\w+Case_) == (\d+) \?)', body):
            oneofs[int(m[4] or m[6])] = {'name': m[2][0].lower() + m[2][1:], 'type': m[1], 'group': (m[3] or m[5])[:-5]}
        for m in re.finditer(r'codedOutputByteBufferNano\.write(\w+)\((\d+), ([^\n]+)\);', writer):
            kind, number, expr = m[1], int(m[2]), m[3]
            scalar = {'Bytes': 'bytes', 'String': 'string', 'Bool': 'bool', 'Int32': 'int32', 'UInt32': 'uint32',
                      'Int64': 'int64', 'UInt64': 'uint64', 'Float': 'float', 'Double': 'double'}
            if number in oneofs and re.search(r'this\.\w+_', expr):
                f = oneofs[number]
                c['fields'].append({'id': number, 'name': f['name'], 'type': type_name(f['type'], c) if kind == 'Message' else scalar[kind], 'oneof': f['group']})
                continue
            token = expr.removeprefix('this.').split('[')[0]
            name = aliases.get(token)
            if name not in declared:
                audit.append({'class': c['full'], 'writer': m[0], 'reason': 'unresolved alias'})
                continue
            typ = declared[name]
            repeated = typ.endswith('[]') and typ != 'byte[]'
            if kind == 'Message':
                wire_type = type_name(typ.removesuffix('[]'), c)
            else:
                wire_type = scalar[kind]
            c['fields'].append({'id': number, 'name': name, 'type': wire_type, 'repeated': repeated})
        c['fields'].sort(key=lambda f: f['id'])
        if len({f['id'] for f in c['fields']}) != len(c['fields']): raise ValueError('duplicate fields')

OUT.mkdir(exist_ok=True)
report = {'provenance': str(BASE.relative_to(ROOT)), 'unresolved': audit,
          'messages': [{'name': c['full'], 'fields': c['fields'], 'constants': c['constants']} for _, _, cls in files for c in cls]}
(ROOT / 'analysis/recovered-nano-audit.json').write_text(json.dumps(report, ensure_ascii=False, indent=2))
if audit:
    print(json.dumps(audit[:30], indent=2))
    raise SystemExit(f'{len(audit)} unresolved writers; inspect audit')

def render(c, indent=''):
    lines = [indent + 'message ' + c['name'] + ' {']
    groups = {}
    for f in c['fields']:
        if f.get('oneof'): groups.setdefault(f['oneof'], []).append(f)
        else:
            unpacked = ' [packed = false]' if f.get('repeated') and f['type'] in ['int32', 'uint32', 'int64', 'uint64', 'float', 'double', 'bool'] else ''
            lines.append(indent + '  ' + ('repeated ' if f.get('repeated') else '') + f['type'] + ' ' + f['name'] + ' = ' + str(f['id']) + unpacked + ';')
    for group, fields in groups.items():
        lines.append(indent + '  oneof ' + group + ' {')
        for f in fields: lines.append(indent + '    ' + f['type'] + ' ' + f['name'] + ' = ' + str(f['id']) + ';')
        lines.append(indent + '  }')
    for child in c['children']: lines.extend(render(child, indent + '  '))
    lines.append(indent + '}')
    return lines

# A single file avoids import cycles among Nano wrapper namespaces.
lines = ['// Reconstructed from embedded map810 generated Java; not an original APK .proto.',
         '// int enum fields retain writer scalar types. Constants: analysis/recovered-nano-audit.json.',
         'syntax = "proto3";', 'package recovered.mis;', '']
for _, _, cls in files:
    for c in cls:
        if not c['parent']: lines.extend(render(c)); lines.append('')
(OUT / 'mis-nano.proto').write_text('\n'.join(lines))
print(f'Recovered {len(report["messages"])} messages/namespaces; {sum(len(c["fields"]) for c in report["messages"])} fields; 0 unresolved writers')
