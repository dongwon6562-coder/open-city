class_name Lumen extends MeshInstance3D
## 화면 단계의 빛: 물건 밑 그늘(shade.gdshader)을 불투명한 것을 그린 바로 뒤, 유리와 연기보다 먼저 덮는다
var mat := ShaderMaterial.new(); var wet := ShaderMaterial.new(); var leaf := ShaderMaterial.new(); var _w: MeshInstance3D; var _l: MeshInstance3D
func _init() -> void:
	var q := QuadMesh.new(); q.size = Vector2(2, 2); mesh = q; mat.shader = load("res://scripts/shade.gdshader"); mat.render_priority = -128; material_override = mat
	custom_aabb = AABB(Vector3.ONE * -1e5, Vector3.ONE * 2e5); cast_shadow = SHADOW_CASTING_SETTING_OFF; gi_mode = GI_MODE_DISABLED
	wet.shader = load("res://scripts/gloss.gdshader"); wet.render_priority = -127; wet.set_shader_parameter("conc", City.tex("conc")); wet.set_shader_parameter("asph_n", City.tex("asphalt_n"))
	leaf.shader = load("res://scripts/shadeleaf.gdshader"); leaf.render_priority = -128; _l = _sheet(leaf); _w = _sheet(wet)
func _sheet(m: Material) -> MeshInstance3D: var n := MeshInstance3D.new(); n.mesh = mesh; n.material_override = m; n.custom_aabb = custom_aabb; n.cast_shadow = SHADOW_CASTING_SETTING_OFF; add_child(n); return n
## 화질에 맞춘다. 낮음은 모두 끄고, 보통은 덜 더듬는다
var _q := 2; var _lite := false
func tune(q: int, v: Viewport) -> void:
	_q = q; _lite = false; v.screen_space_aa = [Viewport.SCREEN_SPACE_AA_DISABLED, Viewport.SCREEN_SPACE_AA_FXAA, Viewport.SCREEN_SPACE_AA_SMAA][q]
	mat.set_shader_parameter("taps", [4, 6, 8][q]); for m in [mat, leaf]: m.set_shader_parameter("steps", [0, 4, 6][q])
	RenderingServer.directional_soft_shadow_filter_set_quality(RenderingServer.SHADOW_QUALITY_SOFT_LOW if q > 1 else RenderingServer.SHADOW_QUALITY_SOFT_VERY_LOW) # 그림자 가장자리
	visible = q > 0 # 켜고 끄면 재질마다 그리는 법을 다시 만들어야 하므로 화질을 바꿀 때만 한다
## 느린 폰: 해상도를 낮추기 전에 효과부터 가볍게 한다. 이미 가벼우면 false
func ease_off(v: Viewport) -> bool:
	if _lite: return false
	_lite = true; v.screen_space_aa = Viewport.SCREEN_SPACE_AA_FXAA; mat.set_shader_parameter("taps", 4); _w.visible = false
	for m in [mat, leaf]: m.set_shader_parameter("steps", 3)
	return true
## 공기가 햇빛을 얼마나 흩뜨리나: 해가 낮을수록, 안개가 낄수록 햇살이 또렷하다. h = 해의 높이(0~1)
func air(h: float, cloud: float, fog: float, dive: bool) -> void:
	var k := (lerpf(.0032, .0007, smoothstep(.15, .7, h)) + fog * .003) * (1.0 - .8 * cloud) * float(not dive); for m in [mat, leaf]: m.set_shader_parameter("haze", k)
	mat.set_shader_parameter("power", 0.0 if dive else 1.0)
func wetness(w: float, inside: bool) -> void: _w.visible = _q > 1 and not _lite and w > .06 and not inside ## 젖은 길의 비침은 젖었을 때만 그린다
static func put(l: Lumen, env: Environment, v: Viewport, what: String) -> void: ## 견주어 보기: 효과를 하나씩 켠다
	env.ssao_enabled = "ao" in what; env.ssil_enabled = "il" in what; env.ssr_enabled = "ssr" in what; v.use_taa = "taa" in what
	v.msaa_3d = Viewport.MSAA_DISABLED if "one" in what else Viewport.MSAA_4X if "four" in what else Viewport.MSAA_2X
	v.screen_space_aa = Viewport.SCREEN_SPACE_AA_SMAA if "smaa" in what else Viewport.SCREEN_SPACE_AA_FXAA if "fx" in what else Viewport.SCREEN_SPACE_AA_DISABLED
	var big := "sh4" in what; RenderingServer.directional_shadow_atlas_set_size(4096 if big else 2048, true); RenderingServer.directional_soft_shadow_filter_set_quality(RenderingServer.SHADOW_QUALITY_SOFT_MEDIUM if big else RenderingServer.SHADOW_QUALITY_SOFT_VERY_LOW)
	if "sq1" in what: RenderingServer.directional_soft_shadow_filter_set_quality(RenderingServer.SHADOW_QUALITY_SOFT_LOW)
	if "sq2" in what: RenderingServer.directional_soft_shadow_filter_set_quality(RenderingServer.SHADOW_QUALITY_SOFT_MEDIUM)
	l._l.visible = not "nl" in what; l.visible = "shade" in what; l._w.visible = "gloss" in what; l.mat.set_shader_parameter("taps", 4 if "four4" in what else 12 if "dz" in what else 8)
