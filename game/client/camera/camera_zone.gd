class_name CameraZone
extends Area3D
## Volume de câmera colocado no cenário. Quando o alvo de um CameraRig entra, o rig interpola para o
## modo da zona em 1,2 s; ao sair, volta (outra zona ou base) no mesmo tempo. Só vale sem combate.
## Modos: "top", "stroll", "scene", "fixed". Em "fixed", aponte `reference_camera` para uma Camera3D
## posicionada à mão (posição, ângulo e FOV do quadro).

@export_enum("top", "stroll", "scene", "fixed") var mode: String = "scene"
@export var reference_camera: NodePath
@export var zone_priority: int = 0
## Direção da câmera nesta zona (cena). Se desligado, usa o yaw da sala.
@export var override_yaw: bool = false
@export var yaw_deg: float = 0.0
## Ajustes opcionais do perfil (negativo = usar o do modo).
@export var pitch_override_deg: float = -1.0
@export var distance_override: float = -1.0


func _ready() -> void:
	monitoring = true
	monitorable = false
	body_entered.connect(_on_body_entered)
	body_exited.connect(_on_body_exited)


func get_reference_camera() -> Camera3D:
	if reference_camera.is_empty():
		return null
	return get_node_or_null(reference_camera) as Camera3D


## Chamado pelo físico; público para testes e para o servidor local.
func notify_entered(body: Node3D) -> void:
	for rig in get_tree().get_nodes_in_group(CameraRig.GROUP):
		(rig as CameraRig).zone_entered(self, body)


func notify_exited(body: Node3D) -> void:
	for rig in get_tree().get_nodes_in_group(CameraRig.GROUP):
		(rig as CameraRig).zone_exited(self, body)


func _on_body_entered(body: Node3D) -> void:
	notify_entered(body)


func _on_body_exited(body: Node3D) -> void:
	notify_exited(body)
