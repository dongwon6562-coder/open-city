"""차체 만들기: 성긴 뼈대(단면 x 줄)를 부드럽게 나누고, 창과 문틈과 등을 정확한 선으로 잘라 넣는다.
좌표: x 옆(오른쪽 반만 만들고 거울), y 위, z 앞. 블렌더 파이썬(bpy)의 bmesh를 쓴다."""
import numpy as np, bmesh, bpy, math
from mathutils import Vector
from mathutils.bvhtree import BVHTree

PAINT, BLACK, CHROME, RUBBER, HEAD, TAIL, GLASS, GAP, PLATE, MESH, LAMPIN, AMBER, FLOOR, CLOTH, SCREEN, REV, LENS, DRL, TLED, RLENS, ALLOY, LINER = range(22)
# 칠, 검은 부속, 크롬, 고무, 전조등 알, 후미등 바탕, 유리, 틈, 번호판, 그릴, 등 속, 방향등, 바닥, 시트, 화면, 후진등, 투명 덮개, 낮등, 후미등 줄, 붉은 덮개, 휠, 천장

# ---------- 평면 도형 ----------
def rounded(pts, r, n=6):
    """꼭짓점을 반지름 r로 둥글린 다각형. pts 항목이 (a, b, r)이면 그 꼭짓점만 다른 반지름"""
    out = []; m = len(pts)
    for i in range(m):
        p = np.array(pts[i][:2], float); a = np.array(pts[i - 1][:2], float); b = np.array(pts[(i + 1) % m][:2], float); q = pts[i][2] if len(pts[i]) > 2 else r
        u = a - p; v = b - p; lu, lv = np.linalg.norm(u), np.linalg.norm(v); u /= lu; v /= lv; ang = math.acos(np.clip(u @ v, -1, 1))
        if q <= 0 or ang > 3.05: out.append(p); continue
        t = min(q / math.tan(ang / 2), lu * .48, lv * .48); s = p + u * t; e = p + v * t
        for k in range(n + 1): f = k / n; out.append((1 - f) ** 2 * s + 2 * f * (1 - f) * p + f * f * e)
    return np.array(out)

def sd(poly, p):
    """다각형까지의 거리. 안쪽이 음수"""
    a = poly; b = np.roll(poly, -1, 0); d = 1e9; inside = False; x, y = p
    e = b - a; w = np.array([x, y]) - a; t = np.clip((w * e).sum(1) / np.maximum((e * e).sum(1), 1e-12), 0, 1); q = w - e * t[:, None]; d = np.sqrt((q * q).sum(1)).min()
    c = ((a[:, 1] > y) != (b[:, 1] > y)); cx = (b[:, 0] - a[:, 0]) * (y - a[:, 1]) / np.where(b[:, 1] == a[:, 1], 1e-9, b[:, 1] - a[:, 1]) + a[:, 0]
    return -d if (c & (x < cx)).sum() % 2 else d

def curve(keys, z):
    """(z, 값) 점들을 지나는 단조 곡선"""
    k = np.array(sorted(keys), float); x, y = k[:, 0], k[:, 1]
    if z <= x[0]: return y[0]
    if z >= x[-1]: return y[-1]
    h = np.diff(x); s = np.diff(y) / h; m = np.zeros(len(x)); m[0], m[-1] = s[0], s[-1]
    for i in range(1, len(x) - 1): m[i] = 0 if s[i - 1] * s[i] <= 0 else 2 * s[i - 1] * s[i] / (s[i - 1] + s[i])
    i = int(np.searchsorted(x, z) - 1); t = (z - x[i]) / h[i]
    return (2 * t**3 - 3 * t**2 + 1) * y[i] + (t**3 - 2 * t**2 + t) * h[i] * m[i] + (-2 * t**3 + 3 * t**2) * y[i + 1] + (t**3 - t**2) * h[i] * m[i + 1]

# ---------- 그물 ----------
class Body:
    def __init__(s): s.bm = bmesh.new(); s.mat = s.bm.faces.layers.int.new("mat")
    def quad(s, v, m=PAINT):
        v = [q for i, q in enumerate(v) if q not in v[:i]]
        if len(v) < 3: return None
        try: f = s.bm.faces.new(v); f[s.mat] = m; f.smooth = True; return f
        except ValueError: return None
    def subdivide(s, levels):
        me = bpy.data.meshes.new("c"); s.bm.to_mesh(me); s.bm.free(); ob = bpy.data.objects.new("c", me); bpy.context.collection.objects.link(ob)
        def level(n):
            for m in list(ob.modifiers): ob.modifiers.remove(m)
            mr = ob.modifiers.new("mir", "MIRROR"); mr.use_axis = (True, False, False); mr.use_clip = True; mr.merge_threshold = .0005
            md = ob.modifiers.new("s", "SUBSURF"); md.levels = n; md.subdivision_type = "CATMULL_CLARK"; md.boundary_smooth = "ALL"
            dg = bpy.context.evaluated_depsgraph_get(); dg.update(); return bpy.data.meshes.new_from_object(ob.evaluated_get(dg))
        lo = level(levels); hi = level(levels + 1); s.bm = bmesh.new(); s.bm.from_mesh(lo); s.mat = s.bm.faces.layers.int["mat"]
        b2 = bmesh.new(); b2.from_mesh(hi); b2.normal_update(); b2.faces.ensure_lookup_table(); s.ref = BVHTree.FromBMesh(b2); s.refbm = b2 # 법선은 더 고운 면에서 가져온다
        bmesh.ops.delete(s.bm, geom=[v for v in s.bm.verts if v.co.x < -1e-5], context="VERTS") # 다시 오른쪽 반만
        for v in s.bm.verts:
            if abs(v.co.x) < 1e-4: v.co.x = 0
        bpy.data.objects.remove(ob)
    def cut(s, f, where=lambda c: True, eps=.0012):
        """f(점) = 0인 선을 따라 면을 나눈다"""
        bm = s.bm; val = {}; fs = [q for q in bm.faces if where(q.calc_center_median())]; vs = {v for q in fs for v in q.verts}
        for v in vs: d = f(v.co); val[v] = 0.0 if abs(d) < eps else d
        es = {e for q in fs for e in q.edges}
        for e in es:
            a, b = e.verts; p, q = val[a], val[b]
            if p * q < 0:
                t = p / (p - q); lo, hi = 0.0, 1.0
                for _ in range(12): # 휜 도형이면 자리를 더 정확히
                    d = f(a.co.lerp(b.co, t))
                    if d * p > 0: lo = t
                    else: hi = t
                    t = (lo + hi) / 2
                _, n = bmesh.utils.edge_split(e, a, t); val[n] = 0.0
        todo = [q for q in bm.faces if sum(val.get(v) == 0.0 for v in q.verts) >= 2]
        while todo:
            q = todo.pop(); z = [v for v in q.verts if val.get(v) == 0.0]; best = None
            for i in range(len(z)):
                for k in range(i + 1, len(z)):
                    if any(z[k] in e.verts for e in z[i].link_edges if e in q.edges): continue
                    m = abs(f((z[i].co + z[k].co) / 2)) / ((z[i].co - z[k].co).length + 1e-6)
                    if best is None or m < best[0]: best = (m, z[i], z[k])
            if best is None or best[0] > .45: continue
            mt = q[s.mat]; r = bmesh.utils.face_split(q, best[1], best[2])
            if r and r[0]: r[0][s.mat] = mt; r[0].smooth = True; todo += [r[0], q]
    def inside(s, f, where=lambda c: True): return [q for q in s.bm.faces if where(q.calc_center_median()) and f(q.calc_center_median()) < 0]
    def normal_at(s, co):
        loc, n, i, d = s.ref.find_nearest(co)
        q = s.refbm.faces[i]; w = [1 / ((v.co - loc).length + 1e-4) ** 2 for v in q.verts]; r = Vector()
        for v, k in zip(q.verts, w): r += v.normal * k
        return r.normalized()
    def sink(s, faces, depth, m_in, m_side=None, width=0.0):
        """고른 면을 안으로 밀어 넣고 옆벽을 세운다"""
        if not faces: return []
        r = bmesh.ops.extrude_face_region(s.bm, geom=faces, use_keep_orig=False); new = [g for g in r["geom"] if isinstance(g, bmesh.types.BMFace)]; vs = {v for q in new for v in q.verts}; old = [q for q in faces if q.is_valid]
        if old: bmesh.ops.delete(s.bm, geom=old, context="FACES_ONLY")
        n = {v: s.normal_at(v.co) for v in vs}
        for v in vs:
            x0 = v.co.x; v.co -= n[v] * depth
            if x0 < 1e-5: v.co.x = 0
        flat = [q for v in vs for q in v.link_faces if all(abs(k.co.x) < 1e-5 for k in q.verts)]
        if flat: bmesh.ops.delete(s.bm, geom=list(set(flat)), context="FACES_ONLY")
        new = [q for q in new if q.is_valid]; vs = {v for q in new for v in q.verts}
        for q in new: q[s.mat] = m_in; q.smooth = True
        for q in {q for v in vs for q in v.link_faces} - set(new): q[s.mat] = m_side if m_side is not None else m_in; q.smooth = False
        return new
    def hit(s, p, d):
        """점 p에서 d 쪽으로 쏘아 차체에 닿는 자리와 법선"""
        r = s.ref.ray_cast(Vector(p), Vector(d).normalized()); return (r[0], s.normal_at(r[0])) if r[0] else (None, None)
    def paint(s, f, where, m, only=(PAINT,)):
        s.cut(f, where)
        for q in s.inside(f, where):
            if q[s.mat] in only: q[s.mat] = m
    def copy(s, faces, m):
        """면을 한 겹 더 만든다 (등 덮개)"""
        r = bmesh.ops.duplicate(s.bm, geom=faces)
        for q in r["geom"]:
            if isinstance(q, bmesh.types.BMFace): q[s.mat] = m; q.smooth = True
