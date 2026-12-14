class_name HitShapes
extends RefCounted
## Geometria 2D (plano XZ) dos golpes e técnicas. Y é ignorado, a vista é de cima.

const EPSILON := 0.0001
const LOS_HEIGHT := 1.0  # altura do peito usada na checagem de colisão


static func flat(v: Vector3) -> Vector3:
	return Vector3(v.x, 0.0, v.z)


static func flat_dir(v: Vector3) -> Vector3:
	var f := flat(v)
	if f.length() < EPSILON:
		return Vector3.ZERO
	return f.normalized()


static func distance(a: Vector3, b: Vector3) -> float:
	return flat(a).distance_to(flat(b))


static func in_circle(center: Vector3, radius: float, p: Vector3) -> bool:
	return distance(center, p) <= radius + EPSILON


## Cone com origem, direção, alcance e abertura total em graus.
static func in_cone(origin: Vector3, dir: Vector3, reach: float, arc_deg: float, p: Vector3) -> bool:
	var to_p := flat(p) - flat(origin)
	var dist := to_p.length()
	if dist > reach + EPSILON:
		return false
	if dist < EPSILON:
		return true
	var d := flat_dir(dir)
	if d == Vector3.ZERO:
		return false
	var cos_angle := clampf(d.dot(to_p / dist), -1.0, 1.0)
	return acos(cos_angle) <= deg_to_rad(arc_deg * 0.5) + EPSILON


## Retângulo orientado: comprimento a partir da origem e largura total.
static func in_line(origin: Vector3, dir: Vector3, length: float, width: float, p: Vector3) -> bool:
	var d := flat_dir(dir)
	if d == Vector3.ZERO:
		return false
	var rel := flat(p) - flat(origin)
	var along := rel.dot(d)
	if along < -EPSILON or along > length + EPSILON:
		return false
	var lateral := absf(rel.dot(Vector3(-d.z, 0.0, d.x)))
	return lateral <= width * 0.5 + EPSILON


## Setor frontal de quem olha para facing; arc_deg é a abertura total.
static func in_front(pos: Vector3, facing: Vector3, from: Vector3, arc_deg: float) -> bool:
	return in_cone(pos, facing, INF, arc_deg, from)


static func distance_to_segment(a: Vector3, b: Vector3, p: Vector3) -> float:
	var fa := flat(a)
	var ab := flat(b) - fa
	var len_sq := ab.length_squared()
	if len_sq < EPSILON:
		return fa.distance_to(flat(p))
	var t := clampf((flat(p) - fa).dot(ab) / len_sq, 0.0, 1.0)
	return (fa + ab * t).distance_to(flat(p))


## Há algum obstáculo entre os dois pontos? Obstáculos são AABBs do mundo.
static func is_blocked(blockers: Array[AABB], a: Vector3, b: Vector3) -> bool:
	var from := Vector3(a.x, LOS_HEIGHT, a.z)
	var to := Vector3(b.x, LOS_HEIGHT, b.z)
	for box in blockers:
		if box.intersects_segment(from, to) != null:
			return true
	return false
