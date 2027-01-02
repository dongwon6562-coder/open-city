class_name Keep
extends RefCounted
## 진행 지키기: 파일을 안전하게 쓰고, 마지막으로 멀쩡히 있던 자리(타던 것까지)를 적어 두었다가 다시 켜면 거기서 잇는다

const EVERY := 20.0 ## 이만큼마다 저장한다(초). 돈을 벌거나 살 때 등은 그때그때 따로 저장한다
var game; var at := {} ## {x, y, z, yaw, car {t, col, hp, own, mod}, horse [무늬, 색, 크기]}
var _t := 0.0; var _save := EVERY

## 새 파일에 다 쓴 뒤 이름을 바꾼다. 쓰다가 꺼져도 앞서 저장한 것은 그대로다
static func put(path: String, s: String, back := false) -> void:
	var f := FileAccess.open(path + ".new", FileAccess.WRITE)
	if f == null: return
	var ok := f.store_string(s); f.close()
	if not ok: return # 저장 공간이 없으면 옛것을 둔다
	if back and FileAccess.file_exists(path): DirAccess.rename_absolute(path, path + ".old")
	DirAccess.rename_absolute(path + ".new", path)
static func read(path: String) -> Variant:
	if not FileAccess.file_exists(path): return null
	var j := JSON.new(); return j.data if j.parse(FileAccess.get_file_as_string(path)) == OK else null
## 저장한 것을 읽는다. 깨졌거나 바꾸는 사이에 꺼졌으면 바로 앞의 것을 쓴다
static func load_(path: String) -> Dictionary:
	var a = read(path); if a is Dictionary: return a
	if not FileAccess.file_exists(path) and not FileAccess.file_exists(path + ".new"): return {} # 처음이거나 지운 것
	for e in [".new", ".old"]: var b = read(path + e); if b is Dictionary: return b
	return {}

func tick(dt: float) -> void:
	_t -= dt; _save -= dt
	if _t <= 0: _t = 1.0; note()
	if _save <= 0 and not game.story.held(): _save = EVERY; game.save()

## 지금 자리가 다시 서도 되는 곳이면 적는다. 실내, 옥상, 물속, 공중이면 그 전에 밖에 서 있던 자리가 남는다
func note() -> void:
	var g = game; var me: People.Person = g.me; if g.state != "play" or me.inside or me.down > 0 or g.sights.ride or g.street.transit.ride or g.enter_t > 0 or me.via or me.rag: return
	var o := {x = snappedf(g.px, .01), z = snappedf(g.pz, .01), yaw = snappedf(me.yaw, .01)}
	if g.car:
		var c: Cars.Car = g.car; if c.dead or c.mission or c.bus or absf(c.roll) > .9 or c.air > .1 or not c.grounded or not Rides.boat(c) and World.land(c.x, c.z) < .35 and absf(c.y - World.SEA) < .8: return
		o.x = snappedf(c.x, .01); o.z = snappedf(c.z, .01); o.y = snappedf(c.y, .01); o.yaw = snappedf(c.yaw, .01); o.car = {t = c.type, col = "#" + c.color.to_html(false), hp = roundi(c.hp), own = c.own, mod = c.mod if c.own < 0 else {}}
	elif g.saddle.on and g.saddle.air: return
	elif not g.saddle.on and (me.mo or me.air or me.hidden or City.stand(me.x, me.z, me.y) != null or World.land(me.x, me.z) < .3 and me.y < .3): return
	if not o.has("y"): o.y = snappedf(g.saddle.on.y if g.saddle.on else me.y, .01)
	if absf(o.y - (World.SEA if o.has("car") and Cars.TYPES[o.car.t].get("cls", "") == "boat" else City.ground(o.x, o.z, o.y + .3))) > .9: return
	var h = g.saddle.mine
	if not g.car and h != null and not h.dead and not h.gone and Vector2(h.x - o.x, h.z - o.z).length() < 40: o.horse = [snappedf(h.pat, .001), "#" + Color(h.col, 1).to_html(false), snappedf(h.size, .01)]; if g.saddle.on: o.yaw = snappedf(h.yaw, .01)
	at = o

## 저장한 자리를 읽는다. 켤 때 거리를 그 둘레부터 만들도록 사람을 먼저 옮긴다
func unpack(d: Variant) -> void:
	at = {}; if not d is Dictionary or not (d.has("x") and d.has("z") and d.has("y")): return
	var v := Vector2(float(d.x), float(d.z)); if not v.is_finite() or v.x < World.X0 + 20 or v.y < World.Z0 + 20 or v.x > World.X0 + World.SPAN - 20 or v.y > World.Z0 + World.SPAN - 20: return
	at = d; game.me.x = v.x; game.me.z = v.y; game.me.y = City.ground(v.x, v.y, float(d.y) + .3); game.px = v.x; game.pz = v.y

## 시작을 누르면 그 자리에 선다. 타던 차, 보트, 말도 데려온다
func place() -> bool:
	if at.is_empty(): return false
	var g = game; var o := at; var me: People.Person = g.me; var y := float(o.y); var yaw := float(o.get("yaw", 0)); var v := Vector2(float(o.x), float(o.z)); var q = o.get("car"); var boat := false
	City.stream(v.x, v.y, true)
	if q is Dictionary and Cars.TYPES.has(q.get("t", "")):
		var i := int(q.get("own", -1)); var own: bool = i >= 0 and i < g.shops.garage.size() and g.shops.garage[i].t == q.t; if i >= 0 and not own: q = null # 그 사이에 판 차
		else:
			boat = Cars.TYPES[q.t].get("cls", "") == "boat"
			for c in g.cars.list: if Vector2(c.x - v.x, c.z - v.y).length() < 8 + Cars.TYPES[q.t].L / 2: c.gone = true
			g.cars.list = g.cars.list.filter(func(c): return not c.gone)
			var c: Cars.Car = g.cars.make(q.t, v.x, v.y, yaw, "player", q.get("col", ""), y + .3)
			if own: c.own = i; c.mod = g.shops.garage[i]; c.spec = g.shops.spec_of(c.mod); g.shops.last_car = i
			else:
				c.mod = {}; var m = q.get("mod"); if m is Dictionary: for k in m: c.mod[k] = int(m[k]) if m[k] is float else m[k]
			c.hp = clampf(float(q.get("hp", c.spec.hp)), c.spec.hp * .35, c.spec.hp); g._enter(c); g.enter_t = 0.0; me.via = {}; me.hidden = true
			me.x = v.x; me.z = v.y; me.y = c.y; g.px = v.x; g.pz = v.y; me.yaw = yaw; g.cam_yaw = yaw; g.snap_eye = true; return true
	var y0 := City.ground(v.x, v.y, y + .3); if q is Dictionary or absf(y0 - y) > 1.5: v = World.keep(v.x, v.y); y0 = City.ground(v.x, v.y)
	if City.hits(v.x, v.y, .34, y0 + .5).size() or City.solid_at(v.x, v.y, y0 + .9, false): v = City.way_out(v.x, v.y, y0); y0 = City.ground(v.x, v.y)
	me.x = v.x; me.z = v.y; me.y = y0; me.yaw = yaw; g.px = v.x; g.pz = v.y; g.cam_yaw = yaw; g.snap_eye = true
	var h = o.get("horse")
	if h is Array and h.size() == 3:
		var r := RandomNumberGenerator.new(); r.seed = 1; var s := v + Vector2(cos(yaw), -sin(yaw)) * 1.5; if City.hits(s.x, s.y, .7, y0 + .8).size(): s = v - Vector2(cos(yaw), -sin(yaw)) * 1.5
		var b = g.animals.make(Animals.HORSE, s.x, s.y, r); b.pat = float(h[0]); b.col = Color(Color(h[1]), .4); b.size = float(h[2]); b.yaw = yaw; b.st = "wait"; b.t = 9e9; b.pal = 1e6; g.saddle.mine = b
	return true
