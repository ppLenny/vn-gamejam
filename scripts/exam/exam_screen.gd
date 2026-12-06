class_name ExamScreen
extends MinigameBase
## Friday: the Mathematics exam. 7 multiple-choice questions, 3 mistakes allowed, 60 seconds overall.
## Difficulty comes from GameState.get_exam_tier(), which depends on Skill, Integrity and secret AI use.
## Tier 3/4 questions are shown as unreadable noise, so the player can only guess or use a cheat sheet.
## Result: see ExamSession.to_result()

const GARBLE_INTERVAL := 0.14
const LETTERS: Array[String] = ["A", "B", "C", "D"]

var session: ExamSession

var _running: bool = false
var _cheating: bool = false
var _garble_timer: float = 0.0
var _hud_signature: String = ""

var _question_number_label: Label
var _lives_label: Label
var _time_label: Label
var _time_bar: ProgressBar
var _work_bar: ProgressBar
var _work_label: Label
var _question_label: Label
var _ghost_labels: Array[Label] = []
var _feedback_label: Label
var _option_buttons: Array[Button] = []
var _cheat_button: Button
var _intro: Control


func _build() -> void:
	session = ExamSession.new(GameState.get_exam_tier(), GameState.get_exam_lives(), GameState.cheat_sheets)

	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 12)
	_content.add_child(column)

	column.add_child(_make_header(Tr.t("Ujian Matematika"), Tr.t("Jawab benar minimal 5 dari 7 soal sebelum nyawa atau waktu habis.")))

	var top_row := HBoxContainer.new()
	top_row.add_theme_constant_override("separation", 24)
	_question_number_label = UITheme.make_label("", 22)
	_lives_label = UITheme.make_label("", 22, "bad")
	_time_label = UITheme.make_label("", 22, "accent")
	_question_number_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	# make_label() wraps text; in a row that squeezes Lives/Time to one character wide, so wrapping is off here.
	for hud_label in [_question_number_label, _lives_label, _time_label]:
		hud_label.autowrap_mode = TextServer.AUTOWRAP_OFF
	_lives_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_time_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	top_row.add_child(_question_number_label)
	top_row.add_child(_lives_label)
	top_row.add_child(_time_label)
	column.add_child(top_row)

	_time_bar = UITheme.style_bar(ProgressBar.new())
	_time_bar.max_value = ExamSession.TOTAL_TIME
	_time_bar.value = ExamSession.TOTAL_TIME
	_time_bar.custom_minimum_size = Vector2(0, 14)
	column.add_child(_time_bar)

	var question_panel := UITheme.make_panel(14)
	question_panel.size_flags_vertical = Control.SIZE_EXPAND_FILL
	question_panel.custom_minimum_size = Vector2(0, 160)
	column.add_child(question_panel)
	var question_stack := Control.new()
	question_stack.clip_contents = false
	question_stack.custom_minimum_size = Vector2(0, 120) # without a size the stack (and the question text) collapses to nothing
	question_panel.add_child(question_stack)
	_build_question_labels(question_stack)

	var work_row := HBoxContainer.new()
	work_row.add_theme_constant_override("separation", 12)
	_work_label = UITheme.make_label("", 18, "muted")
	_work_label.custom_minimum_size = Vector2(300, 0)
	_work_bar = UITheme.style_bar(ProgressBar.new(), "good")
	_work_bar.max_value = 1.0
	_work_bar.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_work_bar.custom_minimum_size = Vector2(0, 18)
	work_row.add_child(_work_label)
	work_row.add_child(_work_bar)
	column.add_child(work_row)

	_feedback_label = UITheme.make_label(" ", 20, "muted")
	_feedback_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	column.add_child(_feedback_label)

	var options_grid := GridContainer.new()
	options_grid.columns = 2
	options_grid.add_theme_constant_override("h_separation", 12)
	options_grid.add_theme_constant_override("v_separation", 12)
	column.add_child(options_grid)
	for i in 4:
		var button := UITheme.make_button("", Vector2(0, 62), 22)
		button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		button.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		button.pressed.connect(_on_option_pressed.bind(i))
		options_grid.add_child(button)
		_option_buttons.append(button)

	var bottom_row := HBoxContainer.new()
	column.add_child(bottom_row)
	var spacer := Control.new()
	spacer.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	bottom_row.add_child(spacer)
	_cheat_button = UITheme.make_button("", Vector2(260, 44), 18)
	_cheat_button.pressed.connect(_on_cheat_pressed)
	bottom_row.add_child(_cheat_button)

	_show_question()
	_update_hud()
	_show_intro()


func _build_question_labels(parent: Control) -> void:
	# Three stacked copies: two faint offset "ghosts" give the garbled tiers a blurry look.
	var offsets := [Vector2(-3, 2), Vector2(3, -2)]
	for offset in offsets:
		var ghost := _make_question_label()
		ghost.position = offset
		ghost.modulate.a = 0.35
		parent.add_child(ghost)
		_ghost_labels.append(ghost)
	_question_label = _make_question_label()
	parent.add_child(_question_label)


func _make_question_label() -> Label:
	var label := UITheme.make_label("", 40)
	label.set_anchors_preset(Control.PRESET_FULL_RECT)
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return label


func _show_intro() -> void:
	_intro = Control.new()
	_intro.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(_intro)

	var dim := ColorRect.new()
	dim.color = Color(0, 0, 0, 0.6)
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	_intro.add_child(dim)

	var panel := UITheme.make_panel(16)
	panel.set_anchors_preset(Control.PRESET_CENTER)
	panel.grow_horizontal = Control.GROW_DIRECTION_BOTH
	panel.grow_vertical = Control.GROW_DIRECTION_BOTH
	panel.custom_minimum_size = Vector2(520, 0)
	_intro.add_child(panel)

	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 12)
	panel.add_child(column)
	column.add_child(UITheme.make_label(Tr.t("Ujian Matematika"), 32, "accent"))
	var rules := Tr.t("7 soal pilihan ganda\n%d kesempatan salah\nWaktu total 60 detik") % session.lives
	if session.cheat_uses > 0:
		rules += Tr.t("\nKamu membawa %d contekan.") % session.cheat_uses
	column.add_child(UITheme.make_label(rules, 22))
	var start_button := UITheme.make_button(Tr.t("Mulai"), Vector2(200, 50), 22)
	start_button.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	start_button.pressed.connect(_start_exam)
	column.add_child(start_button)


func _start_exam() -> void:
	if _intro != null:
		_intro.queue_free()
		_intro = null
	_running = true


# ------------------------------------------------------------------ per-frame

func _process(delta: float) -> void:
	if not _running or _cheating or _done:
		return

	var missed_deadline := session.tick(delta)
	if missed_deadline:
		_feedback(Tr.t("Waktu soal habis!"), false)
		if not _check_end():
			_show_question()

	if _check_end():
		return

	if session.is_garbled():
		_garble_timer += delta
		if _garble_timer >= GARBLE_INTERVAL:
			_garble_timer = 0.0
			_show_question()

	_update_hud()


func _update_hud() -> void:
	_time_bar.value = session.time_left

	var is_ready := session.work_ready()
	_work_bar.value = clampf(session.question_time / session.work_time(), 0.0, 1.0)

	# Text and button states only change about once per second; skip the rest of the work on other frames.
	var deadline_left := maxi(ceili(ExamSession.QUESTION_DEADLINE - session.question_time), 0)
	var signature := "%d|%d|%d|%d|%s|%d|%d" % [session.index, session.lives_left(), ceili(session.time_left), deadline_left, str(is_ready), session.cheat_uses, GameState.cheat_sheets_made]
	if signature == _hud_signature:
		return
	_hud_signature = signature

	_question_number_label.text = Tr.t("Soal %d / %d") % [mini(session.index + 1, ExamSession.QUESTION_COUNT), ExamSession.QUESTION_COUNT]
	_lives_label.text = Tr.t("Nyawa: ") + "●".repeat(session.lives_left()) + "○".repeat(session.lives - session.lives_left())
	_time_label.text = Tr.t("Waktu: %d") % ceili(session.time_left)

	if is_ready:
		_work_label.text = Tr.t("Siap dijawab")
	elif session.tier == 1:
		_work_label.text = Tr.t("Dani menulis langkah dengan teliti...")
	elif session.is_garbled():
		_work_label.text = Tr.t("Dani menatap soal yang asing...")
	else:
		_work_label.text = Tr.t("Dani mengerjakan...")
	if session.has_question_deadline() and not is_ready:
		_work_label.text += Tr.t("  (%d dtk)") % deadline_left

	for button in _option_buttons:
		button.disabled = not is_ready

	_cheat_button.visible = GameState.cheat_sheets_made > 0
	_cheat_button.text = Tr.t("Pakai contekan (%d)") % session.cheat_uses
	_cheat_button.disabled = not session.can_cheat()


func _show_question() -> void:
	var question := session.current()
	var question_text := str(question["q"])
	var options: Array = question["options"]

	if session.is_garbled():
		question_text = ExamBank.garble(question_text, session.garble_strength())
	_question_label.text = question_text
	for ghost in _ghost_labels:
		ghost.text = question_text
		ghost.visible = session.is_garbled()

	for i in _option_buttons.size():
		var option_text := str(options[i])
		if session.is_garbled():
			option_text = ExamBank.garble(option_text, session.garble_strength())
		_option_buttons[i].text = "%s.  %s" % [LETTERS[i], option_text]


# ------------------------------------------------------------------ answering

func _on_option_pressed(index: int) -> void:
	if not _running or _cheating or _done:
		return
	if not session.work_ready():
		_feedback(Tr.t("Dani masih mengerjakan..."), false)
		return
	var was_correct := session.answer(index)
	_feedback(Tr.t("Benar.") if was_correct else Tr.t("Salah."), was_correct)
	if not _check_end():
		_show_question()
	_update_hud()


func _feedback(text: String, good: bool) -> void:
	_feedback_label.text = text
	_feedback_label.add_theme_color_override("font_color", UITheme.color("good" if good else "bad"))


func _check_end() -> bool:
	if not session.is_over():
		return false
	_end_exam()
	return true


func _on_cheat_pressed() -> void:
	if not _running or _cheating or _done or not session.can_cheat():
		return
	_cheating = true
	var minigame := CheatMinigame.new()
	add_child(minigame)
	var outcome: Array = await minigame.finished
	minigame.queue_free()
	_cheating = false

	var success := bool(outcome[0])
	var was_caught := bool(outcome[1])
	if was_caught:
		session.apply_caught()
	elif success:
		session.apply_cheat_success()
		_feedback(Tr.t("Berhasil menyalin jawaban..."), true)
	if not _check_end():
		_show_question()
	_update_hud()


func _unhandled_key_input(event: InputEvent) -> void:
	if not _running or _cheating or _done or not event.is_pressed() or event.is_echo():
		return
	var key_event := event as InputEventKey
	if key_event == null:
		return
	var index := key_event.keycode - KEY_1
	if index >= 0 and index < 4:
		_on_option_pressed(index)
		get_viewport().set_input_as_handled()
		return
	index = key_event.keycode - KEY_A
	if index >= 0 and index < 4:
		_on_option_pressed(index)
		get_viewport().set_input_as_handled()


# ------------------------------------------------------------------ ending the exam

func _end_exam() -> void:
	_running = false
	var result := session.to_result()
	var title := Tr.t("Ujian selesai")
	var body := Tr.t("Benar: %d / %d") % [session.correct, ExamSession.QUESTION_COUNT]

	if session.caught:
		title = Tr.t("Ketahuan!")
		body = Tr.t("Guru menarik lembar jawabanmu.")
	elif session.passed():
		title = Tr.t("Waktunya mengumpulkan")
		body = Tr.t("Benar: %d / %d\nLembar jawaban dikumpulkan.") % [session.correct, ExamSession.QUESTION_COUNT]
	elif bool(result["time_up"]):
		title = Tr.t("Waktu habis")
		if session.tier == 1:
			body = Tr.t("Benar: %d / %d\nDani menghela napas pelan dan meletakkan pulpennya dengan rapi.") % [session.correct, ExamSession.QUESTION_COUNT]
		else:
			body = Tr.t("Benar: %d / %d\nPulpen berhenti. Waktu sudah habis.") % [session.correct, ExamSession.QUESTION_COUNT]
	elif bool(result["lives_out"]):
		title = Tr.t("Kesempatan habis")
		body = Tr.t("Benar: %d / %d\nTiga kesalahan sudah terlewati.") % [session.correct, ExamSession.QUESTION_COUNT]

	_show_result(title, body, result)
