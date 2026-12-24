class_name Furnish
## 들어가는 건물의 안: 종류마다 벽 색과 가구, 손님 자리, 할 일의 자리를 정한다. rooms.gd가 빈 방을 짓고 여기서 채운다.
## 방 좌표: u는 옆(-5.9~5.9), v는 안쪽(0~10). box(통, u, y, v, 폭, 높이, 깊이, 색, 막나)

const LOOK := { # 벽, 바닥, 천장, 띠
	mart = ["#cfcabb", "#b9b6ac", "#c9c5b8", "#1f8f86"], gem = ["#2c3a4a", "#6b5a48", "#26313d", "#b8935a"], bar = ["#3d2a24", "#4a3426", "#2a2220", "#8a5a34"], food = ["#d9cdb4", "#a8483c", "#d8d2c2", "#b8322c"],
	wear = ["#d8d4cc", "#8f7a62", "#d2cec6", "#23262c"], gun = ["#7a7466", "#5f5a50", "#6a665c", "#4a5a3a"], home = ["#b9b2a2", "#7a5c40", "#cfcabd", "#8f8874"], lobby = ["#b8b2a6", "#6d6a66", "#c4c0b6", "#8a7448"],
	clinic = ["#cfdad8", "#a9b8b6", "#d6dcda", "#4a9aa0"], cops = ["#a9b2b8", "#7c8288", "#b9bec2", "#2f4a73"]}
const SIGN := {bar = ["THE LANTERN", "RED DOOR", "DOCK NINE", "THE BLUE ROOM", "O'MALLEY'S", "THE ANCHOR", "THE TAPROOM", "LINDEN LOUNGE", "HILLSIDE PUB", "CANNERY HOUSE"], food = ["ROSIE'S DINER", "HILLTOP BURGER", "LIGHTHOUSE PIZZA", "OAKRIDGE DINER", "SQUARE HOT DOG", "CANNERY PIZZA", "CORAL FRY SHACK"], wear = ["WAVE CLOTHING", "SECOND LIFE", "FIFTH THREAD"], gun = ["HARDWARE", "TOOLS & AMMO"], lobby = ["RECEPTION"], clinic = ["CITY CLINIC"], cops = ["POLICE  ·  FRONT DESK"], home = [""]}
const GOODS := ["#e8502f", "#ffc22e", "#3f8f6b", "#4a86c8", "#e88fb0", "#f4efe2", "#8c5ac8", "#d9822b"]

static func has_back(k: String) -> bool: return k not in ["home", "lobby", "clinic", "cops"] ## 금고가 있는 뒷방

static func fill(p: Dictionary, w: Callable, box: Callable, g: Geo, lit: Geo, gl: Geo, rg: RandomNumberGenerator) -> void:
	p.seats = []; p.acts = {}; p.aisle = w.call(0.0, 1.4)
	var seat := func(u: float, v: float, tu: float, tv: float, h: float) -> void: var a: Vector2 = w.call(u, v); var b: Vector2 = w.call(tu, tv); p.seats.append([a, atan2(b.x - a.x, b.y - a.y), h])
	var stool := func(u: float, v: float, c: Color) -> void: box.call(g, u, 0, v, .1, .62, .1, Color("#8b9096")); box.call(g, u, .62, v, .38, .09, .38, c); box.call(g, u, 0, v, .36, .04, .36, Color("#6a6f75"))
	var table := func(u: float, v: float, c: Color, ww := .8) -> void: box.call(g, u, 0, v, .1, .7, .1, Color("#4a4e54")); box.call(g, u, 0, v, .5, .04, .5, Color("#4a4e54")); box.call(g, u, .7, v, ww, .05, .8, c, true)
	var plant := func(u: float, v: float) -> void:
		box.call(g, u, 0, v, .4, .42, .4, Color("#8a5a44"), true); for q in 7: box.call(g, u + rg.randf_range(-.24, .24), .42 + q * .1, v + rg.randf_range(-.24, .24), .2, .34, .2, Color("#4f7a44").darkened(rg.randf() * .3))
	var frame := func(u: float, y: float, v: float, wu: float, h: float, wv: float) -> void: # 벽에 건 그림
		var side := wu < wv; box.call(g, u, y, v, wu, h, wv, Color("#2a241e")); var qh := (h - .12) / 4
		for q in 4: box.call(g, u - (signf(u) * .02 if side else 0.0), y + .06 + q * qh, v - (0.0 if side else .02), wu if side else wu - .12, qh, wv - .12 if side else wv, Color.from_hsv(rg.randf(), .35, .55 + rg.randf() * .3))
	match p.k:
		"bar":
			var wd := Color("#5c3a24"); box.call(g, 2.6, 0, 5.6, 6.2, 1.05, .6, wd, true); box.call(g, 2.6, 1.05, 5.6, 6.4, .07, .76, Color("#7a4a2a")); box.call(g, 2.6, .12, 5.2, 6.0, .06, .08, Color("#c9a24a"))
			for lv in 3: # 술병 선반
				box.call(g, 2.6, 1.25 + lv * .48, 7.12, 5.8, .04, .34, Color("#3a261a")); box.call(lit, 2.6, 1.235 + lv * .48, 7.26, 5.7, .02, .03, Color(1.5, .95, .45))
				for m in 26: var h := rg.randf_range(.2, .33); var c := Color(["#6a3a1a", "#2f5a34", "#c9a24a", "#8fb0b8", "#7a1f1f", "#d8d4c4"][rg.randi() % 6]); box.call(g, -.2 + m * .22, 1.29 + lv * .48, 7.1, .085, h, .085, c); box.call(g, -.2 + m * .22, 1.29 + lv * .48 + h, 7.1, .035, .08, .035, c.darkened(.3))
			for q in 6: stool.call(-.1 + q * 1.0, 4.95, Color("#7a1f1f")); seat.call(-.1 + q * 1.0, 4.95, -.1 + q * 1.0, 6.0, .72)
			for q in 3: # 벽 쪽 자리
				var v := 1.6 + q * 2.1; box.call(g, -5.3, 0, v - .72, .95, .46, .5, Color("#5a1f1c"), true); box.call(g, -5.3, .46, v - .93, .95, .75, .12, Color("#5a1f1c")); box.call(g, -5.3, 0, v + .72, .95, .46, .5, Color("#5a1f1c"), true); box.call(g, -5.3, .46, v + .93, .95, .75, .12, Color("#5a1f1c")); table.call(-5.25, v, Color("#6b452c"), .9)
				seat.call(-5.2, v - .68, -5.2, v, .5); seat.call(-5.2, v + .68, -5.2, v, .5); box.call(lit, -5.2, .76, v, .08, .12, .08, Color(2.4, 1.3, .5))
			box.call(g, -1.9, 0, 2.6, 1.5, .78, 2.6, Color("#4a2e1c"), true); box.call(g, -1.9, .78, 2.6, 1.36, .03, 2.46, Color("#2f7a56")); for s in [-1, 1]: box.call(g, -1.9 + s * .72, .78, 2.6, .1, .09, 2.6, Color("#5c3a24")); box.call(g, -1.9, .78, 2.6 + s * 1.27, 1.5, .09, .1, Color("#5c3a24")) # 당구대
			for q in 7: box.call(g, -1.9 + rg.randf_range(-.5, .5), .81, 2.6 + rg.randf_range(-1, 1), .06, .06, .06, Color(GOODS[rg.randi() % 8]))
			box.call(lit, -1.9, 2.1, 2.6, .5, .06, 1.7, Color(1.5, 1.2, .7)); box.call(g, -1.9, 2.16, 2.6, .6, .1, 1.8, Color("#1f3a2c"))
			for e in [[5.95, 1.7, 1.2, Color(2.4, .4, .5)], [5.95, 1.7, 3.0, Color(.3, 1.6, 2.2)]]: box.call(lit, e[0], e[1], e[2], .03, .06, 1.1, e[3]); box.call(lit, e[0], e[1] + .5, e[2], .03, .06, 1.1, e[3]); for s in [-1, 1]: box.call(lit, e[0], e[1], e[2] + s * .55, .03, .56, .06, e[3])
			p.clerk = w.call(3.0, 6.45); p.till = w.call(4.95, 4.7); p.reg = Vector2(4.95, 5.6)
		"food":
			box.call(g, 1.4, 0, 5.2, 8.6, 1.0, .6, Color("#c9c4b6"), true); box.call(g, 1.4, 1.0, 5.2, 8.8, .07, .74, Color("#b8322c")); for q in 9: box.call(g, -2.6 + q * 1.0, .1, 4.88, .9, .8, .03, Color("#d8d4c8") if q % 2 else Color("#b8322c"))
			for q in 7: stool.call(-2.2 + q * 1.0, 4.45, Color("#b8322c")); seat.call(-2.2 + q * 1.0, 4.45, -2.2 + q * 1.0, 6.0, .72)
			box.call(g, 1.0, 1.0, 7.25, 5.4, 1.3, .1, Color("#8b9096")); box.call(lit, 1.0, 1.15, 7.18, 5.0, .95, .02, Color(.9, .75, .5)); box.call(g, 1.0, 1.02, 7.0, 5.4, .06, .4, Color("#b9bec2")); for q in 4: box.call(g, -.8 + q * 1.1, 1.08, 7.0, .3, .04, .3, Color("#efece4")); box.call(g, -.8 + q * 1.1, 1.12, 7.0, .2, .1, .2, Color("#b0763a"))
			for q in 3: # 메뉴판
				box.call(g, -1.2 + q * 2.2, 2.42, 7.28, 2.0, .5, .05, Color("#23211f")); for m in 3: box.call(lit, -1.6 + q * 2.2, 2.52 + m * .12, 7.24, .9, .035, .01, Color(1.3, 1.2, .9)); box.call(lit, -.5 + q * 2.2, 2.52 + m * .12, 7.24, .2, .035, .01, Color(1.6, .8, .3))
			for q in 3:
				var v := 1.4 + q * 2.1; for s in [-1, 1]: box.call(g, -5.25, 0, v + s * .74, 1.0, .46, .5, Color("#a8322c"), true); box.call(g, -5.25, .46, v + s * .95, 1.0, .7, .12, Color("#a8322c")); seat.call(-5.15, v + s * .7, -5.15, v, .5)
				table.call(-5.2, v, Color("#d8d4c8"), .95); box.call(g, -5.55, .75, v, .07, .16, .07, Color("#b8322c")); box.call(g, -5.45, .75, v + .1, .07, .14, .07, Color("#e0b030"))
			for q in 2: table.call(1.2 + q * 2.6, 2.0, Color("#d8d4c8")); for s in [-1, 1]: box.call(g, 1.2 + q * 2.6 + s * .75, 0, 2.0, .42, .46, .42, Color("#8b9096")); box.call(g, 1.2 + q * 2.6 + s * .95, .46, 2.0, .05, .45, .42, Color("#a8322c")); seat.call(1.2 + q * 2.6 + s * .72, 2.0, 1.2 + q * 2.6, 2.0, .5)
			p.clerk = w.call(3.4, 6.1); p.till = w.call(5.0, 4.3); p.reg = Vector2(5.0, 5.2)
		"wear":
			var cs := ["#c9543c", "#2f6f7d", "#e4d6b8", "#39434d", "#8a9a5b", "#d99a3a", "#6b4a68", "#efece4"]
			for row in 3: # 옷걸이
				for s in 2:
					var u := -3.6 + row * 2.4; var v := 2.0 + s * 2.4; box.call(g, u, 1.42, v, .05, .05, 1.7, Color("#b9bec2")); for e in [-1, 1]: box.call(g, u, 0, v + e * .85, .05, 1.45, .05, Color("#b9bec2")); box.call(g, u, 0, v + e * .85, .6, .04, .06, Color("#b9bec2"))
					var c := Color.WHITE
					for m in 13:
						if m % 4 == 0: c = Color(cs[rg.randi() % 8])
						box.call(g, u, .55, v - .74 + m * .122, .5, .86, .075, c.darkened(rg.randf() * .12), m == 6)
			for lv in 4: # 벽 선반에 갠 옷
				box.call(g, -5.75, .5 + lv * .55, 4.0, .4, .04, 5.4, Color("#a8875c")); for m in 13: for t in 2 + rg.randi() % 2: box.call(g, -5.72, .54 + lv * .55 + t * .08, 1.6 + m * .4, .32, .07, .3, Color(cs[rg.randi() % 8]))
			for q in 2: box.call(g, 5.95, .3, 1.4 + q * 1.5, .04, 2.0, .9, Color("#3a3f45")); box.call(gl, 5.92, .36, 1.4 + q * 1.5, .02, 1.88, .8, Color(.8, .9, .95, .75)) # 거울
			box.call(g, 4.2, 0, 5.4, 2.6, 1.0, .7, Color("#6b4a30"), true); box.call(g, 4.2, 1.0, 5.4, 2.7, .05, .8, Color("#efe9dc")); p.clerk = w.call(4.0, 6.3); p.till = w.call(3.6, 4.6); p.reg = Vector2(4.8, 5.4)
			seat.call(-2.4, 3.2, -3.6, 3.2, 0.0); seat.call(.2, 1.2, .2, 3.0, 0.0); seat.call(5.0, 1.6, 5.9, 1.6, 0.0)
		"gun":
			box.call(g, 1.6, 0, 5.4, 8.0, .95, .75, Color("#5c4a34"), true); box.call(gl, 1.6, .95, 5.4, 7.9, .1, .7, Color(.8, .9, 1, .3)); for q in 14: box.call(g, -2.0 + q * .55, .9, 5.3 + rg.randf() * .2, .26, .05, .1, Color("#2a2d31"))
			box.call(g, 1.6, .9, 7.28, 8.2, 1.7, .05, Color("#8a7a5c"))
			for r in 3: for q in 6: box.call(g, -1.6 + q * 1.25, 1.15 + r * .5, 7.22, .95, .06, .05, Color("#24272b")); box.call(g, -1.95 + q * 1.25, 1.08 + r * .5, 7.22, .3, .14, .05, Color("#5a3a22")); box.call(g, -1.5 + q * 1.25, 1.05 + r * .5, 7.22, .06, .12, .05, Color("#24272b"))
			for row in 2: box.call(g, -4.2 + row * 2.6, 0, 2.6, .7, 1.4, 3.2, Color("#6a665c"), true); for lv in 3: for s in [-1, 1]: for m in 12: box.call(g, -4.2 + row * 2.6 + s * .3, .15 + lv * .42, 1.2 + m * .26, .18, .16 + rg.randf() * .14, .18, Color(["#b8322c", "#d8a21f", "#4a5a3a", "#6b7076", "#2f4a73"][rg.randi() % 5]))
			for q in 3: box.call(g, 5.2, q * .42, 1.8, .9, .4, 1.3, Color("#5a6440").darkened(q * .08), q == 0)
			p.clerk = w.call(2.0, 6.4); p.till = w.call(2.0, 4.5); p.reg = Vector2(4.6, 5.4); seat.call(-1.4, 4.4, -1.4, 7.0, 0.0)
		"home":
			box.call(g, -4.3, 0, 7.6, 2.0, .42, 2.5, Color("#5c4030"), true); box.call(g, -4.3, .42, 7.6, 1.9, .2, 2.4, Color("#e6e2d8")); box.call(g, -4.3, .5, 7.1, 1.96, .18, 1.5, Color("#3f5a78")); for s in [-1, 1]: box.call(g, -4.3 + s * .45, .6, 8.5, .7, .16, .42, Color("#f2efe8")); 
			box.call(g, -4.3, 0, 8.92, 2.1, 1.15, .1, Color("#4a3326")); box.call(g, -2.8, 0, 8.6, .5, .5, .5, Color("#6b4a30"), true); box.call(lit, -2.8, .62, 8.6, .22, .26, .22, Color(2.0, 1.5, .9)); box.call(g, -2.8, .5, 8.6, .06, .14, .06, Color("#c9a24a"))
			box.call(g, .4, 0, 9.6, 2.6, 2.3, .7, Color("#7a5c40"), true); for q in 4: box.call(g, -.55 + q * .64, .08, 9.23, .6, 2.1, .03, Color("#8a6a4a")); box.call(g, -.35 + q * .64, 1.0, 9.2, .03, .2, .03, Color("#c9a24a")) # 옷장
			box.call(g, 3.4, .01, 3.6, 3.6, .02, 2.8, Color("#8a4a3a")); box.call(g, 5.2, 0, 3.6, .9, .42, 2.4, Color("#5b6670"), true); box.call(g, 5.6, .42, 3.6, .25, .5, 2.4, Color("#5b6670")); for s in [-1, 1]: box.call(g, 5.2, .42, 3.6 + s * 1.12, .9, .22, .2, Color("#5b6670")); box.call(g, 5.35, .44, 3.6 + s * .6, .3, .32, .34, Color("#c98a3a"))
			table.call(3.5, 3.6, Color("#6b4a30"), .7); box.call(g, 1.7, 0, 3.6, .4, .5, 1.6, Color("#3a3f45"), true); box.call(g, 1.7, .52, 3.6, .06, .8, 1.4, Color("#15171b")); box.call(lit, 1.74, .57, 3.6, .02, .7, 1.3, Color(.35, .5, .75)) # 텔레비전
			box.call(g, -5.5, 0, 2.2, .75, .92, 3.4, Color("#c9c4b6"), true); box.call(g, -5.5, .92, 2.2, .8, .05, 3.5, Color("#4a4640")); box.call(g, -5.5, 0, 4.4, .75, 1.9, .8, Color("#b9bec2"), true); for q in 3: box.call(g, -5.72, 1.6, 1.1 + q * 1.1, .4, .7, 1.05, Color("#c9c4b6"))
			for q in 4: box.call(g, -5.5 + (q % 2) * .26 - .13, .97, 1.4 + (q / 2) * .26, .17, .02, .17, Color("#1b1d20"))
			table.call(-3.0, 2.2, Color("#8a6a4a"), 1.0); for s in [-1, 1]: box.call(g, -3.0 + s * .85, 0, 2.2, .42, .46, .42, Color("#6b4a30")); box.call(g, -3.0 + s * 1.04, .46, 2.2, .05, .5, .42, Color("#6b4a30"))
			frame.call(5.97, 1.4, 3.6, .04, .8, 1.3); frame.call(-2.4, 1.5, 9.98, .9, .7, .04); plant.call(5.3, 6.6); plant.call(1.9, 6.0)
			box.call(lit, 5.985, 1.1, 8.3, .02, 1.2, 1.5, Color(.7, .85, 1.0)); for s in [-1, 0, 1]: box.call(g, 5.96, 1.05, 8.3 + s * .75, .04, 1.3, .07, Color("#efece4")); box.call(g, 5.96, 1.68, 8.3, .04, .05, 1.5, Color("#efece4"))
			p.acts = {bed = w.call(-2.9, 7.2), closet = w.call(.4, 8.6), garage = w.call(4.9, 8.4)}; box.call(g, 5.0, 0, 9.95, 1.0, 2.1, .06, Color("#5c4030"))
		"lobby":
			box.call(g, 0, 0, 6.4, 4.4, 1.1, .8, Color("#3a3632"), true); box.call(g, 0, 1.1, 6.4, 4.6, .06, .95, Color("#cfcabd")); box.call(lit, 0, .2, 5.97, 4.2, .04, .02, Color(1.8, 1.4, .8))
			for q in 3: box.call(g, -3.6 + q * 3.6, 0, 9.95, 1.7, 2.4, .1, Color("#8b8578")); for s in [-1, 1]: box.call(g, -3.6 + q * 3.6 + s * .4, 0, 9.88, .76, 2.25, .05, Color("#b9b4a6")); box.call(lit, -3.6 + q * 3.6, 2.5, 9.9, .3, .1, .04, Color(2.0, .9, .3))
			for s in [-1, 1]: box.call(g, s * 4.6, 0, 2.6, 1.0, .42, 2.4, Color("#4a4e54"), true); box.call(g, s * 5.0, .42, 2.6, .25, .45, 2.4, Color("#4a4e54")); seat.call(s * 4.5, 2.0, 0, 2.0, .5); seat.call(s * 4.5, 3.2, 0, 3.2, .5); plant.call(s * 5.2, .3); plant.call(s * 5.3, 5.2); frame.call(s * 5.97, 1.3, 2.6, .04, 1.0, 1.8); box.call(g, s * 2.6, .01, 2.6, 1.8, .02, 3.6, Color("#5a3a34"))
			p.clerk = w.call(0, 7.3); p.till = w.call(0, 5.4); p.reg = Vector2(1.2, 6.4); seat.call(-3.6, 9.0, -3.6, 9.9, 0.0); seat.call(3.2, 8.8, 3.6, 9.9, 0.0)
		"clinic":
			box.call(g, 2.8, 0, 6.2, 4.4, 1.05, .7, Color("#d8dedc"), true); box.call(g, 2.8, 1.05, 6.2, 4.6, .05, .85, Color("#4a9aa0")); box.call(lit, 2.8, 1.8, 9.98, .9, .28, .02, Color(2.2, .4, .4)); box.call(lit, 2.8, 1.5, 9.98, .28, .9, .02, Color(2.2, .4, .4))
			for q in 3: var v := 2.6 + q * 2.6; box.call(g, -4.6, .5, v, 2.0, .16, .9, Color("#efece4"), true); box.call(g, -4.6, 0, v, 1.8, .5, .7, Color("#9aa4a8")); box.call(g, -5.45, .66, v, .34, .12, .6, Color("#d8e2e4")); box.call(g, -4.2, .66, v, 1.1, .05, .92, Color("#8fc0c4")); box.call(g, -5.7, .9, v + .8, .1, 1.1, .1, Color("#b9bec2")); box.call(lit, -5.9, 1.3, v - .7, .03, .3, .42, Color(.3, 1.4, .8)); box.call(g, -3.4, 0, v + 1.3, .04, 2.0, .04, Color("#b9bec2")); box.call(g, -4.7, .4, v + 1.3, 2.5, 1.6, .03, Color("#a9c8cc"))
			for q in 4: box.call(g, 1.6 + q * .9, 0, 1.4, .5, .46, .5, Color("#4a9aa0"), true); box.call(g, 1.6 + q * .9, .46, 1.18, .5, .5, .06, Color("#4a9aa0")); seat.call(1.6 + q * .9, 1.45, 1.6 + q * .9, 4.0, .5)
			p.clerk = w.call(2.8, 7.0); p.till = w.call(2.8, 5.3); p.reg = Vector2(4.2, 6.2); plant.call(5.4, 3.2); p.acts = {heal = w.call(2.8, 5.3)}
		"cops":
			box.call(g, 0, 0, 5.8, 7.0, 1.2, .7, Color("#5c4a38"), true); box.call(g, 0, 1.2, 5.8, 7.2, .06, .85, Color("#3a2e24")); box.call(g, 0, 1.5, 9.97, 1.5, 1.5, .03, Color("#2f4a73")); box.call(g, 0, 1.9, 9.94, .8, .8, .03, Color("#c9a24a"))
			for q in 3: box.call(g, -4.2 + q * 4.2, 0, 8.4, 1.6, .74, .8, Color("#7a7f84"), true); box.call(g, -4.2 + q * 4.2, .78, 8.5, .5, .36, .05, Color("#23262c")); box.call(lit, -4.2 + q * 4.2, .82, 8.53, .44, .28, .01, Color(.4, .6, .9))
			for s in [-1, 1]: for q in 3: box.call(g, s * 5.5, 0, 1.2 + q * .8, .5, .46, .55, Color("#3d5a80"), true); seat.call(s * 5.4, 1.2 + q * .8, 0, 1.2 + q * .8, .5)
			for q in 4: box.call(g, -5.97, 1.2, 4.0 + q * .5, .02, .5, .38, Color("#e8e2d0")); box.call(g, -5.95, 1.42, 4.0 + q * .5, .02, .2, .2, Color("#6a5a4a"))
			p.clerk = w.call(0, 6.7); p.till = w.call(0, 4.9); p.reg = Vector2(1.6, 5.8); p.acts = {fine = w.call(0, 4.9)}; plant.call(5.3, 4.4)
