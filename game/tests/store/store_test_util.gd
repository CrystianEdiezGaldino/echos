class_name StoreTestUtil
extends RefCounted
## Apoio dos testes da loja: pasta única em user://test_runs/, relógio fixo e plataforma fictícia.

const T0 := 1798000000  # 2026-12-23, dentro da temporada 1 (começa em 01/12/2026)
const PRODUCT_EMOTE := "aceno_do_cais"
const PRODUCT_OUTFIT := "traje_de_cartografo"
const PRODUCT_TRACK := "trilha_mare_calma"

static var _counter := 0


static func new_dir() -> String:
	_counter += 1
	var base := OS.get_environment("ECHO_TEST_DIR")
	if not base.is_absolute_path():
		base = "user://test_runs"
	return base.path_join("store_%d_%d_%d" % [Time.get_unix_time_from_system(), Time.get_ticks_usec(), _counter])


## Serviço novo sobre a pasta. Contas "acc1" e "acc2" com um personagem cada.
static func make(dir: String) -> StoreService:
	var repo := PersistStore.new(dir)
	var prog := ProgressionService.new(repo)
	for n in ["1", "2"]:
		prog.create_account("acc" + n)
		prog.create_character("acc" + n, "c" + n, "Aiko" + n)
	return reopen(repo, prog)


static func reopen(repo: PersistRepository, prog: ProgressionService) -> StoreService:
	var ctx := StoreContext.new(repo, StoreCatalog.load_default(), prog)
	ctx.clock = func() -> int: return T0
	ctx.bias_minutes = -180  # Brasília
	return StoreService.new(ctx)


## Compra completa: abre, confirma e retorna a resposta da entrega.
static func buy(svc: StoreService, plat: SimPlatform, account: String, product_id: String) -> Dictionary:
	var tx := open(svc, plat, account, product_id)
	return svc.handle_notice(plat.confirm(tx["tx"]))


## Abre a compra; devolve {start, tx}.
static func open(svc: StoreService, plat: SimPlatform, account: String, product_id: String) -> Dictionary:
	var product := svc.ctx.catalog.item(product_id)
	var tx := plat.begin(product_id, int(product.get("price_cents", 0)))
	var start := svc.start_purchase(account, product_id, tx["platform"], tx["transaction_id"])
	return {"start": start, "tx": tx}


## Põe XP de passe direto na conta (dado de teste na pasta própria do teste).
static func give_pass_xp(svc: StoreService, account: String, amount: int, event_id: String) -> Dictionary:
	return svc.passe.add_xp(account, amount, event_id)
