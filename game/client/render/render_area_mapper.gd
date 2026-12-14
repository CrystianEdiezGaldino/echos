class_name RenderAreaMapper
extends RefCounted
## Converte as áreas de perigo da IA (EventBus.danger_warning) em transformação de um plano 1x1 horizontal.
## Pura e sem cena: o apresentador só aplica o resultado. Formatos aceitos (ai_geometry.gd):
##   rect {origin, dir, length, width}            origem na ponta de trás, a faixa avança `length` na direção `dir`
##   cone {origin, dir, radius, angle_deg}        plano 2R x 2R centrado na origem; o shader recorta o setor
##   ring {center, inner_radius, outer_radius}    plano 2*outer x 2*outer centrado no centro
## No plano, +Z local é a direção do golpe e a escala X/Z já é (largura, comprimento) em metros.

const SHAPE_RECT := "rect"
const SHAPE_CONE := "cone"
const SHAPE_RING := "ring"
const MIN_SIZE := 0.01


## Devolve {} (e push_error) se a área for inválida. Chaves do resultado:
## shape, transform (Transform3D com escala), center, size (Vector2 largura x comprimento) e parâmetros da forma.
static func build(area: Dictionary) -> Dictionary:
	match String(area.get("shape", "")):
		SHAPE_RECT:
			return _rect(area)
		SHAPE_CONE:
			return _cone(area)
		SHAPE_RING:
			return _ring(area)
	push_error("RenderAreaMapper: forma desconhecida '%s'" % String(area.get("shape", "")))
	return {}


## Os quatro cantos no chão (mundo) do plano 1x1 transformado, em ordem fixa.
static func ground_corners(xform: Transform3D) -> Array[Vector3]:
	var out: Array[Vector3] = []
	for c in [Vector3(-0.5, 0, -0.5), Vector3(0.5, 0, -0.5), Vector3(0.5, 0, 0.5), Vector3(-0.5, 0, 0.5)]:
		out.append(xform * c)
	return out


static func _facing(dir: Vector3) -> Basis:
	var f := Vector3(dir.x, 0.0, dir.z)
	if f.length_squared() < 0.000001:
		return Basis.IDENTITY
	f = f.normalized()
	return Basis(Vector3.UP.cross(f), Vector3.UP, f)


static func _compose(center: Vector3, facing: Basis, size: Vector2) -> Transform3D:
	var lifted := center + Vector3.UP * GameConst.RENDER_FX_LIFT
	return Transform3D(facing.scaled_local(Vector3(size.x, 1.0, size.y)), lifted)


static func _rect(area: Dictionary) -> Dictionary:
	if not (area.has("origin") and area.has("dir") and area.has("length") and area.has("width")):
		push_error("RenderAreaMapper: rect sem origin/dir/length/width")
		return {}
	var origin: Vector3 = area["origin"]
	var dir: Vector3 = area["dir"]
	var length := float(area["length"])
	var width := float(area["width"])
	if length < MIN_SIZE or width < MIN_SIZE:
		push_error("RenderAreaMapper: rect com tamanho nulo")
		return {}
	var facing := _facing(dir)
	var center := origin + facing.z * (length * 0.5)
	var size := Vector2(width, length)
	return {"shape": SHAPE_RECT, "center": center, "size": size, "length": length, "width": width,
		"transform": _compose(center, facing, size)}


static func _cone(area: Dictionary) -> Dictionary:
	if not (area.has("origin") and area.has("dir") and area.has("radius") and area.has("angle_deg")):
		push_error("RenderAreaMapper: cone sem origin/dir/radius/angle_deg")
		return {}
	var origin: Vector3 = area["origin"]
	var radius := float(area["radius"])
	if radius < MIN_SIZE:
		push_error("RenderAreaMapper: cone com raio nulo")
		return {}
	var size := Vector2(radius * 2.0, radius * 2.0)
	return {"shape": SHAPE_CONE, "center": origin, "size": size, "radius": radius,
		"half_angle": deg_to_rad(float(area["angle_deg"]) * 0.5),
		"transform": _compose(origin, _facing(area["dir"]), size)}


static func _ring(area: Dictionary) -> Dictionary:
	if not (area.has("center") and area.has("inner_radius") and area.has("outer_radius")):
		push_error("RenderAreaMapper: ring sem center/inner_radius/outer_radius")
		return {}
	var center: Vector3 = area["center"]
	var inner := float(area["inner_radius"])
	var outer := float(area["outer_radius"])
	if outer < MIN_SIZE or inner < 0.0 or inner >= outer:
		push_error("RenderAreaMapper: ring com raios inválidos")
		return {}
	var size := Vector2(outer * 2.0, outer * 2.0)
	return {"shape": SHAPE_RING, "center": center, "size": size, "inner_radius": inner, "outer_radius": outer,
		"transform": _compose(center, Basis.IDENTITY, size)}
