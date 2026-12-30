class_name Lives
## 집에 사는 사람의 티: 부잣집(posh), 어질러진 집(messy), 아이 있는 집(kids), 사냥꾼(hunter), 화가(artist), 어르신(old), 보통(plain).
## 방의 색과 물건, 그 집에만 있는 뒤질 것을 정한다. 사람의 반응은 homes.gd. 아이는 어디에도 나오지 않는다

const D = preload("res://scripts/deco.gd")
const ALL := ["plain", "posh", "messy", "kids", "hunter", "artist", "old"]

## 뒤집힌 집에서도 같은 좌표로 놓게 해 주는 손
class Hand:
	var d; var s := 1.0
	func _init(deco, side: float) -> void: d = deco; s = side
	func b(u: float, y: float, v: float, wu: float, h: float, wv: float, c: Color, m := Deco.PLAIN, solid := false) -> void: d.box(u * s, y, v, wu, h, wv, c, m, solid)
	func p(k: String, u: float, v: float, deg := 0.0, y := 0.0, k2 := 1.0, solid := false, c := Color.WHITE) -> void: d.put(k, u * s, v, deg * s, y, c, k2, solid)
	func t(u: float, y: float, v: float, prof: Array, c: Color, m := Deco.PLAIN, seg := 10) -> void: d.turned(u * s, y, v, prof, c, m, seg)
	func soft(u: float, y: float, v: float, wu: float, h: float, wv: float, r: float, c: Color) -> void: d.soft(u * s, y, v, wu, h, wv, r, c)

## 이 집은 누구 집인가. 사는 사람이 모두 나이 들었으면 어르신 집
static func of(r: int, rich: int, old: bool) -> String:
	if old: return "old"
	var q := absi(hash(r * 7 + 1)) % 100
	if rich == 2: return "posh" if q < 55 else "artist" if q < 70 else "kids" if q < 88 else "hunter"
	return "plain" if q < 24 else "messy" if q < 45 else "kids" if q < 65 else "hunter" if q < 80 else "artist"
## 거실과 침실이 트인 집인가
static func wide(r: int, life: String) -> bool: return life == "artist" or life in ["plain", "messy", "hunter"] and absi(hash(r * 11 + 4)) % 2 == 0

static func look(o: Dictionary, life: String, r: int, rich: int) -> void:
	match life:
		"posh": o.w = [D.PLAIN, ["#e8e2d2", "#8fa0a4", "#7a3f3a"][r / 4 % 3]]; o.low = [D.PLAIN, "#ece6da", 1.05]; o.f = [D.PARQUET, ["#8a5f3a", "#5a3a26"][r % 2]]; o.light = "#ffe6c0"
		"messy": o.w = [D.PLASTER, ["#a89c80", "#8f9484", "#a88f7c"][r / 4 % 3]]; o.f = [D.PLANK if r % 2 else D.CARPET, "#6a5844" if r % 2 else "#6b6656"]; o.amb = .44
		"kids": o.w = [D.PLAIN, ["#cfe0e4", "#efe0b8", "#d8e4c8"][r / 4 % 3]]; o.f = [D.LAMINATE, "#b89468"]; o.amb = .54
		"hunter": o.w = [D.PLAIN, ["#77806a", "#9a917c", "#84796e"][r / 4 % 3]]; o.low = [D.WOOD, "#6a4526", 1.3]; o.f = [D.PLANK, "#6e4c2e"]; o.light = "#ffd29a"; o.amb = .46
		"artist": o.w = [D.BRICK if r % 2 else D.PLASTER, "#b9a294" if r % 2 else "#dcd8cc"]; o.f = [D.PLANK, "#9a8468"]; o.light = "#fff0dc"; o.amb = .56
		"old": o.w = [D.PLAIN, ["#d8bfb4", "#bccab0", "#d8cba0"][r / 4 % 3]]; o.low = [D.WOOD, "#7a5232", .95]; o.f = [D.CARPET, ["#6a4a44", "#4e5a48"][r % 2]]; o.light = "#ffd6a4"

## tb 거실 탁자, bd 침대의 자리
static func fill(p: Dictionary, d: Deco, r: int, S: float, L: String, h: Hand, tb: Vector2, bd: Vector2, cur: Color) -> void:
	var g := d.rng; var op: bool = p.open; _common(d, r, S, L, h, op)
	match L:
		"posh": _posh(p, d, r, S, h, tb)
		"messy":
			var cl := ["#3a4a6a", "#8a3a34", "#4a4a4c", "#c8c2b0", "#5a6a4a", "#a87a3a"]
			for e in [[-2.0, 3.6], [-4.6, 4.7], [-1.0, 7.3], [-2.3, 9.1], [.9, 3.2], [-2.6, 7.9], [1.6, 4.9], [-.6, 9.2], [-3.3, 3.1], [-4.9, 7.9], [-5.3, 2.0], [3.6, 7.6], [1.5, .4], [-1.4, 1.3]]:
				if g.randf() < .9: var c := Color(cl[g.randi() % 6]); for q in 3: h.soft(e[0] + g.randf_range(-.16, .16), .0, e[1] + g.randf_range(-.16, .16), g.randf_range(.34, .62), g.randf_range(.05, .13), g.randf_range(.26, .5), .04, c.darkened(q * .1))
			for q in 4: var c := Color("#c8a878") if q % 2 else Color("#d8d0c0"); d.box((tb.x + g.randf_range(-.03, .03)) * S, .43 + q * .045, tb.y + g.randf_range(-.03, .03), .36, .04, .36, c)
			h.b(tb.x + .1, .003, tb.y + .85, .36, .045, .36, Color("#c8a878")); h.b(tb.x + .13, .05, tb.y + .87, .36, .02, .36, Color("#b89868"))
			for q in 9: d.bottle((tb.x + .55 + (q % 5) * .11 - .3) * S, 0.0 if q > 3 else .43, tb.y + (.62 + q * .07 if q > 3 else -.22 + (q % 2) * .1), .24, Color(["#4a2410", "#17351f", "#8a5a14"][q % 3]), Color("#e8dcc0"))
			for q in 3: h.t(3.9 + q * .42, 0, 5.45 - (q % 2) * .1, [[.16, 0.0], [.23, .12], [.21, .3], [.07, .42], [.09, .5], [.0, .5]], Color("#17181a"), D.GLOSS, 10)
			h.p("box", -5.5, 7.2, 12); h.p("box", -5.5, 7.2, 30, .3); h.p("food1", 5.5, .4, 40, .92); h.p("food2", 5.55, 2.0, 10, .92); h.p("books2", -5.0, 9.72, 20, 0, .5)
			for q in 6: h.t(5.45 + (q % 2) * .16, .92, 1.1 + q * .1, [[.05, 0.0], [.1, .012], [.11, .02], [.0, .02]], Color("#d8d4c8").darkened(q * .03), D.GLOSS, 10); h.t(5.45, .94 + q * .014, .55, [[.05, 0.0], [.11, .012], [.0, .012]], Color("#c8c4b4"), D.GLOSS, 10)
			Flats._loot(p, d, (tb.x + (1.0 if not op else .0)) * S, tb.y + (.75 if not op else 1.15), "피자 상자 더미", .3); p.loot[-1].jack = .3
		"kids":
			h.b(-1.9, .006, 3.0, 1.7, .012, 1.5, Color("#5aa0b8"), D.CLOTH); for q in 6: h.b(-2.5 + (q % 3) * .56, .013, 2.65 + (q / 3) * .7, .5, .006, .62, Color(["#e0b040", "#c85a4a", "#5a9a5a"][q % 3]), D.CLOTH)
			for q in 14: h.b(-1.9 + g.randf_range(-.7, .7), .02 + (.07 if q % 5 == 0 else 0.0), 3.0 + g.randf_range(-.55, .55), .07, .07, .07, Color(["#d84a3a", "#e8c040", "#3a7ac8", "#4aa05a"][q % 4]), D.GLOSS)
			_truck(h, -1.3, 3.7, Color("#d8a02a")); h.t(-2.7, .0, 3.9, [[.0, 0.0], [.09, .03], [.13, .13], [.09, .23], [.0, .26]], Color("#c83a3a"), D.GLOSS, 14)
			for q in 5: _doodle(h, .15 + q * .34, 1.25 + (q % 2) * .32, 5.925, q + r)
			_crib(p, d, h, -1.55, 9.5, S)
			_bear(h, -1.55, .42, 9.6, Color("#9a6a3e")); _bear(h, -3.9, .42, .1, Color("#d8c8a8")); h.p("books1", tb.x + .45, tb.y, 60, .47, .7)
			for q in 3: _shoe(h, .72 + (q % 3) * .2, -.72, Color(["#c84a4a", "#3a6ac8", "#e0b040"][q]))
			h.t(-1.0, 0.0, 9.72, [[.07, 0.0], [.08, .01], [.08, .3], [.0, .3]], Color("#e8b8c0"), D.PLAIN, 8)
			Flats._loot(p, d, -1.2 * S, 8.75, "돼지 저금통", .1); p.loot[-1].pig = true; _pig(h, -.78, .30, 9.72)
		"hunter":
			h.b(1.95, 0, -.76, 1.0, 1.95, .4, Color("#4a2f1c"), D.WOOD, true); h.b(1.95, .1, -.555, .9, 1.75, .02, Color("#3f2d1e"), D.CLOTH)
			for q in 4: var u := 1.63 + q * .21; h.b(u, .2, -.53, .045, .48, .05, Color("#5a3820"), D.WOOD); h.b(u, .62, -.53, .03, .3, .05, Color("#2a2c30"), D.METAL); h.b(u, .85, -.53, .02, .78, .025, Color("#26282c"), D.METAL)
			d.glass(1.95 * S, .1, -.49, .9, 1.75, .01, Color(.8, .9, .92, .03)); for e in [-.47, 0.0, .47]: h.b(1.95 + e, .1, -.49, .04, 1.78, .03, Color("#5a3820"), D.WOOD)
			for e in ([[.75, 5.92, 0.0], [-3.5, 5.92, 0.0]] if not op else [[1.24, 7.6, -90.0], [-4.2, 9.96, 0.0]]): _antlers(h, e[0], 1.95, e[1], e[2])
			h.p("chest", -5.5, 7.3, 90, 0, .95, true); h.p("boom", -5.5, 7.3, 90, .67, .55); h.p("crate", 1.75, 5.55 if not op else 9.6, 0, 0, .9, true); h.p("crate", 1.75, 5.55 if not op else 9.6, 14, .27, .85)
			for q in 2: h.t(.95 + q * .24, 0, -.8, [[.07, 0.0], [.075, .2], [.09, .36], [.0, .36]], Color("#4a3a24"), D.LEATHER, 8)
			d.soft(bd.x * S, .545, 9.0 - .35, 1.52, .09, .9, .04, Color("#7a2a26")); for q in 4: h.b(bd.x - .55 + q * .37, .632, 8.65, .06, .006, .9, Color("#22241f"), D.CLOTH)
			Flats._loot(p, d, 1.95 * S, .12, "총장", .5); p.loot[-1].gun = true
		"artist":
			for e in [[-4.9, .0, 20.0, 1.0], [-3.2, -.25, -12.0, .85]]: _easel(h, e[0], e[1], e[2], e[3], r + int(e[0] * 3))
			h.b(-4.0, .004, .2, 3.0, .008, 1.5, Color("#c8c0ac"), D.CLOTH)
			for q in 16: h.b(-4.0 + g.randf_range(-1.4, 1.4), .013, .2 + g.randf_range(-.65, .65), g.randf_range(.03, .12), .002, g.randf_range(.03, .12), Color.from_hsv(g.randf(), .65, .75), D.GLOSS)
			for q in 5: _canvas(h, 1.5 + q * .16, 0, -.86 + q * .03, .7 - .06 * (q % 3), .9 - .1 * (q % 2), r + q * 5)
			for q in 6: h.t(-2.35 + (q % 3) * .1, 0.0, -.65 + (q / 3) * .12, [[.045, 0.0], [.045, .1], [.0, .1]], Color.from_hsv(q / 6.0, .7, .7), D.METAL, 8)
			h.t(5.4, .92, 2.05, [[.05, 0.0], [.06, .1], [.0, .1]], Color("#d8d4c8"), D.GLOSS, 8); h.p("bust", -5.65, 3.9, 90, .0, 1.3); h.p("chess", tb.x, tb.y + .35, 20, .43, .6)
			if op: h.p("stool1", -4.1, 1.0, 0, 0, .8)
			for q in 3: _canvas(h, 1.19, 1.15, 7.0 + q * .95 if op else 6.4 + q, .62, .75, r + q * 3 + 2, 90.0)
			Flats._loot(p, d, -2.45 * S, .35, "완성된 그림", 1.0); p.loot[-1].art = true
		"old":
			h.p("tea", tb.x, tb.y, 0 if not op else 90, .47, .7); h.p("side1", -5.5, 4.55, 90, 0, 1.0, true); h.p("boom", -5.5, 4.55, 90, .6, .6)
			for q in 9: _photo(h, .1 + (q % 5) * .33, 1.2 + (q / 5) * .36 + .05 * (q % 2), 5.925, r + q)
			for q in 4: h.p("plant3", 5.72, .3 + q * .5, q * 40.0, .92, .7); h.p("plant1", 1.7, -.6, 0, 0, .95, true); h.p("plant2", 3.3, -.62, 30, 0, .85, true)
			h.soft(-3.9, .42, .16, .55, .05, .5, .02, Color("#c8a0a0")); for q in 5: h.b(-3.9, .475, -.04 + q * .1, .5, .004, .04, Color(["#8a3a4a", "#d8c890", "#5a7a6a"][q % 3]), D.CLOTH)
			d.soft(bd.x * S, .545, 8.7, 1.52, .09, 1.1, .04, Color("#c8b89a")); for q in 12: h.b(bd.x - .55 + (q % 4) * .37, .633, 8.3 + (q / 4) * .36, .26, .005, .26, Color(["#8a4a4a", "#6a7a5a", "#d0b070", "#5a6a7a"][(q + q / 4) % 4]), D.CLOTH)
			h.t(tb.x + .75, .0, tb.y + .7, [[.14, 0.0], [.2, .1], [.18, .2], [.0, .2]], Color("#8a6a40"), D.CLOTH, 10); for q in 3: h.t(tb.x + .7 + q * .06, .16, tb.y + .66 + (q % 2) * .1, [[.0, 0.0], [.055, .03], [.06, .07], [.0, .12]], Color(["#a84a5a", "#5a7a9a", "#d8c890"][q]), D.CLOTH, 8)
			Flats._loot(p, d, 4.85 * S, 1.75, "과자 통", 1.7); h.t(5.5, .92, 1.45, [[.12, 0.0], [.125, .01], [.125, .1], [.13, .1], [.13, .125], [.0, .13]], Color("#2f4a7a"), D.METAL, 16)

## 어느 집에나 있는 것: 옷걸이, 신발, 벽의 액자, 온도 조절기, 콘센트, 걸레받이 옆 짐
static func _common(d: Deco, r: int, S: float, L: String, h: Hand, op: bool) -> void:
	h.b(-1.25, 1.62, -.975, .9, .1, .03, Color("#6a4a30"), D.WOOD); for q in 4: h.b(-1.58 + q * .22, 1.6, -.94, .02, .05, .06, Color("#c4c8ca"), D.METAL)
	for q in 3: if (r + q) % 3 or L == "messy": var c := Color([["#2f3a4a", "#6a4a34", "#4a5a40"], ["#8a3a34", "#2a2c30", "#b89a68"]][r % 2][q]); h.soft(-1.58 + q * .22, .82 + .1 * (q % 2), -.89, .24, .78 - .1 * (q % 2), .11, .05, c); h.soft(-1.58 + q * .22, 1.42, -.9, .3, .18, .13, .06, c.lightened(.04))
	h.b(-1.25, .0, -.82, .9, .025, .32, Color("#3a3a38"), D.CLOTH); for q in 2: for s in [-1, 1]: h.soft(-1.5 + q * .4 + s * .055, .025, -.8, .09, .08, .27, .03, Color(["#2a2622", "#8a8c90", "#6a4a34"][(r + q) % 3]))
	h.b(1.0, 1.35, -.982, .09, .12, .03, Color("#eceae4")); h.b(-.7, 1.15, -.988, .075, .115, .012, Color("#eceae4")); for e in [[-5.0, -.99], [4.4, -.99]]: h.b(e[0], .3, e[1], .075, .115, .012, Color("#eceae4"))
	if L not in ["hunter", "messy"]: h.p("pic3" if L != "artist" else "pic1", 2.6, -.975, 180, 1.55, .85); h.p("pic1" if r % 2 else "pic2", 3.65, -.975, 180, 1.5, .6)
	if not op and L != "old": h.p("pic2" if r % 2 else "pic3", 1.22, 6.72, -90, 1.4, .55)
	h.b(5.97, 1.42, 4.75, .02, .62, .44, Color("#f0ece0")); h.b(5.955, 1.78, 4.75, .01, .24, .42, Color(["#6a8a9a", "#a87a4a", "#5a7a5a"][r % 3])); for q in 5: for w in 6: h.b(5.956, 1.46 + q * .055, 4.59 + w * .064, .006, .02, .03, Color("#8a8678"))
	if L != "kids": h.b(1.75, .003, 5.0, 1.5, .008, .8, Color(["#7a4a3a", "#4a5a5a", "#6a6a4a"][r % 3]), D.CARPET)

static func _posh(p: Dictionary, d: Deco, r: int, S: float, h: Hand, tb: Vector2) -> void:
	var bk := Color("#101114") if r % 2 else Color("#3a2014") # 피아노
	h.b(2.95, 0, -.7, 1.5, 1.22, .42, bk, D.GLOSS, true); h.b(2.95, .62, -.38, 1.5, .1, .34, bk, D.GLOSS); h.b(2.95, 1.22, -.68, 1.54, .03, .48, bk, D.GLOSS); for s in [-.7, .7]: h.b(2.95 + s, 0, -.27, .07, .62, .07, bk, D.GLOSS)
	h.b(2.95, .721, -.31, 1.36, .012, .17, Color("#f0ece0"), D.GLOSS); for q in 25: if q % 7 != 2 and q % 7 != 6: h.b(2.31 + q * .0535, .734, -.35, .022, .014, .1, Color("#141416"))
	h.p("stool2", 2.95, .2, 0, 0, .8); h.b(2.95, .95, -.46, .5, .3, .02, Color("#f0ece0")); h.p("vase", 3.45, -.7, 0, 1.25, .8); h.p("dlamp", 2.45, -.7, 0, 1.25, .5)
	h.p("wine", tb.x, tb.y - .05, 20, .47, .45)
	h.b(-5.6, 0, 7.05, .5, .95, .5, Color("#e4e0d6"), D.MARBLE, true); h.p("bust", -5.6, 7.05, 90, .95, 1.2)
	h.p("pic3", -5.97, 9.2, 90, 1.5, .8)
	# 금고와 경보기
	h.b(-5.62, 0, 6.42, .56, .7, .56, Color("#33383f"), D.METAL, true); h.b(-5.33, .06, 6.42, .02, .58, .46, Color("#454b54"), D.METAL); h.t(-5.62, .7, 6.42, [[.08, 0.0], [.12, .14], [.06, .3], [.09, .36], [.0, .36]], Color("#3a6a8a"), D.GLOSS, 14)
	h.b(-5.3, .36, 6.3, .05, .1, .1, Color("#c4c8ca"), D.METAL); p.acts.vault = d.w(-4.85 * S, 6.85)
	h.b(1.62, 1.25, -.985, .16, .24, .03, Color("#e8e8e4")); h.b(1.62, 1.38, -.968, .11, .06, .01, Color("#1a2a20")); d.glow(1.62 * S, 1.39, -.96, .09, .035, .004, Color(1.6, .25, .2)); for q in 9: h.b(1.585 + (q % 3) * .035, 1.28 + (q / 3) * .028, -.966, .022, .018, .008, Color("#b8bcbe"))
	p.acts.alarm = d.w(1.55 * S, -.1)
	Flats._loot(p, d, 3.6 * S, .35, "피아노 위 보석함", 1.9)

static func _photo(h: Hand, u: float, y: float, v: float, r: int) -> void:
	var c := Color(["#8a6a3a", "#3a2a1c", "#c8b070"][r % 3]); h.b(u, y, v, .2, .26, .02, c, D.WOOD); h.b(u, y + .03, v - .012, .15, .2, .004, Color("#d8d0b8")); h.b(u - .03 + .03 * (r % 2), y + .05, v - .015, .06, .1, .004, Color(["#4a4438", "#6a5a4a", "#3a4450"][r % 3])); h.b(u - .03 + .03 * (r % 2), y + .15, v - .015, .035, .04, .004, Color("#c8a488"))
static func _doodle(h: Hand, u: float, y: float, v: float, r: int) -> void: # 냉장고에나 붙을 그림: 집, 해, 사람
	var c := Color.from_hsv(fmod(r * .31, 1.0), .6, .8); h.b(u, y, v, .29, .22, .006, Color("#f4f0e4")); h.b(u, y + .02, v - .005, .27, .02, .003, Color("#5aa050")); h.b(u - .06, y + .04, v - .005, .09, .07, .003, c); h.b(u - .06, y + .11, v - .005, .05, .025, .003, c.darkened(.3)); h.b(u + .09, y + .15, v - .005, .04, .04, .003, Color("#f0c030")); h.b(u + .05, y + .04, v - .005, .012, .06, .003, Color("#3a3a6a")); h.b(u + .05, y + .1, v - .005, .03, .03, .003, Color("#e0a888"))
static func _truck(h: Hand, u: float, v: float, c: Color) -> void:
	h.b(u, .05, v, .3, .05, .15, Color("#2a2c30")); h.b(u - .1, .1, v, .09, .1, .14, Color("#c83a2a"), D.GLOSS); h.b(u + .05, .1, v, .2, .08, .15, c, D.GLOSS); for e in [-.1, .1]: for s in [-1, 1]: h.b(u + e, .0, v + s * .07, .08, .08, .03, Color("#141516"))
static func _shoe(h: Hand, u: float, v: float, c: Color) -> void: for s in [-1, 1]: h.soft(u + s * .035, 0, v, .055, .055, .15, .02, c)
static func _bear(h: Hand, u: float, y: float, v: float, c: Color) -> void:
	h.t(u, y, v, [[.05, 0.0], [.09, .04], [.09, .11], [.05, .17], [.07, .2], [.075, .25], [.05, .3], [.0, .31]], c, D.CLOTH, 10); for s in [-1, 1]: h.t(u + s * .055, y + .28, v, [[.0, 0.0], [.028, .02], [.0, .05]], c.darkened(.15), D.CLOTH, 8); h.soft(u + s * .08, y + .0, v - .07, .06, .06, .1, .02, c); h.soft(u + s * .1, y + .09, v - .02, .05, .08, .05, .02, c)
static func _pig(h: Hand, u: float, y: float, v: float) -> void:
	var c := Color("#e88aa0"); h.b(u, 0, v, .42, y, .36, Color("#e8e0d0"), D.PLAIN, false); h.soft(u, y + .05, v, .2, .15, .14, .05, c); h.soft(u - .12, y + .09, v, .05, .06, .06, .02, c.darkened(.12)); for e in [-.06, .06]: for s in [-.04, .04]: h.b(u + e, y, v + s, .03, .06, .03, c.darkened(.1)); h.b(u + .02, y + .199, v, .05, .003, .012, Color("#3a1a20"))
static func _crib(_p: Dictionary, d: Deco, h: Hand, u: float, v: float, S: float) -> void:
	var c := Color("#e4dcc8"); h.b(u, .28, v, 1.1, .1, .62, Color("#f0ece4"), D.CLOTH); d.block(u * S, v, 1.15, .7, .9); d.shade(u * S, v, 1.15, .7, .5)
	for s in [-1, 1]: h.b(u, .84, v + s * .33, 1.16, .05, .04, c, D.WOOD); h.b(u, .22, v + s * .33, 1.16, .05, .04, c, D.WOOD); for q in 9: h.b(u - .5 + q * .125, .25, v + s * .33, .022, .6, .022, c, D.WOOD)
	for s in [-1, 1]: h.b(u + s * .56, 0, v, .05, .95, .7, c, D.WOOD)
static func _antlers(h: Hand, u: float, y: float, v: float, deg: float) -> void: # 벽에 건 사슴뿔
	var a := absf(deg) > 45; var n := Vector2(signf(deg), 0) if a else Vector2(0, -1); var c := Color("#c8b48a")
	var at := func(o: float, up: float, off: float, wd: float, hh: float, th: float, col: Color, m: int) -> void: h.b(u + n.x * off + (0.0 if a else o), y + up, v + n.y * off + (o if a else 0.0), th if a else wd, hh, wd if a else th, col, m)
	at.call(0.0, -.16, .02, .26, .34, .03, Color("#4a2c18"), D.WOOD); at.call(0.0, -.04, .06, .1, .12, .08, Color("#d8ccb0"), D.PLAIN)
	for s in [-1, 1]: for q in 6: at.call(s * (.06 + q * .05), .05 + q * q * .011, .08 + q * .012, .06, .035 + q * .008, .025, c, D.PLAIN); if q in [2, 3, 5]: at.call(s * (.07 + q * .05), .07 + q * q * .011, .1 + q * .012, .022, .15, .022, c.darkened(.1), D.PLAIN)
static func _canvas(h: Hand, u: float, y: float, v: float, w: float, ht: float, r: int, deg := 0.0) -> void: # 색면 그림
	var a := deg > 45; var hue := fmod(r * .237, 1.0); var n := -1.0 if a else 1.0
	h.b(u, y, v, .03 if a else w, ht, w if a else .03, Color.from_hsv(hue, .18, .88), D.CLOTH)
	for q in 5: var k := absi(hash(r * 5 + q)); var ww := w * (.18 + (k % 40) * .01); var hh := ht * (.12 + (k / 40 % 40) * .01); var o := ((k / 1600 % 100) / 100.0 - .5) * (w - ww); h.b(u - (.017 + q * .001 if a else 0.0) + (0.0 if a else o), y + (ht - hh) * ((k / 99 % 100) / 100.0), v + (o if a else n * (.017 + q * .001)), .003 if a else ww, hh, ww if a else .003, Color.from_hsv(fmod(hue + (k % 3) * .33 + .08 * q, 1.0), .55 + .06 * q, .45 + (k % 5) * .1), D.CLOTH)
static func _easel(h: Hand, u: float, v: float, _deg: float, k: float, r: int) -> void:
	var c := Color("#9a7448"); for s in [-1, 1]: h.b(u + s * .3 * k, 0, v + .02, .04, 1.65 * k, .04, c, D.WOOD)
	h.b(u, 0, v - .35, .04, 1.5 * k, .04, c, D.WOOD); h.b(u, .62 * k, v + .06, .8 * k, .04, .1, c, D.WOOD); h.b(u, 1.6 * k, v, .66 * k, .04, .04, c, D.WOOD); _canvas(h, u, .66 * k, v + .07, .78 * k, .88 * k, r); h.d.shade(u * h.s, v, .7, .6, .4)
