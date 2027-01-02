extends SceneTree
## 운전자: 구운 사람(assets/people)을 앉혀 핸들을 잡은 모습으로 굳힌다. 창 너머로만 보이므로 그림은 꼭짓점 색으로 옮긴다
## godot --headless --path . -s tools/cars/driver.gd  → assets/cars/driver_*.res (원점 = 좌석 위)
const WHO := {hero = ["face_hero", "m_top_long", "m_bot_jeans", "m_hair_short01", "#17140f", "#26303c"], a = ["face_m2", "m_top_shirt", "m_bot_wool", "m_hair_short02", "#2c2018", "#3b3a3c"], b = ["face_m4", "m_top_jacket", "m_bot_jeans", "", "#0d0b0a", "#2b3442"], c = ["face_f1", "f_top_knit", "f_bot_fjeans", "f_hair_curlbob", "#4a2f1c", "#2f3b4d"], d = ["face_f3", "f_top_blouse", "f_bot_wool", "f_hair_bun", "#0f0c0b", "#2a2a2e"]}
var img := {}
func _init() -> void:
	Figure.boot(); for k in ["face", "skin", "cloth", "hair"]: img[k] = Image.load_from_file("res://assets/people/%s.webp" % k); img[k].decompress()
	info = JSON.parse_string(FileAccess.get_file_as_string("res://assets/cars/cars.json"))
	if not OS.has_environment("RIDERS"): for n in WHO: _bake(n, WHO[n])
	var few := OS.get_environment("RIDERS").split(",", false) # 몇 명만: RIDERS=chop,prop
	for n in RIDER: if few.is_empty() or n in few or not few[0] in RIDER: _bake(n, RIDER[n], info[n])
	quit()
## 오토바이와 보트를 탄 사람. 헬멧은 오토바이만
const RIDER := {chop = ["face_m2", "m_top_jacket", "m_bot_wool", "m_hair_short02", "#17140f", "#23262c"], prop = ["face_m4", "m_top_shirt", "m_bot_jeans", "m_hair_short01", "#2c2018", "#2b3442"], patrol = ["face_m2", "m_top_long", "m_bot_jeans", "m_hair_short02", "#17140f", "#161b26"], moto = ["face_m2", "m_top_jacket", "m_bot_jeans", "", "#0d0b0a", "#20242b"], cruiser = ["face_m4", "m_top_jacket", "m_bot_jeans", "", "#0d0b0a", "#2b3442"], scooter = ["face_f1", "f_top_knit", "f_bot_fjeans", "", "#4a2f1c", "#2f3b4d"], jet = ["face_m2", "m_top_long", "m_bot_jeans", "m_hair_short02", "#2c2018", "#23344e"], speed = ["face_f3", "f_top_blouse", "f_bot_wool", "f_hair_bun", "#0f0c0b", "#2a2a2e"], fisher = ["face_m4", "m_top_long", "m_bot_jeans", "m_hair_short01", "#2c2018", "#3b3a3c"]}
var info := {}

func _tex(k: String, l: int, nx: int, ny: int, u: Vector2) -> Color:
	var im: Image = img[k]; var w := im.get_width() / nx; var h := im.get_height() / ny; var x := clampi(int(clampf(u.x, 0, .999) * w), 0, w - 1); var y := clampi(int(clampf(u.y, 0, .999) * h), 0, h - 1); return im.get_pixel((l % nx) * w + x, (l / nx) * h + y)

func _bake(name: String, W: Array, ride := {}) -> void:
	var s: String = (W[1] as String)[0]; var R: Figure.Rig = Figure.rigs[s]; var T: Array[Transform3D] = []; T.resize(Figure.N); for i in T.size(): T[i] = R.inv[i].affine_inverse()
	var set_ := func(i: int, t: Transform3D) -> void: T[i] = t * R.inv[i]
	# 골반은 좌석 위, 등은 등받이에 기댄다
	var H := Transform3D(Basis(Vector3.RIGHT, -.20), Vector3(0, .085, -.12)); var t2 := Transform3D(Basis(Vector3.RIGHT, -.27), H * R.waist); var wt := Transform3D(Basis(Vector3.RIGHT, -.24), t2.origin); t2.origin = wt * R.chest
	if ride: var P0 := Figure.seat_pose(ride, R); H = P0[0]; t2 = P0[1]; wt = P0[2]
	set_.call(0, H); set_.call(1, t2); set_.call(13, wt)
	var hw := t2 * R.neck; var hd := Transform3D(Basis(Vector3.RIGHT, .02 if ride.is_empty() else .05), hw); var nk := Transform3D(Basis(Vector3.RIGHT, -.12), hw); hd.origin = nk * R.head; set_.call(14, nk); set_.call(2, hd)
	for q in 2: set_.call(25 + q, hd * Transform3D(Basis(), R.eye[q]))
	for q in 2:
		var sd := 1.0 if q else -1.0; var ik := leg(H * R.legat[q], Vector3(sd * .13, -.22 + R.ank, .60 if q else .52), Basis(Vector3.UP, sd * .12), R.l1[q], R.l2[q])
		if ride: ik = leg(H * R.legat[q], Vector3(sd * ride.foot[0], ride.foot[1] + R.ank, ride.foot[2]), Basis(Vector3.UP, sd * (.3 if not ride.has("up") else .1)), R.l1[q], R.l2[q])
		var ft := Transform3D(Basis(Vector3.UP, sd * .1) * Basis(Vector3.RIGHT, -.45 if ride.is_empty() else 0.0), ik[1] * Vector3(0, -R.l2[q], 0))
		set_.call(3 + q * 2, ik[0]); set_.call(4 + q * 2, ik[1]); set_.call(11 + q, ft); set_.call(23 + q, ft * Transform3D(Basis(), R.toe[q]))
		# 두 손은 핸들의 10시와 2시 자리. 팔꿈치는 아래로 처진다
		var cv := t2 * Transform3D(Basis(Vector3.BACK, sd * .04), R.clav[q]); var sh := cv * R.arm[q]; var g := Vector3(sd * .165, .375, .335); if ride: g = Vector3(sd * ride.hand[0] + ride.get("hx", 0.0), ride.hand[1], ride.hand[2])
		var L1: float = R.up[q]; var L2: float = R.fore[q]; var d := g - sh; var D := minf(d.length(), L1 + L2 - .004); d = d.normalized()
		var pole := (Vector3(sd * .55, -1, -.1) - d * Vector3(sd * .55, -1, -.1).dot(d)).normalized(); var ca := (L1 * L1 + D * D - L2 * L2) / (2 * L1 * D); var el := sh + d * L1 * ca + pole * L1 * sqrt(maxf(0, 1 - ca * ca)); var hn := sh + d * D
		var ar := _limb(sh, el, d.cross(pole) * 1.0); var fo := _limb(el, hn, d.cross(pole)); var hb := Transform3D(fo.basis * Basis(Vector3.RIGHT, .25), hn)
		set_.call(15 + q, cv); set_.call(7 + q * 2, ar); set_.call(8 + q * 2, fo); set_.call(17 + q, hb); var f1 := hb * Transform3D(Basis(R.kax[q], sd * 1.2), R.k1[q]); set_.call(19 + q, f1); set_.call(21 + q, f1 * Transform3D(Basis(R.kax[q], sd * 1.4), R.k2[q]))
	var P := PackedVector3Array(); var N := PackedVector3Array(); var C := PackedColorArray(); var I := PackedInt32Array(); var skin := int(Figure.info.faces[(W[0] as String).substr(5)].skin)
	for k in 4:
		if W[k] == "": continue
		var m: ArrayMesh = Figure.mesh(W[k], 1 if k < 3 else 1)
		for si in m.get_surface_count():
			if k == 0 and si > 0: continue
			var a := m.surface_get_arrays(si); var v: PackedVector3Array = a[Mesh.ARRAY_VERTEX]; var nn: PackedVector3Array = a[Mesh.ARRAY_NORMAL]; var uv: PackedVector2Array = a[Mesh.ARRAY_TEX_UV]; var base := P.size(); var al := PackedFloat32Array(); al.resize(v.size()); al.fill(1.0); var hair := Color(W[4]); var per := 0; var bi: PackedInt32Array; var bw: PackedFloat32Array
			if k < 3: bi = a[Mesh.ARRAY_BONES]; bw = a[Mesh.ARRAY_WEIGHTS]; per = bi.size() / v.size()
			for i in v.size():
				var p := Vector3.ZERO; var n := Vector3.ZERO; var c := Color.WHITE; var u := uv[i]
				if k == 3:
					p = hd * v[i]; n = hd.basis * nn[i]; var l := int(a[Mesh.ARRAY_TEX_UV2][i].x + .5); var q := _tex("hair", l, 5, 4, u); al[i] = q.a; c = hair * (.55 + .9 * q.g); c.a = 0
				else:
					for j in per: var w := bw[i * per + j]; if w > 0: var t: Transform3D = T[bi[i * per + j]]; p += t * v[i] * w; n += t.basis * nn[i] * w
					var col: Color = a[Mesh.ARRAY_COLOR][i]; var lay := int(col.r * 255 + .5); var slot := int(col.g * 255 + .5)
					if slot == 0:
						var f := (u - Vector2(.6345, .18)) / Vector2(.365, .6875)
						if f.x > 0 and f.y > 0 and f.y < 1: c = _tex("face", skin, 16, 1, f)
						elif u.x > .76: c = Color(.25, .08, .07)
						else: c = _tex("skin", skin, 16, 1, Vector2(u.x / .76, u.y))
						c.a = 0
					elif slot == 6: c = Color(.55, .53, .5, 0) if absf(u.x - .5) > .15 else Color(.1, .07, .05, 0)
					elif slot in [5, 7]: c = _tex("cloth", lay, 6, 7, u); c.a = 0
					else: var q := _tex("cloth", lay, 6, 7, u).b * 2.0; var b: Color = Color.WHITE if slot == 1 else Color(W[5]) if slot == 2 else Color("#d8d6d0") if slot == 4 else Color("#1c1a19"); c = Color(b.r * minf(q, 1.2), b.g * minf(q, 1.2), b.b * minf(q, 1.2), 1.0 if slot == 1 else 0.0)
				P.append(p); N.append(n.normalized()); C.append(c)
			var ix: PackedInt32Array = a[Mesh.ARRAY_INDEX]
			for i in range(0, ix.size(), 3):
				if k == 3 and al[ix[i]] + al[ix[i + 1]] + al[ix[i + 2]] < 1.2: continue
				if k == 2 and ride.is_empty() and P[base + ix[i]].z > .30 and P[base + ix[i]].y < -.12: continue # 발은 보이지 않는다
				for j in 3: I.append(base + ix[i + j])
	if name in ["moto", "cruiser", "scooter"]: # 헬멧
		var g := Geo.new(); Figure.helmet(g, Color("#23262b") if name != "scooter" else Color("#d9d6cc")); var hb := hd * Transform3D(Basis(), R.hat); var k0 := P.size()
		for i in g.p.size(): P.append(hb * g.p[i]); N.append(hb.basis * g.n[i]); var c := g.c[i]; c.a = 0; C.append(c)
		for i in g.i: I.append(k0 + i)
	var b := []; b.resize(Mesh.ARRAY_MAX); b[Mesh.ARRAY_VERTEX] = P; b[Mesh.ARRAY_NORMAL] = N; b[Mesh.ARRAY_COLOR] = C; b[Mesh.ARRAY_INDEX] = I
	var im := ImporterMesh.new(); im.add_surface(Mesh.PRIMITIVE_TRIANGLES, b); im.generate_lods(30, 60, []); var best := I
	prints(range(im.get_surface_lod_count(0)).map(func(q): return [im.get_surface_lod_indices(0, q).size() / 3, snappedf(im.get_surface_lod_size(0, q), .0001)]))
	for q in im.get_surface_lod_count(0): if im.get_surface_lod_indices(0, q).size() / 3 > 4000: best = im.get_surface_lod_indices(0, q)
	var re := {}; var a2 := [PackedVector3Array(), PackedVector3Array(), PackedColorArray(), PackedInt32Array()]
	for q in best:
		if not re.has(q): re[q] = a2[0].size(); a2[0].append(P[q]); a2[1].append(N[q]); a2[2].append(C[q])
		a2[3].append(re[q])
	b[Mesh.ARRAY_VERTEX] = a2[0]; b[Mesh.ARRAY_NORMAL] = a2[1]; b[Mesh.ARRAY_COLOR] = a2[2]; b[Mesh.ARRAY_INDEX] = a2[3]; var me := ArrayMesh.new(); me.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, b)
	ResourceSaver.save(me, "res://assets/cars/%s_%s.res" % ["driver" if ride.is_empty() else "rider", name], ResourceSaver.FLAG_COMPRESS); print(name, " ", I.size() / 3, " -> ", best.size() / 3, " ", me.get_aabb())

## a에서 b로 뻗는 팔: -y가 뼈 방향, x축이 굽는 축
func _limb(a: Vector3, b: Vector3, ax: Vector3) -> Transform3D:
	var y := (a - b).normalized(); var x := (ax - y * ax.dot(y)).normalized(); if x.x < 0: x = -x
	return Transform3D(Basis(x, y, x.cross(y)), a)

static func leg(hip: Vector3, foot: Vector3, turn: Basis, L1: float, L2: float) -> Array:
	var d := turn.inverse() * (foot - hip); var D := clampf(d.length(), .25, L1 + L2 - .003); var roll := atan2(d.x, -d.y); var th := atan2(d.z, Vector2(d.x, d.y).length())
	var al := acos(clampf((L1 * L1 + D * D - L2 * L2) / (2 * L1 * D), -1, 1)); var kn := PI - acos(clampf((L1 * L1 + L2 * L2 - D * D) / (2 * L1 * L2), -1, 1))
	var T := Transform3D(turn * Basis(Vector3.BACK, roll) * Basis(Vector3.RIGHT, -(th + al)), hip); return [T, T * Transform3D(Basis(Vector3.RIGHT, kn), Vector3(0, -L1, 0))]
