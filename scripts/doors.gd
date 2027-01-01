class_name Doors
## 앞문 두 짝: 구워 둔 차체에서 문에 딸린 면만 골라 표시해 두면(UV2.x 1 왼쪽, 2 오른쪽) 셰이더가 경첩을 축으로 돌린다. 한 번에 차 한 대만 열린다

## 앞 가장자리 z, 뒤 가장자리 z, 아래 y, 창 아래 선 y, 옆면 x (tools/cars/specs.py의 문틈과 같다)
const P := {armor = [1.26, .36, .62, 1.50, 1.07], sedan = [1.0, -.13, .30, .94, .805], sport = [.80, -.56, .29, .83, .774], hatch = [.92, -.14, .30, .95, .75], taxi = [1.0, -.13, .30, .94, .805], police = [1.0, -.13, .30, .94, .813], suv = [.92, -.18, .53, 1.14, .836], van = [1.4, .36, .40, 1.15, .91], truck = [1.12, -.12, .60, 1.175, .866]}
const GAP := 7; const GLASS := 6

static func mark(t: String, a: Array) -> Array:
	var d: Array = P[t]; var V: PackedVector3Array = a[Mesh.ARRAY_VERTEX]; var N: PackedVector3Array = a[Mesh.ARRAY_NORMAL]; var U: PackedVector2Array = a[Mesh.ARRAY_TEX_UV]; var I: PackedInt32Array = a[Mesh.ARRAY_INDEX]
	var F := PackedVector2Array(); F.resize(V.size()); var own := PackedInt32Array(); own.resize(V.size()); own.fill(-1); var twin := {}
	for i in range(0, I.size(), 3):
		var c := (V[I[i]] + V[I[i + 1]] + V[I[i + 2]]) / 3; var m := int(U[I[i]].x + .5); var f := 0; var x := absf(c.x)
		if m == GLASS: f = int(absf(N[I[i]].x) > .5 and x > .4 and c.z > d[1] and c.z < d[0] + .35 and c.y > d[3] - .08)
		elif m != GAP and x > d[4] - .16: # 모서리가 둥근 네모
			var r := .07; var q := Vector2(absf(c.z - (d[0] + d[1]) * .5) - (d[0] - d[1]) * .5 + r, absf(c.y - (d[2] + d[3] + .035) * .5) - (d[3] + .035 - d[2]) * .5 + r); f = int(Vector2(maxf(q.x, 0), maxf(q.y, 0)).length() + minf(maxf(q.x, q.y), 0) - r < .0)
			if x > d[4] + .03 and c.y > d[3] - .12 and c.y < d[3] + .28 and c.z > d[0] - .45 and c.z < d[0] + .1: f = 1 # 거울
		if f and c.x < 0: f = 2
		for k in 3: # 문과 차체가 함께 쓰던 꼭짓점은 둘로 나눈다
			var v := I[i + k]
			if own[v] < 0: own[v] = f; F[v] = Vector2(f, 0)
			elif own[v] != f:
				var key := v * 3 + f
				if not twin.has(key): twin[key] = V.size(); V.append(V[v]); N.append(N[v]); U.append(U[v]); F.append(Vector2(f, 0)); own.append(f)
				I[i + k] = twin[key]
	var o := []; o.resize(Mesh.ARRAY_MAX); o[Mesh.ARRAY_VERTEX] = V; o[Mesh.ARRAY_NORMAL] = N; o[Mesh.ARRAY_TEX_UV] = U; o[Mesh.ARRAY_TEX_UV2] = F; o[Mesh.ARRAY_INDEX] = I; return o

const IN := 1.0; const OUT := .85
## 타고 내리는 사람 한 명의 진행: [앉은 정도 0~1, 문이 열린 정도 0~1]
static func at(v: Dictionary) -> Array:
	var t: float = v.t
	if v.out: return [1 - smoothstep(.12, .62, t), smoothstep(.0, .2, t) * (1 - smoothstep(.55, OUT, t))]
	return [smoothstep(.24, .72, t), (smoothstep(.05, .28, t) if v.wait <= 0 else smoothstep(-v.wait, .18 - v.wait, t)) * (1 - smoothstep(.70, .95, t))]
## 문 손잡이의 자리 (차 안의 좌표)
static func grip(t: String, side: float, open: float) -> Vector3:
	var d: Array = P[t]; var h := Vector3(side * d[4], d[3] - .10, d[0]); return h + Basis(Vector3.UP, -side * open * 1.05) * Vector3(side * .06, 0, d[1] + .16 - d[0])
