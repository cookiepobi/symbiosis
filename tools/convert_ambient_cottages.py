from pathlib import Path
import json,struct,shutil
root=Path('godot/assets/web/models/props')
for p in root.glob('*cabin*261203.glb'):

 raw=p.read_bytes();n=struct.unpack_from('<I',raw,12)[0];doc=json.loads(raw[20:20+n]);binary=bytearray(raw[28+n:]);indices=set()
 if 'KHR_mesh_quantization' not in doc.get('extensionsRequired',[]): continue
 shutil.copy2(p,Path('output/ambient-reference')/p.name)
 for mesh in doc['meshes']:
  for prim in mesh['primitives']: indices.update(prim['attributes'].values())
 for idx in indices:
  a=doc['accessors'][idx];typ=a['componentType']
  if typ==5126:continue
  fmt,sz,den={5120:('b',1,127),5121:('B',1,255),5122:('h',2,32767),5123:('H',2,65535),5125:('I',4,4294967295)}[typ]
  dim=int(a['type'][-1]);v=doc['bufferViews'][a['bufferView']];off=v.get('byteOffset',0)+a.get('byteOffset',0);stride=v.get('byteStride',dim*sz)
  values=[]
  for i in range(a['count']):
   row=struct.unpack_from('<'+fmt*dim,binary,off+i*stride)
   values.extend([max(-1,x/den) for x in row] if a.get('normalized') else row)
  while len(binary)%4:binary.append(0)
  start=len(binary);binary.extend(struct.pack('<'+'f'*len(values),*values));doc['bufferViews'].append({'buffer':0,'byteOffset':start,'byteLength':len(values)*4})
  a['bufferView']=len(doc['bufferViews'])-1;a['byteOffset']=0;a['componentType']=5126
  a['min']=[min(values[j::dim]) for j in range(dim)];a['max']=[max(values[j::dim]) for j in range(dim)];a.pop('normalized',None)
 for key in ['extensionsRequired','extensionsUsed']:
  if key in doc:doc[key]=[x for x in doc[key] if x!='KHR_mesh_quantization']
 doc['buffers'][0]['byteLength']=len(binary);j=json.dumps(doc,separators=(',',':')).encode();j+=b' '*((-len(j))%4);binary+=b'\0'*((-len(binary))%4)
 p.write_bytes(struct.pack('<III',0x46546c67,2,28+len(j)+len(binary))+struct.pack('<II',len(j),0x4e4f534a)+j+struct.pack('<II',len(binary),0x004e4942)+binary)
 print('Dequantized without changing geometry:',p.name)
