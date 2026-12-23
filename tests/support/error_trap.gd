extends Logger
## Keeps every error reported while tests run, so that none can pass unnoticed.

var _lock := Mutex.new()
var _lines: Array[String] = []


## The errors kept so far; they are forgotten afterwards.
func take() -> Array[String]:
	_lock.lock()
	var out := _lines.duplicate()
	_lines.clear()
	_lock.unlock()
	return out


func _log_error(function: String, file: String, line: int, code: String, rationale: String, _editor_notify: bool, error_type: int, _backtraces: Array[ScriptBacktrace]) -> void:
	if error_type == ERROR_TYPE_WARNING:
		return
	_lock.lock()
	_lines.append("%s (%s:%d in %s)" % [rationale if rationale != "" else code, file, line, function])
	_lock.unlock()
