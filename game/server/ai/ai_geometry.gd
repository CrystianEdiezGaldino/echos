class_name AiGeometry
extends RefCounted
## Geometria dos avisos de golpe. Tudo no plano XZ (Y ignorado), 1 unidade = 1 m.
##
## FORMATO DE `area` (Dictionary replicável; HUD, VFX e Áudio leem só isto):
##   rect  {shape:"rect", origin:Vector3, dir:Vector3, length:float, width:float}
##         retângulo orientado: começa em `origin`, segue `dir` (unitário) por `length`,
##         largura `width` centrada no eixo. Ex.: investida 3 x 12 m.
##   cone  {shape:"cone", origin:Vector3, dir:Vector3, radius:float, angle_deg:float}
##         setor de círculo: ápice em `origin`, abertura TOTAL `angle_deg` centrada em `dir`.
##   ring  {shape:"ring", center:Vector3, inner_radius:float, outer_radius:float, growing:bool}
##         anel com centro seguro (distância < inner_radius). `growing` = VFX anima a
##         expansão durante o aviso; a área de dano é sempre a final.
## Bordas são perigosas (inclusivas). Alvo é tratado como ponto.

const EPSILON := 0.0001
const EXIT_SAMPLE_DIRECTIONS := 16
const EXIT_SAMPLE_STEP := 0.25


static func flat(v: Vector3) -> Vector3:
	return Vector3(v.x, 0.0, v.z)


## Direção unitária no plano de `from` para `to`; usa `fallback` se coincidirem.
static func direction_to(from: Vector3, to: Vector3, fallback: Vector3) -> Vector3:
	var d := flat(to - from)
	if d.length_squared() < EPSILON:
		return flat(fallback).normalized()
	return d.normalized()


static func rect(origin: Vector3, dir: Vector3, length: float, width: float) -> Dictionary:
	return {"shape": "rect", "origin": origin, "dir": flat(dir).normalized(),
		"length": length, "width": width}


static func cone(origin: Vector3, dir: Vector3, radius: float, angle_deg: float) -> Dictionary:
	return {"shape": "cone", "origin": origin, "dir": flat(dir).normalized(),
		"radius": radius, "angle_deg": angle_deg}


static func ring(center: Vector3, inner_radius: float, outer_radius: float, growing: bool = false) -> Dictionary:
	return {"shape": "ring", "center": center, "inner_radius": inner_radius,
		"outer_radius": outer_radius, "growing": growing}


## True se o ponto está dentro da área de dano.
static func contains(area: Dictionary, point: Vector3) -> bool:
	match str(area.get("shape", "")):
		"rect":
			return _in_rect(area, point)
		"cone":
			return _in_cone(area, point)
		"ring":
			return _in_ring(area, point)
	push_error("AiGeometry: forma desconhecida '%s'" % str(area.get("shape", "")))
	return false


static func contains_any(areas: Array, point: Vector3) -> bool:
	for area in areas:
		if contains(area, point):
			return true
	return false


## Menor distância (amostrada) que `point` precisa andar para sair de todas as áreas.
## 0.0 se já está fora; INF se não há saída até `max_distance`.
static func exit_distance(point: Vector3, areas: Array, max_distance: float) -> float:
	if not contains_any(areas, point):
		return 0.0
	var dist := EXIT_SAMPLE_STEP
	while dist <= max_distance:
		for i in EXIT_SAMPLE_DIRECTIONS:
			var angle := TAU * float(i) / float(EXIT_SAMPLE_DIRECTIONS)
			var probe := point + Vector3(cos(angle), 0.0, sin(angle)) * dist
			if not contains_any(areas, probe):
				return dist
		dist += EXIT_SAMPLE_STEP
	return INF


## Alvo vivo mais próximo de `from` ({id, pos, alive}); Dictionary vazio se não houver.
static func nearest_alive(targets: Array, from: Vector3) -> Dictionary:
	var best: Dictionary = {}
	var best_d := INF
	for t in targets:
		if not bool(t.get("alive", true)):
			continue
		var d := flat(t["pos"] - from).length_squared()
		if d < best_d:
			best_d = d
			best = t
	return best


static func _in_rect(area: Dictionary, point: Vector3) -> bool:
	var origin: Vector3 = area["origin"]
	var dir: Vector3 = area["dir"]
	var rel := flat(point - origin)
	var along := rel.dot(dir)
	if along < -EPSILON or along > float(area["length"]) + EPSILON:
		return false
	var lateral := absf(rel.z * dir.x - rel.x * dir.z)
	return lateral <= float(area["width"]) * 0.5 + EPSILON


static func _in_cone(area: Dictionary, point: Vector3) -> bool:
	var origin: Vector3 = area["origin"]
	var dir: Vector3 = area["dir"]
	var rel := flat(point - origin)
	var dist := rel.length()
	if dist > float(area["radius"]) + EPSILON:
		return false
	if dist < EPSILON:
		return true
	var cos_half := cos(deg_to_rad(float(area["angle_deg"]) * 0.5))
	return rel.dot(dir) / dist >= cos_half - EPSILON


static func _in_ring(area: Dictionary, point: Vector3) -> bool:
	var center: Vector3 = area["center"]
	var dist := flat(point - center).length()
	return dist >= float(area["inner_radius"]) - EPSILON and dist <= float(area["outer_radius"]) + EPSILON
