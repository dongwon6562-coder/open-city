extends SceneTree
## 사람 목소리: 남녀가 맞는지, 말할 때만 소리가 나는지, 말이 끊기면 그치는지, 쓰러지면 앓는지, 여럿이 달아나면 웅성이는지. throat.gd
var g; var bad := 0; var S; var log := {}
func ok(c: bool, s: String) -> void: print("통과 " if c else "실패 ", s); bad += 0 if c else 1
func wait(n: int) -> void:
	for i in n:
		await physics_frame
		for p in g.people.list: if p.vox: var k: String = p.vox.stream.resource_path.get_file().trim_suffix(".ogg").rstrip("0123456789"); log[k + (":w" if p.long else ":m")] = log.get(k + (":w" if p.long else ":m"), 0) + 1
func _initialize() -> void: _run.call_deferred()
func _run() -> void:
	seed(4); S = root.get_node("Sfx"); g = load("res://main.tscn").instantiate(); root.add_child(g); g.start(); g.hour = 13; g.weather.set_kind("clear", true); await wait(30)
	for p in g.people.list: if p != g.me: p.gone = true
	await wait(20); var o := Vector2(g.px, g.pz); var f := Vector2(sin(g.cam_yaw), cos(g.cam_yaw)); var H = g.street.chats; var seen := {}
	for w in 6: # 남녀 짝을 바꿔 가며 이야기시킨다
		var a = g.street.person(o + f * 4 + Vector2(1, 0), 0); var b = g.street.person(o + f * 4 - Vector2(1, 0), 0); a.long = w % 2 == 0; b.long = w % 3 == 0; var T = H.start([a, b], o + f * 4, .4, true, ["argue", "small", "sad"][w % 3]); await wait(300); for p in T.who: seen[p] = true
		if w == 5:
			for p in T.who: p.say_t = 2.0
			await wait(12); var on: bool = T.who.any(func(p): return p.vox != null); for p in T.who: p.say_t = 0
			T.left = 9; await wait(60); ok(on and T.who.all(func(p): return p.vox == null), "말이 끊기면 소리도 그친다")
		H._end(T, false); for p in T.who: p.gone = true
		await wait(10)
	print(log); ok(log.keys().any(func(k): return k.begins_with("talkw")) and log.keys().any(func(k): return k.begins_with("talkm")) and log.keys().any(func(k): return k.begins_with("angry")), "이야기와 말다툼 소리가 난다")
	ok(log.keys().all(func(k): return k.get_slice(":", 0).right(1) == k.right(1)), "남녀 목소리가 맞는다"); log = {}
	var v = g.street.person(o + f * 5, 0); g.people.knock(v, 2, 0, 1.0); v.hp = 30; v.down = 9; await wait(420); print(log); ok(log.keys().any(func(k): return k.begins_with("groan")), "쓰러지면 앓는다"); v.gone = true
	var L := []; for i in 7: var p = g.street.person(o + f * 6 + Vector2.from_angle(i) * 2, 0); p.flee = 5; p.fx = o.x; p.fz = o.y; L.append(p)
	await wait(20); ok(S.spots.any(func(s): return s.stream and s.stream.resource_path.contains("horror")), "여럿이 달아나면 놀란 소리가 난다")
	print("끝남 실패 %d" % bad); quit(bad)
