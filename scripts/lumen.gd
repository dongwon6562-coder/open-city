class_name Lumen extends RefCounted
## 화면 단계의 빛: 물건 밑 그늘(ao), 튕긴 빛(il), 비침(ssr), 이어 붙여 매끈하게(taa). Forward+ 에서만 된다
static func put(env: Environment, v: Viewport, what: String) -> void:
	env.ssao_enabled = "ao" in what; env.ssao_radius = 1.6; env.ssao_intensity = 2.4; env.ssao_power = 1.4; env.ssao_light_affect = .25; env.ssao_ao_channel_affect = .5
	env.ssil_enabled = "il" in what; env.ssil_radius = 4.0; env.ssil_intensity = 1.0
	env.ssr_enabled = "ssr" in what; env.ssr_max_steps = 48; env.ssr_fade_in = .1; env.ssr_fade_out = 2.0; env.ssr_depth_tolerance = .4
	v.use_taa = "taa" in what
	v.msaa_3d = Viewport.MSAA_DISABLED if "taa" in what or "one" in what else Viewport.MSAA_2X
