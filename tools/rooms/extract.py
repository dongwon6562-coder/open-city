"""실내 가구: Poly Haven(CC0) 모형을 블렌더(pip bpy)로 열어 삼각형을 줄이고 $PH/furn/이름.npz로 꺼낸다.
실행: python3 tools/rooms/extract.py 이름…  (모형은 $PH/m/원래이름/원래이름.blend). 그다음 pack.py"""
import sys, os, json
sys.path.insert(0, os.environ.get('BPY', '/tmp/bpyenv')); sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import bpy, numpy as np
from items import ITEMS
PH = os.environ.get('PH', '/tmp/ph'); os.makedirs(PH + '/furn', exist_ok=True)
def layers(l):
    l.exclude = False; l.hide_viewport = False
    for x in l.children: layers(x)
def pick(m):
    r = {}
    if not (m and m.node_tree): return r
    for x in m.node_tree.nodes:
        if x.type != 'TEX_IMAGE' or not x.image: continue
        p = bpy.path.abspath(x.image.filepath); n = os.path.basename(p).lower().replace(src.lower(), '')
        for k, w in (('n', '_nor'), ('a', '_arm'), ('r', '_rough'), ('m', '_metal'), ('o', '_alpha'), ('o', '_opacity'), ('o', '_mask'), ('c', 'diff'), ('c', '_col'), ('c', 'albedo')):
            if w in n: r.setdefault(k, p); break
    b = [x for x in m.node_tree.nodes if x.type == 'BSDF_PRINCIPLED']; r['base'] = list(b[0].inputs['Base Color'].default_value)[:3] if b else [.5, .5, .5]
    return r
for k in sys.argv[1:]:
    src, tris, opt = ITEMS[k]
    bpy.ops.wm.open_mainfile(filepath=f'{PH}/m/{src}/{src}.blend'); vl = bpy.context.view_layer; layers(vl.layer_collection); dg = bpy.context.evaluated_depsgraph_get(); dg.update()
    want = opt.get('only'); skip = opt.get('skip', []) + ['wdg_']; got = []
    for o in list(bpy.data.objects):
        if o.type != 'MESH' or o.name not in vl.objects or any(s in o.name for s in skip) or want and not any(s in o.name for s in want): continue
        me = bpy.data.meshes.new_from_object(o.evaluated_get(dg), preserve_all_data_layers=True, depsgraph=dg)
        if not len(me.polygons) or not me.uv_layers: continue
        me.transform(o.matrix_world); 
        act = me.uv_layers.active or me.uv_layers[0]
        for u in [u.name for u in me.uv_layers if u.name != act.name]: me.uv_layers.remove(me.uv_layers[u])
        me.uv_layers[0].name = 'uv'; got.append(me)
    sc = bpy.data.scenes.new('x'); bpy.context.window.scene = sc if bpy.context.window else sc; obs = []
    for me in got: o = bpy.data.objects.new('q', me); sc.collection.objects.link(o); obs.append(o)
    total = sum(len(p.vertices) - 2 for me in got for p in me.polygons); P = []; N = []; U = []; M = []; mats = []; T = 0
    dg = sc.view_layers[0].depsgraph
    for o in obs:
        n = sum(len(p.vertices) - 2 for p in o.data.polygons); q = min(1.0, tris / total)
        if q < 1:
            w = o.modifiers.new('w', 'WELD'); w.merge_threshold = .0001; d = o.modifiers.new('d', 'DECIMATE'); d.ratio = max(q, min(1, 10 / n)); d.use_collapse_triangulate = True
        dg.update(); e = o.evaluated_get(dg); me = e.to_mesh(); me.calc_loop_triangles(); base = len(mats); mats += [pick(m) for m in me.materials] or [{}]
        uv = me.uv_layers[0].data; cn = me.corner_normals
        for t in me.loop_triangles:
            if t.area < 1e-9: continue
            for l in t.loops: v = me.vertices[me.loops[l].vertex_index].co; P.append((v.x, v.z, -v.y)); nn = cn[l].vector; N.append((nn.x, nn.z, -nn.y)); U.append(tuple(uv[l].uv))
            M.append(base + min(t.material_index, max(0, len(me.materials) - 1))); T += 1
    P = np.array(P, 'f4'); lo, hi = P.min(0), P.max(0)
    if 'rot' in opt: a = np.radians(opt['rot']); c, s = np.cos(a), np.sin(a); R = np.array([[c, 0, s], [0, 1, 0], [-s, 0, c]], 'f4'); P = P @ R.T; N = np.array(N, 'f4') @ R.T; lo, hi = P.min(0), P.max(0)
    top = opt.get('hang'); P -= [(lo[0] + hi[0]) / 2, hi[1] if top else lo[1], hi[2] if False else (lo[2] if opt.get('wall') else (lo[2] + hi[2]) / 2)]; P *= opt.get('s', 1.0)
    np.savez(f'{PH}/furn/{k}.npz', P=P, N=np.array(N, 'f4'), U=np.array(U, 'f4'), M=np.array(M), mats=json.dumps(mats)); print('@@', k, total, '->', T, (P.max(0) - P.min(0)).round(2), [sorted(m) for m in mats])
