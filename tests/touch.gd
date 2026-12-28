extends SceneTree
## 손가락 입력을 흉내 내어 화면 버튼이 맞게 동작하는지 확인
var g; var h; var bad := 0
func _initialize() -> void: _go.call_deferred()
func ok(c: bool, s: String) -> void:
	print("통과  " if c else "실패  ", s); if not c: bad += 1
func touch(i: int, p: Vector2, on := true) -> void:
	var e := InputEventScreenTouch.new(); e.index = i; e.position = p; e.pressed = on; h._input(e)
func drag(i: int, p: Vector2, rel: Vector2) -> void:
	var e := InputEventScreenDrag.new(); e.index = i; e.position = p; e.relative = rel; h._input(e)
func wait(n: int) -> void: for i in n: await physics_frame; await process_frame
func _go() -> void:
	root.get_node("Sfx").enabled = false; DirAccess.remove_absolute("user://save.json")
	g = load("res://main.tscn").instantiate(); root.add_child(g); h = g.hud; g.auto_quality = false; await wait(5)
	while g.ready_k < 1: await wait(1) # 준비가 끝나야 시작 버튼이 나온다
	h._draw_title(); touch(0, h._btn[0][0].get_center()); touch(0, Vector2.ZERO, false); ok(g.state == "play" and g.story.on(), "시작 버튼을 누르면 첫 미션이 열림"); g.story.quit(); g.respawn(Town.start); await wait(3)
	var C = root.get_node("City"); var W = load("res://scripts/world.gd"); var e = null
	for q in W.edges: if q.k == "main" and q.len > 150 and absf(q.at(q.len / 2)[0].x) < 300 and absf(q.at(q.len / 2)[0].y) < 400 and (e == null or q.len > e.len): e = q
	var E: Array = e.at(e.len * .3); var S: Vector2 = E[0]; var yw: float = atan2(E[1].x, E[1].y); g.respawn(S); g.cars.list.clear()
	var x0: float = g.px; var z0: float = g.pz; g.cam_yaw = yw
	touch(1, Vector2(200, 500)); drag(1, Vector2(200, 420), Vector2(0, -80)); await wait(60); ok((Vector2(g.px, g.pz) - S).dot(E[1]) > 4, "스틱을 위로 끌면 앞으로 달림 (%.1fm)" % (Vector2(g.px, g.pz) - S).dot(E[1]))
	var y0: float = g.cam_yaw; touch(2, Vector2(800, 250)); drag(2, Vector2(900, 250), Vector2(100, 0)); await wait(8); ok(g.cam_yaw < y0 - .2, "두 번째 손가락으로 시점 회전"); touch(2, Vector2.ZERO, false); touch(1, Vector2.ZERO, false); await wait(3); ok(h.stick == Vector2.ZERO, "손을 떼면 멈춤")
	touch(3, h._pads().jump[0]); await wait(6); ok(g.me.y > C.ground(g.px, g.pz) + .3, "점프"); touch(3, Vector2.ZERO, false); await wait(60)
	var c = g.cars.make("sport", g.px, g.pz + 2.5, yw, "park"); await wait(2); ok(h._pads().has("car"), "차 옆에서 타기 버튼 표시")
	c.x = S.x; c.z = S.y; c.y = C.ground(S.x, S.y); g.me.x = S.x - E[1].y * 2.2; g.me.z = S.y + E[1].x * 2.2; await wait(1); touch(4, h._pads().car[0]); touch(4, Vector2.ZERO, false); await wait(2); ok(g.car == c, "차에 타기")
	touch(5, h._pads().gas[0]); await wait(90); ok(c.speed() > 8, "가속 (%.0fkm/h)" % (c.speed() * 3.6))
	var w: float = c.yaw; touch(1, Vector2(200, 500)); drag(1, Vector2(260, 500), Vector2(60, 0)); await wait(20); ok(wrapf(c.yaw - w, -PI, PI) < -.1, "핸들 오른쪽"); touch(1, Vector2.ZERO, false); touch(5, Vector2.ZERO, false)
	touch(6, h._pads().brake[0]); await wait(90); ok(absf(c.speed()) < 10, "브레이크"); touch(6, Vector2.ZERO, false); c.vx = 0; c.vz = 0; await wait(3)
	touch(7, h._pause_at()); touch(7, Vector2.ZERO, false); ok(paused and h.menu, "일시정지"); h._btn.clear(); h._draw_menu(); var go: Array = h._btn.filter(func(e): return e[0].size.y > 60 and e[0].size.y < 64)[0]; touch(8, go[0].get_center()); touch(8, Vector2.ZERO, false); ok(not paused, "계속하기")
	touch(9, h._pads().car[0]); touch(9, Vector2.ZERO, false); await wait(2); ok(g.car == null and not g.me.hidden, "차에서 내리기")
	g.respawn(g.shops.places[4].at); await wait(2); ok(h._pads().has("shop"), "가게 버튼 표시"); touch(10, h._pads().shop[0]); touch(10, Vector2.ZERO, false); ok(g.rooms.cur != null, "가게 안으로 들어가기"); g.me.x = g.rooms.cur.till.x; g.me.z = g.rooms.cur.till.y; await wait(2); touch(10, h._pads().shop[0]); touch(10, Vector2.ZERO, false); ok(h.shop and paused, "가게 열기"); g.cash = 20; g.health = 40; h._btn.clear(); h._draw_shop(); touch(11, h._btn[2 + g.shops.tabs().size()][0].get_center()); touch(11, Vector2.ZERO, false); ok(g.cash == 20 - g.shops.cost(9) and g.health == 100, "버거 사 먹기 (%d, 체력 %d, 배수 %.2f)" % [g.cash, g.health, g.folk.cut()]); touch(11, h._btn[0][0].get_center()); ok(not h.shop and not paused, "가게 닫기")
	g.fight.give("pistol", 20); await wait(1); touch(12, h._pads().weapon[0]); touch(12, Vector2.ZERO, false); ok(g.fight.weapon == "pistol", "무기 바꾸기"); var m0: int = g.fight.mag.pistol; touch(13, h._pads().punch[0]); await wait(50); touch(13, Vector2.ZERO, false); ok(m0 - g.fight.mag.pistol >= 2, "누르고 있으면 계속 발사"); g.fight.weapon = "fist"; touch(14, h._pads().guard[0]); await wait(3); ok(g.fight.guard, "막기"); touch(14, Vector2.ZERO, false)
	g.fight.weapon = "fist"; g.respawn(S); g.people.list.assign([g.me]); g.cam_yaw = 0; var pd = g.people.make("ped", g.px, g.pz + 2.0); await wait(1); touch(15, h._pads().talk[0]); touch(15, Vector2.ZERO, false); ok(pd.say != "" and pd.stop > 0, "인사 버튼"); pd.say = ""; g.fight.weapon = "pistol"; touch(16, h._pads().threat[0]); touch(16, Vector2.ZERO, false); ok(pd.say != "", "위협 버튼")
	g.respawn(g.rooms.list[0].at); await wait(2); touch(17, h._pads().shop[0]); touch(17, Vector2.ZERO, false); await wait(2); ok(g.rooms.cur != null, "편의점에 들어가기"); g.me.x = g.rooms.cur.door.x; g.me.z = g.rooms.cur.door.y; await wait(2); touch(18, h._pads().shop[0]); touch(18, Vector2.ZERO, false); await wait(2); ok(g.rooms.cur == null, "편의점에서 나오기")
	g.cash = 77; g.hour = 9.0; g.save(); g.cash = 0; g.hour = 1.0; g.load_save(); ok(g.cash == 77 and g.hour == 9.0, "저장과 불러오기")
	await _feel(S, E[1], yw, C); print("실패 %d개" % bad); quit(bad)

func up(i: int) -> void: touch(i, Vector2.ZERO, false)
## 손맛: 속도가 이어지는지, 끌어서 시점이 도는지, 조준과 전력질주, 문까지 걸어가 타기
func _feel(S: Vector2, d: Vector2, yw: float, C) -> void:
	g.weather.set_kind("clear", true); g.hour = 12.0; g.fight.weapon = "fist"; g.respawn(S); g.people.list.assign([g.me]); g.cars.list.clear(); g.cam_yaw = yw; await wait(3)
	touch(1, Vector2(200, 500)); drag(1, Vector2(200, 472), Vector2(0, -28)); await wait(30); var slow: float = g.me.speed; drag(1, Vector2(200, 430), Vector2(0, -42)); await wait(30); var run: float = g.me.speed; drag(1, Vector2(200, 370), Vector2(0, -60)); await wait(30); ok(slow > .9 and slow < 2.2 and run > 5 and g.me.speed > run + .8 and h.sprint, "살살, 달리기, 전력질주 (%.1f, %.1f, %.1f)" % [slow, run, g.me.speed])
	up(1); await physics_frame; await physics_frame; var v1: float = g.me.speed; await wait(30); ok(v1 > 3 and g.me.speed < .1, "서서히 멈춤 (%.1f에서 %.1f)" % [v1, g.me.speed])
	var y0: float = g.cam_yaw; var p: Vector2 = h._pads().punch[0]; touch(2, p); drag(2, p + Vector2(60, 0), Vector2(60, 0)); await wait(10); ok(g.cam_yaw < y0 - .1, "주먹 버튼을 끌어도 시점이 돎"); up(2); await wait(30)
	g.fight.give("pistol", 20); g.fight.weapon = "pistol"; var f0: float = g.cam.fov; touch(3, h._pads().guard[0]); await wait(30); ok(g.fight.aiming and g.cam.fov < f0 - 8, "조준하면 당겨 보임 (%.0f에서 %.0f)" % [f0, g.cam.fov])
	var pd = g.people.make("ped", g.px + sin(g.cam_yaw - .1) * 8, g.pz + cos(g.cam_yaw - .1) * 8); pd.stop = 1e9; await wait(40); ok(g.fight.lock == pd and absf(wrapf(atan2(pd.x - g.px, pd.z - g.pz) - g.cam_yaw, -PI, PI)) < .06, "조준이 가까운 사람에게 살짝 붙음")
	var hp: float = pd.hp; touch(4, h._pads().punch[0]); await wait(12); up(4); ok(pd.hp < hp and g.fight.mark > 0, "조준하고 쏘면 맞고 표시가 뜸"); up(3); await wait(20); ok(not g.fight.aiming, "조준 풀기"); g.fight.weapon = "fist"; g.clear_stars()
	g.people.list.assign([g.me]); g.respawn(S); await wait(3); g.do_jump(); await physics_frame; await physics_frame
	for i in 90: if g.me.vy > 0 or g.me.y > C.ground(g.px, g.pz) + .5: await physics_frame
	g.do_jump(); for i in 9: await physics_frame
	ok(g.me.air and g.me.vy > 2, "땅에 닿기 직전에 누른 점프도 됨"); await wait(60)
	var c = g.cars.make("sedan", S.x, S.y, yw, "park"); c.y = C.ground(S.x, S.y); g.me.x = S.x + d.x * 3.4 - d.y * 1.0; g.me.z = S.y + d.y * 3.4 + d.x * 1.0; await wait(2); var at0: Vector3 = g.cam.global_position; touch(5, h._pads().car[0]); up(5); await wait(4); var walked: bool = g.car == null and g.board == c; var jump := 0.0
	for i in 90: await physics_frame; jump = maxf(jump, g.cam.global_position.distance_to(at0)); at0 = g.cam.global_position
	ok(walked and g.car == c, "문까지 걸어가서 타기"); ok(jump < .6, "탈 때 시점이 튀지 않음 (한 번에 %.2fm)" % jump)
	touch(6, h._pads().brake[0]); y0 = g.cam_yaw; await wait(50); ok(c.speed() < -1 and absf(wrapf(g.cam_yaw - y0, -PI, PI)) < .4, "잠깐 후진할 때 시점이 뒤집히지 않음 (%.1fm/s)" % c.speed()); up(6); await wait(5)
	g.opt.arrows = true; c.vx = d.x * 10; c.vz = d.y * 10; touch(7, h._pads().left[0]); await wait(4); ok(h.steer < -.9, "좌우 버튼 운전"); up(7); g.opt.arrows = false
	c.x = S.x; c.z = S.y; c.yaw = yw; c.w = 0; c.vx = d.x * 30; c.vz = d.y * 30; touch(8, Vector2(200, 500)); drag(8, Vector2(280, 500), Vector2(80, 0)); var top := 0.0
	for i in 30: await physics_frame; top = maxf(top, absf(c.w) * Vector2(c.vx, c.vz).length())
	ok(top < 20 and top > 8, "빠를 때 확 꺾이지 않음 (옆으로 %.1fm/s²)" % top); up(8); var fm: int = root.get_node("Sfx").fm; touch(9, (func(): h.more_t = 6.0; return h._pads().radio[0]).call()); up(9); ok(root.get_node("Sfx").fm != fm, "라디오 바꾸기")
