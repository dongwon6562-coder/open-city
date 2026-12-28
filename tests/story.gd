extends SceneTree
## 미션 검사: godot --headless --path . --fixed-fps 60 -s tests/story.gd -- first|tail|yard|loud|roof|river|deal|retry|save|empty|text
func _initialize() -> void:
	DirAccess.remove_absolute("user://save.json"); root.get_node("Sfx").enabled = false
	var g: Node = load("res://main.tscn").instantiate(); root.add_child(g); _go.call_deferred(g)
func _go(g: Node) -> void: var r = load("res://tests/story_run.gd").new(); await r.run(self, g)
