class_name Cars
extends Node3D
## 자동차: 모양, 물리, 교통 AI, 경찰 AI

const TYPES := {
	hatch = {name = "모아", L = 4.0, W = 1.8, max = 30.0, acc = 9.5, hp = 100.0, h = 1.5, m = 1.1, gp = 34.0, soft = 1.1, turn = 1.08, snd = "i4"},
	sedan = {name = "라온 세단", L = 5.0, W = 1.94, max = 35.0, acc = 11.0, hp = 110.0, h = 1.45, m = 1.5, gp = 34.0, soft = 1.0, turn = 1.0, snd = "i4"},
	sport = {name = "제트 GT", L = 4.5, W = 1.98, max = 46.0, acc = 18.0, hp = 100.0, h = 1.22, m = 1.4, gp = 47.0, soft = .45, turn = 1.14, rwd = true, snd = "v8"},
	taxi = {name = "베이 택시", L = 5.0, W = 1.94, max = 35.0, acc = 11.5, hp = 120.0, h = 1.45, m = 1.6, gp = 32.0, soft = 1.3, turn = .98, rwd = true, snd = "i4"},
	van = {name = "다나름 밴", L = 5.2, W = 2.05, max = 28.0, acc = 8.5, hp = 150.0, h = 2.15, m = 2.1, gp = 28.0, soft = 1.5, turn = .86, snd = "dsl"},
	suv = {name = "레인저 SUV", L = 5.0, W = 2.02, max = 33.0, acc = 10.0, hp = 150.0, h = 1.84, wr = 1.14, m = 2.1, gp = 30.0, soft = 1.5, turn = .9, snd = "i4"},
	truck = {name = "일꾼 픽업", L = 5.75, W = 2.08, max = 30.0, acc = 9.5, hp = 170.0, h = 1.98, wr = 1.22, m = 2.4, gp = 28.0, soft = 1.35, turn = .86, rwd = true, snd = "dsl"},
	police = {name = "순찰차", L = 5.0, W = 1.96, max = 41.0, acc = 15.0, hp = 150.0, h = 1.45, m = 1.7, gp = 40.0, soft = .8, turn = 1.08, rwd = true, snd = "v8"},
}
const PAINT := ["#e9e7e1", "#e9e7e1", "#2a2e35", "#8e969c", "#5a6670", "#2f5d8a", "#a63a30", "#d8a23a", "#3e6b58", "#7a4a35"]

class Car:
	var hd := 1.0; var lane := 6.1; var cruise := 25.0; var exit := -1; var out := false; var ways := [] ## 고속도로: 방향, 차로, 빠르기, 나갈 나들목, 따라갈 진출입로
	var type := "sedan"; var spec: Dictionary; var color := Color.WHITE
	var x := 0.0; var y := 0.0; var z := 0.0; var yaw := 0.0; var pitch := 0.0; var roll := 0.0
	var vx := 0.0; var vy := 0.0; var vz := 0.0; var w := 0.0; var steer := 0.0; var spin := 0.0
	var thr := 0.0; var brake := 0.0; var st := 0.0; var hand := false
	var hp := 100.0; var air := 0.0; var grounded := true; var dead := false; var burn := 0.0; var skid := false
	var mode := "park" # park, traffic, police, flee, player
	var a := Vector2i.ZERO; var b := Vector2i.ZERO; var nxt := Vector2i.ZERO; var leg := 0
	var stuck := 0.0; var rev := 0.0; var ignore := 0.0; var wait := 0.0; var path := PackedVector2Array(); var pt := 0.0
	var mission := false; var driver := true; var officer = null; var hit_t := 0.0; var honk := 0.0; var gone := false; var own := -1; var lock := false; var alarm := 0.0; var cp := 0; var place := 0; var dmg := Color(0, 0, 0, 0); var gear := 0; var rpm := .3; var shift := 0.0; var dive := 0.0; var divev := 0.0; var rollv := 0.0; var bob := 0.0; var bobv := 0.0; var hold := 0.0; var role := 0; var skill := 1.0
	func fwd() -> Vector2: return Vector2(sin(yaw), cos(yaw))
	func fix() -> void: hp = spec.hp; dmg = Color(0, 0, 0, 0)
	func speed() -> float: return vx * sin(yaw) + vz * cos(yaw)

var list: Array[Car] = []
var game # game.gd
var _mm := {}
var _wheel: MultiMesh
var _beam: MultiMesh
var _blob: MultiMesh ## 차 밑 그늘
var _flash: MultiMesh
var _beam_mat: StandardMaterial3D
var _light_mat: ShaderMaterial
var _spawn_t := 0.0
const CAP := 48

# ---------- 모양 ----------
func _section(z: float, hw: float, y0: float, y1: float, pw := 5.0, seg := 28) -> PackedVector3Array:
	var o := PackedVector3Array(); var cy := (y0 + y1) / 2; var hh := (y1 - y0) / 2
	for q in seg:
		var a := TAU * q / seg; var c := cos(a); var s := sin(a)
		var x := signf(c) * pow(absf(c), 2 / pw) * hw; var y := signf(s) * pow(absf(s), 2 / pw) * hh
		x *= 1.0 - .07 * clampf(y / hh, 0, 1) - .05 * clampf(-y / hh, 0, 1) # 옆면이 살짝 배부르게
		o.append(Vector3(x, cy + y, z))
	return o

## 제어점 [z, 반폭, 아래, 위]를 매끈하게 이은 차체
func _hull(g: Geo, pts: Array, col: Color, pw := 5.0, k := 4) -> void:
	var rings := []
	for q in pts.size() - 1:
		var a: Array = pts[maxi(q - 1, 0)]; var b: Array = pts[q]; var d: Array = pts[q + 1]; var e: Array = pts[mini(q + 2, pts.size() - 1)]
		for j in k:
			var f := float(j) / k; var v := [lerpf(b[0], d[0], f)]
			for m in [1, 2, 3]: v.append(clampf(cubic_interpolate(b[m], d[m], a[m], e[m], f), minf(b[m], d[m]) - .015, maxf(b[m], d[m]) + .015))
			rings.append(_section(v[0], v[1], v[2], v[3], pw))
	var l: Array = pts[-1]; rings.append(_section(l[0], l[1], l[2], l[3], pw)); g.loft(rings, col)

## 네 귀퉁이가 a, b, c, d인 유리. 바깥으로 살짝 띄운다
func _glass(g: Geo, a: Vector3, b: Vector3, c: Vector3, d: Vector3, col: Color, off := .012, inset := .0) -> void:
	var m := (a + b + c + d) / 4; var nn := (b - a).cross(d - a).normalized() * off; var v := []
	for q in [a, b, c, d]: v.append(q.lerp(m, inset) + nn)
	g.patch(v[0], v[1], v[2], v[3], col)

func _build(t: String) -> Array:
	var s: Dictionary = TYPES[t]; var L: float = s.L / 2; var W: float = s.W / 2; var H: float = s.h
	var pa := Geo.new(); var de := Geo.new(); var li := Geo.new(); var gl := Geo.new(); var dec := Geo.new()
	var w := Color.WHITE; var dark := Color("#141619"); var trim := Color("#2a2e32"); var chrome := Color("#b9bec2"); var gc := Color("#10181f")
	# 유리 아래 선, 보닛, 트렁크 높이와 뒤유리 아래/위, 앞유리 위/아래의 z
	var belt := .9; var hood := .84; var trunk := .92; var c0 := -L * .7; var c1 := -L * .36; var c2 := L * .1; var c3 := L * .48; var low := .2
	match t:
		"sport": belt = .76; hood = .66; trunk = .8; c0 = -L * .74; c1 = -L * .2; c2 = L * .06; c3 = L * .5; low = .15
		"hatch": belt = .94; hood = .88; trunk = .95; c0 = -L * .95; c1 = -L * .74; c2 = L * .16; c3 = L * .54
		"van": belt = 1.14; hood = 1.0; trunk = 1.14; c0 = -L * .975; c1 = -L * .93; c2 = L * .5; c3 = L * .86
		"suv": belt = 1.14; hood = 1.06; trunk = 1.14; c0 = -L * .96; c1 = -L * .84; c2 = L * .2; c3 = L * .5; low = .3
		"truck": belt = 1.2; hood = 1.16; trunk = 1.08; c0 = -L * .02; c1 = L * .02; c2 = L * .3; c3 = L * .52; low = .36
	var wr: float = s.get("wr", 1.0)
	var pts := [[-L, W * .8, .4, trunk - .16], [-L + .07, W * .92, .28, trunk - .05], [-L + .25, W * .97, low + .06, trunk], [-L * .62, W, low, trunk + .02]]
	if t == "truck": pts += [[-L * .1, W, low, trunk], [-L * .06, W, low, trunk + .04], [-L * .02, W, low, belt], [L * .3, W, low, belt]]
	else: pts += [[c1, W * .99, low, belt], [0.0, W * .985, low, belt], [c2 + .1, W * .99, low, belt]]
	var big := t in ["truck", "suv"]
	if big: pts += [[c3 - .05, W, low, belt - .01], [lerpf(c3, L, .3), W, low, hood + .03], [L * .84, W * .99, low, hood], [L - .1, W * .975, low + .02, hood - .03], [L - .03, W * .955, low + .06, hood - .08], [L, W * .93, low + .1, hood - .14]]
	else: pts += [[c3 - .05, W, low, belt - .01], [lerpf(c3, L, .3), W, low, hood + .03 if t != "truck" else hood + .02], [L * .84, W * .975, low + .03, hood - .02], [L - .16, W * .95, .23, hood - .06], [L - .05, W * .91, .26, hood - .11], [L, W * .85, .31, hood - .17]]
	_hull(pa, pts, w, 7.5 if big else 4.6)
	# 캐빈: 지붕까지 도색하고 유리는 따로 붙인다
	var wt := W * (.74 if t != "van" else .86); var wb := W * .92; var top := H - .02
	var P := func(z: float, y: float, sd: float) -> Vector3: return Vector3(sd * lerpf(wb, wt, clampf((y - belt) / (H - belt), 0, 1)), y, z)
	var shell := []
	for e in [[c0, belt], [lerpf(c0, c1, .5), lerpf(belt, top, .5)], [c1, top - .015], [lerpf(c1, c2, .33), H + .015], [lerpf(c1, c2, .7), H + .015], [c2, top - .01], [lerpf(c2, c3, .5), lerpf(belt, top, .5)], [c3, belt]]:
		var y: float = e[1]; var r := minf(.09, maxf((y - belt) * .5, .004)); var a: Vector3 = P.call(e[0], y - r, 1.0); var b: Vector3 = P.call(e[0], y, 1.0); var z: float = e[0]
		shell.append(PackedVector3Array([Vector3(wb, belt - .05, z), Vector3(lerpf(wb, a.x, .5), lerpf(belt - .05, a.y, .5), z), a, Vector3(b.x - r * .3, y - r * .28, z), Vector3(b.x - r * 1.1, y, z), Vector3(b.x * .45, y + .008, z), Vector3(-b.x * .45, y + .008, z), Vector3(-b.x + r * 1.1, y, z), Vector3(-b.x + r * .3, y - r * .28, z), Vector3(-a.x, a.y, z), Vector3(-lerpf(wb, a.x, .5), lerpf(belt - .05, a.y, .5), z), Vector3(-wb, belt - .05, z)]))
	pa.loft(shell, w)
	var ft := .93; var fb := .06 # 앞뒤 유리
	var fa: Vector3 = P.call(lerpf(c3, c2, fb), lerpf(belt, top, fb), .9); var fc: Vector3 = P.call(lerpf(c3, c2, ft), lerpf(belt, top, ft), .88)
	_glass(gl, Vector3(-fa.x, fa.y, fa.z), fa, fc, Vector3(-fc.x, fc.y, fc.z), gc, .034)
	if t != "truck":
		fa = P.call(lerpf(c0, c1, .1), lerpf(belt, top, .1), .87); fc = P.call(lerpf(c0, c1, .9), lerpf(belt, top, .9), .85); _glass(gl, fa, Vector3(-fa.x, fa.y, fa.z), Vector3(-fc.x, fc.y, fc.z), fc, gc, .034)
	else: _glass(gl, Vector3(wt * .8, belt + .1, c0 - .0), Vector3(-wt * .8, belt + .1, c0), Vector3(-wt * .74, H - .16, c1), Vector3(wt * .74, H - .16, c1), gc, .03)
	var y0 := belt + .035; var y1 := H - .115; var mid := lerpf(c1, c2, .46); var zf := func(y: float, z0: float, z1: float) -> float: return lerpf(z0, z1, (y - belt) / (top - belt))
	for sd in [-1.0, 1.0]:
		var win := [[mid + .04, mid + .04, zf.call(y0, c3, c2) - .1, zf.call(y1, c3, c2) - .06]]
		if t not in ["truck", "van", "sport"]: win.append([zf.call(y0, c0, c1) + .12, zf.call(y1, c0, c1) + .08, mid - .04, mid - .04])
		if t == "sport": win = [[mid - .1, mid - .02, zf.call(y0, c3, c2) - .12, zf.call(y1, c3, c2) - .06], [zf.call(y0, c0, c1) + .42, zf.call(y1, c0, c1) + .12, mid - .18, mid - .1]]
		if t == "truck": win = [[c1 + .1, c1 + .1, zf.call(y0, c3, c2) - .1, zf.call(y1, c3, c2) - .05]]
		for v in win: # 뒤아래, 뒤위, 앞아래, 앞위
			var a: Vector3 = P.call(v[0], y0, sd); var b: Vector3 = P.call(v[2], y0, sd); var c: Vector3 = P.call(v[3], y1, sd); var d: Vector3 = P.call(v[1], y1, sd)
			if sd < 0: _glass(gl, a, b, c, d, gc, .014)
			else: _glass(gl, b, a, d, c, gc, .014)
		# 문 선, 손잡이, 거울, 옆 몰딩
		for zz in ([mid, zf.call(belt, c3, c2) - .06, lerpf(c0, c1, .8)] if t not in ["truck", "van", "sport"] else [mid - .1 if t != "truck" else c1 + .06, c3 - .22]):
			de.quad(Vector3(sd * W * .993, .58, zz), Vector3(0, 0, -sd * .009), Vector3(-sd * .012, .27, 0), Vector3(sd, 0, 0), Color("#24282c"))
		for zz in [mid + .2] if t in ["truck", "van", "sport"] else [mid + .16, lerpf(c0, c1, .8) + .28]: pa.box(sd * W * .985, belt - .16, zz, .05, .035, .17, w.darkened(.12))
		pa.ball(Vector3(sd * (W + .06), belt + .06, c3 - .3), Vector3(.12, .085, .075), w, 10); de.box(sd * (W - .03), belt + .01, c3 - .28, .14, .035, .05, dark)
		de.box(sd * W * .955, low - .01, 0, .09, .1, L * 1.05, trim)
		for zz in [-1, 1]: # 바퀴집과 펜더
			var o := Vector3(sd * (W + .004), .345 * wr, zz * L * .62); de.disc(o, .405 * wr, sd, Color("#08090a"), 20)
			var arc := []
			for q in 13:
				var an := PI * (-.06 + 1.12 * q / 12); var rr := []; var dir := Vector3(0, sin(an), cos(an))
				for m in 6: var am := TAU * m / 6; rr.append(o + dir * (.425 * wr + cos(am) * .032) + Vector3(cos(0) * sin(am) * .03 - sd * .006, 0, 0))
				arc.append(PackedVector3Array(rr))
			pa.loft(arc, w)
	# 앞: 그릴, 범퍼, 전조등 / 뒤: 후미등
	if big: # 넓고 곧게 선 그릴
		var gy := hood - .34; de.box(0, gy - .2, L - .03, W * 1.18, .4, .06, chrome); de.box(0, gy - .165, L - .0, W * 1.1, .33, .045, dark)
		for q in 3: de.box(0, gy - .1 + q * .1, L + .012, W * 1.1, .035, .04, chrome if t == "truck" else trim)
		de.box(0, low + .02, L - .02, W * 1.9, .2, .14, chrome if t == "truck" else trim); de.box(0, low + .02, -L + .02, W * 1.86, .2, .12, chrome if t == "truck" else trim)
	var gy := hood - .36; if not big: de.body([[gy - .1, W * .5, .06, 0, L - .055], [gy + .1, W * .56, .06, 0, L - .075]], dark, 5, 16)
	for q in (0 if big else 4): de.box(0, gy - .08 + q * .05, L - .0, W * .98, .012, .02, chrome if t != "sport" else trim)
	if not big: de.body([[.2, W * .84, .1, 0, L - .13], [.33, W * .87, .11, 0, L - .1]], trim, 6, 16); de.body([[.2, W * .84, .1, 0, -L + .13], [.36, W * .87, .1, 0, -L + .1]], trim, 6, 16)
	var ny := low + .07 if big else .4; de.box(0, ny, L + (.05 if big else .0), .46, .1, .025, Color("#ecebe4")); de.box(0, ny, -L - (.05 if big else .0), .46, .1, .025, Color("#ecebe4"))
	for q in 5: for e in [-1, 1]: de.box(-.15 + q * .075, ny + .025, e * (L + (.064 if big else .014)), .04, .05, .006, Color("#33383c"))
	for sd in [-1.0, 1.0]:
		var hx: float = sd * W * .665; var hy: float = hood - .27
		if big: # 네모난 전조등
			hx = sd * W * .76; hy = hood - .32; de.box(hx, hy - .13, L - .03, W * .32, .27, .07, Color("#1b2024")); li.box(hx, hy - .0, L - .0, W * .26, .1, .03, Color(1, .96, .86)); li.box(hx, hy - .1, L - .0, W * .26, .035, .03, Color(1, .55, .12)); li.box(hx, hy - .055, L - .0, W * .26, .015, .035, Color(.95, .97, 1))
		elif t == "hatch":
			de.body([[hy - .075, W * .17, .06, hx, L - .04], [hy + .06, W * .2, .07, hx, L - .055]], Color("#20262b"), 3.2, 14)
			li.ball(Vector3(hx + sd * .075, hy, L + .012), Vector3(.075, .055, .035), Color(1, .96, .84), 10); li.ball(Vector3(hx - sd * .075, hy - .005, L + .018), Vector3(.062, .048, .03), Color(1, .96, .84), 10); li.box(sd * W * .8, hy - .105, L - .035, .12, .025, .08, Color(1, .55, .12))
		else: # 옆으로 길게 찢어진 전조등
			var hs: float = .6 if t == "sport" else 1.0
			de.body([[hy - .055 * hs, W * .22, .06, hx, L - .035], [hy + .05 * hs, W * .25, .07, hx, L - .05]], Color("#171b1f"), 3.6, 16)
			li.body([[hy - .032 * hs, W * .17, .06, hx + sd * W * .02, L - .022], [hy + .03 * hs, W * .19, .066, hx + sd * W * .02, L - .034]], Color(1, .97, .9), 3.6, 16); de.box(hx - sd * W * .02, hy, L + .035, .022, .07 * hs, .02, Color("#171b1f"))
			li.box(sd * W * .84, hy - .07, L - .1, .1, .022, .09, Color(1, .55, .12))
		li.body([[trunk - .3, W * .19, .035, sd * W * .62, -L + .015], [trunk - .19, W * .2, .04, sd * W * .62, -L + .03]], Color(.86, .05, .04), 4, 14)
	if t in ["sport", "sedan"]: li.box(0, trunk - .245, -L + .015, W * 1.0, .035, .07, Color(.75, .04, .03))
	for sd in [-1, 1]: de.body([[.2, .001, .001, sd * W * .55, -L + .02], [.24, .04, .06, sd * W * .55, -L + .02], [.28, .001, .001, sd * W * .55, -L + .02]], chrome, 2, 8)
	if t == "truck": # 짐칸: 검은 바닥판, 난간, 짐
		var bz := -L * .53; var bl := L * .43
		de.quad(Vector3(0, trunk + .032, bz), Vector3(W * .82, 0, 0), Vector3(0, 0, -bl), Vector3.UP, Color("#1d2022"))
		for q in 9: de.box(-W * .72 + q * W * .18, trunk + .03, bz, .035, .02, bl * 1.96, Color("#2c3033"))
		for sd in [-1, 1]: pa.box(sd * W * .89, trunk + .0, bz, .15, .16, bl * 2.06, w); de.box(sd * W * .89, trunk + .155, bz, .11, .02, bl * 2.0, trim)
		pa.box(0, trunk + .0, bz - bl, W * 1.8, .16, .08, w); de.box(0, trunk - .12, -L - .005, .3, .05, .03, dark)
		de.box(-W * .35, trunk + .04, bz + bl * .7, .7, .3, .42, Color("#33383c")); de.box(W * .3, trunk + .04, bz + bl * .2, .55, .24, .8, Color("#a8804f"))
	if t == "taxi": li.body([[H + .02, .32, .12], [H + .17, .27, .08]], Color(1, .86, .42), 4, 14); 
	if t == "taxi":
		for sd in [-1.0, 1.0]: dec.quad(Vector3(sd * (W + .008), .7, -.1), Vector3(0, 0, -sd * L * .42), Vector3(-sd * .006, .065, 0), Vector3(sd, 0, 0), w, Vector4(.5, 1 - 992.0 / 1024, 1, 1 - 976.0 / 1024)); dec.quad(Vector3(sd * (W + .01), .5, .3), Vector3(0, 0, -sd * .36), Vector3(0, .12, 0), Vector3(sd, 0, 0), w, Vector4(.75, 1 - 964.0 / 1024, 1, 1 - 926.0 / 1024))
		de.box(0, H + .02, -.55, .36, .34, .95, trim); for sd in [-1.0, 1.0]: de.quad(Vector3(sd * .186, H + .19, -.55), Vector3(0, 0, -sd * .44), Vector3(0, .13, 0), Vector3(sd, 0, 0), Color("#d8402f"))
	if t == "suv":
		for sd in [-1, 1]: de.box(sd * wt * .84, H + .05, (c1 + c2) / 2, .05, .04, (c2 - c1) * .9, chrome); de.box(sd * (W + .02), .42, 0, .1, .06, L * .8, trim)
	if t == "sport":
		pa.body([[trunk + .15, W * .84, .14, 0, -L + .2], [trunk + .185, W * .86, .15, 0, -L + .2]], w, 5, 16)
		for sd in [-1, 1]: de.box(sd * W * .6, trunk - .04, -L + .22, .04, .22, .12, trim)
		for sd in [-.22, .22]: de.quad(Vector3(sd, hood + .015, L * .62), Vector3(.09, 0, 0), Vector3(0, .012, -L * .1), Vector3.UP, trim)
	if t == "police":
		for q in pa.p.size(): # 앞뒤는 검정, 지붕은 흰색
			if pa.p[q].y < belt + .03: pa.c[q] = Color("#15171b")
		for sd in [-1.0, 1.0]: de.quad(Vector3(sd * (W + .006), .575, -.05), Vector3(0, 0, -sd * L * .4), Vector3(-sd * .012, .285, 0), Vector3(sd, .04, 0).normalized(), Color("#eef0f0")); dec.quad(Vector3(sd * (W + .012), .62, .1), Vector3(0, 0, -sd * .62), Vector3(-sd * .008, .2, 0), Vector3(sd, 0, 0), w, Vector4(.5, 1 - 966.0 / 1024, .75, 1 - 926.0 / 1024))
		de.box(0, H + .02, 0, 1.15, .06, .26, dark); de.box(0, .42, L + .05, W * .9, .3, .05, trim)
	if t in ["van", "hatch"]: for sd in [-1, 1]: de.box(sd * wt * .8, H + .03, (c1 + c2) / 2, .05, .05, (c2 - c1) * .86, trim)
	var pm := _shine(.07, .2, .0)
	var dm := _shine(.04, .42, 0.0); var gm := _shine(.2, .06, .0)
	var dmesh := de.mesh(dm); var ga := gl.mesh(gm); dmesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, ga.surface_get_arrays(0)); dmesh.surface_set_material(1, gm)
	if dec.p.size(): dmesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, dec.mesh().surface_get_arrays(0)); dmesh.surface_set_material(2, City._mats.road)
	return [pa.mesh(pm), dmesh, li.mesh(_light_mat)]

var _shines: Array[ShaderMaterial] = []
func _shine(base: float, rough: float, metal: float) -> ShaderMaterial:
	for m in _shines: if m.get_shader_parameter("base") == base: return m
	var m := ShaderMaterial.new(); m.shader = load("res://scripts/car.gdshader"); m.set_shader_parameter("street", City.tex("street")); m.set_shader_parameter("base", base); m.set_shader_parameter("rough", rough); m.set_shader_parameter("metal", metal); m.set_shader_parameter("glass", 1.0 if base > .15 else 0.0); _shines.append(m); return m
func set_sky(top: Color, hor: Color, night: float) -> void:
	for m in _shines: m.set_shader_parameter("top", top); m.set_shader_parameter("hor", hor); m.set_shader_parameter("night", night)

func setup(g) -> void:
	game = g
	_light_mat = ShaderMaterial.new(); _light_mat.shader = load("res://scripts/carlight.gdshader")
	for t in TYPES:
		var m := _build(t)
		_mm[t] = [Geo.multi(self, m[0], CAP, true), Geo.multi(self, m[1], CAP, false), Geo.multi(self, m[2], CAP, false, false)]
		for mm: MultiMesh in _mm[t]: mm.instance_count = 0; mm.use_custom_data = true; mm.instance_count = CAP # 찌그러진 정도를 차마다 넘긴다
	var wg := Geo.new(); var rub := Color("#1b1d1f"); var rim := Color("#9ba2a7"); var prof := [[-.115, .27], [-.1, .325], [-.06, .335], [.06, .335], [.1, .325], [.115, .27]]
	var rr := []
	for e in prof:
		var ring := PackedVector3Array(); for q in 22: var a := TAU * q / 22; ring.append(Vector3(e[0], sin(a) * e[1], cos(a) * e[1]))
		rr.append(ring)
	wg.loft(rr, rub, false)
	for sd in [-1, 1]:
		wg.disc(Vector3(sd * .07, 0, 0), .27, sd, Color("#23272a"), 18); wg.disc(Vector3(sd * .075, 0, 0), .15, sd, Color("#4d5458"), 16)
		for q in 20:
			var a := TAU * q / 20; var b := TAU * (q + 1) / 20; var va := Vector3(0, sin(a), cos(a)); var vb := Vector3(0, sin(b), cos(b)); var x := Vector3(sd * .118, 0, 0)
			var k := [x + va * .235, x + vb * .235, x + vb * .275, x + va * .275]
			if sd > 0: k.reverse()
			wg.patch(k[0], k[1], k[2], k[3], rim)
		for q in 5: for e in [-.13, .13]: var a: float = TAU * q / 5 + e; var a2: float = TAU * q / 5 + e * .75; var u := Vector3(0, sin(a2), cos(a2)); wg.quad(Vector3(sd * .112, 0, 0) + u * .14, Vector3(0, -cos(a), sin(a)) * .02 * -sd, u * .115, Vector3(sd, 0, 0), rim)
		wg.disc(Vector3(sd * .12, 0, 0), .045, sd, rim, 10)
	_wheel = Geo.multi(self, wg.mesh(Geo.mat({roughness = .4, metallic_specular = .6, cull_mode = 2})), CAP * 4)
	var sg := Geo.new(); sg.flat(0, 0, 0, 1, 1, Color(0, 0, 0, .75))
	_blob = Geo.multi(self, sg.mesh(Geo.mat({shading_mode = 0, albedo_texture = City.tex("glow"), transparency = 1, render_priority = -1})), CAP, false, false)
	var bg := Geo.new(); bg.flat(0, 0, 0, 1, 1, Color.WHITE)
	_beam_mat = Geo.mat({shading_mode = 0, albedo_texture = City.tex("glow"), transparency = 1, blend_mode = 1, disable_fog = true})
	_beam = Geo.multi(self, bg.mesh(_beam_mat), CAP, false, false)
	var fg := Geo.new(); fg.box(0, 0, 0, .5, .13, .22, Color.WHITE)
	_flash = Geo.multi(self, fg.mesh(Geo.mat({shading_mode = 0})), 24, true, false)

func make(type: String, x: float, z: float, yaw: float, mode := "park", col := "", y := .5) -> Car:
	var c := Car.new(); c.type = type; c.spec = TYPES[type]; c.hp = c.spec.hp; c.x = x; c.z = z; c.yaw = yaw; c.y = City.ground(x, z, y); c.mode = mode; c.driver = mode != "park"
	c.color = Color(col) if col else Color("#f2b61c") if type == "taxi" else Color("#eef0f0") if type == "police" else Color(PAINT[randi() % PAINT.size()])
	if type == "sport" and not col: c.color = Color(["#c9302c", "#e5b32b", "#1f7a8c", "#efefef"][randi() % 4])
	list.append(c); return c

# ---------- 물리 ----------
func step(c: Car, dt: float) -> void:
	var f := c.fwd(); var r := Vector2(-f.y, f.x)
	var vf := c.vx * f.x + c.vz * f.y; var vr := c.vx * r.x + c.vz * r.y; var s := c.spec
	var off: bool = c.y < 1.5 and not World.on_grid(c.x, c.z) and World.on_way(c.x, c.z, c.y).is_empty()
	c.skid = false; var vf0 := vf
	if c.dead: c.thr = 0; c.brake = 0; c.st = 0
	var top: float = s.max * (.72 if off else 1.0) * (1.0 if c.mode in ["player", "police", "flee", "race"] else .8)
	_gearbox(c, vf, s.max, dt)
	if c.grounded:
		var wet: float = game.weather.grip() if c == game.car or c.mode in ["race", "police"] else 1.0
		if c.thr > 0: vf += (s.acc * c.thr * maxf(0, 1 - vf / top) * (.3 if c.shift > 0 else 1.08) if vf >= -.5 else 22.0) * dt
		if c.brake > 0:
			if vf > .5: vf = maxf(0, vf - (17 + s.gp * .22) * lerpf(.75, 1.0, wet) * c.brake * dt)
			else: vf = maxf(-9, vf - s.acc * .6 * c.brake * dt)
		elif c.thr <= 0: vf -= vf * (1.6 if c.dead or not c.driver else .45) * dt
		if c.hand: vf -= signf(vf) * minf(absf(vf), 9 * dt)
		vf -= vf * .02 * dt
		# 타이어가 버티는 옆힘에는 한계가 있다. 넘으면 바깥으로 밀려난다
		var hold: float = s.gp * s.get("grip", 1.0) * wet * (.6 if off else 1.0)
		if c.hand: hold *= .3
		elif s.has("rwd") and c.thr > .8 and absf(c.steer) > .7 and vf > 5 and vf < 19: hold *= .72 # 뒷바퀴 굴림은 힘을 주면 뒤가 흐른다
		elif c.brake > .7 and vf > 12: hold *= .85
		if absf(vr) > 6: hold *= .82
		vr -= signf(vr) * minf(minf(absf(vr) * (7.5 if not c.hand else 2.2), hold) * dt, absf(vr))
		c.skid = (absf(vr) > 3.8 or (c.brake > .5 and vf > 9) or (c.thr > .9 and vf > .5 and vf < 5 and s.acc > 14)) and not off
		c.steer = move_toward(c.steer, c.st, (5.5 if absf(c.st) > .05 else 8.0) * dt)
		var tw: float = -c.steer * clampf(vf / 6.0, -1, 1) * 2.5 * s.turn / (1 + absf(vf) * .038) * (1.45 if c.hand else 1.0)
		if absf(vr) > 1.5 and vf > 6: tw -= clampf(vr * (.03 if c.hand else .075), -.9, .9) # 미끄러지는 쪽으로 차가 스스로 자세를 잡는다
		c.w += (tw - c.w) * minf(1, 8 / sqrt(s.m / 1.5) * dt)
	else: c.w *= 1 - .6 * dt
	c.vx = f.x * vf + r.x * vr; c.vz = f.y * vf + r.y * vr # 속도는 그대로 두고 차만 돌린다. 그래서 타이어가 버틴 만큼만 꺾인다
	c.yaw += c.w * dt; f = Vector2(sin(c.yaw), cos(c.yaw)); r = Vector2(-f.y, f.x)
	c.x += c.vx * dt; c.z += c.vz * dt
	c.spin += vf * dt / .33
	# 높이
	var L: float = s.L * .36
	var hf := City.ground(c.x + f.x * L, c.z + f.y * L, c.y); var hb := City.ground(c.x - f.x * L, c.z - f.y * L, c.y); var g := (hf + hb) / 2
	if maxf(hf, hb) > c.y + 1.0: # 점프대 뒷면
		c.x -= c.vx * dt * 2; c.z -= c.vz * dt * 2; c.vx *= -.3; c.vz *= -.3
	elif c.grounded:
		if g < c.y - .14 and c.vy > 1.0: c.grounded = false; c.air = 0
		else:
			var slope := (hf - hb) / (L * 2); c.vy = vf * slope if absf(hf - hb) > .2 else 0.0
			c.y += (g - c.y) * minf(1, 20 * dt); c.pitch = lerpf(c.pitch, -atan(slope), minf(1, 14 * dt))
	if not c.grounded:
		c.air += dt; c.vy -= 17 * dt; c.y += c.vy * dt; c.pitch = lerpf(c.pitch, clampf(-c.vy * .025, -.3, .3), 2 * dt)
		if c.y <= g:
			c.y = g; c.grounded = true; c.bobv = maxf(-3.0, c.vy * .22 * s.soft)
			if c == game.car: game.landed(c.air, -c.vy)
			c.vy = 0
	# 서스펜션: 무른 차일수록 크게, 늦게 출렁인다
	var al := clampf((vf - vf0) / maxf(dt, .001), -30, 22) if c.grounded else 0.0
	c.divev += ((-al * .0021 * s.soft - c.dive) * 95 - c.divev * 11 / s.soft) * dt; c.dive = clampf(c.dive + c.divev * dt, -.1, .1)
	c.rollv += ((clampf(c.w * vf * .0052 * s.soft, -.12, .12) - c.roll) * 95 - c.rollv * 11 / s.soft) * dt; c.roll = clampf(c.roll + c.rollv * dt, -.16, .16)
	c.bobv += (-c.bob * 120 - c.bobv * 9 / s.soft) * dt; c.bob = clampf(c.bob + c.bobv * dt, -.16, .12)
	# 벽 충돌
	for o in [s.L / 2 - .9, 0.0, -s.L / 2 + .9]:
		var ox: float = f.x * o; var oz: float = f.y * o
		for h in City.hits(c.x + ox, c.z + oz, .92, c.y + .3):
			var k: City.Col = h[3]; var vn: float = c.vx * h[0] + c.vz * h[1]
			if k.prop:
				if Vector2(c.vx, c.vz).length() > 5: City.break_prop(k, c.vx, c.vz); c.vx *= .9; c.vz *= .9; Sfx.play("hit", _near(c) * .7, .8); continue
			c.x += h[0] * h[2]; c.z += h[1] * h[2]
			if vn < 0: _impulse(c, h[0], h[1], -vn * 1.25, ox, oz); _dent(c, -vn, null, h[0], h[1])
	var q := City.keep(c.x, c.z, c.y)
	var here := Vector2(c.x, c.z)
	if q != here: # 물가. 다리에서 떨어졌으면 물이 튀고 가까운 땅으로 올라온다
		if q.distance_to(here) > 4: game.splash(c.x, c.z); hurt(c, 25); c.y = .2; c.vy = 0; c.grounded = true; c.vx = 0; c.vz = 0
		if q.x != here.x: c.vx *= -.2
		if q.y != here.y: c.vz *= -.2
		c.x = q.x; c.z = q.y
	c.hit_t -= dt
	if c.dead: c.burn += dt

## 자동 5단. 기어가 바뀌는 순간 힘이 잠깐 끊긴다
const GEARS := [0.0, .17, .33, .53, .77, 1.12]
func _gearbox(c: Car, vf: float, top: float, dt: float) -> void:
	var k := absf(vf) / top; c.shift -= dt
	if c.gear < 4 and k > GEARS[c.gear + 1] and c.shift <= 0: c.gear += 1; c.shift = .16
	elif c.gear > 0 and k < GEARS[c.gear] * .82 and c.shift <= 0: c.gear -= 1; c.shift = .08
	var lo: float = GEARS[c.gear]; var want := .22 + .78 * clampf((k - lo * .55) / (GEARS[c.gear + 1] - lo * .55), 0, 1)
	if absf(vf) < 3 and c.thr > .3: want = maxf(want, .5)
	c.rpm = lerpf(c.rpm, want, minf(1, (9 if c.shift <= 0 else 14) * dt))

func _near(c: Car) -> float: return clampf(1 - Vector2(c.x - game.px, c.z - game.pz).length() / 60, 0, 1)

func _impulse(c: Car, nx: float, nz: float, j: float, ox: float, oz: float) -> void:
	c.vx += nx * j; c.vz += nz * j
	c.w = clampf(c.w + (oz * nx - ox * nz) * j * .12, -4, 4)

## nx, nz: 부딪힌 것에서 차 쪽으로 밀어내는 방향
func _dent(c: Car, v: float, by, nx := 0.0, nz := 0.0) -> void:
	if v < 4 or c.hit_t > 0: return
	c.hit_t = .15
	var f := c.fwd(); var ff := -(nx * f.x + nz * f.y); var rr := -(nx * -f.y + nz * f.x); var add := clampf((v - 3) * .032, .02, .55) / sqrt(c.spec.m / 1.5); var before := maxf(c.dmg.r, c.dmg.g)
	if ff > .6: c.dmg.r = minf(1, c.dmg.r + add)
	elif ff < -.6: c.dmg.g = minf(1, c.dmg.g + add)
	elif rr < 0: c.dmg.b = minf(1, c.dmg.b + add)
	elif rr > 0: c.dmg.a = minf(1, c.dmg.a + add)
	Sfx.play("crash" if v < 11 else "crunch", _near(c) * clampf(v / 16, .15, 1), randf_range(.85, 1.15))
	if before < .4 and maxf(c.dmg.r, c.dmg.g) >= .4: Sfx.play("glass", _near(c) * .7, randf_range(.9, 1.1)); game.shatter(c, 1.0 if c.dmg.r >= c.dmg.g else -1.0)
	game.sparks(c, v)
	hurt(c, (v - 3) * (.55 if c == game.car else 1.5))
	if c == game.car: game.bump(v)
	if by: game.car_hit(c, by, v)

func hurt(c: Car, d: float) -> void:
	if c.dead: return
	c.hp -= d
	if c.hp <= 0: c.hp = 0; c.dead = true; c.burn = 0; game.car_dead(c)

func collide_pairs() -> void:
	for a in list.size():
		var A := list[a]
		for b in range(a + 1, list.size()):
			var B := list[b]; var dx := B.x - A.x; var dz := B.z - A.z
			if absf(dx) > 6 or absf(dz) > 6 or absf(A.y - B.y) > 1.4: continue
			var fa := A.fwd(); var fb := B.fwd()
			for p in [1.35, 0.0, -1.35]:
				for q in [1.35, 0.0, -1.35]:
					var ax: float = fa.x * p; var az: float = fa.y * p; var bx: float = fb.x * q; var bz: float = fb.y * q
					var ex := B.x + bx - A.x - ax; var ez := B.z + bz - A.z - az; var d := sqrt(ex * ex + ez * ez) + .001
					if d >= 1.9: continue
					var nx := ex / d; var nz := ez / d; var o := (1.9 - d) / 2
					var ma: float = 2 * B.spec.m / (A.spec.m + B.spec.m); var mb := 2 - ma # 가벼운 쪽이 더 밀린다
					A.x -= nx * o * ma; A.z -= nz * o * ma; B.x += nx * o * mb; B.z += nz * o * mb
					var v := (A.vx - B.vx) * nx + (A.vz - B.vz) * nz
					if v > 0:
						_impulse(A, -nx, -nz, v * .62 * ma, ax, az); _impulse(B, nx, nz, v * .62 * mb, bx, bz)
						if v > 4: var t := A.hit_t; _dent(A, v, B, -nx, -nz); B.hit_t = minf(B.hit_t, t); _dent(B, v, A, nx, nz)

# ---------- AI ----------
func _lane(a: Vector2i, b: Vector2i, off := 3.4) -> Array:
	var d := Vector2(b - a).normalized(); var r := Vector2(-d.y, d.x) * off
	var A := Vector2(City.road(a.x), City.road(a.y)); var B := Vector2(City.road(b.x), City.road(b.y))
	return [A + d * 10 + r, B - d * 12 + r, d]

func _pick_next(c: Car) -> void:
	var o: Array[Vector2i] = []
	for d: Vector2i in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
		var v := World.step(c.b, d)
		if v != c.b and v != c.a: o.append(v)
	c.nxt = o[randi() % o.size()] if o.size() else c.a
	if c.mode == "flee": # 플레이어에게서 멀어지는 쪽
		var best := -1.0
		for v in o:
			var d := Vector2(City.road(v.x) - game.px, City.road(v.y) - game.pz).length() + randf() * 60
			if d > best: best = d; c.nxt = v

func _aim(c: Car, t: Vector2) -> float:
	var d := t - Vector2(c.x, c.z); var f := c.fwd()
	return atan2(f.x * d.y - f.y * d.x, f.dot(d)) # 양수 = 오른쪽

func drive_lane(c: Car, dt: float) -> void:
	var flee := c.mode == "flee"; var pos := Vector2(c.x, c.z); var ln := _lane(c.a, c.b); var d: Vector2 = ln[2]; var v := c.speed()
	var cruise := (18.5 if flee else 11.5); var look := 5 + absf(v) * .55
	var t: Vector2
	if c.leg == 0:
		var s := clampf((pos - ln[0]).dot(d) + look, 0, (ln[1] - ln[0]).length()); t = ln[0] + d * s
		var left: float = (ln[1] - pos).dot(d)
		if left < 3: c.leg = 1
		if left < 26: cruise = minf(cruise, 13.0 if flee else 8.5)
		if not flee and left < 13 and left > -1 and not City.green(0 if absf(d.y) > .5 else 1): cruise = 0 if left < 8 else 4.0
	else:
		var l2 := _lane(c.b, c.nxt); var d2: Vector2 = l2[2]; var straight := d.dot(d2) > .5
		t = l2[0] if not straight else l2[0] + d2 * look
		cruise = minf(cruise, (12.0 if flee else 6.5) if not straight else cruise)
		if (pos - l2[0]).dot(d2) > -1.5:
			if c.mode == "traffic" and randf() < .3 and _to_ramp(c, c.b, d2): return
			c.a = c.b; c.b = c.nxt; c.leg = 0; _pick_next(c)
	var an := _aim(c, t); c.st = clampf(an * 1.9, -1, 1)
	if absf(an) > .5: cruise = minf(cruise, 6.0)
	# 앞에 있는 것 피하기
	c.ignore -= dt
	if not flee and c.ignore <= 0:
		var f := c.fwd(); var reach := 5.5 + absf(v) * .9
		var see := func(x: float, z: float, wide: float) -> bool:
			var dx := x - c.x; var dz := z - c.z; var a := dx * f.x + dz * f.y
			return a > 1 and a < reach and absf(-dx * f.y + dz * f.x) < wide
		var stop := false
		for o in list:
			if o != c and absf(o.x - c.x) < 18 and absf(o.z - c.z) < 18 and absf(o.y - c.y) < 3 and see.call(o.x, o.z, 1.75): stop = true; break
		if not stop:
			for p in game.people.list:
				if not p.hidden and absf(p.x - c.x) < 12 and absf(p.z - c.z) < 12 and see.call(p.x, p.z, 1.5): stop = true; break
		if stop:
			cruise = 0; c.wait += dt; c.honk -= dt
			if c.wait > 2.5 and c.honk <= 0 and _near(c) > .4: c.honk = 3 + randf() * 4; Sfx.play("horn", _near(c) * .35, randf_range(.85, 1.15))
			if c.wait > 7: c.ignore = 2.5; c.wait = 0
		else: c.wait = 0
	_throttle(c, cruise, v, dt)

func _throttle(c: Car, want: float, v: float, dt: float) -> void:
	c.hand = false
	if c.rev > 0: c.rev -= dt; c.thr = 0; c.brake = .9; c.st = -c.st; return
	c.thr = clampf((want - v) * .5, 0, 1); c.brake = clampf((v - want - .8) * .35, 0, 1) if v > .3 else 0.0
	if want > 2 and absf(v) < .8: c.stuck += dt
	else: c.stuck = maxf(0, c.stuck - dt * 2)
	if c.stuck > 1.6: c.stuck = 0; c.rev = 1.3

func drive_police(c: Car, dt: float) -> void:
	# 눈에서 놓치면 마지막으로 본 자리로 간다
	var tx: float = game.px if game.seen else game.last_seen.x; var tz: float = game.pz if game.seen else game.last_seen.y; var v := c.speed(); var d := Vector2(tx - c.x, tz - c.z).length()
	if c.hold > 0: # 길막이: 지나쳐 가거나 가까이 와서 멈추면 쫓아간다
		c.hold -= dt; c.thr = 0; c.brake = 0; c.st = 0; c.hand = true
		var pv := Vector2(game.car.vx, game.car.vz) if game.car else Vector2.ZERO
		if game.stars == 0 or (d < 45 and (pv.length() < 3 or pv.dot(Vector2(c.x - tx, c.z - tz)) < 0)) or c.hit_t > 0: c.hold = 0; c.hand = false
		return
	if c.officer:
		c.thr = 0; c.brake = 1.0 if v > .3 else 0.0; c.st = 0; return
	if game.stars == 0: # 순찰로 복귀
		if c.path.size(): c.path = PackedVector2Array(); join_lane(c)
		drive_lane(c, dt); return
	var t := Vector2(tx, tz); var want := 38.0
	var foot: bool = game.car == null
	if c.y > 5 and game.me.y < 4 and d > 14 or c.ways.size(): # 고속도로에서 내려가 쫓는다
		_cop_down(c, dt); return
	if c.y > 5 and game.me.y > 5 and d > 45: _cop_loop(c, dt, tx, tz); return
	if not game.seen and d < 18: join_lane(c); tx = City.road(c.nxt.x); tz = City.road(c.nxt.y); d = 99.0
	var pv := Vector2(game.car.vx, game.car.vz) if not foot else Vector2.ZERO; var ps := pv.length()
	if game.seen and c.role % 3 == 1 and ps > 9 and d > 34: # 앞질러 막기: 달아나는 쪽 교차로로 먼저 간다
		var ah := Vector2(tx, tz) + pv * clampf(d / 26, 1.2, 4.0); var ae := World.edge_at(ah.x, ah.y); var an2: Vector2i = ae.b if Vector2(ae.b - ae.a).dot(pv) > 0 else ae.a; tx = City.road(an2.x); tz = City.road(an2.y); d = 99.0
	if d < 60 and not City.blocked(c.x, c.z, tx, tz):
		if not foot and ps > 11 and d < 13 and c.fwd().dot(pv / ps) > .7: # 옆구리 뒤쪽을 밀어 돌려세우기
			var pf := pv / ps; var pr := Vector2(-pf.y, pf.x); var sd := 1.0 if Vector2(c.x - tx, c.z - tz).dot(pr) > 0 else -1.0
			t = Vector2(tx, tz) - pf * 1.4 + pr * sd * (1.9 if Vector2(c.x - tx, c.z - tz).dot(pf) < -2.5 else .2) + pv * .25; want = ps + 7
		elif not foot: t += Vector2(game.car.vx, game.car.vz) * clampf(d / 40, 0, .8)
		c.path = PackedVector2Array([t])
		if foot or absf(game.car.speed()) < 3: want = clampf((d - 7) * 1.3, 0, 26)
	else:
		c.pt -= dt
		if c.pt <= 0 or c.path.size() < 2: c.pt = 1.2; c.path = City.route(c.x, c.z, tx, tz)
		var f := c.fwd()
		c.path = City.trim(c.path, c.x, c.z)
		t = c.path[0]
		if t.distance_to(Vector2(c.x, c.z)) < 26 and c.path.size() > 1:
			var turn := absf(f.angle_to(c.path[1] - t))
			if turn > .6: want = 14
	var an := _aim(c, t); c.st = clampf(an * 2.2, -1, 1)
	if absf(an) > .7: want = minf(want, 11)
	_throttle(c, want * (.6 + .05 * game.stars) if want >= 38 or foot else minf(want, 38 * (.64 + .06 * game.stars)), v, dt)
	if c.rev <= 0 and absf(an) > 1.0 and v > 11: c.hand = true

# ---------- 고속도로 ----------
const TRAFFIC := ["sedan", "sedan", "hatch", "suv", "suv", "taxi", "van", "truck", "sport"]
func _loop_s(c: Car) -> float:
	var w := World.on_way(c.x, c.z, c.y); return w.w.s[w.i] + w.t if not w.is_empty() and w.w == World.ways.loop else World.ways.loop.near(c.x, c.z).s

func spawn_hw(type: String, mode: String, mn: float, mx: float) -> Car:
	var L := World.ways.loop; var n := L.near(game.px, game.pz)
	if n.d > 190: return null
	for _q in 6:
		var s: float = n.s + randf_range(-mx, mx); var dir := 1.0 if randf() < .5 else -1.0; var e := L.at(s); var d: Vector2 = e[1] * dir; var lane: float = [2.7, 6.1][randi() % 2]; var p: Vector2 = e[0] + Vector2(-d.y, d.x) * lane; var dist := p.distance_to(Vector2(game.px, game.pz))
		if dist < mn or dist > mx or (dist < 160 and game.on_screen(p.x, p.y)): continue
		if list.any(func(o): return absf(o.x - p.x) < 11 and absf(o.z - p.y) < 11 and o.y > 3): continue
		var c := make(type, p.x, p.y, atan2(d.x, d.y), mode, "", 30.0); c.hd = dir; c.lane = lane; c.cruise = randf_range(20, 27) if type in ["truck", "van"] else randf_range(23, 31); c.vx = d.x * 22; c.vz = d.y * 22; c.a = Vector2i(0, 0); return c
	return null

## 고속도로 본선. 앞차가 느리면 옆 차로로 비키고, 가끔 나들목으로 나간다
func drive_hw(c: Car, dt: float) -> void:
	var L := World.ways.loop; var s := _loop_s(c); var v := c.speed(); var want := c.cruise; var f := c.fwd()
	for o in list:
		if o == c or absf(o.y - c.y) > 2: continue
		var dx := o.x - c.x; var dz := o.z - c.z; var a := dx * f.x + dz * f.y; var side := -dx * f.y + dz * f.x
		if a > 0 and a < 12 + v * 1.1 and absf(side) < 1.9:
			want = minf(want, maxf(0, Vector2(o.vx, o.vz).dot(f) - 1 if a > 9 else 0.0)); c.wait += dt
			if c.wait > .8: c.wait = 0; c.lane = 6.1 if c.lane < 4 else 2.7
			if o == game.car and a < 20: c.honk -= dt; if c.honk <= 0: c.honk = 4; Sfx.play("horn", _near(c) * .4, randf_range(.85, 1.15))
	for q in World.JCT.size(): # 나갈 곳이 가까우면 바깥 차로로
		var g := fposmod((World.ways.jct_s[q] - s) * c.hd, L.length())
		if g < 220 and g > 90 and c.exit != q: c.exit = q; c.out = randf() < .3; if c.out: c.lane = 6.1
		if c.out and c.exit == q and g < 97 and g > 60: c.ways = [World.ways.ramps[q][0 if c.hd > 0 else 1]]; c.mode = "on"; c.leg = 1; c.out = false; return
	var e := L.at(s + c.hd * (7 + v * .6)); var d: Vector2 = e[1] * c.hd; var an := _aim(c, e[0] + Vector2(-d.y, d.x) * c.lane); c.st = clampf(an * 2.0, -1, 1); _throttle(c, want, v, dt)
	if c.y < 3: c.mode = "traffic"; join_lane(c)

## 진출입로를 따라간다. 끝나면 도로나 본선으로 이어진다
func _follow(c: Car, w: World.Way, up: float, dt: float) -> bool:
	var n := w.near(c.x, c.z); var v := c.speed(); var e := w.at(minf(n.s + 4 + absf(v) * .45, w.length())); var an := _aim(c, e[0]); c.st = clampf(an * 2.2, -1, 1); _throttle(c, minf(up, 7.0 if absf(an) > .5 else up), v, dt); return n.s > w.length() - 5

func drive_ramp(c: Car, dt: float) -> void:
	if c.ways.is_empty(): c.mode = "traffic"; join_lane(c); return
	var off := c.leg == 1; var w: World.Way = c.ways[0]
	if _follow(c, w, 13.0 if off else 19.0, dt):
		c.ways = []
		if off: c.mode = "traffic"; join_lane(c)
		else: c.mode = "hw"; c.lane = 6.1; c.cruise = randf_range(21, 29)

## 교차로에서 진입로로 접어든다
func _to_ramp(c: Car, n: Vector2i, _d: Vector2) -> bool:
	for q in World.JCT.size():
		var j: Array = World.JCT[q]
		if (Vector2i(j[1], j[2]) if j[0] else Vector2i(j[2], j[1])) != n: continue
		var T: Vector2 = World.ways.loop.at(World.ways.jct_s[q] + .5)[1]; var f := c.fwd()
		for k in 2:
			var dir := 1.0 if k == 0 else -1.0
			if f.dot(T * dir) > .7 or f.dot(Vector2(-T.y, T.x) * dir) > .7: c.ways = [World.ways.ramps[q][2 + k]]; c.hd = dir; c.mode = "on"; c.leg = 0; return true
	return false

func _cop_loop(c: Car, dt: float, tx: float, tz: float) -> void:
	var L := World.ways.loop; var s := _loop_s(c); var g := fposmod(L.near(tx, tz).s - s, L.length()); c.hd = 1.0 if g < L.length() / 2 else -1.0
	var e := L.at(s + c.hd * 24); var d: Vector2 = e[1] * c.hd; c.path = PackedVector2Array([e[0] + Vector2(-d.y, d.x) * 4.4]); var an := _aim(c, c.path[0]); c.st = clampf(an * 2.2, -1, 1); _throttle(c, 39.0 if absf(an) < .6 else 10.0, c.speed(), dt)

func _cop_down(c: Car, dt: float) -> void:
	if c.ways.is_empty():
		var L := World.ways.loop; var s := _loop_s(c); var bd := 1e9; var bq := 0; var f := c.fwd(); c.hd = 1.0 if f.dot(L.at(s)[1]) > 0 else -1.0
		for q in World.JCT.size(): var g := fposmod((World.ways.jct_s[q] - s) * c.hd, L.length()); if g > 80 and g < bd: bd = g; bq = q
		if bd < 100: c.ways = [World.ways.ramps[bq][0 if c.hd > 0 else 1]]
		else: var e := L.at(s + c.hd * 24); var d: Vector2 = e[1] * c.hd; c.st = clampf(_aim(c, e[0] + Vector2(-d.y, d.x) * 6.1) * 2.2, -1, 1); _throttle(c, 36.0 if bd > 190 else 17.0, c.speed(), dt)
	elif _follow(c, c.ways[0], 15.0, dt) or c.y < 1.0: c.ways = []

func _near_spot() -> Dictionary:
	var best: Dictionary = City.park_spots[randi() % City.park_spots.size()]
	for _q in 12:
		var s: Dictionary = City.park_spots[randi() % City.park_spots.size()]; if absf(s.x - game.px) < 140 and absf(s.z - game.pz) < 140: return s
	return best

func join_lane(c: Car) -> void:
	var e := City.edge_at(c.x, c.z); var f := c.fwd(); var d := Vector2(e.b - e.a)
	c.a = e.a; c.b = e.b
	if f.dot(d) < 0: c.a = e.b; c.b = e.a
	c.leg = 0; _pick_next(c)

func spawn_road(type: String, mode: String, mn: float, mx: float) -> Car:
	for _q in 14:
		var a := Vector2i(World.idx(game.px) + randi_range(-3, 4), World.idx(game.pz) + randi_range(-3, 4)); var d := World.DIRS[randi() % 4]
		if not World.node_ok(a.x, a.y): continue
		var b := World.step(a, d)
		if b == a: continue
		var ln := _lane(a, b); var p: Vector2 = ln[0].lerp(ln[1], randf())
		var dist := p.distance_to(Vector2(game.px, game.pz))
		if dist < mn or dist > mx or (dist < 130 and game.on_screen(p.x, p.y)): continue
		var free := true
		for o in list:
			if absf(o.x - p.x) < 9 and absf(o.z - p.y) < 9: free = false; break
		if not free: continue
		var c := make(type, p.x, p.y, atan2(d.x, d.y), mode, "", 7.0 if maxi(absi(b.x - a.x), absi(b.y - a.y)) > 1 else .5); c.a = a; c.b = b; _pick_next(c)
		c.vx = ln[2].x * 8; c.vz = ln[2].y * 8; return c
	return null

func manage(dt: float) -> void:
	_spawn_t -= dt
	if _spawn_t > 0: return
	_spawn_t = .25
	var tr := 0; var cops := 0; var pk := 0; var hw := 0; var up: bool = game.me.y > 5
	for c in list:
		var d := Vector2(c.x - game.px, c.z - game.pz).length()
		if c == game.car or c.mission or (c.own >= 0 and not c.dead and d < 330): continue
		var seen: bool = game.on_screen(c.x, c.z)
		if (d > 210 and not seen) or d > 270 or (c.dead and c.burn > 14 and not seen) or (c.mode == "police" and game.stars == 0 and d > 100 and not seen and cops > 1): c.gone = true; continue
		if c.mode == "park" and not seen and d > 150: c.gone = true; continue
		match c.mode:
			"traffic": tr += 1
			"hw", "on": hw += 1
			"police": cops += 0 if c.dead else 1
			"park": pk += 1
	list = list.filter(func(c): return not c.gone)
	if hw < (11 if up else 5) * game.traffic_max / 15 and randf() < .7: spawn_hw(TRAFFIC[randi() % TRAFFIC.size()], "hw", 70, 220)
	if tr < (game.traffic_max if not up else 5):
		var r := randf(); spawn_road("sedan" if r < .24 else "hatch" if r < .36 else "suv" if r < .54 else "taxi" if r < .8 else "van" if r < .88 else "truck" if r < .96 else "sport", "traffic", 60, 200)
	if cops < [1, 1, 2, 3, 4, 6][game.stars] and game.unseen < 3:
		var nc := spawn_road("police", "police", 70, 170) if not up else spawn_hw("police", "police", 70, 170)
		if nc: _roles += 1; nc.role = _roles
	_block_t -= .25
	if game.stars >= 3 and _block_t <= 0 and game.car and game.seen: _roadblock()
	if pk < 9:
		var s: Dictionary = _near_spot(); var d := Vector2(s.x - game.px, s.z - game.pz).length()
		if d > 30 and d < 140 and not game.on_screen(s.x, s.z) and not game.near_marker(s.x, s.z):
			for o in list:
				if absf(o.x - s.x) < 8 and absf(o.z - s.z) < 8: return
			var r := randf(); var nc := make("hatch" if r < .2 else "sedan" if r < .45 else "suv" if r < .66 else "sport" if r < .78 else "van" if r < .87 else "truck", s.x, s.z, s.yaw); nc.lock = randf() < .55 or nc.type == "sport"

## 앞길을 순찰차 두 대로 가로막는다. 가운데나 인도로 빠져나갈 틈은 있다
var _roles := 0; var _block_t := 8.0
func _roadblock() -> void:
	var pv := Vector2(game.car.vx, game.car.vz)
	if pv.length() < 11: return
	var d := Vector2i(signi(int(pv.x)), 0) if absf(pv.x) > absf(pv.y) else Vector2i(0, signi(int(pv.y))); var e := City.edge_at(game.px, game.pz); var n: Vector2i = e.b if Vector2(e.b - e.a).dot(Vector2(d)) > 0 else e.a
	if (e.b - e.a).x * d.x + (e.b - e.a).y * d.y == 0: return
	n = World.step(n, d)
	if game.car.y > 3 or World.step(n, d) != n + d: return
	var at := Vector2(City.road(n.x), City.road(n.y)) + Vector2(d) * 24; var r := Vector2(-d.y, d.x); var far := at.distance_to(Vector2(game.px, game.pz))
	if far < 95 or far > 210: return
	for o in list: if absf(o.x - at.x) < 9 and absf(o.z - at.y) < 9 and o.mode != "traffic": return
	for o in list: if absf(o.x - at.x) < 9 and absf(o.z - at.y) < 9: o.gone = true
	list = list.filter(func(c): return not c.gone)
	for s in [-1.0, 1.0]: var p: Vector2 = at + r * s * 3.9; var c := make("police", p.x, p.y, atan2(r.x, r.y) + s * .3, "police"); c.hold = 22; c.a = n; c.b = n + d; _pick_next(c); _roles += 1; c.role = _roles
	_block_t = 24.0 - game.stars * 3; game.hud.toast("앞에 경찰이 길을 막았어요")

func tick(dt: float) -> void:
	manage(dt)
	for c in list:
		if c.alarm > 0:
			var ph := int(c.alarm * 2); c.alarm -= dt; if int(c.alarm * 2) != ph and ph % 2: Sfx.play("horn", _near(c) * .5, 1.25)
		if not c.dead and c != game.car:
			match c.mode:
				"traffic", "flee": drive_lane(c, dt)
				"hw": drive_hw(c, dt)
				"on": drive_ramp(c, dt)
				"race": game.jobs.drive(c, dt)
				"police": drive_police(c, dt)
				_: c.thr = 0; c.brake = 0; c.st = 0
		if c.mode == "park" and absf(c.vx) + absf(c.vz) < .05 and c.grounded: c.hit_t -= dt; continue
		step(c, dt)
	collide_pairs()

# ---------- 그리기 ----------
func draw(night: float) -> void:
	var n := {}; var wi := 0; var bi := 0; var fi := 0
	_beam_mat.albedo_color = Color("#ffe2a8") * (night * .55)
	_light_mat.set_shader_parameter("gain", .75 + night * .9)
	for t in TYPES: n[t] = 0
	var tm := Time.get_ticks_msec(); var si := 0
	for c in list:
		if n[c.type] >= CAP or wi >= CAP * 4: continue
		var b := Basis(Vector3.UP, c.yaw) * Basis(Vector3.RIGHT, c.pitch) * Basis(Vector3.BACK, c.roll); var o := Vector3(c.x, c.y, c.z); var T := Transform3D(b * Basis(Vector3.RIGHT, c.dive), o + Vector3(0, c.bob, 0)); var k: int = n[c.type]; n[c.type] += 1
		var mm: Array = _mm[c.type]
		for m in mm: m.set_instance_transform(k, T); m.set_instance_custom_data(k, c.dmg)
		mm[0].set_instance_color(k, Color("#1d1b1a") if c.dead else c.color.darkened((1 - c.hp / c.spec.hp) * .2))
		var L: float = c.spec.L / 2 * .62; var W: float = c.spec.W / 2 - .07; var wr: float = c.spec.get("wr", 1.0); var base := Basis(Vector3.UP, c.yaw) * Basis(Vector3.RIGHT, c.pitch)
		for q in 4:
			var fr := q < 2; var wb := base
			if fr: wb = wb * Basis(Vector3.UP, -c.steer * .45)
			_wheel.set_instance_transform(wi, Transform3D((wb * Basis(Vector3.RIGHT, c.spin)).scaled_local(Vector3.ONE * wr), o + base * Vector3(W if q % 2 else -W, .33 * wr, L if fr else -L))); wi += 1
		if si < CAP: _blob.set_instance_transform(si, Transform3D(Basis(Vector3.UP, c.yaw) * Basis.from_scale(Vector3(c.spec.W * 1.75, 1, c.spec.L * 1.4)), Vector3(c.x, City.ground(c.x, c.z, c.y) + .04, c.z))); si += 1
		if night > .05 and c.driver and not c.dead and bi < CAP:
			_beam.set_instance_transform(bi, Transform3D(Basis(Vector3.UP, c.yaw) * Basis.from_scale(Vector3(9, 1, 19)), o + b * Vector3(0, .12, c.spec.L / 2 + 7))); bi += 1
		if c.type == "police" and fi < 23:
			var on: bool = c.mode == "police" and game.stars > 0 and not c.dead; var ph := (tm / 130) % 2 == 0
			for sd in 2:
				_flash.set_instance_transform(fi, T * Transform3D(Basis.IDENTITY, Vector3(.3 if sd else -.3, c.spec.h + .06, 0)))
				_flash.set_instance_color(fi, (Color(3, .15, .1) if sd else Color(.15, .3, 3.2)) if on and (sd == 0) == ph else (Color(.5, .08, .06) if sd else Color(.06, .1, .5))); fi += 1
	for t in TYPES:
		for m in _mm[t]: m.visible_instance_count = n[t]
	_blob.visible_instance_count = si; _wheel.visible_instance_count = wi; _beam.visible_instance_count = bi; _flash.visible_instance_count = fi
