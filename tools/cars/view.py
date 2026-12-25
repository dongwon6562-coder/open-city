"""만든 차를 블렌더(Cycles)로 빨리 찍어 본다: python3 view.py 차종 [각도…]"""
from model import *; import specs, parts, time
COL = {PAINT: (.05, .13, .28, 1), BLACK: (.015, .015, .016, 1), CHROME: (.6, .6, .62, 1), RUBBER: (.02, .02, .02, 1), HEAD: (.8, .85, .9, 1), TAIL: (.35, .01, .01, 1), GLASS: (.02, .03, .03, 1), GAP: (.004, .004, .004, 1), PLATE: (.7, .7, .66, 1), MESH: (.01, .01, .01, 1), LAMPIN: (.05, .05, .055, 1), AMBER: (.6, .2, .02, 1), FLOOR: (.01, .01, .01, 1), CLOTH: (.05, .045, .04, 1), SCREEN: (.02, .05, .08, 1), REV: (.7, .7, .7, 1), LENS: (1, 1, 1, 1), DRL: (.9, .95, 1, 1), TLED: (1, .05, .03, 1), RLENS: (.8, .05, .04, 1), ALLOY: (.42, .43, .45, 1), LINER: (.35, .34, .32, 1), 22: (.75, .75, .73, 1), 23: (.28, .15, .07, 1), 24: (.10, .045, .022, 1)}
def scene(w, h, spp=24):
    s = bpy.context.scene; s.render.engine = "CYCLES"; s.cycles.samples = spp; s.cycles.use_denoising = True; s.render.resolution_x = w; s.render.resolution_y = h; s.render.film_transparent = False; s.view_settings.view_transform = "AgX"; s.view_settings.look = "AgX - Medium High Contrast"; s.cycles.max_bounces = 6; s.cycles.transparent_max_bounces = 12
    for o in list(bpy.data.objects): bpy.data.objects.remove(o)
    wd = s.world or bpy.data.worlds.new("w"); s.world = wd; wd.use_nodes = True; nt = wd.node_tree; nt.nodes.clear(); o = nt.nodes.new("ShaderNodeOutputWorld"); b = nt.nodes.new("ShaderNodeBackground"); nt.links.new(b.outputs[0], o.inputs[0])
    hd = os.environ.get("HDRI")
    if hd: e = nt.nodes.new("ShaderNodeTexEnvironment"); e.image = bpy.data.images.load(hd); nt.links.new(e.outputs[0], b.inputs[0])
    else: b.inputs[0].default_value = (.75, .82, .9, 1)
    b.inputs[1].default_value = float(os.environ.get("BRIGHT", "1.3"))
    bpy.ops.mesh.primitive_plane_add(size=60); m = bpy.data.materials.new("g"); m.use_nodes = True; m.node_tree.nodes["Principled BSDF"].inputs["Base Color"].default_value = (.11, .11, .11, 1); m.node_tree.nodes["Principled BSDF"].inputs["Roughness"].default_value = .8; bpy.context.object.data.materials.append(m)
def put(P, N, M, T):
    me = bpy.data.meshes.new("car"); Q = np.stack([P[:, 0], -P[:, 2], P[:, 1]], 1); me.from_pydata(Q.tolist(), [], T.tolist()); NN = np.stack([N[:, 0], -N[:, 2], N[:, 1]], 1)
    for k, c in COL.items():
        m = bpy.data.materials.new("m%d" % k); m.use_nodes = True; b = m.node_tree.nodes["Principled BSDF"]; b.inputs["Base Color"].default_value = c; me.materials.append(m)
        if k in (GLASS, LENS, RLENS): b.inputs["Alpha"].default_value = {GLASS: .45, LENS: .12, RLENS: .45}[k]; b.inputs["Coat Weight"].default_value = 1
        if k in (DRL, TLED): b.inputs["Emission Color"].default_value = c; b.inputs["Emission Strength"].default_value = 2.5
        b.inputs["Roughness"].default_value = {PAINT: .3, CHROME: .12, ALLOY: .28, GLASS: .02, HEAD: .1, TAIL: .12, LAMPIN: .2, AMBER: .2}.get(k, .55); b.inputs["Metallic"].default_value = 1.0 if k in (CHROME, HEAD, ALLOY) else .35 if k == PAINT else 0; b.inputs["Coat Weight"].default_value = 1.0 if k in (PAINT, TAIL, HEAD, LAMPIN, AMBER) else 0
    mt = M[T[:, 0]]; me.polygons.foreach_set("material_index", mt.astype(np.int32)); me.polygons.foreach_set("use_smooth", np.ones(len(T), bool)); me.normals_split_custom_set(NN[T.ravel()].tolist()); ob = bpy.data.objects.new("car", me); bpy.context.collection.objects.link(ob)
def cam(p, t, lens=50):
    c = bpy.data.cameras.new("c"); c.lens = lens; o = bpy.data.objects.new("c", c); bpy.context.collection.objects.link(o); q = lambda v: Vector((v[0], -v[2], v[1])); o.location = q(p); o.rotation_euler = (q(t) - q(p)).to_track_quat("-Z", "Y").to_euler(); bpy.context.scene.camera = o
VIEWS = {"X": ((11, 3.4, 11), (0, 1.5, -1.6), 50), "Y": ((9, 2.2, -13), (0, 1.5, -1.6), 50), "i": ((1.9, 1.5, 1.4), (0, .8, -.1), 30), "d": ((-.42, 1.18, -.75), (.12, .85, 1.2), 24), "w": ((3.2, .6, 0), (0, .34, 0), 48), "f": ((3.9, 1.35, 5.2), (0, .62, .25), 55), "r": ((3.9, 1.45, -5.4), (0, .62, -.2), 55), "s": ((9, 1.1, 0), (0, .68, 0), 60), "n": ((0, .9, 8), (0, .65, 0), 85), "b": ((0, .9, -8), (0, .65, 0), 85), "t": ((.01, 9, 0), (0, 0, 0), 50), "F": ((1.9, 1.1, 2.3), (0, .52, .0), 52), "R": ((1.9, 1.1, -2.3), (0, .52, -.05), 52), "S": ((3.6, .8, 0), (0, .55, 0), 60), "P": ((6.5, 3.2, 6.8), (0, .9, 0), 50), "Q": ((6.5, 3.6, -6.8), (0, .9, 0), 50), "h": ((1.9, .95, 3.6), (.6, .6, 2.0), 60)}
if __name__ == "__main__":
    t0 = time.time(); import rides; a = rides.whole(sys.argv[1]) if sys.argv[1] in [*rides.BIKES, *rides.BOATS, *rides.AIR, *rides.BW, "wing1", "wing2", "wing3", "roof1", "roof2", "roof3"] else specs.car(sys.argv[1]) if sys.argv[1] != "wheel" else parts.join(*[parts.move(parts.wheel(style=k, metal=m), (0, .34, i * .75 - 2.2), ry=.35) for i, (k, m) in enumerate([("five", ALLOY), ("ten", ALLOY), ("six", ALLOY), ("steel", BLACK), ("mesh", ALLOY), ("deep", ALLOY), ("turbine", ALLOY)])]); print("만들기 %.1f초, 세모 %d" % (time.time() - t0, len(a[3]))); out = []
    for v in sys.argv[2:] or ["f", "r", "s"]:
        w, h = (640, 320) if len(sys.argv) > 1 and os.environ.get('SMALL') else (960, 480); scene(w, h, int(os.environ.get("SPP", "20"))); put(*a); cam(*VIEWS[v]); f = "/tmp/st/cv_%s%s.png" % (os.environ.get("TAG", ""), v); bpy.context.scene.render.filepath = f; bpy.ops.render.render(write_still=True); out.append(f)
    print("%.1f초" % (time.time() - t0))
