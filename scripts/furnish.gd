class_name Furnish
## 들어가는 건물의 안: 종류마다 크기, 벽과 바닥, 가구, 손님 자리, 할 일의 자리를 정한다. 짓는 도구는 deco.gd
## 방 좌표: u는 옆, v는 안쪽(문이 0). 돈이 있는 뒷방은 v 7.4의 벽 너머에 있다

const SIZE := {home = [12.0, 11.0, 2.9], lobby = [14.0, 12.0, 4.2], clinic = [13.0, 12.0, 3.0], cops = [13.0, 12.0, 3.4], cafe = [11.0, 11.0, 3.3], wash = [11.0, 12.0, 3.0], barber = [9.5, 10.0, 3.1], gym = [15.0, 14.0, 4.0], church = [13.0, 22.0, 8.0], books = [15.0, 15.0, 4.2], arcade = [12.0, 14.0, 3.2], hotel = [15.0, 13.0, 4.4], museum = [16.0, 17.0, 5.0], food = [12.0, 11.0, 3.1], bar = [12.0, 11.0, 3.1]}
const SIGN := {mart = ["WAVE MART"], gem = ["PEARL JEWELRY", "LIGHTHOUSE JEWELERS", "SQUARE JEWELS"], bar = ["THE LANTERN", "RED DOOR", "DOCK NINE", "THE BLUE ROOM", "O'MALLEY'S", "THE ANCHOR", "THE TAPROOM", "LINDEN LOUNGE", "HILLSIDE PUB", "CANNERY HOUSE"], food = ["ROSIE'S DINER", "HILLTOP BURGER", "LIGHTHOUSE PIZZA", "OAKRIDGE DINER", "SQUARE HOT DOG", "CANNERY PIZZA", "CORAL FRY SHACK"], wear = ["WAVE CLOTHING", "SECOND LIFE", "FIFTH THREAD"], gun = ["HARDWARE", "TOOLS & AMMO"], lobby = ["RECEPTION"], clinic = ["CITY CLINIC"], cops = ["POLICE  ·  FRONT DESK"], home = [""],
	cafe = ["DAILY GRIND", "CORNER CUP", "NORTH ROAST", "BLUE KETTLE"], wash = ["SPIN CYCLE", "BUBBLE & FOLD"], barber = ["SHARP CUTS", "THE CHAIR"], gym = ["IRON HARBOR", "LIFT HOUSE"], church = [""], books = ["CITY LIBRARY", "READING ROOM"], arcade = ["NEON RUN ARCADE", "PIXEL PIER"], hotel = ["GRAND HARBOR HOTEL", "THE LINDEN"], museum = ["MUSEUM OF THE ISLAND"]}
const INK := {bar = "#e6b46a", gem = "#e6c98c", gun = "#e8d8a8", arcade = "#ff6ad0", gym = "#ff6a3a", cafe = "#f2e2c0", hotel = "#d8b468", museum = "#3a342c", lobby = "#d8b878", cops = "#1f3354", clinic = "#1f6a74", wear = "#22262c", wash = "#17627a", barber = "#8a1f1c", books = "#4a2f1e", mart = "#1f8f86", food = "#b8322c"}
## 방의 겉: w 벽, f 바닥, c 천장, low 허리 아래 벽 [재질, 색, 높이], 등빛 색, 바탕 밝기, 비치는 사진
const D = preload("res://scripts/deco.gd") ## 줄임말
static func look(k: String, r: int) -> Dictionary:
	match k:
		"mart": return {w = [D.PLASTER, "#d8d6cc"], f = [D.SQUARE, "#c9c6bc"], c = [D.PLAIN, "#d8d8d4"], light = "#f4f6ff", amb = .62}
		"gem": return {w = [D.PLASTER, "#2c3a4a"], f = [D.MARBLE, "#d8ccb8"], c = [D.PLASTER, "#39434f"], low = [D.WOOD, "#6a4028", .95], light = "#ffe0b0", amb = .42}
		"bar": return {w = [[D.BRICK, "#8a5a48"], [D.PLASTER, "#4a2622"], [D.BRICK, "#6a6a6c"], [D.PLASTER, "#22364a"]][r % 4], f = [D.PLANK, "#8a6a4c"], c = [D.PLASTER, "#3a2e28"], low = [D.WOOD, "#6a3e26", 1.05], light = "#ffc078", amb = .30}
		"food": return {w = [D.PLASTER, ["#e6d8b8", "#cfe0d8", "#e8c8a8"][r % 3]], f = [D.TILE, ["#b8544a", "#6f9a90", "#a8a49a"][r % 3]], c = [D.PLASTER, "#e4ded0"], low = [D.TILE, ["#f0e8d8", "#e8ece6", "#a8483c"][r % 3], 1.1], light = "#ffe6c0", amb = .55}
		"wear": return {w = [[D.PLASTER, "#dcd8d0"], [D.BRICK, "#d8d4cc"]][r % 2], f = [D.LAMINATE, "#b89a78"], c = [D.PLASTER, "#dedad2"], light = "#fff2de", amb = .58}
		"gun": return {w = [D.PLASTER, "#8f8a78"], f = [D.CONCRETE, "#8f8a80"], c = [D.PLASTER, "#8a867a"], low = [D.CABINET, "#8a6a48", 1.0], light = "#fff0d0", amb = .42}
		"home": return {w = [D.PLASTER, ["#cfc6b2", "#a9b6b8", "#c8b4a0", "#b8bfa8"][r % 4]], f = [[D.LAMINATE, "#a8805a"], [D.PARQUET, "#a07a50"], [D.PLANK, "#8a6a50"]][r % 3], c = [D.PLASTER, "#dcd8cc"], light = "#ffd8a8", amb = .46}
		"lobby": return {w = [D.MARBLE, ["#cfc6b6", "#a8b0b4", "#c8b09a"][r % 3]], f = [D.MARBLE, ["#8a8680", "#d8d0c0", "#5a5854"][r % 3]], c = [D.PLASTER, "#d8d4ca"], light = "#ffe8c8", amb = .5}
		"clinic": return {w = [D.PLASTER, "#dce6e4"], f = [D.TERRAZZO, "#c4d0ce"], c = [D.PLAIN, "#e0e6e4"], low = [D.PLAIN, "#8fc0c4", .95], light = "#f2f8ff", amb = .62}
		"cops": return {w = [D.PLASTER, "#b4bcc2"], f = [D.SQUARE, "#8f949a"], c = [D.PLAIN, "#c8ccd0"], low = [D.WOOD, "#6a4a34", 1.1], light = "#f2f2f0", amb = .5}
		"cafe": return {w = [[D.BRICK, "#d8d0c4"], [D.PLASTER, "#3f5a50"], [D.BRICK, "#a8685a"], [D.PLASTER, "#d8c0a0"]][r % 4], f = [D.PLANK, "#a08058"], c = [D.PLASTER, "#4a423a"], low = [D.CABINET, ["#8a6844", "#5a3e2a", "#3a3a38", "#6a7a68"][r % 4], 1.05], light = "#ffd4a0", amb = .42}
		"wash": return {w = [D.PLASTER, "#dce8ea"], f = [D.SQUARE, "#b8c4c6"], c = [D.PLAIN, "#e2e6e6"], low = [D.TILE, "#6ab0be", 1.25], light = "#f2faff", amb = .62}
		"barber": return {w = [D.PLASTER, ["#d8cdb8", "#8fa8a0"][r % 2]], f = [D.TILE, "#e4e0d6"], c = [D.PLASTER, "#dcd6c8"], low = [D.WOOD, "#7a4a2c", 1.0], light = "#fff0d8", amb = .55}
		"gym": return {w = [D.BRICK, "#a8a6a2"], f = [D.CONCRETE, "#5a5c60"], c = [D.PLASTER, "#7a7c80"], light = "#f4f4ff", amb = .66}
		"church": return {w = [D.PLASTER, "#d4c8b0"], f = [D.TERRAZZO, "#a89a88"], c = [D.WOOD, "#6a4830"], low = [D.WOOD, "#5a3622", 1.4], light = "#ffd8a0", amb = .36}
		"books": return {w = [D.PLASTER, "#cfc6b0"], f = [D.PARQUET, "#9a7448"], c = [D.PLASTER, "#dcd6c4"], low = [D.WOOD, "#6a4028", 1.1], light = "#ffe4b8", amb = .46}
		"arcade": return {w = [D.PLASTER, "#241a3c"], f = [D.CARPET, "#3a2a6a"], c = [D.PLASTER, "#14121c"], light = "#c8a0ff", amb = .5}
		"hotel": return {w = [D.PLASTER, "#d8c8a8"], f = [D.MARBLE, "#c8b8a0"], c = [D.PLASTER, "#e4dcc8"], low = [D.WOOD, "#6a3a24", 1.2], light = "#ffdca8", amb = .46}
		"museum": return {w = [D.PLASTER, "#e0dccf"], f = [D.PARQUET, "#8a6440"], c = [D.PLASTER, "#dedad0"], light = "#fff2dc", amb = .5}
	return {w = [D.PLASTER, "#cfcabb"], f = [D.SQUARE, "#b9b6ac"], c = [D.PLAIN, "#c9c5b8"], light = "#fff1da", amb = .5}

static func has_back(k: String) -> bool: return k in ["mart", "gem", "bar", "food", "wear", "gun"] ## 금고가 있는 뒷방
const TINT := ["#c9543c", "#2f6f7d", "#e4d6b8", "#39434d", "#8a9a5b", "#d99a3a", "#6b4a68", "#efece4", "#1f2a3c", "#a8b4bc"]
const WALLS := ["pic1", "pic2", "pic1"]

static func fill(p: Dictionary, d: Deco, r: int) -> void:
	if p.has("dwell"): Flats.fill(p, d, r); return
	p.seats = []; p.acts = {}; p.aisle = d.w(0.0, 1.4); var X := d.W / 2; var V := d.D - 1.0; var rg := d.rng
	if has_back(p.k): _back(p, d)
	match p.k:
		"mart":
			for q in 3:
				for e in 2:
					d.tube(-3.9 + q * 3.4, 1.4 + e * 3.8, 1.5, .85)
			d.gondola(-3.45, 3.2, 3.4); d.gondola(-1.15, 3.2, 3.4); d.gondola(1.15, 3.2, 3.4); d.fridge(-1, 1.0, 6)
			d.counter(3.95, 4.3, .75, 3.6, .98, Color("#d8d4ca"), D.PLAIN, Color("#8a5a38"), D.WOOD); d.box(3.56, .55, 4.3, .02, .22, 3.5, Color("#1f8f86")); d.put("till", 3.95, 4.9, 90, 1.03)
			for q in 9:
				d.good(rg.randi() % 48, 3.72, 1.03, 2.75 + q * .15, .09, .13, .12, -90)
			for lv in 4:
				d.box(5.8, .5 + lv * .5, 4.3, .34, .03, 3.6, Color("#d8d4ca"))
				var x := 2.65
				while x < 5.9:
					var c: int = [38, 39, 40, 41, 42, 34, 45, 46][rg.randi() % 8]
					for m in 3: if x < 5.95: d.good(c, 5.78, .53 + lv * .5, x, .11, .24, .1, -90); x += .125
			d.box(5.95, .4, 4.3, .06, 2.1, 3.7, Color("#5c4a3a"), D.WOOD); d.put("bin", 2.6, -.4, 0, 0, Color.WHITE, .7); d.poster(3, 5.98, 1.1, .4, .7, .95, -90); d.poster(4, 5.98, 1.1, 1.35, .7, .95, -90); d.put("wet", -2.3, .4, 20)
			d.box(3.4, 0, -.45, 1.3, .8, .6, Color("#c83a2a"), D.PLAIN, true)
			for q in 10:
				d.good(26 + q % 3 * 9, 2.86 + (q % 5) * .26, .8, -.55 + (q / 5) * .2, .2, .26, .14)
			for s in [-1, 1]:
				d.box(s * (X - .02), 2.42, V / 2 - 1.8, .03, .34, 8.0, Color("#1f8f86"))
			p.clerk = d.w(4.95, 4.4); p.till = d.w(3.0, 4.6); p.seats = [[d.w(-2.3, 1.2), 0.0, 0.0], [d.w(0.0, 4.6), 2.0, 0.0], [d.w(-4.5, 3.0), 1.5, 0.0]]
		"gem":
			for q in 2:
				d.hang("chand", -2.6 + q * 5.2, 3.2, 1.5, .1, .9)
			d.hang("hang2", -4.4, 5.6, .8, .3)
			d.hang("hang2", 3.4, 5.6, .9, .3); p.cases = []
			for q in 5:
				var u: float = [-4.2, -1.4, 1.4, -4.2, 4.6][q]; var v: float = [2.4, 4.6, 4.6, 5.2, 2.2][q]; d.counter(u, v, 1.7, .8, .82, Color("#5a3622"), D.WOOD, Color("#1a1c22"), D.CLOTH, .0); d.glass(u, .87, v, 1.66, .27, .76, Color(.8, .92, .96, .09))
				for e in [[-1, -1], [1, -1], [-1, 1], [1, 1]]:
					d.box(u + e[0] * .83, .87, v + e[1] * .38, .02, .28, .02, Color("#d8b468"), D.METAL)
				p.cases.append(d.w(u, v))
				for m in 7:
					var x := u - .62 + m * .2; d.turned(x, .87, v + .08, [[.045, 0.0], [.04, .03], [.02, .1], [.028, .14]], Color("#e8e2d6"), D.CLOTH, 8); d.turned(x, .99, v + .08, [[.034, 0.0], [.036, .012], [.034, .024]], Color(["#e0b048", "#d8dce0", "#e0b048"][m % 3]), D.METAL, 10); d.glow(x, 1.01, v + .035, .016, .016, .016, [Color(1.8, 2.0, 2.4), Color(2.2, .5, .6), Color(.5, 1.8, 1.2)][m % 3])
			d.counter(3.6, 6.2, 3.0, .7, 1.0, Color("#5a3622"), D.WOOD, Color("#d8ccb8"), D.MARBLE); d.put("till", 4.4, 6.2, 180, 1.05); d.put("arm1", -5.2, 3.9, 90, 0, Color("#5a2a34", .2), 1.0, true); d.put("plant1", 5.3, .2, 0, 0, Color.WHITE, 1.0, true); d.put("bust", -5.3, 0.0, 60, 1.0); d.turned(-5.3, 0, 0.0, [[.24, 0.0], [.24, .1], [.17, .16], [.17, .88], [.24, .94], [.24, 1.0]], Color("#d8d0c0"), D.MARBLE, 12)
			d.put("pic1", -5.96, 4.0, 90, 1.5); d.put("pic2", 5.96, 4.2, -90, 1.35); d.box(-1.4, .004, 2.4, 3.6, .008, 2.2, Color("#5a2030"), D.CARPET)
			p.clerk = d.w(3.4, 6.85); p.till = d.w(3.4, 5.5); p.seats = [[d.w(-1.6, 5.9), 0.0, 0.0], [d.w(2.0, 1.0), 2.0, 0.0], [d.w(-2.8, 3.0), 1.5, 0.0]]
		"bar":
			d.counter(2.6, 5.6, 6.2, .6, 1.04, Color("#6a3e24"), D.WOOD, Color("#8a5230"), D.WOOD); d.box(2.6, .16, 5.17, 6.0, .04, .04, Color("#c9a24a"), D.METAL); d.box(2.6, 0, 7.13, 6.0, .9, .4, Color("#5a3420"), D.WOOD); d.box(2.6, .9, 7.13, 6.0, .04, .42, Color("#7a4a2a"), D.WOOD); d.box(2.6, .95, 7.3, 6.0, 1.75, .02, Color("#a8a49a"), D.METAL)
			for lv in 3:
				d.box(2.6, 1.0 + lv * .5 - .02 if lv else .93, 7.15, 5.8, .03, .26, Color("#4a2c1a"), D.WOOD); d.glow(2.6, 1.0 + lv * .5 - .03 if lv else .94, 7.27, 5.7, .015, .02, Color(2.0, 1.2, .5)); d.bottles(-.2, 5.45, 1.01 + lv * .5, 7.13)
			for q in 6:
				d.put("stool1", -.1 + q * 1.0, 4.88, rg.randf() * 360, 0, Color.WHITE, .87); d.seat(p, -.1 + q * 1.0, 4.88, -.1 + q * 1.0, 6.0, .74)
			for q in 3:
				d.bottle(.4 + q * 1.7, 1.09, 5.65, .26, Color("#3a1a0a"), Color("#e8dcc0")); d.turned(.75 + q * 1.7, 1.09, 5.5, [[.035, 0.0], [.04, .13], [.036, .13], [.0, .11]], Color("#d8a24a"), D.GLOSS, 9)
			for q in 3:
				d.turned(3.4 + q * .16, 1.09, 5.62, [[.02, 0.0], [.02, .26], [.03, .28], [.022, .4], [.0, .41]], [Color("#b8322c"), Color("#d8a21f"), Color("#1f3a2c")][q], D.GLOSS, 8)
			for q in 3:
				d.booth(-5.28, 1.35 + q * 2.35, Color(["#5a1f1c", "#1f3a30", "#3a2a22", "#1f2f4a"][r % 4]), Color("#7a4a2a"), p); d.hang("hang1", -5.2, 1.35 + q * 2.35, .95, .12, .55)
			var g := Color("#1f6a48"); d.box(-1.75, .74, 2.6, 1.5, .1, 2.7, Color("#5a3018"), D.WOOD); d.block(-1.75, 2.6, 1.5, 2.7, .85); d.box(-1.75, .5, 2.6, 1.3, .26, 2.45, Color("#4a2814"), D.WOOD); d.box(-1.75, .845, 2.6, 1.26, .008, 2.46, g, D.CLOTH)
			for s in [-1, 1]:
				d.soft(-1.75 + s * .69, .84, 2.6, .12, .06, 2.7, .025, Color("#6a3a1e"), D.WOOD); d.soft(-1.75, .84, 2.6 + s * 1.29, 1.5, .06, .12, .025, Color("#6a3a1e"), D.WOOD)
				for e in [-1, 1]:
					d.turned(-1.75 + s * .55, 0, 2.6 + e * 1.05, [[.06, 0.0], [.09, .1], [.06, .3], [.1, .5]], Color("#4a2814"), D.WOOD, 10)
			d.shade(-1.75, 2.6, 1.5, 2.7, .75)
			for q in 11:
				d.turned(-1.75 + rg.randf_range(-.52, .52), .853, 2.6 + rg.randf_range(-1.1, 1.1), [[.008, 0.0], [.024, .008], [.0285, .028], [.024, .049], [.008, .057]], Color(["#e8b81f", "#1f3f9a", "#b81f1a", "#5a2a7a", "#e0621a", "#1f6a3a", "#f2ecdc", "#101214"][q % 8]), D.GLOSS, 10)
			for e in [-.75, .75]:
				d.hang("hang1", -1.75, 2.6 + e, 1.0, .25, .6)
			for q in 3:
				d.hang("hang1", .6 + q * 2.0, 5.5, .85, .1, .5)
			d.put("dart", X - .03, 2.6, -90, 1.5); d.box(X - .02, 1.3, 2.6, .02, .9, .9, Color("#2a1c14"), D.WOOD); d.put("barrel", 5.2, .3, 0, 0, Color.WHITE, 1.0, true); d.put("barrel", 5.25, 1.2, 40, 0, Color.WHITE, .9, true); d.poster(0, X - .03, 1.35, 3.9, .75, 1.0, -90); d.poster(1, X - .03, 1.35, .9, .7, .95, -90); d.put("boom", 5.35, 7.1, 0, 1.96)
			for e in [[-3.0, Color(2.6, .3, .4)], [1.8, Color(.3, 1.7, 2.4)]]:
				for s in [-1, 1]:
					d.glow(e[0], 2.1 + s * .2, -.9, 1.3, .035, .03, e[1]); d.glow(e[0] + s * .65, 1.9, -.9, .035, .435, .03, e[1])
			p.clerk = d.w(3.0, 6.45); p.till = d.w(4.95, 4.7); d.put("till", 4.95, 5.65, 180, 1.09)
		"food":
			d.counter(1.4, 5.2, 8.6, .6, 1.0, Color("#d8dcdc") if r % 2 else Color("#a8322c"), D.METAL if r % 2 else D.GLOSS, Color("#e8e2d4"), D.MARBLE)
			for q in 3:
				d.box(1.4, .2 + q * .28, 4.885, 8.6, .03, .02, Color("#d8dcdc"), D.METAL)
			for q in 7:
				d.put("stool1", -2.2 + q * 1.0, 4.42, rg.randf() * 360, 0, Color.WHITE, .84); d.seat(p, -2.2 + q * 1.0, 4.42, -2.2 + q * 1.0, 6.0, .72)
			d.box(1.6, 0, 7.05, 7.0, .92, .55, Color("#c4c8ca"), D.METAL); d.box(1.6, .92, 7.05, 7.0, .03, .58, Color("#d8dcde"), D.METAL); d.box(1.6, .95, 7.31, 7.0, 1.4, .02, Color("#e8e4d8"), D.TILE); d.put("stove", -1.3, 7.0, 0, 0); d.put("micro", 3.0, 7.05, 0, .96); d.put("kettle", 2.2, 7.05, 30, .96, Color.WHITE, .8)
			for q in 2:
				d.put("food1", .2 + q * .7, 7.05, 0, .96)
			d.box(1.6, 1.62, 7.18, 4.4, .03, .3, Color("#d8dcde"), D.METAL)
			for q in 9:
				d.turned(-.3 + q * .42, 1.65, 7.17, [[.05, 0.0], [.09, .02], [.1, .03], [.1, .1 + .03 * (q % 3)], [.06, .1 + .03 * (q % 3)]], Color("#eeeae0"), D.GLOSS, 10)
			d.label(D.ART_L, 8, 4, .2, 2.32, 7.27, 1.9, .62, .03, true, Vector2(2, 1)); d.label(D.ART_L, 10, 4, 2.4, 2.32, 7.27, 1.9, .62, .03, true, Vector2(2, 1)); d.box(1.3, 2.28, 7.29, 4.3, .7, .02, Color("#2a2622"), D.WOOD)
			for q in 3:
				d.booth(-5.28, 1.35 + q * 2.35, Color(["#a8241f", "#1f6a6a", "#b8641f"][r % 3]), Color("#d8d0c0"), p); d.hang("hang2", -5.2, 1.35 + q * 2.35, .9, .12, .6)
				for e in [["#b8241c", 0], ["#e0a81f", .09]]:
					d.turned(-5.7 + e[1], .755, 1.35 + q * 2.35, [[.028, 0.0], [.03, .11], [.012, .15], [.006, .19]], Color(e[0]), D.GLOSS, 8)
			for q in 2:
				d.dine(p, "round2", "chair3", .9 + q * 2.8, 1.9, 2, .68)
			for q in 4:
				d.hang("hang2", -1.8 + q * 2.1, 5.0, .8, .05, .6)
				if q in [0, 2, 3]: d.put(["bun", "cake1", "bun", "bun"][q], -1.6 + q * 2.0, 5.3, 0, 1.08, Color.WHITE, 1.2)
				d.turned(-1.6 + q * 2.0, 1.05, 5.3, [[.06, 0.0], [.13, .02], [.13, .03], [.0, .02]], Color("#eeeae0"), D.GLOSS, 12)
			d.poster(1, X - .03, 1.35, 1.2, .75, 1.0, -90); d.poster(5, X - .03, 1.35, 2.3, .75, 1.0, -90); d.put("clock", 5.6, 3.6, -90, 0, Color.WHITE, 1.0, true) if r % 2 else d.put("plant1", 5.4, 3.7, 0, 0, Color.WHITE, 1.0, true)
			p.clerk = d.w(3.4, 6.1); p.till = d.w(5.0, 4.3); d.put("till", 5.0, 5.25, 180, 1.05)
		"wear":
			for row in 3: for s in 2:
				var u := -3.7 + row * 2.35; var v := 1.7 + s * 2.4; d.box(u, 1.5, v, .03, .03, 1.75, Color("#c4c8cc"), D.METAL)
				for e in [-1, 1]:
					d.box(u, .03, v + e * .87, .03, 1.5, .03, Color("#c4c8cc"), D.METAL); d.box(u, 0, v + e * .87, .56, .03, .04, Color("#c4c8cc"), D.METAL)
				d.shade(u, v, .7, 1.8, .5); d.block(u, v, .5, 1.75, 1.6); var c := Color.WHITE; var long: bool = rg.randf() < .3
				for m in 17:
					if m % 4 == 0: c = Color(TINT[rg.randi() % 10])
					d.shirt(u, 1.47, v - .78 + m * .097, 0, c.darkened(rg.randf() * .1), long)
			for lv in 4:
				# 벽 선반에 갠 옷
				d.box(-5.78, .5 + lv * .55, 3.4, .4, .035, 5.4, Color("#b08a60"), D.WOOD)
				for m in 12:
					var c := Color(TINT[rg.randi() % 10])
					for t in 2 + rg.randi() % 3:
						d.soft(-5.76, .535 + lv * .55 + t * .055, 1.0 + m * .43, .32, .055, .3, .02, c.darkened(t * .04))
			for q in 2:
				d.box(5.96, .25, 1.3 + q * 1.4, .05, 2.05, .95, Color("#3a2a1e"), D.WOOD); d.box(5.93, .31, 1.3 + q * 1.4, .02, 1.93, .83, Color("#e4e8ea"), D.METAL)
			d.counter(4.2, 5.4, 2.6, .7, 1.0, Color("#8a6440"), D.WOOD, Color("#e4ded0"), D.MARBLE); d.put("till", 4.9, 5.4, 180, 1.05); d.put("otto", 3.4, 2.2, 0, 0, Color.WHITE, .9, true); d.put("low3", .9, 5.6, 0, 0, Color.WHITE, 1.0, true)
			for q in 3:
				d.soft(.55 + q * .35, .4, 5.6, .28, .12, .32, .03, Color(TINT[rg.randi() % 10]))
			for q in 6:
				d.box(1.2 + q * .55, .9, 7.24, .45, .02, .28, Color("#b08a60"), D.WOOD); d.put("box", 1.2 + q * .55, 7.2, 0, .92, Color.WHITE, .55) if q % 3 == 1 else d.soft(1.2 + q * .55, .92, 7.2, .3, .1, .24, .04, Color(TINT[q]), D.LEATHER)
			for q in 3:
				for e in 2:
					d.tube(-3.7 + q * 3.7, 1.5 + e * 3.2, 1.2, .8, false)
			d.poster(4, 5.98, 1.2, 4.2, .75, 1.0, -90); d.put("plant2", 5.3, .1, 0, 0, Color.WHITE, 1.0, true); p.clerk = d.w(4.0, 6.3); p.till = d.w(3.6, 4.6); d.seat(p, -2.5, 2.9, -3.6, 2.9, 0.0); d.seat(p, .2, .8, .2, 3.0, 0.0); d.seat(p, 5.0, 1.6, 5.9, 1.6, 0.0)
		"gun":
			d.counter(1.6, 5.4, 8.0, .75, .85, Color("#8a6844"), D.CABINET, Color("#2a3a30"), D.CLOTH, .0); d.glass(1.6, .9, 5.4, 7.96, .16, .72, Color(.8, .92, .96, .09))
			for q in 5:
				d.box(-2.4 + q * 2.0, .9, 5.03, .03, .17, .02, Color("#8a8c8e"), D.METAL)
			d.box(1.6, 1.06, 5.03, 8.0, .02, .03, Color("#8a8c8e"), D.METAL)
			for q in 13:
				var x := -1.9 + q * .56; d.box(x, .905, 5.36, .2, .035, .032, Color("#2a2c30"), D.METAL); d.box(x - .07, .905, 5.42, .045, .03, .12, Color("#3a2418") if q % 3 else Color("#1c1d20"), D.WOOD if q % 3 else D.PLAIN)
			d.box(1.6, .95, 7.29, 8.2, 1.75, .03, Color("#a08a64"), D.CABINET)
			for rr in 3:
				for q in 6:
					var x := -1.5 + q * 1.24; var y := 1.2 + rr * .52; d.box(x + .16, y, 7.24, .62, .025, .025, Color("#2a2c30"), D.METAL); d.box(x - .12, y - .03, 7.24, .3, .065, .035, Color("#33363a"), D.METAL); d.box(x + .2, y - .025, 7.24, .26, .03, .04, Color("#6a4024"), D.WOOD); d.box(x - .4, y - .07, 7.24, .28, .09, .035, Color("#6a4024"), D.WOOD); d.box(x - .18, y - .1, 7.24, .04, .09, .03, Color("#6a4024"), D.WOOD)
			d.gondola(-4.3, 2.8, 3.0, true, 3, 1.4, "#4a5a3a"); d.put("rack3", 5.45, 3.0, -90, 0, Color.WHITE, 1.0, true); d.put("chest", 5.3, 1.6, -90, 0, Color.WHITE, 1.0, true); d.put("chest", 5.3, .8, -90, 0, Color("#3a5a78", .3), 1.0, true)
			for q in 3:
				d.put("crate", 2.6, .2, q * 4, q * .35, Color.WHITE, 1.0, q == 0)
			for q in 3:
				d.put("box", 5.4, 3.0 + q * .3 - .3, 90, .55 + q * .5, Color.WHITE, .5)
			d.put("truck", 1.3, -.4, 15); d.put("bull", -2.6, 7.32, 0, 1.75, Color.WHITE, 1.1); d.put("aid", -5.7, 6.2, 90, 1.2)
			for q in 3:
				d.hang("hang1", -3.6 + q * 3.3, 4.6, 1.15, .1, .6)
			d.tube(-1.0, 1.6, 1.5, .8, false); d.tube(3.2, 1.6, 1.5, .8, false)
			d.poster(2, 5.98, 1.3, 4.4, .75, 1.0, -90); d.poster(5, -5.98, 1.5, .4, .75, 1.0, 90); p.clerk = d.w(2.0, 6.4); p.till = d.w(2.0, 4.5); d.put("till", 4.6, 5.4, 180, 1.08); d.seat(p, -1.4, 4.3, -1.4, 7.0, 0.0)
		"home":
			d.put(["bed1", "bed2"][r % 2], -4.3, 8.3, 0, 0, Color.WHITE, 1.15, true)
			if r % 2 == 0: d.soft(-4.3, .42, 8.25, 1.0, .24, 2.1, .08, Color("#e8e4da")); d.soft(-4.3, .55, 7.75, 1.06, .16, 1.4, .06, Color(["#3f5a78", "#7a3a34", "#4a5a40"][r % 3])); d.soft(-4.3, .64, 9.0, .62, .13, .4, .06, Color("#f0ece2"))
			for s in ([-1, 1] if r % 2 else [1]):
				d.put("night", -4.3 + s * 1.15, 9.2, 0, 0, Color.WHITE, .85, true)
			d.turned(-3.15, .6, 9.2, [[.07, 0.0], [.08, .02], [.02, .06], [.02, .24]], Color("#c9a24a"), D.METAL, 10); d.turned(-3.15, .8, 9.2, [[.16, 0.0], [.1, .2], [.09, .2]], Color("#e8d8b0"), D.CLOTH, 12); d.glow(-3.15, .84, 9.2, .1, .1, .1, Color(2.4, 1.7, .9)); d.lamp(-3.1, 1.25, 8.9, .5)
			d.box(.2, 0, 9.66, 2.6, 2.3, .62, Color("#7a5436"), D.WOOD, true)
			for q in 4:
				d.box(-.76 + q * .64, .1, 9.33, .61, 2.1, .03, Color("#8f6642"), D.WOOD); d.box(-.76 + q * .64 + (.22 if q % 2 == 0 else -.22), 1.0, 9.3, .02, .18, .03, Color("#c9a24a"), D.METAL)
			d.shade(.2, 9.5, 2.6, .9); d.box(3.5, .004, 3.6, 3.4, .01, 2.6, Color(["#7a3a30", "#3a4a5a", "#8a7a5a"][r % 3]), D.CARPET); d.put(["sofa1", "sofa2", "sofa3"][r % 3], 5.35 if r % 3 < 2 else 5.3, 3.6, -90, 0, Color.WHITE, 1.05 if r % 3 < 2 else .85, true); d.put("low3" if r % 2 else "low1", 3.9, 3.6, 90, 0, Color.WHITE, .85, true); d.put("arm3", 4.2, 5.75, 0 + 20, 0, Color.WHITE, .9)
			d.put("cab1", 1.35, 3.6, 90, 0, Color.WHITE, .95, true); d.put("tv", 1.35, 3.6, 90, .52, Color.WHITE, 1.05); d.label(D.ART_L, 14, 4, 1.62, .68, 3.55, .5, .38, .012, true, Vector2.ONE, 90)
			d.box(-5.6, 0, 1.4, .64, .88, 2.6, Color(["#d8d2c4", "#5a6a60", "#8a5a38"][r % 3]), D.CABINET if r % 3 == 2 else D.PLAIN, true); d.box(-5.58, .88, 1.4, .7, .04, 2.66, Color("#8a8680"), D.MARBLE)
			for q in 4:
				d.box(-5.27, .1, .42 + q * .65, .02, .74, .6, Color(["#e4dece", "#66786c", "#9a6844"][r % 3]), D.PLAIN); d.box(-5.25, .72, .42 + q * .65, .02, .02, .2, Color("#c4c8ca"), D.METAL)
			d.put("stove", -5.58, 3.05, 90, 0, Color.WHITE, 1.05, true); d.box(-5.58, 0, 4.0, .7, 1.85, .78, Color("#d8dcdc"), D.GLOSS, true); d.box(-5.22, .7, 4.0, .02, .015, .76, Color("#8a8c8e")); d.box(-5.2, .85, 4.3, .03, .7, .03, Color("#b4b8ba"), D.METAL)
			for q in 3:
				d.box(-5.78, 1.55, .55 + q * .85, .36, .72, .82, Color(["#d8d2c4", "#5a6a60", "#8a5a38"][r % 3]), D.CABINET if r % 3 == 2 else D.PLAIN)
			d.put("micro", -5.6, .5, 90, .92); d.put("kettle", -5.6, 3.1, 40, .92, Color.WHITE, .75); d.put("banana", -5.5, 1.7, 0, .92)
			for q in 3:
				d.put(["apple", "lemon", "apple"][q], -5.45 + (q % 2) * .1, 2.0 + q * .09, 0, .92)
			d.dine(p, "table2" if r % 2 else "round2", "chair3" if r % 2 else "chair2", -2.7, 2.2, 2, .78); p.seats = []; d.put("vase", -2.7, 2.2, 0, .8, Color.WHITE, .6); d.books(5.78, 7.4, -90, 1.5, 2.0, 5, Color("#7a5436")); d.put("plant1", 5.35, 6.35, 0, 0, Color.WHITE, 1.0, true); d.put("plant3", 1.9, 5.2, 0, 0, Color.WHITE, 2.0)
			d.put("pic1", X - .02, 2.7, -90, 1.45, Color.WHITE, .8); d.put("pic2", X - .02, 4.3, -90, 1.25, Color.WHITE, .7); d.put("mirror", -1.9, V - .02, 0, 1.0); d.poster(r % 6, 2.3, 1.2, V - .02, .75, 1.0, 0); d.hang("hang2", -2.7, 2.2, 1.0, .2, .8); d.hang("hang2", 3.6, 4.0, 1.0, 0, .9); d.hang("hang2", -2.2, 7.0, .9, 0, .9); d.lamp(-5.0, 2.2, 1.6, .5)
			p.acts = {bed = d.w(-2.9, 7.2), closet = d.w(.2, 8.6), garage = d.w(4.4, 8.6)}; d.box(4.4, 0, V - .03, 1.0, 2.1, .06, Color("#6a4630"), D.WOOD); d.turned(4.05, 1.0, V - .1, [[.0, 0.0], [.03, .02], [.0, .05]], Color("#c9a24a"), D.METAL, 8)
		"lobby":
			d.counter(0, 6.8, 4.4, .8, 1.08, Color("#4a3628"), D.WOOD, Color("#d8d0c0"), D.MARBLE); d.glow(0, .3, 6.385, 4.2, .03, .02, Color(2.0, 1.4, .7)); d.put("laptop", .9, 6.9, 180, 1.13); d.put("note", -.8, 6.8, 190, 1.13); d.put("plant3", -1.9, 6.75, 0, 1.13)
			for q in 3:
				var u := -3.8 + q * 3.8; d.box(u, 0, V - .05, 1.8, 2.5, .1, Color("#8a8478"), D.METAL)
				for s in [-1, 1]:
					d.box(u + s * .4, .02, V - .12, .78, 2.25, .05, Color("#c8c2b0"), D.METAL)
				d.box(u, .02, V - .16, .015, 2.25, .02, Color("#2a2a2a")); d.glow(u, 2.62, V - .06, .34, .12, .04, Color(2.2, 1.0, .3)); d.glow(u + 1.15, 1.15, V - .02, .06, .1, .03, Color(2.0, 1.6, .8))
			for s in [-1, 1]:
				d.box(s * 4.7, .004, 2.8, 3.0, .01, 3.8, Color(["#4a2e34", "#2f3f4a", "#5a4a34"][r % 3]), D.CARPET); d.put("sofa1" if s < 0 else "sofa2", s * 6.3, 2.8, -s * 90, 0, Color.WHITE, 1.1, true); d.put("low3", s * 5.0, 2.8, 90, 0, Color.WHITE, 1.0, true); d.put("arm2", s * 4.7, 1.0, 180, 0, Color.WHITE, .95); d.put("arm2", s * 4.7, 4.6, 0, 0, Color.WHITE, .95); d.seat(p, s * 6.15, 2.4, 0, 2.4, .46); d.seat(p, s * 4.7, 4.5, s * 4.7, 2.0, .46)
				d.put("plant1", s * 6.3, .1, 0, 0, Color.WHITE, 1.15, true); d.put("plant2", s * 6.3, 5.6, 0, 0, Color.WHITE, 1.3, true); d.put("pic2" if s < 0 else "pic1", s * (X - .02), 2.8, -s * 90, 1.5, Color.WHITE, 1.25)
				for q in 2:
					d.turned(s * 2.7, 0, 1.4 + q * 6.4, [[.42, 0.0], [.42, .25], [.33, .32], [.31, d.H - .3], [.42, d.H - .2], [.42, d.H]], Color("#c8bca8"), D.MARBLE, 16); d.block(s * 2.7, 1.4 + q * 6.4, .66, .66, 4.0)
			for q in 3:
				for e in 2:
					d.hang("hang2", -4.4 + q * 4.4, 2.6 + e * 5.2, 1.6, .7, 1.1)
			p.clerk = d.w(0, 7.7); p.till = d.w(0, 5.8); d.seat(p, -3.8, 9.9, -3.8, 11.0, 0.0); d.seat(p, 3.4, 9.7, 3.8, 11.0, 0.0)
		"clinic":
			d.counter(3.2, 6.4, 4.4, .7, 1.05, Color("#e4eae8"), D.PLAIN, Color("#4a9aa0"), D.PLAIN); d.put("laptop", 4.2, 6.5, 180, 1.1); d.put("aid", 2.0, 6.4, 180, 1.1); d.put("note", 3.0, 6.4, 185, 1.1)
			for e in [[.9, .28], [.28, .9]]:
				d.glow(3.2, 2.0 - e[1] / 2, V - .03, e[0], e[1], .03, Color(2.2, .35, .35))
			for q in 3:
				var v := 2.2 + q * 3.0; var u := -5.0
				for e in [-1, 1]:
					for s in [-1, 1]:
						d.box(u + e * .85, 0, v + s * .38, .04, .5, .04, Color("#c4ccce"), D.METAL)
				d.box(u, .46, v, 2.0, .06, .86, Color("#c4ccce"), D.METAL); d.block(u, v, 2.0, .9, .8); d.shade(u, v, 2.0, .9); d.soft(u, .52, v, 1.94, .15, .84, .05, Color("#eef0ee")); d.soft(u + .3, .62, v, 1.2, .08, .9, .03, Color("#8fc4c8")); d.soft(u - .72, .66, v, .38, .12, .6, .05, Color("#f4f6f4"))
				for s in [-1, 1]:
					d.box(u - 1.0 if s < 0 else u + 1.0, .3, v, .03, .75 if s < 0 else .5, .86, Color("#d8e0e2"), D.METAL)
				d.box(-X + .3, 0, v + .75, .03, 1.7, .03, Color("#c4ccce"), D.METAL); d.soft(-X + .3, 1.4, v + .75, .06, .28, .16, .03, Color("#e4f0f4"), D.GLOSS); d.box(-X + .06, 1.35, v - .5, .1, .34, .44, Color("#2a3034")); d.label(D.ART_L, 13, 4, -X + .125, 1.38, v - .5, .38, .28, .012, true, Vector2.ONE, 90); d.box(-3.8, 2.3, v + 1.45, 5.2, .03, .03, Color("#c4ccce"), D.METAL)
				for m in 12:
					d.box(-5.9 + m * .2, .35, v + 1.45 + (m % 2) * .03, .2, 1.95, .02, Color("#8fc0c8").darkened(.05 * (m % 2)), D.CLOTH)
			for q in 4:
				d.put("chair4", 2.2 + q * .85, .9, 180, 0, Color("#5aa0a8", .1), .95); d.seat(p, 2.2 + q * .85, .85, 2.2 + q * .85, 4.0, .45)
			d.put("micros", 5.2, 8.9, 0, .92); d.box(4.2, 0, 9.0, 3.4, .9, .6, Color("#e4eae8"), D.PLAIN, true); d.box(4.2, .9, 9.0, 3.5, .02, .64, Color("#c4ccce"), D.METAL)
			for q in 9:
				d.good(26 + q % 4, 3.0 + q * .2, .92, 9.05, .1, .16, .1)
			d.put("plant2", 5.9, 3.2, 0, 0, Color.WHITE, 1.0, true); d.put("bin", 1.0, .2, 0, 0, Color.WHITE, .7); d.poster(4, X - .02, 1.3, 4.8, .75, 1.0, -90)
			for q in 3:
				for e in 2:
					d.tube(-4.6 + q * 4.6, 2.4 + e * 5.0, 1.5, .95)
			p.clerk = d.w(3.0, 7.2); p.till = d.w(3.0, 5.5); p.acts = {heal = d.w(3.0, 5.5)}
		"cops":
			d.counter(0, 6.0, 7.2, .7, 1.18, Color("#6a4a30"), D.WOOD, Color("#4a3220"), D.WOOD); d.put("laptop", 1.6, 6.1, 180, 1.23); d.put("note", -1.0, 6.0, 170, 1.23)
			d.box(0, 1.4, V - .02, 1.7, 1.7, .03, Color("#22406a"), D.PLAIN)
			for e in [[.9, .2], [.2, .9]]:
				d.box(0, 2.25 - e[1] / 2, V - .05, e[0], e[1], .03, Color("#d8b04a"), D.METAL)
			for q in 3:
				var u := -4.4 + q * 4.4; d.put("desk", u, 8.8, 180, 0, Color.WHITE, 1.05, true); d.put("chair1", u, 9.6, 0); d.put("laptop", u + .1, 8.75, 0, .67); d.put("dlamp", u - .55, 8.9, 30, .67, Color.WHITE, .7); d.put("note", u + .5, 8.8, 20, .67)
			for s in [-1, 1]:
				for q in 3:
					d.put("chair4", s * 5.9, 1.0 + q * .85, -s * 90, 0, Color("#3d5a80", .1), 1.0); d.seat(p, s * 5.85, 1.0 + q * .85, 0, 1.0 + q * .85, .45)
			d.box(-X + .03, 1.1, 4.4, .03, 1.1, 1.8, Color("#a8804a"), D.CABINET)
			for q in 8:
				d.box(-X + .055, 1.2 + (q % 2) * .48, 3.7 + (q / 2) * .45, .008, .4, .32, Color("#ece6d4")); d.box(-X + .065, 1.38 + (q % 2) * .48, 3.7 + (q / 2) * .45, .006, .17, .18, Color("#8a7a6a").darkened(rg.randf() * .4))
			d.put("draw", X - .5, 9.6, -90, 0, Color("#7a8088", .3), 1.0, true)
			d.box(X - .35, 0, 4.4, .55, 1.4, 1.5, Color("#5a646c"), D.PLAIN, true)
			for q in 6:
				d.box(X - .64, .1 + (q % 3) * .44, 4.05 + (q / 3) * .72, .02, .4, .68, Color("#6a747c")); d.box(X - .66, .3 + (q % 3) * .44, 4.05 + (q / 3) * .72, .02, .03, .16, Color("#c4c8ca"), D.METAL)
			for q in 3:
				for e in 2:
					d.tube(-4.4 + q * 4.4, 2.2 + e * 5.4, 1.5, .95)
			d.put("cctv", X - .3, .0, -120, d.H - .5); d.put("plant2", -X + .6, 6.6, 0, 0, Color.WHITE, 1.0, true)
			p.clerk = d.w(0, 6.9); p.till = d.w(0, 5.1); p.acts = {fine = d.w(0, 5.1)}
		"cafe":
			d.counter(2.0, 6.6, 6.0, .75, 1.0, Color(["#6a4a30", "#2f4a42", "#3a2e28", "#d8d0c0"][r % 4]), D.CABINET, Color("#d8d0c0"), D.MARBLE); d.glass(1.1, 1.05, 6.45, 1.7, .42, .5, Color(.8, .92, .96, .12)); d.box(1.1, 1.24, 6.5, 1.66, .012, .36, Color("#e4e8ea"), D.METAL)
			for q in 6:
				d.put(["croi", "cake1", "croi", "cake2", "croi", "croi"][q], .48 + (q % 3) * .6, 6.45, 20 * q, 1.055 + (q / 3) * .2, Color.WHITE, .95)
			d.box(3.6, 1.05, 6.65, .85, .42, .5, Color("#c4c8ca"), D.METAL); d.box(3.6, 1.47, 6.65, .87, .04, .52, Color("#8a1f1c"), D.GLOSS)
			for q in 2:
				d.turned(3.4 + q * .4, 1.2, 6.98, [[.035, 0.0], [.035, .06]], Color("#1c1d20"), D.METAL, 8); d.turned(3.4 + q * .2, 1.51, 6.6, [[.03, 0.0], [.04, .06], [.036, .06], [.0, .04]], Color("#f0ece2"), D.GLOSS, 9)
			d.put("till", 2.5, 6.6, 180, 1.05); d.box(2.0, 0, V - .3, 6.0, .92, .56, Color("#5a3e2a"), D.CABINET, true); d.box(2.0, .92, V - .3, 6.1, .04, .6, Color("#8a5a38"), D.WOOD)
			for lv in 2:
				d.box(2.0, 1.45 + lv * .45, V - .16, 5.6, .035, .28, Color("#8a5a38"), D.WOOD)
				for q in 13:
					d.good([33, 34, 23, 35][q % 4], -.6 + q * .42, 1.485 + lv * .45, V - .16, .15, .24, .12) if (q + lv) % 3 else d.turned(-.6 + q * .42, 1.485 + lv * .45, V - .16, [[.05, 0.0], [.06, .04], [.055, .04], [.0, .03]], Color("#e8e2d4"), D.GLOSS, 9)
			d.label(D.ART_L, 10, 4, 1.9, 2.42, V - .05, 2.3, .74, .03, true, Vector2(2, 1)); d.put("kettle", 4.2, V - .3, 0, .96, Color.WHITE, .8); d.put("tea", .2, V - .3, 0, .96, Color.WHITE, .8)
			for q in 3:
				d.dine(p, "round2", "chair2" if r % 2 else "chair3", -3.9, 1.3 + q * 2.4, 2, .72, 0.0); d.turned(-3.8, .75, 1.3 + q * 2.4, [[.03, 0.0], [.042, .07], [.038, .07], [.0, .05]], Color("#f0ece2"), D.GLOSS, 9); d.hang("hang1", -3.9, 1.3 + q * 2.4, .95, .1, .5)
			for q in 2:
				d.dine(p, "round2", "chair2" if r % 2 else "chair3", .2 + q * 2.7, 2.2, 2, .72)
			d.put("sofa2", 4.85, 3.6, -90, 0, Color.WHITE, .95, true); d.put("low2", 3.7, 3.9, 0, 0, Color.WHITE, .7, true); d.seat(p, 4.7, 3.3, 3, 3.3, .45); d.books(X - .2, 1.2, -90, 1.6, 2.1, 5, Color("#6a4630"))
			for q in 3:
				d.hang("hang1", .4 + q * 1.7, 6.3, .9, .1, .5)
			d.hang("hang2", 2.0, 2.4, 1.1, .1, .8)
			d.poster(3, -X + .03, 1.4, 2.5, .8, 1.05, 90); d.poster(0, -X + .03, 1.4, 4.9, .8, 1.05, 90); d.put("plant1", -4.9, 8.9, 0, 0, Color.WHITE, 1.1, true); d.put("plant2", 4.8, .0, 0, 0, Color.WHITE, 1.0, true); d.put("board", 1.6, .1, 20); d.put("uku", X - .1, 5.2, -90, 1.4)
			p.clerk = d.w(2.4, 7.4); p.till = d.w(2.4, 5.75); p.acts = {buy = d.w(2.4, 5.75)}
		"wash":
			for s in [-1, 1]:
				for q in 7:
					var v := 1.6 + q * .82
					for e in ([0, 1] if s > 0 else [0]):
						var y: float = e * .92; d.box(s * (X - .4), y + .03, v, .72, .88, .78, Color("#eef0f0"), D.GLOSS); d.box(s * (X - .77), y + .72, v, .02, .15, .7, Color("#2f8a9a") if s < 0 else Color("#c8d0d2"), D.PLAIN); _port(d, s * (X - .775), y + .4, v, s); d.glow(s * (X - .785), y + .78, v + .24, .01, .03, .08, Color(.4, 2.0, .8) if q % 3 else Color(2.0, .6, .2))
				d.block(s * (X - .4), 4.06, .72, 5.8, 1.9 if s > 0 else .92); d.shade(s * (X - .4), 4.06, .72, 5.8)
			d.box(0, 0, 4.4, 1.0, .06, 3.2, Color("#8a9498")); d.box(0, .82, 4.4, 1.1, .05, 3.3, Color("#e4e0d4"), D.PLAIN); d.block(0, 4.4, 1.1, 3.3, .87)
			for e in [-1, 1]:
				for z in [-1, 1]:
					d.box(e * .45, .06, 4.4 + z * 1.5, .05, .76, .05, Color("#c4c8ca"), D.METAL)
			d.shade(0, 4.4, 1.1, 3.3, .4)
			for q in 6:
				d.soft(-.3 + (q % 3) * .3, .87, 3.4 + (q / 3) * 1.3, .28, .1 + .05 * (q % 3), .32, .03, Color(TINT[q]))
			d.turned(.25, .87, 5.7, [[.2, 0.0], [.26, .3], [.24, .3], [.0, .24]], Color("#5a8ab0"), D.PLAIN, 12)
			for q in 4:
				d.put("chair4", -1.8 + q * .8, 9.7, 0, 0, Color("#e08a3a", .1), .95); d.seat(p, -1.8 + q * .8, 9.6, 0, 4.0, .45)
			d.box(4.2, 0, V - .35, 1.1, 1.9, .65, Color("#c83a2a"), D.GLOSS, true); d.glow(4.2, .7, V - .69, .85, 1.0, .02, Color(.8, .85, .9))
			for m in 12:
				d.good([26, 31, 26, 43, 44, 37][m % 6], 3.9 + (m % 4) * .2, .75 + (m / 4) * .32, V - .72, .13, .22, .05)
			d.put("wet", 1.8, .8, 30); d.put("bin", -3.4, V - .5, 0, 0, Color.WHITE, .8); d.poster(6, 0, 1.4, V - .02, .8, 1.05, 0); d.poster(6, -2.0, 1.4, V - .02, .8, 1.05, 0)
			for q in 2:
				for e in 3:
					d.tube(-2.4 + q * 4.8, 1.6 + e * 3.4, 1.5, .95)
			d.put("fan", 0, 3.4, 0, d.H, Color.WHITE, .9)
			p.clerk = d.w(-3.0, 8.7); p.till = d.w(0, 2.2); p.acts = {wash = d.w(-3.6, 4.2)}
		"barber":
			for q in 3:
				var v := 2.0 + q * 2.1; d.put("barber", -2.6, v, -90, 0, Color.WHITE, .95); d.block(-2.6, v, .7, .8, .8); d.box(-X + .22, .75, v, .42, .05, 1.7, Color("#d8d0c0"), D.MARBLE); d.box(-X + .2, .1, v, .36, .65, 1.6, Color("#7a4a2c"), D.WOOD, true); d.box(-X + .04, 1.0, v, .06, 1.25, 1.2, Color("#5a3420"), D.WOOD); d.box(-X + .08, 1.06, v, .02, 1.13, 1.08, Color("#e8ecee"), D.METAL)
				for e in [-1, 1]:
					d.glow(-X + .1, 1.1, v + e * .68, .05, 1.0, .05, Color(1.9, 1.7, 1.4))
				for m in 5:
					d.bottle(-X + .15 + .05 * (m % 2), .8, v - .6 + m * .13, .2, Color(["#8fb0b8", "#2f6a4a", "#c9a24a", "#e8e4da", "#3a4a7a"][m]), Color("#f0ece2"))
				d.lamp(-X + 1.0, 1.9, v, .55)
				if q: d.seat(p, -2.6, v, -6.0, v, .58)
			for q in 4:
				d.put("chair2", 4.1, 1.2 + q * .8, -90, 0, Color.WHITE, .95)
				if q % 2 == 0: d.seat(p, 4.05, 1.2 + q * .8, 0, 1.2 + q * .8, .47)
			d.put("low1", 2.9, 2.4, 90, 0, Color.WHITE, .75, true); d.put("note", 2.9, 2.2, 0, .42); d.put("boom", 2.9, 2.8, -90, .42, Color.WHITE, .8); d.counter(2.6, 6.6, 2.6, .6, 1.0, Color("#6a3e24"), D.WOOD, Color("#d8d0c0"), D.MARBLE); d.put("till", 3.2, 6.6, 180, 1.05); d.put("mirror", X - .02, 5.2, -90, 1.0)
			for y in 7:
				d.box(X - .2, .9 + y * .13, 0.0, .16, .13, .16, Color(["#c8281e", "#f0ece2", "#1f4a9a"][y % 3]), D.GLOSS)
			d.turned(X - .2, 1.81, 0.0, [[.1, 0.0], [.1, .05], [.0, .12]], Color("#d8dcde"), D.METAL, 10); d.poster(0, X - .03, 1.4, 1.6, .75, 1.0, -90); d.poster(5, X - .03, 1.4, 3.0, .75, 1.0, -90)
			for q in 2:
				for e in 2:
					d.tube(-1.4 + q * 3.2, 2.0 + e * 4.0, 1.4, .8, false)
			d.put("plant1", 4.1, 8.3, 0, 0, Color.WHITE, 1.0, true); d.books(-1.0, V - .2, 0, 1.6, 1.8, 4); d.put("clock", -3.6, V - .3, 0, 0, Color.WHITE, 1.0, true)
			p.clerk = d.w(-1.6, 2.6); p.till = d.w(-1.5, 1.6); p.acts = {hair = d.w(-1.5, 1.6)}
		"gym":
			d.box(-4.6, .003, 6.0, 5.4, .012, 10.0, Color("#2a2c30"), D.CARPET)
			for q in 3:
				# 벤치 프레스
				var v := 2.4 + q * 2.7; var u := -5.4; d.soft(u + .2, .4, v, 1.3, .1, .32, .03, Color("#8a1f1c"), D.LEATHER); d.box(u + .2, .04, v, 1.2, .05, .06, Color("#2a2c30"), D.METAL)
				for e in [-.4, .6]:
					d.box(u + e, .05, v, .06, .36, .06, Color("#2a2c30"), D.METAL)
				d.block(u, v, 1.7, 1.0, .5); d.shade(u, v, 1.7, 1.4)
				for e in [-1, 1]:
					d.box(u - .45, 0, v + e * .55, .07, 1.2, .07, Color("#3a3c40"), D.METAL); d.box(u - .45, 0, v + e * .55, .6, .05, .07, Color("#3a3c40"), D.METAL)
					for m in 3:
						_plate(d, u - .43, 1.13, v + e * (.72 + m * .05), .225 - m * .04, .04)
				d.box(u - .43, 1.115, v, .03, .03, 2.0, Color("#d8dcde"), D.METAL)
			for q in 4:
				var v := 2.0 + q * 1.6; var u := 5.7; d.box(u, .1, v, 1.8, .1, .72, Color("#1c1d20"), D.PLAIN); d.box(u, .2, v, 1.6, .01, .52, Color("#2f3136"), D.CARPET)
				for e in [-1, 1]:
					d.box(u + .75, .2, v + e * .32, .07, 1.05, .05, Color("#8a8c90"), D.METAL); d.box(u + .4, 1.0, v + e * .32, .7, .04, .04, Color("#2a2c30"))
				d.soft(u + .78, 1.2, v, .12, .3, .7, .04, Color("#1c1d20"), D.PLAIN); d.label(D.ART_L, 12, 4, u + .715, 1.25, v, .3, .2, .01, true, Vector2.ONE, -90); d.block(u, v, 1.8, .74, .5); d.shade(u, v, 1.8, .8)
			for lv in 2:
				d.box(-1.0, .3 + lv * .45, V - .4, 5.0, .06, .4, Color("#3a3c40"), D.METAL)
				for q in 9:
					_bell(d, -3.2 + q * .55, .36 + lv * .45, V - .4, .07 + .008 * q)
			for s in [-1, 1]:
				d.box(-1.0 + s * 2.4, 0, V - .4, .08, 1.0, .5, Color("#3a3c40"), D.METAL)
			d.block(-1, V - .4, 5.0, .5, 1.0); d.box(-1.0, 1.15, V - .03, 5.6, 1.6, .03, Color("#e8ecee"), D.METAL); d.box(2.9, .004, 9.6, 3.4, .03, 3.4, Color("#23527a"), D.LEATHER); d.turned(2.9, 1.0, 9.6, [[.0, 0.0], [.17, .04], [.18, .1], [.18, 1.0], [.14, 1.06], [.03, 1.14]], Color("#7a1f1c"), D.LEATHER, 12); d.box(2.9, 2.14, 9.6, .02, d.H - 2.14, .02, Color("#c4c8ca"), D.METAL); d.block(2.9, 9.6, .34, .34, 2.1)
			for q in 2:
				d.poster(7, X - .03, 1.7, 9.6 + q * 1.6, 1.0, 1.35, -90)
			for q in 2:
				for e in 3:
					d.tube(-3.8 + q * 7.6, 1.8 + e * 4.4, 1.6, 1.3)
			d.counter(3.4, .9, 2.0, .6, 1.05, Color("#c8501f"), D.PLAIN, Color("#2a2c30"), D.PLAIN); d.put("till", 3.8, .9, 0, 1.1); d.put("bench", -2.2, .1, 180); d.fridge(1, 11.6, 1)
			p.clerk = d.w(3.4, .15); p.till = d.w(3.0, 1.8); p.acts = {lift = d.w(-3.9, 5.1)}; d.seat(p, -3.6, 8.0, -3.6, 13.0, 0.0); d.seat(p, 2.0, 9.6, 2.9, 9.6, 0.0); d.seat(p, 4.3, 3.6, 7.0, 3.6, 0.0); d.seat(p, -2.2, .2, -2.2, 4.0, .45)
		"church":
			for q in 7: for s in [-1, 1]:
				var v := 3.0 + q * 1.75; var u: float = s * 3.4; d.box(u, .42, v, 3.8, .05, .42, Color("#6a4028"), D.WOOD); d.box(u, .42, v - .24, 3.8, .55, .05, Color("#5a3420"), D.WOOD)
				for e in [-1, 1]:
					d.box(u + e * 1.88, 0, v - .04, .06, .95, .5, Color("#4a2a1a"), D.WOOD)
				d.block(u, v - .1, 3.8, .5, .97); d.shade(u, v, 3.8, .5); if (q * 3 + s) % 4 == 0: d.seat(p, u + rg.randf_range(-1.2, 1.2), v + .02, u, 30, .46)
			for s in [-1, 1]:
				for q in 5:
					var v := 2.0 + q * 3.9; d.turned(s * (X - .3), 0, v, [[.3, 0.0], [.3, .4], [.22, .5], [.2, 5.4], [.32, 5.7], [.32, 5.9]], Color("#c8bca4"), D.MARBLE, 12)
					if q < 4: # 색유리 창
						for a in 3:
							for b in 8:
								var c := Color.from_hsv([.58, .02, .12, .36, .75][(a * 3 + b * 2 + q) % 5], .75, 1.0); d.glow(s * (X - .02), 2.4 + b * .36, v + 1.5 + a * .42, .02, .33 if b < 7 else .33 - .14 * absf(a - 1), .39, c.srgb_to_linear() * 1.7)
						d.box(s * (X - .03), 2.25, v + 1.92, .05, .1, 1.5, Color("#8a7a64"), D.MARBLE); if q % 2 == 0: d.lamp(s * (X - 1.2), 3.6, v + 1.9, .55)
			d.box(0, 0, V - 2.2, 9.0, .22, 4.4, Color("#c8bca8"), D.MARBLE); d.box(0, .008, 7.6, 1.5, .01, 16.4, Color("#7a1f24"), D.CARPET); d.box(0, .22, V - 1.8, 2.6, 1.0, .9, Color("#e4dccb"), D.MARBLE, true); d.box(0, 1.22, V - 1.8, 2.8, .05, 1.0, Color("#f4f0e6"), D.CLOTH); d.box(0, 1.27, V - 1.8, .5, .006, 1.02, Color("#8a2a34"), D.CLOTH)
			d.box(0, 2.9, V - .1, .22, 3.0, .16, Color("#7a5030"), D.WOOD); d.box(0, 4.8, V - .1, 1.7, .22, .16, Color("#7a5030"), D.WOOD)
			for s in [-1, 1]:
				for m in 3:
					d.turned(s * (.7 + m * .18), 1.27, V - 1.9, [[.03, 0.0], [.03, .18 + .06 * m]], Color("#f0e8d4"), D.PLAIN, 8); d.glow(s * (.7 + m * .18), 1.46 + .06 * m, V - 1.9, .018, .04, .018, Color(3.0, 1.9, .7))
			for q in 3:
				d.hang("chand", 0, 3.2 + q * 5.2, 2.2, 2.6, 1.7)
			d.lamp(0, 3.4, V - 3.0, 1.2); d.counter(-3.4, 16.8, .7, .5, 1.1, Color("#5a3420"), D.WOOD, Color("#6a4028"), D.WOOD); d.put("books1", -3.4, 16.8, 180, 1.15, Color.WHITE, .7); d.box(2.4, 0, .4, .5, 1.0, .4, Color("#5a3420"), D.WOOD, true); d.box(2.4, 1.0, .4, .3, .01, .04, Color("#c9a24a"), D.METAL)
			p.clerk = d.w(-3.4, 17.5); p.till = d.w(2.4, 1.2); p.acts = {gift = d.w(2.4, 1.2)}
		"books":
			for q in 3:
				for s in [-1, 1]: for e in [180.0, 0.0]:
					var v := 5.2 + q * 2.6
					d.books(s * 5.0, v + (.18 if e > 90 else -.18), e, 3.6, 2.3, 5)
			d.books(-X + .2, 1.0, 90, 2.2, 3.0, 7)
			d.books(X - .2, 1.0, -90, 2.2, 3.0, 7)
			for q in 5:
				if q != 2: d.books(-5.0 + q * 2.5, V - .2, 0, 2.4, 3.2, 7)
			for q in 3:
				d.put("table1", 0, 4.0 + q * 2.9, 90, 0, Color.WHITE, .95, true)
				for s in [-1, 1]:
					for e in [-.5, .5]:
						d.put("chair2", s * .95, 4.0 + q * 2.9 + e, -s * 90, 0, Color.WHITE, .95)
						if (q + int(e * 2) + s) % 2 == 0: d.seat(p, s * .92, 4.0 + q * 2.9 + e, 0, 4.0 + q * 2.9 + e, .47)
				d.turned(0, .84, 4.0 + q * 2.9, [[.09, 0.0], [.09, .02], [.015, .04], [.015, .32]], Color("#c9a24a"), D.METAL, 10); d.soft(0, 1.14, 4.0 + q * 2.9, .18, .1, .42, .05, Color("#1f6a48"), D.GLOSS); d.glow(0, 1.125, 4.0 + q * 2.9, .12, .015, .34, Color(2.4, 2.0, 1.2)); d.put("note", .3, 4.0 + q * 2.9 + .4, 60, .84); d.put("books1", -.2, 4.0 + q * 2.9 - .6, 80, .84, Color.WHITE, .7)
			d.counter(-4.2, 1.6, 3.0, .7, 1.05, Color("#6a4028"), D.WOOD, Color("#8a5a38"), D.WOOD); d.put("laptop", -4.8, 1.55, 180, 1.1); d.put("books2", -3.4, 1.6, 180, 1.1, Color.WHITE, .35)
			for q in 3:
				d.hang("chand", 0, 2.0 + q * 4.6, 1.8, .5, 1.25)
			for s in [-1, 1]:
				d.tube(s * 5.0, 4.0, 1.8, 1.0, false); d.tube(s * 5.0, 9.0, 1.8, 1.0, false)
			d.put("arm1", 4.6, 1.2, -60, 0, Color("#6a2a2a", .2), 1.0, true); d.put("arm1", 5.4, 2.8, -100, 0, Color("#6a2a2a", .2), 1.0, true); d.put("side1", 4.6, 2.2, 0, 0, Color.WHITE, .9, true); d.seat(p, 4.6, 1.25, 0, 3, .45); d.put("bust", 0, V - .5, 0, 1.1, Color.WHITE, 1.2); d.turned(0, 0, V - .5, [[.26, 0.0], [.26, .12], [.18, .18], [.18, .95], [.26, 1.02], [.26, 1.1]], Color("#c8bca8"), D.MARBLE, 12)
			p.clerk = d.w(-4.2, 2.5); p.till = d.w(-3.0, .7); p.acts = {read = d.w(1.8, 2.8)}
		"arcade":
			for s in [-1, 1]:
				for q in 7:
					_cab(d, s * (X - .45), 1.2 + q * 1.35, -s * 90.0, (q + s) % 2, Color(["#c8281e", "#1f4aa8", "#e0a01f", "#5a2a8a", "#1f8a6a", "#d8407a", "#22262c"][q]))
					if q % 3 == 1: d.seat(p, s * (X - 1.25), 1.2 + q * 1.35, s * 9.0, 1.2 + q * 1.35, 0.0)
			for q in 3:
				_cab(d, 0, 3.4 + q * 2.4, 0.0, q % 2, Color(["#e0621a", "#1f8a9a", "#8a2a6a"][q]))
			for q in 4:
				d.glow(0, d.H - .06, 1.4 + q * 3.2, X * 1.6, .03, .05, [Color(2.4, .3, 1.6), Color(.3, 1.6, 2.6)][q % 2]); d.lamp(-2.6, d.H - .3, 1.4 + q * 3.2, .75); d.lamp(2.6, d.H - .3, 1.4 + q * 3.2, .75)
			for s in [-1, 1]:
				d.glow(s * (X - .02), 2.45, 5.5, .02, .05, 11.0, Color(.3, 1.6, 2.6) if s < 0 else Color(2.4, .3, 1.6)); d.glow(s * (X - .02), .14, 5.5, .02, .03, 11.0, Color(1.0, .3, 2.2))
			d.counter(-2.6, V - 1.6, 3.6, .7, 1.05, Color("#3a2a6a"), D.GLOSS, Color("#14121c"), D.GLOSS); d.glow(-2.6, .4, V - 1.965, 3.4, .04, .02, Color(2.4, .3, 1.6))
			for lv in 3:
				d.box(-2.6, .9 + lv * .5, V - .2, 3.8, .03, .34, Color("#2a2440"))
				for q in 8:
					d.soft(-4.2 + q * .45, .93 + lv * .5, V - .2, .26, .3, .22, .1, Color(TINT[(q + lv * 3) % 10])); d.turned(-4.2 + q * .45, 1.18 + lv * .5, V - .22, [[.0, 0.0], [.1, .04], [.12, .11], [.08, .19], [.0, .22]], Color(TINT[(q + lv * 3) % 10]).lightened(.1), D.CLOTH, 9)
			d.fridge(1, V - 1.6, 1); d.put("bin", 3.4, V - .5, 0, 0, Color.WHITE, .7); d.put("till", -1.4, V - 1.6, 180, 1.1); p.clerk = d.w(-2.6, V - .85); p.till = d.w(-2.6, V - 2.5); p.acts = {play = d.w(X - 1.3, 3.9)}
		"hotel":
			d.counter(-3.4, 8.6, 5.0, .8, 1.1, Color("#5a3020"), D.WOOD, Color("#d8ccb4"), D.MARBLE); d.put("laptop", -4.6, 8.7, 180, 1.15); d.put("note", -2.6, 8.6, 185, 1.15); d.turned(-3.6, 1.15, 8.45, [[.05, 0.0], [.055, .02], [.05, .03], [.0, .07]], Color("#d8b04a"), D.METAL, 10); d.put("vase", -1.4, 8.6, 0, 1.15, Color.WHITE, .9)
			d.box(-3.4, .95, V - .06, 4.4, 1.5, .1, Color("#4a2818"), D.WOOD)
			for a in 10:
				for b in 4:
					d.box(-5.35 + a * .43, 1.02 + b * .35, V - .13, .36, .28, .05, Color("#2a160e"), D.WOOD)
					if (a * 3 + b) % 4: d.box(-5.35 + a * .43, 1.13 + b * .35, V - .17, .03, .1, .02, Color("#d8b04a"), D.METAL)
			for q in 9:
				d.box(4.4, q * .19, 7.2 + q * .32, 3.4, .19, .34, Color("#c8b8a0"), D.MARBLE); d.box(4.4, q * .19 + .19, 7.2 + q * .32, 1.9, .012, .345, Color("#7a1f24"), D.CARPET)
			d.block(4.4, 8.5, 3.4, 3.0, 2.0)
			for s in [-1, 1]:
				for q in 9:
					d.turned(4.4 + s * 1.6, q * .19 + .19, 7.2 + q * .32, [[.02, 0.0], [.03, .2], [.015, .5], [.02, .8]], Color("#d8b04a"), D.METAL, 6)
			d.box(0, .004, 3.4, 9.0, .01, 4.6, Color("#6a2028"), D.CARPET); d.put("round1", 0, 3.4, 0, 0, Color.WHITE, 1.2, true); d.put("plant2", 0, 3.4, 0, .92, Color.WHITE, 1.0)
			for s in [-1, 1]:
				d.put("sofa3", s * 4.6, 3.4, -s * 90, 0, Color.WHITE, .82, true); d.put("arm1", s * 3.0, 1.2, 180, 0, Color.WHITE, 1.05, true); d.put("low1", s * 3.3, 3.4, 90, 0, Color.WHITE, .75, true); d.seat(p, s * 4.45, 2.9, 0, 2.9, .45); d.seat(p, s * 3.0, 1.25, s * 3.0, 4.0, .45); d.put("plant1", s * 6.7, .0, 0, 0, Color.WHITE, 1.25, true); d.put("pic1", s * (X - .02), 3.2, -s * 90, 1.8, Color.WHITE, 1.4)
				d.put("pic2", s * (X - .02), 5.6, -s * 90, 1.6, Color.WHITE, 1.1); d.turned(s * 6.0, 0, 6.4, [[.36, 0.0], [.36, .3], [.27, .38], [.25, d.H - .4], [.36, d.H - .25], [.36, d.H]], Color("#d8c8a8"), D.MARBLE, 16)
			d.hang("chand", 0, 3.4, 3.0, .3, 2.0)
			for s in [-1, 1]:
				d.hang("chand", s * 4.6, 7.2, 1.8, .4, 1.2)
			d.put("clock", .6, V - .3, 0, 0, Color.WHITE, 1.15, true); d.lamp(-4.0, 3.2, 1.6, 1.0); d.lamp(4.0, 3.2, 1.6, 1.0)
			p.clerk = d.w(-3.4, 9.5); p.till = d.w(-3.4, 7.7); p.acts = {room = d.w(-3.4, 7.7)}
		"museum":
			var base := func(u: float, v: float, s: float, h: float) -> void: d.box(u, 0, v, s, h, s, Color("#e8e4da"), D.PLASTER, true); d.shade(u, v, s, s)
			base.call(-3.6, 4.0, .7, 1.0); d.put("bust", -3.6, 4.0, 0, 1.0, Color.WHITE, 1.5); base.call(3.6, 4.0, .7, 1.0); d.put("horse", 3.6, 4.0, -40, 1.0, Color.WHITE, 3.0); base.call(-3.6, 9.0, .9, .8); d.put("vase", -3.6, 9.0, 0, .8, Color("#3a5a8a", .3), 2.2); base.call(3.6, 9.0, .9, .8); d.put("chess", 3.6, 9.0, 30, .8, Color.WHITE, 1.5); d.glass(3.6, .8, 9.0, .9, .6, .9, Color(.8, .92, .95, .14))
			d.box(0, 0, 7.0, 3.0, .3, 6.0, Color("#d8d2c4"), D.PLASTER, true); d.shade(0, 7.0, 3.0, 6.0); d.put("barrel", -.8, 5.2, 0, .3); d.put("barrel", .1, 5.0, 60, .3); d.put("crate", .9, 5.6, 20, .3); d.put("crate", .7, 5.6, 40, .65); _ship(d, 0, .3, 8.0)
			for q in 4:
				for s in [-1, 1]:
					d.put(["pic1", "pic2", "pic1", "pic2"][q], s * (X - .02), 2.0 + q * 3.6, -s * 90, 1.4, Color.WHITE, 1.7); d.box(s * (X - .03), 1.15, 2.0 + q * 3.6 + 1.2, .02, .14, .22, Color("#f4f0e6")); d.lamp(s * (X - 1.7), 3.9, 2.0 + q * 3.6, .8)
			for q in 3:
				d.put(["pic2", "pic1", "pic2"][q], -4.4 + q * 4.4, V - .02, 0, 1.3, Color.WHITE, 1.9); d.lamp(0, 4.4, 3.0 + q * 4.6, 1.8); d.tube(0, 3.0 + q * 4.6, 2.4, .0)
			d.lamps = d.lamps.filter(func(e): return e.w > 0)
			for s in [-1, 1]:
				d.put("bench", s * 5.4, 6.5, -s * 90, 0, Color.WHITE, 1.1, true); d.seat(p, s * 5.4, 6.5, s * 9, 6.5, .42); d.seat(p, s * 4.6, 2.2, s * 9, 2.2, 0.0); d.seat(p, s * 2.4, 12.6, s * 2.4, 17.0, 0.0)
			d.counter(-5.4, .6, 2.4, .7, 1.05, Color("#3a342c"), D.WOOD, Color("#d8d2c4"), D.MARBLE); p.clerk = d.w(-5.4, 1.5); p.till = d.w(-4.6, 2.4); p.acts = {show0 = d.w(-3.6, 5.0), show1 = d.w(3.6, 5.0), show2 = d.w(0, 10.7), show3 = d.w(3.6, 10.1), show4 = d.w(-3.6, 10.1)}
	if not p.has("cases") and p.k == "gem": p.cases = []

## 돈이 있는 가게의 뒷방: 벽, 금고, 경보 상자, CCTV, 상자 더미
static func _back(p: Dictionary, d: Deco) -> void:
	var wall: Array = d.back_wall; var trim := Color(wall[1]).darkened(.35) if p.k in ["mart", "wear"] else Color("#4a3222")
	for e in [[-3.9, 4.2], [3.0, 6.0]]:
		d.box(e[0], 0, 7.4, e[1], d.H, .16, Color(wall[1]).darkened(.05), wall[0], true)
	for e in [-1.86, .06]:
		d.box(e, 0, 7.4, .12, 2.2, .24, trim, D.WOOD)
	d.box(-.9, 2.2, 7.4, 2.04, d.H - 2.2, .16, Color(wall[1]).darkened(.05), wall[0]); d.box(-.9, 2.16, 7.4, 2.04, .1, .24, trim, D.WOOD)
	d.box(4.6, .06, 9.4, 1.1, 1.2, .9, Color("#5a6468"), D.METAL, true); d.box(4.6, .14, 8.93, .96, 1.04, .05, Color("#4a5458"), D.METAL)
	for a in 4:
		d.box(4.75, .72 - (.12 if a % 2 else .012), 8.88, .024 if a % 2 else .24, .24 if a % 2 else .024, .03, Color("#d8dcde"), D.METAL)
	d.box(4.35, .62, 8.88, .12, .16, .03, Color("#1c1d20")); d.glow(4.35, .72, 8.86, .08, .03, .01, Color(.3, 1.8, .5)); d.shade(4.6, 9.3, 1.1, 1.1, .7)
	d.box(-5.92, 1.2, 8.8, .12, .6, .45, Color("#8f2f2a"), D.PLAIN); d.glow(-5.85, 1.62, 8.8, .04, .06, .06, Color(.3, 1.6, .5)); d.put("alarm", -5.97, 8.2, 90, 1.35, Color.WHITE, 1.4); d.put("cctv", 5.6, 6.9, -30, 2.5, Color.WHITE, .8); d.glow(5.5, 2.6, 6.72, .02, .02, .02, Color(2.5, .2, .1))
	d.put("rack3", -4.6, 9.5, 0, 0, Color.WHITE, 1.0, true)
	for q in 3:
		d.put("box", -4.8 + q * .3, 9.5, q * 30, .1 + q * .6, Color.WHITE, .7)
	d.put("box", -3.3, 9.5, 10, 0, Color.WHITE, 1.2, true); d.put("box", -3.35, 9.5, 40, .42, Color.WHITE, 1.0); d.put("crate", -2.2, 9.5, 4, 0, Color.WHITE, 1.0, true); d.put("truck", 1.4, 9.4, 30); d.put("draw", 2.7, 9.6, 0, 0, Color.WHITE, 1.0, true); d.tube(-3.0, 8.7, 1.2, .55, false); d.tube(3.0, 8.7, 1.2, .55, false)

## 세탁기의 둥근 유리문
static func _port(d: Deco, u: float, y: float, v: float, s: float) -> void:
	for e in [[.27, .24, Color("#c4c8ca"), 0.0], [.21, .0, Color("#1a2024"), .006]]:
		var N := 18; var c := d.w(u - s * e[3], v); var X := Vector3(d.axis.x, 0, d.axis.y); var o := Vector3(c.x, d.fl + y, c.y); d.sf.m = D.METAL if e[1] > 0 else D.GLOSS; var nr := Vector3(-d.side.x * s, 0, -d.side.y * s)
		for q in N:
			var a := TAU * q / N; var b := TAU * (q + 1) / N; var P := func(t: float, r: float) -> Vector3: return o + X * cos(t) * r + Vector3.UP * sin(t) * r
			var f := [P.call(a, e[0]), P.call(b, e[0]), P.call(b, e[1]), P.call(a, e[1])]; if (f[1] - f[0]).cross(f[3] - f[0]).dot(nr) < 0: f = [f[1], f[0], f[3], f[2]]
			d.sf.face(f[0], f[1], f[2], f[3], e[2], [Vector2.ZERO, Vector2.ZERO, Vector2.ZERO, Vector2.ZERO])
## 역기 원판 (옆으로 누운 원기둥, 축이 v)
static func _plate(d: Deco, u: float, y: float, v: float, r: float, t: float) -> void:
	var c := d.w(u, v); var A := Vector3(d.axis.x, 0, d.axis.y); var S := Vector3(d.side.x, 0, d.side.y); var o := Vector3(c.x, d.fl + y, c.y); var rings := []
	for e in [[-t / 2, r * .94], [-t / 2 + .006, r], [t / 2 - .006, r], [t / 2, r * .94]]:
		var q := []
		for j in 14: var a := TAU * j / 14; q.append(o + A * e[0] + S * cos(a) * e[1] + Vector3.UP * sin(a) * e[1])
		rings.append(q)
	d.sf.m = D.GLOSS; d._loft(rings, Color("#1f2124"))
static func _bell(d: Deco, u: float, y: float, v: float, r: float) -> void: d.box(u, y + r - .012, v, .024, .024, .3, Color("#c4c8ca"), D.METAL); for s in [-1, 1]: _plate(d, u, y + r, v + s * .13, r, .1)
## 오락기
static func _cab(d: Deco, u: float, v: float, deg: float, scr: int, col: Color) -> void:
	var a := deg_to_rad(deg); var f := Vector2(sin(a), -cos(a)); var ax := absf(f.x) > .5; var B := func(o: float, y: float, dp: float, h: float, wd: float, c: Color, m: int) -> void: d.box(u + f.x * o, y, v + f.y * o, dp if ax else wd, h, wd if ax else dp, c, m)
	for s in [-1, 1]:
		d.box(u + (0.0 if ax else s * .33), 0, v + (s * .33 if ax else 0.0), .78 if ax else .03, 1.82, .03 if ax else .78, col, D.GLOSS)
	B.call(-.05, 0, .62, .82, .64, Color("#17181c"), D.PLAIN); B.call(-.22, .82, .3, 1.0, .64, Color("#0e0f12"), D.PLAIN); B.call(.22, .82, .34, .06, .64, col.lightened(.15), D.GLOSS); d.label(D.ART_L, 14 + scr, 4, u + f.x * -.05, .98, v + f.y * -.05, .54, .46, .012, true, Vector2.ONE, deg)
	d.glow(u + f.x * .1, 1.56, v + f.y * .1, .3 if ax else .62, .2, .62 if ax else .3, col.srgb_to_linear() * 2.2); B.call(.02, 1.76, .5, .05, .66, col.darkened(.3), D.GLOSS); d.block(u, v, .78 if ax else .68, .68 if ax else .78, 1.8); d.shade(u, v, .78 if ax else .68, .68 if ax else .78)
	for q in 3:
		d.turned(u + f.x * .24 + (0.0 if ax else -.05 + q * .1), .88, v + f.y * .24 + (-.05 + q * .1 if ax else 0.0), [[.02, 0.0], [.02, .015], [.0, .02]], Color(["#e8302a", "#f0c020", "#30a0e0"][q]), D.GLOSS, 8)
	d.turned(u + f.x * .24 + (0.0 if ax else -.2), .88, v + f.y * .24 + (-.2 if ax else 0.0), [[.008, 0.0], [.008, .07], [.024, .08], [.024, .11], [.0, .12]], Color("#1c1d20"), D.GLOSS, 8)
## 옛 돛단배 모형
static func _ship(d: Deco, u: float, y: float, v: float) -> void:
	var c := d.w(u, v); var A := Vector3(d.axis.x, 0, d.axis.y); var S := Vector3(d.side.x, 0, d.side.y); var o := Vector3(c.x, d.fl + y, c.y); var rings := []
	for q in 9:
		var t := q / 8.0; var hw := .42 * pow(sin(clampf(t * .93 + .07, 0, 1) * PI), .55) + .01; var z := lerpf(-1.5, 1.6, t); var dk := .78 + .22 * pow(absf(t - .45) * 2, 2); var kl := .22 + .35 * pow(maxf(0, t - .7) / .3, 2)
		var g := []
		for e in [[0, kl], [.45, kl + .1], [.9, .55], [1, dk], [.9, dk + .02], [-.9, dk + .02], [-1, dk], [-.9, .55], [-.45, kl + .1]]: g.append(o + A * z + S * e[0] * hw + Vector3.UP * e[1])
		rings.append(g)
	d.sf.m = D.WOOD; d._loft(rings, Color("#6a4028"))
	for m in 3:
		var z := -.9 + m * .95; var h: float = [2.2, 2.7, 2.1][m]; var q := v - z; d.box(u, y + .8, q, .035, h, .035, Color("#8a6040"), D.WOOD)
		for k in 3:
			d.box(u, y + 1.15 + k * h * .27, q - .05, 1.25 - k * .28, h * .23, .015, Color("#e4d8bc"), D.CLOTH); d.box(u, y + 1.15 + k * h * .27 + h * .23, q - .03, 1.35 - k * .28, .025, .025, Color("#6a4028"), D.WOOD)
	for s in [-1, 1]:
		d.box(u, y, v + s * .7, .5, .3, .08, Color("#3a2418"), D.WOOD)
