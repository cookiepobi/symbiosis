# 지도 이미지 제작 기록

도구: built-in image_gen, imagegen 스킬. 로고와 기존 지도를 참조해 두 단계로 제작.

최종 적용 파일: `godot/assets/ui/map/village-logo-matte.png`

원본 지형 참조: `output/ui-first-draft/desktop_25.png`
로고 참조: `output/imagegen/meow-village-cottage-matte.png`

## 첫 제작 프롬프트

Use case: illustration-story / style-transfer.
Asset type: in-game village map background, landscape aspect ratio exactly 600:370.
Input 1 is the EXISTING MAP screenshot: the map rectangle spans approximately x409–1005, y320–688 in the 1672x941 image. Use ONLY this map rectangle as the spatial blueprint, not the surrounding UI or 3D scene.
Input 2 is the APPROVED UI art style. Match its warm cream paper, olive sage foliage, muted golden yellow, warm brown fine outlines, matte hand-drawn cut-paper shapes, very subtle paper fibers, charming restrained illustrated details.
Create a full-bleed flat top-down illustrated map, NOT a UI mockup. Preserve the exact road network, clearings, building yard footprints and tree distribution of input 1, with NO perspective distortion and NO relocation. Top=north.
Spatial anchors in percent of image width,height: five neighbor houses/yards at (18%,23%), (37%,23%), (54%,18%), (75%,24%), (28%,60%). Player home red-roof cottage/fenced yard at (75%,60%). Shop tiny warm coral-roof store at (90%,19%). Library at (46%,55%) inside the large round stone plaza centered (46%,60%). Breeding cottage at (32%,88%). These correspond to actual destinations: preserve their center locations precisely. Roads: upper horizontal lane near y34% linking north homes and shop; vertical winding spine at x55%; lower road joining x18%,y95% to x56%,y82% then x96%,y88%; west loop by the southwest neighbor into central plaza. Follow the reference map geometry as closely as possible. Original map background is light sage grass with scattered round tree groups along margins and between clearings.
Illustrate tiny cottage roof/door/fence motifs within their existing footprints. Keep roofs and paths legible, trees sparse enough to see roads, plenty of calm sage paper negative space. Add small leaf clusters, one or two tiny flowers, restrained cream cobblestone marks on central plaza. Flat matte warm colors, gently irregular hand-cut outlines, no heavy 3D shadows, no glossy rendering.
CRITICAL: NO TEXT, NO LABELS, NO NUMBERS, NO ICON PINS, NO PLAYER DOT, NO UI BUTTONS, NO LEGEND, NO BORDER FRAME, NO watermark. The game overlays real labels and clickable markers. Cover the full canvas edge to edge with the map.

## 로고 아트 스타일 일치 수정 프롬프트

Edit image1 village map ONLY its visual treatment, using image2 MEOW VILLAGE logo as the strict art-style master. Preserve EVERY building center, size, road shape, tree distribution, garden shape and overall top-down flat map layout of image1 exactly. Preserve image1 fullbleed landscape aspect ratio. Replace watercolor/gouache/paper fleck rendering with the logo's clean MATTE toon illustration style: rounded inflated-but-flat cartoon shapes; warm dark chocolate brown confident smooth outlines on buildings and foliage (not black); cream warm walls; warm yellow roofs/accent tiles; fresh warm olive green and light yellow green tree crowns; two or three discrete flat color steps with small crisp cel-shaded shadow lips, absolutely no soft gradients or glossy highlights. Cottage roof on player home remains warm terracotta, shop roof may remain muted peach. Other roofs use warm olive green like logo's house, with subtle broad gingham accents on one roof, not gray blue. Land light pastel warm yellow sage, paths sandy golden cream. Simplify stone and leaf details for a small in-game map, substantially reduce noisy grain. Keep restrained small flowers and foliage rounded like logo letter contours. NO text, letters, labels, numbers, markers, player dot, extra objects, new roads, new buildings or frame. This is a game map background matching the logo, not a logo composition. Image1 geometry invariant.

건물 그림과 길은 이미지이고, 선택 표시·목적지 목록·현재 위치·이동 동작은 실제 Godot UI다. 생성형 그림의 문/대문 위치와 실제 지도 좌표 사이에는 표시 전용 보정을 적용했다. 플레이어 표시와 목적지 표시가 같은 보정 함수를 사용하며, 이동 목적지와 월드 좌표는 기존 값을 유지한다.

## 최종 무테 지도: 테두리 나무 축소·건물 중심 크롭

- 제작: built-in image generation/edit mode.
- 적용 파일: `godot/assets/ui/map/village-lineless-cropped.png`.
- 실제 웹 검수: `output/web-ui-fx-dec03/map-web-final.jpg`.
- 기존 무테 지도에서 주변 나무를 줄이고 건물 중심으로 살짝 크롭했다. 아홉 건물과 도로를 유지하고 최종 문·대문 위치에 목적지 표시를 다시 맞췄다.
- 검증: 지도 모든 목적지 클릭·이동 감사 통과, 전체 단위 검사 77/77 통과, Web release export 완료.

Final edit prompt:

Use the attached OUTLINE-FREE village map EXACTLY as the existing artwork. User requests ONLY fewer trees at the edges and a slight building-focused crop. Keep all nine cottages/shop/library, road shapes, palette, matte lineless art style and interior objects unchanged. No new details. Remove about HALF the peripheral border trees: reduce the dense top border row and bottom border row to a few spaced small clusters. Remove the two largest trees touching the far left edge and the rightmost tree touching the far right edge. Fill removed areas with the SAME flat pale sage ground. Do not add new trees. Crop slightly to focus the buildings: take the input rectangle x=5% through98%, y=7% through95%. Keep ALL nine buildings fully visible, including roofs and fences, and existing roads. Do not rearrange or relocate them within this crop. Output a landscape full-bleed image, without a frame or extra margin. No contour outlines, text, pins, legend, border, frame, gradients or watermark. Retain the simple flat warm cream/olive/golden shapes.
