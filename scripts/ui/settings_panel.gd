class_name SettingsPanel
extends Control
## Settings overlay (text speed, auto-play delay, volume, fullscreen). Works while the game is paused.

signal closed

var _speed_value: Label
var _delay_value: Label
var _volume_value: Label


func _init() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS


func _ready() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP

	var dim := ColorRect.new()
	dim.color = Color(0, 0, 0, 0.6)
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(dim)

	var panel := UITheme.make_panel(16)
	panel.set_anchors_preset(Control.PRESET_CENTER)
	panel.grow_horizontal = Control.GROW_DIRECTION_BOTH
	panel.grow_vertical = Control.GROW_DIRECTION_BOTH
	panel.custom_minimum_size = Vector2(560, 0)
	add_child(panel)

	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 14)
	panel.add_child(column)

	column.add_child(UITheme.make_label("Pengaturan", 32, "accent"))

	_speed_value = _add_slider_row(column, "Kecepatan teks", GameSettings.MIN_TEXT_SPEED, GameSettings.MAX_TEXT_SPEED, 5.0, GameSettings.text_speed, _on_speed_changed)
	_delay_value = _add_slider_row(column, "Jeda auto-play (detik)", 0.5, 5.0, 0.1, GameSettings.auto_delay, _on_delay_changed)
	_volume_value = _add_slider_row(column, "Volume", 0.0, 1.0, 0.05, GameSettings.master_volume, _on_volume_changed)

	var fullscreen := CheckBox.new()
	fullscreen.text = "Layar penuh"
	fullscreen.button_pressed = GameSettings.fullscreen
	fullscreen.add_theme_font_size_override("font_size", 20)
	fullscreen.add_theme_color_override("font_color", UITheme.color("text"))
	fullscreen.toggled.connect(_on_fullscreen_toggled)
	column.add_child(fullscreen)

	var close_button := UITheme.make_button("Tutup", Vector2(160, 48), 22)
	close_button.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	close_button.pressed.connect(_close)
	column.add_child(close_button)

	_refresh_labels()


func _add_slider_row(parent: VBoxContainer, title: String, min_value: float, max_value: float, step: float, value: float, callback: Callable) -> Label:
	var header := HBoxContainer.new()
	var name_label := UITheme.make_label(title, 20)
	name_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var value_label := UITheme.make_label("", 20, "accent")
	header.add_child(name_label)
	header.add_child(value_label)
	parent.add_child(header)

	var slider := HSlider.new()
	slider.min_value = min_value
	slider.max_value = max_value
	slider.step = step
	slider.value = value
	slider.custom_minimum_size = Vector2(0, 24)
	slider.value_changed.connect(callback)
	parent.add_child(slider)
	return value_label


func _refresh_labels() -> void:
	_speed_value.text = "%d" % int(GameSettings.text_speed)
	_delay_value.text = "%.1f" % GameSettings.auto_delay
	_volume_value.text = "%d%%" % int(GameSettings.master_volume * 100.0)


func _on_speed_changed(value: float) -> void:
	GameSettings.text_speed = value
	_refresh_labels()


func _on_delay_changed(value: float) -> void:
	GameSettings.auto_delay = value
	_refresh_labels()


func _on_volume_changed(value: float) -> void:
	GameSettings.master_volume = value
	GameSettings.apply()
	_refresh_labels()


func _on_fullscreen_toggled(pressed: bool) -> void:
	GameSettings.fullscreen = pressed
	GameSettings.apply()


func _close() -> void:
	GameSettings.save_settings()
	closed.emit()
	queue_free()


func _unhandled_key_input(event: InputEvent) -> void:
	if event.is_pressed() and not event.is_echo() and event.is_action("ui_cancel"):
		get_viewport().set_input_as_handled()
		_close()
