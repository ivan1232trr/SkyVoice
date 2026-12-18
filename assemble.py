# SPDX-License-Identifier: GPL-3.0-or-later
"""Offline Apple Silicon review runtime. No pip, environment mutation or network."""
import hashlib,json,sys,tarfile,zipfile,subprocess,platform,shutil
from pathlib import Path
if platform.machine()!='arm64' or platform.system()!='Darwin': raise SystemExit('Requires an arm64 Mac')
inputs,contents=map(Path,sys.argv[1:])
root=contents/'Resources/PiperRuntime'
notices=contents/'Resources/RuntimeNotices'
pins=Path(__file__).with_name('runtime-lock.json')
items=json.loads(pins.read_text())
for a in items:
    p=inputs/a['name']
    if p.stat().st_size!=a['size'] or hashlib.sha256(p.read_bytes()).hexdigest()!=a['sha256']:
        raise SystemExit('Integrity failure '+p.name)
root.mkdir(parents=True)
notices.mkdir(parents=True)
shutil.copyfile(pins,notices/pins.name)
def write(base,name,data):
    p=base/name
    if not p.resolve().is_relative_to(base.resolve()): raise ValueError(name)
    p.parent.mkdir(parents=True,exist_ok=True)
    with p.open('xb') as f: f.write(data)
with tarfile.open(inputs/items[0]['name']) as tf:
    for m in tf:
        if not m.isfile(): continue
        if m.name.endswith(".pyc"): continue
        n=m.name.removeprefix('python/')
        if n not in ('bin/python3.12','lib/libpython3.12.dylib') and not n.startswith('lib/python3.12/'): continue
        if n.startswith(('lib/python3.12/site-packages/','lib/python3.12/ensurepip/','lib/python3.12/idlelib/','lib/python3.12/tkinter/','lib/python3.12/lib-dynload/_tkinter','lib/python3.12/config-')): continue
        write(root,n,tf.extractfile(m).read())
        if n=='bin/python3.12': (root/n).chmod(0o755)
(root/'bin/python3').symlink_to('python3.12')
shutil.copyfile(root/'lib/python3.12/LICENSE.txt',notices/'CPython-LICENSE.txt')
site=root/'lib/python3.12/site-packages'
for a in items[1:]:
    with zipfile.ZipFile(inputs/a['name']) as z:
        for n in z.namelist():
            if n.endswith('/'): continue
            if Path(n).name.lower().startswith(('license','copying','notice','copyright','thirdpartynotices','authors')):
                write(notices,n,z.read(n))
            if '.data/' in n or n.endswith(('.onnx','.wav','.mp3','.flac','.ogg','.pyc')) or '/tests/' in n: continue
            if n.startswith(('piper_tts/train/','piper_tts/hebrew/','piper_tts/lithuanian/','piper_tts/rules/','piper_tts/templates/','piper_tts/img/','piper_tts/http_server.py','piper_tts/download_voices.py','piper_tts/g2pw_onnx.py','onnxruntime/datasets/')): continue
            write(site,n,z.read(n))
# Sign each remaining Mach-O from the inside out without credentials.
for p in sorted(root.rglob('*')):
    if p.is_symlink() or not p.is_file(): continue
    with p.open('rb') as f: magic=f.read(4).hex()
    if magic in ('cffaedfe','cafebabe','cafebabf','feedfacf'):
        subprocess.run(['lipo','-verify_arch','arm64',p],check=True)
        subprocess.run(['codesign','-f','-s','-',p],check=True,stderr=subprocess.PIPE)
        subprocess.run(['codesign','--verify','--strict',p],check=True)
print('Verified inputs and ad hoc signed runtime')
