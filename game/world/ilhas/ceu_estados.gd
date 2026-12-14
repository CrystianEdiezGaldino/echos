class_name CeuEstados
extends RefCounted
## Os cinco estados de céu do relógio do eclipse (14-Roteiro, "Céu como relógio"; 13-Historia, "O eclipse em terços").
## 0 manhã clara · 1 eclipse começando · 2 um terço devolvido · 3 dois terços devolvidos · 4 amanhecer.
## Cada estado é um Dictionary com as mesmas chaves. Cor é Color; ângulo de sol é Vector3 em graus (rotação do
## DirectionalLight). Só dados e interpolação: quem aplica é ceu_ciclo.gd. Violeta e índigo no eclipse, nunca preto
## puro nem vermelho agressivo (07-Arte, paz).
##
## lua_desloc: centro da lua em raios do sol. LUA_FORA (>= 2) = sol inteiro, 0.0 = coberto. Os valores intermediários
## foram escolhidos para o sol visível ser ~0.12, ~0.33 e ~0.67 do disco nos estados 1, 2 e 3.

const TOTAL := 5
const ESTADO_MANHA := 0
const ESTADO_ECLIPSE := 1
const ESTADO_UM_TERCO := 2
const ESTADO_DOIS_TERCOS := 3
const ESTADO_AMANHECER := 4

const CHAVES_COR := ["ceu_topo", "ceu_horizonte", "ceu_chao", "sol_cor", "lua_cor", "coroa_cor", "luz_cor",
	"ambiente_cor", "nevoa_cor", "agua_funda", "agua_rasa", "agua_pigmento"]
const CHAVES_REAL := ["lua_desloc", "sol_raio", "luz_energia", "ambiente_energia", "nevoa_densidade"]
const CHAVES_SOL := ["sol_rot"]
const CHAVES := CHAVES_COR + CHAVES_REAL + CHAVES_SOL

const RAIO_SOL := 0.09   # raio angular do disco, em radianos (exagerado para a leitura de jogo)
const LUA_FORA := 2.2    # lua_desloc com o sol inteiro: 2.0 encosta na borda e deixa um recorte de subpixel


## Os cinco estados, em ordem. Cada chamada devolve dados novos (o chamador pode guardar sem efeito colateral).
static func estados() -> Array[Dictionary]:
	return [
		{
			"ceu_topo": Color("#A9C7E4"), "ceu_horizonte": Color("#F3E6D8"), "ceu_chao": Color("#CFC6DA"),
			"sol_cor": Color("#FFF1C2"), "lua_cor": Color("#2B2456"), "coroa_cor": Color("#FFF5D6"),
			"lua_desloc": LUA_FORA, "sol_raio": RAIO_SOL, "sol_rot": Vector3(-50.0, 30.0, 0.0),
			"luz_cor": Color("#FFF3DE"), "luz_energia": 1.0,
			"ambiente_cor": Color("#EDE3F0"), "ambiente_energia": 0.45,
			"nevoa_cor": Color("#E9E4F0"), "nevoa_densidade": 0.004,
			"agua_funda": Color("#80ABA3"), "agua_rasa": Color("#D6E8DE"), "agua_pigmento": Color("#669994"),
		},
		{
			"ceu_topo": Color("#4B3F7A"), "ceu_horizonte": Color("#8C7AA8"), "ceu_chao": Color("#5A4E7E"),
			"sol_cor": Color("#FFD9A0"), "lua_cor": Color("#2B2456"), "coroa_cor": Color("#B9A8E0"),
			"lua_desloc": 0.2, "sol_raio": RAIO_SOL, "sol_rot": Vector3(-45.0, 30.0, 0.0),
			"luz_cor": Color("#B7A6E6"), "luz_energia": 0.5,
			"ambiente_cor": Color("#6F6394"), "ambiente_energia": 0.35,
			"nevoa_cor": Color("#7F72A6"), "nevoa_densidade": 0.012,
			"agua_funda": Color("#4E5C86"), "agua_rasa": Color("#8C94C0"), "agua_pigmento": Color("#3B4A7A"),
		},
		{
			"ceu_topo": Color("#7C8FC4"), "ceu_horizonte": Color("#E9C3B0"), "ceu_chao": Color("#9C8DB8"),
			"sol_cor": Color("#FFD58A"), "lua_cor": Color("#2B2456"), "coroa_cor": Color("#F5D9B0"),
			"lua_desloc": 0.52, "sol_raio": RAIO_SOL, "sol_rot": Vector3(-48.0, 30.0, 0.0),
			"luz_cor": Color("#F2C9A8"), "luz_energia": 0.8,
			"ambiente_cor": Color("#C9B8D8"), "ambiente_energia": 0.4,
			"nevoa_cor": Color("#D8B9C0"), "nevoa_densidade": 0.008,
			"agua_funda": Color("#5F7FA0"), "agua_rasa": Color("#A7C2D6"), "agua_pigmento": Color("#4F6F8E"),
		},
		{
			"ceu_topo": Color("#8FB2D8"), "ceu_horizonte": Color("#F3D9B8"), "ceu_chao": Color("#B9A9CF"),
			"sol_cor": Color("#FFE2A8"), "lua_cor": Color("#2B2456"), "coroa_cor": Color("#FFEBCB"),
			"lua_desloc": 1.1, "sol_raio": RAIO_SOL, "sol_rot": Vector3(-50.0, 30.0, 0.0),
			"luz_cor": Color("#FFE6C2"), "luz_energia": 0.95,
			"ambiente_cor": Color("#E2D6E6"), "ambiente_energia": 0.42,
			"nevoa_cor": Color("#EBD9CF"), "nevoa_densidade": 0.005,
			"agua_funda": Color("#6C8FA8"), "agua_rasa": Color("#B9D3DE"), "agua_pigmento": Color("#557A92"),
		},
		{
			"ceu_topo": Color("#A6CBE6"), "ceu_horizonte": Color("#FBE2C4"), "ceu_chao": Color("#D9CFE0"),
			"sol_cor": Color("#FFF0C0"), "lua_cor": Color("#2B2456"), "coroa_cor": Color("#FFF2D6"),
			"lua_desloc": LUA_FORA, "sol_raio": RAIO_SOL, "sol_rot": Vector3(-30.0, 30.0, 0.0),
			"luz_cor": Color("#FFEBCB"), "luz_energia": 1.0,
			"ambiente_cor": Color("#EFE2E8"), "ambiente_energia": 0.45,
			"nevoa_cor": Color("#F2E4DA"), "nevoa_densidade": 0.006,
			"agua_funda": Color("#78A6A2"), "agua_rasa": Color("#D8EBE2"), "agua_pigmento": Color("#5C8E8A"),
		},
	]


static func estado(indice: int) -> Dictionary:
	if indice < 0 or indice >= TOTAL:
		push_error("CeuEstados: estado %d fora de 0..%d" % [indice, TOTAL - 1])
		return estados()[clampi(indice, 0, TOTAL - 1)]
	return estados()[indice]


## Interpolação entre dois estados. t em 0..1 (com t fora disso, é limitado).
static func mistura(de: Dictionary, para: Dictionary, t: float) -> Dictionary:
	var peso := clampf(t, 0.0, 1.0)
	var resultado := {}
	for chave in CHAVES:
		resultado[chave] = _misturar_valor(de[chave], para[chave], peso)
	return resultado


static func _misturar_valor(a: Variant, b: Variant, peso: float) -> Variant:
	match typeof(a):
		TYPE_FLOAT:
			return lerpf(a, b, peso)
		TYPE_COLOR:
			return (a as Color).lerp(b as Color, peso)
		TYPE_VECTOR3:
			return (a as Vector3).lerp(b as Vector3, peso)
	return b
