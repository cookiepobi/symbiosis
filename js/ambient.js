// 마을의 작은 움직임: 굴뚝 연기, 키 큰 풀 흔들림, 버섯 눌림, 가로등 깜빡임, 매달린 팻말 흔들림
import * as THREE from 'three';

const COTTAGES = new Set(['red_hip_cottage', 'red_hip_cottage_2', 'red_timber_cottage', 'green_hip_cottage', 'green_timber_cottage']);
// 굴뚝 자리 (에셋 원래 좌표 x, z, 그 자리 지붕 높이) — 지붕 위로 0.5쯤 솟게
const CHIMNEY = { red_hip_cottage: [0.5, -0.42, 2.02], red_hip_cottage_2: [0.52, -0.42, 1.97], green_hip_cottage: [0.52, -0.45, 2.02], red_timber_cottage: [0.9, -0.28, 1.76], green_timber_cottage: [0.9, -0.28, 1.78] };
const PUFFS = 7, PUFF_LIFE = 3.6;

function softDot() {
  const c = document.createElement('canvas'); c.width = c.height = 64;
  const g = c.getContext('2d'), gr = g.createRadialGradient(32, 32, 0, 32, 32, 32);
  gr.addColorStop(0, 'rgba(255,255,255,1)'); gr.addColorStop(0.55, 'rgba(255,255,255,0.55)'); gr.addColorStop(1, 'rgba(255,255,255,0)');
  g.fillStyle = gr; g.fillRect(0, 0, 64, 64);
  const t = new THREE.CanvasTexture(c); t.colorSpace = THREE.SRGBColorSpace; return t;
}


/* 연기 한 덩이: 그림처럼 또렷한 흰 구름 (아래쪽만 살짝 그늘) */
function puffTex() {
  const c = document.createElement('canvas'); c.width = c.height = 128;
  const g = c.getContext('2d');
  g.beginPath(); g.arc(64, 64, 58, 0, Math.PI * 2); g.closePath();
  const gr = g.createLinearGradient(0, 10, 0, 122);
  gr.addColorStop(0, '#ffffff'); gr.addColorStop(0.6, '#ffffff'); gr.addColorStop(1, '#e6e4ee');
  g.fillStyle = gr; g.fill();
  g.beginPath(); g.arc(46, 44, 16, 0, Math.PI * 2); g.fillStyle = 'rgba(255,255,255,0.9)'; g.fill();   // 하이라이트
  const t = new THREE.CanvasTexture(c); t.colorSpace = THREE.SRGBColorSpace; return t;
}

export class Ambient {
  constructor(scene) {
    this.scene = scene; this.dot = softDot(); this.puff = puffTex();
    this.grass = []; this.mushrooms = []; this.lanterns = []; this.signs = []; this.chimneys = []; this.scan = 0;
    globalThis.__ambientStats = () => ({ chimneys: this.chimneys.length, grass: this.grass.length, mushrooms: this.mushrooms.length, lanterns: this.lanterns.length, signs: this.signs.length });
    this.brick = new THREE.MeshToonMaterial({ color: 0xa8705a }); this.cap = new THREE.MeshToonMaterial({ color: 0x6e4a3c });
  }

  /* 소품을 새로 불러올 때마다 호출 */
  setProps(objs) {
    this.grass = []; this.mushrooms = []; this.lanterns = []; this.signs = [];
    objs.forEach((o, i) => {
      const a = o.userData.prop?.asset, ph = i * 1.7 % (Math.PI * 2);
      if (a === 'tall_grass_clump') this.grass.push({ o, ph });
      else if (a === 'mushroom_red' || a === 'mushroom_brown_cluster') this.mushrooms.push({ o, base: o.scale.x, x: 0, v: 0 });
      else if (a === 'wood_lantern_post') {
        const glow = new THREE.Sprite(new THREE.SpriteMaterial({ map: this.dot, color: 0xffc56a, transparent: true, opacity: 0.7, depthWrite: false, blending: THREE.AdditiveBlending }));
        glow.position.set(-0.3, 1.2, 0.02); glow.scale.setScalar(0.55); o.add(glow);
        this.lanterns.push({ glow, ph });
      }
      const swing = o.getObjectByName('swing'); if (swing) this.signs.push({ s: swing, ph });
    });
  }

  /* 집(오두막) 지붕에 굴뚝을 붙이고 연기를 피움. 이웃 집은 늦게 지어지므로 update에서 주기적으로 다시 훑음 */
  setHouses() {
    // 사라진 집의 연기 정리
    this.chimneys = this.chimneys.filter(c => {
      let o = c.stack; while (o.parent) o = o.parent;
      if (o === this.scene) return true;
      c.puffs.forEach(p => this.scene.remove(p.sp)); return false;
    });
    const found = [];
    this.scene.traverse(o => { if (COTTAGES.has(o.name) && !COTTAGES.has(o.parent?.name) && !o.userData.chimney) found.push(o); });
    found.forEach(h => {
      h.userData.chimney = true;
      const k = this.chimneys.length, [cx, cz, ry] = CHIMNEY[h.name] || [0.5, -0.4, 2.0];
      const stack = new THREE.Group(); stack.position.set(cx, ry - 0.18, cz);
      const body = new THREE.Mesh(new THREE.BoxGeometry(0.26, 0.62, 0.26), this.brick); body.position.y = 0.31;
      const top = new THREE.Mesh(new THREE.BoxGeometry(0.32, 0.07, 0.32), this.cap); top.position.y = 0.64;
      const mouth = new THREE.Object3D(); mouth.position.y = 0.7;
      stack.add(body, top, mouth); h.add(stack);
      const puffs = [];
      for (let i = 0; i < PUFFS; i++) {
        const sp = new THREE.Sprite(new THREE.SpriteMaterial({ map: this.puff, color: 0xffffff, transparent: true, opacity: 0, depthWrite: false, fog: false, toneMapped: false }));
        this.scene.add(sp); puffs.push({ sp, age: (i / PUFFS) * PUFF_LIFE + k * 0.37, dx: 0, dz: 0 });
      }
      this.chimneys.push({ stack, mouth, puffs });
    });
  }

  update(dt, t, player) {
    if ((this.scan -= dt) <= 0) { this.scan = 1.5; this.setHouses(); }
    const w = new THREE.Vector3();
    for (const c of this.chimneys) {
      c.mouth.getWorldPosition(w);
      for (const p of c.puffs) {
        p.age += dt;
        if (p.age > PUFF_LIFE) { p.age -= PUFF_LIFE; p.dx = (Math.random() - 0.5) * 0.3; p.dz = (Math.random() - 0.5) * 0.3; }
        const k = Math.max(0, p.age) / PUFF_LIFE;
        p.sp.position.set(w.x + 0.9 * k + p.dx * k, w.y + 3.0 * k, w.z - 0.4 * k + p.dz * k);
        const grow = k < 0.8 ? 0.35 + 1.1 * k : (0.35 + 0.88) * (1 - (k - 0.8) / 0.2 * 0.6);   // 커지다가 끝에 쪼그라들며 사라짐
        p.sp.scale.setScalar(grow);
        p.sp.material.opacity = 0.95 * Math.min(1, k * 8) * (k < 0.8 ? 1 : 1 - (k - 0.8) / 0.2);
      }
    }
    for (const g of this.grass) { g.o.rotation.z = Math.sin(t * 1.7 + g.ph) * 0.07; g.o.rotation.x = Math.sin(t * 1.25 + g.ph * 1.3) * 0.05; }
    for (const m of this.mushrooms) {
      const near = player && Math.hypot(player.x - m.o.position.x, player.z - m.o.position.z) < 1.4 ? 1 : 0;
      m.v += (-60 * (m.x - near) - 9 * m.v) * dt; m.x += m.v * dt;   // 통통 튀는 스프링
      m.o.scale.set(m.base * (1 + 0.16 * m.x), m.base * (1 - 0.3 * m.x), m.base * (1 + 0.16 * m.x));
    }
    for (const l of this.lanterns) {
      const f = 0.62 + 0.14 * Math.sin(t * 7.3 + l.ph) + 0.08 * Math.sin(t * 13.1 + l.ph * 2) + 0.05 * Math.sin(t * 2.1 + l.ph);
      l.glow.material.opacity = f; l.glow.scale.setScalar(0.5 + 0.08 * f);
    }
    for (const s of this.signs) s.s.rotation.x = Math.sin(t * 1.6 + s.ph) * 0.13;
  }
}
