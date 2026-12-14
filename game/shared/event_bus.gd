extends Node
## EventBus (autoload) — eventos de APRESENTAÇÃO no cliente.
## Quem emite: a camada de rede do cliente, ao receber confirmação do servidor
## (ou o modo solo local, que roda o mesmo servidor no mesmo processo).
## Quem escuta: HUD, câmera, áudio, VFX, diálogo. Nada aqui decide regra de jogo.
##
## Regra de convivência: cada feature só ACRESCENTA sinais no próprio bloco no fim
## do arquivo (# --- <Feature> ---), em uma única edição, sem tocar nas linhas dos outros.
## IDs são String. Posições são Vector3 no mundo (Y para cima, 1 unidade = 1 m).

# --- Jogador ---
signal local_player_ready(player_id: String, node: Node3D)
signal player_stats_changed(player_id: String, stats: Dictionary)  # hp, hp_max, mana, mana_max, stamina, stamina_max
signal player_damaged(player_id: String, amount: int, source_id: String)
signal player_downed(player_id: String, seconds_left: float)
signal player_revived(player_id: String)
signal interact_target_changed(target_id: String, action_label: String, target_name: String)  # target_id "" = nenhum
signal interact_progress(target_id: String, progress: float)  # 0..1, -1 = cancelado

# --- Eco e sala ---
signal echo_state_changed(player_id: String, charges: int, history_seconds: float, safe_point: bool)
signal echo_result(player_id: String, result: String)  # "confirmed", "no_history", "blocked", "no_charges", "already_active"
signal echo_spawned(echo_id: String, owner_id: String, path: PackedVector3Array, start_time: float)
signal echo_removed(echo_id: String)
signal plate_contact_changed(plate_id: String, active: bool)
signal gate_state_changed(gate_id: String, open: bool, locked: bool)
signal farol_estado(valor: int)
signal room_changed(room_id: String)

# --- Perigo e combate ---
signal combat_alert(active: bool)  # inimigo em alerta / perigo / dano -> câmera volta à vista de cima
signal danger_warning(warning_id: String, kind: String, area: Dictionary, duration: float)  # area: {shape:"rect"/"cone"/"ring", ...}
signal danger_cleared(warning_id: String)
signal boss_state_changed(boss_id: String, display_name: String, hp: int, hp_max: int, phase: int)
signal ability_cooldowns_changed(player_id: String, cooldowns: Dictionary)  # slot -> segundos restantes

# --- Objetivo, tempo e missão ---
signal objective_changed(text: String)
signal expedition_timer_changed(seconds_left: float)
signal expedition_timer_warning(seconds_left: float)
signal mission_state_changed(mission_id: String, state: String)
signal reward_summary(summary: Dictionary)

# --- Câmera ---
signal camera_mode_changed(mode: String)  # "top", "stroll", "scene", "fixed"

# --- Diálogo e áudio ---
signal dialogue_started(npc_id: String)
signal dialogue_line(speaker: String, text: String)
signal dialogue_ended(npc_id: String)
signal subtitle(text: String, direction: Vector3, duration: float)  # direction Vector3.ZERO = sem direção
signal music_state_requested(area: String, intensity: String)  # area: port/temple/boss; intensity: explore/alert/combat

# --- Expedições ---
signal altar_state_changed(altar_id: String, lit: bool)  # acende só na confirmação do servidor
signal channel_state_changed(channel_id: String, rotated: bool)
signal bell_state_changed(bell_id: String, enabled: bool, rung: bool)  # enabled = Cervo libertado (marcador dourado)

# --- Áudio ---
signal memory_whistle(whistle_id: String, direction: Vector3)  # assobio da memória (resgate de Nilo); direction ZERO = sem direção; whistle_id repetido é ignorado

# --- Loja ---
signal purchase_state_changed(purchase_key: String, state: String)  # "verifying", "delivered", "cancelled", "refunded"
signal entitlement_changed(account_id: String, item_id: String, active: bool)  # licença entregue ou revogada
signal equipped_visual_changed(account_id: String, slot: String, item_id: String)  # item_id "" = visual padrão

# --- Integração ---
signal ability_used(caster_id: String, ability_id: String, origin: Vector3, direction: Vector3)
signal ability_impact(ability_id: String, pos: Vector3, direction: Vector3)
signal combat_result(result: String, target_id: String, source_id: String)
signal combat_status(target_id: String, status: String, seconds: float)
signal training_dummy_changed(dummy_id: String, pos: Vector3, hp: int, hp_max: int)
signal mission_context_changed(context: Dictionary)
signal item_collected(item_id: String, character_id: String, run_id: String)

# --- Diálogo ---
signal dialogue_line_meta(meta: Dictionary)  # logo antes de dialogue_line: speaker_id, speaker_kind ("npc"|"mob"), expression, portrait, choices
signal dialogue_choice_picked(index: int)  # caixa → roteiro: índice entre as escolhas visíveis da fala atual

# --- Capítulo ---
signal boss_moved(boss_id: String, pos: Vector3, facing: Vector3, state: String)  # posição do Cervo na arena (servidor)
signal cervo_liberated(boss_id: String, antlers: String, head_lowered: bool)  # zero PV: galhadas azuis, cabeça baixa
signal arena_retry(clock_continues: bool)  # segunda chance: sala e Cervo recomeçam, relógio segue
signal arena_defeated(reason: String)  # derrota de vez: volta à sala de prova
signal character_affinity_changed(character_id: String, affinity: String)  # afinidade do personagem do jogador (ao entrar)

# --- Narração ---
signal narration_requested(topic_id: String)  # toca um tópico de anil.json como legenda de narrador (sem caixa)
signal chapter_card_requested(number: int, title: String)  # cartão "Capítulo N · Título" sobre papel (fade)
signal prologue_requested()  # sequência do prólogo: tela preta, som de mar, narração, aguada, cartão do capítulo 1

# --- Céu ---
signal sky_state_requested(state: int, seconds: float)  # relógio do eclipse: estado 0 a 4 (CeuEstados), transição em segundos; 0 = na hora

# --- Integração do Ato I (relógio, capítulos e diálogo por tópico) ---
signal expedition_expired()  # o relógio do eclipse zerou: volta à ponte, com aguada
signal chapter_started(number: int, title: String)  # abertura do capítulo: cartão e narração "capN_abertura"
signal dialogue_topic_requested(npc_id: String, topic_id: String)  # conversa com um tópico de NPC (ex.: Sálvia, primeiro_toque)

# --- Ilhas (blocagem e portões) ---
signal island_completed(island_id: String)  # ilha concluída (GameConst.ISLAND_IDS): abre o portão da saída; quem emite é a frente de missões

# --- Chefes (estudo Kena) ---
signal boss_calmed(boss_id: String)  # zero PV: o chefe para de atacar; o ponto claro se apaga e soa "Acalmado" com o motivo do sino
