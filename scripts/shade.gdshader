shader_type spatial;
render_mode unshaded, blend_premul_alpha, depth_test_disabled, depth_draw_never, cull_disabled, fog_disabled, shadows_disabled;
stencil_mode read, compare_not_equal, 1;
// 화면 단계의 빛. 1) 건물 사이로 드는 햇살: 그늘 지도(cut_map)를 눈에서부터 더듬어 햇빛이 지나는 공기만 밝힌다. 2) 그늘: 깊이 그림만 읽어서 물건이 맞닿은 자리와 구석을 어둡게 한다. Mobile 방식에서도 된다(가까운 틈 + 넓은 구석 두 겹)
#include "res://scripts/lumen.gdshaderinc"
