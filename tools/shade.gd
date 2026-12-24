extends SceneTree
## 그늘 지도 1/2: 도시의 모든 건물 상자와 떠 있는 길을 뽑는다. godot --headless --path . -s tools/shade.gd -- 나올파일.json 뒤에 python3 tools/shade.py
var cols := []
func _initialize() -> void: _run.call_deferred()
func _run() -> void:
	var g = load("res://main.tscn").instantiate(); root.add_child(g); await process_frame
	var W = load("res://scripts/world.gd"); var B = load("res://scripts/builder.gd"); var N := int(ceil(2 * W.R / W.CH)); var keys := []
	for a in N: for b in N: if W.has_land(Vector2i(a, b)): keys.append(Vector2i(a, b))
	var res := []; res.resize(keys.size())
	var id := WorkerThreadPool.add_group_task(_one.bind(B, W, keys, res), keys.size())
	WorkerThreadPool.wait_for_group_task_completion(id); for o in res: cols.append_array(o)
	var ways := []; for w in W.ways: ways.append([w.hw, Array(w.p).map(func(v): return [v.x, v.y]), Array(w.h)])
	FileAccess.open(OS.get_cmdline_user_args()[0], FileAccess.WRITE).store_string(JSON.stringify({cols = cols, ways = ways})); print("상자 ", cols.size(), " 조각 ", keys.size()); quit()

func _one(q: int, B, W, keys: Array, res: Array) -> void:
	var b = B.make_chunk(keys[q].x, keys[q].y, false); var o := []
	for k in b.cols:
		if k.r <= 0 and k.prop == null and k.h - W.land(k.cx, k.cz) > 2.6 and minf(k.hx, k.hz) > 1.2: o.append([snappedf(k.cx, .01), snappedf(k.cz, .01), snappedf(k.hx, .01), snappedf(k.hz, .01), snappedf(k.co, .0001), snappedf(k.si, .0001), snappedf(k.h, .1), snappedf(k.y0, .1)])
	b.root.free(); res[q] = o
