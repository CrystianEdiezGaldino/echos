extends TestCase


func test_insert_is_unique_and_atomic() -> void:
	var store := PersistStore.new(ProgTestUtil.new_dir())
	var ok := store.commit([PersistRepository.insert_op("character", "a", {"n": 1})])
	check(ok["ok"], "primeira inserção")
	var dup := store.commit([
		PersistRepository.insert_op("character", "b", {"n": 2}),
		PersistRepository.insert_op("character", "a", {"n": 9}),
	])
	check(not dup["ok"], "duplicada recusada")
	check(not store.has_record("character", "b"), "lote inteiro descartado")
	check_eq(store.get_record("character", "a")["n"], 1, "original preservado")


func test_insert_only_collections_reject_update() -> void:
	var store := PersistStore.new(ProgTestUtil.new_dir())
	store.commit([PersistRepository.insert_op("ledger", "x", {"d": 1})])
	var res := store.commit([PersistRepository.upsert_op("ledger", "x", {"d": 2})])
	check(not res["ok"], "livro-razão não aceita update")
	check_eq(store.get_record("ledger", "x")["d"], 1, "valor preservado")


func test_state_persists_after_reopen() -> void:
	var dir := ProgTestUtil.new_dir()
	var store := PersistStore.new(dir)
	store.commit([PersistRepository.insert_op("character", "a", {"n": 7, "f": 1.5})])
	store.commit([PersistRepository.upsert_op("character", "a", {"n": 8, "f": 1.5})])
	var reopened := PersistStore.new(dir)
	check(reopened.is_healthy(), "saudável")
	check_eq(reopened.get_record("character", "a")["n"], 8, "último valor")
	check_eq(typeof(reopened.get_record("character", "a")["n"]), TYPE_INT, "inteiro volta inteiro")
	check_near(reopened.get_record("character", "a")["f"], 1.5, 0.0001, "float preservado")


func test_failed_write_rolls_back_memory() -> void:
	var store := PersistStore.new(ProgTestUtil.new_dir())
	store.simulate_write_failures = 1
	var res := store.commit([PersistRepository.insert_op("character", "a", {"n": 1})])
	check(not res["ok"], "falhou")
	check(not store.has_record("character", "a"), "memória revertida")
	check(store.commit([PersistRepository.insert_op("character", "a", {"n": 1})])["ok"], "próxima grava")


func test_corrupt_main_falls_back_to_previous_copy() -> void:
	var dir := ProgTestUtil.new_dir()
	var store := PersistStore.new(dir)
	store.commit([PersistRepository.insert_op("character", "a", {"n": 1})])
	store.commit([PersistRepository.insert_op("character", "b", {"n": 2})])
	var f := FileAccess.open(store.main_path(), FileAccess.WRITE)
	f.store_string("{lixo")
	f.close()
	var reopened := PersistStore.new(dir)
	check(reopened.is_healthy(), "usou a cópia anterior")
	check(reopened.has_record("character", "a"), "estado anterior")
	var both_bad := FileAccess.open(store.main_path() + PersistStore.PREV_SUFFIX, FileAccess.WRITE)
	both_bad.store_string("{lixo")
	both_bad.close()
	var broken := PersistStore.new(dir)
	check(not broken.is_healthy(), "ilegível")
	check(not broken.commit([PersistRepository.insert_op("character", "z", {"n": 1})])["ok"], "não grava sobre ilegível")
