class_name Idle
## 이번 화면에 하나도 없는 무리(MultiMesh)를 그리기에서 뺀다. 0개짜리도 엔진은 그리기 명령을 보내서, 도심에서 한 화면에 190번쯤 헛그렸다
static var _all := [] ## [노드, MultiMesh, 원래 층, 지금 켜져 있나]

static func watch(root: Node) -> void:
	_all = []
	for n: MultiMeshInstance3D in root.find_children("*", "MultiMeshInstance3D", true, false):
		if n.multimesh and n.multimesh.visible_instance_count >= 0 and n.layers != 0: _all.append([n, n.multimesh, n.layers, true]) # 거리 조각의 무리는 개수가 정해져 있어(-1) 들지 않는다
	if not RenderingServer.frame_pre_draw.is_connected(sweep): RenderingServer.frame_pre_draw.connect(sweep)
static func sweep() -> void:
	var gone := false
	for e in _all:
		if not is_instance_valid(e[0]): gone = true; continue
		var on: bool = e[1].visible_instance_count != 0
		if on != e[3]: e[3] = on; e[0].layers = e[2] if on else 0
	if gone: _all = _all.filter(func(e): return is_instance_valid(e[0]))
