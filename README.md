# open-city

항구 도시를 달리는 iPhone용 3D 오픈월드 게임. Godot 4.8로 만들었고 3D 모양과 텍스처는 코드로 만들고(사람은 공개 인체 모델이 바탕), 소리는 저작권이 풀린 녹음을 다듬어 쓴다(출처 `assets/snd/CREDITS.txt`).

- `scripts/city.gd` 도시와 충돌, 길 찾기 / `cars.gd` 자동차, 교통, 경찰 / `people.gd` 사람 / `missions.gd` 미션 자리(지금은 비어 있음) / `game.gd` 진행, 카메라, 수배 / `hud.gd` 화면과 터치 / `sfx.gd` 소리 / `fight.gd` 싸움과 무기 / `shops.gd` 가게, 집, 차고 / `jobs.gd` 부업 / `weather.gd` 날씨 / `law.gd` 신고, 인상착의, 추적, 평판, 소문, 장물 / `rooms.gd` 걸어 들어가는 가게와 강도
- 넓은 도시: `world.gd` 구운 지도(땅 높이, 도로망, 건물 자리)를 읽고 길을 찾는다 / `town.gd` 가게와 수리점 자리 / `builder.gd` 조각 하나를 만드는 일(다른 스레드) / `sites.gd` 새 동네 건물 / `deck.gd` 고속도로와 다리 / `sights.gd` 볼거리, 과속 카메라, 놀이기구
- 살아 있는 도시: `folk.gd` 주민 명부(집, 일터, 단골집, 하루 일정, 나에 대한 기억, 날치기) / `rooms.gd` 걸어 들어가는 방과 강도, `furnish.gd` 방 종류별 가구 / `metro.gd` 지하철 노선과 역, 승강장, 열차. 방은 땅속 -40m, 지하철은 -70m에 있고 바깥 도시는 그대로 움직인다
- 도시는 섬이다: 바깥은 모두 바다이고 울타리가 없다. 고속도로 끝은 해안도로로 내려온다(`bake.py`의 LOW)
- 도시는 섬 남쪽에 있고, 북쪽과 양옆으로 산, 숲, 들판, 황무지, 마을 열 곳이 이어진다(가로세로 10km, 땅 약 58km²). `rural.gd` 시골의 건물과 길가 풍경 / `outdoors.gd` 낚시, 모닥불, 온천
- 지도 바꾸기: 도시는 `tools/plan.py`와 `tools/bake.py`(결과 `tools/city`), 시골은 `tools/country.py`(해안선, 산, 마을, 큰길). 고친 뒤 `python3 tools/land.py`(약 3분, `--net`이면 길만 7초)와 `python3 tools/mappic.py`를 차례로 돌리면 `assets/world`와 지도 그림이 바뀐다
- 시골 검사: `godot --headless --path . --fixed-fps 60 -s tests/outdoors.gd` / 화면: `godot --path . -s tests/country.gd -- farm [출력폴더]`
- 도심을 달릴 때 재질이 처음 화면에 들어오는 자리 적기(멈칫의 원인 찾기): `godot --headless --path . --fixed-fps 60 -s tests/firsts.gd`
- 놀다가 새로 준비하는 셰이더 세기(멈칫의 원인): `godot --path . --rendering-method mobile -s tests/pipes.gd -- fx` (place, town). 새 효과를 `Geo.multi`로 만들면 첫 화면에서 저절로 미리 준비된다
- 길가 가게와 사건 검사: `godot --headless --path . --fixed-fps 60 -s tests/wayside.gd` (뒤에 `-- events`면 길에서 만나는 사건). 코드는 `scripts/wayside.gd`
- 시골 고속도로: `tools/freeway.py`의 `WAYS`에 지나갈 점을 적으면 다리, 나들목, 둑을 놓는다. `python3 tools/land.py --way`로 길만 먼저 본다
- 실행: Godot 4.8로 폴더를 연다. 키보드: WASD, E 차 타기, Space 점프/드리프트, J 공격, K 막기, Q 무기 바꾸기, B 가게 들어가기
- 터치 조작 검사: `godot --headless --path . --fixed-fps 60 -s tests/touch.gd`
- 부업과 가게 검사: `godot --headless --path . --fixed-fps 60 -s tests/play.gd -- shops` (deliver, race0~9, haul, haul2, arena, bounty도 가능, 뒤에 씨앗)
- 신고와 강도 검사: `godot --headless --path . --fixed-fps 60 -s tests/crime.gd -- law` (rob0~4, loud, car도 가능, 뒤에 씨앗)
- 주민, 기억, 방, 지하철 검사: `godot --headless --path . --fixed-fps 60 -s tests/folk.gd -- day` (arrive, mem, snatch, rooms, metro도 가능, 뒤에 씨앗) / 안쪽 화면: `godot --path . -s tests/inside.gd -- 출력폴더 sub` (bar0, home0 같은 자리 이름)
- 할 거리 검사: `godot --headless --path . --fixed-fps 60 -s tests/life.gd -- estate` (chase 헬기와 경찰 보트, hoops 농구, duel 1대1, fish 낚시, memory 동네 평판). 코드는 `scripts/estate.gd, chase.gd, hoops.gd, fish.gd, folk.gd`
- 동물: 모양은 `tools/animals`의 `sculpt.py`(거리장으로 빚음) → `raw.py` → `pack.gd` → `assets/animals`. 움직임은 `scripts/animals.gd`, 털과 걸음은 `scripts/animal.gdshader`. 검사: `godot --headless --path . --fixed-fps 60 -s tests/animals.gd -- pen` (deer, dog, harm, roam)
- 말 타기: `scripts/saddle.gd`(타고 내리기, 몰기, 탄 자세). 안장과 굴레 그물은 `godot --headless --path . -s tools/animals/tack.gd`. 검사: `godot --headless --path . --fixed-fps 60 -s tests/horse.gd` (ranch, wild, fall, roam) / 멋대로 놀기: `tests/monkey.gd -- 3 60 horse`
- 총격전: `scripts/fight.gd`(탄 채로 쏘기), `scripts/cover.gd`(플레이어 엄폐), `scripts/squad.gd`(경찰과 악당의 엄폐, 돌아가기, 경찰차 사격). 검사: `godot --headless --path . --fixed-fps 60 -s tests/guns.gd -- ride`(cover, squad도 가능, 뒤에 씨앗), 오래 놀기: `tests/monkey.gd -- 81 180 guns`
- 거리의 삶: `scripts/street.gd`(노점, 거리에서 맡은 일), `scripts/buskers.gd`(거리 공연), `scripts/works.gd`(공사장), `scripts/transit.gd`(버스 노선, 정류장, 타고 내리기). 물건 모양은 `tools/cars/street.py` → `tools/cars/pack.gd` → `assets/street`, 간판은 `tools/street_signs.py`, 소리는 `tools/street_sounds.py`. 검사: `godot --headless --path . --fixed-fps 60 -s tests/street.gd -- bus 10`(뒤는 정류장 번호. steal, works, shop, show, scare도 가능)
- 사람의 움직임: 쓰러지는 몸은 `scripts/ragdoll.gd`(관절 13개), 문을 열고 타고 내리기는 `scripts/doors.gd`, 겨누기와 장전, 옷자락은 `scripts/people.gd`. 필름처럼 찍기: `godot --path . -s tests/motion.gd -- 출력폴더 fall,rise,gun` (car, faint, hit, long, load, cloth, mount, horse)
- 들어가는 방 검사: `godot --headless --path . --fixed-fps 60 -s tests/rooms.gd`. 가구는 Poly Haven의 CC0 자료를 줄인 것(출처 `assets/rooms/CREDITS.txt`, 만드는 법 `tools/rooms`)
- 시작과 끊김 재기(화면이 있는 컴퓨터에서): `godot --path . --rendering-method mobile -s tests/boot.gd` 시작 준비, `tests/gpu.gd -- town` 종류별 그리는 시간(wood, farm), `tests/cost.gd -- drive` 달릴 때(walk, wood)
- 운전 검사: `godot --headless --path . --fixed-fps 60 -s tests/drive.gd` / 사람만 빨리 찍기: `godot --path . -s tests/people.gd -- 출력폴더 heads` (close, walk, run, fight, idle, wear)
- 고속도로와 다리 검사: `godot --headless --path . --fixed-fps 60 -s tests/roads.gd -- hw` (drive, flee, race, traffic, doors, chase, sights도 가능, 뒤에 씨앗)
- 넓은 도시 화면: `godot --path . -s tests/world.gd -- 출력폴더 plaza,span 21.5`(장면 이름은 파일 앞부분) / 달리면서 프레임 시간: 장면 자리에 `loop` 또는 `town` / 조각 만드는 시간: `-- -`
- 화면 찍기: `godot --path . -s tests/shots.gd -- 출력폴더`
- 배포: `testflight` 브랜치에 푸시하면 GitHub Actions가 TestFlight에 올린다. 필요한 비밀값: `APPLE_TEAM_ID`, `ASC_KEY_ID`, `ASC_ISSUER_ID`, `ASC_KEY_P8`
- 글꼴: Black Han Sans, Gothic A1 (SIL OFL, `assets/font`)
- 소리: `python3 tools/sounds.py 녹음폴더 [guns cars engine body world]` → `assets/snd`. 재생은 `scripts/sfx.gd`(방향, 거리, 울림). `tests/sound.gd`로 게임이 내는 소리를 wav로 녹음해 확인한다.
- 그늘 지도: 건물이나 길이 바뀌면 `godot --headless --path . -s tools/shade.gd -- /tmp/cols.json` 뒤에 `python3 tools/shade.py /tmp/cols.json` → `assets/world/shade.bin`. 빛과 반사 계산은 `scripts/shade.gdshaderinc`에 모여 있고 벽, 땅, 차, 나무 셰이더가 함께 쓴다.
- 자동차: 차체 모양은 `scripts/carbody.gd`, 유리와 문틈과 등은 `scripts/car.gdshader`. 나무, 풀, 바위, 땅과 집 재질은 `tools/trees.py`, `tools/plants.py`(Poly Haven 자료).
- 그래픽 만들기: `node tools/bake.mjs` 뒤에 `python3 tools/materials.py`(재질)
- 사람: 바탕은 MakeHuman의 CC0 자료(출처 `assets/people/CREDITS.txt`). 자료 묶음을 `$MH` 폴더에 풀고 `python3 tools/people/bake.py mesh cloth skin hair` → `godot --headless --path . -s tools/people/pack.gd` → `--import`. 얼굴과 옷 목록은 `tools/people/cast.py`, 고르는 규칙은 `scripts/figure.gd`, 살과 옷의 빛은 `scripts/person.gdshaderinc`. 거리의 사람 찍기: `tests/shots.gd -- 폴더 crowd`, 무게 재기: `load`.
- 거리와 건물: 벽돌, 돌, 도로, 인도, 풀, 창 안의 방은 Poly Haven의 CC0 사진(출처 `assets/tex/CREDITS.txt`). 사진을 `$PH` 폴더에 받고 `python3 tools/street.py` → `--import`. 벽은 `scripts/wall.gdshader`, 가게 앞은 `store.gdshader`, 방은 `room.gdshaderinc`.
