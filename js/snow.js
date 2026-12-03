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
    this.points = new THREE.Points(g, new THREE.PointsMaterial({ map: flakeTex(), size: 0.22, transparent: true, opacity: 0.9, depthWrite: false, fog: false, sizeAttenuation: true }));
    this.points.frustumCulled = false; this.points.renderOrder = 10;
    scene.add(this.points);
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
  }
}
