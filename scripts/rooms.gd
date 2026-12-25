class_name Rooms
extends Node3D
## 걸어 들어가는 가게와 강도. 방은 같은 자리의 땅속(FLOOR)에 있어서 바깥 도시는 그대로 움직인다

const FLOOR := -40.0
static func all() -> Array:
	return Town.seat([
		{id = "mart0", k = "mart", name = "웨이브 마트 다운타운점", near = Vector2(120, 250)},
		{id = "mart1", k = "mart", name = "웨이브 마트 올드 마켓점", near = Vector2(-200, 320)},
		{id = "mart2", k = "mart", name = "웨이브 마트 벨포드점", near = Vector2(240, -420), kinds = ["row"]},
		{id = "gem0", k = "gem", name = "펄 주얼리", near = Vector2(70, 360)},
		{id = "gem1", k = "gem", name = "라이트하우스 주얼리", near = Vector2(-260, 330)},
		{id = "mart3", k = "mart", name = "웨이브 마트 린던점", near = Vector2(760, -440)},
		{id = "mart4", k = "mart", name = "웨이브 마트 브릭야드점", near = Vector2(-880, 130), kinds = ["row"]},
		{id = "mart5", k = "mart", name = "웨이브 마트 코랄 비치점", near = Vector2(100, 1170)},
		{id = "gem2", k = "gem", name = "스크린 스퀘어 보석관", near = Vector2(30, -160)},
		{id = "bar0", k = "bar", name = "랜턴 바", near = Vector2(150, 340)}, {id = "bar1", k = "bar", name = "레드 도어", near = Vector2(-280, 280), kinds = ["old"]}, {id = "bar2", k = "bar", name = "도크 나인", near = Vector2(660, 380), kinds = ["fact", "row"]},
		{id = "bar3", k = "bar", name = "블루 룸", near = Vector2(-60, -100)}, {id = "bar4", k = "bar", name = "오말리 펍", near = Vector2(280, -380), kinds = ["row"]}, {id = "bar5", k = "bar", name = "앵커 바", near = Vector2(-20, 1160)},
		{id = "bar6", k = "bar", name = "웨스트게이트 탭룸", near = Vector2(-860, -160)}, {id = "bar7", k = "bar", name = "린던 라운지", near = Vector2(860, -440)}, {id = "bar8", k = "bar", name = "힐사이드 펍", near = Vector2(-90, -940), kinds = ["row"]}, {id = "bar9", k = "bar", name = "캐너리 하우스", near = Vector2(1080, 200), kinds = ["row"]},
		{id = "lobby0", k = "lobby", name = "하버 타워 로비", near = Vector2(60, 440), kinds = ["tower"]}, {id = "lobby1", k = "lobby", name = "미드타운 센터", near = Vector2(-100, -160), kinds = ["tower"]}, {id = "lobby2", k = "lobby", name = "린던 비즈니스 센터", near = Vector2(900, -500), kinds = ["mid"]}, {id = "lobby3", k = "lobby", name = "웨스트게이트 플라자", near = Vector2(-980, -260), kinds = ["mid"]},
		{id = "clinic0", k = "clinic", name = "시티 병원", near = Vector2(230, 60)}, {id = "cops0", k = "cops", name = "다운타운 경찰서", near = Vector2(-40, 400)},
	] + _village())
static func _village() -> Array:
	var o := []; var V := Shops.VILLAGE
	for q in [["포트 그레이슨점", 620, -6720], ["윌로 크로싱점", 1540, -3260], ["파인 갭점", -1520, -3160], ["솔트 하버점", 4210, -120], ["더스티 플랫점", 2740, -4920], ["실버 크릭점", -3510, -2590], ["이글 포인트점", -3130, 500], ["헤이필드점", 2990, -1780], ["콜드 하버점", -3440, -6280], ["레이크사이드점", -640, -4100]]: o.append({id = "mart%d" % (6 + o.size()), k = "mart", name = "웨이브 마트 " + q[0], near = Vector2(q[1], q[2]), kinds = V})
	return o + [{id = "bar10", k = "bar", name = "그레이슨 선원 술집", near = Vector2(680, -6680), kinds = V}, {id = "bar11", k = "bar", name = "레드록 살룬", near = Vector2(2800, -4980), kinds = V}, {id = "bar12", k = "bar", name = "블랙손 로지", near = Vector2(-1500, -3090), kinds = V}, {id = "bar13", k = "bar", name = "헤이필드 헛간", near = Vector2(2920, -1720), kinds = V},
		{id = "clinic1", k = "clinic", name = "그레이슨 의원", near = Vector2(500, -6720), kinds = V}, {id = "cops1", k = "cops", name = "그레이슨 보안관 사무소", near = Vector2(740, -6740), kinds = V}]

const HOURS := {bar = [12.0, 28.0], wear = [8.0, 22.0], gun = [8.0, 22.0], lobby = [6.0, 24.0]} ## 문 여는 시간. 없으면 온종일
var game; var list := []; var doors := []; var guests := []; var _live := 0.0; var cur = null; var shut := {}; var cash_p := 0.0; var safe_p := 0.0; var alarm := -1.0; var cam_ok := true; var code := false; var wire := false; var robbing := false; var took := 0; var inside_t := 0.0; var raid := 0.0; var act := ""; var act_p := 0.0; var clerk: People.Person = null; var mood := 0.0; var far := 0.0; var _light: Array[OmniLight3D] = []

const MARK := {mart = ["편", "#5ff0b0"], gem = ["보", "#8fd0ff"], bar = ["술", "#ff9a5a"], lobby = ["로", "#b9c4cc"], clinic = ["병", "#ff8f8f"], cops = ["경", "#7fa8ff"]}

func setup(g) -> void:
	game = g; list = all(); far = game.cam.far
	for q in 3: var l := OmniLight3D.new(); l.omni_range = 9; l.light_energy = 1.05; l.light_color = Color("#fff1da"); l.visible = false; add_child(l); _light.append(l)
	var font: Font = load("res://assets/font/BlackHanSans-Regular.ttf")
	doors = list + game.shops.places.filter(func(p): return p.k in ["wear", "gun", "food", "home"])
	for p in doors:
		p.street = p.out; var o := Vector2(0, signf(p.out.y)) if absf(p.out.y) > absf(p.out.x) else Vector2(signf(p.out.x), 0); p.axis = o # 방은 가로세로로 반듯하게 짓고, 문밖 방향은 street
		p.side = Vector2(-o.y, o.x); p.gem = p.k == "gem"
	for p in list:
		p.out = p.axis; var col := Color(MARK[p.k][1]); var n: Node3D = game.make_marker(col); n.position = Vector3(p.at.x, City.ground(p.at.x, p.at.y) + .05, p.at.y); n.visible = true; n.get_node("ring").scale = Vector3(.95, .55, .95); n.get_node("gem").visible = false; p.node = n
		var l := Label3D.new(); l.text = p.name; l.font = font; l.font_size = 72; l.pixel_size = .0042; l.outline_size = 18; l.modulate = col.lightened(.4); l.outline_modulate = Color("#10151c"); l.billboard = BaseMaterial3D.BILLBOARD_FIXED_Y; l.position.y = 2.45; l.visibility_range_end = 45; n.add_child(l)

## 방 안 좌표 (u 옆, v 안쪽) -> 도시 좌표
func w(p: Dictionary, u: float, v: float) -> Vector2: return p.at + p.side * u - p.axis * v

## 카메라를 방 안에 붙잡아 둔다
func fit(q: Vector3) -> Vector3:
	if cur.k == "sub": return game.metro.fit(q)
	var d: Vector2 = Vector2(q.x, q.z) - cur.at; var u: float = clampf(d.dot(cur.side), -5.75, 5.75); var v: float = clampf(-d.dot(cur.axis), -.8, 9.8); var c := w(cur, u, v)
	return Vector3(c.x, clampf(q.y, FLOOR + .35, FLOOR + 2.75), c.y)

func _build(p: Dictionary) -> void:
	var g := Geo.new(); var lit := Geo.new(); var gl := Geo.new(); var rng := RandomNumberGenerator.new(); rng.seed = hash(p.id)
	var box := func(G: Geo, u: float, y: float, v: float, wu: float, h: float, wv: float, col: Color, solid := false):
		var c := w(p, u, v); var ax: bool = absf(p.axis.x) > .5; var dx := wv if ax else wu; var dz := wu if ax else wv
		G.box(c.x, FLOOR + y, c.y, dx, h, dz, col)
		if solid: var k := City.Col.new(); k.x0 = c.x - dx / 2; k.x1 = c.x + dx / 2; k.z0 = c.y - dz / 2; k.z1 = c.y + dz / 2; k.y0 = FLOOR - 1; k.h = FLOOR + y + h; City._add_col(k)
	var LK: Array = Furnish.LOOK[p.k]; var wall := Color(LK[0]); var fl := Color(LK[1]); var back_room := Furnish.has_back(p.k)
	for a in 12: for b in 11: box.call(g, -5.5 + a, -.1, -.5 + b, .985, .1, .985, fl.darkened(.06 * ((a + b) % 2))) # 바닥
	var back := w(p, 0, 4.5); var bw := Vector2(6.2, 5.7) if absf(p.axis.y) > .5 else Vector2(5.7, 6.2); g.quad(Vector3(back.x, FLOOR + 3.03, back.y), Vector3(bw.x, 0, 0), Vector3(0, 0, bw.y), Vector3.DOWN, Color(LK[2]).darkened(.4)); g.flat(back.x, FLOOR - .03, back.y, bw.x * 2, bw.y * 2, fl.darkened(.45)) # 판 사이 틈 막기
	for a in 10: for b in 9: # 천장 판
		var cc := w(p, -5.4 + a * 1.2, -.4 + b * 1.24); var cd := Vector2(.59, .61) if absf(p.axis.y) > .5 else Vector2(.61, .59)
		g.quad(Vector3(cc.x, FLOOR + 3.0, cc.y), Vector3(cd.x, 0, 0), Vector3(0, 0, cd.y), Vector3.DOWN, Color(LK[2]).darkened(.05 * ((a + b) % 2)))
	for s in [-1, 1]: box.call(g, s * 6.1, 0, 4.5, .2, 3, 11.4, wall, true); box.call(g, s * 5.98, 0, 4.5, .04, .16, 11, wall.darkened(.4))
	box.call(g, 0, 0, 10.1, 12.4, 3, .2, wall, true); box.call(g, 0, 0, -1.1, 12.4, 3, .2, wall, true)
	box.call(lit, 0, 0, -.98, 1.7, 2.3, .06, Color(.75, .9, 1.0)); box.call(g, 0, 2.3, -.96, 1.9, .12, .1, Color("#3a4048")); box.call(g, 0, 0, -.94, .05, 2.3, .06, Color("#3a4048")) # 문
	for q in 3: box.call(lit, -3.6 + q * 3.6, 2.94, 3.6, .3, .05, 5.5, Color(1.25, 1.2, 1.1))
	# 벽 띠와 걸레받이, 포스터
	var brand := Color(LK[3])
	for s in [-1, 1]: box.call(g, s * 5.985, 2.35 if p.k == "mart" else .95, 4.5, .03, .4 if p.k == "mart" else .05, 11, brand); if p.k in ["gem", "bar", "home", "lobby"]: box.call(g, s * 5.985, 0, 4.5, .03, .95, 11, Color("#4a3426") if p.k != "home" else wall.darkened(.12))
	if back_room:
		box.call(g, -3.9, 2.35 if p.k == "mart" else 2.2, 7.3, 4.2, .4 if p.k == "mart" else .05, .03, brand); box.call(g, 3.0, 2.35 if p.k == "mart" else 2.2, 7.3, 6.0, .4 if p.k == "mart" else .05, .03, brand)
		for q in 3:
			var pc := Color(["#e8502f", "#f2b632", "#3a6ea8"][q]) if p.k == "mart" else Color(["#d8c08a", "#8fb8d8", "#c98a9a"][q]); var pv := .3 + q * .95; box.call(g, 5.96, .95, pv, .04, 1.15, .78, Color("#f2ecdc")); box.call(g, 5.93, 1.35, pv, .03, .65, .66, pc); box.call(g, 5.915, 1.05, pv, .03, .07, .5, Color("#333a42")); box.call(g, 5.915, 1.17, pv, .03, .07, .36, Color("#333a42"))
		# 뒷방 벽과 금고, 경보 상자
		for e in [[-3.9, 4.2], [3.0, 6.0]]: box.call(g, e[0], 0, 7.4, e[1], 3, .16, wall.darkened(.08), true)
		box.call(g, 4.6, 0, 9.4, 1.1, 1.25, .9, Color("#4b535c"), true); box.call(g, 4.6, .55, 8.92, .3, .3, .06, Color("#c9ccd0")); box.call(g, -5.9, 1.2, 8.8, .12, .6, .45, Color("#8f2f2a")); box.call(lit, -5.82, 1.62, 8.8, .04, .08, .08, Color(.3, 1.6, .5))
		for q in 5: box.call(g, -4.6 + q * .85, 0, 9.6, .75, .5 + rng.randf() * 1.0, .7, Color("#b08a5c").darkened(rng.randf() * .25), true)
		box.call(g, 5.7, 2.55, 6.9, .22, .16, .34, Color("#e8e8e8")); box.call(lit, 5.6, 2.6, 6.7, .05, .05, .05, Color(2.5, .2, .1)) # CCTV
	var goods := ["#e8502f", "#ffc22e", "#3f8f6b", "#4a86c8", "#e88fb0", "#f4efe2", "#8c5ac8", "#d9822b"]
	if p.gem:
		p.cases = []
		for q in 5:
			var u: float = [-4.2, -1.4, 1.4, -4.2, 4.6][q]; var v: float = [2.4, 4.6, 4.6, 5.2, 2.2][q]; box.call(g, u, 0, v, 1.7, .85, .8, Color("#3d2c22"), true); box.call(gl, u, .85, v, 1.6, .3, .7, Color(.7, .9, 1, .28)); p.cases.append(w(p, u, v))
			for m in 9: box.call(lit, u - .64 + m * .16, .87, v + (rng.randf() - .5) * .4, .05, .05 + rng.randf() * .05, .05, Color([Color(1.6, 1.3, .5), Color(1.3, 1.5, 1.7), Color(1.6, .5, .6)][m % 3]))
		box.call(g, 3.6, 0, 6.2, 3.0, 1.0, .7, Color("#3d2c22"), true); p.clerk = w(p, 3.4, 6.9); p.till = w(p, 3.4, 5.5)
	elif p.k == "mart":
		for row in 3:
			var u := -4.0 + row * 2.3; box.call(g, u, 0, 3.3, .7, 1.55, 4.0, Color("#8b9096"), true)
			for lv in 3: for s in [-1, 1]:
				box.call(g, u + s * .37, .13 + lv * .45, 3.3, .03, .07, 3.95, Color("#f2ecdc")) # 가격표 띠
				var run := 0; var gc := Color.WHITE; var gh := .2; var gw := .2
				for m in 18: # 같은 물건이 몇 개씩 줄지어 있다
					if run <= 0: run = rng.randi_range(2, 4); gc = Color(goods[rng.randi() % 8]).lerp(Color("#8a8276"), .18); gh = .17 + rng.randf() * .16; gw = .13 + rng.randf() * .06
					run -= 1; var mv := 1.42 + m * .22; box.call(g, u + s * .29, .22 + lv * .45, mv, .2, gh, gw, gc); box.call(g, u + s * .385, .22 + lv * .45 + gh * .3, mv, .012, gh * .35, gw * .8, Color("#f4efe2") if gc.v < .93 else Color("#3d4650"))
		for q in 5: # 벽 냉장고
			box.call(g, -5.65, 0, 1.0 + q * 1.2, .7, 2.2, 1.16, Color("#39424b"), q == 2); box.call(lit, -5.31, .2, 1.0 + q * 1.2, .03, 1.85, 1.0, Color(.72, .92, 1.05))
			for lv in 4: for m in 6: box.call(g, -5.27, .28 + lv * .45, .62 + q * 1.2 + m * .155, .05, .28, .1, Color(goods[rng.randi() % 8]))
		var fc := w(p, -5.65, 3.4); var ck := City.Col.new(); var ax: bool = absf(p.axis.x) > .5; var hx := .36 if ax == false else 3.0; var hz := 3.0 if ax == false else .36; ck.x0 = fc.x - hx; ck.x1 = fc.x + hx; ck.z0 = fc.y - hz; ck.z1 = fc.y + hz; ck.y0 = FLOOR - 1; ck.h = FLOOR + 2; City._add_col(ck)
		box.call(g, 4.0, 0, 4.4, .8, 1.0, 4.2, Color("#d9822b"), true); box.call(g, 4.0, 1.0, 4.4, .9, .06, 4.3, Color("#f0ead9")); box.call(g, 5.85, .9, 4.4, .3, 1.5, 4.0, Color("#5c4a3a"))
		for lv in 3: for m in 14: box.call(g, 5.68, 1.0 + lv * .45, 2.6 + m * .28, .1, .3, .2, Color(goods[rng.randi() % 8]))
		p.clerk = w(p, 5.0, 4.4); p.till = w(p, 3.0, 4.4)
	else: Furnish.fill(p, func(u: float, v: float) -> Vector2: return w(p, u, v), box, g, lit, gl, rng)
	if p.k != "home": box.call(g, p_till(p).x, 1.0, p_till(p).y, .42, .32, .4, Color("#2b3036")); box.call(lit, p_till(p).x, 1.33, p_till(p).y, .24, .14, .04, Color(.4, 1.2, .8))
	else: p.till = Vector2(1e6, 0); p.clerk = Vector2(1e6, 0)
	var n := Node3D.new(); add_child(n); n.visible = false; p.room = n
	var sg := Label3D.new(); var names: Array = Furnish.SIGN.get(p.k, ["PEARL JEWELRY", "LIGHTHOUSE JEWELERS", "SQUARE JEWELS"]); sg.text = "WAVE MART" if p.k == "mart" else names[int(p.id) % names.size()]; sg.font = load("res://assets/font/BlackHanSans-Regular.ttf"); sg.font_size = 64; sg.pixel_size = .005; sg.modulate = Color("#fff6e0") if p.k == "mart" else Color("#e6c98c") if wall.v < .62 or p.k in ["bar", "gun"] else brand.darkened(.15); sg.outline_size = 0; var sp := w(p, 3.0, 7.27) if back_room else w(p, 0, 9.9); sg.position = Vector3(sp.x, FLOOR + (2.55 if p.k != "food" else 2.78), sp.y); sg.rotation.y = atan2(p.axis.x, p.axis.y); n.add_child(sg)
	for e in [[g, Geo.mat({roughness = .6, metallic_specular = .4})], [lit, Geo.mat({shading_mode = 0})], [gl, Geo.mat({transparency = 1, roughness = .05, metallic_specular = .9})]]:
		if e[0].p.size(): var mi := MeshInstance3D.new(); mi.mesh = e[0].mesh(e[1]); mi.cast_shadow = 0; n.add_child(mi)
	p.door = w(p, 0, .1); p.start = w(p, 0, 1.5); p.safe = w(p, 4.6, 8.2) if back_room else Vector2(1e6, 0); p.box = w(p, -5.0, 8.8) if back_room else Vector2(1e6, 0); p.cam = w(p, 5.4, 6.9) if back_room else Vector2(1e6, 0)
	if not p.has("acts"): p.acts = {}; p.seats = [[w(p, -1.6, 5.9), 0.0, 0.0], [w(p, 2.0, 1.0), 2.0, 0.0], [w(p, -2.8, 3.0), 1.5, 0.0]]; p.aisle = w(p, .6, 1.6)
func p_till(p: Dictionary) -> Vector2: return p.reg if p.has("reg") else Vector2(4.0, 3.9) if not p.gem else Vector2(3.4, 6.2)

# ---------- 드나들기 ----------
func near_door() -> Dictionary:
	if game.car or game.state != "play" or cur or game.jobs.on() or game.active >= 0: return {}
	for p in doors: if absf(p.at.x - game.px) < 2.2 and absf(p.at.y - game.pz) < 2.2 and (p.k != "home" or game.shops.homes.has(p.id)): return p
	return game.metro.near_door()
func is_open(p: Dictionary) -> bool: var h: Array = HOURS.get(p.k, [0.0, 24.0]); return (game.hour >= h[0] and game.hour < h[1]) or game.hour + 24 < h[1]
func is_shut(p: Dictionary) -> bool: return shut.get(p.id, -1.0) > game.clock

func enter(p: Dictionary) -> void:
	if is_shut(p): game.hud.toast("문이 닫혔어요. 털린 가게는 하루 동안 쉬어요"); return
	if not is_open(p): game.hud.toast("아직 문을 안 열었어요. %d시에 열어요" % HOURS[p.k][0]); return
	if p.k == "sub": game.metro.enter(p); return
	if game.estate.let_.has(p.id): game.shops.open(p); return
	if not p.has("room"): _build(p)
	var paid: int = game.estate.collect(p.id)
	cur = p; cash_p = 0; safe_p = 0; alarm = -1; cam_ok = true; code = false; wire = false; robbing = false; took = 0; inside_t = 0; raid = 0; act = ""; act_p = 0; mood = 0; p.left = p.cases.size() if p.gem else 0; p.broken = []
	p.room.visible = true; p.node.visible = false; var me: People.Person = game.me; me.inside = true; me.x = p.start.x; me.z = p.start.y; me.y = FLOOR; me.yaw = atan2(-p.axis.x, -p.axis.y); game.cam_yaw = me.yaw; game.cam_pitch = .22; game.cam_dist = 2.5; game.px = me.x; game.pz = me.z
	for q in 3: var c := w(p, -3.6 + q * 3.6, 3.6 + (q % 2) * 1.5); _light[q].position = Vector3(c.x, FLOOR + 2.6, c.y); _light[q].visible = true
	clerk = null; guests = []; _live = 5.0
	if p.k != "home": clerk = _person("clerk", p.clerk, atan2(w(p, 0, 4.4).x - p.clerk.x, w(p, 0, 4.4).y - p.clerk.y), game.folk.clerk_of(p)); _uniform(clerk, p.k)
	var ids: Array = game.folk.guests(p, p.seats.size()); var free: Array = range(p.seats.size()); free.shuffle()
	if p.k != "home" and ids.size() < 2: ids += game.folk.visitors(p, randi_range(1, 3) if p.k != "bar" or game.hour > 17 or game.hour < 4 else 1)
	for id in ids: if free.size(): var i: int = free.pop_back(); var t: Array = p.seats[i]; var c := _person("ped", t[0], t[1], id); c.sit = t[2]; guests.append([c, i])
	if p.gem: var gd := _person("foe", w(p, -5.0, .6), 0); gd.weapon = "pistol"; gd.wait = true; gd.guardian = true; gd.top = Color("#26303c"); gd.legs = Color("#1c1e23"); gd.cap = true; gd.jacket = false; gd.hp = 70; gd.maxhp = 70
	if game.estate.mine.has(p.id): game.law.say(clerk, "사장님 오셨어요! 장사가 잘돼요." if paid > 0 else "사장님, 어서 오세요!")
	_remember(p); Sfx.play("shopdoor", .8); game.hud.fade = 1; game.cam.far = 45.0 if cur else far; game._set_env()

func _uniform(c: People.Person, k: String) -> void:
	c.hat = ""; c.shades = false; c.jacket = k in ["gem", "lobby"]; c.job = "suit" if c.jacket else ""; c.bare = not c.jacket; c.top = Color({mart = "#2f8f7d", gem = "#1f2430", bar = "#1d1e22", food = "#ece8dd", wear = "#33363c", gun = "#5a6440", lobby = "#2a3444", clinic = "#6fa9b8", cops = "#3f6f9f"}[k]); if k == "cops": c.cap = true

## 손님이 오가게 한다: 가끔 한 명이 나가고, 새 손님이 들어와 빈자리에 앉는다
func _flow(dt: float) -> void:
	_live -= dt; if _live > 0 or robbing or cur.k == "home": return
	_live = randf_range(6, 14); guests = guests.filter(func(e): return not e[0].gone)
	for e in guests: if e[0].stop > 100 or e[0].flee > 0: return
	if guests.size() > 1 and randf() < .45: var e: Array = guests.pick_random(); e[0].sit = 0.0; e[0].way = [cur.aisle, cur.door, "out"]; guests.erase(e); return
	var free := range(cur.seats.size()).filter(func(i): return not guests.any(func(e): return e[1] == i)); var ids: Array = game.folk.visitors(cur, 1); if free.is_empty() or ids.is_empty(): return
	var i: int = free.pick_random(); var t: Array = cur.seats[i]; var c := _person("ped", cur.door, atan2(-cur.axis.x, -cur.axis.y), ids[0]); c.way = [cur.aisle, t[0], t[1], {sit = t[2]}]; guests.append([c, i]); Sfx.play("shopdoor", .3)

func _person(k: String, at: Vector2, yaw: float, id := -1) -> People.Person:
	var p: People.Person = game.folk.body(id, k, at) if id >= 0 else game.people.make(k, at.x, at.y); p.inside = true; p.base = FLOOR; p.y = FLOOR; if id >= 0: game.folk.out[id] = p
	p.why = "in"; p.yaw = yaw; p.tx = at.x; p.tz = at.y; return p

func leave(quick := false) -> void:
	if not cur: return
	var p = cur; cur = null; if p.k == "sub": game.metro.leave()
	else: p.room.visible = false; p.node.visible = true
	for l in _light: l.visible = false
	for q in game.people.list: if q.inside and q != game.me: q.gone = true
	game.people.list = game.people.list.filter(func(q): return not q.gone); clerk = null; act = ""
	var me: People.Person = game.me; me.inside = false
	game.cam.far = far
	if quick: me.y = City.ground(me.x, me.z); return
	me.x = p.at.x + p.street.x * .6; me.z = p.at.y + p.street.y * .6
	if p.k == "sub" and game.metro.exit_at != null: me.x = game.metro.exit_at.x; me.z = game.metro.exit_at.y
	me.y = City.ground(me.x, me.z); me.yaw = atan2(p.street.x, p.street.y); game.cam_yaw = me.yaw; game.px = me.x; game.pz = me.z; game.last_seen = Vector2(me.x, me.z); Sfx.play("shopdoor", .8); game.hud.fade = 1; game.cam.far = 45.0 if cur else far; game._set_env()
	if robbing and p.has("cam") and p.cam.x < 1e5:
		shut[p.id] = game.clock + 24.0
		if cam_ok: game.law.learn(true); game.hud.toast("CCTV에 찍혔어요. 옷을 갈아입으세요")
		if alarm < 0 and game.stars == 0:
			if cam_ok: game.law.add(1.0); game.law.post("rob")
			else: var b := 60 + took / 5; game.cash += b; game.hud.passed("깨끗한 솜씨", b); game.hud._title = "흔적 없음"
		elif game.stars == 0: ring()
		game.save()

# ---------- 강도 ----------
var grudge := {} ## 털린 가게 -> {t 때, w 그때 내 옷}
var hostile := false ## 점원이 나를 알아보고 물건을 팔지 않는다
func _remember(p: Dictionary) -> void:
	hostile = false; if clerk == null or game.estate.mine.has(p.id): return
	var g: Dictionary = grudge.get(p.id, {}); if g and game.clock - g.t > 24 * 6: grudge.erase(p.id); g = {}
	if g:
		var same: bool = g.w == game.law.wear_key(); if not same and randf() > .35: return
		hostile = true; if same: alarm = 12.0
		game.law.say(clerk, "당신… 지난번 그 강도잖아! 지금 신고할 거예요!" if same else "잠깐, 어디서 본 얼굴인데… 당신한테는 안 팔아요."); clerk.say_t = 4.5; Sfx.play("star", .6); game.hud.toast("점원이 알아봤어요. 12초 안에 나가거나 물어내세요" if same else "점원이 나를 의심해요. 계산대에서 물어낼 수 있어요")
	elif game.folk.like(clerk) >= 4: game.law.say(clerk, ["어서 와요, 우리 단골!", "왔어요? 오늘도 싸게 드릴게요."].pick_random())
	elif game.folk.like(clerk) <= -3: hostile = true; game.law.say(clerk, "당신이 한 짓 알아요. 안 팔아요.")
func fine() -> int: return 1500 if cur.gem else 400
func start_rob() -> void:
	if robbing or cur.k == "sub" or game.estate.mine.has(cur.id): return
	grudge[cur.id] = {t = game.clock, w = game.law.wear_key()}; hostile = false
	robbing = true; game.law.shame(3)
	for q in game.people.list:
		if not q.inside: continue
		if q.kind == "ped": q.hands = 1e9; q.stop = 1e9; q.sit = 0.0; q.way = []; game.folk.feel(q, -2, "rob"); game.law.say(q, Law.SCARED[randi() % 4])
		if q.guardian: q.wait = false; q.cool = .8

func threat(p: People.Person) -> void:
	if cur and game.estate.mine.has(cur.id): game.law.say(p, "사, 사장님? 놀랐잖아요!"); return
	if game.fight.weapon == "fist" and game.law.level() < 2: game.law.say(p, "장난치지 마세요, 손님."); return
	if not robbing: start_rob(); p.hands = 1e9; mood = 1; game.law.say(p, "사, 살려 주세요!"); game.hud.toast("계산대 앞에서 돈을 챙기세요"); return
	mood = 1; game.folk.feel(p, -1, "rob")
	if cash_p >= 1 and not code: code = true; game.law.say(p, "금고 번호는 %04d이에요!" % (randi() % 10000)); game.hud.toast("뒷방 금고를 바로 열 수 있어요")
	else: game.law.say(p, "빨리 할게요!")

func ring() -> void: alarm = 0; game.law.learn(cam_ok); game.law.add(maxf(2.0 if not (cur and cur.gem) else 3.0, game.heat) - game.heat); game.law.post("rob"); game.last_seen = Vector2(game.px, game.pz)

## 진열장이나 CCTV를 때리거나 쏘았을 때
func smash(x: float, z: float, reach := 1.5, cam := false) -> void:
	if not cur: return
	var at := Vector2(x, z)
	if cam_ok and at.distance_to(cur.cam) < (reach if not cam else 9.0): cam_ok = false; Sfx.play("bump", .9, 1.4); game.hud.toast("CCTV를 부쉈어요"); for q in 5: game.puff(Vector3(cur.cam.x, FLOOR + 2.5, cur.cam.y), Vector3(randf() - .5, randf() * .3, randf() - .5) * 4, .1, 0, .3, Color(3, 2, .8))
	if not cur.gem or cam: return
	for i in cur.cases.size():
		if i in cur.broken or at.distance_to(cur.cases[i]) > reach: continue
		cur.broken.append(i); start_rob(); var n := randi_range(120, 260); took += n; game.cash += n; Sfx.play("glass"); Sfx.play("coin", .6); game.hud.toast("보석을 챙겼어요  +$%s" % game.hud.won(n)); if alarm < 0 and not wire: alarm = 9
		for q in 9: game.puff(Vector3(cur.cases[i].x, FLOOR + 1.1, cur.cases[i].y), Vector3(randf() - .5, randf(), randf() - .5) * 4, .07, 0, .4, Color(1.6, 2, 2.4))
		return

func can() -> String: # 지금 자리에서 할 수 있는 일
	if not cur or game.state != "play": return ""
	var at := Vector2(game.px, game.pz)
	if at.distance_to(cur.door) < 1.5: return "exit"
	if cur.k == "sub": return game.metro.can()
	for k in cur.acts: if at.distance_to(cur.acts[k]) < 1.3 and not robbing: return k
	if at.distance_to(cur.till) < 1.5 and Furnish.has_back(cur.k): return "till" if robbing and cash_p < 1 else (("repay" if hostile else "buy") if not robbing and clerk and not clerk.ko else "")
	if game.estate.mine.has(cur.id): return ""
	if at.distance_to(cur.safe) < 1.5 and safe_p < 1: return "safe"
	if at.distance_to(cur.box) < 1.4 and not wire and alarm < 0: return "wire"
	return ""
const LABEL := {exit = "나가기", till = "돈 챙기기", buy = "사기", repay = "사과하고 물어내기", safe = "금고 열기", wire = "경보 끊기", bed = "자기", closet = "옷장", garage = "차고", heal = "치료받기 $60", fine = "벌금 내기 $300", up = "밖으로 나가기"}

func use() -> void:
	match can():
		"exit", "up": leave()
		"buy": game.folk.meet(clerk); game.folk.feel(clerk, .4, "buy"); game.shops.open({id = cur.id, k = "food" if cur.k == "mart" else cur.k, name = cur.name, at = Vector2(game.px, game.pz), out = cur.axis, y = FLOOR, node = cur.node})
		"repay":
			if game.cash < fine(): game.hud.toast("$%s가 있어야 해요" % game.hud.won(fine())); return
			game.cash -= fine(); grudge.erase(cur.id); hostile = false; alarm = -1; game.folk.feel(clerk, 4.0, "sorry"); game.folk.deed(cur.at, "sorry", 6.0); Sfx.play("coin"); game.law.say(clerk, "…좋아요. 이번 한 번만 넘어갈게요."); game.hud.toast("$%s를 물어냈어요. 다시 물건을 살 수 있어요" % game.hud.won(fine())); game.save()
		"bed", "closet": game.shops.open({id = cur.id, k = "home", name = cur.name, at = Vector2(game.px, game.pz), out = cur.axis, y = FLOOR, node = cur.node}); if can() == "closet": game.shops.set_tab("top")
		"garage": var h = cur; leave(); game.shops.open(h); game.shops.set_tab("garage")
		"heal":
			if game.health >= game.shops.max_hp - 1: game.hud.toast("다친 데가 없어요")
			elif game.cash < 60: game.hud.toast("돈이 모자라요")
			else: game.cash -= 60; game.health = game.shops.max_hp; Sfx.play("coin"); game.hud.toast("치료를 받았어요. 체력이 가득 찼어요")
		"fine":
			if game.law.known.is_empty() and game.law.rep < 1: game.hud.toast("낼 벌금이 없어요")
			elif game.cash < 300: game.hud.toast("돈이 모자라요")
			else: game.cash -= 300; game.law.known = {}; game.law.shame(-15); Sfx.play("coin"); game.hud.toast("벌금을 냈어요. 경찰 기록이 지워졌어요")
		"": pass
		var a:
			act = a
			if a == "safe": start_rob()

func tick(dt: float) -> void:
	if not cur: return
	if cur.k == "sub": game.metro.tick(dt); return
	_flow(dt)
	inside_t += dt; var c := can(); mood = maxf(0, mood - dt * (.07 if game.me.aim else .16))
	if clerk and not clerk.ko and robbing and mood <= 0 and alarm < 0 and not wire: alarm = 5; game.law.say(clerk, "(책상 밑 단추를 눌렀다)"); game.hud.toast("점원이 경보를 눌렀어요! 5초 뒤 신고돼요")
	if alarm > 0:
		alarm -= dt
		if alarm <= 0: ring(); game.hud.toast("경보가 울렸어요!")
	if act != "" and act != c: act = ""; act_p = 0
	match act:
		"till":
			cash_p = minf(1, cash_p + dt / (3.2 if clerk and not clerk.ko else 4.5)); act_p = cash_p
			if cash_p >= 1: _loot(randi_range(60, 130) if not cur.gem else randi_range(120, 220), "계산대"); act = ""
		"safe":
			safe_p = minf(1, safe_p + dt / (2.0 if code else 11.0)); act_p = safe_p
			if safe_p >= 1: _loot(randi_range(220, 420) * (2 if cur.gem else 1), "금고"); act = ""
		"wire":
			act_p += dt / 3.0
			if act_p >= 1: wire = true; act = ""; act_p = 0; Sfx.play("ping"); game.hud.toast("경보를 끊었어요")
	if game.stars > 0: # 오래 있으면 경찰이 들어온다
		raid += dt
		if raid > 17 - game.stars * 2 and game.people.list.filter(func(q): return q.kind == "cop" and q.inside).size() < mini(3, game.stars): raid = 6; var q := _person("cop", w(cur, randf_range(-.6, .6), .4), game.me.yaw + PI); q.car = null; Sfx.play("shopdoor", .8)

func _loot(n: int, s: String) -> void: took += n; game.cash += n; Sfx.play("coin"); game.hud.toast("%s에서 $%s 챙겼어요" % [s, game.hud.won(n)])
