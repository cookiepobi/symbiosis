# 과제전 체험 인계 (12/9) · 맵 확장 + 튜토리얼 + 12/6 배포판

개발 최신 버전(`nogarinogarsia/symbiosis` `main`)으로 옮길 때 보는 문서입니다. 이 브랜치(`exhibition-handoff-1209`)에 세 가지를 합쳐 두었습니다.

1. **맵 확장**: 맵 편집기 최신 `map-layout.json`
2. **과제전 튜토리얼**: 팀 튜토리얼 리드미(「냥냥 빌리지 과제전 · AI 구현 인계」)에 맞춘 공통 튜토리얼
3. **12/6 배포판의 과제전 모드**: 5분 타이머와 목표는 빼고, 시간 제한 없는 자유 플레이로 바꿈

## 링크

| 무엇 | 주소 |
|---|---|
| 지도 최신(맵 편집기) | https://ziojh.github.io/symbiosis-map-editor/play/ |
| 개발 최신 | https://nogarinogarsia.github.io/symbiosis/play/?exhibition=1 |
| 12/6 배포판 (UV 겹침 보정·캐릭터 걷기 리깅 포함) | https://cookiepobi.github.io/symbiosis/play/?exhibition=1 |

**UV 겹침 보정과 캐릭터 걷기 리깅은 이 브랜치로 옮기지 않았습니다.** 12/6 배포판에 들어 있으니 위 링크의 빌드를 기준으로 봐 주세요. 개발 최신 버전에는 아직 반영되어 있지 않습니다.

## 브랜치와 커밋

- 저장소: `cookiepobi/symbiosis`, 브랜치 `exhibition-handoff-1209`
- 시작점: `godot-christmas-npc-261205` (12/6 배포판 소스). 이 시작점은 개발 최신 `main`(8fd92bd)의 조상이 아니라서, 그대로 병합하지 말고 아래 파일 단위로 옮겨 주세요.

| 커밋 | 내용 |
|---|---|
| e3f3596 | 과제전 모드 기본: 외계 민트·라임 털은 항상 선글라스, 전시 확률표(`odds=20/25`), 시작 냥·최고 단계 우리 |
| 058a471 | 웹 글꼴에 없는 이모지 교체, 버튼 폭 고정 |
| bd079d2 | 노션 튜토리얼 구현 + 확률 시뮬레이터(이동 시간 포함) |
| dd0bb6d | 자유 플레이 시작 후 90초 동안 외계냥·산타냥 잠금 |
| d15687b | 맵 편집기 `map-layout.json` 반영 |
| 42dbee9 | 타이머·목표 제거, 귀한 고양이 축하 카드, 스태프용 처음부터 버튼, 재교배·성장 30초, 튜토리얼 다듬기 |

## 옮길 파일

### 새 파일 (그대로 복사)

| 파일 | 역할 |
|---|---|
| `godot/scripts/ui/exhibition_tutorial.gd` (+ `.uid`) | 공통 튜토리얼. 기존 화면 위에 둥근 노란 화살표와 대사만 얹고, 클릭은 아래 게임으로 그대로 통과 |
| `godot/scripts/ui/exhibition_session.gd` (+ `.uid`) | 튜토리얼 → 공통 안내 → 자유 플레이. 귀한 고양이 축하 카드, 왼쪽 아래 ↺(스태프용 처음부터) |
| `godot/assets/web/map-layout.json` | 맵 편집기 저장본 (돌 광장 반지름 10.5, 소품 527개, 이웃집 회전) |

### 기존 파일 수정

| 파일 | 바꿀 곳 |
|---|---|
| `core/params.gd` | `EXHIBITION_ODDS`, `EXHIBITION_SKIN_NORMAL/RARE`, `EXHIBITION_COOLDOWN_MS`·`GROWTH_MS` = 30초, `EXHIBITION_START_COINS` 3000, `EXHIBITION_PEN_CAPACITY` 30, `exhibition_odds`, `EXHIBITION_GOAL_UNLOCK_SEC` 90, `exhibition_goal_locked`, `bonus_row()`, `start_coins()`, `growth_text()`. 개발 최신은 전시 재교배가 60초이니 30초로 맞춰 주세요. |
| `core/cat_engine.gd` | `ALIEN_KEYS`. `roll_bonus()`가 `Params.bonus_row()`를 쓰고, 90초 잠금을 처리하고, 외계 털이면 선글라스를 씌움. `skin_rarity`·`skin_name`도 `ALIEN_KEYS` 사용 |
| `core/game_state.gd` | `tutorial_next`, `tutorial_skip_challenge`, `_tutorial_kitten()`, `seed_tutorial_neighbor()`. 전시 모드는 시작 냥을 `Params.start_coins()`로, 우리는 최고 단계로 시작하고 수용량은 30 |
| `core/matchmaker.gd` | 할머니 추천 확률이 `bonus_row()`를 쓰고, 선글라스 외계냥 항목 추가 |
| `genetics/genetics.gd` | `Params.BONUS[...]` → `Params.bonus_row(...)` |
| `render/world_view.gd` | `var cinema`. 켜져 있으면 `place_camera()`를 건너뜀 (튜토리얼 카메라 연출용) |
| `ui/game_ui.gd` | `var on_kitten` 콜백(`_show_result`에서 호출). 부모 카드에 `cat_id`, 할머니 추천 버튼에 `match_partner` 메타 (화살표가 찾는 용도) |
| `main.gd` | `?odds=` 읽기. 전시 모드면 관람객마다 새 게임으로 시작하고 `ExhibitionSession`을 붙임. 캡처용 `session/tutauto/tutskip/sessionstart/sessionwin` 단계 |
| `tests/test_breed_challenge.gd`, `test_stage1.gd`, `test_genetics.gd`, `test_game.gd` | 전시 30초 타이밍, 외계 선글라스 규칙 |

## 체험 흐름 (현재 구현)

1. **튜토리얼** (자동 진행 기준 약 75초, 관람객은 1분 30초~2분 예상)
   - 프롤로그 3컷 → 이름 입력 → 마당 고양이 쓰담 → 지도로 사랑방
   - 아빠(내 고양이)와 엄마(사랑방 손님)를 직접 골라 하트 → 발바닥 미니게임 → 첫 아기(일반 또는 고급)
   - 첫 수입: 카메라가 내 마당으로 가서 성체 고양이를 비추고, 냥 잔액이 40 올라감
   - 할머니 의자 → 내 고양이 → 원하는 모습 → 이웃집으로 가기
   - 이웃 방문: 추천 고양이 선택 → 교배 신청 → 즉시 수락 → 희귀 이상 아기 → 도감 등록
2. **공통 안내 한 장**: "털 등급이 같은 두 고양이가 만나면 특별한 털이나 스킨을 입은 아기가 태어날 수 있어요!" → [마을 둘러보기]
3. **자유 플레이**: 시간 제한 없음. 게임 안에 목표나 남은 시간은 표시하지 않습니다. 스티커 안내는 현장에서 말로 합니다.
4. **귀한 고양이 축하**: 외계 선글라스냥, 프린세스냥, 산타냥이 태어나면 출생 창이 닫힌 뒤 축하 카드만 띄우고 계속 플레이합니다.
5. **다음 관람객**: 왼쪽 아래의 흐린 ↺ 버튼 → "처음부터" → 새 게임과 튜토리얼

팀 튜토리얼 리드미와 다르게 한 부분:
- 7번 노트북별 도전 안내(목표 그림, 남은 시간, 성공 화면)는 빼고, 위 2~4번으로 바꿨습니다.
- 튜토리얼 이웃 교배는 미니게임 없이 바로 성공합니다(즉시 수락).
- 스태프용 [튜토리얼 건너뛰기] 버튼(오른쪽 아래)이 있습니다.

## 주소 규칙

- `?exhibition=1`: 과제전 모드
- `&theme=christmas`: 크리스마스 맵 (산타냥이 나옴)
- `&odds=25`: 확률표 25% 설정 (기본은 20%)

## 확률 (아직 확정 아님)

지금 들어 있는 `EXHIBITION_ODDS`는 **이전 5분 타이머 기준**으로 맞춘 값입니다. 시간 제한 없이 1인당 약 10분(튜토리얼 포함) 즐기다가 관람객의 약 25%가 외계냥·프린세스냥·산타냥을 만나는 기준으로 다시 맞출 예정이고, 계획을 확정한 뒤 반영합니다. 시뮬레이터는 `docs/exhibition/nyangsim.py`, 리포트는 `docs/exhibition/odds_report.html`입니다.

## 확인한 것

- Godot 회귀 테스트 115개 통과: `godot --headless --path godot -s res://tests/run_tests.gd`
- 데스크톱 빌드에서 튜토리얼을 자동으로 끝까지 진행(`NYANG_STEPS="session,tutauto,shot..."`)해 프롤로그부터 공통 안내까지 화면으로 확인
- 웹 빌드로는 아직 끝까지 직접 플레이해 보지 않았습니다.
