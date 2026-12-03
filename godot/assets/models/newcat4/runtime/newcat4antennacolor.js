// Call after GLTFLoader/SkeletonUtils cloning and whenever the coat look changes.
// Each instance receives its own color buffer, so other cats keep their colors.
const ownedMeshes=new WeakSet();
const toLinear=v=>v<=.04045?v/12.92:((v+.055)/1.055)**2.4;
const mint=[174,227,222].map(v=>toLinear(v/255));
function fallbackPalette(attribute){
 const lime=Array.from(attribute.array),stride=attribute.itemSize,count=attribute.count;
 let mean=0;for(let i=0;i<count;i++)mean+=lime[i*stride]*.2126+lime[i*stride+1]*.7152+lime[i*stride+2]*.0722;
 mean=Math.max(mean/count,1e-8);const colors=lime.slice();
 for(let i=0;i<count;i++){const o=i*stride,k=(lime[o]*.2126+lime[o+1]*.7152+lime[o+2]*.0722)/mean;for(let c=0;c<3;c++)colors[o+c]=Math.min(1,mint[c]*k)}
 return{lime,mint:colors,mintLook:'special_1'};
}
export function applyAntennaColor(scene,look,enabled=true){
 let changed=0;
 scene.traverse(p=>{
  if(!p.isMesh)return;const color=p.geometry.getAttribute('color');if(!color)return;
  let variants=p.geometry.userData.antennaColorVariants;
  const materials=Array.isArray(p.material)?p.material:[p.material];
  if(!variants&&!materials.some(m=>m?.name?.toLowerCase().includes('crown to feeler')))return;
  if(!ownedMeshes.has(p)){
   p.geometry=p.geometry.clone();ownedMeshes.add(p);
   if(!variants?.lime)variants=fallbackPalette(p.geometry.getAttribute('color'));
   p.geometry.userData.antennaColorVariants=variants;
  }
  variants=p.geometry.userData.antennaColorVariants;
  const useMint=enabled&&look===(variants.mintLook||'special_1');
  const values=useMint?variants.mint:variants.lime;
  p.geometry.getAttribute('color').array.set(Array.isArray(values[0])?values.flat():values);
  p.geometry.getAttribute('color').needsUpdate=true;p.userData.antennaVariant=useMint?'mint':'lime';changed++;
 });return changed;
}
