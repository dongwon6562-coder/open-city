shader_type spatial;
// 사람 한 명을 한 번에 그린다. UV.x = 부위(윗옷, 바지, 살, 신발, 속옷), COLOR.a = 틈의 그늘
uniform sampler2D weave : filter_linear_mipmap, repeat_enable;
instance uniform vec4 top : source_color = vec4(1.0);
instance uniform vec4 legs : source_color = vec4(1.0);
instance uniform vec4 skin : source_color = vec4(1.0);
instance uniform vec4 shoes : source_color = vec4(1.0);
instance uniform vec4 inner : source_color = vec4(1.0);
varying flat int reg;
void vertex() { reg = int(UV.x + .5); }
void fragment() {
	vec3 c = reg == 0 ? top.rgb : reg == 1 ? legs.rgb : reg == 2 ? skin.rgb : reg == 3 ? shoes.rgb : inner.rgb;
	c *= COLOR.rgb * 4.0; bool flesh = reg == 2;
	float t = texture(weave, reg == 1 ? UV2 * vec2(7.0, 5.0) : UV2 * 5.0).r;
	c *= flesh ? .74 : mix(.8, 1.16, t);
	ALBEDO = c * mix(.45, 1.0, COLOR.a); AO = COLOR.a; AO_LIGHT_AFFECT = .35;
	ROUGHNESS = flesh ? .52 : reg == 3 ? .5 : .92; SPECULAR = flesh ? .4 : .22;
	float rim = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 4.0); ALBEDO += c * rim * (flesh ? .12 : .3);
}
