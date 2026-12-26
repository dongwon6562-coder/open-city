class_name Figure
## 사람의 겉모습 창고: 구운 그물(assets/people), 뼈대 치수, 옷차림 고르기. 굽는 도구는 tools/people

class Rig:
	var hip := .95; var ank := .08; var waist: Vector3; var chest: Vector3; var neck: Vector3; var head: Vector3; var inv: Array[Transform3D] = []
	var legat: Array[Vector3] = []; var l1: Array[float] = []; var l2: Array[float] = []; var toe: Array[Vector3] = []; var clav: Array[Vector3] = []; var arm: Array[Vector3] = []; var up: Array[float] = []; var fore: Array[float] = []; var k1: Array[Vector3] = []; var k2: Array[Vector3] = []; var kax: Array[Vector3] = []; var eye: Array[Vector3] = []
	var gear: Vector3; var hat: Vector3 ## 몸통과 머리에 붙는 소품의 자리

const N := 27
static var least := 0 ## 가장 고운 단계 제한 (0 = 제한 없음). 느린 기기에서 올린다
static var info := {}
static var rigs := {}
static var _mesh := {}
static var mats := {}

static func boot() -> void:
	if not info.is_empty(): return
	info = JSON.parse_string(FileAccess.get_file_as_string("res://assets/people/people.json")); var v3 := func(a) -> Vector3: return Vector3(a[0], a[1], a[2])
	for s in ["m", "f"]:
		var j: Dictionary = info.rigs[s].R; var r := Rig.new(); rigs[s] = r; r.hip = j.hip; r.ank = j.ank; r.waist = v3.call(j.waist); r.chest = v3.call(j.chest); r.neck = v3.call(j.neck); r.head = v3.call(j.head)
		for q in ["0", "1"]:
			r.legat.append(v3.call(j["hip" + q])); r.l1.append(j["knee" + q]); r.l2.append(j["shin" + q]); r.toe.append(v3.call(j["toe" + q])); r.clav.append(v3.call(j["clav" + q])); r.arm.append(v3.call(j["arm" + q])); r.up.append(j["upper" + q]); r.fore.append(j["fore" + q]); r.k1.append(v3.call(j["k1" + q])); r.k2.append(v3.call(j["k2" + q])); r.kax.append(v3.call(j["kax" + q])); r.eye.append(v3.call(j["eye" + q]))
		for b in info.rigs[s].B: r.inv.append(Transform3D(Basis(Vector3(b[0][0], b[1][0], b[2][0]), Vector3(b[0][1], b[1][1], b[2][1]), Vector3(b[0][2], b[1][2], b[2][2])), Vector3(b[0][3], b[1][3], b[2][3])).affine_inverse())
		var sh: Vector3 = r.clav[0] + r.arm[0]; r.gear = Vector3(0, sh.y - .42, sh.z + .004); r.hat = (r.eye[0] + r.eye[1]) * .5 - Vector3(0, .14, .078)
	for lod in 3:
		for k: String in ResourceLoader.list_directory("res://assets/people"): if k.ends_with("_%d.res" % lod): _wait.append(k.trim_suffix(".res"))
	var t := {}; for k in ["face", "skin", "cloth", "hair"]: t[k] = load("res://assets/people/%s.webp" % k)
	for e in [["a", "person"], ["f", "face"], ["b", "brow"], ["h", "hair"]]:
		var m := ShaderMaterial.new(); m.shader = load("res://scripts/%s.gdshader" % e[1]); mats[e[0]] = m
		for k in t: if e[0] in {face = "af", skin = "af", cloth = "af", hair = "bh"}[k]: m.set_shader_parameter(k + "_t", t[k])

## 그물을 뒤에서 미리 읽는다: 처음 보는 얼굴과 옷 때문에 화면이 멈칫하지 않게
static var _wait: Array[String] = []; static var _asked := ""
static func pump() -> void:
	if _asked == "":
		if _wait.is_empty(): return
		_asked = _wait.pop_back(); if _mesh.has(_asked): _asked = ""; return
		ResourceLoader.load_threaded_request("res://assets/people/%s.res" % _asked); return
	if ResourceLoader.load_threaded_get_status("res://assets/people/%s.res" % _asked) == ResourceLoader.THREAD_LOAD_IN_PROGRESS: return
	var i := _asked.rfind("_"); mesh(_asked.substr(0, i), int(_asked.substr(i + 1))); _asked = ""

static func mesh(name: String, lod: int) -> ArrayMesh:
	var k := name + "_" + str(lod)
	if not _mesh.has(k):
		var p := "res://assets/people/%s.res" % k; var m: ArrayMesh = load(p) if ResourceLoader.exists(p) else mesh(name, lod - 1); _mesh[k] = m
		if name.begins_with("face"):
			m.surface_set_material(0, mats.f)
			if m.get_surface_count() > 1: m.surface_set_material(1, mats.b)
		else: m.surface_set_material(0, mats.h if "_hair_" in name else mats.a)
	return _mesh[k]

const MEN := ["m0", "m1", "m2", "m3", "m4", "m5", "m6", "m7", "m8", "m9"]
const WOMEN := ["f0", "f1", "f2", "f3", "f4", "f5", "f6", "f7", "f8"]
const HAIR := {hair = ["short02", "short01"], part = ["side", "short04"], buzz = [""], curl = ["afro"], hairl = ["long01", "waves", "pony", "braid", "curlbob"], bob = ["curlbob", "bangs", "blunt"], bun = ["bun"]}

## 피부색(밝기 단계)과 나이에 맞는 얼굴. 같은 사람은 늘 같은 얼굴
static func face(p) -> String:
	if p.face != "": return p.face
	if p.kind == "player": return "hero"
	var tone := 1 if p.skin.v > .85 else 2 if p.skin.v > .76 else 3 if p.skin.v > .6 else 4; var best := []; var bd := 99.0
	for k in WOMEN if p.long else MEN:
		var f: Dictionary = info.faces[k]; var d := absf(f.tone - tone) + (4.0 if (f.old > .6) != p.old else 0.0); if p.kind in ["cop", "foe", "thief"] and f.old > .6: d += 9
		if d < bd - .01: bd = d; best = [k]
		elif d < bd + .01: best.append(k)
	return best[int(p.seed * 997) % best.size()]

## [얼굴, 윗옷, 아래옷, 머리카락]
static func look(p) -> Array:
	var s := "f" if p.long else "m"; var r: float = p.seed; var a := ""; var b := ""
	if s == "m":
		a = "suit" if p.job == "suit" else "work" if p.job == "hard" else "shirt" if p.kind == "cop" else "jacket" if p.jacket else ("tee" if r < .55 else "polo") if p.bare else "hood" if p.kit else "long" if r < .4 else "shirt" if r < .72 else "knit"
		b = "suit" if p.job == "suit" else "work" if p.job == "hard" else "wool" if p.kind == "cop" else "shorts" if p.cut.z > 0 else "jeans" if p.kit or fmod(r * 7, 1) < .5 else "wool" if fmod(r * 7, 1) < .75 else "boots"
	else:
		a = "fsuit" if p.jacket else ("cami" if r < .25 and not p.old else "ftee") if p.bare else "blouse" if p.job == "suit" or r < .45 else "knit" if r < .8 else "ftee"
		b = ("pencil" if p.job == "suit" or p.jacket or r < .45 else "long") if p.cut.w > 0 else "fshorts" if p.cut.z > 0 and not p.jacket else "fsuit" if a == "fsuit" else "fjeans" if fmod(r * 7, 1) < .65 else "wool"
	if p.wear[0] != "": a = p.wear[0] # 날씨와 동네에 맞춰 고른 옷 (closet.gd)
	if p.wear[1] != "": b = p.wear[1]
	var h: String = p.style
	if p.cap or p.hat != "": h = "bob" if h == "bob" and p.long else "hairl" if p.long else "buzz"
	var hs: Array = HAIR.get(h, [""]); var hn: String = hs[int(r * 313) % hs.size()]
	if (p.cap or p.hat != "") and p.long: hn = "pony" if h == "hairl" else "blunt"
	if p.kind == "player" and h == "hair": hn = "short01"
	if p.mane != "": hn = p.mane
	return ["face_" + face(p), s + "_top_" + a, s + "_bot_" + b, s + "_hair_" + hn if hn != "" else ""]

## 오토바이나 배에 탄 몸: [골반, 가슴, 허리]. q = cars.json의 자리(seat, lean)
static func seat_pose(q: Dictionary, R: Rig) -> Array:
	var a: float = q.lean; var H := Transform3D(Basis(Vector3.RIGHT, a * .55 - .08), Vector3(q.seat[0], q.seat[1] + (.085 if not q.has("wheels") and not q.has("up") and not q.has("horse") else 0.0), q.seat[2]))
	var t2 := Transform3D(Basis(Vector3.RIGHT, a), H * R.waist); var wt := Transform3D(Basis(Vector3.RIGHT, a * .8), t2.origin); t2.origin = wt * R.chest; return [H, t2, wt]
## 두 마디 팔을 손 자리로 뻗는다: [위팔, 아래팔]
static func reach(sh: Vector3, g: Vector3, pole0: Vector3, L1: float, L2: float) -> Array:
	var d := g - sh; var D := minf(d.length(), L1 + L2 - .004); d = d.normalized(); var pole := (pole0 - d * pole0.dot(d)).normalized(); var ca := clampf((L1 * L1 + D * D - L2 * L2) / (2 * L1 * D), -1, 1); var el := sh + d * L1 * ca + pole * L1 * sqrt(maxf(0, 1 - ca * ca)); var ax := d.cross(pole)
	return [limb(sh, el, ax), limb(el, sh + d * D, ax)]
static func limb(a: Vector3, b: Vector3, ax: Vector3) -> Transform3D:
	var y := (a - b).normalized(); var x := (ax - y * ax.dot(y)).normalized(); if x.x < 0: x = -x
	return Transform3D(Basis(x, y, x.cross(y)), a)

## 오토바이 헬멧
static func helmet(g: Geo, c: Color) -> void:
	g.body([[-.012, .078, .104, 0, .034], [.02, .108, .140, 0, .024], [.075, .121, .148, 0, .012], [.13, .126, .146, 0, .004], [.19, .127, .148], [.24, .112, .132], [.285, .070, .084], [.302, .02, .024]], c, 2.15, 20); g.body([[.105, .104, .05, 0, .102], [.145, .112, .056, 0, .104], [.19, .106, .052, 0, .104]], Color("#0a0d12"), 2.6, 16)
