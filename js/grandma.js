// NPC 03 사랑방 할머니: 교배집 옆 테이블(grandma_tea_set) 의자에 앉아 있음
// - 기본: SitIdle 반복. 말을 걸면 Greet 한 번 + 웃는 얼굴(눈웃음 텍스처), 끝나면 SitIdle·기본 얼굴로
// - 모델은 바닥 맞춤이 이미 들어 있어서 루트를 바닥에 두고 배율만 곱함 (assets/models/characters/npc03/README 참고)
// - 위치: 배치 데이터의 grandma_tea_set 에셋을 따라감 (편집 모드에서 테이블을 옮기면 할머니도 같이)
import * as THREE from 'three';
import { GLTFLoader } from 'three/addons/loaders/GLTFLoader.js';
import { THEME } from './look.js';

// 크리스마스 맵은 노르딕 할머니 (같은 SitIdle·Greet, 같은 의자 높이 기준)
const XMAS = THEME === 'christmas';
const ROOT = new URL(XMAS ? '../assets/themes/christmas/characters/npc03/' : '../assets/models/characters/npc03/', import.meta.url);
const FILES = XMAS ? ['npc_03_nordic.glb', 'npc_03_nordic_smile.jpg'] : ['npc_03_ash_beige_261203.glb', 'npc_03_ash_beige.png'];
const SCALE = XMAS ? 1.2595211971716092 : 1.2578616352201257;     // 공통 서 있는 키 2.4 기준
const FACE_MATERIAL = 'Body_baked_0';
// 테이블 세트 기준(테이블 가운데)에서 할머니 원점까지: 정면(+Z) 반대쪽으로 0.874 (게임 단위). 상판 반지름 0.59 + 할머니~상판 0.284
export const GRANDMA_OFFSET = -0.874;

let pending = null;
function load() {
  pending ??= Promise.all([
    new GLTFLoader().loadAsync(new URL(FILES[0], ROOT).href),
    new THREE.TextureLoader().loadAsync(new URL(FILES[1], ROOT).href).catch(() => null),
  ]).catch(error => { console.warn('할머니 모델을 불러오지 못했어요', error); return null; });
  return pending;
}

export async function buildGrandma() {
  const res = await load(); if (!res) return null;
  const [gltf, smileImg] = res;
  const g = new THREE.Group(), model = gltf.scene;
  model.scale.setScalar(SCALE); g.add(model);
  let face = null;
  model.traverse(o => {
    if (!o.isMesh) return;
    o.castShadow = true; o.frustumCulled = false;
    if (!face && !Array.isArray(o.material) && o.material.name === FACE_MATERIAL && o.material.map) face = o.material;
  });
  let neutral = null, smile = null;
  if (face && smileImg) { neutral = face.map; smile = neutral.clone(); smile.source = smileImg.source; smile.needsUpdate = true; }
  const setFace = on => { if (face && smile) { face.map = on ? smile : neutral; face.needsUpdate = true; } };

  const mixer = new THREE.AnimationMixer(model);
  const clip = name => THREE.AnimationClip.findByName(gltf.animations, name);
  const sit = clip('SitIdle') ? mixer.clipAction(clip('SitIdle')) : null;
  const greet = clip('Greet') ? mixer.clipAction(clip('Greet')) : null;
  sit?.setLoop(THREE.LoopRepeat, Infinity).play();
  if (greet) { greet.setLoop(THREE.LoopOnce, 1); greet.clampWhenFinished = true; }
  let greeting = false;
  mixer.addEventListener('finished', e => {
    if (e.action !== greet) return;
    greeting = false; setFace(false);
    sit?.reset().fadeIn(0.3).play(); greet.fadeOut(0.3);
  });
  g.userData.grandma = true;
  g.userData.human = {
    update(dt) { mixer.update(dt); },
    greet() {
      if (!greet || greeting) return;
      greeting = true; setFace(true);
      greet.reset().setEffectiveWeight(1).fadeIn(0.2).play(); sit?.fadeOut(0.2);
    },
  };
  return g;
}
