extends Control
## Runs one playthrough: Day 0 -> Monday..Thursday (3 slots each) -> Friday exam -> ending -> epilogue.
## Screens (dialogue, planner, minigames, exam) are created in code and awaited one after another.

const MAIN_MENU_SCENE := "res://scenes/main_menu.tscn"
const GAME_SCENE := "res://scenes/game.tscn"

var _pause_menu: PauseMenu


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(ThemedBackdrop.new())

	_pause_menu = PauseMenu.new()
	_pause_menu.resume_requested.connect(_close_pause)
	_pause_menu.save_requested.connect(GameState.save_game)
	_pause_menu.main_menu_requested.connect(_go_to_menu)
	add_child(_pause_menu)

	_run_game()


# ------------------------------------------------------------------ main flow

func _run_game() -> void:
	GameState.resume_from_save = false

	if GameState.day == GameState.DAY_SUNDAY:
		Music.play("menu") # Day 0 keeps the bright menu theme: Lumen is still online
		await _play("day0")
		GameState.day = GameState.DAY_MONDAY
		GameState.slot = 0
		GameState.time_changed.emit()

	Music.play("school") # the week without AI

	while GameState.is_prep_day():
		await _run_day()

	await _run_exam_day()


func _run_day() -> void:
	var day_id := GameState.day
	var morning_flag := "morning_%d" % day_id
	if not GameState.has_flag(morning_flag):
		await _play("day%d_morning" % day_id)
		GameState.set_flag(morning_flag)

	while true:
		GameState.save_game() # checkpoint at the start of every slot
		await _run_slot(false)

		var after_flag := "after_%d_%d" % [day_id, GameState.slot]
		if not GameState.has_flag(after_flag):
			GameState.set_flag(after_flag)
			await _play("day%d_after%d" % [day_id, GameState.slot])

		if GameState.advance_slot():
			break

	await _play("day%d_night" % day_id)

	if day_id == GameState.DAY_THURSDAY and GameState.begadang:
		await _run_slot(true)

	var summary := GameState.sleep_and_start_next_day()
	await _show_card(Tr.t("Malam berlalu"), _format_sleep(summary))


func _run_slot(extra_session: bool) -> void:
	var planner := WeekPlanner.new()
	planner.extra_session = extra_session
	_add_screen(planner)
	var activity: int = await planner.activity_chosen
	planner.queue_free()

	var minigame_result: Dictionary = {}
	if activity == GameState.Activity.STUDY_ALONE:
		var game := FlashcardMatch.new()
		game.mode = "study"
		minigame_result = await _run_minigame_with_music(game)
	elif activity == GameState.Activity.PRACTICE:
		var game := FlashcardMatch.new()
		game.mode = "practice"
		minigame_result = await _run_minigame_with_music(game)
	elif activity == GameState.Activity.STUDY_WITH_RAKHA:
		minigame_result = await _run_minigame_with_music(MemorizingTogether.new())
	elif activity == GameState.Activity.STUDY_WITH_AI:
		minigame_result = await _run_minigame_with_music(CrossingRoad.new())

	var stars := int(minigame_result.get("stars", 2))
	if not extra_session:
		GameState.log_activity(activity)
	var outcome := GameState.perform_activity(activity, stars)

	var info: Dictionary = GameState.ACTIVITY_INFO[activity]
	var body := "%s\n\n%s" % [_pick_vignette(activity), _format_delta(outcome)]
	await _show_card(str(info["name"]), body)


func _run_exam_day() -> void:
	await _play("day5_morning")

	var exam := ExamScreen.new()
	var result: Dictionary = await _run_minigame_with_music(exam)
	GameState.exam_result = result
	GameState.ending = GameState.determine_ending(result)
	var key := GameState.ending_key()

	await _play("ending_" + key)

	var title_card := EndingScreen.new()
	await _run_minigame(title_card)

	await _play("epilogue_" + key)

	var final_card := EndingScreen.new()
	final_card.final_mode = true
	var choice: Dictionary = await _run_minigame(final_card)
	GameState.delete_save()
	get_tree().paused = false
	if str(choice.get("action", "menu")) == "replay":
		GameState.reset()
		Transition.change_scene(GAME_SCENE)
	else:
		Transition.change_scene(MAIN_MENU_SCENE)


# ------------------------------------------------------------------ helpers

func _play(sequence_id: String) -> void:
	if not DialoguePlayer.has_sequence(sequence_id):
		return
	var player := DialoguePlayer.new()
	player.menu_requested.connect(_open_pause)
	_add_screen(player)
	player.play(sequence_id)
	await player.sequence_finished
	player.queue_free()


func _run_minigame(screen: MinigameBase) -> Dictionary:
	_add_screen(screen)
	var result: Dictionary = await screen.finished
	screen.queue_free()
	return result


# Minigames and the exam get the livelier track; story, planner and ending cards go back to the quiet one.
func _run_minigame_with_music(screen: MinigameBase) -> Dictionary:
	Music.play("play")
	var result: Dictionary = await _run_minigame(screen)
	Music.play("school")
	return result


func _show_card(title: String, body: String) -> void:
	var card := SlotResult.new()
	card.title_text = title
	card.body_text = body
	await _run_minigame(card)


# Keeps the pause menu above every other screen.
func _add_screen(screen: Control) -> void:
	add_child(screen)
	move_child(_pause_menu, get_child_count() - 1)


func _pick_vignette(activity: int) -> String:
	var info: Dictionary = GameState.ACTIVITY_INFO[activity]
	var vignettes: Dictionary = DialoguePlayer.get_story().get("vignettes", {})
	var key := _activity_key(activity)
	var options: Array = vignettes.get(key, [])
	var matching: Array[String] = []
	for entry in options:
		var data: Dictionary = entry
		if GameState.check_condition(str(data.get("if", ""))):
			matching.append(str(data.get("text", "")))
	if matching.is_empty():
		return Tr.t(str(info["name"]))
	return matching[randi() % matching.size()]


func _activity_key(activity: int) -> String:
	if activity == GameState.Activity.STUDY_ALONE:
		return "study_alone"
	if activity == GameState.Activity.STUDY_WITH_RAKHA:
		return "study_rakha"
	if activity == GameState.Activity.PRACTICE:
		return "practice"
	if activity == GameState.Activity.STUDY_WITH_AI:
		return "study_ai"
	if activity == GameState.Activity.REST:
		return "rest"
	return "cheat_sheet"


func _format_delta(outcome: Dictionary) -> String:
	var delta: Dictionary = outcome["delta"]
	var labels := [["skill", "Skill"], ["energy", "Energy"], ["mood", "Mood"], ["integrity", "Integrity"], ["trust", "Trust"]]
	var parts: Array[String] = []
	for pair in labels:
		var amount := int(delta.get(pair[0], 0))
		if amount != 0:
			parts.append("%s %+d" % [pair[1], amount])
	var text := "   ".join(PackedStringArray(parts)) if not parts.is_empty() else Tr.t("Tidak ada perubahan.")
	if bool(outcome.get("penalized", false)):
		text += Tr.t("\n(Energi atau Mood rendah: hasil belajar separuh.)")
	return text


func _format_sleep(summary: Dictionary) -> String:
	var energy_change := int(summary["energy_change"])
	var text := "Energy %+d" % energy_change
	if bool(summary["begadang"]):
		text += Tr.t(" (begadang)")
	var lost := int(summary["borrowed_lost"])
	if lost > 0:
		text += Tr.t("\nSkill pinjaman dari AI hilang: -%d") % lost
	text += Tr.t("\n\nHari berikutnya: %s") % GameState.get_day_name()
	return text


# ------------------------------------------------------------------ pause

func _open_pause() -> void:
	if _pause_menu.is_open():
		return
	_pause_menu.open(GameState.is_prep_day())
	get_tree().paused = true


func _close_pause() -> void:
	_pause_menu.close()
	get_tree().paused = false


func _go_to_menu() -> void:
	get_tree().paused = false
	Transition.change_scene(MAIN_MENU_SCENE)


func _unhandled_key_input(event: InputEvent) -> void:
	if event.is_pressed() and not event.is_echo() and event.is_action("ui_cancel"):
		_open_pause()
		get_viewport().set_input_as_handled()
