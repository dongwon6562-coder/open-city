class_name Lumen extends MeshInstance3D
## 화면 단계의 빛: 물건 밑 그늘(shade.gdshader)을 불투명한 것을 그린 바로 뒤, 유리와 연기보다 먼저 덮는다
var mat := ShaderMaterial.new(); var wet := ShaderMaterial.new(); var _w: MeshInstance3D
func _init() -> void:
	var q := QuadMesh.new(); q.size = Vector2(2, 2); mesh = q; mat.shader = load("res://scripts/shade.gdshader"); mat.render_priority = -128; material_override = mat
	custom_aabb = AABB(Vector3.ONE * -1e5, Vector3.ONE * 2e5); cast_shadow = SHADOW_CASTING_SETTING_OFF; gi_mode = GI_MODE_DISABLED
	wet.shader = load("res://scripts/gloss.gdshader"); wet.render_priority = -127; wet.set_shader_parameter("conc", City.tex("conc")); wet.set_shader_parameter("asph_n", City.tex("asphalt_n"))
	_w = MeshInstance3D.new(); _w.mesh = q; _w.material_override = wet; _w.custom_aabb = custom_aabb; _w.cast_shadow = SHADOW_CASTING_SETTING_OFF; add_child(_w)
static func put(env: Environment, v: Viewport, what: String) -> void: ## 시험: 모드를 하나씩 켠다
	env.ssao_enabled = "ao" in what; env.ssil_enabled = "il" in what; env.ssr_enabled = "ssr" in what; v.use_taa = "taa" in what
	v.msaa_3d = Viewport.MSAA_DISABLED if "one" in what else Viewport.MSAA_4X if "four" in what else Viewport.MSAA_2X
	v.screen_space_aa = Viewport.SCREEN_SPACE_AA_SMAA if "smaa" in what else Viewport.SCREEN_SPACE_AA_FXAA if "fx" in what else Viewport.SCREEN_SPACE_AA_DISABLED
	var big := "sh4" in what; RenderingServer.directional_shadow_atlas_set_size(4096 if big else 2048, true); RenderingServer.directional_soft_shadow_filter_set_quality(RenderingServer.SHADOW_QUALITY_SOFT_MEDIUM if big else RenderingServer.SHADOW_QUALITY_SOFT_VERY_LOW)
	var l = v.get_node_or_null("lumen"); if l: l.free()
	if "shade" in what: l = load("res://scripts/lumen.gd").new(); l.name = "lumen"; v.add_child(l); l._w.visible = "gloss" in what; l.mat.set_shader_parameter("haze", float(OS.get_environment("HZ")) if OS.has_environment("HZ") else .0009); if "six" in what: l.mat.set_shader_parameter("taps", 6)
