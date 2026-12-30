class_name Deck
## 떠 있는 길의 모양: 상판, 난간, 기둥, 차선, 표지판, 강 위의 현수교. 항상 보이므로 한 번만 만든다.

## 길 끝에서는 이어지는 길의 방향까지 섞어서 틈이 없게 한다
static func _norm(w: World.Way, i: int) -> Vector2:
	var m := w.p.size() - 1; var d0 := (w.p[maxi(i, 1)] - w.p[maxi(i, 1) - 1]).normalized(); var d1 := (w.p[mini(i, m - 1) + 1] - w.p[mini(i, m - 1)]).normalized()
	if (i == 0 or i == m) and w.k == "hw":
		var n := w.e.a if i == 0 else w.e.b
		for q: int in World.adj[n]:
			var o := World.edges[q]
			if o == w.e or o.k != "hw": continue
			var f := (o.p[1] - o.p[0]).normalized() if o.a == n else (o.p[-2] - o.p[-1]).normalized() # 교차점에서 나가는 방향
			var into := -f if i == 0 else f
			if into.dot(d0) > .85:
				if i == 0: d0 = into
				else: d1 = into
	var d := (d0 + d1).normalized(); return Vector2(-d.y, d.x)

static func build(B: Builder) -> void:
	var conc := Color("#b4b0a6"); var dark := Color("#8f8b82"); var wh := Color("#e6e3d8"); var yel := Color("#e8b23a")
	for w in World.ways:
		for i in w.p.size() - 1:
			var a := w.p[i]; var b := w.p[i + 1]; var na := _norm(w, i); var nb := _norm(w, i + 1); var ha := w.h[i]; var hb := w.h[i + 1]; var mid := (a + b) / 2; var hm := (ha + hb) / 2; var ga := World.land(a.x, a.y); var gb := World.land(b.x, b.y); var gm := maxf(minf(ga, gb), -9.0); var hi := hm - gm; var drop := .03 if w.k == "ramp" else 0.0
			var pt := func(f: float, lat: float, y: float) -> Vector3: var v := a.lerp(b, f) + na.lerp(nb, f) * lat; return Vector3(v.x, lerpf(ha, hb, f) + y, v.y)
			var G := B._b("plain", mid.x, mid.y); var W := w.hw; var s0 := w.s[i] / 8.0; var s1 := w.s[i + 1] / 8.0
			B._b("deck", mid.x, mid.y).face(pt.call(0, W, -drop), pt.call(1, W, -drop), pt.call(1, -W, -drop), pt.call(0, -W, -drop), Color.WHITE, [Vector2(W / 8, s0), Vector2(W / 8, s1), Vector2(-W / 8, s1), Vector2(-W / 8, s0)])
			var uv := [Vector2.ZERO, Vector2.ZERO, Vector2.ZERO, Vector2.ZERO]; var th := 1.15
			if hi > 1.4: G.face(pt.call(1, W, -th), pt.call(0, W, -th), pt.call(0, -W, -th), pt.call(1, -W, -th), dark, uv) # 밑면
			for s: float in [1.0, -1.0]:
				var side: Vector2 = mid + na.lerp(nb, .5) * s * (W + 1.6); var inner: Vector2 = mid + na.lerp(nb, .5) * s * (W - .2)
				var f := func(p: Vector3, q: Vector3, r: Vector3, t: Vector3, c: Color) -> void: G.face(p, q, r, t, c, uv) if s > 0 else G.face(q, p, t, r, c, uv)
				var solid := hi < 4.6 and w.k != "hw" and gm > 0; var bl0 := minf(ga - ha - 1.0, -.1) if solid else -th; var bl1 := minf(gb - hb - 1.0, -.1) if solid else -th
				f.call(pt.call(1, s * W, bl1), pt.call(0, s * W, bl0), pt.call(0, s * W, 0), pt.call(1, s * W, 0), conc)
				if hi < .7 or World.joins(w, side.x, side.y, hm) or (w.k == "ramp" and World.joins(w, inner.x, inner.y, hm)): continue
				f.call(pt.call(1, s * W, 0), pt.call(0, s * W, 0), pt.call(0, s * W, .85), pt.call(1, s * W, .85), conc.lightened(.06)); f.call(pt.call(0, s * (W - .3), 0), pt.call(1, s * (W - .3), 0), pt.call(1, s * (W - .3), .85), pt.call(0, s * (W - .3), .85), conc.lightened(.1)); f.call(pt.call(1, s * W, .85), pt.call(0, s * W, .85), pt.call(0, s * (W - .3), .85), pt.call(1, s * (W - .3), .85), conc.lightened(.16))
				if w.k == "span": f.call(pt.call(1, s * (W - .12), 1.35), pt.call(0, s * (W - .12), 1.35), pt.call(0, s * (W - .12), 1.45), pt.call(1, s * (W - .12), 1.45), Color("#4d6a70")); f.call(pt.call(0, s * (W - .14), 1.35), pt.call(1, s * (W - .14), 1.35), pt.call(1, s * (W - .14), 1.45), pt.call(0, s * (W - .14), 1.45), Color("#4d6a70"))
			# 차선
			var M := B._b("mark", mid.x, mid.y); var ln := func(l: float, ww: float, c: Color, f0 := 0.0, f1 := 1.0) -> void: M.face(pt.call(f0, l + ww, .02), pt.call(f1, l + ww, .02), pt.call(f1, l - ww, .02), pt.call(f0, l - ww, .02), c, uv)
			if w.k == "hw":
				ln.call(.35, .07, yel); ln.call(-.35, .07, yel); ln.call(7.75, .07, wh); ln.call(-7.75, .07, wh); 
				if i % 2: ln.call(4.55, .07, wh); ln.call(-4.55, .07, wh)
			elif w.k == "ramp":
				if not World.joins(w, mid.x, mid.y, hm): ln.call(3.05, .06, wh); ln.call(-3.05, .06, yel)
			else:
				ln.call(.16, .065, yel); ln.call(-.16, .065, yel); ln.call(W - 2.2, .06, wh); ln.call(-W + 2.2, .06, wh)
			# 가운데 분리대. 땅길과 만나는 끝에서는 돌아 나갈 자리를 비운다
			if w.k == "hw" and not (w.e.sb > 0 and w.s[i + 1] > w.length() - 26):
				G.face(pt.call(1, .16, 0), pt.call(0, .16, 0), pt.call(0, .1, .8), pt.call(1, .1, .8), conc, uv); G.face(pt.call(1, .1, .8), pt.call(0, .1, .8), pt.call(0, -.1, .8), pt.call(1, -.1, .8), conc.lightened(.12), uv)
				G.face(pt.call(0, -.16, 0), pt.call(1, -.16, 0), pt.call(1, -.1, .8), pt.call(0, -.1, .8), conc, uv)
	for w in World.ways: _piers(B, w)
	_towers(B); _signs(B)

static func _piers(B: Builder, w: World.Way) -> void:
	var L := w.length(); var s := 14.0; var c := Color("#a5a198")
	while s < L - 6:
		var e := w.at(s); var v: Vector2 = e[0]; var h: float = e[2] - 1.1; var d: Vector2 = e[1]; s += 14.0 if w.k == "ramp" else 28.0; var gd := World.land(v.x, v.y); var wet := gd < .3
		if h - gd < 3.6: continue
		if not wet: # 땅길 위에는 기둥을 세우지 않고, 옆으로 조금 옮겨 본다
			var ok := World.sdf(v.x, v.y) > 1.6; for t: float in [5.0, -5.0, 9.0, -9.0]:
				if not ok: var u: Array = w.at(clampf(s - 28 + t, 1, L - 1)); if World.sdf(u[0].x, u[0].y) > 1.6: v = u[0]; ok = true
			if not ok: continue
			gd = World.land(v.x, v.y)
		var g := B._b("plain", v.x, v.y); var y0 := -12.0 if wet else gd - 1.0; var r := .85 if w.k != "ramp" else .6; var yaw := atan2(d.x, d.y)
		g.body([[y0, r, r, v.x, v.y], [h - 1.6, r, r, v.x, v.y]], c, 4, 12); var k := g.p.size(); g.box(0, h - 1.6, 0, (w.hw - .8) * 2, 1.6, 1.8, c); var T := Transform3D(Basis(Vector3.UP, yaw), Vector3(v.x, 0, v.y))
		for q in range(k, g.p.size()): g.p[q] = T * g.p[q]; g.n[q] = T.basis * g.n[q]
		if not wet: B.circle_col(v.x, v.y, r + .1, h)

## 강을 건너는 곳마다 두 기둥과 늘어진 쇠줄
static func _towers(B: Builder) -> void:
	var sp := []
	var cs := [Color("#4d7078"), Color("#8a5a48"), Color("#5c6f86"), Color("#6f7a5c")]
	for w in World.ways: if w.k == "span" and w.length() > 75: sp.append([w, 0.0, w.length(), 26.0 + clampf(w.length() / 30, 0, 14), cs[w.e.i % 4]])
	for w in World.ways: # 고속도로가 강을 건너는 구간
		if w.k != "hw": continue
		var a := -1.0; var s := 0.0
		while s < w.length():
			var v: Vector2 = w.at(s)[0]; var wet := World.land(v.x, v.y) < .3
			if wet and a < 0: a = s
			if a >= 0 and (not wet or s + 4 >= w.length()):
				if s - a > 60 and (s - a < 420 or not World.out(v.x, v.y)): sp.append([w, maxf(a - 30, 0), minf(s + 30, w.length()), 44.0, Color("#5c6f86")])
				a = -1.0
			s += 4
	for e in sp:
		var w: World.Way = e[0]; var s0: float = e[1]; var L: float = e[2] - s0; var top: float = e[3]; var c: Color = e[4]; var W := w.hw + .5; var tw := [s0 + L * .24, s0 + L * .76]
		for q: float in tw:
			var m := w.at(q); var v: Vector2 = m[0]; var d: Vector2 = m[1]; var n := Vector2(-d.y, d.x)
			for s: float in [1, -1]:
				var p := v + n * s * (W + .7); var g := B._b("plain", p.x, p.y); g.box(p.x, -12, p.y, 2.4, top + 12, 2.4, c); g.box(p.x, top, p.y, 2.6, .8, 2.6, c.lightened(.15)); B.box_col(p.x, p.y, 2.4, 2.4, top, -20.0); g.box(p.x, -12, p.y, 5, 13.2, 5, Color("#8b867b"))
			for y: float in [m[2] + 7.5, top - 3.0]: var g := B._b("plain", v.x, v.y); var k := g.p.size(); g.box(0, y, 0, W * 2 + 1.6, 1.8, 1.6, c.darkened(.08)); var T := Transform3D(Basis(Vector3.UP, atan2(d.x, d.y)), Vector3(v.x, 0, v.y)); for z in range(k, g.p.size()): g.p[z] = T * g.p[z]; g.n[z] = T.basis * g.n[z]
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

## 고속도로 가로등과 나들목 앞 초록 표지판
static func _signs(B: Builder) -> void:
	for w in World.ways:
		if w.k != "hw": continue
		var L := w.length(); var s := 18.0
		while s < L:
			var e := w.at(s); var v: Vector2 = e[0]; var n := Vector2(-e[1].y, e[1].x); var g := B._b("plain", v.x, v.y); g.box(v.x, e[2], v.y, .18, 9.0, .18, Color("#8d9396"))
			for q: float in [1, -1]: var p := v + n * q * 2.2; Builder._rod(g, Vector3(v.x, e[2] + 8.95, v.y), Vector3(p.x, e[2] + 8.95, p.y), .07, Color("#8d9396")); B._b("win", p.x, p.y).quad(Vector3(p.x, e[2] + 8.86, p.y), Vector3(.7, 0, 0), Vector3(0, 0, .7), Vector3.DOWN, Color.WHITE, Vector4(.75, .5, .75, .5))
			s += 42.0
	for r in World.edges: # 나가는 진출로마다 하나: 고속도로에서 갈라지는 곳 90m 앞
		if r.k != "ramp": continue
		for i: int in World.adj[r.a]:
			var h := World.edges[i]
			if h.k != "hw": continue
			var into: float = -1.0 if h.a == r.a else 1.0; var d0 := h.dir(h.len if into > 0 else 0.0) * into
			if d0.dot(r.dir(0)) < .5 or h.len < 110: continue
			var e := h.way.at(h.len - 90 if into > 0 else 90.0); var v: Vector2 = e[0]; var d: Vector2 = e[1] * into; var rt := Vector2(-d.y, d.x); var y: float = e[2]; var g := B._b("plain", v.x, v.y); var c := v + rt * 4.6; var k := g.p.size()
			g.box(0, y - 1, 0, .3, 8.4, .3, Color("#8a9094")); g.box(-4.3, y + 7.0, 0, 8.8, .25, .25, Color("#8a9094")); g.box(-4.3, y + 5.2, 0, 6.6, 2.4, .16, Color("#1f6b48")); var yaw := atan2(-d.x, -d.y); var o := v + rt * 8.9; var T := Transform3D(Basis(Vector3.UP, yaw), Vector3(o.x, 0, o.y))
			if (T * Vector3(-4.3, 0, 0) - Vector3(c.x, 0, c.y)).length() > 3: T = Transform3D(Basis(Vector3.UP, yaw + PI), Vector3(o.x, 0, o.y))
			for q in range(k, g.p.size()): g.p[q] = T * g.p[q]; g.n[q] = T.basis * g.n[q]
			var x := 0; for j in World.exits.size(): if Vector2(World.exits[j][0], World.exits[j][1]).distance_to(r.p[-1]) < Vector2(World.exits[x][0], World.exits[x][1]).distance_to(r.p[-1]): x = j
			B.signs.append([Vector3(c.x - d.x * .1, y + 6.4, c.y - d.y * .1), yaw, x, World.place_name(r.p[-1].x, r.p[-1].y)])
