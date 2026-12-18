"""Static checks against the actual Scenes receivers. No device I/O."""
import hashlib
import json
from pathlib import Path
import sys
from audit_added_code import audit
from panel_patch import syx
from led_patch import LED_MAP

if not __debug__:
    raise RuntimeError("Checks require assertions")
d = Path(sys.argv[1])
combined = '--combined' in sys.argv
version = 'RC03' if combined else 'RC02'
filename = 'Scenes-Slides-RC03.syx' if combined else 'Scenes-RC02.syx'
out = d/'out'
manifest = json.loads(Path('mod/mod.json').read_text())
mod = json.loads((d/'taktone-scenes-1.0.1.elemod').read_text())
report = json.loads((out/'conversion-report.json').read_text())
assert json.loads((d/'lint.json').read_text())['ok']
assert mod['converter'] == 'taktone' and mod['requires'] == ['core']
assert report['base_version'] == '1.54' and report['output_version'] == version
assert not report['conflicts'] and not report['instruction_audit']['errors']
assert report['core_ram'] == {'start':0x47be0000, 'end':0x47be0494}
loader = report['mod_loader']
assert loader['end'] <= report['core_ram']['start']
raw = syx.Syx.load(d/filename)
assert raw.sha256 == report['input_sha256']['modified']
base = 0x40000400
main = raw.section(3)
symbols = mod['symbols']
assert all(int(site['addr'], 16) != 0x400004b2 for site in manifest['sites'])
frame = next(site for site in manifest['sites'] if site.get('target') == 'macro_frame')
at = int(frame['addr'], 16) - base + 2
run = int.from_bytes(main[at:at+4], 'big') - symbols['macro_frame'][1]
def pointer(name):
    section, offset = symbols[name]
    assert section == '.run'
    return (run+offset).to_bytes(4,'big')

checks = []
for receiver, name in report['output_files'].items():
    package = syx.Syx.load(out/name)
    assert package.sha256 == report['output_sha256'][name]
    assert (package.device_id == raw.device_id) == (receiver == 'update')
    image = package.section(3)
    assert hashlib.sha256(image).hexdigest() == report['image_sha256']
    assert image[loader['loader']-base:len(main)] == main[loader['loader']-base:]
    for site in manifest['sites']:
        pos = int(site['addr'],16)-base
        size = len(bytes.fromhex(site['stock']))
        got = image[pos:pos+size]
        assert got == main[pos:pos+size] != bytes.fromhex(site['stock'])
        if site['op'] == 'bytes':
            assert got == bytes.fromhex(site['new'])
        else:
            off = 0 if site['op'] == 'ptr' else 2
            assert got[off:off+4] == pointer(site['target'])
    source = loader['source']-base
    copied = image[source:source+loader['copy_bytes']]
    for event in manifest['subscribe']:
        core_mod = json.loads((d/'core-4.5-os1.54.elemod').read_text())
        ref = next(r for r in core_mod['relocs'] if r[3]=='sym:'+event['event'])
        at = int.from_bytes(copied[ref[1]:ref[1]+4],'big')-loader['start']
        handlers = [copied[i:i+4] for i in range(at,at+32,4)]
        assert pointer(event['fn']) in handlers[:handlers.index(bytes(4))]
        if combined and event['event']=='ev_tick':
            ticks = handlers[:handlers.index(bytes(4))]
    offset = run-loader['start']
    length = mod['sections']['.run']['len']
    code = copied[offset:offset+length]
    end = symbols['panel_done'][1]+2
    assert code[end-2:end] == b'\x4e\x75' and not any(code[end:symbols['taktone_scenes_v1'][1]])
    assert code[-8:] == pointer('macro_pointer')+pointer('scene_edit')
    if combined:
        slides = json.loads((d/'slide-trigs-1.0.0.elemod').read_text())
        ui = json.loads(Path('../slides/mod/mod.json').read_text())
        start = 0x40077f7c-base+2
        sr = int.from_bytes(image[start:start+4],'big')-slides['symbols']['slide_rsite'][1]
        def slide_pointer(name):
            return (sr+slides['symbols'][name][1]).to_bytes(4,'big')
        assert set(ticks)>={pointer('macro_tick'),slide_pointer('slide_tick')}
        for hook in ui['sites']:
            pos = int(hook['addr'],16)-base
            pos += 0 if hook['op']=='ptr' else 2
            assert image[pos:pos+4] == slide_pointer(hook['target'])
        for event in ui['subscribe']:
            assert slide_pointer(event['fn']) in copied
        so = sr-loader['start']
        sc = copied[so:so+slides['sections']['.run']['len']]
        slot = slides['symbols']['slide_overlay_v1'][1]
        assert sc[slot:slot+4] == slide_pointer('redirect_params')
        for module, blob, target, address in [
            (mod,code,'slide_overlay_v1',slide_pointer('slide_overlay_v1')),
            (slides,sc,'taktone_scenes_v1',pointer('taktone_scenes_v1'))]:
            refs = [r for r in module['relocs'] if r[3]=='sym:'+target]
            assert refs
            for section, at, kind, _, add in refs:
                assert section=='.run' and kind=='abs32'
                assert int.from_bytes(blob[at:at+4],'big') == int.from_bytes(address,'big')+add

    # The assembler aligns panel.s to a longword after scene_edit's RTS.
    panel_start = symbols['scene_init'][1]
    text_end = panel_start - 2 if code[panel_start-2:panel_start] == bytes(2) else panel_start
    assert code[text_end-2:text_end] == bytes.fromhex('4e75')
    count, errors = audit(code[:text_end],run)
    n, extra = audit(code[panel_start:end],run+panel_start)
    count += n
    errors += extra
    assert not errors, errors
    panel = image[-0x494:]
    assert panel[420:464] == bytes(LED_MAP)
    assert panel[0x376:0x37c].hex() == '43f947be01a4'
    assert panel[0x3b4:0x3ba].hex() == '45f947be01a4'
    for key,wire in enumerate((38,39,54,55),49):
        assert panel[4*wire:4*wire+4] == bytes(4)
        for value, dest in [(wire,224+4*key),(key,4*wire)]:
            assert bytes([0x70,value,0x23,0xc0])+(0x47be0000+dest).to_bytes(4,'big') in code
    assert image[0x8d1ae:0x8d1c0].hex() == '203c0000200022d8538066fa4e714e714e71'
    checks.append(name)
assert set(report['output_files']) in ({'update', 'install'}, {'update', 'recovery'})
print(f"{count} scene instructions, {len(manifest['sites']) + (len(ui['sites']) if combined else 0)} sites, UI subscriptions, panel and both receivers verified.")
