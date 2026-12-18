"""Check the actual packages and linked pointers before staging release assets."""
import hashlib
import json
import os
from pathlib import Path
import shutil
import sys
from elekloader.syx import Syx

if not __debug__:
    raise RuntimeError('Enable assertions')
root = Path(sys.argv[1])
assets = root/'assets'
packages = {}
digest = lambda path: hashlib.sha256(path.read_bytes()).hexdigest()
for src, key, title, device, osver, minimum, qualifier in [
    ('slides/mod','slide-trigs','Slide Trigs','digitakt','1.54','4.1','digitakt-mk1'),
    ('slides/dn1','slide-trigs-dn1','Slide Trigs','digitone','1.43','5.1','digitone-mk1'),
    ('scenes/mod','taktone-scenes','taktone-scenes','digitakt','1.54','4.5','taktone-core')]:
    native = device == 'digitone'
    version = '1.0.1' if key == 'taktone-scenes' else '1.0.0'
    path = root/('dn' if native else 'dt')/(key+'-'+version+'.elemod')
    doc = json.loads(path.read_text())
    source = Path(src)
    manifest = json.loads((source/'mod.json').read_text())
    for obj in [doc,manifest]:
        assert (obj['id'], obj['title'], obj['version']) == (key,title,version)
        assert obj['requires'] == (['core','seq-events'] if native else ['core'])
        assert obj['resources']['core'] == minimum
        assert obj.get('converter') == ('taktone' if key=='taktone-scenes' else None)
        target = obj.get('target',obj)
        assert (target['device'],target['os']) == (device+'-mk1',osver)
    assert doc['target']['syx_sha256'] == digest(Path(os.environ['DN' if native else 'DT']))
    assert doc['build']['sources'] == {f:digest(source/f) for f in manifest['sources']}
    name = title.lower().replace(' ','-')+'-'+version+'-'+qualifier+'-os'+osver+'.elemod'
    packages[key] = (path,doc,name)

for i in range(6):
    image = next((root/str(i)).glob('*.syx'))
    info = json.loads(Path(str(image)+'.json').read_text())
    symbols = json.loads(Path(str(image)+'.map.json').read_text())
    main = Syx.load(image).section(3)
    for entry in info['mods']:
        if entry['id'] not in packages:
            continue
        path,mod,_ = packages[entry['id']]
        assert entry['sha256'] == digest(path)
        if not mod['weak']:
            continue
        addr = lambda name: int(symbols[name],16)
        anchor = 'macro_frame' if entry['id']=='taktone-scenes' else 'slide_rsite'
        start = addr(anchor)-mod['symbols'][anchor][1]
        pos = addr('__run_load')-0x40000400+start-addr('__run_start')
        for weak in mod['weak']:
            refs = [r for r in mod['relocs'] if r[3]=='sym:'+weak]
            assert refs, weak
            expected = addr(weak if weak in symbols else 'core_zero')
            for section, offset, kind, _, add in refs:
                assert (section,kind)==('.run','abs32')
                at = pos+offset
                assert int.from_bytes(main[at:at+4],'big') == expected+add, (i,weak)
    print('Verified linked packages and optional symbols',i)

assets.mkdir()
for path,_,name in packages.values():
    shutil.copyfile(path,assets/name)
    assert digest(path)==digest(assets/name)
    print(digest(path),name)
