class_name ProgTestUtil
extends RefCounted
## Apoio dos testes de progressão: cada execução usa uma pasta própria e única em
## user://test_runs/. Nada é removido (nem dentro dela).

static var _counter := 0


static func new_dir() -> String:
	_counter += 1
	var base := OS.get_environment("ECHO_TEST_DIR")
	if not base.is_absolute_path():
		base = "user://test_runs"
	return base.path_join("prog_%d_%d_%d" % [Time.get_unix_time_from_system(), Time.get_ticks_usec(), _counter])


static func make_service(dir: String) -> ProgressionService:
	var svc := ProgressionService.new(PersistStore.new(dir))
	svc.create_account("acc1")
	svc.create_character("acc1", "c1", "Aiko")
	return svc


static func stage(run_id: String, stage_id: String, character_id: String = "c1") -> Dictionary:
	return {"run_id": run_id, "stage": stage_id, "character_id": character_id, "contribution": 1.0}


static func full_crossing(svc: ProgressionService, run_id: String, character_id: String = "c1") -> void:
	for s in ["templo", "ponte", "sino"]:
		svc.deliver_stage(stage(run_id, s, character_id))


## Põe o personagem num nível (dado de teste na pasta própria do teste).
static func set_level(svc: ProgressionService, character_id: String, level: int) -> void:
	var rec := svc.repo.get_record(PersistRepository.CHARACTER, character_id)
	rec["level"] = level
	svc.repo.commit([PersistRepository.upsert_op(PersistRepository.CHARACTER, character_id, rec)])
