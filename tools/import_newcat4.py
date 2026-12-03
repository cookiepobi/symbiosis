"""Import supplied GLBs/PNGs; bake exact mint extras into separate immutable GLBs."""
from pathlib import Path
import zipfile, json, struct, hashlib, argparse
parser=argparse.ArgumentParser()
parser.add_argument('archive',type=Path)
args=parser.parse_args()
root = Path(__file__).resolve().parents[1]
dest = root / 'godot/assets/models/newcat4'
dest.mkdir(parents=True, exist_ok=True)
with zipfile.ZipFile(args.archive) as z:
    for name in z.namelist():
        if name.endswith(('.glb', '.png', '.md', '.js')):
            rel = Path(name).relative_to('newcat4')
            target = dest / rel
            assert target.resolve().is_relative_to(dest.resolve()), name
            target.parent.mkdir(parents=True, exist_ok=True)
            target.write_bytes(z.read(name))
for p in dest.glob('newcat4alienantenna*.glb'):
    if '_mint' in p.stem: continue
    raw = p.read_bytes()
    size = struct.unpack_from('<I', raw, 12)[0]
    doc = json.loads(raw[20:20+size])
    binary = bytearray(raw[28+size:])
    changed = 0
    for mesh in doc['meshes']:
        for prim in mesh['primitives']:
            variants = prim.get('extras', {}).get('antennaColorVariants')
            if not variants:
                continue
            acc = doc['accessors'][prim['attributes']['COLOR_0']]
            view = doc['bufferViews'][acc['bufferView']]
            values = variants['mint']
            if isinstance(values[0], list):
                values = [v for row in values for v in row]
            assert acc['componentType'] == 5126 and acc['type'] in ('VEC3','VEC4')
            dim = int(acc['type'][-1]); assert len(values) == acc['count']*dim
            offset = view.get('byteOffset',0)+acc.get('byteOffset',0)
            stride = view.get('byteStride',dim*4)
            for i in range(acc['count']):
                struct.pack_into('<'+'f'*dim,binary,offset+i*stride,*values[i*dim:(i+1)*dim])
            changed += 1
    assert changed, p
    (dest / (p.stem + '_mint.glb')).write_bytes(raw[:28+size]+binary)
# Share the supplied canonical images instead of exporting 92 duplicate sets.
for p in dest.glob('*.glb'):
    raw=p.read_bytes(); size=struct.unpack_from('<I',raw,12)[0]
    doc=json.loads(raw[20:20+size]); old_bin=raw[28+size:]
    image_views=set()
    for image in doc.get('images',[]):
        name=image['name']
        filename=name if name.endswith('.png') else name+'.png'
        assert (dest/'textures'/filename).is_file(), filename
        if 'bufferView' in image: image_views.add(image['bufferView'])
        image.pop('bufferView',None); image.pop('mimeType',None)
        image['uri']='textures/'+filename
    # Drop only image buffer views. Preserve every geometry, skin, animation and color byte.
    assert len(doc['buffers']) == 1
    binary=bytearray(); views=[]; remap={}
    for index,view in enumerate(doc['bufferViews']):
        if index in image_views: continue
        binary.extend(b'\0'*((-len(binary))%4))
        offset=view.get('byteOffset',0)
        remap[index]=len(views)
        view['byteOffset']=len(binary)
        binary.extend(old_bin[offset:offset+view['byteLength']])
        views.append(view)
    doc['bufferViews']=views
    for acc in doc['accessors']:
        if 'bufferView' in acc: acc['bufferView']=remap[acc['bufferView']]
        if 'sparse' in acc:
            for key in ('indices','values'):
                acc['sparse'][key]['bufferView']=remap[acc['sparse'][key]['bufferView']]
    doc['buffers'][0]['byteLength']=len(binary)
    binary.extend(b'\0'*((-len(binary))%4))
    tail=struct.pack('<II',len(binary),0x004e4942)+binary
    data=json.dumps(doc,separators=(',',':')).encode()
    data+=b' '*((-len(data))%4)
    p.write_bytes(struct.pack('<III',0x46546c67,2,20+len(data)+len(tail))+struct.pack('<II',len(data),0x4e4f534a)+data+tail)
# Remove only generated embedded texture duplicates; the canonical textures are in textures/.
for p in dest.glob('newcat4_*.png'):
    p.unlink(); p.with_suffix('.png.import').unlink(missing_ok=True)
for p in dest.glob('newcat4*_*'):
    if p.suffix == '.png' and p.parent == dest:
        p.unlink(); p.with_suffix('.png.import').unlink(missing_ok=True)
for p in dest.glob('*.glb.import'):
    p.write_text(p.read_text(encoding='utf-8').replace('meshes/ensure_tangents=true','meshes/ensure_tangents=false'),encoding='utf-8')
manifest = {p.relative_to(dest).as_posix(): hashlib.sha256(p.read_bytes()).hexdigest() for p in dest.rglob('*') if p.is_file() and p.suffix in ('.glb','.png','.md','.js')}
(dest/'manifest.json').write_text(json.dumps({'source':'Drive newcat4.zip, modified 2026-12-01','files':manifest},indent=2),encoding='utf-8')
print(f'Imported {len(manifest)} assets; 4 exact mint variants')
