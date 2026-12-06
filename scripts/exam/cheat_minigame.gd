class_name CheatMinigame
extends Control
## Tap-and-hide cheating during the exam.
## Tap COPY (or Space) to copy the answer. Watch the teacher: stop copying when she is about to turn around.
## If the attention meter fills while you are still copying, Dani is caught.
## Emits finished(success, caught).

signal finished(success: bool, caught: bool)

enum TeacherState { BACK, WARN, LOOK }

const TAPS_NEEDED := 8
const BACK_TIME_MIN := 1.8
const BACK_TIME_MAX := 3.2
const WARN_TIME := 0.7
const LOOK_TIME_MIN := 1.0
const LOOK_TIME_MAX := 1.6
const RECENT_TAP_WINDOW := 0.45

const ATTENTION_TAP_BACK := 5.0
const ATTENTION_TAP_WARN := 12.0
const ATTENTION_TAP_LOOK := 40.0
const ATTENTION_RISE_LOOK := 160.0
const ATTENTION_DECAY_BACK := 14.0
const ATTENTION_DECAY_WARN := 3.0
const ATTENTION_DECAY_LOOK := 35.0

var _state: int = TeacherState.BACK
var _state_time: float = 0.0
var _state_duration: float = 2.5
var _attention: float = 0.0
var _taps: int = 0
var _since_last_tap: float = 99.0
var _done: bool = false

var _teacher_holder: Control
var _state_label: Label
var _attention_bar: ProgressBar
var _progress_bar: ProgressBar
var _copy_button: Button


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP

	var dim := ColorRect.new()
	dim.color = Color(0, 0, 0, 0.6)
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	dim.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(dim)

	var panel := UITheme.make_panel(16)
	panel.set_anchors_preset(Control.PRESET_CENTER)
	panel.grow_horizontal = Control.GROW_DIRECTION_BOTH
	panel.grow_vertical = Control.GROW_DIRECTION_BOTH
	panel.custom_minimum_size = Vector2(560, 0)
	add_child(panel)

	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 12)
	panel.add_child(column)

	column.add_child(UITheme.make_label(Tr.t("Contekan"), 30, "accent"))
	column.add_child(UITheme.make_label(Tr.t("Ketuk SALIN (atau Spasi) berulang kali. Berhenti saat Guru mau menoleh!"), 18, "muted"))

	column.add_child(_build_student_row())

	_teacher_holder = Control.new()
	_teacher_holder.custom_minimum_size = Vector2(0, 170)
	_teacher_holder.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	column.add_child(_teacher_holder)
	_refresh_teacher_view()

	_state_label = UITheme.make_label("", 22)
	_state_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	column.add_child(_state_label)

	column.add_child(UITheme.make_label(Tr.t("Perhatian Guru"), 18, "muted"))
	_attention_bar = UITheme.style_bar(ProgressBar.new(), "bad")
	_attention_bar.max_value = 100.0
	_attention_bar.custom_minimum_size = Vector2(0, 22)
	column.add_child(_attention_bar)

	column.add_child(UITheme.make_label(Tr.t("Menyalin jawaban"), 18, "muted"))
	_progress_bar = UITheme.style_bar(ProgressBar.new(), "good")
	_progress_bar.max_value = float(TAPS_NEEDED)
	_progress_bar.custom_minimum_size = Vector2(0, 22)
	column.add_child(_progress_bar)

	_copy_button = UITheme.make_button(Tr.t("SALIN"), Vector2(0, 64), 28)
	_copy_button.pressed.connect(_tap)
	column.add_child(_copy_button)

	_enter_state(TeacherState.BACK)


# The cheat sheet being copied (assets/classroom/cheat_sheet.png) with the drawn
# "Cheat Sheet" paper beside it (assets/classroom/cheat_sheet_label.png).
# Each image is skipped silently if its file is missing.
func _build_student_row() -> HBoxContainer:
	var row := HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("separation", 12)
	for entry in [["cheat_sheet", Vector2(300, 145)], ["cheat_sheet_label", Vector2(145, 145)]]:
		var texture := Art.classroom_texture(entry[0])
		if texture == null:
			continue
		var rect := TextureRect.new()
		rect.texture = texture
		rect.custom_minimum_size = entry[1]
		rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		rect.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
		row.add_child(rect)
	return row


func _enter_state(new_state: int) -> void:
	_state = new_state
	_state_time = 0.0
	match _state:
		TeacherState.BACK:
			_state_duration = randf_range(BACK_TIME_MIN, BACK_TIME_MAX)
			_state_label.text = Tr.t("Guru menulis di papan. Aman, salin sekarang!")
			_state_label.add_theme_color_override("font_color", UITheme.color("good"))
		TeacherState.WARN:
			_state_duration = WARN_TIME
			_state_label.text = Tr.t("! Guru mulai menoleh - BERHENTI !")
			_state_label.add_theme_color_override("font_color", UITheme.color("accent"))
		TeacherState.LOOK:
			_state_duration = randf_range(LOOK_TIME_MIN, LOOK_TIME_MAX)
			_state_label.text = Tr.t("Guru mengawasi kelas. Jangan bergerak.")
			_state_label.add_theme_color_override("font_color", UITheme.color("bad"))
	_refresh_teacher_view()


func _refresh_teacher_view() -> void:
	for child in _teacher_holder.get_children():
		child.queue_free()
	var label_text := "Guru"
	match _state:
		TeacherState.BACK:
			label_text = Tr.t("Guru\n(menghadap papan)")
		TeacherState.WARN:
			label_text = Tr.t("Guru\n(mulai menoleh!)")
		TeacherState.LOOK:
			label_text = Tr.t("Guru\n(menatap kelas)")
	var view: Control
	var teacher_expression := "Calm" if _state == TeacherState.BACK else "" # eyes closed while facing the board
	if Art.character_texture("Guru", teacher_expression) != null:
		view = Art.make_character_view("Guru", teacher_expression, Vector2(260, 170))
		view.modulate = [Color(0.7, 0.7, 0.75), Color(1.0, 0.85, 0.5), Color(1.0, 0.6, 0.6)][_state]
	else:
		view = Art.make_placeholder(label_text, Vector2(260, 170), Art.character_color("Guru"))
	view.set_anchors_preset(Control.PRESET_CENTER)
	view.grow_horizontal = Control.GROW_DIRECTION_BOTH
	view.grow_vertical = Control.GROW_DIRECTION_BOTH
	_teacher_holder.add_child(view)


func _process(delta: float) -> void:
	if _done:
		return
	_state_time += delta
	_since_last_tap += delta

	match _state:
		TeacherState.BACK:
			_attention = maxf(_attention - ATTENTION_DECAY_BACK * delta, 0.0)
		TeacherState.WARN:
			_attention = maxf(_attention - ATTENTION_DECAY_WARN * delta, 0.0)
		TeacherState.LOOK:
			if _since_last_tap < RECENT_TAP_WINDOW:
				_attention += ATTENTION_RISE_LOOK * delta
			else:
				_attention = maxf(_attention - ATTENTION_DECAY_LOOK * delta, 0.0)

	if _state_time >= _state_duration:
		match _state:
			TeacherState.BACK:
				_enter_state(TeacherState.WARN)
			TeacherState.WARN:
				_enter_state(TeacherState.LOOK)
			TeacherState.LOOK:
				_enter_state(TeacherState.BACK)

	_attention_bar.value = clampf(_attention, 0.0, 100.0)
	if _attention >= 100.0:
		_end(false, true)


func _tap() -> void:
	if _done:
		return
	_since_last_tap = 0.0
	match _state:
		TeacherState.BACK:
			_attention += ATTENTION_TAP_BACK
			_taps += 1
		TeacherState.WARN:
			_attention += ATTENTION_TAP_WARN
			_taps += 1
		TeacherState.LOOK:
			_attention += ATTENTION_TAP_LOOK
	_progress_bar.value = float(_taps)
	if _attention >= 100.0:
		_end(false, true)
	elif _taps >= TAPS_NEEDED:
		_end(true, false)


func _end(success: bool, caught: bool) -> void:
	if _done:
		return
	_done = true
	_copy_button.disabled = true
	finished.emit(success, caught)


func _unhandled_key_input(event: InputEvent) -> void:
	if _done or not event.is_pressed() or event.is_echo():
		return
	var key_event := event as InputEventKey
	if key_event != null and key_event.keycode == KEY_SPACE:
		_tap()
		get_viewport().set_input_as_handled()
