extends RefCounted
## Structured, persistent diagnostics for online AI configuration and fallback decisions.
## The log never records API keys or full prompt/response bodies.

const LOG_DIR := "user://logs"
const LOG_PATH := "user://logs/ai_runtime.log"


static func info(event: String, details: Dictionary = {}) -> void:
	_write("INFO", event, details)


static func warning(event: String, details: Dictionary = {}) -> void:
	_write("WARN", event, details)


static func error(event: String, details: Dictionary = {}) -> void:
	_write("ERROR", event, details)


static func get_log_path() -> String:
	return ProjectSettings.globalize_path(LOG_PATH)


static func safe_url_target(base_url: String, endpoint_suffix: String = "") -> String:
	var target := base_url.strip_edges()
	if target.is_empty():
		return "<empty>"
	target = target.split("?", false, 1)[0].split("#", false, 1)[0]
	var scheme_end := target.find("://")
	if scheme_end < 0:
		return "<invalid-scheme>"
	var scheme := target.substr(0, scheme_end)
	var remainder := target.substr(scheme_end + 3)
	var path_start := remainder.find("/")
	var authority := remainder if path_start < 0 else remainder.substr(0, path_start)
	var path := "" if path_start < 0 else remainder.substr(path_start)
	if authority.contains("@"):
		authority = authority.substr(authority.rfind("@") + 1)
	var clean_path := path.trim_suffix("/")
	var suffix := "" if not endpoint_suffix.is_empty() and clean_path.ends_with(endpoint_suffix) else endpoint_suffix
	return "%s://%s%s%s" % [scheme, authority, clean_path, suffix]


static func _write(level: String, event: String, details: Dictionary) -> void:
	var line := "[%s] [%s] %s %s" % [Time.get_datetime_string_from_system(), level, event, JSON.stringify(details)]
	print(line)
	var absolute_dir := ProjectSettings.globalize_path(LOG_DIR)
	var dir_err := DirAccess.make_dir_recursive_absolute(absolute_dir)
	if dir_err != OK and dir_err != ERR_ALREADY_EXISTS:
		push_warning("[AIRuntimeLog] 无法创建日志目录，错误码=%d" % dir_err)
		return
	var file := FileAccess.open(LOG_PATH, FileAccess.READ_WRITE)
	if file == null:
		file = FileAccess.open(LOG_PATH, FileAccess.WRITE)
	if file == null:
		push_warning("[AIRuntimeLog] 无法写入 %s，错误码=%d" % [LOG_PATH, FileAccess.get_open_error()])
		return
	file.seek_end()
	file.store_line(line)
	file.close()
