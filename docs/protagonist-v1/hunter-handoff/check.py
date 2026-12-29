"""Preflight the stage I handoff in the current directory. Python 3, stdlib only."""
import json
import struct
from pathlib import Path

template = json.loads(Path(__file__).with_name('anchors.template.json').read_text(encoding='utf-8-sig'))
errors = []
def require(test, message):
    if not test:
        errors.append(message)

def inspect():
    data = json.loads(Path('anchors.json').read_text(encoding='utf-8-sig'))
    w, h = data['canvas']
    if not all(type(n) is int and n > 0 for n in (w,h)):
        raise ValueError('invalid canvas')
    for k in ('origin','facing','armed_replace'):
        require(data.get(k)==template[k], 'check '+k)
    base = template['unarmed_back_to_front']
    require(sorted(data['unarmed_back_to_front'])==sorted(base), 'check base layer names')
    for k in template['points']:
        p = data['points'].get(k)
        require(isinstance(p,list) and len(p)==2 and all(type(v) in (float,int) and 0<=v<lim for v,lim in zip(p,(w,h))), 'invalid point '+k)
    for name in ['master.png']+['layers/'+x+'.png' for x in base+['far_grip','cleaver']]:
        try:
            with open(name,'rb') as f:
                head=f.read(33)
            require(head[:8]==bytes.fromhex('89504e470d0a1a0a') and head[12:16]==b'IHDR' and head[16:26]==struct.pack('>IIBB',w,h,8,6), name+': expected canvas-sized RGBA8 PNG')
        except OSError:
            errors.append('missing '+name)
    for name in ['anchors.png','check.jpg']:
        require(Path(name).is_file(), 'missing '+name)

try:
    inspect()
except (KeyError,ValueError,AttributeError,TypeError,OSError) as e:
    errors.append(str(e))
if errors:
    raise SystemExit('\n'.join(errors))
print('Headers, names and point ranges OK. Inspect alpha, rig and composite visually.')
