# SPDX-License-Identifier: GPL-3.0-or-later
"""Review upstream metadata only. No artifact downloads."""
import subprocess,json,sys
def metadata(url):
    return json.loads(subprocess.check_output(['curl','--max-time','60','--retry','2','-fsSL',url]))
base='https://api.github.com/repos/astral-sh/python-build-standalone/releases/tags/20261215'
name='cpython-3.12.16+20261215-aarch64-apple-darwin-install_only_stripped.tar.gz'
asset,=[a for a in metadata(base)['assets'] if a['name']==name]
assert asset['browser_download_url']=='https://github.com/astral-sh/python-build-standalone/releases/download/20261215/'+name.replace('+','%2B')
pins=[dict(name=name,url=asset['browser_download_url'],sha256=asset['digest'].split(':')[1],size=asset['size'],source=base)]
for spec,tag in [
 ('piper-tts/1.9.2','cp39-abi3-macosx_11_0_arm64'),
 ('onnxruntime/1.32.0','cp312-cp312-macosx_14_0_arm64'),
 ('numpy/2.5.5','cp312-cp312-macosx_14_0_arm64'),
 ('protobuf/7.37.0','cp310-abi3-macosx_10_9_universal2'),
 ('flatbuffers/26.12.11','py3-none-any'),
 ('packaging/26.4','py3-none-any'),
 ('pathvalidate/3.3.1','py3-none-any')]:
    url='https://pypi.org/pypi/'+spec+'/json'
    name=spec.replace('-','_').replace('/','-')+'-'+tag+'.whl'
    a,=[i for i in metadata(url)['urls'] if i['filename']==name and not i['yanked']]
    assert a['url'].startswith('https://files.pythonhosted.org/packages/') and a['url'].endswith('/'+name)
    pins.append(dict(name=name,url=a['url'],sha256=a['digests']['sha256'],size=a['size'],source=url))
print(json.dumps(pins,indent=2))
