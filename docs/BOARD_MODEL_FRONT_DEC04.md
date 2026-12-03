# 모델 정면형 게시판

## 화면과 동작

- 원본 `village_notice_board.glb`를 정사영 카메라로 2048×1536 정면 렌더했다. `godot/tests/render_board_assets.gd`로 재현 가능하다.
- 모델의 기존 지붕·발바닥 표지·등·목재 프레임·화단·종이와 압정 배치를 기준으로 깨진 삼각형/흐린 텍스처를 보수했다. 월드의 원본 모델은 바꾸지 않는다.
- 기존 포스터의 위치를 2048×1536 좌표에 등록했다. 왼쪽 큰 포스터에 현재 최다 득표 고양이의 실제 정면 썸네일, 이름, 표수를 표시한다. 동률이면 등록 순서를 유지한다.
- 인기 포스터만 기능이 있다. 누르면 기존 등록·투표·취소 기능을 연다. 다른 모든 포스터, 크리스마스 포스터는 수동 광고/장식이며 클릭 동작이 없다.
- 크리스마스 광고는 프로젝트의 산타 성묘·통통 성묘·아기 모델을 직접 렌더한 세 이미지를 생성형 포스터의 캐릭터 참고 자료로 사용했다. 눈 내리는 마을과 `크리스마스 에디션`, `12/18 출시` 문구를 포함한다.
- 모바일에서도 게시판은 가로 형태와 확대 배율을 유지한다. 인기 포스터를 먼저 보여 주며 드래그해 양옆 포스터를 본다. 필요하면 상하로도 이동할 수 있다. 드래그 뒤의 손 떼기는 클릭으로 취급하지 않는다. UI 열림 시 줌 애니메이션은 없다.
- 전체 게시판 화면의 제목/닫기와 기존 게임 HUD가 겹치지 않게 게시판 이용 중 HUD를 숨기고 닫을 때 복원한다.
- 투표 데이터, 저장 호환, 기존 로컬 프로토타입 범위는 유지한다. 새 서버나 재화 규칙 없음.

## 이미지 파일

- 원본 모델 정면: `godot/assets/ui/board/model-front.png`
- 적용된 텍스처 보수 정면: `godot/assets/ui/board/model-front-restored.png`
- 적용된 크리스마스 홍보물: `godot/assets/ui/board/christmas-release.png`
- 실제 산타 모델 참고 렌더: `godot/assets/ui/board/santa-0.png`, `santa-1.png`, `santa-2.png`

두 최종 이미지는 built-in image generation/edit mode로 제작했다. 레이아웃과 동작은 실제 Godot UI이며 고양이 인기 포스터의 사진은 생성 이미지가 아니라 현재 득표 데이터와 실제 모델 썸네일이다.

### 정면 텍스처 복원 최종 프롬프트

EDIT target: the supplied exact orthographic front render of the game's existing village noticeboard model. Repair ONLY blurry/broken painted textures, jagged triangular texture corruption and illegible poster surfaces. Preserve the EXACT outer silhouette, geometry, blue slate roof shape and every tile boundary, gable, dark paw crest, hanging lantern, wooden beams/posts/cross-braces, bolts, flower boxes and flower placement. Preserve ALL SEVEN existing poster/paper positions, proportions, pin colors and overlapping layers exactly. This must look like the SAME 3D game model from the front, not a new board design. Keep warm matte painted toy textures and clear simple cel-shaded planes, never realistic photography, never watercolor. Replace corrupted paper interiors with clean warm cream paper: leave top-left large cat poster center BLANK for a live winning-cat image; leave top-right green poster center BLANK for a new Christmas poster; remaining small posters may have clear simple tiny paw, leaf, fish and book illustrations and a few decorative short horizontal strokes, NO legible text. No new posters or rearrangement. Keep alpha transparency outside the board, no environment, no checkerboard. High-resolution crisp but restrained texture detail, no new frame/border/UI.

### 크리스마스 광고 최종 프롬프트

Create one portrait-format Christmas game release advertising POSTER. Use the three supplied transparent renders of the REAL game Santa-costume cat models as exact character references: orange adult, plump white adult, tiny charcoal kitten, red Santa hats with cream trim, holly bows and bells. Keep their low-poly matte cel-shaded 3D toy look, facial features, proportions and costumes recognizably identical, NOT realistic fur and NOT humanoid. Compose all three together in a cozy snowy village landscape with falling snowflakes, rounded snow-covered olive firs, a warmly glowing cottage window and a few wrapped gifts. Palette warm cream, olive, muted coral red, honey gold and powder snow blue. Clean illustrated printed poster, no UI buttons, no wood noticeboard, no outer frame, no watermark. Exact legible Korean headline at the top: '크리스마스 에디션'. Exact large release text at the bottom: '12/18 출시'. Retain generous paper-safe margins, restrained festive ornaments. Characters in middle occupy 55% height and remain clear at small poster size. Do not add any other text.

## 검증

전체 검사 88/88 통과. 최다 득표 후보 갱신/동률 순서, 인기 포스터 탭, 드래그와 탭 구분, 광고 포스터 비활성 및 드래그 경계 검사를 포함한다. 웹·모바일 실제 UI 감사에서 인기 포스터 열기, 투표/취소, 내 고양이 등록, 닫기와 이동 복원 통과. Web release 빌드 갱신.
