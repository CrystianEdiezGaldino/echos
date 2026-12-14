extends RefCounted
## Camada aditiva sobre os clipes de Ari. As direções estão no espaço do esqueleto (+Z à frente).
const Acoes = preload("res://client/player/ari_acoes.gd")
static var clipes: Dictionary = Acoes.criar()
var repouso := {}
var bloqueio := 0.0
var tempo := 0.0
var prontidao := 0.0
var rig: Skeleton3D
var ossos := {}
var originais := {}
var guarda := 0.0
var defesa_alvo := false
var reacao := 0.0
var conjurar := 0.0

func _init(esqueleto: Skeleton3D) -> void:
	rig = esqueleto
	for i in rig.get_bone_count():
		ossos[String(rig.get_bone_name(i)).trim_prefix("mixamorig_")] = i

	for nome in Acoes.BONES:
		if ossos.has(nome):
			repouso[nome] = rig.get_bone_global_rest(ossos[nome]).basis.orthonormalized().get_rotation_quaternion()

# Cada chave representa uma rotação global relativa ao repouso. O pai é
# resolvido antes do filho, preservando o movimento das pernas e da raiz.
func _tocar(nome: String, t: float, peso: float) -> void:
	var chaves: Array = clipes[nome]
	var j := 1
	while j < chaves.size()-1 and t > chaves[j][0]:
		j += 1
	var a: Array = chaves[j-1]
	var b: Array = chaves[j]
	var k := smoothstep(a[0],b[0],t)
	for n in Acoes.BONES.size():
		var osso: String = Acoes.BONES[n]
		if not repouso.has(osso):
			continue
		var q: Quaternion = a[n+1]
		var alvo: Quaternion = q.slerp(b[n+1],k) * repouso[osso]
		var atual := rig.get_bone_global_pose(ossos[osso]).basis.orthonormalized().get_rotation_quaternion()
		_girar(osso,alvo * atual.inverse(),peso)

func restaurar() -> void:
	for i in originais:
		rig.set_bone_pose_rotation(i,originais[i])
	originais.clear()

func _girar(nome: String, delta: Quaternion, peso: float) -> void:
	if peso < 0.001 or not ossos.has(nome):
		return
	var i := int(ossos[nome])
	var pai := rig.get_bone_parent(i)
	var base := rig.get_bone_global_pose(pai).basis.orthonormalized().get_rotation_quaternion()
	var atual := rig.get_bone_pose_rotation(i)
	if not originais.has(i):
		originais[i] = atual
	var alvo := (base.inverse() * delta * base * atual).normalized()
	rig.set_bone_pose_rotation(i,atual.slerp(alvo,clampf(peso,0,1)).normalized())

func _apontar(a: String, b: String, direcao: Vector3, peso: float) -> void:
	if not ossos.has(a) or not ossos.has(b):
		return
	var eixo := rig.get_bone_global_pose(ossos[b]).origin - rig.get_bone_global_pose(ossos[a]).origin
	_girar(a,Quaternion(eixo.normalized(),direcao.normalized()),peso)

func _braco(lado: String, braco: Vector3, antebraco: Vector3, peso: float) -> void:
	_apontar(lado+"Arm",lado+"ForeArm",braco,peso)
	_apontar(lado+"ForeArm",lado+"Hand",antebraco,peso)

# Passo curto sem tocar na raiz. A ponta do pé conserva a orientação do clipe.
func _apoio(peso: float, troca: float) -> void:
	for lado in ["Left","Right"]:
		var sinal := 1.0 if lado == "Left" else -1.0
		var base := sinal * troca
		_girar(lado+"UpLeg",Quaternion(Vector3.RIGHT,-0.15-base),peso)
		_girar(lado+"Leg",Quaternion(Vector3.RIGHT,0.30),peso)
		_girar(lado+"Foot",Quaternion(Vector3.RIGHT,base-0.15),peso)

func aplicar(dt: float, golpe: int, fase: float, rolar: float, dash: bool, ar: float) -> void:
	tempo = fmod(tempo + dt,0.6)
	bloqueio = maxf(0.0,bloqueio-dt)
	prontidao = maxf(0.0,prontidao-dt)
	guarda = move_toward(guarda,1.0 if defesa_alvo else 0.0,dt*12.0)
	reacao = maxf(0.0,reacao-dt)
	conjurar = maxf(0.0,conjurar-dt)
	if rolar >= 0.0 or dash:
		conjurar = 0.0
		bloqueio = 0.0
		prontidao = 0.0
	if rolar >= 0.0:
		var curva := sin(PI*rolar)
		_girar("Spine",Quaternion(Vector3.RIGHT,0.64),curva)
		_girar("Neck",Quaternion(Vector3.RIGHT,0.52),curva)
		for lado in ["Left","Right"]:
			var s := 1.0 if lado == "Left" else -1.0
			_braco(lado,Vector3(s*0.35,-0.65,0.55),Vector3(-s*0.65,0.74,0.55),curva)
			_apontar(lado+"UpLeg",lado+"Leg",Vector3(0.18*s,0.15,1),curva)
			_apontar(lado+"Leg",lado+"Foot",Vector3(0,-0.55,-0.85),curva)
		return
	if dash:
		_tocar("Avanco",tempo/0.6,1.0)
		_girar("Neck",Quaternion(Vector3.RIGHT,-0.35),1)
		return
	if fase >= 0:
		var peso := 1.0 if prontidao > 0 or guarda > 0.8 else smoothstep(0,0.12,fase)
		if fase > 0.0:
			prontidao = 0.42
		_tocar(["Direto","Gancho","Giro"][clampi(golpe,0,2)],fase,peso)
		if ar <= 0:
			var passo := [0.18,-0.14,0.06]
			_apoio(peso,lerpf(0.10,passo[clampi(golpe,0,2)],sin(PI*fase)))
		if reacao > 0:
			_girar("Spine",Quaternion(Vector3.RIGHT,-0.22),sin(PI*reacao/0.24))
	elif reacao > 0:
		var t := 1.0-reacao/0.24
		_tocar("Impacto",t,smoothstep(0,.12,t)*(1.0-smoothstep(.70,1,t)))
	elif bloqueio > 0:
		_tocar("Bloqueio",1.0-bloqueio/0.18,maxf(guarda,smoothstep(0,.06,bloqueio)))
	elif conjurar > 0 and not defesa_alvo:
		var t := 1.0 - conjurar/0.38
		_tocar("Conjurar",t,smoothstep(0,.21,t)*(1.0-smoothstep(.72,1,t)))
	elif guarda > 0 or (prontidao > 0 and ar <= 0):
		var peso := maxf(guarda,smoothstep(0,.22,prontidao))
		_tocar("Guarda",tempo/0.6,peso)
		if ar <= 0:
			_apoio(peso,0.10)
	elif ar > 0:
		var k := smoothstep(0.0,0.6,ar)
		_braco("Left",Vector3(1,-0.42,0.3),Vector3(0.7,-0.2,0.6),k)
		_braco("Right",Vector3(-1,-0.42,-0.4),Vector3(-0.8,-0.4,-0.25),k)
		_apontar("LeftUpLeg","LeftLeg",Vector3(0.2,-0.42,1),k)
		_apontar("RightLeg","RightFoot",Vector3(0,-0.65,-1),k)
