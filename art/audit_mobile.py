"""Report actual GLB budgets and Godot's active local import files.
Run from any directory after importing the game. Ignores stale cache entries.
"""
from pathlib import Path
import json
import re
import struct

ROOT = Path(__file__).resolve().parents[1]
ASSETS = ROOT / 'assets'


def glb_info(path):
    with path.open('rb') as f:
        sig, version, size, n, chunk = struct.unpack('<4sIII4s', f.read(20))
        assert sig == b'glTF' and version == 2 and chunk == b'JSON' and size == path.stat().st_size
        doc = json.loads(f.read(n))
    primitives = [p for mesh in doc['meshes'] for p in mesh['primitives']]
    assert all(p.get('mode', 4) == 4 for p in primitives)
    count = sum(doc['accessors'][p['indices'] if 'indices' in p else p['attributes']['POSITION']]['count'] // 3 for p in primitives)
    return count, len(doc.get('materials', [])), len(doc.get('images', []))


def active_cache(path):
    settings = path.with_suffix(path.suffix+'.import').read_text(encoding='utf-8')
    targets = dict(re.findall(r'^path([.]?\w*)="res://([^"]+)"', settings, re.M))
    return ROOT / (targets.get('.s3tc') or targets.get('') or next(iter(targets.values())))


def report():
    print('Name                      Triangles  Mats  Maps    Source B    Cache B (desktop)')
    models, textures = set(), set()
    for src in sorted(ASSETS.glob('*.glb')):
        if src.stem == 'FangYuan_Youth':  # Blender intermediate. The rig is Academy.
            continue
        tris, mats, maps = glb_info(src)
        models.add(active_cache(src))
        maps_used = {active_cache(f.with_suffix('')) for f in ASSETS.glob(src.stem+'_*.import') if f.suffixes[-2] in ('.png','.jpg','.jpeg')}
        textures.update(maps_used)
        total = sum(p.stat().st_size for p in maps_used | {active_cache(src)})
        print(f'{src.stem:24} {tris:9} {mats:5} {maps:5} {src.stat().st_size:11} {total:11}')
        if src.stem == 'GuYue_Hall':
            assert tris <= 15000 and mats == 1 and maps == 1
            assert src.stat().st_size <= 1536*1024
        if src.stem == 'WildWolf':
            assert tris <= 2200 and mats <= 4 and maps == 0 and src.stat().st_size < 512*1024
        if src.stem == 'StoneMacaque':
            assert tris <= 4200 and mats == 1 and maps == 1 and src.stat().st_size < 720*1024
    fx = list((ASSETS/'kenney').glob('*.png'))
    assert len(fx) == 3
    print('Active scene cache bytes:', sum(p.stat().st_size for p in models))
    print('Active model texture bytes:', sum(p.stat().st_size for p in textures))
    print('FX bytes (source, active cache):',sum(p.stat().st_size for p in fx),sum(active_cache(p).stat().st_size for p in fx))


if __name__ == '__main__':
    report()

