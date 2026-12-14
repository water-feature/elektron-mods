"""Feed the actual MNM 1.0 payload's 12 UI descriptors to the host ramp test."""
import os, sys, base64, hashlib, json, struct, subprocess, tempfile
from pathlib import Path

root = Path(__file__).resolve().parent
sdk = Path(os.environ['SDK'])
mod = json.loads(Path(sys.argv[1]).read_text())
payload = base64.b64decode(mod['ext_payload'])
assert hashlib.sha256(payload).hexdigest() == mod['build']['ext_payload_sha256']
addresses = json.loads(Path(sys.argv[2]).read_text())['defsym']
lines = []
for name, addr in addresses.items():
    if not name.startswith('UI_'):
        continue
    base = int(addr,16)-0x43580000
    assert payload[base+616] == 1
    for k in range(15):
        p = base+16+40*k
        label, longname = struct.unpack_from('>II',payload,p)
        longname = payload[longname-0x43580000:].split(b'\0',1)[0].decode() if longname else ''
        label = payload[label-0x43580000:].split(b'\0',1)[0].decode() if label else ''
        low, high = struct.unpack_from('>ii',payload,p+20)
        lines.append('{%s,%s,%d,%d,%d},' % (json.dumps(label),json.dumps(longname),payload[p+17],low,high))
assert len(lines)==180
with tempfile.TemporaryDirectory() as d:
    Path(d,'knobs.inc').write_text('\n'.join(lines))
    exe = Path(d,'check')
    subprocess.run(['cc','-std=c11','-Wall','-Wextra','-Werror','-I'+str(sdk/'elekloader/sdk/include'),
                    '-I'+d,str(root/'test_mnm.c'),'-o',exe],check=True)
    subprocess.run([exe],check=True)
