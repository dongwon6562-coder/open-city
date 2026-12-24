class_name Deck
## 떠 있는 길의 모양: 상판, 난간, 기둥, 차선, 표지판, 강 위의 현수교. 항상 보이므로 한 번만 만든다.

static func _norm(w: World.Way, i: int) -> Vector2:
	var m := w.p.size() - 1; var a := w.p[i] - w.p[(i - 1) if i > 0 else ((m - 1) if w.closed else 0)]; var b := w.p[(i + 1) if i < m else (1 if w.closed else m)] - w.p[i]; var d := (a.normalized() + b.normalized()).normalized(); return Vector2(-d.y, d.x)

## 이 자리에 비슷한 높이로 이어지는 다른 길이 있나
static func _joins(w: World.Way, v: Vector2, y: float) -> bool:
	for e in World.ways.cells.get(Vector2i(floori(v.x / 21), floori(v.y / 21)), []):
		var o: World.Way = e[0]
		if o == w: continue
		var i: int = e[1]; var ab := o.p[i + 1] - o.p[i]; var L := ab.length(); var d := ab / L; var a := v - o.p[i]; var t := a.dot(d)
		if t < -.3 or t > L + .3 or absf(-a.x * d.y + a.y * d.x) > o.hw: continue
		if absf(lerpf(o.h[i], o.h[i + 1], clampf(t / L, 0, 1)) - y) < 1.1: return true
	return false

static func build(B: Builder) -> void:
	var conc := Color("#b4b0a6"); var dark := Color("#8f8b82"); var wh := Color("#e6e3d8"); var yel := Color("#e8b23a")
	for w in World.ways.list:
		for i in w.p.size() - 1:
			var a := w.p[i]; var b := w.p[i + 1]; var na := _norm(w, i); var nb := _norm(w, i + 1); var ha := w.h[i]; var hb := w.h[i + 1]; var mid := (a + b) / 2; var hm := (ha + hb) / 2; var drop := .03 if w.k == "ramp" else 0.0
			var pt := func(f: float, lat: float, y: float) -> Vector3: var v := a.lerp(b, f) + na.lerp(nb, f) * lat; return Vector3(v.x, lerpf(ha, hb, f) + y, v.y)
			var G := B._b("plain", mid.x, mid.y); var W := w.hw; var s0 := w.s[i] / 8.0; var s1 := w.s[i + 1] / 8.0
			B._b("deck", mid.x, mid.y).face(pt.call(0, W, -drop), pt.call(1, W, -drop), pt.call(1, -W, -drop), pt.call(0, -W, -drop), Color.WHITE, [Vector2(W / 8, s0), Vector2(W / 8, s1), Vector2(-W / 8, s1), Vector2(-W / 8, s0)])
			var uv := [Vector2.ZERO, Vector2.ZERO, Vector2.ZERO, Vector2.ZERO]; var th := 1.15
			if hm > 1.4: G.face(pt.call(1, W, -th), pt.call(0, W, -th), pt.call(0, -W, -th), pt.call(1, -W, -th), dark, uv) # 밑면
			for s: float in [1.0, -1.0]:
				var side: Vector2 = mid + na.lerp(nb, .5) * s * (W + 1.6); var inner: Vector2 = mid + na.lerp(nb, .5) * s * (W - .2)
				var lo := -minf(ha, hb) - .1 if hm < 4.6 else -th; var f := func(p: Vector3, q: Vector3, r: Vector3, t: Vector3, c: Color) -> void: G.face(p, q, r, t, c, uv) if s > 0 else G.face(q, p, t, r, c, uv)
				var bl0 := -ha - .1 if hm < 4.6 else -th; var bl1 := -hb - .1 if hm < 4.6 else -th
				f.call(pt.call(1, s * W, bl1), pt.call(0, s * W, bl0), pt.call(0, s * W, 0), pt.call(1, s * W, 0), conc)
				if hm < .7 or _joins(w, side, hm) or (w.k == "ramp" and _joins(w, inner, hm)): continue
				f.call(pt.call(1, s * W, 0), pt.call(0, s * W, 0), pt.call(0, s * W, .85), pt.call(1, s * W, .85), conc.lightened(.06)); f.call(pt.call(0, s * (W - .3), 0), pt.call(1, s * (W - .3), 0), pt.call(1, s * (W - .3), .85), pt.call(0, s * (W - .3), .85), conc.lightened(.1)); f.call(pt.call(1, s * W, .85), pt.call(0, s * W, .85), pt.call(0, s * (W - .3), .85), pt.call(1, s * (W - .3), .85), conc.lightened(.16))
				if w.k == "span": f.call(pt.call(1, s * (W - .12), 1.35), pt.call(0, s * (W - .12), 1.35), pt.call(0, s * (W - .12), 1.45), pt.call(1, s * (W - .12), 1.45), Color("#4d6a70")); f.call(pt.call(0, s * (W - .14), 1.35), pt.call(1, s * (W - .14), 1.35), pt.call(1, s * (W - .14), 1.45), pt.call(0, s * (W - .14), 1.45), Color("#4d6a70"))
			# 차선
			var M := B._b("mark", mid.x, mid.y); var ln := func(l: float, ww: float, c: Color, f0 := 0.0, f1 := 1.0) -> void: M.face(pt.call(f0, l + ww, .02), pt.call(f1, l + ww, .02), pt.call(f1, l - ww, .02), pt.call(f0, l - ww, .02), c, uv)
			if w.k == "hw":
				ln.call(.35, .07, yel); ln.call(-.35, .07, yel); ln.call(7.75, .07, wh); ln.call(-7.75, .07, wh); 
				if i % 2: ln.call(4.55, .07, wh); ln.call(-4.55, .07, wh)
			elif w.k == "ramp":
				if hm < HHM: ln.call(3.05, .06, wh); ln.call(-3.05, .06, yel)
			else:
				ln.call(.16, .065, yel); ln.call(-.16, .065, yel); ln.call(7.9, .06, wh); ln.call(-7.9, .06, wh)
			# 가운데 분리대
			if w.k == "hw":
				G.face(pt.call(1, .16, 0), pt.call(0, .16, 0), pt.call(0, .1, .8), pt.call(1, .1, .8), conc, uv); G.face(pt.call(1, .1, .8), pt.call(0, .1, .8), pt.call(0, -.1, .8), pt.call(1, -.1, .8), conc.lightened(.12), uv)
				G.face(pt.call(0, -.16, 0), pt.call(1, -.16, 0), pt.call(1, -.1, .8), pt.call(0, -.1, .8), conc, uv)
	_piers(B, World.ways.loop); for w in World.ways.list: if w.k == "span": _piers(B, w)
	_towers(B); _signs(B)

const HHM := 7.98

static func _piers(B: Builder, w: World.Way) -> void:
	var L := w.length(); var s := 14.0; var c := Color("#a5a198")
	while s < L - 8:
		var e := w.at(s); var v: Vector2 = e[0]; var h: float = e[2] - 1.1; var d: Vector2 = e[1]; s += 28.0
		var wet := not World.dry(v.x, v.y, 7)
		if h < 3.4: continue
		if not wet and World.on_grid(v.x, v.y): # 교차로는 비워 둔다
			var fx := absf(fposmod(v.x + 336 + 42, 84) - 42); var fz := absf(fposmod(v.y + 336 + 42, 84) - 42)
			if (fx < 13 and fz < 13) or (absf(d.x) > .1 and absf(d.y) > .1 and minf(fx, fz) < 10): continue
		var g := B._b("plain", v.x, v.y); var n := Vector2(-d.y, d.x); var y0 := -8.0 if wet else 0.0
		g.body([[y0, .85, .85, v.x, v.y], [h - 1.6, .85, .85, v.x, v.y]], c, 4, 12); var wx := absf(n.x) * (w.hw - .8) * 2 + absf(d.x) * 1.7; var wz := absf(n.y) * (w.hw - .8) * 2 + absf(d.y) * 1.7
		if absf(d.x) < .05 or absf(d.y) < .05: g.box(v.x, h - 1.6, v.y, wx, 1.6, wz, c)
		else: g.body([[h - 1.6, 1.6, 1.6, v.x, v.y], [h, 4.2, 4.2, v.x, v.y]], c, 2, 14)
		if not wet: B.circle_col(v.x, v.y, .95, h)

## 강을 건너는 곳마다 두 기둥과 늘어진 쇠줄
static func _towers(B: Builder) -> void:
	var sp := []
	for w in World.ways.list: if w.k == "span": sp.append([w, 0.0, w.length(), 26.0 if w.span % 2 else 31.0, Color("#4d7078") if w.span % 2 else Color("#8a5a48")])
	for z in [World.road(World.HZ0), World.road(World.HZ1)]:
		for x in [-588.0, 336.0]: var a: float = World.ways.loop.near(x + 8, z).s; var b: float = World.ways.loop.near(x + 244, z).s; sp.append([World.ways.loop, minf(a, b), maxf(a, b), 38.0, Color("#5c6f86")])
	for e in sp:
		var w: World.Way = e[0]; var s0: float = e[1]; var L: float = e[2] - s0; var top: float = e[3]; var c: Color = e[4]; var W := w.hw + .5; var tw := [s0 + L * .24, s0 + L * .76]
		for q: float in tw:
			var m := w.at(q); var v: Vector2 = m[0]; var d: Vector2 = m[1]; var n := Vector2(-d.y, d.x)
			for s: float in [1, -1]:
				var p := v + n * s * (W + .7); var g := B._b("plain", p.x, p.y); g.box(p.x, -8, p.y, 2.0 + absf(d.x) * .8, top + 8, 2.0 + absf(d.y) * .8, c); g.box(p.x, top, p.y, 2.6, .8, 2.6, c.lightened(.15)); B.box_col(p.x, p.y, 2.4, 2.4, top); g.box(p.x, -8, p.y, 5, 9.2, 5, Color("#8b867b"))
			for y: float in [m[2] + 7.5, top - 3.0]: B._b("plain", v.x, v.y).box(v.x, y, v.y, absf(n.x) * W * 2 + 1.6, 1.8, absf(n.y) * W * 2 + 1.6, c.darkened(.08))
		for s: float in [1, -1]:
			var pr := Vector3.ZERO
			for q in 49: # 늘어진 줄과 세로줄
				var f := q / 48.0; var at := w.at(s0 + L * f); var n := Vector2(-at[1].y, at[1].x); var v: Vector2 = at[0] + n * s * (W + .1); var hy: float = at[2] + 1.2; var y: float
				if f < .24: y = lerpf(hy + .5, top, pow(f / .24, 1.25))
				elif f > .76: y = lerpf(hy + .5, top, pow((1 - f) / .24, 1.25))
				else: var k := (f - .5) / .26; y = lerpf(hy + 3.0, top, k * k)
				var P := Vector3(v.x, y, v.y); var g := B._b("plain", v.x, v.y)
				if q:
					var h := (P - pr) / 2; var m := (P + pr) / 2; var nn := Vector3(n.x, 0, n.y); for f2: float in [1.0, -1.0]: g.quad(m, h * f2, Vector3(0, .2, 0), nn, c.lightened(.1)); g.quad(m, -h * f2, Vector3(0, .2, 0), -nn, c.lightened(.1))
				if q % 2 == 0 and y > hy + .6: g.box(v.x, hy - .5, v.y, .09, y - hy + .5, .09, Color("#c9ccca"))
				pr = P

## 나들목 앞 초록 표지판과 가로등
static func _signs(B: Builder) -> void:
	var w := World.ways.loop; var L := w.length(); var s := 0.0; var g: Geo
	while s < L:
		var e := w.at(s); var v: Vector2 = e[0]; var n := Vector2(-e[1].y, e[1].x); g = B._b("plain", v.x, v.y); g.box(v.x, e[2], v.y, .18, 9.0, .18, Color("#8d9396"))
		for q: float in [1, -1]: var p := v + n * q * 2.2; g.box(v.x + n.x * q * 1.1, e[2] + 8.9, v.y + n.y * q * 1.1, .12 + absf(n.x) * 2.2, .12, .12 + absf(n.y) * 2.2, Color("#8d9396")); B._b("win", p.x, p.y).quad(Vector3(p.x, e[2] + 8.86, p.y), Vector3(.7, 0, 0), Vector3(0, 0, .7), Vector3.DOWN, Color.WHITE, Vector4(.75, .5, .75, .5))
		s += 42.0
	for k in World.JCT.size():
		for dir: float in [1.0, -1.0]:
			var e := w.at(World.ways.jct_s[k] - dir * 150); var v: Vector2 = e[0]; var d: Vector2 = e[1] * dir; var r := Vector2(-d.y, d.x); g = B._b("plain", v.x, v.y); var c := v + r * 4.6; var hgt: float = e[2]
			g.box((v + r * 8.9).x, 0, (v + r * 8.9).y, .3, hgt + 7.4, .3, Color("#8a9094")); g.box((v + r * 4.6).x, hgt + 7.0, (v + r * 4.6).y, absf(r.x) * 8.8 + .25, .25, absf(r.y) * 8.8 + .25, Color("#8a9094"))
			g.box(c.x, hgt + 5.2, c.y, absf(r.x) * 6.6 + .16, 2.4, absf(r.y) * 6.6 + .16, Color("#1f6b48"))
			if World.ways.loop == w: B.signs.append([Vector3(c.x - d.x * .1, hgt + 6.4, c.y - d.y * .1), atan2(-d.x, -d.y), k])
