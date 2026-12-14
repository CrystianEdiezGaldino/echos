extends SceneTree
## Executor de testes headless. Descobre res://tests/**/test_*.gd.
## Argumentos depois de "--": --filter=<trecho do caminho>  (ex.: --filter=combat)

## Captura erros de script durante cada teste: um teste que quebra no meio conta como falha.
class ScriptErrorLogger extends Logger:
	var script_errors: Array[String] = []

	func _log_error(function: String, file: String, line: int, code: String, rationale: String,
			_editor_notify: bool, error_type: int, _backtraces: Array[ScriptBacktrace]) -> void:
		if error_type == ERROR_TYPE_SCRIPT:
			script_errors.append("%s (%s:%d %s)" % [rationale if rationale != "" else code, file, line, function])

	func _log_message(_message: String, _error: bool) -> void:
		pass


var _errors := ScriptErrorLogger.new()


func _initialize() -> void:
	OS.add_logger(_errors)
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
			_errors.script_errors.clear()
			t.before_each()
			await t.call(name)
			t.after_each()
			for e in _errors.script_errors:
				t.failures.append("SCRIPT ERROR: %s" % e)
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
