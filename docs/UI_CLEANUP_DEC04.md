# UI 정리 · 집 · 게시판 (2026-12-04)

외곽을 따라가는 스티치는 유지하고 NotebookPaper, WaveBand, ReferenceCollection의 독립된 가로 점선과 구분선을 제거했다. 공통 divider는 선 없는 간격으로 바꿨다. 수동 힌트·튜토리얼 띠·게시 완료·반복 성공 알림을 표시하지 않는다. 기능 이름, 수치, 오류, 확인 질문, 중매 NPC의 실제 질문은 유지한다.

게시판 1등 포스터는 실시간 선두의 실제 모델에 Royal_Crown 메시를 얹어 별도 초상을 렌더한다. 원본 이미지 비율을 유지해 맞춰 그린다. 이름과 반짝이는 별 일러스트만 남겼다. 기존 의상에 왕관이 있으면 겹치지 않게 처리한다. 날짜 포스터는 아래 리본과 잎 장식만 삭제한 이미지로 교체했다.

단상은 윗면 높이·고양이 이동 경계를 그대로 유지하고 바닥을 10단위 아래로 연장해 밑면이 화면 밖에 있도록 했다.

플레이어 이름은 Params.PLAYER_NAME=아형이다. 집 팻말·지도·집 관리 창을 아형의 집으로 표시하고 새싹 SVG를 제작해 철창 아이콘을 대체했다. 관리 창은 집 그림과 현재 레벨·정원, 다음 정원과 비용, 집 확장·확장 단계 버튼으로 구성한다. 팻말 3.8칸 밖 또는 화면 밖이면 팝업이 닫힌다.

할머니를 오른쪽으로 0.25rad 회전하고 탁자의 충돌 경계를 조정했다. 광장 왼쪽 이웃 동선의 chalkboard_sign(-9,8)을 모델·충돌 배치에서 제거했다.

검증: 게임 테스트 90/90. 웹·320px 모바일에서 게시판·단상·집 창 검수. HOUSE_UI_PASS, GRANDMA_DEX_UI_PASS, SUPPORT_UI_PASS, LEADERBOARD_UI_PASS, BOARD_UI_PASS 확인. Web 내보내기 완료.

## 이미지 자산

- 편집 전: godot/assets/ui/board/christmas-date-2d.png
- 적용: godot/assets/ui/board/christmas-date-clean.png
- 도구: built-in image_gen (원본 보존, 새 파일로 저장)

### 편집 프롬프트

Precise minimal edit of the supplied existing Christmas poster. Remove ONLY the red decorative bow ribbon and the two green leafy sprigs BELOW the large red date '12/18', replacing that bottom decoration area with continuous simple cream and pale-blue snow shapes matching its surroundings. Preserve the date '12/18' exactly, at exactly its current position and size. Preserve ALL three Santa cats, all their costume ribbons and bells, the snowy cottage, fir trees, snow dots, palette, flat 2D matte illustration style, composition and canvas proportions. Do not remove costume ribbons on the cats. No new text, ornaments, logo or watermark. The sole change is a clean undecorated snow area beneath the date.
