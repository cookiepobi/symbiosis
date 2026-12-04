// 크리스마스 맵: 화면 주변에 내리는 눈 결정 (카메라가 보는 곳을 따라다니는 상자 안에서 반복)
// 2026-12-04: 둥근 눈송이 대신 육각 눈 결정만. 결정마다 크기·회전이 달라서 점 하나하나를 셰이더로 돌려 그림
import * as THREE from 'three';

const COUNT = 900, W = 60, H = 26, D = 50;

// 육각 눈 결정 그림: 가지 6개 + 곁가지, 가운데 육각형. 테두리는 아주 옅은 하늘색
function crystalTex() {
  const S = 128, c = document.createElement('canvas'); c.width = c.height = S;
  const g = c.getContext('2d'); g.translate(S / 2, S / 2);
  g.strokeStyle = 'rgba(255,255,255,0.95)'; g.lineCap = 'round'; g.shadowColor = 'rgba(175,200,228,0.55)'; g.shadowBlur = 3;
  for (let i = 0; i < 6; i++) {
    g.save(); g.rotate(i * Math.PI / 3);
    g.lineWidth = 7; g.beginPath(); g.moveTo(0, 0); g.lineTo(0, -54); g.stroke();
    g.lineWidth = 5;
    for (const [y, l] of [[-22, 14], [-38, 11]]) { g.beginPath(); g.moveTo(0, y); g.lineTo(-l, y - l); g.moveTo(0, y); g.lineTo(l, y - l); g.stroke(); }
    g.restore();
  }
  g.lineWidth = 5; g.beginPath();
  for (let i = 0; i <= 6; i++) { const a = i * Math.PI / 3 + Math.PI / 6; g[i ? 'lineTo' : 'moveTo'](Math.cos(a) * 12, Math.sin(a) * 12); }
  g.stroke();
  const t = new THREE.CanvasTexture(c); t.colorSpace = THREE.SRGBColorSpace; return t;
}

export class Snow {
  constructor(scene) {
    const pos = new Float32Array(COUNT * 3), size = new Float32Array(COUNT), rot = new Float32Array(COUNT);
    this.seed = new Float32Array(COUNT * 4);
    for (let i = 0; i < COUNT; i++) {
      pos[i * 3] = (Math.random() - 0.5) * W; pos[i * 3 + 1] = Math.random() * H; pos[i * 3 + 2] = (Math.random() - 0.5) * D;
      size[i] = 0.14 + Math.random() * 0.16; rot[i] = Math.random() * Math.PI * 2;
      this.seed[i * 4] = 0.45 + Math.random() * 0.5;                              // 떨어지는 속도
      this.seed[i * 4 + 1] = Math.random() * Math.PI * 2;                          // 좌우 흔들림 위상
      this.seed[i * 4 + 2] = 0.4 + Math.random() * 0.6;                            // 흔들림 폭
      this.seed[i * 4 + 3] = (Math.random() < 0.5 ? -1 : 1) * (0.3 + Math.random() * 0.9);   // 도는 속도
    }
    const g = new THREE.BufferGeometry();
    g.setAttribute('position', new THREE.BufferAttribute(pos, 3));
    g.setAttribute('size', new THREE.BufferAttribute(size, 1));
    g.setAttribute('rot', new THREE.BufferAttribute(rot, 1));
    this.uniforms = { map: { value: crystalTex() }, scale: { value: 400 }, maxSize: { value: 20 }, opacity: { value: 0.92 } };
    const mat = new THREE.ShaderMaterial({
      uniforms: this.uniforms, transparent: true, depthWrite: false,
      vertexShader: `attribute float size; attribute float rot; uniform float scale; uniform float maxSize; varying float vRot;
        void main() { vRot = rot; vec4 mv = modelViewMatrix * vec4(position, 1.0); gl_Position = projectionMatrix * mv;
          gl_PointSize = min(size * scale / -mv.z, maxSize); }   // 카메라 바로 앞을 지나도 너무 커지지 않게`,
      fragmentShader: `uniform sampler2D map; uniform float opacity; varying float vRot;
        void main() { vec2 c = gl_PointCoord - 0.5; float s = sin(vRot), k = cos(vRot);
          vec2 uv = vec2(k * c.x - s * c.y, s * c.x + k * c.y) + 0.5;
          vec4 t = texture2D(map, uv); if (t.a < 0.02) discard;
          gl_FragColor = vec4(t.rgb, t.a * opacity);
        }`,
    });
    this.points = new THREE.Points(g, mat);
    this.points.frustumCulled = false; this.points.renderOrder = 10;
    scene.add(this.points);
  }
  update(dt, t, center, camera, renderer) {
    if (center) this.points.position.set(center.x, 0, center.z);
    // 점 크기를 화면 높이에 맞춤 (PointsMaterial 의 sizeAttenuation 과 같은 계산)
    const h = renderer ? renderer.domElement.height : innerHeight * devicePixelRatio, proj = camera ? camera.projectionMatrix.elements[5] : 1.8;
    this.uniforms.scale.value = h * 0.5 * proj; this.uniforms.maxSize.value = h * 0.022;
    const P = this.points.geometry.attributes.position, a = P.array, R = this.points.geometry.attributes.rot.array, s = this.seed;
    for (let i = 0; i < COUNT; i++) {
      const k = i * 3, q = i * 4;
      a[k + 1] -= dt * s[q];
      a[k] += Math.sin(t * 0.8 + s[q + 1]) * s[q + 2] * dt * 0.6 + dt * 0.25;   // 살짝 바람 부는 쪽으로
      a[k + 2] += Math.cos(t * 0.6 + s[q + 1]) * s[q + 2] * dt * 0.3;
      R[i] += dt * s[q + 3];
      if (a[k + 1] < 0) { a[k + 1] += H; a[k] = (Math.random() - 0.5) * W; a[k + 2] = (Math.random() - 0.5) * D; }
      if (a[k] > W / 2) a[k] -= W;
    }
    P.needsUpdate = true; this.points.geometry.attributes.rot.needsUpdate = true;
  }
}
