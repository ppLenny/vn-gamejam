class_name MinigameBase
extends Control
## Shared frame for every minigame: themed backdrop, a padded content area and a result overlay.
## Subclasses override _build() and call _show_result() when they are done.

signal finished(result: Dictionary)

var _content: MarginContainer
var _overlay: Control
var _done: bool = false


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP

	var backdrop := ThemedBackdrop.new()
	add_child(backdrop)

	_content = MarginContainer.new()
	_content.set_anchors_preset(Control.PRESET_FULL_RECT)
	_content.add_theme_constant_override("margin_left", 40)
	_content.add_theme_constant_override("margin_right", 40)
	_content.add_theme_constant_override("margin_top", 28)
	_content.add_theme_constant_override("margin_bottom", 28)
	_content.mouse_filter = Control.MOUSE_FILTER_PASS
	add_child(_content)

	_build()


func _build() -> void:
	pass


func _make_header(title: String, subtitle: String) -> VBoxContainer:
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 2)
	box.add_child(UITheme.make_label(title, 34, "accent"))
	box.add_child(UITheme.make_label(subtitle, 18, "muted"))
	return box


func _show_result(title: String, body: String, result: Dictionary, button_text: String = "Lanjut") -> void:
	if _done:
		return
	_done = true

	_overlay = Control.new()
	_overlay.set_anchors_preset(Control.PRESET_FULL_RECT)
	_overlay.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(_overlay)

	var dim := ColorRect.new()
	dim.color = Color(0, 0, 0, 0.55)
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	dim.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_overlay.add_child(dim)

	var panel := UITheme.make_panel(16)
	panel.set_anchors_preset(Control.PRESET_CENTER)
	panel.grow_horizontal = Control.GROW_DIRECTION_BOTH
	panel.grow_vertical = Control.GROW_DIRECTION_BOTH
	panel.custom_minimum_size = Vector2(480, 0)
	_overlay.add_child(panel)

	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 14)
	panel.add_child(column)

	var title_label := UITheme.make_label(title, 32, "accent")
	title_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	column.add_child(title_label)

	var body_label := UITheme.make_label(body, 22)
	body_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	column.add_child(body_label)

	var button := UITheme.make_button(Tr.t(button_text), Vector2(200, 50), 22)
	button.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	button.pressed.connect(func() -> void: finished.emit(result))
	column.add_child(button)
