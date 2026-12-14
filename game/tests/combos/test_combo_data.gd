extends TestCase
## Dados dos combos por afinidade (shared/data/combos/*.json): forma de cada golpe, nomes de clipe do
## contrato com o Tripo, variações (aéreo, dash, contra) e equilíbrio de dano por segundo.

const AFFINITIES: Array[String] = ["vendaval", "mare", "brasa"]
const SHAPES: Array[String] = ["cone", "line", "circle"]
const DPS_TARGET := 2.4          # dano por segundo nominal (coeficiente por poder, por segundo de ciclo)
const DPS_MAX_SPREAD := 1.10     # maior / menor dos três: no máximo 10% de diferença


func _chain_clips(aff: String) -> Array[String]:
	var out: Array[String] = []
	for move in ComboSet.load_affinity(aff).chain:
		out.append(move.clip)
	return out


func test_three_affinities_load_with_their_own_chain_size() -> void:
	var sizes := {"vendaval": 4, "mare": 3, "brasa": 4}
	for aff in AFFINITIES:
		var set := ComboSet.load_affinity(aff)
		check(set != null, "%s carrega" % aff)
		if set == null:
			continue
		check_eq(set.chain.size(), int(sizes[aff]), "%s tem %d golpes" % [aff, sizes[aff]])
		check_eq(set.affinity, aff, "%s: afinidade no arquivo" % aff)


func test_unknown_affinity_has_no_combo() -> void:
	check(ComboSet.load_affinity("nenhuma") == null, "afinidade desconhecida não tem combo")
	check(ComboSet.load_affinity("") == null, "afinidade vazia não tem combo")


func test_clip_names_follow_the_contract() -> void:
	check_eq(_chain_clips("vendaval"), ["vendaval_golpe_1", "vendaval_golpe_2", "vendaval_golpe_3", "vendaval_golpe_4"], "vendaval")
	check_eq(_chain_clips("mare"), ["mare_golpe_1", "mare_golpe_2", "mare_golpe_3"], "maré usa só até o 3º")
	check_eq(_chain_clips("brasa"), ["brasa_golpe_1", "brasa_golpe_2", "brasa_golpe_3", "brasa_golpe_4"], "brasa")
	for aff in AFFINITIES:
		var set := ComboSet.load_affinity(aff)
		check_eq(set.air.clip, aff + "_aereo", "%s: clipe aéreo" % aff)
		check_eq(set.dash.clip, aff + "_dash_golpe", "%s: clipe de dash" % aff)
		check_eq(set.counter.clip, aff + "_contra", "%s: clipe de contra-golpe" % aff)


func test_every_move_has_valid_fields() -> void:
	for aff in AFFINITIES:
		var set := ComboSet.load_affinity(aff)
		var moves: Array[ComboMove] = set.chain.duplicate()
		moves.append_array([set.air, set.dash, set.counter])
		for move in moves:
			var where := "%s %s" % [aff, move.clip]
			check(move.time > 0.0, "%s: tempo positivo" % where)
			check(move.coef > 0.0, "%s: coeficiente positivo" % where)
			check(move.hitstop > 0.0, "%s: pausa no impacto" % where)
			check(move.shape in SHAPES, "%s: forma conhecida" % where)
			if move.shape == "circle":
				check(move.radius_m > 0.0, "%s: raio do círculo" % where)
			else:
				check(move.range_m > 0.0, "%s: alcance" % where)
			if move.shape == "cone":
				check(move.arc_deg > 0.0, "%s: arco do cone" % where)
			if move.shape == "line":
				check(move.width_m > 0.0, "%s: largura da linha" % where)


func test_parse_rejects_broken_moves() -> void:
	var good := {"clip": "x_golpe_1", "time": 0.3, "coef": 1.0, "shape": "cone", "range": 2.0, "arc": 90, "hitstop": 0.05}
	check_eq(ComboMove.parse(good)["error"], "", "golpe válido passa")
	var no_clip := good.duplicate()
	no_clip.erase("clip")
	check(str(ComboMove.parse(no_clip)["error"]) != "", "sem clipe é erro")
	var zero_time := good.duplicate()
	zero_time["time"] = 0.0
	check(str(ComboMove.parse(zero_time)["error"]) != "", "tempo zero é erro")
	var bad_shape := good.duplicate()
	bad_shape["shape"] = "espiral"
	check(str(ComboMove.parse(bad_shape)["error"]) != "", "forma desconhecida é erro")
	var no_arc := good.duplicate()
	no_arc.erase("arc")
	check(str(ComboMove.parse(no_arc)["error"]) != "", "cone sem arco é erro")


func _dps(aff: String) -> float:
	var set := ComboSet.load_affinity(aff)
	var damage := 0.0
	var cycle := 0.0
	var marks := false
	for move in set.chain:
		damage += move.coef
		cycle += move.time
		marks = marks or move.mark_s > 0.0
	if marks:
		damage += set.mark_explode_coef   # a marca estoura no próximo golpe do mesmo ciclo
	return damage / cycle


func test_damage_per_second_is_balanced_within_ten_percent() -> void:
	var dps := {}
	for aff in AFFINITIES:
		dps[aff] = _dps(aff)
	var lowest := 1000.0
	var highest := 0.0
	for aff in AFFINITIES:
		lowest = minf(lowest, float(dps[aff]))
		highest = maxf(highest, float(dps[aff]))
		check_near(float(dps[aff]), DPS_TARGET, 0.02, "%s perto do alvo" % aff)
	check(highest / lowest <= DPS_MAX_SPREAD, "dps dos três a no máximo 10%% (vendaval %.3f, maré %.3f, brasa %.3f)" % [dps["vendaval"], dps["mare"], dps["brasa"]])


func test_each_affinity_has_its_own_variation_clips() -> void:
	var names := {}
	for aff in AFFINITIES:
		var set := ComboSet.load_affinity(aff)
		for clip in [set.air.clip, set.dash.clip, set.counter.clip]:
			check(not names.has(clip), "clipe %s é próprio da afinidade" % clip)
			names[clip] = true


func test_rules_are_per_affinity_and_positive() -> void:
	for aff in AFFINITIES:
		var set := ComboSet.load_affinity(aff)
		check(set.counter_window > 0.0, "%s: janela do contra-golpe" % aff)
		check(set.dash_follow_window > 0.0, "%s: janela do dash" % aff)
		check(set.technique_lock_cut > 0.0 and set.technique_lock_cut < 0.4, "%s: corte da recarga pequeno" % aff)
		check(set.technique_bonus > 0.0 and set.technique_bonus <= 0.2, "%s: bônus de técnica pequeno" % aff)
	check(ComboSet.load_affinity("brasa").mark_explode_coef > 0.0, "brasa tem estouro de marca")
	check_eq(ComboSet.load_affinity("vendaval").mark_explode_coef, 0.0, "vendaval não tem marca")
