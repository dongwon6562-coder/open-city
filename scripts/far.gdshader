shader_type spatial;
render_mode cull_back;
// 멀리 있는 동네: 재질 하나로 벽, 지붕, 바닥, 창문 불빛을 모두 그린다. 색의 a < 0.9 이면 창이 있는 벽
#include "far.gdshaderinc"
