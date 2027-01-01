class_name Closet
## 날씨와 동네, 시간에 맞춰 옷을 고른다. 같은 주민은 같은 날씨와 동네에서 늘 같은 옷을 입는다(부르는 쪽이 씨앗을 고정한다)

const COAT := ["#b08a5a", "#2a2e36", "#6a6460", "#3b4a3e", "#5a3030", "#8b7355", "#1f2b3f", "#a39a8a"]
const SLICK := ["#d9a51e", "#2f4a6b", "#4d5b3a", "#a8322a", "#30353b", "#7f9aa8"]
const SWEAT := ["#6d7278", "#24272c", "#7a2f34", "#2d4438", "#33466b", "#c9c3b4", "#8a6d4a"]
const PRINT := ["#a8443f", "#2f5d6e", "#d9c7a0", "#4d5f3f", "#5b4770", "#23262c", "#c98a7d", "#ece6da"]
const SUITS := ["#23272f", "#2f3a4d", "#4a4640", "#6a6d72", "#3a3230"]
## 동네마다 즐겨 입는 옷: [외투, 정장, 후드, 데님, 원피스나 치마, 운동복]의 몫. 나머지는 사람마다 정해진 평소 옷
const TASTE := {tower = [.16, .24, .03, .03, .16, .02], mid = [.14, .10, .10, .07, .18, .06], old = [.12, .05, .12, .14, .18, .04], row = [.08, .03, .20, .14, .14, .06], beach = [.0, .0, .08, .08, .30, .16], fact = [.03, .0, .22, .24, .05, .03], sub = [.06, .02, .16, .12, .18, .14], town = [.05, .01, .12, .24, .16, .06], wild = [.06, .0, .14, .26, .06, .10]}

static var cold := false ## 겨울이면 누구나 두껍게 입는다(weather.gd가 정한다)
const DOWN := ["#23262c", "#2f3a4d", "#5a3030", "#3b4a3e", "#6a6460", "#8b3a2c", "#1f2b3f", "#7a6a52", "#45505c"]
static func _winter(p, r: float, r2: float) -> void:
	p.bare = false; p.cut.z = 0; p.cut.y = 0; p.shades = false
	if p.hat in ["", "ball"] and randf() < (.55 if p.job != "suit" else .2): p.hat = "beanie"; p.hatc = _any(["#23262c", "#7a2f34", "#33466b", "#5a5a5c", "#c9c3b4", "#2d4438", "#8a6d4a"])
	if p.job == "hard": return
	if r < (.62 if p.job != "suit" else .9): _on(p, "coat", _pants(p), COAT + DOWN)
	elif r < .86: _on(p, "hoodp", _pants(p), SWEAT + DOWN)
	else: _on(p, "jacket" if p.long else "denim", _pants(p), DOWN)
	if r2 < .4: p.legs = _any(["#1f242e", "#2b2f36", "#2b3850", "#3a332c"])
static func _any(l: Array) -> Color: return Color(l[randi() % l.size()])

static func dress(p, place: String, rain: float, hour: float) -> void:
	p.wear = ["", ""]; p.specs = randf() < (.4 if p.old else .13) and not p.shades
	var r := randf(); var r2 := randf(); var work: bool = p.job == "hard"; var night := hour < 6.5 or hour > 20.0; var f: bool = p.long
	if night and p.shades: p.shades = false
	if p.kind != "ped": return
	if cold: _winter(p, r, r2); return
	if rain > .15: # 비: 우비와 장화, 후드, 외투
		if r < .34 and p.job != "suit": _on(p, "rain", "rboot" if r2 < .6 else _pants(p), SLICK)
		elif r < .52 and not work and p.job != "suit": _on(p, "hoodp", _pants(p), SWEAT)
		elif r < .80 and not work: _on(p, "coat", _pants(p), COAT)
		if p.wear[0] == "rain" and p.hat in ["fedora", "cloche", "ball"]: p.hat = ""
		if p.wear[0] != "": return
		p.cut.z = 0; p.bare = false # 나머지도 짧은 옷은 안 입는다
	if work or p.job == "suit" and place != "beach" and r > .3: return
	if p.job == "suit" and p.wear[0] == "":
		if r < .14: var c: Color = p.legs; _on(p, "coat", _pants(p), COAT); p.legs = c; _hat(p, .35)
		elif not f and r < .3: _on(p, "dsuit", "suit3", SUITS); p.legs = p.top
		return
	if p.top.is_equal_approx(Color("#6fa9b8")) or p.top.is_equal_approx(Color("#ece8dd")): return # 병원과 부엌의 일옷
	var t: Array = TASTE.get(place, TASTE.mid); var w := t.duplicate()
	if night: w[0] += .12; w[2] += .08; w[4] *= .6; w[5] *= .4
	if p.old: w[0] += .12; w[2] *= .2; w[5] *= .3
	var k := 0
	while k < 6 and r >= w[k]: r -= w[k]; k += 1
	if k == 6 and f and p.jacket and r2 < .7: _on(p, "jacket", _pants(p), COAT + ["#7d3b36", "#4d5f3f"]) # 사무직이 아니면 정장 대신 점퍼
	match k:
		0: _on(p, "coat", _pants(p), COAT); _hat(p, .3)
		1:
			if f: p.job = "suit"; p.jacket = true; p.bare = false; p.top = _any(SUITS); p.legs = p.top.darkened(.12); p.skirt = p.legs; p.inner = Color("#efece4"); p.cut.y = 0; p.cut.z = 0
			else: _on(p, "dsuit", "suit3", SUITS); p.legs = p.top; _hat(p, .25)
		2: _on(p, "hoodp", "legg" if f and r2 < .4 else "shorts" if not f and r2 < .2 and place == "beach" else _pants(p), SWEAT)
		3:
			if f: _on(p, "jacket", "fjeans", ["#3f5876", "#2b3850", "#55657a", "#3a332c", "#6b4a35"])
			else: _on(p, "denim", "denim", ["#c9d3da", "#5d7892", "#e6e1d4", "#7d3b36", "#3d4f63"]); p.legs = _any(["#2b3850", "#3f5270", "#1f242e"])
		4:
			if not f: return
			if r2 < .62 or p.old: var d: String = ["shift", "sun", "flap"][randi() % 3]; _on(p, d, "bare" if d == "shift" else "bare2", PRINT)
			else: _on(p, "knit" if r2 < .8 else "blouse", "skater", PRINT); p.cut.w = 1; p.skirt = _any(["#23262c", "#6b3a42", "#38506e", "#7a6a4a", "#5a5e64"])
			_hat(p, .12)
		5:
			if f: _on(p, "hoodp", "legg", SWEAT); p.legs = _any(["#1c1e23", "#2b3448", "#3a2f3f"])
			else: p.bare = true; p.jacket = false; p.cut.z = .47; p.top = _any(SWEAT); p.legs = _any(["#1c1e23", "#33466b", "#4a4f57"])

static func _on(p, a: String, b: String, c: Array) -> void:
	if a == "coat" and randf() < .45: a = "coat2" # 단추 두 줄
	p.wear = [a, b]; p.jacket = false; p.bare = false; p.cut.y = 0; p.cut.z = 0; p.cut.w = 0; p.top = _any(c)
	if a in ["coat", "coat2", "dsuit", "rain"]: p.inner = _any(["#efece4", "#dfe6ea", "#e8dccb", "#9fb4bd", "#2b2f36"])
static func _pants(p) -> String: return ("fjeans" if randf() < .6 else "wool") if p.long else ("jeans" if randf() < .5 else "wool" if randf() < .6 else "boots")
static func _hat(p, odds: float) -> void:
	if randf() < odds and p.hat == "": p.hat = "cloche" if p.long else "fedora"; p.hatc = _any(["#2a2725", "#4a3a2c", "#5a5a5c", "#23303f", "#6b2f2f"])
