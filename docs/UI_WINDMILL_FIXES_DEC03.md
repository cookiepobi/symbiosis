# 풍차·돌봄 UI·도서관 동선 수정

| 요청 | 반영 |
| --- | --- |
| 공개 버전과 같은 풍차 | 동물샵 건물을 제거하고 원래 풍차 소품을 (33.5,-21.5), 배율 1.6으로 이동. 기존 blades 회전 -0.7 rad/s 유지 |
| 지도 | 우측 위 상점 그림만 풍차로 변경. 상점 목적지와 목록 제거, 기본 선택은 도서관. 나머지 건물·도로·색감 유지 |
| 모바일 이웃 방문 | 제목 좌측 36, 위쪽 42, 박음질 구분선 88, 본문 시작 108 논리 픽셀로 조정 |
| 모바일 돌봄 | 웹과 같은 수첩·리본·원형 아이콘의 세로 행동 목록. 아기 돌봄과 재사용 대기시간 유지 |
| 웹 돌봄 | 자식 내용의 최소 높이+44로 높이 계산. 하단 빈 공간 제거, 화면 왼쪽 세로 중앙 정렬 |
| 하단 고양이 | 열려 있던 턱 모양 대신 둥글게 닫힌 전체 얼굴 SVG 실루엣 |
| 도서관 앞 길막힘 | 회전 건물의 축 정렬 상자 대신 실제 회전 사각형으로 검사. 직접 이동과 A*가 같은 판정 사용. 목적지도 가까운 빈 지점으로 보정 |
| NPC·고양이 원형 표시 | 별 그림 제거. 금색과 크림색의 두꺼운 고리가 확산·혼합·페이드되는 셰이더. 메시 자체 크기 맥동 제거. 클릭·길찾기 반짝이는 유지 |

판매는 기존 고양이 상세의 판매 확인창에서 계속 이용한다. 옛 상점 이동 안내는 내 고양이 화면으로 연결된다. 고양이 모델·유전 규칙·저장 데이터 변경 없음.

검증: 단위 검사 81/81, 회전 충돌 모서리의 통과/벽 차단 회귀 검사 포함. 실제 마을에서 세 접근 경로의 캐릭터를 도서관까지 직접 이동시켜 완주 확인. 지도 모든 목적지 클릭 검사 통과. 1366×768 및 390×844 캡처에서 텍스트/버튼/창 범위 초과 감사 0건. 실제 Web 빌드에서도 돌봄창과 모바일 제목 확인.

## 지도 생성 기록

Built-in image generation edit mode. 적용 파일: `godot/assets/ui/map/village-windmill.png`. 원본 유지: `village-lineless-cropped.png`.

최종 프롬프트:

Precise object edit of the supplied game village map. Change ONLY the tiny peach/coral awning shop at the upper right (center x90%, y20%) into a small charming wooden windmill with four clearly visible cream-and-golden wooden blades and warm olive/golden roof, matching the existing matte lineless flat cut-paper illustration. Fit it within the SAME footprint and preserve the road entrance at x89%,y28%. Keep EVERY other pixel composition as close as possible: all eight other buildings, plaza, roads, foliage, palette, aspect ratio, sparse perimeter trees, crop and fullbleed background unchanged. NO new paths, NO text, labels, icons, markers, frame or outline strokes. The windmill replaces the shop; do not add another building. This is a subtle in-game map asset edit, not a UI mockup.
