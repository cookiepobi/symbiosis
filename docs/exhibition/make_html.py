import json, sys
data = json.load(open("report_data.json", encoding="utf-8"))
out = sys.argv[1]
HTML = r"""<!DOCTYPE html>
<html lang="ko"><head><meta charset="utf-8"><title>냥냥마을 전시 확률 시뮬레이션</title>
<meta name="viewport" content="width=device-width,initial-scale=1">
<style>
.viz-root{color-scheme:light;--surface-1:#fff;--surface-2:#f6f4ef;--line:#e4e0d6;--text-primary:#191919;--text-secondary:#666;
--series-1:#257de0;--series-2:#f47230;--series-3:#00b894;--accent:#e7a342}
@media (prefers-color-scheme:dark){.viz-root{color-scheme:dark;--surface-1:#191919;--surface-2:#222;--line:#333;--text-primary:#efefef;--text-secondary:#9c9c9c;
--series-1:#338ced;--series-2:#e76624;--series-3:#00a888}}
body{margin:0;font-family:"Pretendard","Apple SD Gothic Neo","Malgun Gothic",sans-serif}
.viz-root{background:var(--surface-1);color:var(--text-primary);padding:28px;max-width:1100px;margin:auto;line-height:1.55}
h1{font-size:24px;margin:0 0 4px}h2{font-size:18px;margin:34px 0 8px;border-top:1px solid var(--line);padding-top:22px}
h3{font-size:15px;margin:18px 0 6px}.sub{color:var(--text-secondary);font-size:13px}
.filters{display:flex;gap:18px;flex-wrap:wrap;position:sticky;top:0;background:var(--surface-1);padding:10px 0;z-index:5;border-bottom:1px solid var(--line)}
.seg{display:flex;border:1px solid var(--line);border-radius:8px;overflow:hidden}.seg button{border:0;background:none;color:var(--text-primary);padding:7px 14px;cursor:pointer;font:inherit;font-size:13px}
.seg button.on{background:var(--text-primary);color:var(--surface-1)}
.tiles{display:grid;grid-template-columns:repeat(auto-fit,minmax(200px,1fr));gap:12px;margin:14px 0}
.tile{background:var(--surface-2);border-radius:10px;padding:14px}.tile .k{font-size:12px;color:var(--text-secondary)}.tile .v{font-size:30px;font-weight:700}
.tile .d{font-size:12px;color:var(--text-secondary)}
.chip{display:inline-block;width:10px;height:10px;border-radius:3px;margin-right:6px;vertical-align:middle}
table{border-collapse:collapse;width:100%;font-size:13px;margin:6px 0}th,td{border-bottom:1px solid var(--line);padding:6px 8px;text-align:right}
th:first-child,td:first-child{text-align:left}th{color:var(--text-secondary);font-weight:600}
.charts{display:grid;grid-template-columns:1fr 1fr;gap:20px}@media(max-width:800px){.charts{grid-template-columns:1fr}}
.chart{position:relative}.legend{font-size:12px;color:var(--text-secondary);margin:4px 0}.legend span{margin-right:14px}
.tip{position:absolute;pointer-events:none;background:var(--surface-1);border:1px solid var(--line);border-radius:8px;padding:8px 10px;font-size:12px;box-shadow:0 4px 14px rgba(0,0,0,.12);display:none;white-space:nowrap}
.note{background:var(--surface-2);border-left:4px solid var(--accent);padding:10px 14px;border-radius:6px;font-size:13px;margin:10px 0}
ol li,ul li{margin:4px 0;font-size:14px}code{background:var(--surface-2);padding:1px 5px;border-radius:4px;font-size:12px}
</style></head><body><div class="viz-root">
<h1>냥냥마을 과제전 체험 · 확률 시뮬레이션</h1>
<div class="sub">게임 규칙(godot/scripts)을 그대로 옮긴 몬테카를로 시뮬레이션 · 조건마다 5,000판 · 조원 노션 기획의 튜토리얼(첫 교배 → 할머니 추천 → 이웃 교배)을 마친 상태에서 시작 · 5분(300초) 타이머는 목표 안내창의 [선글라스 낀 외계냥 찾기 / 산타냥 찾기] 버튼부터 잼 · 사랑방과 이웃집 사이를 걷는 시간 포함</div>
<div class="filters">
 <div><div class="sub">확률표</div><div class="seg" id="fPreset"></div></div>
 <div><div class="sub">맵 (성공 조건)</div><div class="seg" id="fTheme"></div></div>
</div>
<div id="goalLine" class="note"></div>
<div class="tiles" id="tiles"></div>
<h2>5분 안에 목표 고양이를 만날 확률 (누적)</h2>
<div class="charts"><div class="chart" id="c1"></div><div class="chart" id="c2"></div></div>
<div class="sub">왼쪽: 목표 고양이(성공), 오른쪽: "도파민" = 미시컬 털 또는 희귀 이상 스킨을 처음 본 시점. 세로 점선은 3분.</div>
<h2>플레이 방식별 결과</h2>
<table id="tPlayers"></table>
<div class="sub">정확히 이해 = 같은 등급끼리만, 높은 등급 쌍 우선, 형제면 사랑방 손님(같은 등급)과 미니게임. 교배 1번에 14초, 미니게임 +8초(성공률 90%), 걷는 시간까지 따져서 쌍을 고름.<br>
반쯤 이해(운에 맡김) = 절반은 아무 쌍이나, 절반은 같은 등급 내 고양이끼리. 교배 1번에 22초, 미니게임 +12초(성공률 65%). 거의 모름 = 항상 아무 쌍이나.</div>
<h2>교배 1번에 무엇이 나오나 (부모 등급이 같을 때)</h2>
<table id="tOdds"></table>
<div class="sub">부모 등급이 다르면 위 칸은 전부 0%이고 털색만 유전돼요. 외계 민트·라임은 선글라스를 끼고 나오므로, 외계냥일 때는 다른 스킨을 덮어써요. 일반 맵에는 산타 스킨이 없어요.</div>
<h3>튜토리얼이 끝났을 때 가진 고양이</h3>
<table><tr><th>고양이</th><th>등급</th><th>메모</th></tr>
<tr><td>검정♂ · 검정♀ (BBDDss)</td><td>커먼</td><td>검정♂는 튜토리얼 첫 교배에 씀</td></tr>
<tr><td>흰색♂ · 흰색♀ (BBDDSS)</td><td>언커먼</td><td>흰색♂는 이웃 교배에 씀 (쿨다운 20초)</td></tr>
<tr><td>첫 아기 (검정♂ × 사랑방 손님)</td><td>대개 커먼·언커먼</td><td>평범한 아기 (보너스 없음)</td></tr>
<tr><td>삼색♀ (흰색♂ × 이웃 삼색)</td><td>레어</td><td>튜토리얼이 정해 준 "특별한 아기". 20초 뒤 어른</td></tr>
<tr><td>이웃 5집 × 4마리</td><td>무작위</td><td>교배 무료, 미니게임 있음, 그 집까지 걸어가야 함</td></tr></table>
<h3>시작 고양이 4마리끼리 교배하면</h3>
<table><tr><th>쌍</th><th>등급</th><th>아기 털색</th><th>보너스 추첨</th></tr>
<tr><td>검정♂ × 검정♀ (BBDDss)</td><td>커먼 = 커먼</td><td>검정 100%</td><td>커먼 줄</td></tr>
<tr><td>흰색♂ × 흰색♀ (BBDDSS)</td><td>언커먼 = 언커먼</td><td>흰색 100%</td><td>언커먼 줄 (약 2.5배 유리)</td></tr>
<tr><td>검정 × 흰색</td><td>커먼 ≠ 언커먼</td><td>바이컬러 100%</td><td><b>없음</b></td></tr></table>
<h3>이 확률표에서 플레이어가 고른 쌍 (정확히 이해, 1판 평균)</h3>
<table id="tRoute"></table>
<h2>설정값 (게임에 넣은 값)</h2>
<table id="tParams"></table>
<h2>이상적인 플레이 루트</h2>
<ol>
<li><b>시작하자마자 흰색♂×흰색♀를 교배해요</b>(언커먼끼리). 20초 쿨다운 동안 검정♂×검정♀도 교배해요(커먼끼리도 보너스 추첨이 있어요).</li>
<li>흰색 아기들은 서로 형제라 짝지을 수 없어요. 그래서 <b>사랑방 손님 중 언커먼(흰색·치즈·라일락·블루 바이컬러)을 찾아</b> 내 흰 고양이와 미니게임 교배를 해요. 시뮬에서 최적 플레이의 교배 약 12번이 언커먼끼리, 약 5번이 커먼끼리였어요.</li>
<li><b>되도록 사랑방에 머물러요.</b> 튜토리얼이 끝나면 이웃집(삼색 고양이 집) 앞에 서 있는데, 사랑방까지 걸어서 약 7초, 먼 이웃집은 사랑방에서 15~20초 걸려요. 최적 플레이는 사랑방 손님으로 등급을 맞추고, 이웃집은 같은 등급 짝이 거기밖에 없을 때만 가요. 그래도 5분 중 약 30초는 걷는 데 써요.</li>
<li>튜토리얼에서 받은 <b>삼색♀(레어)</b>은 같은 레어 짝(삼색·라일락 바이컬러)이 드물어서 5분 안에는 거의 쓰이지 않아요. 대신 "희귀한 아기를 만났다"는 첫 도파민 역할을 해요.</li>
<li><b>절대 등급이 다른 쌍은 고르지 않아요</b>(검정×흰색 = 보너스 0%). 반쯤 이해한 사람과 정확히 이해한 사람의 차이는 거의 여기서 나와요.</li>
<li>미시컬 아기(오로라·우주 등)가 수컷·암컷으로 하나씩 생기면 20초 뒤 둘을 짝지어요. 미시컬 줄 확률이 가장 높지만, 5분 안에 이 쌍이 생기는 판은 드물어요(10판에 1번꼴).</li>
<li>교배 → 아기 확인 → 바로 다음 교배. 연출은 ⏩ 건너뛰기로 넘겨요. 쿨다운이 짧아서 <b>조작 속도가 곧 교배 횟수</b>예요(14초에 1번이면 5분에 약 18번).</li>
</ol>
<h2>읽는 법 · 주의</h2>
<ul>
<li>"반쯤 이해"의 조작 속도와 선택 비율은 가정값이에요. 실제 관람객 몇 명을 재 보고 고치면 정확도가 올라가요.</li>
<li>목표 성공률은 정확히 이해한 사람과 반쯤 이해한 사람을 반반으로 가정한 평균이에요. 반쯤 이해한 사람만 기준으로 20%를 맞추려면 스페셜 언커먼 줄을 약 9.6%, 산타 언커먼 줄을 약 4.9%까지 올려야 해요(이때 정확히 이해한 사람은 약 50%).</li>
<li>걷는 시간을 넣으니 예전 확률표로는 20% → 약 18%, 25% → 약 21.5%로 떨어져서, 미시컬(스페셜) 줄을 약 13~22%, 산타 줄을 약 6~19% 올렸어요.</li>
<li><b>현재 배포값</b>으로 일반 맵은 성공률이 0.3%예요. 외계냥(스페셜 4종 중 2종)과 선글라스 스킨(희귀 4종 중 1종)이 따로따로 걸려야 했기 때문이에요.</li>
</ul>
<div class="tip" id="tip"></div>
</div>
<script>
const DATA=__DATA__;
const PL=[["expert","정확히 이해","--series-1"],["half","반쯤 이해(운)","--series-2"],["novice","거의 모름","--series-3"]];
const GR=["커먼","언커먼","레어","에픽","미시컬"];
let preset="전시 20%",theme="normal";
const css=v=>getComputedStyle(document.querySelector('.viz-root')).getPropertyValue(v).trim();
function seg(id,opts,get,set){const el=document.getElementById(id);el.innerHTML="";opts.forEach(([v,l])=>{const b=document.createElement('button');b.textContent=l;b.className=get()==v?"on":"";b.onclick=()=>{set(v);draw()};el.appendChild(b)})}
function line(el,key,title){
 const W=500,H=260,m={l:40,r:14,t:26,b:30};const E=DATA[preset].themes[theme].players;
 const xs=i=>m.l+(i*10/300)*(W-m.l-m.r);let mx=0;PL.forEach(p=>mx=Math.max(mx,...E[p[0]][key]));const top=Math.max(20,Math.ceil(mx/20)*20);
 const ys=v=>H-m.b-(v/top)*(H-m.t-m.b);
 let s=`<svg viewBox="0 0 ${W} ${H}" width="100%" role="img" aria-label="${title}"><text x="${m.l}" y="14" font-size="13" font-weight="600" fill="${css('--text-primary')}">${title}</text>`;
 for(let v=0;v<=top;v+=top/4){s+=`<line x1="${m.l}" x2="${W-m.r}" y1="${ys(v)}" y2="${ys(v)}" stroke="${css('--line')}"/><text x="${m.l-6}" y="${ys(v)+4}" font-size="10" text-anchor="end" fill="${css('--text-secondary')}">${v}%</text>`}
 for(let t=0;t<=300;t+=60)s+=`<text x="${xs(t/10)}" y="${H-10}" font-size="10" text-anchor="middle" fill="${css('--text-secondary')}">${t/60}분</text>`;
 s+=`<line x1="${xs(18)}" x2="${xs(18)}" y1="${m.t}" y2="${H-m.b}" stroke="${css('--text-secondary')}" stroke-dasharray="3 3"/>`;
 PL.forEach(([k,l,c])=>{const a=E[k][key];s+=`<polyline fill="none" stroke="${css(c)}" stroke-width="2" points="${a.map((v,i)=>xs(i)+","+ys(v)).join(" ")}"/>`;
  s+=`<circle cx="${xs(30)}" cy="${ys(a[30])}" r="4" fill="${css(c)}" stroke="${css('--surface-1')}" stroke-width="2"/><text x="${xs(30)-6}" y="${ys(a[30])-7}" font-size="11" text-anchor="end" fill="${css('--text-primary')}">${a[30]}%</text>`});
 s+=`<line id="x_${el.id}" y1="${m.t}" y2="${H-m.b}" stroke="${css('--text-secondary')}" visibility="hidden"/><rect x="${m.l}" y="${m.t}" width="${W-m.l-m.r}" height="${H-m.t-m.b}" fill="transparent"/></svg>`;
 el.innerHTML=s+`<div class="legend">${PL.map(p=>`<span><i class="chip" style="background:${css(p[2])}"></i>${p[1]}</span>`).join("")}</div>`;
 const svg=el.querySelector('svg'),tip=document.getElementById('tip'),xl=el.querySelector('#x_'+el.id);
 svg.onmousemove=ev=>{const r=svg.getBoundingClientRect();const x=(ev.clientX-r.left)*W/r.width;let i=Math.round((x-m.l)/(W-m.l-m.r)*30);if(i<0||i>30){tip.style.display="none";return}
  xl.setAttribute('x1',xs(i));xl.setAttribute('x2',xs(i));xl.setAttribute('visibility','visible');
  const sec=i*10;tip.innerHTML=`<b>${Math.floor(sec/60)}분 ${String(sec%60).padStart(2,"0")}초까지</b><br>`+PL.map(p=>`<i class="chip" style="background:${css(p[2])}"></i>${p[1]} ${E[p[0]][key][i]}%`).join("<br>");
  const root=document.querySelector('.viz-root').getBoundingClientRect();tip.style.display="block";tip.style.left=(ev.clientX-root.left+14)+"px";tip.style.top=(ev.clientY-root.top+window.scrollY-root.top*0+10)+"px"};
 svg.onmouseleave=()=>{tip.style.display="none";xl.setAttribute('visibility','hidden')};
}
function draw(){
 seg("fPreset",Object.keys(DATA).map(k=>[k,k]),()=>preset,v=>preset=v);
 seg("fTheme",[["normal","일반 맵 · 외계 선글라스냥"],["christmas","크리스마스 맵 · 산타냥"]],()=>theme,v=>theme=v);
 const T=DATA[preset].themes[theme],E=T.players,P=DATA[preset].params;
 document.getElementById('goalLine').innerHTML=theme=="normal"?"<b>일반 맵 성공 조건</b>: 외계 민트 또는 외계 라임 털(미시컬 등급) 고양이. 이제 이 털은 언제나 선글라스를 끼고 태어나요.":"<b>크리스마스 맵 성공 조건</b>: 산타 스킨(최고 스킨)을 입은 산타냥.";
 const t=[["5분 성공률 (반반 평균)",T.mix+"%","정확히 이해와 반쯤 이해를 반반으로 섞은 값"],["정확히 이해",E.expert.success+"%",`3분까지 ${E.expert.success3}% · 교배 약 ${E.expert.breeds_med}번`],
  ["반쯤 이해(운)",E.half.success+"%",`3분까지 ${E.half.success3}% · 교배 약 ${E.half.breeds_med}번`],["3분 안에 도파민",`${E.expert.dopa3}% / ${E.half.dopa3}%`,"미시컬 털 또는 희귀 이상 스킨 (정확히 / 반쯤)"]];
 document.getElementById('tiles').innerHTML=t.map(x=>`<div class="tile"><div class="k">${x[0]}</div><div class="v">${x[1]}</div><div class="d">${x[2]}</div></div>`).join("");
 line(document.getElementById('c1'),"curve","목표 고양이를 만난 비율");line(document.getElementById('c2'),"dcurve","도파민(미시컬·희귀 스킨)을 본 비율");
 document.getElementById('tPlayers').innerHTML=`<tr><th>플레이 방식</th><th>5분 성공</th><th>3분 성공</th><th>3분 도파민</th><th>5분 도파민</th><th>교배 횟수 (하위10%–중앙–상위10%)</th><th>보너스 추첨이 걸린 교배 비율</th><th>쓴 냥 (상위 5%)</th><th>걷는 데 쓴 시간 (평균)</th></tr>`+
  PL.map(([k,l,c])=>{const r=E[k];return `<tr><td><i class="chip" style="background:${css(c)}"></i>${l}</td><td><b>${r.success}%</b></td><td>${r.success3}%</td><td>${r.dopa3}%</td><td>${r.dopa5}%</td><td>${r.breeds_p10} – ${r.breeds_med} – ${r.breeds_p90}번</td><td>${r.bonus_share}%</td><td>${r.spent_p95}냥</td><td>${r.travel_avg}초</td></tr>`}).join("");
 const keys=Object.keys(T.per_breed[0]).filter(k=>k!="goal");
 document.getElementById('tOdds').innerHTML=`<tr><th>부모 등급 (둘 다)</th>${keys.map(k=>`<th>${k}</th>`).join("")}<th>목표 확률 / 1회</th><th>5분 안에 이 쌍만 15번 교배하면</th></tr>`+
  T.per_breed.map((r,g)=>`<tr><td>${GR[g]}</td>${keys.map(k=>`<td>${r[k]}%</td>`).join("")}<td><b>${r.goal}%</b></td><td>${(100*(1-Math.pow(1-r.goal/100,15))).toFixed(1)}%</td></tr>`).join("");
 const R=T.route;document.getElementById('tRoute').innerHTML=Object.keys(R).length?`<tr><th>쌍 (아빠-엄마 등급)</th><th>1판 평균 횟수</th></tr>`+Object.entries(R).map(([k,v])=>{const [a,b]=k.split("-").map(Number);return `<tr><td>${GR[a]} × ${GR[b]}</td><td>${v}번</td></tr>`}).join(""):`<tr><td>현재 배포값은 루트를 계산하지 않았어요</td></tr>`;
 document.getElementById('tParams').innerHTML=`<tr><th>항목</th><th>값</th></tr>`+[["교배 쿨다운 (부모)",P.cooldown+"초"],["아기 → 어른",P.growth+"초"],["시작 냥",P.coins+"냥"],["우리 정원",P.capacity+"마리"+(P.capacity>19?" (최고 단계 + 전시 확장)":"")],
  ["스페셜 털 (커먼→미시컬)",(P.special||DATA[preset].tables.normal.map(r=>r[0])).map(v=>(v*100).toFixed(1)+"%").join(" / ")],
  ["산타 스킨 (커먼→미시컬)",(P.santa||DATA[preset].tables.christmas.map(r=>r[3])).map(v=>(v*100).toFixed(1)+"%").join(" / ")],
  ["희귀 스킨",DATA[preset].tables.normal.map(r=>(r[2]*100).toFixed(0)+"%").join(" / ")],["일반 스킨",DATA[preset].tables.normal.map(r=>(r[1]*100).toFixed(0)+"%").join(" / ")]].map(r=>`<tr><td>${r[0]}</td><td>${r[1]}</td></tr>`).join("");
}
draw();
</script></body></html>"""
open(out, "w", encoding="utf-8").write(HTML.replace("__DATA__", json.dumps(data, ensure_ascii=False)))
print("wrote", out)
