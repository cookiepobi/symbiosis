// 이웃 NPC 캐릭터 (assets/models/characters/npcs/: manifest.json + glb/ + textures/)
// - 게임을 열 때마다 7명 중에서 이웃 수만큼 무작위로, 겹치지 않게 골라서 불러옴
// - 키: 모델마다 원래 키가 조금씩 달라서 그 비율을 살림 (HEIGHT_SPREAD로 차이를 키우거나 줄임)
// - Idle 반복, 이웃 고양이 목록을 열 때 greet() → 집사 쪽을 보고 Wave + 웃는 얼굴, 끝나면 Idle·원래 방향으로
// - 2026-12-04: 집 앞을 천천히 걸어다님. NPC 파일엔 걷기 동작이 없어서 집사(main_human_garden)의 Walk를
//   뼈 이름(19개 같음)으로 옮겨 씀: 회전 = NPC 쉼 자세 × 집사 쉼 자세⁻¹ × 집사 동작 (npc_walk.json)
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
const WALK_URL = new URL('../assets/models/characters/npc_walk.json', import.meta.url).href;
const WANDER = { rx: 2.6, rz: 1.3, pace: 0.65, rest: [2.5, 6] };   // 걸어다니는 범위(처음 자리 기준 타원), 걷는 빠르기 비율, 쉬는 시간(초)
let walkData = null;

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
      walkData = await fetch(WALK_URL).then(r => r.ok ? r.json() : null).catch(() => null);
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
  const walkClip = walkData ? retargetWalk(model) : null;
  const walk = walkClip ? mixer.clipAction(walkClip) : null;
  if (walk) walk.setLoop(THREE.LoopRepeat, Infinity);
  const clip = name => THREE.AnimationClip.findByName(c.gltf.animations, name);
  const idle = clip('Idle') ? mixer.clipAction(clip('Idle')) : null;
  const wave = clip('Wave') ? mixer.clipAction(clip('Wave')) : null;
  if (idle) { idle.setLoop(THREE.LoopRepeat, Infinity); idle.time = Math.random() * idle.getClip().duration; idle.play(); }   // 이웃마다 숨쉬는 박자를 다르게
  if (wave) { wave.setLoop(THREE.LoopOnce, 1); wave.clampWhenFinished = true; }
  let waving = false, baseYaw = null, targetYaw = null;
  // 걸어다니기 상태: anchor = 처음 세워 둔 자리 (world.js가 첫 update 때 정함)
  const roam = { anchor: null, target: null, rest: 1 + Math.random() * 4, walking: false };
  const naturalSpeed = (walkData ? 0.946 : 1) * c.gameScale;   // Walk 한 바퀴에 실제로 나아가는 거리 기준
  const setWalking = on => {
    if (!walk || roam.walking === on) return; roam.walking = on;
    if (on) { walk.reset().setEffectiveTimeScale(WANDER.pace).fadeIn(0.3).play(); idle?.fadeOut(0.3); }
    else { idle?.reset().fadeIn(0.3).play(); walk.fadeOut(0.3); }
  };
  mixer.addEventListener('finished', e => {
    if (e.action !== wave) return;
    waving = false; setFace(false);
    idle?.reset().fadeIn(0.25).play(); wave.fadeOut(0.25);
    targetYaw = baseYaw;   // 원래 보던 방향으로
  });

  const human = {
    mixer, npc: c,
    update(dt, env) {
      if (env && walk && !waving) {
        roam.anchor ??= { x: g.position.x, z: g.position.z };
        if (!roam.walking) {
          roam.rest -= dt;
          if (roam.rest <= 0) {   // 갈 곳 고르기: 범위 안, 막힌 곳 아님, 가는 길도 비어 있음
            for (let k = 0; k < 12 && !roam.target; k++) {
              const a = Math.random() * Math.PI * 2, r = 0.35 + Math.random() * 0.65;
              const x = roam.anchor.x + Math.cos(a) * WANDER.rx * r, z = roam.anchor.z + Math.sin(a) * WANDER.rz * r;
              if (Math.hypot(x - g.position.x, z - g.position.z) < 0.8) continue;
              let ok = true;
              for (let s = 1; s <= 6 && ok; s++) { const f = s / 6; ok = env.free(g.position.x + (x - g.position.x) * f, g.position.z + (z - g.position.z) * f); }
              if (ok) roam.target = { x, z };
            }
            if (roam.target) { setWalking(true); } else roam.rest = 1.5;
          }
        } else if (roam.target) {
          const dx = roam.target.x - g.position.x, dz = roam.target.z - g.position.z, d = Math.hypot(dx, dz);
          targetYaw = Math.atan2(dx, dz);
          const step = Math.min(d, naturalSpeed * WANDER.pace * dt);
          if (d < 0.05) { roam.target = null; setWalking(false); roam.rest = WANDER.rest[0] + Math.random() * (WANDER.rest[1] - WANDER.rest[0]); }
          else { g.position.x += dx / d * step; g.position.z += dz / d * step; g.position.y = env.T(g.position.x, g.position.z); }
        }
      }
      if (targetYaw != null) {   // 가장 짧은 쪽으로 돌기
        let d = targetYaw - g.rotation.y; d = Math.atan2(Math.sin(d), Math.cos(d));
        g.rotation.y += d * (1 - Math.exp(-dt * TURN_SPEED));
        if (Math.abs(d) < 0.01) { g.rotation.y = targetYaw; if (!waving) targetYaw = null; }
      }
      mixer.update(dt);
    },
    /* 인사: towards = 바라볼 위치(집사). 인사 중이면 다시 시작하지 않음 */
    greet(towards) {
      if (!waving) {   // 걷던 중이면 멈추고, 인사가 끝난 뒤 그때 보던 방향으로
        if (roam.walking) { roam.target = null; setWalking(false); }
        roam.rest = 4; baseYaw = g.rotation.y;
      }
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

/* 집사 Walk(npc_walk.json)를 이 NPC 뼈대에 맞춘 클립으로. 쉼 자세 차이만큼 회전을 보정하고, 엉덩이 높이는 비율로 */
function retargetWalk(model) {
  const tracks = [], q = new THREE.Quaternion(), qa = new THREE.Quaternion(), qr = new THREE.Quaternion();
  for (const [name, d] of Object.entries(walkData.bones)) {
    const bone = model.getObjectByName(THREE.PropertyBinding.sanitizeNodeName(name));
    if (!bone || !d.rest) continue;
    const npcRest = bone.quaternion.clone(), mainRestInv = new THREE.Quaternion(...d.rest.r).invert();
    if (d.rotation) {
      const v = new Float32Array(d.rotation.v.length);
      for (let i = 0; i < v.length; i += 4) {
        qa.set(d.rotation.v[i], d.rotation.v[i + 1], d.rotation.v[i + 2], d.rotation.v[i + 3]);
        q.copy(npcRest).multiply(qr.copy(mainRestInv).multiply(qa)).toArray(v, i);
      }
      tracks.push(new THREE.QuaternionKeyframeTrack(bone.name + '.quaternion', d.rotation.t, v));
    }
    if (d.translation && name === 'Hips') {
      const k = bone.position.y / d.rest.t[1], v = new Float32Array(d.translation.v.length);
      for (let i = 0; i < v.length; i += 3) for (let j = 0; j < 3; j++) v[i + j] = bone.position.getComponent(j) + (d.translation.v[i + j] - d.rest.t[j]) * k;
      tracks.push(new THREE.VectorKeyframeTrack(bone.name + '.position', d.translation.t, v));
    }
  }
  return tracks.length ? new THREE.AnimationClip('NpcWalk', walkData.duration, tracks) : null;
}
