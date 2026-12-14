extends SceneTree
func _initialize() -> void:
	var s: PackedScene = load("res://art/models/ari/Ari.glb")
	var n: Node = s.instantiate()
	_dump(n, 0)
	quit()
func _dump(n: Node, d: int) -> void:
	var extra := ""
	if n is MeshInstance3D:
		var mi := n as MeshInstance3D
		extra = " aabb=%s surfs=%d" % [str(mi.get_aabb()), mi.mesh.get_surface_count()]
		for i in mi.mesh.get_surface_count():
			var m := mi.mesh.surface_get_material(i)
			if m is BaseMaterial3D:
				extra += " mat[%d]=%s tex=%s col=%s" % [i, m.resource_name, str((m as BaseMaterial3D).albedo_texture), str((m as BaseMaterial3D).albedo_color)]
	print("  ".repeat(d), n.name, " ", n.get_class(), extra)
	for c in n.get_children(): _dump(c, d+1)
