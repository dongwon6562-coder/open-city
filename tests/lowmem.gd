extends SceneTree
## 폰이 메모리가 모자란다고 할 때: 들렀던 가게를 치우고, 다시 들어가도 멀쩡한지. -s tests/lowmem.gd
var g; var R; var bad := 0
func ok(c: bool, s: String) -> void: print("통과  " if c else "실패  ", s); bad += 0 if c else 1
func f(n: int) -> void: for i in n: await physics_frame
func warn() -> void: g._shed = -1e9; g.meter._notification(Node.NOTIFICATION_OS_MEMORY_WARNING)
func sum(p) -> Array: return [p.cols.size(), p.seats.size(), p.acts.size(), p.get("cases", []).size(), p.room.get_child_count()]
func _initialize() -> void: _go.call_deferred()
func _go() -> void:
	seed(3); DirAccess.remove_absolute("user://save.json"); var C = root.get_node("City"); g = load("res://main.tscn").instantiate(); root.add_child(g); await f(3); g.start(); g.hour = 14.0; R = g.rooms; while g.ready_k < 1: await f(5)
	var L: Array = R.list.filter(func(p): return p.k in ["gem", "food", "gun", "wear", "mart", "cafe"]).slice(0, 6); var was := []; var near := func(p) -> int: return C.hits(p.at.x, p.at.y, 14.0, -39.5).size()
	for p in L: g.respawn(p.at); await f(3); R.enter(p); await f(10); was.append([sum(p), near.call(p)]); R.leave(); await f(3)
	var q0: int = g.quality; g.auto_quality = true; var far: float = C.FAR; warn(); await f(5)
	ok(L.all(func(p): return not p.has("room")), "들렀던 가게 %d곳을 치움" % L.size()); ok(g.quality == q0 - 1 and C.FAR < far, "화질과 먼 거리 줄임"); ok(near.call(L[0]) == 0, "벽도 치움"); ok(FileAccess.file_exists("user://save.json"), "먼저 저장함")
	for i in L.size(): var p = L[i]; g.respawn(p.at); await f(3); R.enter(p); await f(10); var now := [sum(p), near.call(p)]; ok(now == was[i], "%s 다시 들어가도 같음 %s" % [p.name, "" if now == was[i] else str(was[i], " → ", now)]); warn(); await f(30); ok(R.cur == p and p.has("room"), "안에 있을 때는 그대로"); R.leave(); await f(3)
	var M = g.metro; var s = load("res://scripts/metro.gd").stations[0]; g.respawn(s.at); await f(3); R.enter(s); warn(); await f(120); ok(R.cur == s and g.me.inside, "지하철 안에서도 멀쩡함"); R.leave(); await f(5); for i in 6: warn(); await f(20)
	ok(C.FAR >= 700 and g.quality == 0, "여러 번 알려도 끝까지 줄지 않음 %.0f" % C.FAR); print("결과 ", "모두 통과" if bad == 0 else "실패 %d" % bad); quit(bad)
