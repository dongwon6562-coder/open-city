# open-city

항구 도시를 달리는 iPhone용 3D 오픈월드 게임. Godot 4.8로 만들었고 3D 모양과 텍스처는 전부 코드로 만들고, 소리는 저작권이 풀린 녹음을 다듬어 쓴다(출처 `assets/snd/CREDITS.txt`).

- `scripts/city.gd` 도시와 충돌, 길 찾기 / `cars.gd` 자동차, 교통, 경찰 / `people.gd` 사람 / `missions.gd` 미션 자리(지금은 비어 있음) / `game.gd` 진행, 카메라, 수배 / `hud.gd` 화면과 터치 / `sfx.gd` 소리 / `fight.gd` 싸움과 무기 / `shops.gd` 가게, 집, 차고 / `jobs.gd` 부업 / `weather.gd` 날씨 / `law.gd` 신고, 인상착의, 추적, 평판, 소문, 장물 / `rooms.gd` 걸어 들어가는 가게와 강도
- 넓은 도시: `world.gd` 구운 지도(땅 높이, 도로망, 건물 자리)를 읽고 길을 찾는다 / `town.gd` 가게와 수리점 자리 / `builder.gd` 조각 하나를 만드는 일(다른 스레드) / `sites.gd` 새 동네 건물 / `deck.gd` 고속도로와 다리 / `sights.gd` 볼거리, 과속 카메라, 놀이기구
- 지도 바꾸기: 해안선, 동네, 큰길은 `tools/plan.py`, 시설 자리는 `tools/bake.py`의 SITE. 고친 뒤 `python3 tools/bake.py`와 `python3 tools/mappic.py`를 차례로 돌리면 `assets/world`와 `assets/map.png`가 새로 나온다
- 실행: Godot 4.8로 폴더를 연다. 키보드: WASD, E 차 타기, Space 점프/드리프트, J 공격, K 막기, Q 무기 바꾸기, B 가게 들어가기
- 터치 조작 검사: `godot --headless --path . --fixed-fps 60 -s tests/touch.gd`
- 부업과 가게 검사: `godot --headless --path . --fixed-fps 60 -s tests/play.gd -- shops` (deliver, race0~5, haul, haul2, arena, bounty도 가능, 뒤에 씨앗)
- 신고와 강도 검사: `godot --headless --path . --fixed-fps 60 -s tests/crime.gd -- law` (rob0~4, loud, car도 가능, 뒤에 씨앗)
- 운전 검사: `godot --headless --path . --fixed-fps 60 -s tests/drive.gd` / 사람만 빨리 찍기: `godot --path . -s tests/people.gd -- 출력폴더 heads` (close, walk, run, fight, idle)
- 고속도로와 다리 검사: `godot --headless --path . --fixed-fps 60 -s tests/roads.gd -- hw` (drive, flee, race, traffic, doors, chase, sights도 가능, 뒤에 씨앗)
- 넓은 도시 화면: `godot --path . -s tests/world.gd -- 출력폴더 plaza,span 21.5`(장면 이름은 파일 앞부분) / 달리면서 프레임 시간: 장면 자리에 `loop` 또는 `town` / 조각 만드는 시간: `-- -`
- 화면 찍기: `godot --path . -s tests/shots.gd -- 출력폴더`
- 배포: `testflight` 브랜치에 푸시하면 GitHub Actions가 TestFlight에 올린다. 필요한 비밀값: `APPLE_TEAM_ID`, `ASC_KEY_ID`, `ASC_ISSUER_ID`, `ASC_KEY_P8`
- 글꼴: Black Han Sans, Gothic A1 (SIL OFL, `assets/font`)
- 소리: `python3 tools/sounds.py 녹음폴더 [guns cars engine body world]` → `assets/snd`. 재생은 `scripts/sfx.gd`(방향, 거리, 울림). `tests/sound.gd`로 게임이 내는 소리를 wav로 녹음해 확인한다.
- 그늘 지도: 건물이나 길이 바뀌면 `godot --headless --path . -s tools/shade.gd -- /tmp/cols.json` 뒤에 `python3 tools/shade.py /tmp/cols.json` → `assets/world/shade.bin`. 빛과 반사 계산은 `scripts/shade.gdshaderinc`에 모여 있고 벽, 땅, 차, 나무 셰이더가 함께 쓴다.
- 자동차: 차체 모양은 `scripts/carbody.gd`, 유리와 문틈과 등은 `scripts/car.gdshader`. 나뭇잎과 풀 무늬는 `python3 tools/leaves.py`.
- 그래픽 만들기: `node tools/bake.mjs` 뒤에 `python3 tools/materials.py`(재질), `python3 tools/body.py` 뒤에 `godot --headless --path . -s tools/body_res.gd`(사람 몸)
