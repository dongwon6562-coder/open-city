extends SceneTree
## 1.2.5 검사: godot --headless --path . -s tests/care.gd -- shark|tips|map
func _initialize() -> void: DirAccess.remove_absolute("user://save.json"); var g: Node = load("res://main.tscn").instantiate(); root.add_child(g); _go.call_deferred(g)
func _go(g: Node) -> void: var r = load("res://tests/care_run.gd").new(); await r.run(self, g)
