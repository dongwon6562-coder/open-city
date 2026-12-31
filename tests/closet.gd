extends SceneTree
## 옷: 날씨와 동네, 시간에 따라 달라지는지, 고른 부품이 모두 구워져 있는지, 같은 주민은 같은 옷인지. closet.gd
var g; var bad := 0
func ok(c: bool, s: String) -> void: print("통과 " if c else "실패 ", s); bad += 0 if c else 1
func _initialize() -> void: _run.call_deferred()
func _run() -> void:
	DirAccess.remove_absolute("user://save.json")
	seed(3); root.get_node("Sfx").enabled = false; g = load("res://main.tscn").instantiate(); root.add_child(g); g.start(); await process_frame
	var Fig = load("res://scripts/figure.gd"); var Clo = load("res://scripts/closet.gd"); var miss := {}; var many := {}; var share := {}
	for c in [["tower", 0.0, 13.0], ["mid", 0.0, 13.0], ["old", 0.0, 13.0], ["row", 0.0, 13.0], ["beach", 0.0, 13.0], ["fact", 0.0, 13.0], ["sub", 0.0, 13.0], ["town", 0.0, 13.0], ["wild", 0.0, 13.0], ["mid", 1.0, 13.0], ["mid", 0.0, 23.0]]:
		var n := {}
		for id in 400:
			var p = _one(id, c, Clo); var o: Array = Fig.look(p); var a: String = (o[1] as String).substr(6).replace("coat2", "coat"); n[a] = n.get(a, 0) + 1; many[o[1] + o[2]] = true
			for k in 4: if o[k] != "" and not ResourceLoader.exists("res://assets/people/%s_0.res" % o[k]): miss[o[k]] = true
			if p.hat != "" and not g.people._m.has(p.hat): miss[p.hat] = true
			g.people.list.erase(p)
		share["%s%d%d" % [c[0], c[1], c[2]]] = n; print(c, " ", n)
	var f := func(k: String, l: Array) -> int: return l.reduce(func(s, a): return s + share[k].get(a, 0), 0)
	ok(miss.is_empty(), "고른 옷이 모두 있다 " + str(miss.keys())); ok(many.size() > 60, "윗옷과 아래옷 짝 %d가지" % many.size())
	ok(f.call("mid113", ["rain", "coat", "hoodp"]) > 180, "비 오면 우비, 외투, 후드 %d/400" % f.call("mid113", ["rain", "coat", "hoodp"])); ok(f.call("mid013", ["rain"]) == 0, "맑으면 우비 없음")
	ok(f.call("tower013", ["suit", "dsuit", "fsuit"]) > f.call("beach013", ["suit", "dsuit", "fsuit"]) * 1.4, "도심은 정장, 바닷가는 가벼운 옷"); ok(f.call("beach013", ["coat"]) < f.call("tower013", ["coat"]), "바닷가에는 외투가 적다"); ok(f.call("mid023", ["coat", "hoodp"]) > f.call("mid013", ["coat", "hoodp"]), "밤에는 외투와 후드가 늘어난다")
	var x = _one(7, ["mid", 0.0, 13.0], Clo); var y = _one(7, ["mid", 0.0, 13.0], Clo); ok(x.wear == y.wear and x.top == y.top and x.hat == y.hat, "같은 주민은 같은 옷")
	print("끝남 실패 %d" % bad); quit(bad)
func _one(id: int, c: Array, Clo):
	seed(id * 7919 + 13); var p = g.people.make("ped", 0, 0); g.people.dress(p, g.folk.souls[id * 37 % g.folk.souls.size()]); Clo.dress(p, c[0], c[1], c[2]); return p
