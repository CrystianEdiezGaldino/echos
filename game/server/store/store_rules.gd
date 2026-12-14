class_name StoreRules
extends RefCounted
## Constantes e funções puras da Loja e do Passe (ambiente simulado, sem cobrança real).
## Os dados (catálogo, preços, prêmios) vêm de res://shared/data/store/catalog.json.

# --- Coleções (todas no mesmo repositório de persistência, com nomes próprios) ---
const COL_PURCHASE := "store_purchase"        # chave plataforma|transaction_id; estado muda por atualização
const COL_ENTITLEMENT := "store_entitlement"  # licença; só inserção
const COL_REVOCATION := "store_revocation"    # estorno = novo registro que revoga a licença; só inserção
const COL_RECEIPT := "store_receipt"          # recibo; só inserção
const COL_EVENT := "store_event"              # histórico; só inserção
const COL_EQUIPPED := "store_equipped"        # conta -> {espaço: item} (visual escolhido)
const COL_ARCHIVE := "store_season_archive"   # histórico de temporada encerrada; só inserção

# --- Estados da compra ---
const STATE_VERIFYING := "verifying"   # "Verificando pagamento"
const STATE_DELIVERED := "delivered"
const STATE_CANCELLED := "cancelled"
const STATE_REFUNDED := "refunded"

const KEY_SEPARATOR := "|"
const PASS_PRODUCT_ID := "passe_estacao"
const TRACK_FREE := "free"
const TRACK_PREMIUM := "premium"

## Nenhum item da loja pode declarar efeito em nada disto (paridade de jogo).
const FORBIDDEN_EFFECT_KEYS: Array[String] = [
	"dano", "damage", "poder", "defesa", "hp", "hp_max", "mana", "mana_max", "vigor", "vigor_max",
	"colisao", "collision", "mobilidade", "mobility", "speed", "velocidade", "recarga", "cooldown",
	"inventario", "inventory", "acesso", "access", "stats", "bonus",
]

## Texto de aviso mostrado quando o visual volta ao padrão após estorno.
const REVERT_NOTICE := "O visual volta ao padrão."


static func purchase_key(platform: String, transaction_id: String) -> String:
	return platform + KEY_SEPARATOR + transaction_id


static func valid_token(value: String) -> bool:
	return value != "" and not value.contains(KEY_SEPARATOR)


## "R$ 24,90"
static func format_brl(cents: int) -> String:
	return "R$ %d,%02d" % [cents / 100, cents % 100]


## Data e hora no horário local: unix UTC + deslocamento do fuso (minutos).
static func format_local(unix_utc: int, bias_minutes: int) -> String:
	var local := Time.get_datetime_dict_from_unix_time(unix_utc + bias_minutes * 60)
	return "%02d/%02d/%04d %02d:%02d" % [local["day"], local["month"], local["year"], local["hour"], local["minute"]]


static func system_bias_minutes() -> int:
	return int(Time.get_time_zone_from_system().get("bias", 0))
