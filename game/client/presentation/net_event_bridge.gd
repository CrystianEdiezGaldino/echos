class_name NetEventBridge
extends Node
## Converte eventos de rede do servidor em sinais do EventBus. Só apresenta o que o servidor
## confirmou: nada aqui concede dano, abre grade ou conclui objetivo. Tipos sem apresentação são ignorados.

const MISSAO_CONCLUIDA := "completed"   # mesmo valor de MissionIds.STATE_COMPLETED no servidor

var local_id := ""


func setup(net: NetClient) -> void:
	net.event_received.connect(on_event)


func set_local_id(player_id: String) -> void:
	local_id = player_id


func on_event(kind: String, data: Dictionary) -> void:
	match kind:
		"echo_state":
			EventBus.echo_state_changed.emit(local_id, int(data.get("charges", 0)),
				float(data.get("history_seconds", 0.0)), bool(data.get("safe_point", false)))
		"echo_result":
			EventBus.echo_result.emit(local_id, str(data.get("result", "")))
		"echo_spawned":
			EventBus.echo_spawned.emit(str(data.get("echo_id", "")), str(data.get("owner_id", "")),
				data.get("path", PackedVector3Array()), float(data.get("start_time", 0.0)))
		"echo_removed":
			EventBus.echo_removed.emit(str(data.get("echo_id", "")))
		"plate_contact_changed":
			EventBus.plate_contact_changed.emit(str(data.get("plate_id", "")), bool(data.get("active", false)))
		"gate_state_changed":
			EventBus.gate_state_changed.emit(str(data.get("gate_id", "")), bool(data.get("open", false)),
				bool(data.get("locked", false)))
		"farol_estado":
			EventBus.farol_estado.emit(int(data.get("valor",0)))
		"room_changed":
			EventBus.room_changed.emit(str(data.get("room_id", "")))
		"danger_warning":
			EventBus.danger_warning.emit(str(data.get("warning_id", "")), str(data.get("kind", "")),
				data.get("area", {}), float(data.get("duration", 0.0)))
		"danger_cleared":
			EventBus.danger_cleared.emit(str(data.get("warning_id", "")))
		"combat_alert":
			EventBus.combat_alert.emit(bool(data.get("active", false)))
		"player_damaged":
			EventBus.player_damaged.emit(str(data.get("player_id", "")), int(data.get("amount", 0)),
				str(data.get("source_id", "")))
		"player_downed":
			EventBus.player_downed.emit(str(data.get("player_id", "")), float(data.get("seconds_left", 0.0)))
		"player_revived":
			EventBus.player_revived.emit(str(data.get("player_id", "")))
		"training_dummy":
			EventBus.training_dummy_changed.emit(str(data.get("dummy_id", "")), data.get("pos", Vector3.ZERO),
				int(data.get("hp", 0)), int(data.get("hp_max", 0)))
		"mission_state_changed":
			var mission_id := str(data.get("mission_id", ""))
			var state := str(data.get("state", ""))
			EventBus.mission_state_changed.emit(mission_id, state)
			if state == MISSAO_CONCLUIDA and GameConst.ISLAND_BY_MISSION.has(mission_id) \
					and not IslandCompletion.claimed(GameConst.ISLAND_BY_MISSION[mission_id]):
				EventBus.island_completed.emit(GameConst.ISLAND_BY_MISSION[mission_id])
		"mission_context":
			EventBus.mission_context_changed.emit(data.get("context", {}))
		"reward_summary":
			EventBus.reward_summary.emit(data)
		"item_collected":
			EventBus.item_collected.emit(str(data.get("item_id", "")), str(data.get("character_id", "")),
				str(data.get("run_id", "")))
		"ability_used":
			EventBus.ability_used.emit(str(data.get("caster_id", "")), str(data.get("ability_id", "")),
				data.get("origin", Vector3.ZERO), data.get("direction", Vector3.ZERO))
		"ability_impact":
			EventBus.ability_impact.emit(str(data.get("ability_id", "")), data.get("pos", Vector3.ZERO),
				data.get("direction", Vector3.ZERO))
		"altar_state_changed":
			EventBus.altar_state_changed.emit(str(data.get("altar_id", "")), bool(data.get("lit", false)))
		"bell_state_changed":
			EventBus.bell_state_changed.emit(str(data.get("bell_id", "")), bool(data.get("enabled", false)),
				bool(data.get("rung", false)))
		"subtitle":
			EventBus.subtitle.emit(str(data.get("text", "")), data.get("direction", Vector3.ZERO),
				float(data.get("duration", 0.0)))
		"combat_result":
			EventBus.combat_result.emit(str(data.get("result", "")), str(data.get("target_id", "")),
				str(data.get("source_id", "")))
		"combat_status":
			EventBus.combat_status.emit(str(data.get("target_id", "")), str(data.get("status", "")),
				float(data.get("seconds", 0.0)))
		"boss_state_changed":
			EventBus.boss_state_changed.emit(str(data.get("boss_id", "")), str(data.get("display_name", "")),
				int(data.get("hp", 0)), int(data.get("hp_max", 0)), int(data.get("phase", 0)))
		"boss_moved":
			EventBus.boss_moved.emit(str(data.get("boss_id", "")), data.get("pos", Vector3.ZERO),
				data.get("facing", Vector3.ZERO), str(data.get("state", "")))
		"cervo_liberated":
			EventBus.cervo_liberated.emit(str(data.get("boss_id", "")), str(data.get("antlers", "")),
				bool(data.get("head_lowered", false)))
		"boss_calmed":
			EventBus.boss_calmed.emit(str(data.get("boss_id", "")))
		"objective_changed":
			EventBus.objective_changed.emit(str(data.get("text", "")))
		"room_retry":
			EventBus.arena_retry.emit(bool(data.get("clock_continues", false)))
		"arena_defeat":
			EventBus.arena_defeated.emit(str(data.get("reason", "")))
		"character_affinity":
			EventBus.character_affinity_changed.emit(str(data.get("character_id", "")), str(data.get("affinity", "")))
		# --- Integração do Ato I: relógio, céu e história ---
		"expedition_timer_changed":
			EventBus.expedition_timer_changed.emit(float(data.get("seconds_left", 0.0)))
		"expedition_timer_warning":
			EventBus.expedition_timer_warning.emit(float(data.get("seconds_left", 0.0)))
		"expedition_expired":
			EventBus.expedition_expired.emit()
		"sky_state_requested":
			EventBus.sky_state_requested.emit(int(data.get("state", 0)), float(data.get("seconds", 0.0)))
		"narration_requested":
			EventBus.narration_requested.emit(str(data.get("topic_id", "")))
		"prologue_requested":
			EventBus.prologue_requested.emit()
		"chapter_started":
			EventBus.chapter_started.emit(int(data.get("number", 0)), str(data.get("title", "")))
		"dialogue_topic_requested":
			EventBus.dialogue_topic_requested.emit(str(data.get("npc_id", "")), str(data.get("topic_id", "")))
		_:
			pass
