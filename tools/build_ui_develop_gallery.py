from pathlib import Path
import json,html,shutil
from PIL import Image,ImageDraw,ImageFont
root=Path('output/ui-develop-dec03');prior=Path('output/ui-polish-dec03');labels=['빈 고양이 목록','도움말 수첩','기록 보관함','냥 수입','우리 정보','확장 단계','정원 안내','새 게임 안내','백업 확인','백업 오류','가계도','긴 백업 파일명']
old=[38,28,29,41,9,10,15,30,39,31,6,39];rows=[]
for kind in ['desktop','mobile']:
 for i,title in enumerate(labels):
  before=f'before-{kind}_{i}.png';src=prior/f'desktop_{old[i]}.png'
  if kind=='mobile':
   match={1:9,2:None,8:None,9:None,10:11,11:None}
   if i in match and match[i] is not None:src=prior/f'mobile-final_{match[i]}.png'
   else:src=None
  if src and src.exists():shutil.copy2(src,root/before)
  else:before=''
  rows.append(dict(file=f'{kind}_{i}.png',before=before,name=title,category='데스크톱' if kind=='desktop' else '모바일 360px'))
(root/'manifest.json').write_text(json.dumps(rows,ensure_ascii=False,indent=2),encoding='utf-8')
style='''body{margin:0;background:#f3ecd9;color:#684b2d;font-family:system-ui,sans-serif}header{padding:30px 4vw;background:#fff6df;border-bottom:2px dashed #d9bd8e}h1{margin:0 0 12px;font-size:28px}p{line-height:1.6}nav{display:flex;gap:10px;flex-wrap:wrap}button{border:0;border-radius:28px;padding:10px 18px;background:#dfe6ba;color:#43512c;cursor:pointer}main{display:grid;grid-template-columns:repeat(auto-fit,minmax(340px,1fr));gap:24px;padding:28px 4vw}figure{margin:0;border:1px solid #e1cca3;background:#fff6df;border-radius:22px;overflow:hidden}img{display:block;width:100%;height:285px;object-fit:contain;background:#e8dfcb}figcaption{padding:14px 18px}b{display:block;margin-bottom:10px}small{color:#967d61;font-size:12px}a{color:#536137}figure[hidden]{display:none}figcaption button{font-size:12px;padding:6px 12px;margin-right:8px}'''
body=''
for r in rows:
 compare='<button onclick="swap(this)">수정 전 보기</button>' if r['before'] else ''
 body+=f'<figure data-cat="{r["category"]}" data-after="{r["file"]}" data-before="{r["before"]}"><a class="original" href="{r["file"]}" target="_blank"><img loading="lazy" src="{r["file"]}" alt="{html.escape(r["name"])}"></a><figcaption><b><small>{r["category"]} · </small>{r["name"]}</b>{compare}<a href="{r["file"]}" target="_blank">원본 크기</a></figcaption></figure>'
js='''function filter(c){document.querySelectorAll('figure').forEach(f=>f.hidden=c!=='전체'&&f.dataset.cat!==c)}function swap(b){let f=b.closest('figure'),old=b.dataset.old==='yes';b.dataset.old=old?'no':'yes';let src=old?f.dataset.after:f.dataset.before;f.querySelector('img').src=src;f.querySelector('.original').href=src;b.textContent=old?'수정 전 보기':'수정 후 보기'}'''
(root/'index.html').write_text(f'<!doctype html><html lang="ko"><meta charset="utf-8"><meta name="viewport" content="width=device-width,initial-scale=1"><title>MEOW VILLAGE · UI 추가 개선</title><style>{style}</style><header><h1>MEOW VILLAGE · UI 추가 개선</h1><p>새 일러스트 5종 · 빈 상태 레이아웃 · 생활 안내 · 백업 · 수입 · 우리 · 가계도<br>실제 화면 24장. 이번에 변경한 화면만 모았습니다.</p><nav><button onclick="filter(\'전체\')">전체</button><button onclick="filter(\'데스크톱\')">데스크톱</button><button onclick="filter(\'모바일 360px\')">모바일 360px</button><a href="../?v=ui-develop">플레이</a></nav></header><main>{body}</main><script>{js}</script></html>',encoding='utf-8')
canvas=Image.new('RGB',(1600,1040),'#f4ecd8');draw=ImageDraw.Draw(canvas);font=ImageFont.truetype('C:/Windows/Fonts/malgun.ttf',21);titlefont=ImageFont.truetype('C:/Windows/Fonts/malgunbd.ttf',29)
draw.text((24,16),'MEOW VILLAGE · UI 추가 개선',font=titlefont,fill='#684b2d')
for j,i in enumerate([0,1,2,3,5,10]):
 row=rows[i];x=j%2*800;y=72+j//2*320;im=Image.open(root/row['file']).convert('RGB');im.thumbnail((780,275));canvas.paste(im,(x+(800-im.width)//2,y));draw.text((x+20,y+278),row['name'],font=font,fill='#684b2d')
canvas.save(root/'overview.jpg',quality=92)
target=Path('build/web/ui-develop');target.mkdir(exist_ok=True)
for file in root.iterdir():
 if file.suffix in ['.png','.html','.jpg'] and (file.name.startswith(('desktop_','mobile_','before-')) or file.name in ['index.html','overview.jpg']):shutil.copy2(file,target/file.name)
print('gallery',len(rows),'images')
