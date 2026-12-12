#!/usr/bin/env python3
"""Extract protocol inputs without executing any bundled APK or document."""
from pathlib import Path
import argparse, hashlib, zipfile, io, json, subprocess

parser = argparse.ArgumentParser()
parser.add_argument('apk', type=Path)
parser.add_argument('--jadx', help='Optional path to jadx executable')
args = parser.parse_args()
root = Path(__file__).resolve().parents[1]
output = root / 'analysis/extracted'
output.mkdir(parents=True, exist_ok=True)
def sha(data): return hashlib.sha256(data).hexdigest()
def save(path, data):
    path.parent.mkdir(parents=True, exist_ok=True)
    path.write_bytes(data)

blob = args.apk.read_bytes()
report = {'apk': args.apk.name, 'sha256': sha(blob), 'embeddedApks': [], 'members': []}
with zipfile.ZipFile(io.BytesIO(blob)) as apk:
    for entry in apk.infolist():
        report['members'].append({'path': entry.filename, 'size': entry.file_size, 'crc32': f'{entry.CRC:08x}'})
        name = entry.filename
        if name.endswith('.proto'): save(root / 'schemas' / name, apk.read(name))
        if name.endswith(('.dex', '.so')) or name == 'AndroidManifest.xml': save(output / name, apk.read(name))
    def embedded(z, archiveName, depth=0):
        if depth > 3: return
        for name in z.namelist():
            if name.endswith('.apk'):
                data = z.read(name)
                dest = output / 'embedded' / Path(name).name
                save(dest, data)
                child = zipfile.ZipFile(io.BytesIO(data))
                report['embeddedApks'].append({'parent': archiveName, 'entry': name, 'file': str(dest.relative_to(root)), 'sha256': sha(data),
                    'dex': [{'path': i.filename, 'size': i.file_size} for i in child.infolist() if i.filename.endswith('.dex')],
                    'schemas': [n for n in child.namelist() if n.endswith('.proto')]})
                if args.jadx:
                    stem=Path(name).stem
                    canonical={'bridge-plugin-map810-release':'map810','bridge-plugin-map650-release':'map650'}.get(stem,stem)
                    target = root / 'analysis/plugins' / canonical
                    with (output / (Path(name).stem + '.jadx.log')).open('w') as log:
                        result = subprocess.run([args.jadx, '--no-res', '-d', str(target), str(dest)], stdout=log, stderr=subprocess.STDOUT)
                    report['embeddedApks'][-1]['jadxExitCode'] = result.returncode
            elif name.endswith('.zip') and depth < 3:
                try: embedded(zipfile.ZipFile(io.BytesIO(z.read(name))), archiveName + '/' + name, depth + 1)
                except zipfile.BadZipFile: pass
    embedded(apk, args.apk.name)
    if args.jadx:
        with (root / 'analysis/jadx.log').open('w') as log:
            result = subprocess.run([args.jadx, '--no-res', '-d', str(root / 'analysis/decompiled'), str(args.apk)], stdout=log, stderr=subprocess.STDOUT)
        report['jadxExitCode'] = result.returncode
    libapp = output / 'lib/arm64-v8a/libapp.so'
    native = root / 'analysis/native'; native.mkdir(exist_ok=True)
    with (native / 'libapp.strings.txt').open('wb') as f:
        subprocess.run(['strings', '-a', str(libapp)], stdout=f, check=True)
(root / 'analysis/extraction-manifest.json').write_text(json.dumps(report, ensure_ascii=False, indent=2))
print(json.dumps({'sha256': report['sha256'], 'embeddedApks': len(report['embeddedApks']), 'destination': str(output)}, ensure_ascii=False))
