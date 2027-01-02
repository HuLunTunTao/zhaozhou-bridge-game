class_name AIConfigPanel
extends CanvasLayer
## LLM / TTS 密钥配置弹层。由设置页入口打开。
## 密钥栏不回填已保存内容，避免看起来像内置了默认 Key。

signal closed
signal configuration_saved

@onready var llm_url_edit: LineEdit = %LLMUrlEdit
@onready var llm_model_edit: LineEdit = %LLMModelEdit
@onready var llm_key_edit: LineEdit = %LLMKeyEdit
@onready var tts_key_edit: LineEdit = %TTSKeyEdit
@onready var status_label: Label = %StatusLabel
@onready var clear_llm_key_button: Button = %ClearLLMKeyButton
@onready var clear_tts_key_button: Button = %ClearTTSKeyButton


func _ready() -> void:
	layer = 96
	_refresh_from_settings()
	for button in find_children("*", "BaseButton", true, false):
		UiSounds.bind_button(button as BaseButton)
	UiSounds.play_popup()


func _unhandled_input(event: InputEvent) -> void:
	get_viewport().set_input_as_handled()
	if event.is_action_pressed("ui_cancel"):
		_close()


func _refresh_from_settings() -> void:
	llm_url_edit.text = Settings.llm_base_url if not Settings.llm_base_url.is_empty() else ApiConfig.LLM_BASE_URL
	llm_model_edit.text = Settings.llm_model if not Settings.llm_model.is_empty() else ApiConfig.LLM_MODEL
	llm_key_edit.text = ""
	tts_key_edit.text = ""
	llm_key_edit.placeholder_text = _key_placeholder(Settings.llm_api_key, ApiConfig.LLM_API_KEY, "粘贴 LLM API Key")
	tts_key_edit.placeholder_text = _key_placeholder(Settings.tts_api_key, ApiConfig.TTS_API_KEY, "粘贴火山引擎 API Key")
	clear_llm_key_button.disabled = Settings.llm_api_key.is_empty()
	clear_tts_key_button.disabled = Settings.tts_api_key.is_empty()
	_update_status()


func _key_placeholder(saved_key: String, default_key: String, empty_hint: String) -> String:
	if not saved_key.is_empty():
		return "本存档已保存密钥，输入新值可覆盖"
	if not default_key.is_empty():
		return "当前使用默认配置，输入可覆盖"
	return empty_hint


func _resolved_llm_key() -> String:
	var typed := llm_key_edit.text.strip_edges()
	if not typed.is_empty():
		return typed
	if not Settings.llm_api_key.is_empty():
		return Settings.llm_api_key
	return ApiConfig.LLM_API_KEY


func _resolved_tts_key() -> String:
	var typed := tts_key_edit.text.strip_edges()
	if not typed.is_empty():
		return typed
	if not Settings.tts_api_key.is_empty():
		return Settings.tts_api_key
	return ApiConfig.TTS_API_KEY


func _update_status() -> void:
	var llm_ready := not llm_url_edit.text.strip_edges().is_empty() \
		and not _resolved_llm_key().is_empty() \
		and not llm_model_edit.text.strip_edges().is_empty()
	status_label.text = "LLM：%s    TTS：%s" % [
		_llm_status_text(llm_ready),
		_tts_status_text(),
	]


func _llm_status_text(ready: bool) -> String:
	if not ready:
		return "未完整"
	if not llm_key_edit.text.strip_edges().is_empty() or not Settings.llm_api_key.is_empty():
		return "本存档已保存"
	return "使用默认配置"


func _tts_status_text() -> String:
	if not _resolved_tts_key().is_empty():
		if not tts_key_edit.text.strip_edges().is_empty() or not Settings.tts_api_key.is_empty():
			return "本存档已保存"
		return "使用默认配置"
	return "未配置"


func _on_apply_pressed() -> void:
	Settings.llm_base_url = llm_url_edit.text.strip_edges().trim_suffix("/")
	Settings.llm_model = llm_model_edit.text.strip_edges()
	var typed_llm_key := llm_key_edit.text.strip_edges()
	var typed_tts_key := tts_key_edit.text.strip_edges()
	if not typed_llm_key.is_empty():
		Settings.llm_api_key = typed_llm_key
	if not typed_tts_key.is_empty():
		Settings.tts_api_key = typed_tts_key
	Settings.save_settings()
	_refresh_from_settings()
	configuration_saved.emit()
	Notify.notify("LLM / TTS 配置已保存", Notify.Position.TOP_CENTER, Notify.Style.SUCCESS, 2.0)


func _on_clear_llm_key_pressed() -> void:
	Settings.llm_api_key = ""
	Settings.save_settings()
	_refresh_from_settings()
	configuration_saved.emit()
	Notify.notify("已清除本存档的 LLM Key", Notify.Position.TOP_CENTER, Notify.Style.SUCCESS, 2.0)


func _on_clear_tts_key_pressed() -> void:
	Settings.tts_api_key = ""
	Settings.save_settings()
	_refresh_from_settings()
	configuration_saved.emit()
	Notify.notify("已清除本存档的 TTS Key", Notify.Position.TOP_CENTER, Notify.Style.SUCCESS, 2.0)


func _on_close_pressed() -> void:
	_close()


func _close() -> void:
	closed.emit()
	queue_free()
