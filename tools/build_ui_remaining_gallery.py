from pathlib import Path
import json,html,shutil,re
from PIL import Image,ImageDraw,ImageFont
root=Path('output/ui-remaining-dec03')
names=['교배 · 부모 선택','교배 확인','동물샵','교배 상대 상세','이웃 방문','교환 대상 선택','교환 확인','도감 목록','도감 상세','돌보기','고양이 상세','판매 목록','판매 확인','도감 · 검색 결과 없음']
stress=['긴 이름 · 교배 확인','긴 이름 · 교배 상대 상세','긴 이름 · 이웃 방문','긴 이름 · 교환 선택','긴 이름 · 교환 확인','긴 이름 · 상세','긴 이름 · 판매 목록','긴 이름 · 판매 확인','성장 중 아기 돌보기','긴 이름 · 도감','지도 회귀 확인','도움말 회귀 확인','긴 이름 · 내 고양이','긴 이름 · 유전자','긴 이름 · 가계도']
regression=['화면 설정','소리 설정','도움말','저장 관리','새 게임','확장 단계','우리 정보','모인 수입','확장 확인','긴 백업 파일명','빈 목록','유전 실험 설정','유전 실험 결과','지도']
rows=[];old=[12,14,16,17,20,21,22,23,24,7,8,18,19,None]
for kind,category,labels in [('desktop','데스크톱',names),('mobile','모바일 360px',names),('wide-mobile','모바일 430px',names),('stress','모바일 320px · 긴 이름',stress),('regression','모바일 320px · 회귀 검수',regression)]:
 for i,title in enumerate(labels):
  before='';src=None
  if kind=='mobile' and i<13:src=root/f'before_{i}.png'
  if kind=='desktop' and old[i] is not None:src=Path('output/ui-polish-dec03')/f'desktop_{old[i]}.png'
  if src and src.exists():before=f'prior-{kind}_{i}.png';shutil.copy2(src,root/before)
  rows.append(dict(file=f'{kind}_{i}.png',before=before,name=title,category=category))
(root/'manifest.json').write_text(json.dumps(rows,ensure_ascii=False,indent=2),encoding='utf-8')
style=re.search('<style>(.*?)</style>',Path('output/ui-develop-dec03/index.html').read_text(encoding='utf-8'),re.S)[1]
body=''
for r in rows:
 compare='<button onclick="swap(this)">수정 전 보기</button>' if r['before'] else ''
 body+=f'<figure data-cat="{r["category"]}" data-after="{r["file"]}" data-before="{r["before"]}"><a class="original" href="{r["file"]}" target="_blank"><img loading="lazy" src="{r["file"]}" alt="{html.escape(r["name"])}"></a><figcaption><b><small>{r["category"]} · </small>{r["name"]}</b>{compare}<a href="{r["file"]}" target="_blank">원본 크기</a></figcaption></figure>'
js='''function filter(c){document.querySelectorAll('figure').forEach(f=>f.hidden=c!=='전체'&&f.dataset.cat!==c)}function swap(b){let f=b.closest('figure'),old=b.dataset.old==='yes';b.dataset.old=old?'no':'yes';let src=old?f.dataset.after:f.dataset.before;f.querySelector('img').src=src;f.querySelector('.original').href=src;b.textContent=old?'수정 전 보기':'수정 후 보기'}'''
filters=''.join(f'<button onclick="filter(\'{c}\')">{c}</button>' for c in ['전체','데스크톱','모바일 360px','모바일 430px','모바일 320px · 긴 이름','모바일 320px · 회귀 검수'])
(root/'index.html').write_text(f'<!doctype html><html lang="ko"><meta charset="utf-8"><meta name="viewport" content="width=device-width,initial-scale=1"><title>MEOW VILLAGE · 나머지 UI 검수</title><style>{style}</style><header><h1>MEOW VILLAGE · 나머지 UI 검수</h1><p>교배 · 상점 · 이웃 · 교환 · 도감 · 돌보기 · 상세 · 판매<br>실제 캡처 {len(rows)}장. 320 / 360 / 430px 모바일, 긴 이름, 성장 중 아기 포함.<br>수정 전 이미지는 이전 배치 비교용이며 임시 게임의 이웃·고양이 외형은 달라질 수 있습니다.</p><nav>{filters}<a href="../?v=ui-remaining">플레이</a></nav></header><main>{body}</main><script>{js}</script></html>',encoding='utf-8')
font=ImageFont.truetype('C:/Windows/Fonts/malgunbd.ttf',21)
canvas=Image.new('RGB',(1440,872),'#f4ecd8');draw=ImageDraw.Draw(canvas)
for i,(file,label) in enumerate([('before_4.png','이웃 · 수정 전'),('mobile_4.png','이웃 · 수정 후'),('before_5.png','교환 · 수정 전'),('mobile_5.png','교환 · 수정 후')]):
 im=Image.open(root/file).convert('RGB');im.thumbnail((360,800));canvas.paste(im,(i*360,60));draw.text((i*360+16,18),label,font=font,fill='#684b2d')
canvas.save(root/'comparison.jpg',quality=93)
checks=[]
for p in root.glob('layout-*.json'):
 data=json.loads(p.read_text(encoding='utf-8'))
 for key in ['unbounded_text','button_fit','cramped_text','surface_overflow','content_overflow']:
  if data.get(key):checks.append({'file':p.name,'check':key,'issues':data[key]})
(root/'layout-summary.json').write_text(json.dumps({'states':len(list(root.glob('layout-*.json'))),'issues':checks},ensure_ascii=False,indent=2),encoding='utf-8')
dst=Path('build/web/ui-remaining');dst.mkdir(exist_ok=True)
for file in root.iterdir():
 if file.suffix in ['.png','.html','.jpg'] and (file.name.startswith(('desktop_','mobile_','wide-mobile_','stress_','regression_','prior-')) or file.name in ['index.html','comparison.jpg']):shutil.copy2(file,dst/file.name)
shutil.copy2(root/'manifest.json',dst/'manifest.json')
print('screens',len(rows),'layout issues',len(checks),'all images present',all((root/r['file']).exists() for r in rows))
