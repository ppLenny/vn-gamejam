class_name CreditsPanel
extends Control

signal closed

const CREDITS: Array[String] = [
	"Unprompted",
	"Game Jam project",
	"",
	"Game Design & Writing:  BnuuyKhay",
	"Programming:  Flow & Reslan",
	"Art:  Ziyan & Fatalfais",
	"Music & SFX:  Ziyan",
	"",
	"Terima kasih sudah bermain.",
]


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
	column.add_theme_constant_override("separation", 8)
	panel.add_child(column)

	column.add_child(UITheme.make_label("Credits", 32, "accent"))
	for line in CREDITS:
		var label := UITheme.make_label(line if line != "" else " ", 20)
		label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		column.add_child(label)

	var close_button := UITheme.make_button("Tutup", Vector2(160, 48), 22)
	close_button.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	close_button.pressed.connect(_close)
	column.add_child(close_button)


func _close() -> void:
	closed.emit()
	queue_free()


func _unhandled_key_input(event: InputEvent) -> void:
	if event.is_pressed() and not event.is_echo() and event.is_action("ui_cancel"):
		get_viewport().set_input_as_handled()
		_close()
