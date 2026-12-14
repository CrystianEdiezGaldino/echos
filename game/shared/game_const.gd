class_name GameConst
extends RefCounted
## Números de referência dos docs (04-Combate, 11-Arquitetura, Producao/*).
## Valores de combate, câmera e duração são hipóteses de teste: mudar aqui, nunca espalhar literais.

# --- Simulação e rede (11-Arquitetura) ---
const SIM_RATE := 30            # passos por segundo no servidor
const SIM_DT := 1.0 / SIM_RATE
const STATE_RATE := 15          # envios de estado por segundo
const DEFAULT_PORT := 24680
const PROTOCOL_VERSION := "0.1.0"
const MAX_PLAYERS := 4

# --- Jogador (04-Combate) ---
const PLAYER_HEIGHT := 1.75
const MOVE_SPEED := 5.5         # m/s
const BASE_HP := 300.0
const BASE_POWER := 50.0
const BASE_MANA := 100.0
const BASE_STAMINA := 100.0
const MANA_REGEN := 6.0         # /s
const STAMINA_REGEN := 18.0     # /s após repouso
const STAMINA_REGEN_DELAY := 1.0
const DODGE_DISTANCE := 4.0
const DODGE_TIME := 0.3
const DODGE_IFRAMES := 0.18
const DODGE_COST := 30.0
const BASIC_CHAIN := [0.8, 0.9, 1.3]
const BASIC_INTERVAL := 0.4
const GUARD_ARC_DEG := 120.0
const GUARD_REDUCTION := 0.6
const GUARD_COST_PER_SEC := 20.0
const DOWNED_TIME := 20.0
const REVIVE_TIME := 3.0
const REVIVE_HP_FRACTION := 0.4

# --- Eco (04-Combate, Ecos) ---
const ECHO_BUFFER_STEPS := 120  # 4 s a 30 Hz
const ECHO_SECONDS := 4.0
const ECHO_MIN_REMAINING := 1.0
const ECHO_CHARGES := 2

# --- Sala de prova (Expedicoes, Servidor) ---
const PROOF_ROOM_SIZE := Vector2(24.0, 16.0)
const PLATE_SIZE := 2.0
const GATE_DISTANCE := 12.0
const MAX_PLATE_TO_LOCK := 14.0

# --- Expedição ---
const EXPEDITION_TIME := 12.0 * 60.0
const TIMER_WARNINGS := [300.0, 120.0, 30.0]
const BELL_INTERACT_TIME := 2.0
const EXPEDITION_FALL_PENALTY := 0.10

# --- Cores de leitura (Interface, VFX) ---
const COLOR_ECHO := Color("#54E5EE")
const COLOR_TIME := Color("#FFC85C")
const COLOR_DANGER := Color("#FF694D")
const COLOR_CORRUPTION := Color("#673E83")


## Dano final arredondado = poder × coeficiente × 100 / (100 + defesa). Defesa mínima zero.
static func damage(power: float, coefficient: float, defense: float) -> int:
	var d := maxf(defense, 0.0)
	return int(round(power * coefficient * 100.0 / (100.0 + d)))


# --- Expedições ---
const OBJECTIVE_EPSILON := 0.000001   # tolerância de ponto flutuante nos limites de tempo
const GATE_HALF_WIDTH := 8.0          # meia largura da grade (sala de 16 m)
const CHANNEL_ROTATE_TIME := 1.5      # segundos segurando E, igual para qualquer escola (T13)
const ALTAR_COUNT := 3
const COLOR_GATE_CLOSED := Color("#7A6A5A")
const COLOR_GATE_OPEN := Color("#8FD6A0")

# --- Núcleo ---
const CAPSULE_RADIUS := 0.35            # cápsula de colisão, separada da roupa e do cabelo
const COMMAND_WINDOW := 10              # comandos não confirmados reenviados em cada pacote
const INTERP_DELAY := 0.1               # s de atraso da interpolação dos aliados
const INTERACT_DEFAULT_RADIUS := 2.0    # m, alcance padrão do E
const INTERACT_REACH_TOLERANCE := 0.25  # m de folga do servidor sobre o raio
const SPAWN_SPACING := 2.0              # m entre pontos de entrada na sala de prova
const MAX_SIM_STEPS_PER_FRAME := 5      # teto de passos por quadro no servidor
const ANIM_IDLE_SPEED := 0.2            # m/s abaixo disso: Idle
const ANIM_RUN_FROM_SPEED := 3.5        # m/s acima disso: Run
const ANIM_WALK_REF_SPEED := 2.5        # m/s em que o clipe Walk roda à velocidade nominal (hipótese)
const ANIM_RUN_REF_SPEED := 5.5         # m/s em que o clipe Run roda à velocidade nominal (hipótese)
const ANIM_BLEND := 0.2                 # s de transição entre clipes
const TOP_CAMERA_PITCH_DEG := 55.0      # câmera provisória do main, até a frente Câmera entrar
const TOP_CAMERA_DISTANCE := 16.0

# --- Render ---
const RENDER_FX_LIFT := 0.04            # m: marcações de sinal ficam acima do piso para não brigar com a profundidade
const RENDER_DANGER_FILL_TIME := 1.2    # s para a faixa/anel de perigo encher (uniform progress 0..1)
const RENDER_DANGER_GRACE := 1.0        # s além da duração do aviso antes de remover um aviso sem danger_cleared
const RENDER_FLASH_LIMIT := 0.86        # teto de brilho (0..1) do pós-processo com reduce_flashes
const RENDER_STRIP_WIDTH := 3.0         # m, faixa padrão do Cervo (Producao/Arte/VFX)
const RENDER_STRIP_LENGTH := 12.0
const COLOR_PAPER := Color("#F4ECDC")   # papel quente (07-Arte)
const COLOR_SEPIA := Color("#5B4636")   # traço sépia (07-Arte)

# --- Integração ---
const GATE_BARRIER_THICKNESS := 0.3     # m, espessura do bloqueio que a grade fechada põe no servidor
const ECHO_STATE_SNAP := 0.5            # s, arredondamento do histórico enviado ao dono (evita envio a cada passo)
const ECHO_SILHOUETTE_ALPHA := 0.45     # opacidade provisória da silhueta do eco (até o Render entrar)
const DEMO_HOLD_SECONDS := 4.0          # s parado na placa na demonstração --demo-echo
const PROOF_ROOM_ID := "proof_room"
const PROOF_PLATE_ID := "proof_room/plate"
const PROOF_GATE_ID := "proof_room/gate"
# --- Integração do Ato I na sala de prova (até o farol e o cais terem sala própria) ---
const PROOF_MUTE_BELL_ID := "proof_room/mute_bell"        # sino mudo do prólogo (M00, tocar o sino)
const PROOF_MUTE_BELL_POS := Vector3(2.0, 0.0, -6.0)   # lado da entrada: a grade (x 6) fica fechada no começo
const PROOF_LIGHT_ID := "proof_room/farol_lente"          # lente do farol (M06, acender)
const PROOF_LIGHT_POS := Vector3(-10.0, 0.0, 3.0)
const LIGHT_HOLD_SECONDS := 1.5                           # s segurando E para acender a lente
const ANIL_ID := "npc_anil"                               # Anil no farol (M06, conversa)
const ANIL_POS := Vector3(-8.5, 0.0, 6.0)
const ANIL_NPC := "anil"
const IARA_NPC := "iara"

# --- Multiplayer ---
const RESERVE_SECONDS := 90.0           # s de vaga reservada para quem cai da conexão (tempo de simulação)
const RESUME_TOKEN_BYTES := 16          # bytes do token de retomada entregue no welcome
const LOCAL_GROUP_MAX := 4              # participantes do grupo local
const LOCAL_GROUP_OFFER_SECONDS := 45.0 # s de espera antes de oferecer iniciar com os presentes
const LOCAL_GROUP_CONFIRM_SECONDS := 20.0 # s da confirmação antes de consumir a entrada
const TRAINING_ROOM_ID := "training_room"
const TRAINING_BOUNDS := Rect2(16.0, -8.0, 16.0, 16.0)
const TRAINING_DUMMY_POS := Vector3(26.0, 0.0, 0.0)
const TRAINING_WAVE_CENTER := Vector3(22.0, 0.0, 0.0)
const TRAINING_WAVE_RESTART := 3.0      # s entre o fim de uma onda e a próxima
const TRAINING_DOOR_IN := Vector3(11.0, 0.0, 0.0)    # porta na sala de prova
const TRAINING_DOOR_OUT := Vector3(17.0, 0.0, 0.0)   # porta de volta, no treino
const TRAINING_SPAWN := Vector3(19.0, 0.0, 0.0)
const PROOF_SPAWN_BACK := Vector3(9.0, 0.0, 0.0)
const IARA_POS := Vector3(-3.0, 0.0, -4.5)
const TALK_RANGE := 4.0                 # m; conversa concluída só conta perto da Iara
const COMMAND_BATCH_MAX := 30             # comandos não confirmados enviados por pacote (cobre RTT de ~1 s a 30 Hz)
const CHAT_MAX_LENGTH := 120              # caracteres por mensagem de chat
const CHAT_REPEAT_LIMIT := 2              # mensagens iguais permitidas dentro da janela de repetição
const CHAT_REPEAT_WINDOW := 10.0          # s da janela de repetição (tempo de simulação)
const PING_COOLDOWN := 3.0                # s entre dois pings do mesmo tipo do mesmo jogador
const SILENCE_SECONDS := 60.0             # s de silêncio aplicado pelo líder

# --- Templo ---
const TEMPLE_ROOM_ID := "temple_room"
const TEMPLE_BOUNDS := Rect2(-12.0, -24.0, 24.0, 16.0)     # x -12..12, z -24..-8 (ao norte da sala de prova)
const TEMPLE_DOOR_IN := Vector3(-9.0, 0.0, -6.5)           # porta na sala de prova
const TEMPLE_DOOR_OUT := Vector3(-9.0, 0.0, -9.0)          # porta de volta, no templo
const TEMPLE_SPAWN := Vector3(-9.0, 0.0, -12.0)            # entrada no templo
const TEMPLE_PROOF_RETURN := Vector3(-9.0, 0.0, -6.0)      # volta à sala de prova
const TEMPLE_ALTAR_IDS: Array = ["temple_altar_1", "temple_altar_2", "temple_altar_3"]
const TEMPLE_ALTAR_POS: Array = [Vector3(-8.0, 0.0, -19.0), Vector3(0.0, 0.0, -20.5), Vector3(8.0, 0.0, -19.0)]
const TEMPLE_BELL_ID := "temple_bell"
const TEMPLE_BELL_POS := Vector3(0.0, 0.0, -12.5)
const TEMPLE_DOOR_IN_ID := "temple_door_in"
const TEMPLE_DOOR_OUT_ID := "temple_door_out"
const TEMPLE_BELL_LOCKED_TEXT := "Sino trancado: o Cervo ainda não foi libertado."
const TEMPLE_ALTAR_WAIT_TEXT := "O altar só acende depois de iniciar a expedição."
const TEMPLE_NOTICE_SECONDS := 3.0         # s de legenda para avisos do templo

# --- Capítulo ---
const CERVO_ROOM_ID := "cervo_room"
const CERVO_BOUNDS := Rect2(-8.0, 8.0, 16.0, 32.0)          # x -8..8, z 8..40 (ponte e arena, ao sul da sala de prova)
const CERVO_BRIDGE_HALF_WIDTH := 2.0                         # m, meia largura da ponte (x -2..2)
const CERVO_BRIDGE_FAR_Z := 16.0                             # linha de chegada: cruzar é passar desta linha
const CERVO_DOOR_IN_ID := "cervo_door_in"
const CERVO_DOOR_OUT_ID := "cervo_door_out"
const CERVO_DOOR_IN := Vector3(0.0, 0.0, 6.5)                # porta na sala de prova
const CERVO_DOOR_OUT := Vector3(0.0, 0.0, 9.0)               # porta de volta, na ponte
const CERVO_SPAWN := Vector3(0.0, 0.0, 10.5)                 # entrada na ponte (e reinício de sala)
const CERVO_PROOF_RETURN := Vector3(0.0, 0.0, 5.5)           # volta à sala de prova
const CERVO_BOSS_START := Vector3(0.0, 0.0, 30.0)            # onde o Cervo aguarda na arena
const CERVO_PLATE_POS := Vector3(-5.0, 0.0, 24.0)            # placa lateral da arena (eco ou pessoa interrompe o anel)
const CERVO_POSITION_SNAP := 0.1                             # s entre envios da posição do Cervo
const BELL_LATE_TEXT := "O tempo acabou antes do toque. O sino fica mudo."
const BELL_NOT_STARTED_TEXT := "O sino só responde depois de iniciar a expedição."

# --- Missões e NPCs (Ato I da campanha, 14-Roteiro) ---
const CAMPAIGN_CLOCK_SECONDS := 10.0 * 60.0     # relógio do eclipse: começa ao sair do templo
const SETTING_CALM_CLOCK := "relogio_calmo"     # chave de Acessibilidade: true = sem relógio e sem fim
const CALM_CLOCK_DEFAULT := false

# --- Ilhas (blocagem e portões) ---
const ISLAND_PORTO := "porto"            # cais: M02 · Treino do cais (ato I, capítulo 1)
const ISLAND_TEMPLO := "templo"          # M03 · Templo das Marés (capítulo 2)
const ISLAND_ARENA := "arena"            # M04 · A ponte e o Cervo (capítulo 3)
const ISLAND_SINO := "sino"              # M05 · O primeiro sino (capítulo 4)
const ISLAND_FAROL := "farol"            # M06 · A luz do farol (capítulo 5)
const ISLAND_IDS: Array = [ISLAND_PORTO, ISLAND_TEMPLO, ISLAND_ARENA, ISLAND_SINO, ISLAND_FAROL]
# --- Integração do Ato I: missão que conclui cada ilha (servidor abre a barreira; cliente emite island_completed) ---
const ISLAND_BY_MISSION := {"M02": ISLAND_PORTO, "M03": ISLAND_TEMPLO, "M04": ISLAND_ARENA, "M05": ISLAND_SINO, "M06": ISLAND_FAROL}

# --- Movimento (pulo, dash, rolamento e sensação do básico; 04-Combate, "Movimento de combate") ---
const JUMP_HEIGHT := 1.0                 # m, altura máxima do pulo (servidor e previsão)
const JUMP_GRAVITY := 26.0               # m/s² do pulo: ~0,55 s no ar
const GROUND_HAZARD_CLEARANCE := 0.3     # m: acima disso o pulo passa por cima de perigos rasteiros
const DASH_DISTANCE := 3.5               # m, arrancada curta (rolamento: DODGE_DISTANCE)
const DASH_TIME := 0.2                   # s (6 passos de 1/30 s): 17,5 m/s, mais rápido que o rolamento
const DASH_CHARGES := 2                  # cargas do dash; sem vigor e sem invulnerabilidade
const DASH_RECHARGE := 1.6               # s por carga, uma de cada vez
const BASIC_SWING_TIME := 0.28           # s de golpe visível; anda mais devagar nesse tempo
const BASIC_SWING_MOVE_FACTOR := 0.35    # fração da velocidade de andar durante o golpe
const BASIC_LUNGE := [0.3, 0.3, 0.6]     # m de passo à frente em cada golpe da corrente (o 3º avança mais)
const BASIC_LUNGE_TIME := 0.1            # s do passo à frente (3 passos)
const HITSTOP_TIME := 0.06               # s de pausa no impacto (golpes 1 e 2), só na apresentação
const HITSTOP_FINISH_TIME := 0.1         # s de pausa no impacto do 3º golpe
const HIT_SHAKE := 0.2                   # trauma de câmera por acerto (vezes Settings camera_shake; 0 = sem tremor)
const HIT_SHAKE_FINISH := 0.3            # trauma do 3º golpe
const DOUBLE_TAP_WINDOW := 0.25          # s entre dois toques na mesma direção para o dash
const ACTION_BUFFER_TICKS := 4           # passos que pulo, dash ou rolamento apertado cedo espera
const ATTACK_BUFFER_TICKS := 8           # passos que um clique de golpe dado antes do fim da recuperação espera (0,27 s)

# --- Chefes (estudo Kena) ---
const CHEFE_RELEASE_RADIUS := 3.5        # m: alcance do E no gesto final de um chefe calmo (soltar a máscara, limpar a cinza)
const CHEFE_RELEASE_HOLD_TIME := 2.5     # s de E segurado para o gesto final de um chefe calmo
const CERVO_RELEASE_TEXT := "Soltar a máscara"       # objetivo depois de o Cervo acalmar
const GARCA_RELEASE_TEXT := "Limpar a cinza do peito"  # objetivo depois de a Garça acalmar
