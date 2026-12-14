class_name AbilityDef
extends Resource
## Definição de uma técnica (04-Combate, "Doze técnicas do lançamento").
## Só dados: o comportamento vem de AbilitySystem conforme `shape` e os campos de efeito.

## Formas: "cone", "line", "projectile", "circle", "aura", "dash", "mark".
@export var id: String = ""
@export var display_name: String = ""
@export var affinity: String = ""  # "mare", "brasa", "vendaval"
@export var shape: String = ""
@export var description: String = ""

@export_group("Custo")
@export var mana_cost: float = 0.0
@export var cooldown: float = 0.0

@export_group("Geometria")
@export var range_m: float = 0.0       # alcance (cone/linha/projétil/avanço/ponto de lançamento)
@export var radius_m: float = 0.0      # raio (círculo, aura, fogo do rastro)
@export var arc_deg: float = 90.0      # abertura total do cone
@export var width_m: float = 1.2       # largura de linha/projétil

@export_group("Dano")
@export var coefficient: float = 0.0
@export var waves: int = 1             # número de ondas (Monção = 3)
@export var wave_interval: float = 0.5
@export var delay: float = 0.0         # atraso até o impacto (Fornalha, Estopim)

@export_group("Efeitos")
@export var wet_seconds: float = 0.0
@export var pull_m: float = 0.0        # puxa pequenos (Corrente, Vórtice)
@export var heal_coef_per_sec: float = 0.0
@export var shield_coef: float = 0.0
@export var duration: float = 0.0      # zona de cura, escudo, fogo
@export var tick_interval: float = 1.0
@export var ground_fire_coef: float = 0.0  # fogo deixado no caminho (Rastro)
@export var empower_next: float = 0.0      # bônus da próxima técnica (Salto)
@export var empower_window: float = 0.0
@export var implemented: bool = true
