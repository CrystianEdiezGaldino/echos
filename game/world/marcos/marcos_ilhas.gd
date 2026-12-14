class_name MarcosIlhas
extends RefCounted
## Marcos de horizonte e quadros de antes e depois das ilhas do Ato I (07-Arte, "Guiar o olhar e mostrar a cura";
## 14-Roteiro, mudança 18). Só dados e contas: quem desenha é MarcoHorizonte, quem mostra é o cenário
## "quadros_ilhas" da cena de teste.
##   - Cada ilha tem um marco alto e recortado contra o céu (torre, mastro, arco), que se vê de longe.
##   - "O destino aparece antes do caminho": cada ilha tem um quadro fixo, perto da saída, com o marco da
##     PRÓXIMA ilha no terço de cima da tela. O último quadro (farol) olha o próprio farol na chegada.
##   - O mesmo quadro serve para o antes (sem cor, véu da lavagem) e para o depois (curado), no mesmo
##     enquadramento. O diário de Anil e o epílogo usam os pares.
## Posições em metros. As ilhas ficam ao longo de +X, a cada ILHA_PASSO, como em arquipelago.tscn.

const ILHA_PASSO := 72.0
const ORDEM: Array[String] = [GameConst.ISLAND_PORTO, GameConst.ISLAND_TEMPLO, GameConst.ISLAND_ARENA,
	GameConst.ISLAND_SINO, GameConst.ISLAND_FAROL]

const QUADRO_FOV := 40.0          # mesmo campo vertical da câmera de jogo (07-Arte, Composição)
const QUADRO_ASPECTO := 16.0 / 9.0
const QUADRO_ALTURA_OLHO := 2.2   # m: câmera de cena, na altura de um RPG em terceira pessoa
const TERCO_DE_CIMA := 1.0 / 3.0  # em NDC (-1 embaixo, 1 em cima): acima disto é o terço de cima
const MARGEM_TOPO := 0.92         # o topo do marco não encosta na borda
const MARGEM_LADO := 0.7          # |x| máximo em NDC: o marco fica longe das bordas
const QUADRO_Y_DESTINO := 0.6      # NDC onde o topo do destino fica no quadro

## Marco de cada ilha, em coordenadas locais da ilha:
##   forma: "torre", "mastro", "arco", "pedra" ou "farol"; altura e largura em metros.
const MARCOS := {
	GameConst.ISLAND_PORTO: {"nome": "Mastro do cais", "forma": "mastro", "local": Vector3(14.0, 0.0, -18.0),
		"altura": 13.0, "largura": 0.5},
	GameConst.ISLAND_TEMPLO: {"nome": "Torre do templo", "forma": "torre", "local": Vector3(4.0, 0.0, -20.0),
		"altura": 18.0, "largura": 4.0},
	GameConst.ISLAND_ARENA: {"nome": "Pedra alta do Cervo", "forma": "pedra", "local": Vector3(0.0, 0.0, -18.0),
		"altura": 11.0, "largura": 3.0},
	GameConst.ISLAND_SINO: {"nome": "Arco do Sino da Maré", "forma": "arco", "local": Vector3(0.0, 0.0, -16.0),
		"altura": 15.0, "largura": 8.0},
	GameConst.ISLAND_FAROL: {"nome": "Farol", "forma": "farol", "local": Vector3(8.0, 0.0, -20.0),
		"altura": 24.0, "largura": 3.4},
}

## Quadro de cada ilha: de onde a câmera olha (local da ilha) e para qual ilha.
const QUADROS := {
	GameConst.ISLAND_PORTO: {"camera_local": Vector3(26.0, QUADRO_ALTURA_OLHO, 8.0), "destino": GameConst.ISLAND_TEMPLO},
	GameConst.ISLAND_TEMPLO: {"camera_local": Vector3(26.0, QUADRO_ALTURA_OLHO, 8.0), "destino": GameConst.ISLAND_ARENA},
	GameConst.ISLAND_ARENA: {"camera_local": Vector3(26.0, QUADRO_ALTURA_OLHO, 8.0), "destino": GameConst.ISLAND_SINO},
	GameConst.ISLAND_SINO: {"camera_local": Vector3(26.0, QUADRO_ALTURA_OLHO, 8.0), "destino": GameConst.ISLAND_FAROL},
	GameConst.ISLAND_FAROL: {"camera_local": Vector3(-36.0, QUADRO_ALTURA_OLHO, 16.0), "destino": GameConst.ISLAND_FAROL},
}


## Centro da ilha no mundo.
static func origem_ilha(ilha: String) -> Vector3:
	var i := ORDEM.find(ilha)
	if i < 0:
		push_error("MarcosIlhas: ilha desconhecida %s" % ilha)
		return Vector3.ZERO
	return Vector3(ILHA_PASSO * i, 0.0, 0.0)


## Base do marco da ilha, no mundo.
static func base_marco(ilha: String) -> Vector3:
	return origem_ilha(ilha) + (MARCOS[ilha]["local"] as Vector3)


## Topo do marco da ilha, no mundo (o ponto que precisa aparecer no terço de cima).
static func topo_marco(ilha: String) -> Vector3:
	return base_marco(ilha) + Vector3.UP * float(MARCOS[ilha]["altura"])


## Transform da câmera do quadro da ilha. A inclinação é escolhida para o topo do destino cair em QUADRO_Y_DESTINO
## (terço de cima), com o chão do caminho na parte de baixo da tela.
static func camera_quadro(ilha: String) -> Transform3D:
	var q: Dictionary = QUADROS[ilha]
	var pos := origem_ilha(ilha) + (q["camera_local"] as Vector3)
	var destino: String = q["destino"]
	var base := base_marco(destino)
	var plano := Vector2(base.x - pos.x, base.z - pos.z).length()
	var ang_topo := atan2(topo_marco(destino).y - pos.y, plano)
	var desvio := atan(QUADRO_Y_DESTINO * tan(deg_to_rad(QUADRO_FOV) * 0.5))
	var inclinacao := ang_topo - desvio
	var alvo := Vector3(base.x, pos.y + plano * tan(inclinacao), base.z)
	return Transform3D(Basis.IDENTITY, pos).looking_at(alvo, Vector3.UP)


## Posição de um ponto do mundo na tela da câmera, em NDC (x e y de -1 a 1; y = 1 é o topo).
## z da resposta é a distância à frente da câmera (negativa = atrás).
static func na_tela(camera: Transform3D, ponto: Vector3, fov_graus: float = QUADRO_FOV,
		aspecto: float = QUADRO_ASPECTO) -> Vector3:
	var local := camera.affine_inverse() * ponto
	var frente := -local.z
	if frente <= 0.0:
		return Vector3(0.0, 0.0, frente)
	var meio_v := tan(deg_to_rad(fov_graus) * 0.5)
	var meio_h := meio_v * aspecto
	return Vector3(local.x / frente / meio_h, local.y / frente / meio_v, frente)


## O topo do destino do quadro está no terço de cima e longe das bordas?
static func destino_no_terco_de_cima(ilha: String) -> bool:
	var tela := na_tela(camera_quadro(ilha), topo_marco(String(QUADROS[ilha]["destino"])))
	return tela.z > 0.0 and tela.y >= TERCO_DE_CIMA and tela.y <= MARGEM_TOPO and absf(tela.x) <= MARGEM_LADO
