"""Keep the original Quaternius rig, rest pose and selected clips. No re-sampling."""
from pathlib import Path
import json
import struct

art = Path(__file__).resolve().parent
data = (art/'cc0/qa-wolf.glb').read_bytes()
length = struct.unpack_from('<I', data, 12)[0]
src = json.loads(data[20:20+length])
binary = data[28+length:]
keep = {'Attack', 'Gallop', 'Gallop_Jump', 'Idle', 'Idle_2_HeadLow',
        'Idle_HitReact_Left', 'Walk', 'Jump_ToIdle'}
src['animations'] = [a for a in src['animations'] if a['name'].split('|')[-1] in keep]
assert len(src['animations']) == len(keep)
accessors, views, buf = [], [], bytearray()
used, indices = {}, {}

def copy_access(index):
    if index in indices:
        return indices[index]
    acc = src['accessors'][index].copy()
    vid = acc['bufferView']
    if vid not in used:
        view = src['bufferViews'][vid].copy()
        offset = view.get('byteOffset', 0)
        view['byteOffset'] = len(buf)
        buf.extend(binary[offset:offset+view['byteLength']])
        buf.extend(bytes(-len(buf)%4))
        used[vid] = len(views)
        views.append(view)
    acc['bufferView'] = used[vid]
    indices[index] = len(accessors)
    accessors.append(acc)
    return indices[index]

for mesh in src['meshes']:
    for prim in mesh['primitives']:
        prim['attributes'] = {k:copy_access(v) for k,v in prim['attributes'].items()}
        prim['indices'] = copy_access(prim['indices'])
for skin in src['skins']:
    skin['inverseBindMatrices'] = copy_access(skin['inverseBindMatrices'])
for clip in src['animations']:
    clip['name'] = clip['name'].split('|')[-1]
    for sampler in clip['samplers']:
        for field in ['input','output']:
            sampler[field] = copy_access(sampler[field])
for m in src['materials']:
    m['doubleSided'] = False
    pbr = m['pbrMetallicRoughness']
    pbr['roughnessFactor'] = .91
    if m['name'] == 'Eyes_Black':
        m['emissiveFactor'] = [.9,.33,.035]
    if m['name'] == 'Main':
        pbr['baseColorFactor'] = [.093,.122,.164,1.]
    if m['name'] == 'Main_Light':
        pbr['baseColorFactor'] = [.5,.49,.42,1.]
src.update(accessors=accessors,bufferViews=views,buffers=[{'byteLength':len(buf)}])
chunk = json.dumps(src, separators=(',',':')).encode()
chunk += b' '*(-len(chunk)%4)
header = struct.pack('<4sIII4s',b'glTF',2,28+len(chunk)+len(buf),len(chunk),b'JSON')
dest = art.parent/'assets/WildWolf.glb'
dest.write_bytes(header+chunk+struct.pack('<I4s',len(buf),b'BIN\0')+buf)
print(dest, dest.stat().st_size, 'bytes')

