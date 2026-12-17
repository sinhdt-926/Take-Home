extends SceneTree
## Chạy: godot --headless --path . -s tools/run_tests.gd
## Một test FAIL khi: assert sai, HOẶC có lỗi runtime (null, sai kiểu...) trong lúc chạy,
## HOẶC cả file test không nạp được (lỗi cú pháp).
## Chỉ chạy một số file: thêm "-- --only=<chuỗi>" (file có tên chứa chuỗi đó).

const TEST_DIR := "res://tests"


## Đếm mọi lỗi script/engine được log ra, để bắt lỗi runtime mà GDScript không ném exception.
class ErrorCounter:
	extends Logger
	var count: int = 0
	var last_message: String = ""

	func _log_error(_function: String, _file: String, _line: int, code: String, rationale: String,
			_editor_notify: bool, _error_type: int, _script_backtraces: Array[ScriptBacktrace]) -> void:
		count += 1
		last_message = rationale if not rationale.is_empty() else code


func _init() -> void:
	var errors := ErrorCounter.new()
	OS.add_logger(errors)
	var only := ""
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--only="):
			only = arg.substr("--only=".length())
	var total := 0
	var failed := 0
	for file in DirAccess.get_files_at(TEST_DIR):
		if not file.begins_with("test_") or not file.ends_with(".gd") or file == "test_case.gd":
			continue
		if not only.is_empty() and not file.contains(only):
			continue
		var script: GDScript = load(TEST_DIR + "/" + file)
		if script == null or not script.can_instantiate():
			total += 1
			failed += 1
			print("FAIL  %s (không nạp được file – xem lỗi cú pháp phía trên)" % file)
			continue
		for method in script.get_script_method_list():
			var method_name: String = method["name"]
			if not method_name.begins_with("test_"):
				continue
			var test: TestCase = script.new()
			var errors_before := errors.count
			test.call(method_name)
			if errors.count > errors_before:
				test.failures.append("runtime error: " + errors.last_message)
			total += 1
			if test.failures.is_empty():
				print("PASS  %s.%s" % [file, method_name])
			else:
				failed += 1
				print("FAIL  %s.%s" % [file, method_name])
				for f in test.failures:
					print("        " + f)
	print("\n%d tests, %d failed" % [total, failed])
	OS.remove_logger(errors)
	quit(1 if failed > 0 else 0)
