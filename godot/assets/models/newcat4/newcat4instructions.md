# newcat4 전달본

88개 Blender, 88개 GLB, textures의 공유 PNG 42개입니다. 원본과 이전 보정 폴더는 포함하지 않았습니다.

## 더듬이 외계냥이 — 민트/라임

newcat4alienantenna, newcat4alienantennakitten, newcat4alienantennachubby, newcat4alienantennachubbykitten 4종에 적용됩니다.
기본은 기존 라임이며, 민트 데이터가 추가돼 있습니다. 몸체/리깅/애니메이션/접지 보정은 유지했습니다.

웹 게임에서는 runtime/newcat4antennacolor.js를 가져와 모델 로드/복제 후와 털색이 바뀔 때 호출하세요.

```js
import { applyAntennaColor } from './runtime/newcat4antennacolor.js';
applyAntennaColor(catScene, 'special_1'); // 민트 외계냥이
applyAntennaColor(catScene, 'special_4'); // 라임 외계냥이
applyAntennaColor(catScene, 'coat_1_0'); // 일반 고양이: 기존 라임 유지
```

인스턴스마다 색상 버퍼를 분리하므로 다른 고양이 색은 바뀌지 않습니다.
GLB primitive extras.antennaColorVariants에 두 정점색이 있고, .blend에는 antenna_mint 색상 속성과 mint feeler 재질이 있습니다.
GLB를 읽는 것만으로 게임의 색상 선택 코드가 자동 실행되지는 않습니다. 위 호출을 연결해야 합니다.
다른 엔진에서는 동일 조건을 구현해야 합니다. 이 민트 재질은 의도된 선택용 변형이므로 미사용 데이터 정리에서 삭제하지 마세요.

## 전달/자동 변환 구분

ZIP은 팀원 전달 및 보관용입니다. 현재 팀 Drive 동기화는 ZIP을 풀어 변환하지 않습니다.
검증한 GLB를 웹에 직접 사용하는 것이 현 로컬 미리보기와 가장 가깝습니다.
.blend 자동 변환을 쓸 경우 240Hz 발목 위치 키가 축약되지 않는지 재검사가 필요합니다.
.blend와 동명의 GLB를 동일 변환 입력 경로에 함께 두지 마세요.

## 기존 검사 범위

전용 뚱냥 44종의 전환 4개 몸체 접지는 재검사를 통과했습니다.
표시용 외곽선 껍데기는 약 -1.96mm까지 남습니다. 전체 스킨의 모든 의상 접촉을 완전 인증한 상태는 아닙니다.
이 묶음에는 렌더·검증 JSON·과거 모델 복사본·미리보기 전체 서버를 넣지 않았습니다.
