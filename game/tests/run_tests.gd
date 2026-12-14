extends SceneTree
## Executor de testes headless. Descobre res://tests/**/test_*.gd.
## Argumentos depois de "--": --filter=<trecho do caminho>  (ex.: --filter=combat)

func _initialize() -> void:
	call_deferred("_run")


func _run() -> void:
	var filter := ""
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--filter="):
			filter = arg.substr(9)
	var files: Array[String] = []
	_collect("res://tests", files)
	files.sort()
	var passed := 0
	var failed := 0
	for path in files:
		if filter != "" and path.find(filter) == -1:
			continue
		var script: GDScript = load(path)
		if script == null:
			print("FALHOU  %s (não carregou)" % path)
			failed += 1
			continue
		for method in script.get_script_method_list():
			var name: String = method["name"]
			if not name.begins_with("test_"):
				continue
			var t: TestCase = script.new()
			t.tree = self
			t.before_each()
			await t.call(name)
			t.after_each()
			if t.failures.is_empty():
				passed += 1
				print("ok      %s::%s" % [path.get_file(), name])
			else:
				failed += 1
				print("FALHOU  %s::%s" % [path.get_file(), name])
				for f in t.failures:
					print("        - %s" % f)
	print("\n%d passaram, %d falharam" % [passed, failed])
	quit(1 if failed > 0 else 0)


func _collect(dir_path: String, out: Array[String]) -> void:
	var dir := DirAccess.open(dir_path)
	if dir == null:
		return
	for sub in dir.get_directories():
		_collect(dir_path.path_join(sub), out)
	for file in dir.get_files():
		if file.begins_with("test_") and file.ends_with(".gd"):
			out.append(dir_path.path_join(file))
