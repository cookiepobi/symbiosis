// 크리스마스 맵: 화면 주변에 내리는 눈 (카메라가 보는 곳을 따라다니는 상자 안에서 반복)
import * as THREE from 'three';

const COUNT = 1400, W = 60, H = 26, D = 50;

function flakeTex() {
  const c = document.createElement('canvas'); c.width = c.height = 32;
  const g = c.getContext('2d'), gr = g.createRadialGradient(16, 16, 0, 16, 16, 16);
  gr.addColorStop(0, 'rgba(255,255,255,1)'); gr.addColorStop(0.45, 'rgba(255,255,255,0.85)'); gr.addColorStop(1, 'rgba(255,255,255,0)');
  g.fillStyle = gr; g.fillRect(0, 0, 32, 32);
  const t = new THREE.CanvasTexture(c); t.colorSpace = THREE.SRGBColorSpace; return t;
}

// 육각 눈 결정 그림: 가지 6개 + 곁가지, 가운데 육각형
function crystalTex() {
  const S = 128, c = document.createElement('canvas'); c.width = c.height = S;
  const g = c.getContext('2d'); g.translate(S / 2, S / 2);
  g.strokeStyle = 'rgba(255,255,255,0.95)'; g.lineCap = 'round'; g.shadowColor = 'rgba(150,185,220,0.9)'; g.shadowBlur = 5;
  for (let i = 0; i < 6; i++) {
    g.save(); g.rotate(i * Math.PI / 3);
    g.lineWidth = 6; g.beginPath(); g.moveTo(0, 0); g.lineTo(0, -54); g.stroke();
    g.lineWidth = 4;
    for (const [y, l] of [[-22, 14], [-38, 11]]) { g.beginPath(); g.moveTo(0, y); g.lineTo(-l, y - l); g.moveTo(0, y); g.lineTo(l, y - l); g.stroke(); }
    g.restore();
  }
  g.lineWidth = 4; g.beginPath();
  for (let i = 0; i <= 6; i++) { const a = i * Math.PI / 3 + Math.PI / 6; g[i ? 'lineTo' : 'moveTo'](Math.cos(a) * 12, Math.sin(a) * 12); }
  g.stroke();
  const t = new THREE.CanvasTexture(c); t.colorSpace = THREE.SRGBColorSpace; return t;
}
const CRYSTALS = 60;

export class Snow {
  constructor(scene) {
    const pos = new Float32Array(COUNT * 3); this.seed = new Float32Array(COUNT * 3);
    for (let i = 0; i < COUNT; i++) {
      pos[i * 3] = (Math.random() - 0.5) * W; pos[i * 3 + 1] = Math.random() * H; pos[i * 3 + 2] = (Math.random() - 0.5) * D;
      this.seed[i * 3] = 0.6 + Math.random() * 0.8;   // 떨어지는 속도
      this.seed[i * 3 + 1] = Math.random() * Math.PI * 2;   // 좌우 흔들림 위상
      this.seed[i * 3 + 2] = 0.4 + Math.random() * 0.6;   // 흔들림 폭
    }
    const g = new THREE.BufferGeometry(); g.setAttribute('position', new THREE.BufferAttribute(pos, 3));
    this.points = new THREE.Points(g, new THREE.PointsMaterial({ map: flakeTex(), size: 0.15, transparent: true, opacity: 0.9, depthWrite: false, fog: false, sizeAttenuation: true }));
    this.points.frustumCulled = false; this.points.renderOrder = 10;
    scene.add(this.points);
    // 둥근 눈 사이에 섞여 천천히 빙글 돌며 내려오는 육각 결정
    const map = crystalTex(); this.crystals = [];
    for (let i = 0; i < CRYSTALS; i++) {
      const sp = new THREE.Sprite(new THREE.SpriteMaterial({ map, transparent: true, opacity: 0.9, depthWrite: false, fog: false }));
      const k = 0.16 + Math.random() * 0.14; sp.scale.set(k, k, 1); sp.renderOrder = 11;
      sp.position.set((Math.random() - 0.5) * W, Math.random() * H, (Math.random() - 0.5) * D);
      sp.userData = { v: 0.35 + Math.random() * 0.35, ph: Math.random() * Math.PI * 2, spin: (Math.random() < 0.5 ? -1 : 1) * (0.4 + Math.random() * 0.8) };
      this.points.add(sp); this.crystals.push(sp);
    }
  }
  update(dt, t, center) {
    if (center) this.points.position.set(center.x, 0, center.z);
    const p = this.points.geometry.attributes.position, a = p.array, s = this.seed;
    for (let i = 0; i < COUNT; i++) {
      const k = i * 3;
      a[k + 1] -= dt * s[k];
      a[k] += Math.sin(t * 0.8 + s[k + 1]) * s[k + 2] * dt * 0.6 + dt * 0.25;   // 살짝 바람 부는 쪽으로
      a[k + 2] += Math.cos(t * 0.6 + s[k + 1]) * s[k + 2] * dt * 0.3;
      if (a[k + 1] < 0) { a[k + 1] += H; a[k] = (Math.random() - 0.5) * W; a[k + 2] = (Math.random() - 0.5) * D; }
      if (a[k] > W / 2) a[k] -= W;
    }
    p.needsUpdate = true;
    for (const c of this.crystals) {
      const u = c.userData, q = c.position;
      q.y -= dt * u.v; q.x += (Math.sin(t * 0.7 + u.ph) * 0.4 + 0.25) * dt; q.z += Math.cos(t * 0.5 + u.ph) * 0.2 * dt;
      c.material.rotation += dt * u.spin;
      if (q.y < 0) { q.y += H; q.x = (Math.random() - 0.5) * W; q.z = (Math.random() - 0.5) * D; }
      if (q.x > W / 2) q.x -= W;
    }
  }
}
