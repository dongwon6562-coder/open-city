extends SceneTree
## pack.py가 모은 가구 모양을 assets/rooms/furn.res 하나로: PH=/tmp/ph godot --headless --path . -s tools/rooms/pack.gd
func _init() -> void:
	var src := (OS.get_environment("PH") if OS.has_environment("PH") else "/tmp/ph") + "/furn/"; var info: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(src + "pack.json")); var b := FileAccess.get_file_as_bytes(src + "pack.bin"); var o := {}
	for k in info:
		var e: Dictionary = info[k]; var nv := int(e.v); var at := int(e.o); var f := b.slice(at, at + nv * 52).to_float32_array(); var ix := b.slice(at + nv * 52, at + nv * 52 + int(e.t) * 4).to_int32_array()
		var p := PackedVector3Array(); var n := PackedVector3Array(); var u := PackedVector2Array(); var t := PackedFloat32Array(); var l := PackedByteArray()
		for q in nv: var i := q * 13; p.append(Vector3(f[i], f[i + 1], f[i + 2])); n.append(Vector3(f[i + 3], f[i + 4], f[i + 5])); u.append(Vector2(f[i + 6], f[i + 7])); l.append(int(f[i + 8])); t.append_array([f[i + 10], f[i + 11], f[i + 12], f[i + 9]])
		o[k] = {p = p, n = n, u = u, t = t, l = l, i = ix, lo = Vector3(e.lo[0], e.lo[1], e.lo[2]), hi = Vector3(e.hi[0], e.hi[1], e.hi[2])}
	var r := Resource.new(); r.set_meta("items", o); print(ResourceSaver.save(r, "res://assets/rooms/furn.res", ResourceSaver.FLAG_COMPRESS), " ", o.size()); quit()
