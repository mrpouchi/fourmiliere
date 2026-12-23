extends SceneTree
## Runs every test of the game: godot --headless --path . -s res://tests/run.gd [-- part-of-a-path ...]
## A test is a method test_* of a script tests/unit/**/test_*.gd or tests/integration/**/test_*.gd
## that extends tests/support/suite.gd. Each one gets a fresh instance. Any error the engine or
## the rules report while it runs counts as a failure. The last line is "TESTS OK n" or
## "TESTS FAILED n", and the exit code 0 or 1.

const FOLDERS := ["res://tests/unit", "res://tests/integration"]
const Suite := preload("res://tests/support/suite.gd")
const ErrorTrap := preload("res://tests/support/error_trap.gd")
const SLOW := 1000            # milliseconds above which a test's duration is printed

var _trap := ErrorTrap.new()
var _count := 0
var _failures := 0


func _initialize() -> void:
	OS.add_logger(_trap)
	for path in _scripts():
		_run_script(path)
	OS.remove_logger(_trap)
	print("TESTS FAILED %d" % _failures if _failures > 0 else "TESTS OK %d" % _count)
	quit(1 if _failures > 0 else 0)


func _scripts() -> Array[String]:
	var found: Array[String] = []
	for folder: String in FOLDERS:
		_collect(folder, found)
	found.sort()
	var wanted := OS.get_cmdline_user_args()
	if wanted.is_empty():
		return found
	return found.filter(func(path: String) -> bool:
		for part in wanted:
			if part in path:
				return true
		return false)


func _collect(folder: String, found: Array[String]) -> void:
	for file in DirAccess.get_files_at(folder):
		if file.begins_with("test_") and file.ends_with(".gd"):
			found.append(folder.path_join(file))
	for sub in DirAccess.get_directories_at(folder):
		_collect(folder.path_join(sub), found)


func _run_script(path: String) -> void:
	var script := load(path) as GDScript
	if script == null or not script.can_instantiate():
		_fail(path, "", "the script does not load")
		return
	var names: Array[String] = []
	for method in script.get_script_method_list():
		if method.name.begins_with("test_") and not method.name in names:
			names.append(method.name)
	if names.is_empty():
		_fail(path, "", "no test in this file")
	for title in names:
		_run_test(path, script, title)


func _run_test(path: String, script: GDScript, title: String) -> void:
	_count += 1
	_trap.take()
	var began := Time.get_ticks_msec()
	var suite: Suite = script.new()
	suite.trap = _trap
	suite.call(title)
	suite.tidy()
	var problems := suite.problems
	for line in _trap.take():
		problems.append("error reported: " + line)
	if problems.is_empty() and suite.checks == 0:
		problems.append("it checked nothing")
	for line in problems:
		_fail(path, title, line)
	var took := Time.get_ticks_msec() - began
	if took > SLOW:
		print("  %s %s: %.1f s" % [path.get_file(), title, took / 1000.0])


func _fail(path: String, title: String, message: String) -> void:
	_failures += 1
	print("FAILED %s %s: %s" % [path.trim_prefix("res://tests/"), title, message])
