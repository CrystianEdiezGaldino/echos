class_name DialogueConditions
extends RefCounted
## Avalia condições de fala sobre o contexto da conta enviado pelo servidor
## (MissionTracker.dialogue_context): {missions:{id:estado}, flags:{}, run:{}, level:int}.
## Formas aceitas: {mission, is: String|Array}, {flag}, {run_flag}, {level_min},
## {not: cond}, {all: [cond]}, {any: [cond]}.

static func all_met(conditions: Array, ctx: Dictionary) -> bool:
	for c in conditions:
		if not met(c as Dictionary, ctx):
			return false
	return true


static func met(cond: Dictionary, ctx: Dictionary) -> bool:
	if cond.has("not"):
		return not met(cond["not"] as Dictionary, ctx)
	if cond.has("all"):
		return all_met(cond["all"] as Array, ctx)
	if cond.has("any"):
		for c in cond["any"]:
			if met(c as Dictionary, ctx):
				return true
		return false
	if cond.has("mission"):
		var state: String = (ctx.get("missions", {}) as Dictionary).get(cond["mission"], "locked")
		var wanted: Variant = cond.get("is", "completed")
		return (wanted as Array).has(state) if wanted is Array else state == String(wanted)
	if cond.has("flag"):
		return bool((ctx.get("flags", {}) as Dictionary).get(cond["flag"], false))
	if cond.has("run_flag"):
		return bool((ctx.get("run", {}) as Dictionary).get(cond["run_flag"], false))
	if cond.has("level_min"):
		return int(ctx.get("level", 1)) >= int(cond["level_min"])
	push_error("DialogueConditions: condição desconhecida %s" % str(cond))
	return false
