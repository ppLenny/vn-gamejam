class_name PauseMenu
extends Control
## Transparent pause overlay: Resume, Save, Settings, Main Menu, Quit.
## Runs while the tree is paused. The owner (game controller) pauses/unpauses the tree.

signal resume_requested
signal save_requested
signal main_menu_requested

var _panel: PanelContainer
var _save_button: Button
var _save_note: Label
var _can_save: bool = false


func _init() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	visible = false
	GameSettings.language_changed.connect(_on_language_changed)

	var dim := ColorRect.new()
	dim.color = Color(0, 0, 0, 0.55)
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(dim)


func open(can_save: bool) -> void:
	_can_save = can_save
	_rebuild_panel(can_save)
	visible = true


func close() -> void:
	visible = false
	if _panel != null:
		_panel.queue_free()
		_panel = null


func is_open() -> bool:
	return visible


func _rebuild_panel(can_save: bool) -> void:
	if _panel != null:
		_panel.queue_free()

	_panel = UITheme.make_panel(16)
	_panel.set_anchors_preset(Control.PRESET_CENTER)
	_panel.grow_horizontal = Control.GROW_DIRECTION_BOTH
	_panel.grow_vertical = Control.GROW_DIRECTION_BOTH
	add_child(_panel)

	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 12)
	_panel.add_child(column)

	var title := UITheme.make_label(Tr.t("Jeda"), 34, "accent")
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	column.add_child(title)

	var resume := UITheme.make_button(Tr.t("Lanjutkan"), Vector2(280, 50), 22)
	resume.pressed.connect(func() -> void: resume_requested.emit())
	column.add_child(resume)

	_save_button = UITheme.make_button(Tr.t("Simpan"), Vector2(280, 50), 22)
	_save_button.disabled = not can_save
	_save_button.pressed.connect(_on_save_pressed)
	column.add_child(_save_button)

	_save_note = UITheme.make_label(Tr.t("Simpan hanya bisa di hari persiapan.") if not can_save else " ", 16, "muted")
	_save_note.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	column.add_child(_save_note)

	var settings := UITheme.make_button(Tr.t("Pengaturan"), Vector2(280, 50), 22)
	settings.pressed.connect(_on_settings_pressed)
	column.add_child(settings)

	var menu := UITheme.make_button(Tr.t("Menu Utama"), Vector2(280, 50), 22)
	menu.pressed.connect(func() -> void: main_menu_requested.emit())
	column.add_child(menu)

	var quit := UITheme.make_button(Tr.t("Keluar Game"), Vector2(280, 50), 22)
	quit.pressed.connect(func() -> void: get_tree().quit())
	column.add_child(quit)


func _on_language_changed() -> void:
	if not visible:
		return
	_rebuild_panel(_can_save)
	move_child(_panel, 1) # keep it under an open Settings panel


func _on_save_pressed() -> void:
	save_requested.emit()
	_save_note.text = Tr.t("Tersimpan.")


func _on_settings_pressed() -> void:
	var panel := SettingsPanel.new()
	add_child(panel)


func _unhandled_key_input(event: InputEvent) -> void:
	if visible and event.is_pressed() and not event.is_echo() and event.is_action("ui_cancel"):
		get_viewport().set_input_as_handled()
		resume_requested.emit()
