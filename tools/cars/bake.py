"""차를 구워 숫자로 낸다: python3 bake.py 차종|wheels 나올곳. 그다음 pack.gd가 .res로 바꾼다"""
import specs, json
from model import *
CLEAR = (GLASS, LENS, RLENS)

def out(a, name, dst):
    P, N, M, T = a; F = P[T]; g = np.cross(F[:, 1] - F[:, 0], F[:, 2] - F[:, 0]); bad = (g * N[T].sum(1)).sum(1) < 0; T = T.copy(); T[bad] = T[bad][:, ::-1]; T = T[np.linalg.norm(g, axis=1) > 1e-9]
    K_ = np.concatenate([np.round(P, 4), np.round(N, 2), M[:, None]], 1); _, ix, inv = np.unique(K_, axis=0, return_index=True, return_inverse=True); inv = inv.ravel(); P, N, M, T = P[ix], N[ix], M[ix], inv[T]; T = T[(T[:, 0] != T[:, 1]) & (T[:, 1] != T[:, 2]) & (T[:, 0] != T[:, 2])]
    R = P[:, 0] >= -1e-6; key = {}; A = np.ones(len(P)); ids = np.nonzero(R)[0]; A[ids] = shade(P, N, T, M, ids)
    for i in ids: key[(round(P[i][0], 3), round(P[i][1], 3), round(P[i][2], 3), M[i])] = A[i]
    rest = [i for i in np.nonzero(~R)[0]]; miss = []
    for i in rest:
        q = key.get((round(-P[i][0], 3), round(P[i][1], 3), round(P[i][2], 3), M[i]))
        if q is None: miss.append(i)
        else: A[i] = q
    if miss: A[miss] = shade(P, N, T, M, np.array(miss))
    T = T[:, ::-1] # Godot은 시계 방향이 앞면
    np.concatenate([P, N, M[:, None], A[:, None]], 1).astype("<f4").tofile(f"{dst}/{name}.v"); clear = np.isin(M[T[:, 0]], CLEAR); T[~clear].astype("<i4").tofile(f"{dst}/{name}.i"); T[clear].astype("<i4").tofile(f"{dst}/{name}.g"); print(name, "꼭짓점", len(P), "세모", (~clear).sum(), clear.sum())
def shade(P, N, T, M, ids):
    """꼭짓점마다 둘레가 트인 정도 (땅 포함, 유리는 비친다)"""
    keep = ~np.isin(M[T[:, 0]], CLEAR); t = BVHTree.FromPolygons(P.tolist(), T[keep].tolist()); rng = np.random.default_rng(1); D = rng.normal(size=(20, 3)); D /= np.linalg.norm(D, axis=1, keepdims=True); far = 1.6; A = []
    for i in ids:
        d = D + N[i] * 1.02; d /= np.linalg.norm(d, axis=1, keepdims=True); o = P[i] + N[i] * .006; s = 0; q = o.tolist()
        for e in d.tolist():
            h = t.ray_cast(q, e, far)[3]; h = 1e9 if h is None else h
            if e[1] < 0: h = min(h, max(q[1], .01) / -e[1])
            s += 1 if h > far else (h / far) ** .7
        A.append(s / len(d))
    return np.array(A)
if __name__ == "__main__":
    t, dst = sys.argv[1:3]; os.makedirs(dst, exist_ok=True)
    if t == "wheels":
        for k in ("five", "ten", "six", "steel", "mesh", "deep", "turbine"): out(K.wheel(.335, {"five": .232, "ten": .248, "six": .222, "steel": .220, "mesh": .246, "deep": .244, "turbine": .246}[k], .112, k, BLACK if k == "steel" else ALLOY), "w_" + k, dst)
    elif t == "rides":
        import rides
        for n in sys.argv[3:] or [*rides.BIKES, *rides.BOATS, *rides.AIR, *rides.BW, "wing1", "wing2", "wing3", "roof1", "roof2", "roof3"]:
            d = rides.make(n); out(d["body"], "r_" + n, dst)
            for k in ("fork", "rotor", "tail"):
                if k in d: out(d[k], f"r_{n}_{k}", dst)
            if "info" in d: json.dump(d["info"], open(f"{dst}/{n}.json", "w"))
    else:
        out(specs.car(t), t, dst); o = getattr(specs, t)(); c = o["cab"]
        json.dump(dict(zf=o["zf"], zr=o["zr"], track=o["W"] - .135, r=o["wheel"][1], wheel=o["wheel"][0], seat=c["seat"], dash=c["dash"][1], sw=[c["seat"][0], c["seat"][1] + c.get("sw", .33), c["dash"][0] - .33]), open(f"{dst}/{t}.json", "w"))
