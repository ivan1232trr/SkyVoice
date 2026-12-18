# SPDX-License-Identifier: GPL-3.0-or-later
"""Explicit developer download. Never invoked by the app or offline build."""
from pathlib import Path
import subprocess,json,hashlib,concurrent.futures,sys,tempfile
def fetch(a):
    out=Path(sys.argv[1])/a['name']
    if out.exists():
        assert hashlib.sha256(out.read_bytes()).hexdigest()==a['sha256']
        return
    with tempfile.TemporaryDirectory(dir=out.parent) as d:
        tmp=Path(d)/'input'
        subprocess.run(['curl','--proto','=https','--max-time','180','--retry','2','-fsSL',a['url'],'-o',tmp],check=True)
        if tmp.stat().st_size!=a['size'] or hashlib.sha256(tmp.read_bytes()).hexdigest()!=a['sha256']:
            raise ValueError('Integrity failure '+out.name)
        tmp.rename(out)
        print('Verified',out.name,flush=True)
with concurrent.futures.ThreadPoolExecutor(4) as pool:
    list(pool.map(fetch,json.loads(Path(__file__).with_name('runtime-lock.json').read_text())))
