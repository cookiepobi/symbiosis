# Godot 전환

웹 프로토타입(JavaScript + Three.js, 저장소 루트)의 기능을 Godot 4.7(`godot/`)로 옮겼습니다. **유전자좌만 고양이 유전 가이드로 바꾸고**, 나머지 규칙·화면·연출은 웹과 같게 구현했습니다. 웹 버전과 GitHub Pages 배포는 그대로 남아 있습니다.

## 실행

- 에디터: `godot/project.godot` 열기 → F5 (메인 씬 `scenes/main.tscn`)
- 개발용 시간 버튼(+1시간/+1일): 실행 인자에 `-- --dev`
- 에셋 미리보기: 에디터에서 `scenes/asset_preview/asset_preview.tscn` 열고 F6
- 테스트: `godot --headless --path godot --import` 후 `godot --headless --path godot -s res://tests/run_tests.gd`
- 저장 위치: `user://catgene-save-v1.json` (Windows: `%APPDATA%\Godot\app_userdata\냥냥 빌리지\`)

## 결정 사항

| 항목 | 결정 |
|---|---|
| 엔진 / 언어 | Godot 4.7.2 / GDScript |
| 렌더러 | Compatibility (PC·웹·모바일 공통) |
| 유전 규칙 | 고양이 유전 가이드: B/D/S 3좌위, 기본 8종 |
| 등급 | **희귀도(멘델 비율 27:9:3:1) 기준 4등급** — 커먼·언커먼·레어·에픽 |
| 스페셜 의상 | 부모 등급이 **같을 때만**. 커먼 1% · 언커먼 7% · 레어 10% · 에픽 15%. 등급이 다르면 의상 없음 |
| 글꼴 | 제목·버튼·주요 표시 Jua, 본문 고운돋움 (둘 다 SIL OFL, `godot/assets/fonts`) |

### 유전 가이드 기준 등급

| 등급 | 외형 | BbDdSs × BbDdSs에서의 비율 |
|---|---|---|
| 커먼 | 블랙 바이컬러 | 27/64 (42.19%) |
| 언커먼 | 블랙, 초콜릿 바이컬러, 블루 바이컬러 | 각 9/64 (14.06%) |
| 레어 | 초콜릿, 블루, 라일락 바이컬러 | 각 3/64 (4.69%) |
| 에픽 | 라일락 | 1/64 (1.56%) |

가이드 이미지의 예시 4 비율 라벨(블랙 42.19% / 블랙 바이컬러 14.06%)은 서로 바뀌어 있어 멘델 법칙대로 구현했습니다.

### 웹 7등급 → 4등급에 맞춘 값

웹에서 등급별 배열이던 값은 앞 4칸을 씁니다 (`scripts/core/params.gd`).
- 시간당 수입 1·2·4·8냥, 판매가 10·25·60·150냥, 도감 보상 5·10·20·40냥
- 판타지(웹: 최고 등급 미시컬에서 10%) → 최고 등급 **에픽**에서 10%
- 창업 개체군 빈도: B 0.7 / b 0.3 (웹의 b·bl 합침), D 0.7 / d 0.3, S 0.28 / s 0.72
- 숨은 열성 보인자 수 = 이형접합 좌위 수 (가격 +15%씩)
- 의상 목록은 가이드의 7종(요리사·마법사·왕관·선장·탐정·산타·탐험가). 탐험가 모자는 새로 만들었고, 웹에만 있던 한복·우주비행사·딸기 모자·노란 우비는 뺐습니다.

웹 저장 파일(12좌위)은 유전자 구조가 달라 Godot에서 불러올 수 없습니다(복구 화면이 원본을 보호).

## 옮긴 기능과 파일

| 웹 | Godot | 내용 |
|---|---|---|
| `rng.js` | `scripts/core/rng.gd` | mulberry32·hashSeed 비트 단위 동일 (웹과 같은 수열, 테스트로 확인) |
| `genes.js`, `engine.js` | `scripts/genetics/genetics.gd`, `scripts/core/cat_engine.gd` | 유전(가이드), 외형 파라미터 유전·변이, SPECIAL 4종, 판타지, 의상, 근친 규칙, 가격·수입 |
| `params.js` | `scripts/core/params.gd` | 쿨다운 24h, 성장 1h, 우리 레벨 8단계, 샵 6h 입고 등 |
| `game.js`, `save-data.js`, `recovery.js` | `scripts/core/game_state.gd`, `save_data.gd`, `scripts/main.gd` | 보유·샵·이웃·도감·수입(소수 이월, 24h 상한)·판매·교환·교배·저장 검사·복구 화면 |
| `personality.js`, `wellbeing.js` | `personality.gd`, `wellbeing.gd` | 1시간 돌봄 → 소프트맥스 성격, 편안함, 화장실 |
| `behavior.js`, `navigation.js`, `locations.js`, `next-step.js`, `village-map.js` | `behavior.gd`, `navigation.gd`, `locations.gd`, `scripts/ui/village_map_view.gd` | 성격별 행동·쉼터·인사, A* 길찾기, 장소 메뉴, 다음 할 일, 마을 지도 |
| `cat3d.js`, `appearance.js`, `textures.js` | `scripts/render/cat_model.gd`, `cat_textures.gd`, `raster.gd`, `three_geo.gd` | 프로시저럴 툰 고양이, 성격별 눈, 걷기·행동 애니메이션, 텍스처 |
| `world.js` | `scripts/render/world_view.gd`, `label_sprite.gd` | 마을·건물·우리·쉼터·화장실·나무·꽃, 집사·이웃 아바타, 카메라, 클릭·키보드 이동 |
| `stage.js` | `breed_stage.gd`, `thumbnails.gd` | 교배 연출, 카드 썸네일 |
| `ui.js`, `style.css`, `index.html`, `focus.js`, `touch-controls.js` | `scripts/ui/game_ui.gd`, `ui_kit.gd`, `click_card.gd` | 상단바, 패널 5종, 모달, 토스트, 효과, 탭, 조이스틱, 좁은 화면 레이아웃 |
| `audio.js`, `preferences.js` | `scripts/audio/game_audio.gd`, `preferences.gd` | 합성 삼각파 배경음악·효과음, 음량 저장 |
| `lab.html`, `lab.js`, `simulation.js`, `expectation.js` | `scripts/ui/genetics_lab.gd` | 유전 실험실 (3좌위, 이론 vs 표본) |
| `tests/*.test.js` | `godot/tests/test_*.gd` | 게임·우리·수입·화장실·길찾기·행동·안내·음량·조이스틱·난수·유전 테스트 61개 |

## 남은 일

- 배포 대상이 정해지면 export 설정(웹은 이모지 글꼴 포함 필요 — 지금은 OS 이모지 글꼴 사용)
- 팀원 고양이 .blend가 들어오면 프로시저럴 모델을 교체 (셰이더 방식 확정 후)
- 웹 브라우저 회귀 테스트(`scripts/browser-test.mjs`, `smoke.html`)에 해당하는 Godot UI 자동 테스트

## 2026-12-01 맵 업데이트 (배포판 cookiepobi/symbiosis `map-261201`과 맞춤)

웹 배포판(https://cookiepobi.github.io/symbiosis/)의 새 마을·캐릭터를 Godot에도 옮겼습니다. 에셋은 그 저장소의 `assets/`를 `godot/assets/web/`에 그대로 복사했습니다(GLB 안의 텍스처는 `embedded_image_handling=3`으로 내장, 바닥·털색 텍스처는 밉맵 켬).

| 웹 | Godot | 내용 |
|---|---|---|
| `map-layout.js` + `assets/map-layout.json` | `scripts/world/map_layout.gd` | 장소 위치·건물 에셋·둥근 마당·이웃 5자리·배경 에셋 385개·곡선 흙길·광장·바닥 텍스처. 깨진 값은 기본값으로 |
| `terrain.js` | `scripts/world/terrain.gd` | 3층 계단식 지형(절벽·계단 비탈). 플레이어·고양이·에셋·카메라가 높이를 따라감 |
| `props.js` | `scripts/render/props.gd` | 카탈로그·크기 배율(WORLD_SCALE 2.4 × 분류)·툰 재질 교체·충돌(solid/trunk/none) |
| `model-cat.js` | `scripts/render/model_cat.gd` | `newcat3(_kitten).glb`, 유전형별 털색 9종 텍스처, unlit, 활동별 동작 11종. 실행 인자 `--classic-cat`이면 예전 코드 고양이 |
| `model-human.js`, `npc-models.js` | `scripts/render/human_model.gd` | 집사 Idle·Walk·Wave(+눈웃음), 이웃 7명 중 5명 무작위·키 차이, 이웃 목록을 열면 이웃·집사가 인사 |
| `world.js` | `scripts/render/world_view.gd` | 잔디·흙길·광장 텍스처(채도 0.75·밝기 1.05), 둥근 마당 울타리·집, 집 바닥 높이·벽(광선 검사), 고양이 길찾기, 이동 속도 3.8 |
| `village-map.js` | `scripts/ui/village_map_view.gd`, `Locations.map_point` | 새 마을 범위와 곡선 흙길·광장으로 지도 그림 |

- 셰이더(`toon*.gdshader`)에 `smooth_light`(사람 캐릭터: three MeshStandardMaterial처럼 매끈한 N·L), `use_vertex_color`, `tex_saturation/tex_brightness`를 추가했습니다. 사람 캐릭터의 노멀 맵은 쓰지 않습니다.
- 길찾기(`navigation.gd`)는 장애물 격자 색인과 힙을 써서 빨라졌고, 경로는 예전 계산과 같습니다(무작위 40개 비교).
- 옮기지 않은 것: 맵 편집기(`?edit=1`, 로컬 전용), 비포/애프터 비교 버튼(`look.js`, 로컬 전용), 자유 모양 마당(`poly`, 지금 배치 파일에서 쓰지 않음).
- 웹과 같은 문제: 도서관(`book_library_hut`)은 건물 충돌 상자가 입구 자리를 덮어서 지도에서 길찾기를 누르면 "길을 찾지 못했어요"가 나옵니다(웹도 같음).

## 2026-12-01 최적화 (브랜치 `godot-map-261201-optimized`, 최적화 전은 `godot-map-261201`)

기능·화면은 그대로 두고 속도만 올렸습니다. 측정: `NYANG_BENCH=1 godot --path godot --resolution 1280x720 -s res://tests/benchmark.gd` (새 게임, 수직 동기화 끔, RTX 3060, 2회 평균).

| 항목 | 최적화 전 | 최적화 후 | 변화 |
|---|---|---|---|
| 시작 시간 | 2.89초 | 1.62초 | 44% 단축 |
| 프레임 시간 · 우리집 | 2.16ms | 1.79ms | 1.2배 |
| 프레임 시간 · 이웃 마을 | 2.72ms | 2.05ms | 1.3배 |
| 프레임 시간 · 동물샵 | 2.14ms | 1.69ms | 1.3배 |
| 프레임 시간 · 고양이 49마리 | 5.14ms (195 FPS) | 2.56ms (390 FPS) | 2.0배 |
| 길찾기 1회 (시작 위치 → 각 장소) | 24.2ms | 14.7ms | 1.6배 |
| 화면의 삼각형 수 · 우리집 | 427k | 273k | 36% 감소 |

무엇을 바꿨나:
- **애니메이션 갱신 줄이기** (`world_view.gd _should_animate`, `model_cat.gd`, `human_model.gd`): 화면 밖 고양이·이웃은 뼈대를 갱신하지 않고 시간만 모아 두었다가 보일 때 한 번에 반영. 화면 안에서도 프레임이 화면 주사율(60Hz)보다 빠르면 번갈아 갱신, 카메라에서 30 이상 먼 캐릭터는 2프레임에 한 번. 따라가며 보는 고양이와 집사는 매 프레임. 고양이 동작 이름 찾기도 미리 캐시.
- **바닥 메시** (`_build_ground`): 20×20 크기 덩어리로 나눠 평평한 덩어리는 사각형 1장으로 합침(UV가 위치에 대해 선형이라 모양이 같음), 비탈 덩어리만 0.5칸 격자. 화면 밖 덩어리는 그리지 않음.
- **지형 높이 격자** (`Terrain.height_grid`): 경계선 위치·계단 가중치를 x마다 한 번만 계산 (`height()`와 같은 값, 테스트로 확인).
- **모델 미리 불러오기** (`scripts/core/asset_preload.gd`): 시작하자마자 고양이·집사·이웃(이번 판 5명)·배경 에셋 GLB를 여러 스레드에서 동시에 불러옴.
- **길찾기** (`navigation.gd`): 노드 상태를 배열로, 열린 목록을 힙으로, 선분 검사에 바운딩 박스 먼저 보기. 경로는 최적화 전과 같음(무작위 150개 비교).

해 보고 뺀 것: GLB 텍스처를 Basis Universal로 압축(프레임 시간은 같고 시작이 0.6초 느려짐). 배경 에셋 MultiMesh(에셋을 숨겨도 0.1ms 차이라 효과 없음).

참고: 화면 주사율에 맞춰 도는 보통 실행(수직 동기화 켬)에서는 화면 안 캐릭터 번갈아 갱신이 거의 일어나지 않고, 화면 밖 건너뛰기·시작 시간·길찾기 개선이 주로 체감됩니다.

## 2026-12-01 UI 개편 (MEOW VILLAGE 컨셉 시트)

- 방향: UI를 줄이는 쪽. 컨셉 시트(생성 이미지) 화면 대비 약 90% 크기 (`GameUI._apply_scale`: 가로 화면 논리 900×506, 세로 화면 논리 너비 470에 맞춰 `content_scale_factor` 결정)
- 색: 칙칙한 청록 대신 크림 패널 + 부드러운 초록 포인트(`UIKit.GREEN #79b98a`), 반투명 HUD
- 시작 화면: 로고(`assets/ui/logo.svg`)만, 화면을 누르거나 키를 누르면 시작
- HUD: 왼쪽 위 로고 · 오른쪽 위 냥(누르면 수입 받기)·설정 · 왼쪽 아래 [내 고양이][지도] (+ 장소 근처면 장소 버튼). 세로(모바일)는 오른쪽 아래 버튼 + 왼쪽 아래 조이스틱
- 고양이·이웃 얼굴: 생성 이미지 대신 실제 모델을 찍은 이미지 (`Thumbnails.get_texture`, 이웃은 `Thumbnails.get_npc_texture`가 월드와 같은 NPC 모델을 찍음)
- 마을 지도: 실제 맵 배치(길·광장·우리·장소)를 그리고, 장소 이름표를 눌러 목적지 선택 → 이동
- 기능은 그대로(돌봄·교배·판매·교환·도감·실험실·백업·우리 확장). 설정 창(소리·도움말·저장 관리·새 게임)으로 도구를 모음
- 웹: `godot/export_presets.cfg`(스레드 없음, GitHub Pages용), `godot/web/shell.html`(로딩 화면·모바일 휴대폰 틀·나눈 .pck 합치기), `godot/web/make_pages.py`(컴퓨터용/모바일용 페이지 만들기)
- 이모지: 웹은 시스템 글꼴이 없어서 Noto Color Emoji(OFL)를 쓰는 글자만 남겨 넣음(130KB)
- 웹 용량 때문에 glb 안 텍스처를 Basis로 압축(`embedded_image_handling=2`, pck 186→151MB). 대신 데스크톱 시작이 1.6초→2.3초. `npc_05_chestnut.glb`는 Basis 가져오기가 멈춰서 비압축 유지. 덤불 glb 3개는 PNG로 표시된 JPEG 이미지라 mimeType을 고침
