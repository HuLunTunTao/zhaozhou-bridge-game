class_name PaperInk
extends RefCounted
## 纸墨主题入口。Window / Popup 不继承父 Control 的 theme，弹出层需要显式套用。

const THEME := preload("res://scenes/ui/paper_ink_theme.tres")


static func apply_to_window(window: Window) -> void:
	if window == null:
		return
	window.theme = THEME


static func apply_to_option_button(option: OptionButton) -> void:
	if option == null:
		return
	apply_to_window(option.get_popup())
