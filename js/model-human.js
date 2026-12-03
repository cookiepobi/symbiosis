// 사람 캐릭터 (집사: assets/models/characters/main_human_garden.glb, 이웃: neighbor_npc.glb)
// - 집사(2026-12-01 모션 완성본): Idle·Walk·Wave(+눈웃음) 클립을 상황에 맞게 섞어 재생 (계단 동작은 USE_STAIRS로 꺼 둠)
//   (SitDown·SitIdle·StandUp도 들어 있지만 벤치 상호작용이 아직 없어 사용하지 않음)
// - Blender 리그 + Walk(제자리 걷기, 0.8초 반복) 동작이 들어 있음
// - world.js의 기존 아바타와 같은 userData(inner/legs/arms/head)를 갖춰서 나머지 코드는 그대로 동작
// - 불러오기에 실패하면 null을 돌려주고 world.js가 예전 코드 아바타를 씀
import * as THREE from 'three';
import { GLTFLoader } from 'three/addons/loaders/GLTFLoader.js';
import { clone as cloneSkinned } from 'three/addons/utils/SkeletonUtils.js';
import { THEME } from './look.js';

const URLS = {
  main: new URL(THEME === 'christmas' ? '../assets/themes/christmas/characters/main_winter.glb' : '../assets/models/characters/main_human_garden.glb', import.meta.url).href,
  npc: new URL('../assets/models/characters/neighbor_npc.glb', import.meta.url).href,
};
// 크리스마스 집사(main_winter)는 눈웃음 그림이 GLB 밖에 따로 있음 → Body_baked_0 재질의 그림을 인사할 때 바꿔 끼움
const MAIN_SMILE = THEME === 'christmas' ? new URL('../assets/themes/christmas/characters/main_winter_smile.jpg', import.meta.url).href : null;
// 모델 키 2.0m → 게임 단위 약 2.4 (예전 코드 아바타 키와 비슷)
export const HUMAN_SCALE = 1.2;
// Walk 동작이 원래 앞으로 가는 속도: 모델 기준 초속 0.6m × 크기 → 게임 단위
const GROUND_SPEED = 0.6 * HUMAN_SCALE;
// 실제 이동 속도에 맞춰 재생 속도를 올림 (발 미끄러짐 줄이기). 너무 빨라 보이지 않게 상한을 둠
const MAX_WALK_RATE = 1.8;
// 서 있을 때: Walk의 지나가기(두 발이 모이는) 순간에서 멈춰 자연스러운 서 있는 자세로 씀
const STAND_TIME = 0.2;

const shared = {};
let pending = null;

export function preloadHumans() {
  if (pending) return pending;
  const loader = new GLTFLoader();
  pending = Promise.all(Object.entries(URLS).map(async ([kind, url]) => {
    try { shared[kind] = await loader.loadAsync(url); }
    catch (error) { console.warn(`사람 캐릭터(${kind})를 불러오지 못해 기본 아바타를 씁니다.`, error); }
  }));
  return pending;
}

export function humanReady(kind) { return !!shared[kind]; }

// 앞치마 색 8종 (assets/models/characters/aprons/apron_N.jpg, 1번 = 집사 기본 머스터드)
const APRON_DIR = new URL('../assets/models/characters/aprons/', import.meta.url).href;
const apronCache = new Map();
function apronTexture(n) {
  if (!apronCache.has(n)) {
    const t = new THREE.TextureLoader().load(APRON_DIR + `apron_${n}.jpg`, undefined, undefined,
      e => console.warn('앞치마 텍스처를 불러오지 못했어요', n, e));
    t.flipY = false; t.colorSpace = THREE.SRGBColorSpace; t.anisotropy = 4;
    apronCache.set(n, t);
  }
  return apronCache.get(n);
}

/* kind: 'main'(집사) | 'npc'(이웃). apron: 1~8 앞치마 색(없으면 모델 기본). 준비 안 됐으면 null */
export function buildHuman(kind, { apron } = {}) {
  const gltf = shared[kind];
  if (!gltf) return null;
  const g = new THREE.Group(), inner = new THREE.Group(); g.add(inner);
  const model = cloneSkinned(gltf.scene);
  model.scale.setScalar(HUMAN_SCALE);
  model.traverse(o => {
    if (!o.isMesh) return;
    o.castShadow = true;
    o.frustumCulled = false;
    // 머티리얼은 개체별로 복제 (나중에 색을 바꿔도 다른 캐릭터에 번지지 않게)
    o.material = Array.isArray(o.material) ? o.material.map(m => m.clone()) : o.material.clone();
    if (apron && o.material.name === 'pinafore_mustard') { o.material.map = apronTexture(apron); o.material.needsUpdate = true; }
  });
  inner.add(model);

  if (THREE.AnimationClip.findByName(gltf.animations, 'Idle')) return finishHuman(g, inner, motionHuman(gltf, model, g, kind));

  const mixer = new THREE.AnimationMixer(model);
  const clip = THREE.AnimationClip.findByName(gltf.animations, 'Walk') || gltf.animations[0];
  const walk = clip ? mixer.clipAction(clip) : null;
  if (walk) { walk.play(); walk.paused = true; walk.time = STAND_TIME; mixer.update(0); }

  let moving = false;
  const last = new THREE.Vector3(); let hasLast = false, speed = 0;
  const human = {
    mixer,
    /* 매 프레임 호출: 걷는 중이면 Walk 재생(실제 이동 속도에 맞춤), 멈추면 서 있는 자세로 */
    update(dt, isMoving) {
      if (!walk) return;
      // 이번 프레임에 실제로 움직인 거리(벽에 막히면 0)로 속도를 잼
      const moved = hasLast ? Math.hypot(g.position.x - last.x, g.position.z - last.z) : 0;
      last.copy(g.position); hasLast = true;
      speed = THREE.MathUtils.lerp(speed, dt > 0 ? moved / dt : 0, 0.3);
      const going = isMoving && speed > 0.2;
      if (going && !moving) walk.paused = false;
      if (!going && moving) { walk.paused = true; walk.time = STAND_TIME; }
      moving = going;
      walk.timeScale = THREE.MathUtils.clamp(speed / GROUND_SPEED, 1, MAX_WALK_RATE);
      mixer.update(going ? dt : 0);
    },
  };
  return finishHuman(g, inner, human);
}

// 기존 코드가 만지는 부위들: 모델에서는 실제로 쓰지 않는 빈 객체로 둠
function finishHuman(g, inner, human) {
  const dummy = () => new THREE.Object3D();
  g.userData.inner = inner;
  g.userData.legs = [dummy(), dummy()];
  g.userData.arms = [dummy(), dummy()];
  g.userData.head = dummy();
  g.userData.human = human;
  return g;
}

/* ───── 집사 모션 (Idle·Walk·계단·인사) ───── */
const WALK_SPEED = 0.946 * HUMAN_SCALE;    // Walk 한 바퀴에 실제로 나아가는 속도 (player_metrics.json)
const STAIR_SPEED = 1.615 * HUMAN_SCALE;   // StairsUp/Down 기준 속도
const MAX_RATE = 2.2;                       // 게임 이동이 더 빨라도 이 이상 빨리 재생하지 않음
const USE_STAIRS = false;                  // 계단 동작은 일단 끔 (true로 바꾸면 계단에서 StairsUp/Down 재생)
const STAIR_VY = 0.35;                      // 초당 이만큼 오르내리면 계단 동작으로
const FADE = 0.18;

function motionHuman(gltf, model, g, kind) {
  const mixer = new THREE.AnimationMixer(model);
  const act = name => { const c = THREE.AnimationClip.findByName(gltf.animations, name); return c ? mixer.clipAction(c) : null; };
  const A = { Idle: act('Idle'), Walk: act('Walk'), StairsUp: act('StairsUp'), StairsDown: act('StairsDown'), Wave: act('Wave') };
  for (const k of ['Idle', 'Walk', 'StairsUp', 'StairsDown']) A[k]?.setLoop(THREE.LoopRepeat, Infinity);
  if (A.Wave) { A.Wave.setLoop(THREE.LoopOnce, 1); A.Wave.clampWhenFinished = true; }
  let cur = 'Idle'; A.Idle.play();
  const to = name => {
    if (!A[name] || name === cur) return;
    A[name].reset().setEffectiveWeight(1).fadeIn(FADE).play(); A[cur]?.fadeOut(FADE); cur = name;
  };
  // 인사 눈웃음: GLB 재질 extras.waveSmileTexture에 구운 텍스처 (Player/expressions/player-wave-face.mjs와 같은 방식)
  let face = null, neutral = null, smile = null;
  model.traverse(o => { if (o.isMesh && !face && Number.isInteger(o.material?.userData?.waveSmileTexture)) face = o.material; });
  if (face?.map) {
    neutral = face.map;
    gltf.parser.getDependency('texture', face.userData.waveSmileTexture).then(t => { smile = neutral.clone(); smile.source = t.source; smile.needsUpdate = true; })
      .catch(e => console.warn('집사 눈웃음 텍스처를 못 찾았어요', e));
  } else if (kind === 'main' && MAIN_SMILE) {
    model.traverse(o => { if (o.isMesh && !face && o.material?.name === 'Body_baked_0' && o.material.map) face = o.material; });
    if (face) {
      neutral = face.map;
      new THREE.TextureLoader().loadAsync(MAIN_SMILE).then(t => { smile = neutral.clone(); smile.source = t.source; smile.needsUpdate = true; })
        .catch(e => console.warn('집사 눈웃음 텍스처를 못 찾았어요', e));
    }
  }
  const setFace = on => { if (face && smile) { const m = on ? smile : neutral; if (face.map !== m) { face.map = m; face.needsUpdate = true; } } };
  let waving = false, wantWave = 0;   // wantWave: 걷다가 막 멈춘 순간에 인사가 오면 서는 즉시 인사 (남은 초)
  mixer.addEventListener('finished', e => { if (e.action === A.Wave) { waving = false; setFace(false); to('Idle'); } });

  const last = new THREE.Vector3(); let hasLast = false, speed = 0, vy = 0;
  return {
    mixer,
    update(dt, isMoving) {
      const moved = hasLast ? Math.hypot(g.position.x - last.x, g.position.z - last.z) : 0;
      const dy = hasLast ? g.position.y - last.y : 0;
      last.copy(g.position); hasLast = true;
      if (dt > 0) { speed = THREE.MathUtils.lerp(speed, moved / dt, 0.3); vy = THREE.MathUtils.lerp(vy, dy / dt, 0.2); }
      const going = isMoving && speed > 0.2;
      if (going && waving) { waving = false; setFace(false); }      // 걷기 시작하면 인사 취소
      if (wantWave > 0) { wantWave -= dt; if (!going) { wantWave = 0; waving = true; setFace(true); to('Wave'); } }
      if (!waving) {
        if (!going) to('Idle');
        else if (USE_STAIRS && vy > STAIR_VY && A.StairsUp) to('StairsUp');
        else if (USE_STAIRS && vy < -STAIR_VY && A.StairsDown) to('StairsDown');
        else to('Walk');
      }
      const ref = cur === 'Walk' ? WALK_SPEED : cur.startsWith('Stairs') ? STAIR_SPEED : 0;
      if (ref) A[cur].timeScale = THREE.MathUtils.clamp(speed / ref, 1, MAX_RATE);
      mixer.update(dt);
    },
    /* 오른손 인사 한 번 + 눈웃음. 아직 걷는 중이면 멈추자마자(2초 안) 인사 */
    wave() {
      if (!A.Wave || waving) return;
      wantWave = 2;
    },
  };
}
