extends RefCounted
## Coordenadas locais em metros. A terceira componente de cada destino indica a altura.
const DESTINOS := {
	"Porto": [Vector3(-11, 44, 4), Vector3(10, 75, 7)],
	"Templo": [Vector3(10, -38, 3), Vector3(-12, -72, 1.7)],
	"Arena": [Vector3(-9, 40, 3), Vector3(8, 65, 6)],
	"Sino": [Vector3(-12, -44, 4), Vector3(8, -78, 8)],
	"Farol": [Vector3(12, 36, 3), Vector3(-5, 68, 5)]
}
var distancias := PackedFloat32Array()
var rota := PackedVector2Array()
var id: String
var a: Vector3
var b: Vector3

func configurar(nome: String) -> void:
	id = nome
	var destinos: Array = DESTINOS.get(id, DESTINOS.Porto)
	a = destinos[0]
	b = destinos[1]
	var lado := signf(a.y)
	rota = PackedVector2Array([Vector2(0, lado * 10), Vector2(a.x, lado * 26),
		Vector2(a.x, a.y), Vector2(b.x, b.y), Vector2(-a.x * 1.45, a.y),
		Vector2(-a.x, lado * 25), Vector2(0, lado * 10)])

	# Os índices 2 e 3 são os marcos. Mudar os acessos preserva suas posições.
	match id:
		"Porto":
			rota[1] = Vector2(-14,23)
			rota[4] = Vector2(18,62)
			rota[5] = Vector2(7,23)
		"Templo":
			rota[1] = Vector2(19,-26)
			rota[4] = Vector2(-19,-53)
			rota[5] = Vector2(-6,-29)
		"Arena":
			rota[1] = Vector2(-6,26)
			rota[4] = Vector2(19,53)
			rota[5] = Vector2(17,29)
		"Sino":
			rota[1] = Vector2(-19,-33)
			rota[4] = Vector2(21,-66)
			rota[5] = Vector2(4,-31)
		"Farol":
			rota[1] = Vector2(5,22)
			rota[4] = Vector2(-21,58)
			rota[5] = Vector2(-19,37)


func esculpir(ilha: Node3D) -> void:
	var centro: float = ilha.altura_em(0,0)
	var grade: int = ilha.GRADE
	distancias.resize(grade * grade)
	for j in grade:
		var z: float = ilha._z_de(j)
		for i in grade:
			var x: float = ilha._x_de(i)
			var p := Vector2(x,z)
			var k := j * grade + i
			var h: float = ilha.alturas[k]
			var d := 100.0
			var t := z * signf(a.y)
			if t > 5.0:
				for n in rota.size() - 1:
					d = minf(d, p.distance_to(Geometry2D.get_closest_point_to_segment(p, rota[n], rota[n+1])))
				var base := lerpf(centro, a.z, smoothstep(11,absf(a.y),t))
				base = lerpf(base, b.z, smoothstep(absf(a.y),absf(b.y),t))
				var r: float = ilha._ruido_costa.get_noise_2d(x,z)
				var largura := 8.2 + 1.8 * sin(z * 0.14 + x * 0.25)
				var costa := minf(d - largura, minf(p.distance_to(rota[2])-17, p.distance_to(rota[3])-16))
				var relevo := base + r * 2.0 - 13 * smoothstep(-4,6,costa + r * 5)
				h = lerpf(h, maxf(h,relevo), smoothstep(9,22,t))
				h = lerpf(base,h,smoothstep(2.5,7,d))
			# Patamares das pontes e rampa do cais.
			if (x < 0 and id != "Porto") or (x > 0 and id != "Farol"):
				var u := absf(x)
				var rampa := lerpf(centro,1.75,smoothstep(10,23,u))
				h = lerpf(h,rampa,(1-smoothstep(1.8,5,absf(z))) * (1-smoothstep(24.5,28,u)))
				d = minf(d,absf(z)+maxf(0,u-24))
			if id == "Porto" and z < 0:
				var cais := lerpf(centro,1.5,smoothstep(5,21,-z))
				h = lerpf(h,cais,(1-smoothstep(2,5,absf(x))) * (1-smoothstep(21,25,-z)))
				d = minf(d,absf(x)+maxf(0,-z-21))
			distancias[k] = d
			ilha.alturas[k] = h

func decorar(ilha: Node3D) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = id.hash()
	var plantadas: Array[Vector2] = []
	for n in 108:
		var origem := rota[rng.randi_range(1,5)] if n < 100 else rota[3] + Vector2(0,signf(a.y)*6)
		var p := origem + Vector2.from_angle(rng.randf_range(0,TAU)) * rng.randf_range(4,17)
		var livre := p.distance_to(rota[3]) > 8 and p.distance_to(rota[2]) > 7
		for anterior in plantadas:
			if p.distance_to(anterior) < 3.2:
				livre = false
		for j in rota.size()-1:
			if p.distance_to(Geometry2D.get_closest_point_to_segment(p,rota[j],rota[j+1])) < 3.4:
				livre = false
		if not livre or ilha.altura_em(p.x,p.y) < 0.35:
			continue
		plantadas.append(p)
		var modelo: String = ["pinheiro","arbusto","rocha_costa","pinheiro","arbusto"][n%5]
		_objeto(ilha,modelo,p,rng.randf_range(0.7,1.65),rng.randf_range(0,TAU))
	var marcos: Array = {
		"Porto":["barraca","casa_porto"],"Templo":["templo_altar","templo_altar"],
		"Arena":["rocha_costa","templo_altar"],"Sino":["templo_altar","rocha_costa"],
		"Farol":["barraca","casa_porto"]}.get(id,["arbusto","pinheiro"])
	for n in 2:
		var p := rota[2+n] + Vector2(0,signf(a.y)*5 if n else 0)
		if n == 0:
			p.x += signf(a.x)*5
		_objeto(ilha,marcos[n],p,1.1,PI if a.y > 0 else 0.0)
		if id == "Porto" or id == "Farol":
			for j in 3:
				_objeto(ilha, "caixa" if j == 0 else "barril", p + Vector2(4,j-1),1,0)

	if id == "Templo":
		_grade_bronze(ilha,rota[3])
	if id == "Sino":
		for lado in [-1,1]:
			_objeto(ilha,"rocha_costa",rota[3]+Vector2(lado*4,0),2.4,0)

# Silhueta da cela de Nilo, reservada para S01.
func _grade_bronze(ilha: Node3D, p: Vector2) -> void:
	var bronze := StandardMaterial3D.new()
	bronze.albedo_color = Color("#985331")
	var altura: float = ilha.altura_em(p.x,p.y)
	for i in 12:
		var barra := MeshInstance3D.new()
		var caixa := BoxMesh.new()
		caixa.size = Vector3(0.14,3.4,0.18) if i < 10 else Vector3(5,0.25,0.3)
		barra.mesh = caixa
		barra.material_override = bronze
		barra.position = Vector3(p.x+(i-4.5)*0.5 if i<10 else p.x, altura+(1.65 if i<10 else (i-10)*3.2),p.y)
		ilha.add_child(barra)

func _objeto(ilha: Node3D, modelo: String, p: Vector2, escala: float, giro: float) -> void:
	var cena := load("res://art/world/blocagem/%s.glb" % modelo) as PackedScene
	var objeto := cena.instantiate() as Node3D
	objeto.position = Vector3(p.x,ilha.altura_em(p.x,p.y)-0.1,p.y)
	objeto.scale = Vector3.ONE * escala
	objeto.rotation.y = giro
	ilha.add_child(objeto)
