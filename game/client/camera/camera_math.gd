class_name CameraMath
extends RefCounted
## Matemática pura da câmera (sem nós): perfis dos modos, pose, projeção, direção relativa à tela.
## Convenção: yaw 0 = câmera atrás do alvo no lado +Z, olhando para -Z. Yaw positivo gira anti-horário visto de cima.
## O alvo é medido pelos pés; a câmera mira em `focus_height` acima dos pés.

const TOP := "top"
const STROLL := "stroll"
const SCENE := "scene"
const FIXED := "fixed"

## Perfis. Distância medida até o ponto de mira. Valores ajustados para a fração de tela pedida
## (docs: 16 m / 5-7 m não davam 9-12% / 18-25% com 1,75 m; ver testes e relatório).
const PROFILES := {
	"top": {"pitch": 55.0, "fov": 40.0, "distance": 14.5, "focus_height": 0.9, "shoulder": 0.0},
	"stroll": {"pitch": 40.0, "fov": 45.0, "distance": 11.0, "focus_height": 0.9, "shoulder": 0.0},
	"scene": {"pitch": 12.0, "fov": 50.0, "distance": 8.0, "focus_height": 1.2, "shoulder": 0.6},
}

## Faixas de altura do avatar na tela (fração da altura), dos docs.
const FRACTION_RANGES := {
	"top": Vector2(0.09, 0.12),
	"stroll": Vector2(0.13, 0.16),
	"scene": Vector2(0.18, 0.25),
	"fixed": Vector2(0.05, 0.09),
}

const SAFE_LIMIT := 0.7  ## fração da meia-tela (NDC) em que o quadro fixo começa a acompanhar


static func has_profile(mode: String) -> bool:
	return PROFILES.has(mode)


static func profile(mode: String) -> Dictionary:
	return PROFILES[mode] if PROFILES.has(mode) else PROFILES[TOP]


## Pose de um modo paramétrico. `feet` = posição dos pés do alvo. pitch/distance < 0 usam o perfil.
static func param_pose(mode: String, feet: Vector3, yaw_rad: float, pitch_deg: float = -1.0, distance: float = -1.0) -> Dictionary:
	var p := profile(mode)
	var pitch := deg_to_rad(float(p["pitch"]) if pitch_deg < 0.0 else pitch_deg)
	var dist: float = float(p["distance"]) if distance < 0.0 else distance
	var basis := Basis(Vector3.UP, yaw_rad) * Basis(Vector3.RIGHT, -pitch)
	var aim := feet + Vector3(0.0, float(p["focus_height"]), 0.0)
	var origin := aim + basis.z * dist + basis.x * float(p["shoulder"])
	return {"transform": Transform3D(basis, origin), "fov": float(p["fov"])}


## Ponto no espaço da câmera: x,y em NDC (-1..1), z = profundidade positiva.
static func project_ndc(cam: Transform3D, fov_deg: float, aspect: float, point: Vector3) -> Vector3:
	var local := cam.affine_inverse() * point
	var depth := -local.z
	if depth < 0.001:
		return Vector3(0.0, 0.0, depth)
	var th := tan(deg_to_rad(fov_deg) * 0.5)
	return Vector3(local.x / (depth * th * aspect), local.y / (depth * th), depth)


## Fração da altura da tela ocupada por um avatar em pé (feet..feet+height).
static func avatar_screen_fraction(cam: Transform3D, fov_deg: float, feet: Vector3, height: float) -> float:
	var a := project_ndc(cam, fov_deg, 1.0, feet)
	var b := project_ndc(cam, fov_deg, 1.0, feet + Vector3(0.0, height, 0.0))
	return absf(b.y - a.y) * 0.5


## Direção de movimento no mundo para um input no formato Input.get_vector(esq, dir, cima, baixo)
## (W = y negativo). Mantém a magnitude do input.
static func screen_relative(input: Vector2, yaw_rad: float) -> Vector3:
	var b := Basis(Vector3.UP, yaw_rad)
	var forward := -b.z
	var right := b.x
	return right * input.x + forward * (-input.y)


## Yaw (rad) cuja "frente" horizontal é a frente horizontal da câmera dada.
static func yaw_of_transform(cam: Transform3D) -> float:
	var f := -cam.basis.z
	var flat := Vector2(f.x, f.z)
	if flat.length() < 0.001:
		var up := cam.basis.y  # câmera olhando reto para baixo: usa o "topo" da imagem
		flat = Vector2(up.x, up.z)
		if flat.length() < 0.001:
			return 0.0
	return atan2(-flat.x, -flat.y)


## Deslocamento (mundo) a aplicar na câmera para o ponto voltar à margem segura; zero se já estiver dentro.
static func safe_margin_shift(cam: Transform3D, fov_deg: float, aspect: float, point: Vector3, limit: float = SAFE_LIMIT) -> Vector3:
	var n := project_ndc(cam, fov_deg, aspect, point)
	if n.z < 0.001:
		return Vector3.ZERO
	var th := tan(deg_to_rad(fov_deg) * 0.5)
	var shift := Vector3.ZERO
	if absf(n.x) > limit:
		shift += cam.basis.x * ((n.x - signf(n.x) * limit) * n.z * th * aspect)
	if absf(n.y) > limit:
		shift += cam.basis.y * ((n.y - signf(n.y) * limit) * n.z * th)
	return shift


static func ease_in_out(t: float) -> float:
	var x := clampf(t, 0.0, 1.0)
	return x * x * (3.0 - 2.0 * x)


static func blend_pose(from_xf: Transform3D, from_fov: float, to_xf: Transform3D, to_fov: float, w: float) -> Dictionary:
	var q := from_xf.basis.get_rotation_quaternion().slerp(to_xf.basis.get_rotation_quaternion(), w)
	var origin := from_xf.origin.lerp(to_xf.origin, w)
	return {"transform": Transform3D(Basis(q), origin), "fov": lerpf(from_fov, to_fov, w)}


## Suavização amortecida crítica (como SmoothDamp). Retorna [nova_posição, nova_velocidade].
static func smooth_damp(current: Vector3, target: Vector3, velocity: Vector3, smooth_time: float, dt: float) -> Array:
	var st := maxf(smooth_time, 0.0001)
	var omega := 2.0 / st
	var x := omega * dt
	var e := 1.0 / (1.0 + x + 0.48 * x * x + 0.235 * x * x * x)
	var change := current - target
	var temp := (velocity + change * omega) * dt
	var new_vel := (velocity - temp * omega) * e
	var out := target + (change + temp) * e
	return [out, new_vel]
