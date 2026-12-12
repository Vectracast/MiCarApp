#!/usr/bin/env python3
"""Index exact initializer IID literals and AOT protocol parsing evidence."""
from pathlib import Path
import re,json,collections
ROOT=Path(__file__).resolve().parents[1]
BASE=ROOT/'analysis/flutter-aot'
objects=(BASE/'objs.txt').read_text()
enums={}
for m in re.finditer(r'Obj!(\w+)@(\w+) : \{\s+Super!_Enum : \{\s+off_8: int\(([^)]+)\),\s+off_10: "([^"]+)"',objects):
    enums[m[1]+'@'+m[2]]={'type':m[1],'ordinal':m[3],'name':m[4]}
registry={}; candidates=[]; groups={}
for name in ['device_const','iot_device_const']:
    path=BASE/f'asm/padapp/const/{name}.dart';s=path.read_text()
    matches=list(re.finditer(r'^  static ([^\n{]+?) (\w+)\([^\n]*\) \{\n([\s\S]*?)^  }',s,re.M))
    for m in matches:
        classes=list(re.finditer(r'^(?:abstract )?class (\w+)',s[:m.start()],re.M))
        if not classes: continue
        cl=classes[-1][1]
        body=m[3];iids=sorted(set(re.findall(r'// 0x[0-9a-f]+: r\d+ = "(\d+\.\d+\.\d+)"',body)))
        key=f'{name}.{cl}.{m[2]}'
        source={'path':str(path.relative_to(ROOT)),'line':s[:m.start()].count('\n')+1,'address':re.search(r'addr: (0x[\da-f]+)',body)[1]}
        if not iids:
            refs=list(dict.fromkeys(re.findall(r'Field <(\w+\.\w+)>',body)))
            if refs:groups[key]={'references':refs,**source}
            continue
        if len(iids)!=1:
            candidates.append({'key':key,'iids':iids,**source});continue
        model=m[1];kind='property' if model.startswith('PropStateModel') else 'action' if 'Action' in model else 'event' if 'Event' in model else 'unclassified'
        enumrefs=[enums[k] for k in re.findall(r'Obj!((?:DeviceType|SpecVersion)@[\da-f]+)',body) if k in enums]
        literals={}
        for lm in re.finditer(r'// 0x[\da-f]+: r(\d+) = ("[^"]*"|-?\d+(?:\.\d+)?|true|false)\n(?:(?!// 0x).)*?// 0x[\da-f]+: StoreField: r\d+->field_([\da-f]+) = r\1',body,re.S):
            try:literals[lm[3]]=json.loads(lm[2])
            except ValueError:pass
        registry[key]={'name':m[2],'class':cl,'iid':iids[0],'kind':kind,'dartType':model,
                       'deviceType':next((e['name'] for e in enumrefs if e['type']=='DeviceType'),None),
                       'specVersion':next((e['name'] for e in enumrefs if e['type']=='SpecVersion'),None),
                       'initializerLiteralsByFieldOffset':literals,**source}
        if model == 'AicrActionSpecModel':
            registry[key]['ddfId']=literals.get('13')
            registry[key]['parameterNames']=list(dict.fromkeys(re.findall(r'// 0x[\da-f]+: r17 = "([^"\n]+)"',body)))

ddf={}
for path in sorted((BASE/'asm/padapp/utils/dynamic_ddf_parse/codec').rglob('*.dart')):
    s=path.read_text();strings=list(dict.fromkeys(re.findall(r'// 0x[\da-f]+: r\d+ = "([^"\n]+)"',s)))
    ddf[str(path.relative_to(ROOT))]=strings
http=[]
for path in sorted((BASE/'asm/padapp/services').glob('*.dart')):
    s=path.read_text()
    for m in re.finditer(r'^  ([^\n{]+)\{\n([\s\S]*?)^  }',s,re.M):
        urls=sorted(set(re.findall(r'"(https?://[^"\n]+)"',m[2])))
        if not urls:continue
        calls=list(dict.fromkeys(re.findall(r'\[package:padapp/services/api_service\.dart\] ApiService::(\w+)',m[2])))
        strings=list(dict.fromkeys(re.findall(r'// 0x[\da-f]+: r\d+ = "([^"\n]+)"',m[2])))
        http.append({'path':str(path.relative_to(ROOT)),'line':s[:m.start()].count('\n')+1,'function':m[1].strip(),'urls':urls,'apiCalls':calls,'stringLiterals':strings})

report={'dartVersion':'3.3.3','snapshot':'ee1eb666c76a5cb7746faf39d0b97547','registry':registry,'ambiguousInitializers':candidates,'groups':groups,'ddfCodecStringKeys':ddf,'httpFunctions':http,'enums':enums}
(ROOT/'analysis/flutter-protocol-inventory.json').write_text(json.dumps(report,ensure_ascii=False,indent=2))
(ROOT/'nodejs/src/capabilities.json').write_text(json.dumps(registry,ensure_ascii=False,indent=2))
lines=['# Flutter AOT 业务 IID 全表','','由 Dart 3.3.3 snapshot 的 AOT 初始化函数恢复。这里是 **应用内置映射**，是否存在、是否可写、取值范围须与目标设备 DDF 对照。','','每条只收录初始化函数里唯一的三段 IID 字符串；多 IID/分支候选留在 `analysis/flutter-protocol-inventory.json`。不把普通文案和版本号混入表中。','','表中 SpecVersion 的 v1_0/v2_0 是应用业务模型版本，不能据此将请求改成 Spec JSON v2。数字初始常量包含 Dart Smi 表示，未直接当作业务枚举或范围。','','| 名称（Node registry key） | IID | 类别 | 设备 | Dart 类型 | 模型 SpecVersion | AOT 地址 |','| --- | --- | --- | --- | --- | --- | --- |']
for key,row in registry.items():lines.append(f'| `{key}` | {row["iid"]} | {row["kind"]} | {row["deviceType"] or "未确定"} | {row["dartType"]} | {row["specVersion"] or "未显式赋值"} | [{row["address"]}](../{row["path"]}) |')
lines+=['','## DDF 编解码键','','以下字符串从具体 codec 函数提取；列表可能含解析错误说明或数据类型名，不应直接当作严格 JSON Schema。','']
for path,keys in ddf.items():lines.append(f'- `{Path(path).name}`：'+', '.join('`'+k+'`' for k in keys))
(ROOT/'docs/Flutter业务IID全表.md').write_text('\n'.join(lines)+'\n')
print(json.dumps({'namedIids':len(registry),'kinds':dict(collections.Counter(r['kind'] for r in registry.values())),'ambiguous':len(candidates),'groups':len(groups),'httpFunctions':len(http)},ensure_ascii=False))
