shader_type spatial;
render_mode cull_back;
#include "res://scripts/lamps.gdshaderinc"
// 가게 앞면. 한 칸은 5m, 여덟 가지. 유리 안에는 실제 카페와 상점 사진이 깊이 있게 보인다
#include "shade.gdshaderinc"
#include "room.gdshaderinc"
uniform sampler2DArray shops : source_color, filter_linear_mipmap_anisotropic, repeat_disable; uniform sampler2DArray shops_n : filter_linear_mipmap_anisotropic, repeat_disable; // RG 노멀, B 유리
varying vec3 wp; varying vec3 wn;
void vertex() { wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; wn = normalize(mat3(MODEL_MATRIX) * NORMAL); }
void fragment() {
	float dist = length(VERTEX); vec3 v = normalize(CAMERA_POSITION_WORLD - wp); vec3 along = vec3(wn.z, 0.0, -wn.x); vec3 d = vec3(-dot(v, along), v.y, max(dot(v, wn), .05));
	float cell = floor(UV.x * 8.0); vec2 f = vec2(UV.x * 8.0 - cell, UV.y); vec2 gx = dFdx(UV) * vec2(8.0, 1.0), gy = dFdy(UV) * vec2(8.0, 1.0); float kind = mod(cell, 8.0); float open = sky_vis(wp, wn);
	vec3 c = textureGrad(shops, vec3(f, kind), gx, gy).rgb; vec3 nr = textureGrad(shops_n, vec3(f, kind), gx, gy).rgb; float glass = nr.b; vec3 gl = vec3(0.0); float rnd = h21(vec2(cell, 3.0) + floor(wp.xz / 60.0));
	if (glass > .02) {
		float dp; float on = step(.12, rnd); vec3 rm = room_at(f, vec3(5.0, 3.7, 6.5), d, floor(rnd * 4.999), h21(vec2(cell, 9.0)), clamp(log2(dist * .16), 0.0, 5.0), dp);
		vec3 day = rm * ((sky_hor * .5 + .1) * mix(.6, .25, dp) * mix(.5, 1.0, open) + vec3(.30, .26, .20) * on) * (1.0 - night_k); vec3 nite = rm * mix(vec3(.05), vec3(1.25, 1.05, .80), on) * night_k;
		vec3 n = normalize(wn + (h21(vec2(cell, floor(f.x * 3.0))) - .5) * .02 * along); float fr = min(mix(.08, 1.0, pow(1.0 - clamp(dot(n, v), 0.0, 1.0), 4.0)) * .95, .9); vec3 refl = env_at(reflect(-v, n), wp, open, 1.0 + dist * .01);
		gl = ((day + nite) * (1.0 - fr) * .92 + refl * fr) * glass; c *= 1.0 - glass;
	}
	c *= mix(1.0, .75, wet_k * (1.0 - glass) * .5); ALBEDO = c; EMISSION = gl; ROUGHNESS = mix(.62, .1, glass); SPECULAR = mix(.3, .5, glass); AO = mix(.3, 1.0, open); AO_LIGHT_AFFECT = .18;
	NORMAL_MAP = vec3(nr.xy, 1.0); NORMAL_MAP_DEPTH = 1.0 - glass;
	ALBEDO *= far_sun(wp, normalize(wn), length(VERTEX));
	EMISSION += lamps(VERTEX, NORMAL, VIEW, INV_VIEW_MATRIX, ALBEDO, ROUGHNESS, METALLIC);
}
