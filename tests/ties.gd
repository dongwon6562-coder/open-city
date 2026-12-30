extends SceneTree
## 인연 검사: hide 숨겨 주기, tip 귀띔, join 부하 되기, spite 앙심과 사과, mood 동네 분위기, save
var g; var bad := 0; var C; var W; var Tn; var T; var F
func _initialize() -> void: _go.call_deferred()
func ok(c: bool, s: String) -> void:
	print("통과  " if c else "실패  ", s); if not c: bad += 1
func wait(n: int) -> void: for i in n: await physics_frame
func _go() -> void:
	root.get_node("Sfx").enabled = false; DirAccess.remove_absolute("user://save.json"); W = load("res://scripts/world.gd"); Tn = load("res://scripts/town.gd"); C = root.get_node("City"); root.disable_3d = true
	g = load("res://main.tscn").instantiate(); root.add_child(g); g.auto_quality = false; await wait(4); g.start(); await wait(4); T = g.ties; F = g.folk
	var a := OS.get_cmdline_user_args()
	for k in ["hide", "tip", "join", "spite", "mood", "save"]:
		if a.is_empty() or k in a: g.clear_stars(); g.state = "play"; g.health = 100.0; g.estate.wipe(); g.job = {}; g.cash = 50000; F.mem = {}; F.hood = {}; F._talked = {}; g.me.down = 0; await call(k)
	print("결과 ", "모두 통과" if bad == 0 else "%d개 실패" % bad); quit(bad)
func to(v: Vector2) -> void: g.respawn(v); g.me.down = 0; await wait(3)
func friend(l: float, y := "help") -> int: ## 시작점 가까이에 사는 사람
	var best := -1; var bd := 1e9
	for s in F.souls: if not s.old and s.nerve > .5 and not F._clerks.has(s.id) and not F.mem.has(s.id): var d: float = F.at(s.home).distance_to(Tn.start); if d < bd and d > 60: bd = d; best = s.id
	F.mem[best] = {l = l, n = 3, t = g.clock, w = "", y = y, a = true}; return best
func hide() -> void:
	var id := friend(6.0); var v: Vector2 = F._door_of(F.souls[id]); ok(W.land(v.x, v.y) > .5 and C.hits(v.x, v.y, .3, C.ground(v.x, v.y) + .6).is_empty(), "문 앞에 설 수 있음"); await to(v + Vector2(40, 0)); g._set_stars(2); await wait(60); ok(T.nook.size() > 0 and T.nook.id == id, "숨을 집 %s" % T.nook)
	g.me.x = v.x; g.me.z = v.y; g.px = v.x; g.pz = v.y; await wait(3); ok(g.hud._use_name() == "숨겨 달라고 하기", "버튼 " + g.hud._use_name()); g.seen = true; T.use(); ok(g.stars == 2, "보고 있으면 거절"); g.seen = false; var h: float = g.clock; T.use(); await wait(5); ok(g.stars == 0 and g.clock >= h + 1 and g.law.known.is_empty(), "숨음"); g.hud.queue_redraw(); g._set_stars(1); await wait(60); ok(T.nook.is_empty(), "같은 집은 바로 또 못 씀")
func tip() -> void:
	await to(Tn.start); g.estate.mine["cars0"] = {held = 0.0, up = {}, boost = 0.0}; g.estate.mine["bar0"] = {held = 900.0, up = {}, boost = 0.0}; g.crew.settle("war"); var seen := {}
	for i in 40: var s: String = T.tip(); var k := "raid" if "핀치" in s else "car" if "찾는다던" in s else "stash" if "봉투" in s else "buoy" if "부표" in s else ""; if k != "" and not seen.has(k): seen[k] = s
	print(seen.values()); ok(seen.size() == 4, "귀띔 네 가지 %s" % [seen.keys()]); var c0: int = g.cash; var st: Vector2 = T.stash.at; await to(st); await wait(60); ok(g.cash > c0 and T.stash.is_empty(), "돈 찾음 +%d" % (g.cash - c0))
	await to(T.lead.at + Vector2(6, 0)); await wait(60); ok(T.lead.size() > 0 and T.lead.c != null and T.lead.c.type == T.lead.type, "차가 서 있음"); ok(g.estate.plan != "", "습격 예고"); await to(Tn.start); g.way_pt = null; g.estate._raid_t = 2.0; await wait(260); ok(g.estate.raid.size() > 0 and g.estate.raid.gang, "예고한 습격"); g.estate.drop()
func join() -> void:
	await to(Tn.start); var id := friend(8.0); var p = F.body(id, "ped", Vector2(g.px + 1.5, g.pz + 1)); F.out[id] = p; g.law.greet(p); ok(T.offer.size() > 0, "제안: " + p.say); ok(g.hud._use_name() == "부하로 받기", "버튼"); T.use(); await wait(60); var k := "r%d" % id; ok(g.crew.men.has(k) and g.crew.body.has(k), "부하가 됨 %s" % [g.crew.spec(k).slice(0, 7)]); ok(F.doing(id) == "내 부하로 일하는 중", "명부"); var js := JSON.stringify(g.shops.pack()); g.shops.unpack(JSON.parse_string(js)); ok(g.crew.men.has(k), "저장"); await wait(60); g.hud.open_menu(); g.hud.gang = true; g.hud.queue_redraw(); await process_frame; await process_frame; g.hud.gang = false; g.hud.folks = true; g.hud.queue_redraw(); await process_frame; await process_frame; g.hud.close_menu()
	g.crew.fire(k); ok(not g.crew.men.has(k) and F.mem[id].l == 6.0, "내보내면 서운해함")
	var q := friend(5.0); var p2 = F.body(q, "ped", Vector2(g.px + 1.5, g.pz + 1)); g.law.greet(p2); ok(T.offer.is_empty() and T.stash.size() + T.lead.size() + int(g.way_pt != null) > 0, "귀띔: " + p2.say)
func spite() -> void:
	var id := friend(-7.0, "hit"); g.estate.mine["bar0"] = {held = 900.0, up = {}, boost = 0.0}; var d0: int = g.estate.daily("bar0"); ok(T.spite(id) and g.estate.mine.bar0.get("mess", false) and g.estate.daily("bar0") < d0 * .7, "유리창 %d → %d" % [d0, g.estate.daily("bar0")]); var it: Array = g.estate.items({id = "bar0"}); ok(it.any(func(q): return q.n == "깨진 유리창 고치기"), "고치기"); g.estate._mend("bar0", 300); ok(g.estate.daily("bar0") == d0, "고침")
	g.crew.men["bruno"] = {st = "post", id = "bar0", xp = 0, owe = 0, till = 0.0}; T.spite(id); ok(not g.estate.mine.bar0.get("mess", false), "부하가 막음")
	F.mem[id].l = -6.0; await to(F._door_of(F.souls[id])); await wait(40); ok(g.hud._use_name().begins_with("사과하기"), g.hud._use_name()); var c0: int = g.cash; T.use(); ok(F.mem[id].l > 0 and g.cash < c0, "사과 -%d" % (c0 - g.cash)); await wait(40); ok(T.label() == "", "끝")
func mood() -> void:
	var p: Dictionary = g.estate.place("bar0"); g.estate.mine["bar0"] = {held = 0.0, up = {}, boost = 0.0}; var a: int = g.estate.daily("bar0"); F.deed(p.at, "guard", 70.0); var b: int = g.estate.daily("bar0"); F.deed(p.at, "shot", -150.0); var c: int = g.estate.daily("bar0"); ok(b > a and c < a, "동네 평판과 수입 %d %d %d" % [c, a, b])
	await to(Tn.start); g.hour = 13.0; await wait(400); F.hood = {}; F.deed(Tn.start, "guard", 80.0); var n := [0, 0]; for i in 60:
		for q in g.people.list: q.call = 0; q.flee = 0
		g.clear_stars(); g.law.crime(.4); for q in g.people.list: if q.call > 0: n[0] += 1
	F.hood = {}; F.deed(Tn.start, "shot", -80.0); for i in 60:
		for q in g.people.list: q.call = 0; q.flee = 0
		g.clear_stars(); g.law.crime(.4); for q in g.people.list: if q.call > 0: n[1] += 1
	ok(n[1] > n[0], "신고: 영웅 %d, 원수 %d" % n)
func save() -> void:
	T.stash = {at = Vector2(10, 20), n = 500}; g.estate.mine["bar0"] = {held = 0.0, up = {}, boost = 0.0, mess = true}; var id := friend(6.0); g.save(); g.estate.wipe(); F.mem = {}; g.load_save(); ok(T.stash.get("n", 0) == 500 and g.estate.mine.bar0.mess and F.mem.has(id), "저장하고 불러오기")
