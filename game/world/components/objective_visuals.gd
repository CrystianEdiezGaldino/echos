class_name ObjectiveVisuals
extends RefCounted
## Auxiliares de malhas simples (placeholders) dos componentes de objetivo.


static func material(color: Color, emissive: bool = false) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = color
	if emissive:
		m.emission_enabled = true
		m.emission = color
		m.emission_energy_multiplier = 1.6
	return m


static func mesh_node(mesh: Mesh, color: Color, pos: Vector3 = Vector3.ZERO, emissive: bool = false) -> MeshInstance3D:
	var n := MeshInstance3D.new()
	n.mesh = mesh
	n.position = pos
	n.material_override = material(color, emissive)
	return n


static func box(size: Vector3) -> BoxMesh:
	var b := BoxMesh.new()
	b.size = size
	return b


static func cylinder(radius: float, height: float) -> CylinderMesh:
	var c := CylinderMesh.new()
	c.top_radius = radius
	c.bottom_radius = radius
	c.height = height
	return c


## Anel achatado que representa a espiral.
static func ring(outer: float, inner: float) -> TorusMesh:
	var t := TorusMesh.new()
	t.outer_radius = outer
	t.inner_radius = inner
	return t


static func set_color(node: MeshInstance3D, color: Color, emissive: bool) -> void:
	var m := node.material_override as StandardMaterial3D
	m.albedo_color = color
	m.emission_enabled = emissive
	m.emission = color
