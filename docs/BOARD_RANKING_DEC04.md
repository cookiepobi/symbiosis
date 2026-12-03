# 게시판·인기 고양이 UI — 2026-12-04

인기 투표 화면을 기존 NotebookPaper의 물결 외곽선, 스티치, 나뭇잎, 접힌 종이 모서리와 이름 리본으로 통일했다. 1등은 상단 중앙의 큰 카드, 2·3등은 아래의 작은 카드로 배치했다. 모바일에서도 동일한 순서와 안전 여백을 사용한다. 등록·투표·취소와 기기 내 저장은 유지한다.

게시판은 데스크톱 맞춤 배율을 1.42배 확대했다. 기존 큰 종이 두 장을 배경에서 제거하고 새 포스터를 나무 위에 배치한 뒤 압정을 마지막에 그린다. 크리스마스 이미지는 배경 디테일을 줄이고 12/18만 남겼다. 게시판 진입 중 일반 HUD를 숨긴다.

검증: 기존 테스트 88/88 통과. 네이티브 게시판 도착·투표·취소·등록·닫기·이동 복구 검사 통과. 웹 및 모바일 레이아웃 확인.

## 이미지 자산

- godot/assets/ui/board/model-front-bare.png
- godot/assets/ui/board/christmas-date-2d.png

기존 게임 자산을 image_gen으로 편집했다. 아래는 사용한 원문 프롬프트다.

### 크리스마스 포스터

Edit this exact Christmas poster. KEEP the same three Santa cat characters (orange adult, white chubby adult, charcoal kitten), their costumes, poses and cute facial identity. Remove ALL existing text, including the top Korean headline and bottom release words. The ONLY text anywhere is exactly '12/18' in clear large warm coral lettering near the bottom; no word '출시', no other letters. Simplify the BACKGROUND into a clean flat 2D cel illustration with broad matte shapes: one simple snow-covered cottage, two or three fir silhouettes, a few large soft-edged snow drifts, sparse falling snow dots. Reduce tiny ornaments, mountain detail, wood grain, excessive snow texture and tiny window/gift details. Keep warm cream / olive / muted snow blue / coral red palette. Cats remain faithful to the supplied game models but use restrained flat toon shading. Printed landscape illustration within a portrait poster, no outer paper frame, no board or pushpin, no watermark. Make the overall image substantially simpler and more 2D than the input.

### 게시판 바탕

Precise removal edit of this exact transparent front-view noticeboard asset. REMOVE ONLY the two large blank cream papers at TOP LEFT and TOP RIGHT, including their pushpins. These are the big empty sheets flanking the smaller central cat silhouette paper. Restore continuous matching wooden board planks in the areas they occupied, with the same flat warm painted wood grain. Keep the CENTRAL top cat poster, all FOUR lower small paw/leaf/book/fish papers, ALL their pins, the blue slate roof, paw crest, lantern, bolts, braces, posts, flower boxes, colors, original pixel layout, proportions and silhouette unchanged. NO new papers, NO text, NO other design changes. Preserve the exact transparent canvas size/aspect ratio, board alignment and alpha transparency. This is the same game model artwork with just two paper rectangles erased, so live replacement posters can be pinned over bare wood. Do not move, zoom or redraw the rest.
