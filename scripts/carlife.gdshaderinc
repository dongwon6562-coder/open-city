// 차마다 달라지는 것(carlife.gd): 64 x 4 칸짜리 작은 표. 0줄 진흙, 먼지, 흙 색, 거품 / 1줄 왼쪽 깜빡이, 오른쪽, 후진등, 유리 때 / 2줄 와이퍼 위상, 한 바퀴, 유리의 빗물, 닦인 자국 / 3줄 벗겨진 눈, 유리의 눈, 손가락 글씨, 젖은 차체
uniform sampler2D carlife : filter_nearest, repeat_disable, hint_default_black;
vec4 life(float id, int row) { return texelFetch(carlife, ivec2(int(id * 64.0), row), 0); }
vec3 soil_col(float tone) { return tone < .5 ? mix(vec3(.104, .060, .030), vec3(.085, .070, .034), tone * 2.0) : mix(vec3(.085, .070, .034), vec3(.40, .32, .21), tone * 2.0 - 1.0); } // 진흙, 풀물, 모래
