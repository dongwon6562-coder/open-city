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
	h._draw_title(); touch(0, h._btn[0][0].get_center()); touch(0, Vector2.ZERO, false); ok(g.state == "play", "시작 버튼"); await wait(3)
	var C = root.get_node("City"); var W = load("res://scripts/world.gd"); var e = null
	for q in W.edges: if q.k == "main" and q.len > 150 and absf(q.at(q.len / 2)[0].x) < 300 and absf(q.at(q.len / 2)[0].y) < 400 and (e == null or q.len > e.len): e = q
	var E: Array = e.at(e.len * .3); var S: Vector2 = E[0]; var yw: float = atan2(E[1].x, E[1].y); g.respawn(S); g.cars.list.clear()
	var x0: float = g.px; var z0: float = g.pz; g.cam_yaw = yw
	touch(1, Vector2(200, 500)); drag(1, Vector2(200, 420), Vector2(0, -80)); await wait(60); ok((Vector2(g.px, g.pz) - S).dot(E[1]) > 4, "스틱을 위로 끌면 앞으로 달림 (%.1fm)" % (Vector2(g.px, g.pz) - S).dot(E[1]))
	var y0: float = g.cam_yaw; touch(2, Vector2(800, 250)); drag(2, Vector2(900, 250), Vector2(100, 0)); ok(g.cam_yaw < y0, "두 번째 손가락으로 시점 회전"); touch(2, Vector2.ZERO, false); touch(1, Vector2.ZERO, false); await wait(3); ok(h.stick == Vector2.ZERO, "손을 떼면 멈춤")
	touch(3, h._pads().jump[0]); await wait(6); ok(g.me.y > C.ground(g.px, g.pz) + .3, "점프"); touch(3, Vector2.ZERO, false); await wait(60)
	var c = g.cars.make("sport", g.px, g.pz + 2.5, yw, "park"); await wait(2); ok(h._pads().has("car"), "차 옆에서 타기 버튼 표시")
	c.x = S.x; c.z = S.y; c.y = C.ground(S.x, S.y); g.me.x = S.x - E[1].y * 2.2; g.me.z = S.y + E[1].x * 2.2; await wait(1); touch(4, h._pads().car[0]); touch(4, Vector2.ZERO, false); await wait(2); ok(g.car == c, "차에 타기")
	touch(5, h._pads().gas[0]); await wait(90); ok(c.speed() > 8, "가속 (%.0fkm/h)" % (c.speed() * 3.6))
	var w: float = c.yaw; touch(1, Vector2(200, 500)); drag(1, Vector2(260, 500), Vector2(60, 0)); await wait(20); ok(wrapf(c.yaw - w, -PI, PI) < -.1, "핸들 오른쪽"); touch(1, Vector2.ZERO, false); touch(5, Vector2.ZERO, false)
	touch(6, h._pads().brake[0]); await wait(90); ok(absf(c.speed()) < 10, "브레이크"); touch(6, Vector2.ZERO, false); c.vx = 0; c.vz = 0; await wait(3)
	touch(7, h._pause_at()); touch(7, Vector2.ZERO, false); ok(paused and h.menu, "일시정지"); h._btn.clear(); h._draw_menu(); var go: Array = h._btn.filter(func(e): return e[0].size.x > 300)[0]; touch(8, go[0].get_center()); touch(8, Vector2.ZERO, false); ok(not paused, "계속하기")
	touch(9, h._pads().car[0]); touch(9, Vector2.ZERO, false); await wait(2); ok(g.car == null and not g.me.hidden, "차에서 내리기")
	g.respawn(g.shops.places[4].at); await wait(2); ok(h._pads().has("shop"), "가게 버튼 표시"); touch(10, h._pads().shop[0]); touch(10, Vector2.ZERO, false); ok(g.rooms.cur != null, "가게 안으로 들어가기"); g.me.x = g.rooms.cur.till.x; g.me.z = g.rooms.cur.till.y; await wait(2); touch(10, h._pads().shop[0]); touch(10, Vector2.ZERO, false); ok(h.shop and paused, "가게 열기"); g.cash = 20; g.health = 40; h._btn.clear(); h._draw_shop(); touch(11, h._btn[2][0].get_center()); touch(11, Vector2.ZERO, false); ok(g.cash == 11 and g.health == 100, "버거 사 먹기"); touch(11, h._btn[0][0].get_center()); ok(not h.shop and not paused, "가게 닫기")
	g.fight.give("pistol", 20); await wait(1); touch(12, h._pads().weapon[0]); touch(12, Vector2.ZERO, false); ok(g.fight.weapon == "pistol", "무기 바꾸기"); var m0: int = g.fight.mag.pistol; touch(13, h._pads().punch[0]); await wait(50); touch(13, Vector2.ZERO, false); ok(m0 - g.fight.mag.pistol >= 2, "누르고 있으면 계속 발사"); touch(14, h._pads().guard[0]); await wait(3); ok(g.fight.guard, "막기"); touch(14, Vector2.ZERO, false)
	g.fight.weapon = "fist"; g.respawn(S); g.people.list.assign([g.me]); g.cam_yaw = 0; var pd = g.people.make("ped", g.px, g.pz + 2.0); await wait(1); touch(15, h._pads().talk[0]); touch(15, Vector2.ZERO, false); ok(pd.say != "" and pd.stop > 0, "인사 버튼"); pd.say = ""; g.fight.weapon = "pistol"; touch(16, h._pads().threat[0]); touch(16, Vector2.ZERO, false); ok(pd.say != "", "위협 버튼")
	g.respawn(g.rooms.list[0].at); await wait(2); touch(17, h._pads().shop[0]); touch(17, Vector2.ZERO, false); await wait(2); ok(g.rooms.cur != null, "편의점에 들어가기"); g.me.x = g.rooms.cur.door.x; g.me.z = g.rooms.cur.door.y; await wait(2); touch(18, h._pads().shop[0]); touch(18, Vector2.ZERO, false); await wait(2); ok(g.rooms.cur == null, "편의점에서 나오기")
	g.cash = 77; g.hour = 9.0; g.save(); g.cash = 0; g.hour = 1.0; g.load_save(); ok(g.cash == 77 and g.hour == 9.0, "저장과 불러오기")
	print("실패 %d개" % bad); quit(bad)
