shader_type spatial;
render_mode unshaded, blend_premul_alpha, depth_test_disabled, depth_draw_never, cull_disabled, fog_disabled, shadows_disabled;
stencil_mode read, compare_equal, 1;
// 잎과 풀: 얇은 판이라 그늘을 계산하면 까맣게 뭉친다. 햇살만 덮는다
#define LEAF
#include "res://scripts/lumen.gdshaderinc"
