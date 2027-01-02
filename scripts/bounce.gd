class_name Bounce extends Node
## 튕기는 빛: 햇빛을 받은 바닥과 벽이 그늘진 거리를 되비춘다. 해가 조금 움직일 때마다 도시 지도 한 장(5m 칸)에 다시 계산하고, 재질은 lamps.gdshaderinc의 bounce()에서 한 번만 읽는다
const N := 600
var _v: Array[SubViewport] = []; var _m: Array[ShaderMaterial] = []; var _was := Vector3.ZERO
func _ready() -> void:
	for q in 3:
		var n := 1201 if q == 2 else N; var v := SubViewport.new(); v.size = Vector2i(n, n); v.disable_3d = true; v.render_target_update_mode = SubViewport.UPDATE_DISABLED; v.transparent_bg = true; var r := ColorRect.new(); r.size = Vector2(n, n)
		var m := ShaderMaterial.new(); m.shader = load("res://scripts/%s.gdshader" % ["sunmap", "sunblur", "cutmap"][q]); r.material = m; v.add_child(r); add_child(v); _v.append(v); _m.append(m)
	_m[1].set_shader_parameter("sun", _v[0].get_texture()); RenderingServer.global_shader_parameter_set("sun_map", _v[1].get_texture()); RenderingServer.global_shader_parameter_set("cut_map", _v[2].get_texture())
func aim(d: Vector3, c: Color, e: float) -> void: ## 해 쪽, 해의 색과 세기
	var l := c.srgb_to_linear(); RenderingServer.global_shader_parameter_set("sun_rgb", Vector3(l.r, l.g, l.b) * e * maxf(d.y, .15)); RenderingServer.global_shader_parameter_set("sun_dir", d if e > .3 else Vector3.ZERO)
	if e < .3 or _was.distance_to(d) < .025: return
	_was = d; _m[0].set_shader_parameter("to_sun", d); _m[2].set_shader_parameter("to_sun", d); for v in _v: v.render_target_update_mode = SubViewport.UPDATE_ONCE
