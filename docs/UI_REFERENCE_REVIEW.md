# UI 레이아웃 검토 — 2026-12-03

출처: [Animal Crossing: New Horizons UI 갤러리](https://interfaceingame.com/games/animal-crossing-new-horizons/) 및 [2페이지](https://interfaceingame.com/games/animal-crossing-new-horizons/page/2/).

실제 원본 이미지를 브라우저로 열어 확인한 화면 22개: Recipes inventory, Inventory, Nookphone, Insects, Map, Shop, Dialogue, Passport, Achievements, Recipe detail, Pocket inventory, Clothes inventory, Friends, Quest, Achievement details, Postcard, You got Nook Miles, Keyboard, Character, Start screen, Save data, In game.

게임 전체의 모든 상태를 확보한 것은 아니며, 공개 갤러리의 기능별 정지 화면을 비교했다. 로딩·크레딧 영상은 이번 상호작용 UI 범위에 포함하지 않았다. 원본 이미지나 닌텐도 자산은 게임에 넣지 않았다.

| 관찰한 배치 | 이번 게임 적용 |
|---|---|
| 소지품: 한 표면 위 개체들이 먼저 보임 | 목록에서 개별 카드·썸네일 배경을 없애고 선택 항목만 강조 |
| 제작·수집: 가로로 넓은 목록 | 데스크톱 주 패널을 최대 620 논리 px의 중앙 창으로 전환 |
| 도감: 작은 개체를 규칙적인 격자에 배치 | 데스크톱 도감 5열, 모바일 3열 |
| 여권·기록: 기록물의 재질로 구분 | 수첩 표지·제본은 도감과 내 고양이 상세에 집중 |
| 대화·상점: 현재 행동만 명확히 | 기존 확인창과 거래 상세 흐름 유지, 목록의 설명은 짧은 링크·툴팁으로 축약 |
| 월드 HUD: 장면을 우선 | 기존 최소 HUD 유지, 새 HUD나 미니맵 기능은 추가하지 않음 |
| 모바일 대응 | 하단 시트 최대 64%, 2열 목록·4행동 돌봄 유지 |

글꼴은 선택한 도현 + 고운돋움 유지. 기능·가격·저장·유전 규칙은 이번 레이아웃 변경과 분리.

실제 렌더: `../output/ui-open-layout/desktop_*.png`, `mobile_*.png`.
