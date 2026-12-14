import json
import os
from pathlib import Path
import subprocess
import sys

if not __debug__:
    raise RuntimeError('Enable assertions')
root = Path(sys.argv[1])
dt, dn = root/'dt', root/'dn'
stock, fm, converter = map(os.environ.get, ('DT','DN','TAKTONE'))
core, native = [next(folder.glob('core-*.elemod')) for folder in (dt,dn)]
seq = next(dn.glob('seq-events-*.elemod'))
slides = dt/'slide-trigs-1.0.0.elemod'
scenes = dt/'taktone-scenes-1.0.0.elemod'
digitone = dn/'slide-trigs-dn1-1.0.0.elemod'
env = dict(os.environ, PYTHONPATH=os.environ['SDK'])
def cli(tool, *args, reject=None):
    result = subprocess.run([sys.executable,'-m','elekloader.'+tool,*args],
                            env=env, capture_output=True, text=True)
    if reject:
        assert result.returncode and reject in (result.stdout+result.stderr), result
        print('Rejected', reject)
    elif result.returncode:
        raise RuntimeError(result.stdout+result.stderr)
    return result.stdout

for package, base, deps in [(slides,stock,[core]),(digitone,fm,[native,seq]),(scenes,None,[])]:
    args = ['--stock',base] if base else []
    for dep in deps:
        args.extend(['--with',dep])
    lint = cli('lint',package,'--json',*args)
    assert json.loads(lint)['ok']
    package.with_suffix('.lint.json').write_text(lint)

for i, mods in enumerate([[slides],[slides],[scenes],[scenes,slides],[slides,scenes],[seq,digitone]]):
    folder = root/str(i)
    folder.mkdir()
    base, loader = (fm,native) if i==5 else (stock,core)
    target = 'taktone' if 1<=i<=4 else ''
    code = f'RC0{i}'
    name = {2:'Scenes-',3:'Scenes-Slides-'}.get(i,'')
    image = folder/(name+code+'.syx')
    args = ['--converter',target] if target else []
    for mod in [loader,*mods]:
        args.extend(['--mod',mod])
    cli('patch','--stock',base,*args,'--version',code,'--out',image)
    subprocess.run(['node','web.mjs',base,image,code,target,loader,*mods],check=True)
    if i in (1,2,3):
        subprocess.run([sys.executable,converter+'/patch.py',image,'--digitakt',stock,
                        '--digitone',fm,'--out',folder/'out'],check=True)
        if i==1:
            subprocess.run([sys.executable,'slides/verify_conversion.py',folder/'out',image,code],
                           env=dict(os.environ,PYTHONPATH=converter+"/internal"),check=True)
        else:
            for mod in [loader,*mods]:
                (folder/mod.name).symlink_to(mod)
            (folder/'lint.json').write_text(cli('lint',*mods,'--json'))
            subprocess.run([sys.executable,'verify.py',folder, *(['--combined'] if i==3 else [])],
                           cwd='scenes',env=dict(os.environ,PYTHONPATH=converter+'/internal'),check=True)

def reject(base, mods, reason):
    args = ['--stock',base,'--check']
    for mod in mods:
        args.extend(['--mod',mod])
    cli('patch',*args,reject=reason)

reject(stock,[core,scenes],"requires converter 'taktone'")
reject(stock,[core,digitone],'made for Digitone')
reject(fm,[native,slides],'made for Digitakt')
reject(fm,[native,digitone],'seq-events')
collision = root/'collision.elemod'
copy = json.loads(slides.read_text())
copy['id'] = 'collision'
collision.write_text(json.dumps(copy))
reject(stock,[core,slides,collision],'both export')
