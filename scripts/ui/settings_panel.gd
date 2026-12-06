class_name SettingsPanel
extends Control
## Settings overlay (text speed, auto-play delay, volume, fullscreen). Works while the game is paused.

signal closed

const PANEL_WIDTH := 560.0
const FLAG_HEIGHT := 72.0
const FLAGS := {"id": "res://assets/ui/flag_id.png", "en": "res://assets/ui/flag_en.png"}
const LANGUAGE_NAMES := {"id": "Indonesia", "en": "English"}

var _speed_value: Label
var _delay_value: Label
var _volume_value: Label
var _fullscreen_button: Button


func _init() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS


func _ready() -> void:
	# This node is already in the tree, so the offsets must be reset too (set_anchors_preset alone would collapse it).
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP

	var dim := ColorRect.new()
	dim.color = Color(0, 0, 0, 0.6)
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(dim)

	# CenterContainer keeps the panel in the middle of the screen at any window size.
	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	center.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(center)

	var panel := UITheme.make_panel(16)
	panel.custom_minimum_size = Vector2(PANEL_WIDTH, 0)
	center.add_child(panel)

	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 12)
	panel.add_child(column)

	var title := UITheme.make_label(Tr.t("Pengaturan"), 32, "accent")
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	column.add_child(title)

	_add_language_row(column)

	_speed_value = _add_slider_row(column, Tr.t("Kecepatan teks"), GameSettings.MIN_TEXT_SPEED, GameSettings.MAX_TEXT_SPEED, 5.0, GameSettings.text_speed, _on_speed_changed)
	_delay_value = _add_slider_row(column, Tr.t("Jeda auto-play (detik)"), 0.5, 5.0, 0.1, GameSettings.auto_delay, _on_delay_changed)
	_volume_value = _add_slider_row(column, "Volume", 0.0, 1.0, 0.05, GameSettings.master_volume, _on_volume_changed)

	_fullscreen_button = UITheme.make_button("", Vector2(0, 46), 20)
	_fullscreen_button.toggle_mode = true
	_fullscreen_button.button_pressed = GameSettings.fullscreen
	_fullscreen_button.toggled.connect(_on_fullscreen_toggled)
	column.add_child(_fullscreen_button)

	var close_button := UITheme.make_button(Tr.t("Tutup"), Vector2(160, 48), 22)
	close_button.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	close_button.pressed.connect(_close)
	column.add_child(close_button)

	_refresh_labels()


func _add_language_row(parent: VBoxContainer) -> void:
	parent.add_child(UITheme.make_label("Bahasa / Language", 20))
	var row := HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("separation", 32)
	parent.add_child(row)

	for code in ["id", "en"]:
		var selected: bool = GameSettings.language == code
		var column := VBoxContainer.new()
		column.add_theme_constant_override("separation", 4)
		row.add_child(column)

		# The frame is highlighted around the flag of the language that is active.
		var frame := PanelContainer.new()
		var style := StyleBoxFlat.new()
		style.bg_color = Color(0, 0, 0, 0)
		style.set_border_width_all(4)
		style.set_corner_radius_all(4)
		style.set_content_margin_all(4)
		style.border_color = UITheme.color("accent") if selected else Color(0, 0, 0, 0)
		frame.add_theme_stylebox_override("panel", style)
		column.add_child(frame)

		var button := TextureButton.new()
		var texture := Art.load_texture(FLAGS[code])
		var flag_size := Vector2(FLAG_HEIGHT * 1.5, FLAG_HEIGHT)
		if texture != null:
			flag_size = Vector2(FLAG_HEIGHT * float(texture.get_width()) / float(texture.get_height()), FLAG_HEIGHT)
		button.texture_normal = texture
		button.ignore_texture_size = true
		button.stretch_mode = TextureButton.STRETCH_SCALE
		button.custom_minimum_size = flag_size
		button.focus_mode = Control.FOCUS_NONE
		button.modulate = Color.WHITE if selected else Color(0.62, 0.62, 0.62)
		button.pressed.connect(_on_language_pressed.bind(code))
		frame.add_child(button)

		var name_label := UITheme.make_label(str(LANGUAGE_NAMES[code]), 18, "accent" if selected else "muted")
		name_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		column.add_child(name_label)


func _on_language_pressed(code: String) -> void:
	if GameSettings.language == code:
		return
	GameSettings.set_language(code)
	# Rebuild this panel in the new language.
	var host := get_parent()
	if host != null:
		host.add_child(SettingsPanel.new())
	queue_free()


func _add_slider_row(parent: VBoxContainer, title: String, min_value: float, max_value: float, step: float, value: float, callback: Callable) -> Label:
	var row := VBoxContainer.new()
	row.add_theme_constant_override("separation", 4)
	parent.add_child(row)

	var header := HBoxContainer.new()
	var name_label := UITheme.make_label(title, 20)
	name_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var value_label := UITheme.make_label("", 20, "accent")
	value_label.autowrap_mode = TextServer.AUTOWRAP_OFF
	value_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	header.add_child(name_label)
	header.add_child(value_label)
	row.add_child(header)

	var slider := HSlider.new()
	slider.min_value = min_value
	slider.max_value = max_value
	slider.step = step
	slider.value = value
	slider.custom_minimum_size = Vector2(0, 26)
	slider.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	slider.focus_mode = Control.FOCUS_NONE
	UITheme.style_slider(slider)
	slider.value_changed.connect(callback)
	row.add_child(slider)
	return value_label


func _refresh_labels() -> void:
	_speed_value.text = "%d" % int(GameSettings.text_speed)
	_delay_value.text = "%.1f" % GameSettings.auto_delay
	_volume_value.text = "%d%%" % int(GameSettings.master_volume * 100.0)
	_fullscreen_button.text = Tr.t("Layar penuh: %s") % (Tr.t("Aktif") if GameSettings.fullscreen else Tr.t("Mati"))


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
	_refresh_labels()


func _close() -> void:
	GameSettings.save_settings()
	closed.emit()
	queue_free()


func _unhandled_key_input(event: InputEvent) -> void:
	if event.is_pressed() and not event.is_echo() and event.is_action("ui_cancel"):
		get_viewport().set_input_as_handled()
		_close()
