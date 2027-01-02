extends SceneTree
## 도시 없이 사람만 빨리 찍는다: godot --path . -s tests/people.gd -- 폴더 장면,장면… [씨앗] (heads, close, walk, run, fight, idle)
class Fake extends Node3D:
	var me = null; var peek := 0.0; var cam: Camera3D; var stars := 0; var px := 0.0; var pz := 9.0; var ped_max := 0; var people; var car = null; var street = null
func _initialize() -> void: run.call_deferred()
func run() -> void:
	var a := OS.get_cmdline_user_args(); var g := Fake.new(); root.add_child(g); var pp = load("res://scripts/people.gd").new(); g.add_child(pp); pp.setup(g)
	var e := WorldEnvironment.new(); e.environment = Environment.new(); e.environment.background_mode = Environment.BG_COLOR; e.environment.background_color = Color("#9db4c8"); e.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR; e.environment.ambient_light_color = Color("#a9bccf"); e.environment.ambient_light_energy = .55; e.environment.tonemap_mode = Environment.TONE_MAPPER_ACES; g.add_child(e)
	var l := DirectionalLight3D.new(); l.rotation = Vector3(-.75, .6, 0); l.light_energy = 1.05; l.light_color = Color("#fff0dc"); l.shadow_enabled = true; l.directional_shadow_max_distance = 12; g.add_child(l)
	var f := MeshInstance3D.new(); f.mesh = PlaneMesh.new(); f.mesh.size = Vector2(40, 40); g.add_child(f); f.position.y = root.get_node("City").ground(0, 0); var y0 := f.position.y
	g.cam = Camera3D.new(); g.add_child(g.cam)
	for w in a[1].split(","): await shot(w, a, g, pp, y0)
	quit()
func shot(w: String, a: PackedStringArray, g: Fake, pp, y0: float) -> void:
	if w.begins_with("chat"): await chat(w, a, g, pp, y0); return
	if w.begins_with("grime"): await grime(w, a, g, pp, y0); return
	if w.begins_with("hab"): await hab(w, a, g, pp, y0); return
	if w in ["steps", "stand"]: await steps(w, a, g, pp, y0); return
	pp.list.clear(); seed(int(a[2]) if a.size() > 2 else 7); var n := 8; var gap := .95
	if w in ["heads", "close"]: n = 6 if w == "heads" else 3; gap = .42 if w == "heads" else .36
	if w in ["full", "jobs", "props", "props2", "wm", "wm2", "wf", "wf2"] or (w as String).begins_with("st_"): n = 6; gap = .72
	var moods := {moods = ["calm", "smile", "laugh", "angry", "yell", "sad"], moods2 = ["fear", "shock", "pain", "doubt", "talk", "out"]}
	var cast: Array = {moods = ["m0", "f0", "m5", "m9", "m3", "f4"], moods2 = ["f1", "m1", "m4", "f5", "f2", "m7"], men = ["hero", "m0", "m1", "m2", "m3", "m4"], men2 = ["m5", "m6", "m7", "m8", "m9", "hero"], women = ["f0", "f1", "f2", "f3", "f4", "f8"], women2 = ["f5", "f6", "f7", "f0", "f1", "f2"]}.get(w, []); var manes := {hm = ["short01", "short02", "side", "short04", "afro", "short01"], hf = ["bangs", "blunt", "long01", "pony", "braid", "bun"], hf2 = ["waves", "curlbob", "afro", "bun", "blunt", "waves"]}; if manes.has(w): cast = ["hero", "m0", "m2", "m9", "m3", "m5"] if w == "hm" else ["f0", "f1", "f2", "f4", "f8", "f3"]
	if cast.size(): n = 6; gap = .3 if not moods.has(w) else .235
	if w in ["hero", "herow"]: n = 5; gap = .62
	for k in n:
		var p = pp.make("player" if k == 0 or w in ["hero", "herow"] else "ped", (k - (n - 1) * .5) * gap, 0); p.y = y0; p.yaw = 0; p.speed = 0; p.yaw0 = 0; p.phase = TAU * k / n
		if cast.size():
			if moods.has(w): p.feel = moods[w][k]; if p.feel == "talk": p.feel = ""; p.say_t = 9
			p.kind = "npc"; p.long = cast[k][0] == "f"; p.face = cast[k]; p.kit = false; if manes.has(w): p.mane = manes[w][k]
			p.size = 1.0 if not p.long else 1.07; p.y = y0 - p.size * 1.7 + 1.7 if moods.has(w) else y0; p.bare = true; p.jacket = false; p.style = "buzz" if moods.has(w) and not p.long else p.style; p.old = k == 3 and w == "men2" or k == 2 and w == "women2"; p.yaw = [.25, -.3][k % 2]; p.cheer = .1; p.hair = Color("#2a201b") if k != 1 else Color("#6b4a30"); if p.old: p.hair = Color("#b9b6b0")
		match w:
			"heads", "close": p.yaw = [.0, .35, -.3, .2, -.15, .5][k]; p.y = y0 - p.size * 1.7 + 1.7; p.hello = 1.0 if k == 1 and w == "heads" else 0.0; p.cheer = 1.0 if k == 1 else p.cheer; p.flee = 2.0 if k == 2 else 0.0; p.stance = 2.0 if k == 3 else 0.0; p.say_t = 2.0 if k == 4 else 0.0; p.kit = false
			"full", "jobs": p.yaw = [.25, -.35, .1, -.2, .4, -.1][k]; if w == "jobs": pp.dress(p, load("res://scripts/folk.gd").Soul.new() if false else _soul(k))
			"hero", "herow": p.kind = "player"; p.size = 1.0; p.yaw = [PI, PI - .7, PI / 2, .5, -.1][k]; p.speed = 1.5 if w == "herow" else 0.0; p.phase = 1.1 + k
			"walk": p.speed = 1.4; p.yaw = PI / 2
			"run": p.speed = 5.2; p.yaw = PI / 2
			"idle": p.yaw = .3 * (k - 4); p.say_t = 2.0 if k in [2, 3] else 0.0; p.hands = 2.0 if k == 5 else 0.0; if k == 7: p.kind = "cop"; p.cap = true
			"props", "props2": # 모자, 안경, 우산, 전화, 앉기, 쓰러짐
				p.kind = "ped" if k else "player"; p.size = 1.0; p.long = k % 2 == 1; p.yaw = [.3, -.4, .5, -.3, .4, .2][k] + (PI if w == "props2" else 0.0)
				match k:
					0: p.hat = "ball"; p.hatc = Color("#8c2f28")
					1: p.hat = "beanie"; p.hatc = Color("#33506e"); p.shades = true
					2: p.cap = true; p.shades = true; p.weapon = "shotgun"
					3: p.umb = true; p.umbc = Color("#9c3a34"); p.carry = "tote"; p.carryc = Color("#c9b48c")
					4: p.call = 5.0; p.carry = "case"; p.carryc = Color("#3a2618")
					5: p.sit = .5
			"wear": # 몸집, 무늬, 치마, 반바지, 가방
				p.kind = "ped"; p.kit = false; p.yaw = [.3, -.4, .9, PI / 2, 0, -.6, PI / 2, .5][k]; p.speed = 1.3 if k in [2, 3, 6] else 0.0; p.phase = k * 1.1; p.jacket = k == 4; p.bare = k in [0, 5, 7]; p.cut = Vector4([1.2, -1, 0, 0, .8, 0, .3, .6][k], [3, 1, 0, 0, 0, 4, 2, 5][k], [0, .62, .62, .62, 0, .47, 0, .47][k], [0, 1, 1, 1, 0, 0, 0, 0][k]); p.skirt = Color(["#23262c", "#6b3a42", "#c9b48c", "#38506e"][k % 4]); p.carry = ["", "tote", "", "paper", "case", "", "case", ""][k]; p.carryc = Color(["#c9b48c", "#6b4a30"][k % 2]); if k in [1, 2, 3]: p.long = true; p.style = "hairl"
			"st_tower", "st_row", "st_beach", "st_fact", "st_rain", "st_night", "st_sub": # 동네와 날씨에 맞춘 옷
				var so = load("res://scripts/folk.gd").Soul.new(); so.fem = k % 2 == 1; so.old = k == 5; so.job = ["회계사", "비서", "교사", "사진가", "용접공", "교사", "교사", "교사"][k]; p.kind = "ped"; p.kit = false; pp.dress(p, so); p.kind = "ped"; load("res://scripts/closet.gd").dress(p, {st_rain = "mid", st_night = "mid"}.get(w, (w as String).substr(3)), 1.0 if w == "st_rain" else 0.0, 22.0 if w == "st_night" else 13.0); p.yaw = randf_range(-.6, .6); p.carry = ""; p.speed = 0
			"wm", "wm2", "wf", "wf2": # 새 옷
				var W: Array = {wm = [["coat", "wool"], ["rain", "rboot"], ["hoodp", "jeans"], ["denim", "denim"], ["dsuit", "suit3"], ["jacket", "rboot"]], wf = [["coat", "fjeans"], ["rain", "rboot"], ["hoodp", "legg"], ["shift", "bare"], ["sun", "bare2"], ["flap", "bare2"]], wf2 = [["coat", "fjeans"], ["coat2", "legg"], ["coat2", "wool"], ["coat", "bare"], ["rain", "rboot"], ["rain", "fjeans"]], wm2 = [["coat", "suit"], ["coat", "jeans"], ["coat2", "wool"], ["coat2", "jeans"], ["rain", "rboot"], ["rain", "jeans"]]}[w]
				p.kind = "ped"; p.kit = false; p.long = w[1] == "f"; p.cut = Vector4(0, 0, 0, 1.0 if W[k][1] == "skater" else 0.0); p.skirt = p.legs; p.wear = W[k]; p.hat = ["fedora", "", "", "", "", ""][k] if not p.long else ["cloche", "", "", "", "", ""][k]; p.hatc = p.top.darkened(.5); p.specs = k in [2, 3]; p.carry = ""; p.yaw = [.3, -.4, .5, -.3, .4, 2.6][k]; p.speed = 1.3 if k in [1, 4] else 0.0; p.phase = 1.2
			"swing", "swing2", "reel", "reel2": # 싸움(brawl.gd)
				p.yaw = PI / 2 - .5; p.stance = 2; p.phase0 = 1.0
				if w.begins_with("swing"): var mv: String = ["hook", "body", "upper", "counter", "shove", "slash", "heave", "throw"][k]; var m: Dictionary = load("res://scripts/fight.gd").MOVES[mv]; p.atk = mv; p.ad = m.d; p.at = m.d - m.h * (1.0 if w == "swing" else .58); p.weapon = {slash = "bottle", heave = "chair", throw = "lid"}.get(mv, "fist")
				if w.begins_with("reel"): var rk: String = ["head", "side", "gut", "push", "wall", "daze", "off", "arm"][k]; p.stag = 1.0; p.stance = 0; p.reel = {k = rk, d = 1.0 + (.2 if w == "reel" else .5), s = 1.0}; if k == 7: p.stag = 0; p.dodge = .19; p.dodge_s = 1.0 if w == "reel" else 0.0
			"arms", "arms2": # 총 네 가지: 겨눈 자세와 내린 자세
				p.yaw = PI / 2 - .35; p.weapon = ["pistol", "smg", "shotgun", "rifle"][k % 4]; p.aim = k < 4; p.stance = 1 if p.aim else 0; if w == "arms2": p.kick = .8 if k < 4 else 0.0; p.rel = .5 if k >= 4 else -1.0
			"shots", "shots2": # 총에 맞은 자세(gunplay.gd)
				p.yaw = PI / 2 - .5; p.phase0 = 1.0; var rk: String = ["chest", "chest", "armr", "arml", "knee", "gut", "", ""][k]; if rk: p.stag = 1.0; p.reel = {k = rk, d = 1.0 + (.12 if k == 0 or w == "shots2" else .4), s = 1.0}
				if k == 6: p.hands = 5.0; p.duck = .8
				if k == 7: p.lame = 5.0; p.speed = 1.4; p.phase = 1.6
			"fight":
				p.yaw = PI / 2 - .5; p.stance = 2; var mv: String = ["", "jab", "cross", "kick", "bat1", "", "", ""][k]
				if mv != "": var m: Dictionary = load("res://scripts/fight.gd").MOVES[mv]; p.atk = mv; p.ad = m.d; p.at = m.d - m.h; if mv == "bat1": p.weapon = "bat"
				if k == 5: p.guard = true
				if k == 6: p.aim = true; p.weapon = "pistol"
				if k == 7: p.stag = .35; p.stance = 0
	var C: Camera3D = g.cam
	if w in ["heads", "close"]: C.position = Vector3(0, y0 + 1.72, 1.6 if w == "close" else 3.0); C.fov = 14 if w == "close" else 24; C.look_at(Vector3(0, y0 + 1.67, 0))
	elif cast.size(): C.position = Vector3(0, y0 + 1.66, 2.6); C.fov = 13 if not moods.has(w) else 11.5; C.look_at(Vector3(0, y0 + 1.62, 0))
	elif w in ["full", "jobs", "props", "props2", "wm", "wm2", "wf", "wf2"] or (w as String).begins_with("st_"): C.position = Vector3(0, y0 + 1.2, 4.6); C.fov = 28; C.look_at(Vector3(0, y0 + .9, 0))
	else: C.position = Vector3(0, y0 + 1.3, 9); C.fov = 25; C.look_at(Vector3(0, y0 + .95, 0))
	if w in ["hero", "herow"]: C.position = Vector3(0, y0 + 1.5, 3.4); C.fov = 27; C.look_at(Vector3(0, y0 + 1.15, 0))
	if OS.has_environment("TURN"): for p in pp.list: p.yaw += deg_to_rad(float(OS.get_environment("TURN")))
	if OS.has_environment("ZOOM"): var zq := OS.get_environment("ZOOM").split_floats(","); C.position = Vector3(zq[0], y0 + zq[1], 1.3); C.fov = zq[2]; C.look_at(Vector3(zq[0], y0 + zq[1], 0)) # 자리 하나를 크게
	for q in 25:
		for p in pp.list: p.blink = 3; p.yaw0 = p.yaw
		pp.draw(); if q > 21: await process_frame
		else: OS.delay_msec(25)
	for q in 3: await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(a[0] + "/p_" + w + ".png")

## 걷다가 멈추고, 돌아서고, 다시 뛰어 나가기 / 서 있는 자세 다섯 가지
func steps(w: String, a: PackedStringArray, g: Fake, pp, y0: float) -> void:
	pp.list.clear(); seed(4); var C: Camera3D = g.cam; var L := []; pp.step = 1.0 / 30
	for k in 16: var b := MeshInstance3D.new(); b.mesh = BoxMesh.new(); b.mesh.size = Vector3(.02, .01, 6); b.position = Vector3(k * .5 - 4, y0, 0); g.add_child(b)
	for k in (1 if w == "steps" else 6):
		var p = pp.make("npc", -2.0 if w == "steps" else k * .8 - 2, 0); p.y = y0; p.long = k % 2 == 1; p.face = "f0" if p.long else "hero"; p.kit = false; p.yaw = PI / 2 if w == "steps" else [.3, -.3][k % 2]; p.yaw0 = p.yaw; p.jacket = k == 4; p.carry = ""; p.size = 1; L.append(p)
	C.fov = 25; var s := 0
	if w == "stand":
		for q in 45:
			for k in 6: L[k].still = 9; L[k].phase0 = 0; L[k].seed = (k + .5) / 97; L[k].kind = "ped"
			pp.draw()
		C.position = Vector3(0, y0 + 1.2, 7); C.look_at(Vector3(0, y0 + .95, 0)); pp.draw(); for q in 3: await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_png(a[0] + "/p_stand.png"); pp.step = -1; return
	var p = L[0]
	for q in 128:
		var t := q / 30.0; var sp := 1.4 if t < 1.6 else 0.0 if t < 3.2 else 5.2; var yw := PI / 2 if t < 2.1 else -PI / 2
		p.speed = sp; pp.pace(p, sp, 1.0 / 30); p.yaw = lerp_angle(p.yaw, yw, 9.0 / 30); p.x += sin(p.yaw) * sp / 30; p.z += cos(p.yaw) * sp / 30; pp.draw()
		if q % 4 == 0:
			C.position = Vector3(p.x, y0 + 1.0, p.z + 5.4); C.fov = 25; C.look_at(Vector3(p.x, y0 + .95, p.z)); for z in 3: await RenderingServer.frame_post_draw
			var im := root.get_texture().get_image(); var sz := im.get_size(); im = im.get_region(Rect2i(sz.x / 2 - sz.y * 3 / 10, 0, sz.y * 6 / 10, sz.y)); im.save_png(a[0] + "/s_%02d.png" % s); s += 1
	pp.step = -1

func _soul(k: int):
	var S = load("res://scripts/folk.gd"); var o = S.Soul.new(); o.fem = k % 2 == 1; o.old = k == 5; o.job = [S.SUIT[0], S.SUIT[1], S.HARD[0], "간호사", "요리사", ""][k]; return o

## 마주 서서 이야기하는 네 쌍: chat0 손짓 앞 넷, chat1 뒤 넷, chat2와 chat3은 새 외투를 입고
func chat(w: String, a: PackedStringArray, g: Fake, pp, y0: float) -> void:
	pp.list.clear(); seed(11); var K := [["open", "", "arms", "smile"], ["wide", "laugh", "rest", "laugh"], ["chop", "yell", "hips", "angry"], ["chest", "sad", "rest", "sad"], ["one", "smile", "arms", ""], ["point", "angry", "hips", "doubt"], ["close", "shock", "arms", "doubt"], ["open", "smile", "rest", "laugh"]].slice(4 * (int(w[4]) % 2), 4 * (int(w[4]) % 2) + 4); var H = load("res://scripts/chats.gd"); var S = load("res://scripts/street.gd"); pp.step = 1.0 / 30; var L := []
	for i in 4:
		var c := Vector2(i * 1.75 - 2.6, 0); var two := []
		for q in 2: var p = pp.make("ped", c.x + (.5 if q else -.5), 0); p.y = y0; p.yaw = (-PI / 2 + .45) if q else PI / 2 - .45; p.yaw0 = p.yaw; p.carry = ""; p.wear = [["coat", "rain", "coat", "hoodp"][i], "wool"] if int(w[4]) > 1 else p.wear; two.append(p); L.append([p, K[i][q * 2], K[i][q * 2 + 1], q == 0])
		two[0].mate = two[1]; two[1].mate = two[0]
	for q in 60:
		for e in L: var p = e[0]; p.say_t = 1.0 if e[3] else 0.0; p.feel = e[2]; p.duty = {k = "chat"}; S.ease_(p, H.hands(p, e[1], q / 30.0 + 1, e[3]), 1.0 / 30)
		pp.draw()
	g.cam.position = Vector3(0, y0 + 1.35, 6); g.cam.fov = 21; g.cam.look_at(Vector3(0, y0 + 1.15, 0)); pp.draw(); for q in 3: await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(a[0] + "/p_" + w + ".png"); pp.step = -1

## 잔버릇(habits.gd) 여섯씩: hab0, hab1, hab2. TURN=도
func hab(w: String, a: PackedStringArray, g: Fake, pp, y0: float) -> void:
	pp.list.clear(); seed(11); g.people = pp; var H = load("res://scripts/habits.gd").new(); H.game = g; pp.step = 1.0 / 30
	var K: Array = [[["text", 3.0], ["text", 3.0], ["call", 3.0], ["call", 2.0], ["cup", 3.0], ["cup", 5.2]], [["photo", 2.5], ["photo", 2.5], ["selfie", 2.5], ["window", 2.6], ["window", 2.6], ["watch", 1.0]], [["lace", 2.5], ["pick", 1.0], ["shout", 1.0], ["shout", 1.0], ["hair", .8], ["rub", 1.5]], [["brow", .8], ["cough", .6], ["see", 2.0], ["see", 2.0], ["see", 1.2], ["pick", 2.1]]][int(w[3])]; var L := []
	var turn := deg_to_rad(float(OS.get_environment("TURN")))
	for i in 6:
		var p = pp.make("ped", i * .85 - 2.12, 0); p.y = y0; p.kit = false; p.carry = ""; p.long = i % 2 == 1; p.face = ["m0", "f0", "m5", "f1", "m3", "f4"][i]; p.seed = [.3, .7][i % 2]; p.yaw = [.3, -.35][i % 2] + turn; p.yaw0 = p.yaw; p.hab = {}
		H.st = H; H.start(p, K[i][0]) if K[i][0] != "window" else null
		if K[i][0] == "window": p.hab = {k = "window", t = 0.0, d = 9.0, sp = 1.0, n = 0.0, say = 0.0, up = 0.0, yaw = p.yaw}
		p.hab.yaw = p.yaw; p.hab.d = maxf(p.hab.d, K[i][1] + .6); if K[i][0] == "see": p.hab.merge({up = .1, film = i == 2, gasp = i == 3, fan = i == 4}, true)
		L.append([p, K[i][1], K[i][0] in ["text", "call", "cup"]])
	for q in 170:
		for e in L: if e[0].hab.t < e[1]: H.drive(e[0], 1.0 / 30); if e[2]: e[0].speed = 1.1; e[0].phase = 1.0
		pp.draw()
	g.cam.position = Vector3(0, y0 + 1.25, 6); g.cam.fov = 21; g.cam.look_at(Vector3(0, y0 + 1.0, 0))
	if OS.has_environment("ZOOM"): var zq := OS.get_environment("ZOOM").split_floats(","); g.cam.position = Vector3(zq[0], y0 + zq[1], 2.4); g.cam.fov = zq[2]; g.cam.look_at(Vector3(zq[0], y0 + zq[1], 0))
	for q in 12: pp.draw()
	for q in 3: await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(a[0] + "/p_" + w + ".png"); pp.step = -1

## 흔적(grime.gd) 여섯씩: grime0 흙과 종류, grime1 피와 그을음. TURN=도, ZOOM=x,높이,화각
func grime(w: String, a: PackedStringArray, g: Fake, pp, y0: float) -> void:
	pp.list.clear(); seed(11); g.people = pp; var turn := deg_to_rad(float(OS.get_environment("TURN"))); pp.step = 1.0 / 30; var V := Vector4.ZERO
	var K: Array = [[[Vector4(.9, 0, 0, 0), Vector4(0, .3, 0, 0), V, V, Vector4(0, 0, 0, 1)], [Vector4(.65, 0, 0, 0), Vector4(1, 0, 0, 0), V, V, V], [Vector4(0, 0, .8, 0), Vector4(2, .3, 0, 0), V, V, V], [Vector4(.8, 0, 0, 0), Vector4(3, 0, 0, 0), V, V, V], [Vector4(.5, 0, 0, .5), Vector4(4, 0, 0, 0), V, V, V], [V, Vector4(.75, .3, 0, 0), V, V, V]],
		[[V, Vector4(0, 0, 0, .5), V, V, V], [V, V, Vector4(.07, 1.3, 1, .6), Vector4(-.1, .7, 1, .4), V], [V, Vector4(0, 0, 0, .9), Vector4(-.3, 1.33, 1, .5), V, Vector4(.5, .8, 0, 0)], [V, Vector4(0, .8, .8, 0), V, V, V], [V, Vector4(0, 0, 0, .7), Vector4(.05, 1.1, 1, .8), V, Vector4(.3, .5, 1, 0)], [V, Vector4(0, .9, 0, 0), V, V, V]]][int(w[5])]
	for i in 6:
		var p = pp.make("player" if i == 0 else "ped", i * .85 - 2.12, 0); p.y = y0; p.kit = false; p.carry = ""; p.cap = false; p.hat = ""; p.long = i % 2 == 1 and i > 0; if i: p.face = ["m0", "f0", "m5", "f1", "m3", "f4"][i]
		p.seed = [.3, .7][i % 2]; p.yaw = [.3, -.35][i % 2] + turn; p.yaw0 = p.yaw; p.soil = K[i][0]; p.stain = K[i][1]; p.gash = K[i][2]; p.gash2 = K[i][3]; p.blot = K[i][4]; p.gv = 1; if i in [1, 2]: p.top = Color("#d8d4c8")
	g.cam.position = Vector3(0, y0 + 1.25, 6); g.cam.fov = 21; g.cam.look_at(Vector3(0, y0 + 1.0, 0))
	if OS.has_environment("ZOOM"): var zq := OS.get_environment("ZOOM").split_floats(","); g.cam.position = Vector3(zq[0], y0 + zq[1], 2.4); g.cam.fov = zq[2]; g.cam.look_at(Vector3(zq[0], y0 + zq[1], 0))
	for q in 20: pp.draw()
	for q in 3: await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(a[0] + "/p_" + w + ".png"); pp.step = -1
