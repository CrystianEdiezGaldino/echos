class_name StoreContext
extends RefCounted
## Estado compartilhado entre a loja e o passe: repositório, catálogo, flag global
## "loja ligada" e relógio (injetável nos testes). Sem referências circulares.

var repo: PersistRepository
var catalog: StoreCatalog
var progression: ProgressionService
var book: EntitlementBook
## Flag global. Desligada: nada é vendido nem entregue, mas licenças e visual já existentes
## continuam sendo lidos normalmente e o jogo segue sem loja.
var enabled: bool
var clock: Callable = func() -> int: return int(Time.get_unix_time_from_system())
## Fuso local em minutos (nulo = lê do sistema). Injetável nos testes.
var bias_minutes: int = -99999


func _init(repository: PersistRepository, store_catalog: StoreCatalog, progression_service: ProgressionService = null) -> void:
	repo = repository
	catalog = store_catalog
	progression = progression_service
	enabled = store_catalog.store_enabled
	book = EntitlementBook.new(repo)


func now() -> int:
	return int(clock.call())


func local_bias() -> int:
	return StoreRules.system_bias_minutes() if bias_minutes == -99999 else bias_minutes
