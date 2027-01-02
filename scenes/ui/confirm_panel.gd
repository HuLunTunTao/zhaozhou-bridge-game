class_name ConfirmPanel
extends CanvasLayer
## 纸墨风格确认弹层。替代默认 ConfirmationDialog，保证与设置页主题一致。

signal confirmed
signal canceled
signal closed

@onready var title_label: Label = %TitleLabel
@onready var message_label: Label = %MessageLabel
@onready var ok_button: Button = %OkButton
@onready var cancel_button: Button = %CancelButton

var _title := ""
var _message := ""
var _ok_text := "确定"
var _cancel_text := "取消"


func setup(title: String, message: String, ok_text: String = "确定", cancel_text: String = "取消") -> void:
	_title = title
	_message = message
	_ok_text = ok_text
	_cancel_text = cancel_text
	if is_node_ready():
		_apply_texts()


func _ready() -> void:
	layer = 100
	_apply_texts()
	for button in find_children("*", "BaseButton", true, false):
		UiSounds.bind_button(button as BaseButton)
	UiSounds.play_popup()


func _apply_texts() -> void:
	title_label.text = _title
	message_label.text = _message
	ok_button.text = _ok_text
	cancel_button.text = _cancel_text


func _unhandled_input(event: InputEvent) -> void:
	get_viewport().set_input_as_handled()
	if event.is_action_pressed("ui_cancel"):
		_on_cancel_pressed()


func _on_ok_pressed() -> void:
	confirmed.emit()
	_close()


func _on_cancel_pressed() -> void:
	canceled.emit()
	_close()


func _close() -> void:
	closed.emit()
	queue_free()
