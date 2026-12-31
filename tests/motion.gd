extends SceneTree
## 움직임을 필름처럼 여러 장으로 찍는다: godot --path . -s tests/motion.gd -- 폴더 장면,장면… (fall, car, faint, rise, hit, gun, long, load, cloth, mount, horse, react 총소리에 놀람, bump 부딪힘, gaits 걸음새)
class Fake extends Node3D:
	var me = null; var peek := 0.0; var cam: Camera3D; var stars := 0; var px := 0.0; var pz := 9.0; var ped_max := 0; var animals; var saddle; var cam_pos := Vector3.ZERO; var quality := 2; var car = null; var state := "play"; var mv := Vector2.ZERO; var board = null; var cam_free := 0.0; var fight = {lock = null}; var opt = {cabin = false}; var hud = self
	func toast(_s: String) -> void: pass
	var law := self; var folk = null; var people = null
	func say(p, t: String) -> void: p.say = t; p.say_t = 1.5
const D := 1.0 / 60
var g: Fake; var pp; var y0 := 0.0
func _initialize() -> void: run.call_deferred()
func run() -> void:
	var a := OS.get_cmdline_user_args(); g = Fake.new(); root.add_child(g); pp = load("res://scripts/people.gd").new(); g.add_child(pp); pp.setup(g); pp.step = D
	var e := WorldEnvironment.new(); e.environment = Environment.new(); e.environment.background_mode = Environment.BG_COLOR; e.environment.background_color = Color("#9db4c8"); e.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR; e.environment.ambient_light_color = Color("#aebccb"); e.environment.ambient_light_energy = .8; e.environment.tonemap_mode = Environment.TONE_MAPPER_ACES; g.add_child(e)
	var l := DirectionalLight3D.new(); l.rotation = Vector3(-.75, .6, 0); l.light_energy = 1.05; l.shadow_enabled = true; l.directional_shadow_max_distance = 14; g.add_child(l)
	var f := MeshInstance3D.new(); f.mesh = PlaneMesh.new(); f.mesh.size = Vector2(40, 40); g.add_child(f); y0 = root.get_node("City").ground(0, 0); f.position.y = y0
	g.cam = Camera3D.new(); g.add_child(g.cam); g.cam.fov = 15.5; var Fi = load("res://scripts/figure.gd"); while not Fi._wait.is_empty() or Fi._asked != "": Fi.pump(); OS.delay_msec(1)
	for w in a[1].split(","):
		if w in ["mount", "horse"]: await horse(w, a[0])
		elif w in ["react", "bump", "gaits"]: await react(w, a[0])
		else: await film(w, a[0])
	quit()
func film(w: String, out: String) -> void:
	pp.list.clear(); seed(5); var n := 4; var ps := []
	for k in n:
		var p = pp.make("player" if k == 0 else "ped", 0, 0); p.x = (k - 1.5) * 1.75; p.z = 0; p.y = y0; p.base = y0; p.inside = true; p.speed = 0; p.yaw = [PI / 2, .6, PI / 2, PI][k] if w not in ["gun", "long", "load"] else [PI / 2, .4, -PI / 2, 2.6][k]; p.yaw0 = p.yaw; ps.append(p); p.phase0 = k; p.seed = .2 + k * .2
	var marks := [0, 5, 12, 20, 30, 45, 80, 130] if w in ["fall", "car", "faint"] else [0, 8, 18, 28, 38, 48, 58, 75] if w == "rise" else [0, 3, 6, 10, 15, 22, 30, 45] if w == "hit" else [0, 4, 8, 14, 20, 26, 34, 44]
	var sheet := Image.create(1400, 200 * marks.size(), false, Image.FORMAT_RGB8); var row := 0; g.cam.position = Vector3(0, y0 + 2.4, 11); g.cam.look_at(Vector3(0, y0 + .85, 0))
	for q in 20: pp.draw()
	if w == "rise": for k in n: pp.knock(ps[k], [3.0, -5.0, -3.0, 6.0][k], [0.0, 2.0, 1.0, 0.0][k], .9); ps[k].down = 9
	if w == "rise": for q in 170: for p in ps: p.down -= D; pp._fallen(p, D)
	if w == "rise": pp.draw(); for p in ps: p.down = 1.14
	for t in 140:
		if t == 1:
			for k in n:
				match w:
					"fall": pp.knock(ps[k], [-6.0, -5.0, 6.0, 1.0][k], [0.0, 2.0, 1.0, -6.0][k], .9)
					"car": pp.knock(ps[k], [11.0, -9.0, 14.0, 8.0][k] , [0.0, 2.0, 0.0, -6.0][k], 1.0, true)
					"faint": ps[k].ko = true; pp.knock(ps[k], [-2.5, 1.0, 3.0, 0.5][k], [0.0, -2.0, 1.0, -2.0][k], .9)
					"hit": pp.jar(ps[k], [Vector2(-1, 0), Vector2(-1, 0), Vector2(1, 0), Vector2(0, 1)][k], [5.0, 8.0, 7.0, 9.0][k], [-1.0, 1.0, .5, 1.2][k]); ps[k].stag = .42
		for k in n:
			var p = ps[k]
			if w == "cloth": p.speed = 1.5 if t < 25 else 5.5; p.yaw = PI / 2; pp.pace(p, p.speed, D); if t == 0: p.long = k > 0; p.jacket = k in [0, 3]; p.cut.w = 1.0 if k in [1, 2] else 0.0; p.cut.z = .62 if k in [1, 2] else 0.0; p.seed = [.2, .7, .3, .5][k]; p.kit = false; if k == 0: p.kind = "ped"
			if w in ["gun", "long", "load"]:
				p.weapon = "pistol" if w == "gun" or w == "load" and k < 2 else "shotgun"; p.aim = t > 0 and w != "load" or w == "load" and k in [0, 2]; p.stance = 1.0; p.kick = maxf(0, p.kick - D * 6); if t == 20 and w != "load": p.kick = 1; p.joltv.x -= 1.5 if w == "gun" else 3.0
				if w == "load": p.rel = t / 48.0 if t < 48 else -1.0
			p.stag = maxf(0, p.stag - D)
			if p.rag: p.down -= D; pp._fallen(p, D)
			if p.rag and p.down <= 0: p.rag = null; p.rise = 0
		pp.draw()
		if t in marks: await process_frame; await RenderingServer.frame_post_draw; var im := root.get_texture().get_image(); im.convert(Image.FORMAT_RGB8); sheet.blit_rect(im, Rect2i(0, 60, 1400, 200), Vector2i(0, row * 200)); row += 1
		if row == marks.size(): break
	sheet.save_png("%s/m_%s.png" % [out, w])

var a_big := OS.get_environment("BIG").to_int()
func horse(w: String, out: String) -> void: ## 말에 오르는 모습(mount), 걷기와 달리기(horse): 옆과 뒤에서
	pp.list.clear(); root.get_node("Sfx").enabled = false; var A = load("res://scripts/animals.gd").new(); g.animals = A; g.add_child(A); A.setup(g); var S = load("res://scripts/saddle.gd").new(); g.saddle = S; g.add_child(S); S.setup(g)
	g.me = pp.make("player", 1.0, 0); g.me.inside = false; g.me.y = y0; g.me.base = y0; var r := RandomNumberGenerator.new(); r.seed = 3; var b = A.make(1, 0, 0, r); b.herd = {}; b.yaw = 0; b.y = y0; b.graze = 0; b.pal = 9; b.size = 1; S.mount(b)
	var sheet := Image.create(1400, 1240, false, Image.FORMAT_RGB8); g.cam.fov = 24.0 if a_big == 0 else 11.0
	for k in 8:
		var a: float = 1.95 if w == "mount" or k % 2 == 0 else 3.6; g.cam.position = Vector3(sin(a) * 9, y0 + 2.2, cos(a) * 9); g.cam.look_at(Vector3(0, y0 + 1.3, 0)); g.cam_pos = g.cam.position
		if w == "mount": S.t = [.06, .18, .3, .42, .54, .66, .8, 1.0][k]
		else: S.t = 1.0; var i := k / 2; b.sp = [1.7, 4.4, 13.0, 13.0][i]; b.amp = [.33, .45, .72, .72][i]; b.ph = [.1, .3, .15, .65][i]; S._lean = b.sp / 13.0
		for q in 6: g.me.ride = {}; S.pose(); pp.draw()
		for q in 2: await process_frame
		await RenderingServer.frame_post_draw; var im := root.get_texture().get_image(); im.convert(Image.FORMAT_RGB8); sheet.blit_rect(im, Rect2i(525, 0, 350, 310), Vector2i(k % 4 * 350, k / 4 * 310))
	sheet.crop(1400, 620); sheet.save_png("%s/m_%s.png" % [out, w])

## 사람마다 다른 반응과 걸음새: 왼쪽부터 정해 둔 차례로
func react(w: String, out: String) -> void:
	pp.list.clear(); seed(9); root.get_node("Sfx").enabled = false; g.people = pp; var Re = load("res://scripts/react.gd"); var K: Array = {react = ["run", "duck", "freeze", "back", "look", "look"], bump = ["mad", "mad", "sorry", "wob", "shrug", "sorry"], gaits = ["old", "sad", "angry", "happy", "calm", "flee"]}[w]; var ps := []; g.px = 0; g.pz = 14
	for k in 6:
		var p = pp.make("ped", (k - 2.5) * 1.25, 0); p.y = y0; p.base = y0; p.inside = true; p.speed = 0; p.yaw = [.5, -.4, .9, .2, 2.6, -1.8][k] if w != "gaits" else PI / 2; p.yaw0 = p.yaw; p.phase0 = k; p.seed = [.12, .27, .41, .33, .75, .3][k]; p.cheer = 0.0; p.carry = ""; pp.list.append(p); ps.append(p)
		if w == "react": p.flee = 5.0; p.fright = {k = K[k], t = 2.0, d = .08, x = 0.0, z = 14.0, on = false, s = [0, 0, 0, 0, .2, .9][k]}
		elif w == "bump": p.stop = 2.0; p.old = K[k] == "wob"; p.fright = {k = K[k], t = 1.6, d = 0.0, on = false, s = .2 if k == 0 else .8}; pp.jar(p, Vector2(0, -1), 1.6, .5)
		else: p.old = k == 0; p.cheer = [0, -.3, 0, .5, 0, 0][k]; p.feel = ["", "sad", "angry", "smile", "", ""][k]; p.feel_t = 99; p.flee = 9.0 if k == 5 else 0.0
	var marks := [0, 8, 16, 26, 40, 60, 90, 120]; var sheet := Image.create(1400, 260 * marks.size(), false, Image.FORMAT_RGB8); var row := 0; g.cam.position = Vector3(0, y0 + 2.0, 11.5); g.cam.look_at(Vector3(0, y0 + .95, 0)); g.cam.fov = 14.5
	for q in 20: pp.draw()
	for t in 121:
		for k in 6:
			var p = ps[k]; p.feel_t -= D; p.say_t -= D; if p.feel_t <= 0: p.feel = ""
			if w == "gaits": var sp: float = [1.0, 1.15, 1.7, 1.5, 1.4, 4.4][k]; p.speed = sp; pp.pace(p, sp, D)
			elif p.fright: Re.drive(p, D, pp)
			else: p.speed = 0; p.duck = move_toward(p.duck, 0, D * 2.2)
		pp.draw()
		if t in marks: await process_frame; await RenderingServer.frame_post_draw; var im := root.get_texture().get_image(); im.convert(Image.FORMAT_RGB8); sheet.blit_rect(im, Rect2i(0, 30, 1400, 260), Vector2i(0, row * 260)); row += 1
	sheet.save_png("%s/m_%s.png" % [out, w])
