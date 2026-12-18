"""Check converted receivers, native shutdown path and Slide Trigs sites."""
import hashlib
import json
import sys
from pathlib import Path
from patch import syx

folder, source = map(Path, sys.argv[1:3])
version = sys.argv[3]
report = json.loads((folder / 'conversion-report.json').read_text())
assert report['output_version'] == version and report['base_version'] == '1.54'
assert not report['conflicts'] and not report['instruction_audit']['errors']
sha = lambda data: hashlib.sha256(data).hexdigest()
assert sha(source.read_bytes()) == report['input_sha256']['modified']
raw = syx.Syx.load(source)
main = raw.section(3)
manifest = json.loads(Path(__file__).with_name('mod').joinpath('mod.json').read_text())
checks = []
assert set(report['output_files']) in ({'update', 'install'}, {'update', 'recovery'})
for receiver in report['output_files']:
    name = report['output_files'][receiver]
    package = syx.Syx.load(folder / name)
    assert package.sha256 == report['output_sha256'][name]
    assert (package.device_id == raw.device_id) == (receiver == 'update')
    image = package.section(3)
    assert sha(image) == report['image_sha256']
    for site in manifest['sites']:
        start = int(site['addr'], 16) - 0x40000400
        size = len(bytes.fromhex(site['stock']))
        assert image[start:start+size] == main[start:start+size] != bytes.fromhex(site['stock'])
    for address, expected in [(0x40001fa6, '1039ec09401e7208c0814e75'),
                              (0x4008d5ae, '203c0000200022d8538066fa4e714e714e71')]:
        start = address - 0x40000400
        assert image[start:start+len(expected)//2] == bytes.fromhex(expected)
    checks.append(f'{package.sha256}  {name}\n')
(folder / 'SHA256SUMS').write_text(''.join(checks))
print('Both receivers, mod sites, save readiness and shutdown copy verified.')
