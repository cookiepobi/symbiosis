// 이웃 NPC 캐릭터 (assets/models/characters/npcs/: manifest.json + glb/ + textures/)
// - 게임을 열 때마다 7명 중에서 이웃 수만큼 무작위로, 겹치지 않게 골라서 불러옴
// - 키: 모델마다 원래 키가 조금씩 달라서 그 비율을 살림 (HEIGHT_SPREAD로 차이를 키우거나 줄임)
// - Idle 반복, 이웃 고양이 목록을 열 때 greet() → 집사 쪽을 보고 Wave + 웃는 얼굴, 끝나면 Idle·원래 방향으로
// - 불러오기에 실패하면 null → world.js가 예전 이웃 캐릭터(neighbor_npc.glb)를 씀
import * as THREE from 'three';
import { GLTFLoader } from 'three/addons/loaders/GLTFLoader.js';
import { clone as cloneSkinned } from 'three/addons/utils/SkeletonUtils.js';
import { THEME } from './look.js';

// 크리스마스 맵은 크리스마스 이웃(NPC 05~09)으로 (assets/themes/christmas/characters/npcs/, 구조는 같음)
const ROOT = new URL(THEME === 'christmas' ? '../assets/themes/christmas/characters/npcs/' : '../assets/models/characters/npcs/', import.meta.url);
const url = path => new URL(path, ROOT).href;
const BASE_HEIGHT = 2.4;     // 평균 키(게임 단위). 집사 키와 같음
const HEIGHT_SPREAD = 2;     // 1 = 모델 원래 키 차이 그대로(±3%쯤), 2 = 차이를 두 배로(±6%쯤), 0 = 모두 같은 키
const FACE_MATERIAL = 'Body_baked_0';
const TURN_SPEED = 8;        // 집사 쪽으로 돌아보는 빠르기

let chosen = [];             // 이번 판에 쓸 NPC (manifest 항목 + gltf + smile 텍스처)
let pending = null;

/* count명을 겹치지 않게 무작위로 골라 미리 불러옴. 실패한 캐릭터는 빠짐 */
export function preloadNpcModels(count) {
  if (pending) return pending;
  pending = (async () => {
    try {
      const res = await fetch(url('manifest.json'));
      if (!res.ok) throw new Error('NPC manifest ' + res.status);
      const { characters } = await res.json();
      const mean = characters.reduce((a, c) => a + c.height, 0) / characters.length;
      const picks = characters.slice().sort(() => Math.random() - 0.5).slice(0, Math.min(count, characters.length));
      const loader = new GLTFLoader(), texLoader = new THREE.TextureLoader();
      const loaded = await Promise.all(picks.map(async c => {
        try {
          const smilePath = c.face?.textures?.find(t => t.state === 'smile')?.path;
          const [gltf, smileImg] = await Promise.all([loader.loadAsync(url(c.glb)), smilePath ? texLoader.loadAsync(url(smilePath)).catch(() => null) : null]);
          const height = BASE_HEIGHT * (1 + HEIGHT_SPREAD * (c.height / mean - 1));
          return { ...c, gltf, smileImg, gameHeight: height, gameScale: height / c.height };
        } catch (error) { console.warn('NPC 모델을 불러오지 못했어요', c.id, error); return null; }
      }));
      chosen = loaded.filter(Boolean);
      console.info('이번 판 이웃 NPC:', chosen.map(c => `${c.name} (키 ${c.gameHeight.toFixed(2)})`).join(', '));
    } catch (error) { console.warn('NPC 목록을 불러오지 못해 기존 이웃 캐릭터를 씁니다.', error); chosen = []; }
  })();
  return pending;
}

/* i번째 이웃 캐릭터 (world.js 아바타와 같은 userData 구조). 준비 안 됐으면 null */
export function buildNpcCharacter(i) {
  const c = chosen[i];
  if (!c) return null;
  const g = new THREE.Group(), inner = new THREE.Group(); g.add(inner);
  const model = cloneSkinned(c.gltf.scene);
  model.scale.setScalar(c.gameScale);
  model.position.y = -(c.origin?.groundY ?? 0) * c.gameScale;
  let face = null, neutral = null, smile = null;
  model.traverse(o => {
    if (!o.isMesh) return;
    o.castShadow = true;
    o.frustumCulled = false;
    o.material = Array.isArray(o.material) ? o.material.map(m => m.clone()) : o.material.clone();
    if (!face && !Array.isArray(o.material) && o.material.name === FACE_MATERIAL && o.material.map) face = o.material;
  });
  if (face && c.smileImg) {   // 내장 얼굴 텍스처를 복제해 UV·색공간·flipY 설정은 그대로 두고 그림만 바꿈
    neutral = face.map; smile = neutral.clone(); smile.source = c.smileImg.source; smile.needsUpdate = true;
  }
  const setFace = smiling => { if (face && smile) { face.map = smiling ? smile : neutral; face.needsUpdate = true; } };
  inner.add(model);

  const mixer = new THREE.AnimationMixer(model);
  const clip = name => THREE.AnimationClip.findByName(c.gltf.animations, name);
  const idle = clip('Idle') ? mixer.clipAction(clip('Idle')) : null;
  const wave = clip('Wave') ? mixer.clipAction(clip('Wave')) : null;
  if (idle) { idle.setLoop(THREE.LoopRepeat, Infinity); idle.time = Math.random() * idle.getClip().duration; idle.play(); }   // 이웃마다 숨쉬는 박자를 다르게
  if (wave) { wave.setLoop(THREE.LoopOnce, 1); wave.clampWhenFinished = true; }
  let waving = false, baseYaw = null, targetYaw = null;
  mixer.addEventListener('finished', e => {
    if (e.action !== wave) return;
    waving = false; setFace(false);
    idle?.reset().fadeIn(0.25).play(); wave.fadeOut(0.25);
    targetYaw = baseYaw;   // 원래 보던 방향으로
  });

  const human = {
    mixer, npc: c,
    update(dt) {
      if (targetYaw != null) {   // 가장 짧은 쪽으로 돌기
        let d = targetYaw - g.rotation.y; d = Math.atan2(Math.sin(d), Math.cos(d));
        g.rotation.y += d * (1 - Math.exp(-dt * TURN_SPEED));
        if (Math.abs(d) < 0.01) { g.rotation.y = targetYaw; if (!waving) targetYaw = null; }
      }
      mixer.update(dt);
    },
    /* 인사: towards = 바라볼 위치(집사). 인사 중이면 다시 시작하지 않음 */
    greet(towards) {
      if (baseYaw == null) baseYaw = g.rotation.y;
      if (towards) targetYaw = Math.atan2(towards.x - g.position.x, towards.z - g.position.z);
      if (!wave || waving) return;
      waving = true; setFace(true);
      wave.reset().setEffectiveWeight(1).fadeIn(0.2).play(); idle?.fadeOut(0.2);
    },
  };
  const dummy = () => new THREE.Object3D();
  g.userData.inner = inner;
  g.userData.legs = [dummy(), dummy()];
  g.userData.arms = [dummy(), dummy()];
  g.userData.head = dummy();
  g.userData.human = human;
  g.userData.npcModel = c.id;
  return g;
}
