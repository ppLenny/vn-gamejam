class_name FlashcardMatch
extends MinigameBase
## Belajar Sendiri / Latihan Soal. Five rounds: match a formula or concept with its correct application.
## Stars: 0 mistakes = 3, 1-2 mistakes = 2, 3+ mistakes = 1.
## Result: {"stars": int, "mistakes": int}

const ROUNDS := 5
const ANSWER_COUNT := 4
const NEXT_ROUND_DELAY := 0.9
## "study" = Belajar Sendiri (basic cards), "practice" = Latihan Soal (harder cards). Set before adding to the tree.
var mode: String = "study"

var _cards: Array[Dictionary] = []
var _round_index: int = 0
var _mistakes: int = 0
var _round: Dictionary = {}
var _locked: bool = false

var _round_label: Label
var _mistake_label: Label
var _question_label: Label
var _feedback_label: Label
var _answer_buttons: Array[Button] = []


static func calculate_stars(mistakes: int) -> int:
	if mistakes <= 0:
		return 3
	if mistakes <= 2:
		return 2
	return 1


func _build() -> void:
	_cards = MathBank.pick_cards(1 if mode == "study" else 2, ROUNDS)

	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 16)
	_content.add_child(column)

	var title := Tr.t("Flashcard Match - Belajar Sendiri") if mode == "study" else Tr.t("Flashcard Match - Latihan Soal")
	column.add_child(_make_header(title, Tr.t("Cocokkan rumus atau konsep dengan penerapannya. Tekan 1-4 atau klik kartu.")))

	var status_row := HBoxContainer.new()
	_round_label = UITheme.make_label("", 22)
	_round_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_mistake_label = UITheme.make_label("", 22, "bad")
	# make_label() wraps text; in a row that squeezes the label to one letter per line, so wrapping is off here.
	for status_label in [_round_label, _mistake_label]:
		status_label.autowrap_mode = TextServer.AUTOWRAP_OFF
	_mistake_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	status_row.add_child(_round_label)
	status_row.add_child(_mistake_label)
	column.add_child(status_row)

	var question_panel := UITheme.make_panel(14)
	question_panel.size_flags_vertical = Control.SIZE_EXPAND_FILL
	column.add_child(question_panel)
	_question_label = UITheme.make_label("", 38)
	_question_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_question_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	question_panel.add_child(_question_label)

	_feedback_label = UITheme.make_label(" ", 20, "muted")
	_feedback_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	column.add_child(_feedback_label)

	var answers_row := HBoxContainer.new()
	answers_row.add_theme_constant_override("separation", 14)
	column.add_child(answers_row)
	for i in ANSWER_COUNT:
		var button := UITheme.make_button("", Vector2(0, 150), 22)
		button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		button.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		button.pressed.connect(_on_answer_pressed.bind(i))
		answers_row.add_child(button)
		_answer_buttons.append(button)

	_start_round()


func _start_round() -> void:
	_locked = false
	_round = MathBank.build_round(_cards[_round_index])
	_round_label.text = Tr.t("Ronde %d / %d") % [_round_index + 1, ROUNDS]
	_update_mistake_label()
	_question_label.text = str(_round["prompt"])
	_feedback_label.text = " "
	var options: Array = _round["options"]
	for i in ANSWER_COUNT:
		var button := _answer_buttons[i]
		button.text = "%d.  %s" % [i + 1, options[i]]
		button.disabled = false
		button.modulate = Color.WHITE


func _update_mistake_label() -> void:
	_mistake_label.text = Tr.t("Salah: %d") % _mistakes


func _on_answer_pressed(index: int) -> void:
	if _locked or _done:
		return
	var button := _answer_buttons[index]
	if button.disabled:
		return

	if index == int(_round["correct"]):
		_locked = true
		button.modulate = Color(0.55, 1.0, 0.65)
		_feedback_label.text = Tr.t("Benar!")
		_feedback_label.add_theme_color_override("font_color", UITheme.color("good"))
		await get_tree().create_timer(NEXT_ROUND_DELAY).timeout
		_round_index += 1
		if _round_index >= ROUNDS:
			_finish()
		else:
			_start_round()
	else:
		_mistakes += 1
		button.disabled = true
		button.modulate = Color(1.0, 0.5, 0.55)
		_feedback_label.text = Tr.t("Belum tepat, coba lagi.")
		_feedback_label.add_theme_color_override("font_color", UITheme.color("bad"))
		_update_mistake_label()


func _finish() -> void:
	var stars := calculate_stars(_mistakes)
	var star_text := "★".repeat(stars) + "☆".repeat(3 - stars)
	var body := Tr.t("%s\nKesalahan: %d") % [star_text, _mistakes]
	_show_result(Tr.t("Selesai!"), body, {"stars": stars, "mistakes": _mistakes})


func _unhandled_key_input(event: InputEvent) -> void:
	if not event.is_pressed() or event.is_echo():
		return
	var key_event := event as InputEventKey
	if key_event == null:
		return
	var index := key_event.keycode - KEY_1
	if index >= 0 and index < ANSWER_COUNT:
		_on_answer_pressed(index)
		get_viewport().set_input_as_handled()
