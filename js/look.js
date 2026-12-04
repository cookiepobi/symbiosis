// 비포/애프터 비교 (2026-11-29 색 보정)
// ?look=before → assets/before/ , ?look=alt → assets/looks/alt/ 에 저장해 둔 다른 버전 파일을 씀.
// 각 폴더의 files.json 목록에 없는 파일은 원래(assets/) 그대로. 화면 왼쪽 아래 버튼으로 전환 (페이지를 다시 불러옴).
// 비교가 끝나면 이 파일과 assets/before/, assets/looks/ 를 지우고
// props.js · world.js · main.js 의 lookUrl / loadLook / addLookToggle 호출을 원래대로 되돌리면 됨.
const LOOKS = [
  { id: '', label: '애프터', dir: null },
  { id: 'before', label: '비포', dir: 'before/' },
  { id: 'alt', label: '흙길·돌 대안', dir: 'looks/alt/' },
  { id: 'roof', label: '지붕 비포', dir: 'looks/roof/' },   // 지금 건물에 지붕만 색 보정 전 원본 색
  { id: 'wood', label: '밝은 나무', dir: 'looks/wood/' },   // 쨍한 지붕 + 건물 나무를 밝은 베이지 원목으로
  { id: 'cottage', label: '동화집', dir: 'looks/cottage/' },   // 꿀색 원목 + 크림 회벽 + 베이지 돌 받침, 바닥은 연한 원목
];
const q = new URLSearchParams(location.search);
const current = LOOKS.find(l => l.id === (q.get('look') || '')) ?? LOOKS[0];
// 테마 맵 (2026-12-03): christmas/index.html 이 NV_THEME='christmas' 를 정함 (또는 ?theme=christmas).
// assets/themes/<테마>/files.json 에 있는 파일만 테마 버전으로 바꿔 끼우고, 나머지는 원래 맵 파일 그대로.
const THEMES = { christmas: 'themes/christmas/' };
const themeId = globalThis.NV_THEME || q.get('theme') || '';
export const THEME = THEMES[themeId] ? themeId : '';
let themeList = new Set();
export const LOOK_BEFORE = current.id === 'before';
let list = new Set();
export async function loadLook() {
  if (THEME) {
    try { themeList = new Set(await (await fetch(new URL('../assets/' + THEMES[THEME] + 'files.json', import.meta.url), { cache: 'no-store' })).json()); }
    catch { themeList = new Set(); }
  }
  if (!current.dir) return;
  try { list = new Set(await (await fetch(new URL('../assets/' + current.dir + (current.files ?? 'files.json'), import.meta.url), { cache: 'no-store' })).json()); }
  catch { list = new Set(); }
}
// 눈길 시안 비교용 (2026-12-04): 크리스마스 맵 ?path=b|b1|b2 → textures/path_<x>.png
const pathAlt = THEME && /^[a-z0-9]{1,3}$/.test(q.get('path') || '') ? 'textures/path_' + q.get('path') + '.png' : '';
export const lookUrl = rel => {
  if (pathAlt && rel === 'textures/dirt_path_soft.png') return new URL('../assets/' + THEMES[THEME] + pathAlt, import.meta.url).href;
  return new URL('../assets/' + (current.dir && list.has(rel) ? current.dir : themeList.has(rel) ? THEMES[THEME] : '') + rel, import.meta.url).href;
};
export function addLookToggle() {
  const bar = document.createElement('div');
  Object.assign(bar.style, { position: 'fixed', left: '12px', bottom: '12px', zIndex: 9999, display: 'flex', gap: '4px', padding: '4px',
    borderRadius: '999px', background: 'rgba(255,250,240,.92)', boxShadow: '0 2px 8px rgba(0,0,0,.2)', font: '600 13px sans-serif' });
  for (const l of LOOKS) {
    const b = document.createElement('button'); b.textContent = l.label;
    const on = l === current;
    Object.assign(b.style, { border: 'none', borderRadius: '999px', padding: '6px 12px', cursor: 'pointer', font: 'inherit',
      background: on ? '#5b4a3a' : 'transparent', color: on ? '#fff' : '#5b4a3a' });
    b.onclick = () => { if (on) return; const u = new URL(location.href); if (l.id) u.searchParams.set('look', l.id); else u.searchParams.delete('look'); location.href = u.href; };
    bar.appendChild(b);
  }
  document.body.appendChild(bar);
}
