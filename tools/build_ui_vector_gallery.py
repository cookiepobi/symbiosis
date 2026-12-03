from pathlib import Path
import json,re,shutil
from PIL import Image,ImageDraw,ImageFont
root=Path('output/ui-vector-detail-dec03');old=Path('output/ui-remaining-dec03');dev=Path('output/ui-develop-dec03')
names=['내 고양이','동물샵','교배 확인','이웃 방문','교환 선택','교환 확인','저장 관리','도움말','고양이 상세','도감 검색 없음','우리 정보','확장 단계']
extras=['유전자','성장 중 돌보기','지도','실험실 설정','실험실 결과']
indices=[None,2,1,4,5,6,None,None,10,13,None,None]
rows=[]
for kind,category,labels in [('desktop','데스크톱',names),('mobile','모바일 320px',names+extras),('wide-mobile','모바일 430px',names)]:
 for i,title in enumerate(labels):
  before='';src=None
  if kind=='desktop':
   if indices[i] is not None:src=old/f'desktop_{indices[i]}.png'
   if i in [6,7,10,11]:src=dev/f'desktop_{ {6:2,7:1,10:4,11:5}[i]}.png'
  elif kind=='mobile':
   mapping={0:'stress_12.png',2:'stress_0.png',3:'stress_2.png',4:'stress_3.png',5:'stress_4.png',6:'regression_3.png',7:'regression_2.png',8:'stress_5.png',10:'regression_6.png',11:'regression_5.png',12:'stress_13.png',13:'stress_8.png',14:'stress_10.png',15:'regression_11.png',16:'regression_12.png'}
   if i in mapping:src=old/mapping[i]
  elif i<len(indices) and indices[i] is not None:src=old/f'wide-mobile_{indices[i]}.png'
  if src and src.exists():before=f'prior-{kind}_{i}.png';shutil.copy2(src,root/before)
  rows.append(dict(file=f'{kind}_{i}.png',before=before,name=title,category=category))
(root/'manifest.json').write_text(json.dumps(rows,ensure_ascii=False,indent=2),encoding='utf-8')
style=re.search('<style>(.*?)</style>',(old/'index.html').read_text(encoding='utf-8'),re.S)[1]
body=''
for r in rows:
 button='<button onclick="swap(this)">수정 전 보기</button>' if r['before'] else ''
 body+=f'<figure data-cat="{r["category"]}" data-after="{r["file"]}" data-before="{r["before"]}"><a class="original" href="{r["file"]}" target="_blank"><img loading="lazy" src="{r["file"]}" alt="{r["name"]}"></a><figcaption><b><small>{r["category"]} · </small>{r["name"]}</b>{button}<a href="{r["file"]}" target="_blank">원본 크기</a></figcaption></figure>'
js='''function filter(c){document.querySelectorAll('figure').forEach(f=>f.hidden=c!=='전체'&&f.dataset.cat!==c)}function swap(b){let f=b.closest('figure'),old=b.dataset.old==='yes';b.dataset.old=old?'no':'yes';let src=old?f.dataset.after:f.dataset.before;f.querySelector('img').src=src;f.querySelector('.original').href=src;b.textContent=old?'수정 전 보기':'수정 후 보기'}'''
filters=''.join(f'<button onclick="filter(\'{c}\')">{c}</button>' for c in ['전체','데스크톱','모바일 320px','모바일 430px'])
(root/'index.html').write_text(f'<!doctype html><html lang="ko"><meta charset="utf-8"><meta name="viewport" content="width=device-width,initial-scale=1"><title>MEOW VILLAGE · 벡터 디테일과 글자 규격</title><style>{style}</style><header><h1>MEOW VILLAGE · 벡터 디테일과 글자 규격</h1><p>기존 버튼·리본·책갈피·접힌 모서리·깅엄·잎 SVG 재사용<br>종이 안쪽 여백 최소 22 · 모바일 창 제목 21px · 본문/버튼 글자 크기 유지<br>실제 게임 캡처 {len(rows)}장. 수정 전과 후는 임시 게임의 고양이 외형이 다를 수 있습니다.</p><nav>{filters}<a href="../?v=ui-vector">플레이</a></nav></header><main>{body}</main><script>{js}</script></html>',encoding='utf-8')
font=ImageFont.truetype('C:/Windows/Fonts/malgunbd.ttf',22)
canvas=Image.new('RGB',(1440,926),'#f4ecd8');draw=ImageDraw.Draw(canvas)
for i,(source,label) in enumerate([(old/'stress_12.png','제목 · 수정 전'),(root/'mobile_0.png','제목 · 21px로 통일'),(old/'stress_4.png','확인창 · 수정 전'),(root/'mobile_5.png','벡터·여백 보완 후')]):
 im=Image.open(source).convert('RGB');im.thumbnail((352,850));canvas.paste(im,(i*360+(360-im.width)//2,60));draw.text((i*360+12,18),label,font=font,fill='#684b2d')
canvas.save(root/'comparison.jpg',quality=93)
issues=[];fonts=[]
for p in root.glob('layout-*.json'):
 d=json.loads(p.read_text(encoding='utf-8'))
 for key in ['unbounded_text','button_fit','cramped_text','surface_overflow','content_overflow']:
  if d.get(key):issues.append({'file':p.name,'check':key,'issues':d[key]})
 if '-320-' in p.name or '-430-' in p.name:
  for item in d.get('title_specs',[]):
   fonts.append(item)
   if item['size']!=21:issues.append({'file':p.name,'check':'mobile_title_size','title':item})
(root/'layout-summary.json').write_text(json.dumps({'states':len(list(root.glob('layout-*.json'))),'mobile_titles':fonts,'issues':issues},ensure_ascii=False,indent=2),encoding='utf-8')
target=Path('build/web/ui-vector');target.mkdir(exist_ok=True)
for file in root.iterdir():
 if file.suffix in ['.png','.html','.jpg'] and (file.name.startswith(('desktop_','mobile_','wide-mobile_','prior-')) or file.name in ['index.html','comparison.jpg']):shutil.copy2(file,target/file.name)
print('screens',len(rows),'issues',len(issues),'all images',all((root/r['file']).exists() for r in rows))
