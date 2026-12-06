class_name WeekPlanner
extends Control
## Week Planner: shows the 12-slot schedule, Dani's stats and the activities for the current slot.
## Emits activity_chosen(activity) when the player picks one.

signal activity_chosen(activity: int)


## True for the extra Begadang session on Thursday night.
var extra_session: bool = false

var _chosen: bool = false


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP

	add_child(ThemedBackdrop.new())

	var margin := MarginContainer.new()
	margin.set_anchors_preset(Control.PRESET_FULL_RECT)
	margin.add_theme_constant_override("margin_left", 32)
	margin.add_theme_constant_override("margin_right", 32)
	margin.add_theme_constant_override("margin_top", 24)
	margin.add_theme_constant_override("margin_bottom", 24)
	add_child(margin)

	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 24)
	margin.add_child(row)

	var left := VBoxContainer.new()
	left.custom_minimum_size = Vector2(320, 0)
	left.add_theme_constant_override("separation", 14)
	row.add_child(left)
	left.add_child(StatPanel.new())
	left.add_child(_build_schedule())

	var right := VBoxContainer.new()
	right.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	right.add_theme_constant_override("separation", 10)
	row.add_child(right)
	_build_activity_column(right)


static func get_activity_order() -> Array[int]:
	var order: Array[int] = [
		GameState.Activity.STUDY_ALONE,
		GameState.Activity.STUDY_WITH_RAKHA,
		GameState.Activity.PRACTICE,
		GameState.Activity.STUDY_WITH_AI,
		GameState.Activity.REST,
		GameState.Activity.MAKE_CHEAT_SHEET,
	]
	return order


static func get_unlock_text(activity: int) -> String:
	if activity == GameState.Activity.STUDY_WITH_RAKHA:
		return Tr.t("Terbuka mulai Selasa")
	if activity == GameState.Activity.STUDY_WITH_AI or activity == GameState.Activity.MAKE_CHEAT_SHEET:
		return Tr.t("Terbuka mulai Rabu")
	return Tr.t("Terkunci")


func _build_schedule() -> Control:
	var panel := UITheme.make_panel(12)
	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 4)
	panel.add_child(column)
	column.add_child(UITheme.make_label(Tr.t("Jadwal Minggu Ini"), 20, "accent"))

	var grid := GridContainer.new()
	grid.columns = 4
	grid.add_theme_constant_override("h_separation", 8)
	grid.add_theme_constant_override("v_separation", 2)
	column.add_child(grid)

	for day in range(GameState.DAY_MONDAY, GameState.DAY_THURSDAY + 1):
		grid.add_child(_make_cell(Tr.t(GameState.DAY_NAMES[day]).substr(0, 3), "muted"))
	for slot_index in GameState.SLOTS_PER_DAY:
		for day in range(GameState.DAY_MONDAY, GameState.DAY_THURSDAY + 1):
			var logged := GameState.get_logged_activity(day, slot_index)
			var is_current := day == GameState.day and slot_index == GameState.slot and not extra_session
			var text := logged.substr(0, 9) if logged != "" else ("<<" if is_current else "-")
			grid.add_child(_make_cell(text, "accent" if is_current else "text"))
	return panel


func _make_cell(text: String, key: String) -> Label:
	var label := UITheme.make_label(text, 14, key)
	label.autowrap_mode = TextServer.AUTOWRAP_OFF
	label.clip_text = true
	label.custom_minimum_size = Vector2(66, 0)
	return label


func _build_activity_column(column: VBoxContainer) -> void:
	var header := GameState.get_day_name()
	var slot_text := Tr.t("Sesi Begadang (ekstra)") if extra_session else GameState.get_slot_name()
	column.add_child(UITheme.make_label("%s - %s" % [header, slot_text], 34, "accent"))

	var slot_number := (GameState.day - GameState.DAY_MONDAY) * GameState.SLOTS_PER_DAY + GameState.slot + 1
	var subtitle := Tr.t("Slot %d dari 12. Pilih satu aktivitas.") % slot_number
	if extra_session:
		subtitle = Tr.t("Satu sesi belajar tambahan. Energy Jumat akan berkurang.")
	column.add_child(UITheme.make_label(subtitle, 19, "muted"))

	var scroll := ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	column.add_child(scroll)

	var list := VBoxContainer.new()
	list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	list.add_theme_constant_override("separation", 10)
	scroll.add_child(list)

	for activity in get_activity_order():
		list.add_child(_make_activity_button(activity))


func _make_activity_button(activity: int) -> Button:
	var info: Dictionary = GameState.ACTIVITY_INFO[activity]
	var check := GameState.can_do_activity(activity)
	var allowed := bool(check["ok"])

	var text := Tr.t(str(info["name"]))
	if allowed:
		text += "\n%s\n%s" % [Tr.t(str(info["desc"])), Tr.t(str(info["cost"]))]
	elif GameState.is_activity_unlocked(activity):
		text += "\n%s" % check["reason"]
	else:
		text += "\n%s" % get_unlock_text(activity)

	var button := UITheme.make_button(text, Vector2(0, 92), 19)
	button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	button.alignment = HORIZONTAL_ALIGNMENT_LEFT
	button.disabled = not allowed
	button.pressed.connect(_on_activity_pressed.bind(activity))
	return button


func _on_activity_pressed(activity: int) -> void:
	if _chosen:
		return
	_chosen = true
	activity_chosen.emit(activity)
