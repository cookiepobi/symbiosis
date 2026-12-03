# 공개 배포 2026-12-04

- 원격: nogarinogarsia/symbiosis
- 작업 소스 브랜치: godot-ui-261201
- main에 소스 변경과 play/ 릴리스를 함께 반영한다. 다른 원격 저장소(cookiepobi)는 수정하지 않는다.
- 웹: https://nogarinogarsia.github.io/symbiosis/play/
- 모바일: https://nogarinogarsia.github.io/symbiosis/play/mobile/
- 최신 UI/유전·도감·할머니·게시판·투표·산책·착석·BGM/효과음 및 최적화 포함. 사과/버섯은 장식 모델만 유지하고 자원 기능은 제거한 상태다.
- 로컬 코어 92개 통과. 실제 화면과 순위/산책/착석/저장 호환 검증 완료.
- make_pages.py는 내보낸 엔진 파일만 포함하고 개발 검수 폴더는 제외한다. PCK는 95MB 이하 분할 파일로 전송하며 내용 해시로 캐시를 구분한다. release.json에 PCK 해시/크기를 기록한다.
- Git LFS는 Godot 모델·텍스처·폰트·음원 원본을 저장한다. 로컬 캐시/검수 output/원본 ZIP/임시 Office 파일은 배포 대상에서 제외한다.
