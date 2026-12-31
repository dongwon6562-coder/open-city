class_name Tread
## 밟힌 풀. 카메라 둘레 64m를 0.5m 칸으로 나눠, 사람과 짐승과 차가 지나간 칸을 눕히고 15초쯤에 걸쳐 다시 세운다.
## plant.gdshader가 tread_map을 되풀이해 읽는다 (빨강 누운 정도, 초록과 파랑 누운 쪽)
const N := 128; const S := 2.0 ## 한 변의 칸 수, 1m에 드는 칸 수
const REACH := 27.0; const BACK := 15.0
static var _d := PackedByteArray(); static var _on := {}; static var _tex: ImageTexture; static var _t := 0.0

static func boot() -> void:
	_d.resize(N * N * 4); _d.fill(0); _on.clear(); _t = 0.0
	_tex = ImageTexture.create_from_image(Image.create_from_data(N, N, false, Image.FORMAT_RGBA8, _d)); RenderingServer.global_shader_parameter_set("tread_map", _tex)

static func _put(x: float, z: float, d: Vector2, k: float) -> void:
	var i := (posmod(floori(z * S), N) * N + posmod(floori(x * S), N)) * 4
	if k * 255 < _d[i]: return
	_d[i] = int(k * 255); _d[i + 1] = int(d.x * 127 + 128); _d[i + 2] = int(d.y * 127 + 128); _on[i] = k

## who = [자리, 바라보는 쪽, 반폭, 반길이, 세기]
## 그림을 자주 보내면 가상 Mac의 드라이버가 꺼져서, 1초에 여섯 번만 그리고 풀이 없는 곳에서는 보내지 않는다
static func tick(dt: float, eye: Vector3, who: Array) -> void:
	_t += dt
	if _t < .16 or not _tex: return
	var gone := _t / BACK; _t = 0.0; var dirty := not _on.is_empty()
	for i: int in _on.keys():
		var k: float = _on[i] - gone
		if k <= 0: _d[i] = 0; _on.erase(i)
		else: _on[i] = k; _d[i] = int(k * 255)
	for e: Array in who:
		var p: Vector3 = e[0]
		if absf(p.x - eye.x) > REACH or absf(p.z - eye.z) > REACH or p.y - World.land(p.x, p.z) > .7 or World.paved(p.x, p.z) or Builder.growth(p.x, p.z, p.y, 0).is_empty(): continue # 누울 풀이 없는 곳
		var f := Vector2(sin(e[1]), cos(e[1])); var r := Vector2(-f.y, f.x); var w: float = e[2]; var l: float = e[3]; var a := -l; dirty = true
		while a <= l + .01:
			var b := -w
			while b <= w + .01: _put(p.x + f.x * a + r.x * b, p.z + f.y * a + r.y * b, (f + r * (b / maxf(w, .1)) * .7).normalized(), e[4]); b += .45
			a += .45
	if dirty: _tex.update(Image.create_from_data(N, N, false, Image.FORMAT_RGBA8, _d))
