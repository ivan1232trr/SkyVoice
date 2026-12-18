# SPDX-License-Identifier: GPL-3.0-or-later
"""Audit one built app. Prints relative paths and native dependencies only."""
from pathlib import Path
import subprocess,sys,re
root=Path(sys.argv[1]).resolve()
if not (root/'Contents/Resources/PiperRuntime/bin/python3').is_file(): raise SystemExit('Missing runtime')
count=0
for p in sorted(root.rglob('*')):
    if p.is_symlink():
        if not p.resolve(strict=True).is_relative_to(root): raise ValueError(p)
        continue
    if not p.is_file(): continue
    if p.suffix.lower() in ('.onnx','.wav','.mp3','.flac','.ort','.ckpt','.whl','.pyc','.pem','.key','.tflite','.pth','.ogg','.safetensors','.zip'): raise ValueError(p)
    data=p.read_bytes()
    if str(Path.home()).encode() in data: raise ValueError('personal path '+str(p.relative_to(root)))
    if data[:4].hex() not in ('cffaedfe','cafebabe','cafebabf','feedfacf'): continue
    count+=1
    def run(*args):
        return subprocess.check_output([*args,str(p)],text=True)
    run('codesign','--verify','--strict')
    run('lipo','-verify_arch','arm64')
    deps=[line.strip().split(' (compatibility')[0] for line in run('otool','-arch','arm64','-L').splitlines()[1:]]
    # otool -L also lists a dylib's own install name, which is not a dependency.
    ids=run('otool','-arch','arm64','-D').splitlines()[1:]
    if ids and deps and deps[0]==ids[0]: deps=deps[1:]
    if any(not d.startswith(('/usr/lib/','/System/Library/','@loader_path/','@rpath/','@executable_path/')) for d in deps): raise ValueError((p,deps))
    info=run('otool','-arch','arm64','-l')
    paths=re.findall(r'cmd LC_RPATH\s+cmdsize \d+\s+path (.+?) \(offset',info)
    if any(not s.startswith(('/System/Library/','/usr/lib/','@loader_path','@executable_path')) for s in paths): raise ValueError((p,paths))
    mins=re.findall(r'\bminos (\d+(?:\.\d+)+)',info)
    if not mins or any(tuple(map(int,(v.split('.')+['0'])[:2]))>(14,0) for v in mins): raise ValueError((p,mins))
    print(p.relative_to(root),mins,ids,paths,deps,sep='\t')
print('PASS',count,'arm64 Mach-O files')
