class_name IlhaTerreno
extends Node3D
## Ilha de produção. Lê a altura (EXR em metros) e o splat da forja, monta a malha e a colisão, rebaixa as bordas
## para separar as ilhas no mar e assenta no chão os filhos do grupo "assentar". Só arte: sem mecânica.
## platos: Vector3(x, z, raio) de cada área plana (altar, arena, torre) para o chão não flutuar nem afundar.

const GRADE := 256                  # vértices por lado (a fonte tem 512; passo de 2)
const PASSO := 0.4                  # metros entre vértices: 256 x 0,4 = 102 m
const PASSO_Z := 0.86
const Desenho = preload("res://world/ilhas/desenho.gd")
var desenho := Desenho.new()
const RAIO_TERRA := 22.0            # até aqui a forja fica como está
const RAIO_MAR := 32.0              # a partir daqui a borda afunda no mar
const AFUNDAMENTO := 14.0           # metros que a borda desce no mar
const COSTA_RUIDO := 6.0            # metros de deslocamento da linha da costa: tira o contorno redondo
const COSTA_FREQUENCIA := 0.045
const TRANSICAO_PLATO := 6.0        # metros de suavização ao redor de cada plato
const GRUPO_ASSENTAR := &"assentar"
const SHADER := "res://art/terrain/ilha_splat.gdshader"
const TEXTURAS := {
	"tex_grama": "res://art/terrain/coast_grass_albedo_height.png",
	"tex_areia": "res://art/terrain/shell_sand_albedo_height.png",
	"tex_rocha": "res://art/terrain/salt_cliff_albedo_height.png",
	"tex_terra": "res://art/terrain/path_dirt_albedo_height.png",
	"tex_lodo": "res://art/terrain/tidal_mud_albedo_height.png",
}

@export_file("*.exr") var altura_exr := ""
@export_file("*.png") var splat_png := ""
@export var piso: Texture2D
@export var piso_raio := 0.0
@export var piso_centro := Vector2.ZERO
## Tom do piso: rgb multiplica a pedra e o alfa é a força (templo: azul-violeta).
@export var piso_tom := Color(1.0, 1.0, 1.0, 0.0)
@export var platos: Array[Vector3] = []

var alturas := PackedFloat32Array()
var malha: MeshInstance3D
var _ruido_costa := FastNoiseLite.new()


func _ready() -> void:
	_ruido_costa.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH
	_ruido_costa.frequency = COSTA_FREQUENCIA
	_ruido_costa.seed = name.hash()
	var altura := _imagem(altura_exr)
	var splat := _imagem(splat_png)
	if altura == null or splat == null:
		push_error("IlhaTerreno: não carregou a altura ou o splat de %s" % name)
		return
	desenho.configurar(name)
	_construir_alturas(altura)
	for plato in platos:
		_aplainar(plato)
	desenho.esculpir(self)
	_montar_malha(splat)
	desenho.decorar(self)
	_assentar_filhos()


func _imagem(caminho: String) -> Image:
	var textura := load(caminho) as Texture2D
	return textura.get_image() if textura != null else null


## Altura do chão, em metros, na posição local (x, z) da ilha.
func altura_em(x: float, z: float) -> float:
	var i := clampi(roundi(x / PASSO + (GRADE - 1) * 0.5), 0, GRADE - 1)
	var j := clampi(roundi(z / PASSO_Z + (GRADE - 1) * 0.5), 0, GRADE - 1)
	return alturas[j * GRADE + i]


func _z_de(indice: int) -> float:
	return (indice - (GRADE - 1) * 0.5) * PASSO_Z


func _x_de(indice: int) -> float:
	return (indice - (GRADE - 1) * 0.5) * PASSO


func _construir_alturas(imagem: Image) -> void:
	alturas.resize(GRADE * GRADE)
	var lado := imagem.get_width() - 1
	for j in GRADE:
		for i in GRADE:
			var px := roundi(float(i) * lado / (GRADE - 1))
			var py := roundi(float(j) * lado / (GRADE - 1))
			var h := imagem.get_pixel(px, py).r
			var x := _x_de(i)
			var z := _z_de(j)
			var distancia := Vector2(x, z).length() + COSTA_RUIDO * _ruido_costa.get_noise_2d(x, z)
			h -= AFUNDAMENTO * smoothstep(RAIO_TERRA, RAIO_MAR, distancia)
			alturas[j * GRADE + i] = h


func _aplainar(plato: Vector3) -> void:
	var centro := Vector2(plato.x, plato.y)
	var raio := plato.z
	var alvo := altura_em(centro.x, centro.y)
	for j in GRADE:
		for i in GRADE:
			var peso := 1.0 - smoothstep(raio, raio + TRANSICAO_PLATO, Vector2(_x_de(i), _z_de(j)).distance_to(centro))
			var indice := j * GRADE + i
			alturas[indice] = lerpf(alturas[indice], alvo, peso)


func _montar_malha(splat: Image) -> void:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var lado_splat := splat.get_width() - 1
	for j in GRADE:
		for i in GRADE:
			var px := roundi(float(i) * lado_splat / (GRADE - 1))
			var py := roundi(float(j) * lado_splat / (GRADE - 1))
			st.set_color(splat.get_pixel(px, py))
			st.set_uv2(Vector2(desenho.distancias[j * GRADE + i], 0))
			st.set_uv(Vector2(_x_de(i), _z_de(j)))
			st.add_vertex(Vector3(_x_de(i), alturas[j * GRADE + i], _z_de(j)))
	for j in GRADE - 1:
		for i in GRADE - 1:
			var a := j * GRADE + i
			var b := a + 1
			var c := a + GRADE
			var d := c + 1
			st.add_index(a)
			st.add_index(b)
			st.add_index(c)
			st.add_index(b)
			st.add_index(d)
			st.add_index(c)
	st.generate_normals()
	malha = MeshInstance3D.new()
	malha.name = "Chao"
	malha.mesh = st.commit()
	malha.material_override = _material()
	add_child(malha)
	malha.create_trimesh_collision()


func _material() -> ShaderMaterial:
	var mat := ShaderMaterial.new()
	mat.shader = load(SHADER)
	for parametro in TEXTURAS:
		mat.set_shader_parameter(parametro, load(TEXTURAS[parametro]))
	mat.set_shader_parameter("piso_raio", piso_raio)
	mat.set_shader_parameter("piso_centro", piso_centro)
	if piso != null:
		mat.set_shader_parameter("tex_piso", piso)
	mat.set_shader_parameter("piso_tom", Vector3(piso_tom.r, piso_tom.g, piso_tom.b))
	mat.set_shader_parameter("piso_tom_forca", piso_tom.a)
	return mat


func _assentar_filhos() -> void:
	for filho in find_children("*", "Node3D", true, false):
		if filho.is_in_group(GRUPO_ASSENTAR):
			var no := filho as Node3D
			no.position.y = altura_em(no.position.x, no.position.z)
