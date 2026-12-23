# open-city

항구 도시를 달리는 iPhone용 3D 오픈월드 게임. Godot 4.7.2로 만들었고 3D 모양, 소리, 텍스처는 전부 코드로 생성한다.

- `scripts/city.gd` 도시와 충돌, 길 찾기 / `cars.gd` 자동차, 교통, 경찰 / `people.gd` 사람 / `missions.gd` 미션 내용 / `game.gd` 진행, 카메라, 수배 / `hud.gd` 화면과 터치 / `sfx.gd` 소리
- 실행: Godot 4.7.2로 폴더를 연다. 키보드: WASD, E 차 타기, Space 점프/드리프트, J 주먹
- 자동 플레이 검사: `godot --headless --path . --fixed-fps 60 -s tests/bot.gd -- 0 6 1` (시작 미션, 끝 미션, 씨앗)
- 화면 찍기: `godot --path . -s tests/shots.gd -- 출력폴더`
- 배포: `testflight` 브랜치에 푸시하면 GitHub Actions가 TestFlight에 올린다. 필요한 비밀값: `APPLE_TEAM_ID`, `ASC_KEY_ID`, `ASC_ISSUER_ID`, `ASC_KEY_P8`
- 글꼴: Black Han Sans, Gothic A1 (SIL OFL, `assets/font`)
