from pathlib import Path
import json,html,shutil
from PIL import Image,ImageDraw,ImageFont
root=Path('output/ui-polish-dec03')
names=['시작 화면','마을 HUD','내 고양이 · 수첩','내 고양이 · 넓게','고양이 확대','유전자','가계도','성묘 돌보기','고양이 상세','우리 확장 팝업','확장 단계','수입 받기','교배 · 부모 선택','교배 · 선택 완료','교배 확인','정원 가득 참','동물샵','교배 상대 상세','판매 목록','판매 확인','이웃 방문','교환 대상 선택','교환 확인','도감 목록','도감 상세','마을 지도','설정 · 화면','설정 · 소리','설정 · 도움말','설정 · 저장','설정 · 새 게임','백업 검증 실패','보상 알림','유전 실험실','우리 확장 확인','탄생 결과','아기 돌보기','유전 실험 결과','빈 고양이 목록','백업 불러오기 확인','장소 이용 안내','모인 수입']
mobile=['내 고양이 · 수첩','동물샵','교배 · 부모 선택','교환 확인','고양이 상세','마을 지도','소리 설정','유전 실험실','돌보기','도움말','유전자','가계도','긴 이름 · 판매','긴 이름 · 상세','우리 확장 확인']
rows=[]
for prefix,labels in [('desktop',names),('mobile-final',mobile)]:
 for i,name in enumerate(labels):
  old=None
  if prefix=='desktop':
   if i<=30: old=f'desktop_{i}.png'
   elif i<=33: old=f'desktop_{i+1}.png'
   elif i<=37: old=f'extra_{i-34}.png'
   elif i==38:old='states_1.png'
  else:
   m={0:1,1:5,2:4,5:7,6:8,7:9,8:3}
   if i in m:old=f'mobile_{m[i]}.png'
  before=None
  if old:
   source=Path('output/ui-first-draft')/old
   if source.exists():
    before=f'before-{prefix}_{i}.png';shutil.copy2(source,root/before)
  rows.append(dict(file=f'{prefix}_{i}.png',name=name,category='모바일' if prefix=='mobile-final' else '데스크톱',before=before))
for i,name in enumerate(['360px · 지도','360px · 우리 확장','360px · 긴 이름 판매','360px · 교환 확인']):
 rows.append(dict(file=f'small_{i}.png',name=name,category='모바일',before=None))
(root/'manifest.json').write_text(json.dumps(rows,ensure_ascii=False,indent=2),encoding='utf-8')
style='''body{margin:0;background:#f3ecd9;color:#684b2d;font-family:system-ui,sans-serif}header{padding:30px 4vw;background:#fff6df;border-bottom:2px dashed #d9bd8e}h1{margin:0 0 12px;font-size:28px}p{line-height:1.6}nav{display:flex;gap:8px;flex-wrap:wrap}button{border:0;border-radius:28px;padding:10px 18px;background:#dfe6ba;color:#43512c;cursor:pointer}main{display:grid;grid-template-columns:repeat(auto-fit,minmax(340px,1fr));gap:24px;padding:28px 4vw}figure{margin:0;border:1px solid #e1cca3;background:#fff6df;border-radius:22px;overflow:hidden}figure img{display:block;width:100%;height:275px;object-fit:contain;background:#e8dfcb}figcaption{padding:14px 18px}figcaption b{display:block;margin-bottom:10px}small{color:#967d61;font-size:12px}a{color:#536137}figure[hidden]{display:none}figcaption button{font-size:12px;padding:6px 12px;margin-right:8px}.map{display:block;max-width:100%;border-radius:16px}'''
body=''
for row in rows:
 before=f'<button onclick="swap(this)">수정 전 보기</button>' if row['before'] else ''
 body+=f'<figure data-category="{row["category"]}" data-after="{row["file"]}" data-before="{row["before"] or ""}"><a class="original" href="{row["file"]}" target="_blank"><img src="{row["file"]}" loading="lazy" alt="{html.escape(row["name"])}"></a><figcaption><b><small>{row["category"]} · </small>{row["name"]}</b>{before}<a href="{row["file"]}" target="_blank">원본 크기</a></figcaption></figure>'
script='''function filter(c){document.querySelectorAll('figure').forEach(x=>x.hidden=c!=='전체'&&x.dataset.category!==c)}function swap(b){let f=b.closest('figure'),old=b.dataset.old==='yes';b.dataset.old=old?'no':'yes';let src=old?f.dataset.after:f.dataset.before;f.querySelector('img').src=src;f.querySelector('.original').href=src;b.textContent=old?'수정 전 보기':'수정 후 보기'}'''
(root/'index.html').write_text(f'<!doctype html><html lang="ko"><meta charset="utf-8"><meta name="viewport" content="width=device-width,initial-scale=1"><title>MEOW VILLAGE UI 정밀 수정</title><style>{style}</style><header><h1>MEOW VILLAGE · UI 정밀 수정</h1><p>실제 게임 화면 {len(rows)}장 · 기준 세 UI에 맞춘 카드·글자·간격·크기 수정<br>지도는 로고를 직접 참조한 생성형 아트. 나머지는 실제 게임 UI 캡처입니다.</p><nav><button onclick="filter(\'전체\')">전체</button><button onclick="filter(\'데스크톱\')">데스크톱</button><button onclick="filter(\'모바일\')">모바일</button><a href="../">플레이</a></nav></header><main>{body}</main><script>{script}</script></html>',encoding='utf-8')
print(len(rows),'gallery records')
