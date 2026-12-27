class_name Lamps
## 밖의 불빛을 셰이더(lamps.gdshaderinc)에 넣어 준다. 0~3 가까운 가로등, 농구장 조명, 모닥불, 4 총구 불빛
const N := 4
static var flash := Vector4.ZERO; static var flash_e := 0.0 ## 총구 불빛의 자리와 세기
static var _was := {}
static func _put(k: String, v: Variant) -> void: ## 바뀐 것만 넣는다
	if _was.get(k) == v: return
	_was[k] = v; RenderingServer.global_shader_parameter_set(k, v)
static func rgb(c: Color, e: float) -> Vector3: var l := c.srgb_to_linear(); return Vector3(l.r, l.g, l.b) * e
## l = [거리, 자리, 닿는 거리, 색과 세기] 가까운 것부터
static func set_near(l: Array) -> void:
	for i in N:
		var on := i < l.size(); _put("lamp_p%d" % i, Vector4(l[i][1].x, l[i][1].y, l[i][1].z, 1.0 / l[i][2]) if on else Vector4(0, -9999, 0, 1)); _put("lamp_c%d" % i, l[i][3] if on else Vector3.ZERO)
	_near = mini(l.size(), N)
static var _near := 0
static func head(on: bool, p := Vector3.ZERO, d := Vector3.ZERO, e := 0.0) -> void: _put("head_d", Vector4(d.x, d.y, d.z, e) if on else Vector4.ZERO); _put("head_p", Vector4(p.x, p.y, p.z, 1.0 / 38.0) if on else Vector4(0, -9999, 0, 1)); _head = on
static var _head := false
static func tick(dt: float) -> void:
	flash_e = maxf(0, flash_e - dt * 45); _put("lamp_c4", rgb(Color("#ffd28a"), flash_e)); _put("lamp_p4", Vector4(flash.x, flash.y, flash.z, 1.0 / 7.0) if flash_e > 0 else Vector4(0, -9999, 0, 1))
	_put("lamp_n", 1.0 if _near > 0 or _head or flash_e > 0 else 0.0)
static func fire(p: Vector3) -> void: flash = Vector4(p.x, p.y, p.z, 0); flash_e = 3.0
