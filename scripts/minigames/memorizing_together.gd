class_name MemorizingTogether
extends MinigameBase
## Belajar Bareng Rakha. Memory-match 4 pairs in 20 seconds. Rakha reveals one starting hint,
## but he never pretends to know: on a bad day (Wednesday) the hint is often wrong and he laughs about it.
## Rewards are fixed by GameState (Skill +10, Trust +6, Mood +2), so the result only reports performance.
## Result: {"pairs": int, "total": int}

const PAIR_COUNT := 4
const GRID_COLUMNS := 4
const TIME_LIMIT := 20.0
const HINT_REVEAL_TIME := 1.8
const MISMATCH_DELAY := 0.6
const BONUS_HINT_AT := 10.0

# Chance that Rakha's hint is wrong, per day (2 = Tuesday, 3 = Wednesday, 4 = Thursday).
# Trust >= 50 halves it.
const WRONG_HINT_CHANCE := {
	2: 0.25,
	3: 0.75,
	4: 0.25,
}

enum CardState { DOWN, UP, MATCHED }

var _cards: Array[Dictionary] = [] # {"pair": int, "text": String}
var _buttons: Array[Button] = []
var _states: Array[int] = []
var _flipped: Array[int] = []
var _matched_pairs: int = 0
var _time_left: float = TIME_LIMIT
var _running: bool = false
var _busy: bool = false
var _bonus_hint_given: bool = false

var _timer_label: Label
var _timer_bar: ProgressBar
var _rakha_line: Label
var _rakha_holder: Control
var _rakha_expression: String = ""


func _build() -> void:
	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 14)
	_content.add_child(column)

	column.add_child(_make_header(Tr.t("Memorizing Berdua"), Tr.t("Cocokkan pasangan rumus dalam 20 detik. Rakha bantu kasih petunjuk.")))

	var timer_row := HBoxContainer.new()
	timer_row.add_theme_constant_override("separation", 12)
	_timer_label = UITheme.make_label("20.0", 28, "accent")
	_timer_label.custom_minimum_size = Vector2(90, 0)
	_timer_bar = UITheme.style_bar(ProgressBar.new())
	_timer_bar.max_value = TIME_LIMIT
	_timer_bar.value = TIME_LIMIT
	_timer_bar.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_timer_bar.custom_minimum_size = Vector2(0, 22)
	timer_row.add_child(_timer_label)
	timer_row.add_child(_timer_bar)
	column.add_child(timer_row)

	var grid := GridContainer.new()
	grid.columns = GRID_COLUMNS
	grid.add_theme_constant_override("h_separation", 12)
	grid.add_theme_constant_override("v_separation", 12)
	grid.size_flags_vertical = Control.SIZE_EXPAND_FILL
	column.add_child(grid)

	_build_cards(grid)

	var rakha_row := HBoxContainer.new()
	rakha_row.add_theme_constant_override("separation", 14)
	column.add_child(rakha_row)

	_rakha_holder = Control.new()
	_rakha_holder.custom_minimum_size = Vector2(110, 110)
	rakha_row.add_child(_rakha_holder)
	_set_rakha_expression("Neutral")

	var bubble := UITheme.make_panel(12)
	bubble.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	rakha_row.add_child(bubble)
	_rakha_line = UITheme.make_label(Tr.t("Rakha: Siap? Aku bukain satu dulu ya."), 22)
	bubble.add_child(_rakha_line)

	_start_game()


func _build_cards(grid: GridContainer) -> void:
	var pairs := MathBank.pick_pairs(PAIR_COUNT)
	for i in pairs.size():
		_cards.append({"pair": i, "text": Tr.t(str(pairs[i]["front"]))})
		_cards.append({"pair": i, "text": Tr.t(str(pairs[i]["back"]))})
	_cards.shuffle()

	for index in _cards.size():
		var button := UITheme.make_button("?", Vector2(0, 110), 22)
		button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		button.size_flags_vertical = Control.SIZE_EXPAND_FILL
		button.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		button.pressed.connect(_on_card_pressed.bind(index))
		grid.add_child(button)
		_buttons.append(button)
		_states.append(CardState.DOWN)


func _start_game() -> void:
	_busy = true
	await get_tree().create_timer(0.6).timeout
	await _give_hint(_roll_hint_is_correct())
	_running = true
	_busy = false


func _roll_hint_is_correct() -> bool:
	var chance: float = WRONG_HINT_CHANCE.get(GameState.day, 0.0)
	if GameState.stats.is_close_to_rakha():
		chance *= 0.5
	return randf() >= chance


# Rakha opens two cards for a moment. A correct hint is a real pair; a wrong one is not.
func _give_hint(correct: bool) -> void:
	var pair := _find_hint_pair(correct)
	if pair.size() < 2:
		return
	var first: int = pair[0]
	var second: int = pair[1]

	_set_rakha_expression("Happy1" if correct else "Clueless")
	_rakha_line.text = Tr.t("Rakha: Nih, yang ini pasangan!") if correct else Tr.t("Rakha: Kayaknya ini pasangan deh... eh, yakin sih.")
	_reveal(first)
	_reveal(second)
	await get_tree().create_timer(HINT_REVEAL_TIME).timeout
	if _states[first] == CardState.UP:
		_hide(first)
	if _states[second] == CardState.UP:
		_hide(second)

	if correct:
		_rakha_line.text = Tr.t("Rakha: Sisanya kamu yang cari ya.")
	else:
		_set_rakha_expression("Laughing")
		_rakha_line.text = Tr.t("Rakha: Hahaha, salah. Maaf, otakku lagi error. Lanjut aja!")


func _find_hint_pair(correct: bool) -> Array[int]:
	var result: Array[int] = []
	var open_indexes: Array[int] = []
	for i in _cards.size():
		if _states[i] == CardState.DOWN:
			open_indexes.append(i)
	open_indexes.shuffle()
	if open_indexes.size() < 2:
		return result

	if correct:
		for a in open_indexes:
			for b in open_indexes:
				if a != b and int(_cards[a]["pair"]) == int(_cards[b]["pair"]):
					result.append(a)
					result.append(b)
					return result
	else:
		for a in open_indexes:
			for b in open_indexes:
				if a != b and int(_cards[a]["pair"]) != int(_cards[b]["pair"]):
					result.append(a)
					result.append(b)
					return result
	return result


func _process(delta: float) -> void:
	if not _running or _done:
		return
	_time_left = maxf(_time_left - delta, 0.0)
	_timer_label.text = "%.1f" % _time_left
	_timer_bar.value = _time_left

	# Trust 50+: Rakha gives a bonus (always correct) hint halfway through.
	if not _bonus_hint_given and GameState.stats.is_close_to_rakha() and _time_left <= BONUS_HINT_AT and not _busy:
		_bonus_hint_given = true
		_busy = true
		await _give_hint(true)
		_busy = false

	if _time_left <= 0.0:
		_end_game(false)


func _on_card_pressed(index: int) -> void:
	if not _running or _busy or _done:
		return
	if _states[index] != CardState.DOWN:
		return

	_reveal(index)
	_flipped.append(index)
	if _flipped.size() < 2:
		return

	_busy = true
	var first: int = _flipped[0]
	var second: int = _flipped[1]
	_flipped.clear()

	if int(_cards[first]["pair"]) == int(_cards[second]["pair"]):
		_states[first] = CardState.MATCHED
		_states[second] = CardState.MATCHED
		_buttons[first].modulate = Color(0.6, 1.0, 0.7)
		_buttons[second].modulate = Color(0.6, 1.0, 0.7)
		_matched_pairs += 1
		_busy = false
		if _matched_pairs >= PAIR_COUNT:
			_end_game(true)
	else:
		await get_tree().create_timer(MISMATCH_DELAY).timeout
		if _done:
			return
		_hide(first)
		_hide(second)
		_busy = false


func _reveal(index: int) -> void:
	_states[index] = CardState.UP
	_buttons[index].text = str(_cards[index]["text"])


func _hide(index: int) -> void:
	_states[index] = CardState.DOWN
	_buttons[index].text = "?"


func _set_rakha_expression(expression: String) -> void:
	if expression == _rakha_expression:
		return
	_rakha_expression = expression
	for child in _rakha_holder.get_children():
		child.queue_free()
	_rakha_holder.add_child(Art.make_character_view("Rakha", expression, Vector2(110, 110)))


func _end_game(all_matched: bool) -> void:
	_running = false
	var title := Tr.t("Semua cocok!") if all_matched else Tr.t("Waktu habis!")
	var body := Tr.t("Pasangan ditemukan: %d / %d\nRakha: \"Lumayan, ayo lanjut.\"") % [_matched_pairs, PAIR_COUNT]
	_show_result(title, body, {"pairs": _matched_pairs, "total": PAIR_COUNT})
