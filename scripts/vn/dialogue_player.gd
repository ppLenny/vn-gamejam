class_name DialoguePlayer
extends Control
## Reusable visual-novel dialogue system.
##
## Usage:
##   var player := DialoguePlayer.new()
##   add_child(player)
##   player.play("day0")
##   await player.sequence_finished
##
## Story data lives in res://dialogue/story.json (see that file for the node format).
## Portraits and backgrounds come from Art, so missing artwork shows labelled placeholders.

signal sequence_finished(sequence_id: String)
signal menu_requested

const STORY_PATH := "res://dialogue/story.json"
const STORY_PATH_EN := "res://dialogue/story_en.json"
const SLOT_IDS: Array[String] = ["left", "center", "right"]
# Portraits are square slots (sprites are 2048x2048, figure cut at the waist on the bottom edge).
# The slot sits on the bottom of the screen; the text box draws over the cut-off lower part.
const PORTRAIT_HEIGHT_RATIO := 0.86
const PORTRAIT_MAX_WIDTH_RATIO := 0.5
const SLOT_CENTER_RATIO := {"left": 0.27, "center": 0.5, "right": 0.73}
const TEXTBOX_HEIGHT := 220.0
const SKIP_INTERVAL := 0.07
const SKIP_TYPING_MULTIPLIER := 12.0
const DIM_COLOR := Color(0.55, 0.55, 0.6, 1.0)
const AUTO_EXTRA_PER_CHAR := 0.02

static var _story_cache: Dictionary = {} # language -> story data

var _sequence_id: String = ""
var _nodes: Dictionary = {}
var _current: Dictionary = {}

var _full_text: String = ""
var _char_progress: float = 0.0
var _typing: bool = false
var _busy: bool = false
var _choices_active: bool = false
var _history_open: bool = false
var _finished: bool = false

var _auto: bool = false
var _skip: bool = false
var _auto_timer: float = 0.0
var _skip_timer: float = 0.0

var _history: Array[Dictionary] = []
var _slots: Dictionary = {}
var _speaker: String = ""

var _bg_holder: Control
var _stage: Control
var _fx_layer: Control
var _textbox: PanelContainer
var _name_label: Label
var _text_label: RichTextLabel
var _next_hint: Label
var _choices_box: VBoxContainer
var _day_label: Label
var _toast: Label
var _history_panel: PanelContainer
var _history_list: VBoxContainer
var _auto_button: Button
var _skip_button: Button
var _toast_tween: Tween


static func get_story() -> Dictionary:
	var language: String = GameSettings.language
	if _story_cache.has(language):
		return _story_cache[language]
	var path := STORY_PATH_EN if language == "en" else STORY_PATH
	# Loaded as a resource (not with FileAccess) so it also works in exported builds.
	var resource := load(path) as JSON
	if resource == null:
		push_error("Cannot load %s" % path)
		if path != STORY_PATH:
			return _load_fallback_story()
		return {}
	var data: Variant = resource.data
	if typeof(data) != TYPE_DICTIONARY:
		push_error("%s must contain a JSON object." % path)
		return {}
	_story_cache[language] = data
	return data


static func _load_fallback_story() -> Dictionary:
	var resource := load(STORY_PATH) as JSON
	if resource != null and typeof(resource.data) == TYPE_DICTIONARY:
		return resource.data
	return {}


static func has_sequence(sequence_id: String) -> bool:
	var sequences: Dictionary = get_story().get("sequences", {})
	return sequences.has(sequence_id)


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	gui_input.connect(_on_gui_input)
	resized.connect(_layout_slots)
	_build_ui()
	_layout_slots()
	set_process(false) # enabled only while typing, auto-playing or skipping


# ------------------------------------------------------------------ public API

func play(sequence_id: String) -> void:
	var sequences: Dictionary = DialoguePlayer.get_story().get("sequences", {})
	_sequence_id = sequence_id
	_finished = false
	if not sequences.has(sequence_id):
		push_warning("Dialogue sequence not found: '%s'" % sequence_id)
		_finish()
		return
	var sequence: Dictionary = sequences[sequence_id]
	_nodes = sequence.get("nodes", {})
	_clear_stage()
	_set_background_instant(str(sequence.get("bg", "neutral")))
	_go_to(str(sequence.get("start", "")))


# ------------------------------------------------------------------ UI construction

func _build_ui() -> void:
	_bg_holder = Control.new()
	_bg_holder.set_anchors_preset(Control.PRESET_FULL_RECT)
	_bg_holder.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_bg_holder)

	_stage = Control.new()
	_stage.set_anchors_preset(Control.PRESET_FULL_RECT)
	_stage.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_stage)
	for slot_id in SLOT_IDS:
		var holder := Control.new()
		holder.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_stage.add_child(holder)
		_slots[slot_id] = {"holder": holder, "character": "", "expression": "", "view": null}

	_fx_layer = Control.new()
	_fx_layer.set_anchors_preset(Control.PRESET_FULL_RECT)
	_fx_layer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_fx_layer)

	_build_textbox()
	_build_top_bar()

	_choices_box = VBoxContainer.new()
	_choices_box.set_anchors_preset(Control.PRESET_CENTER)
	_choices_box.grow_horizontal = Control.GROW_DIRECTION_BOTH
	_choices_box.grow_vertical = Control.GROW_DIRECTION_BOTH
	_choices_box.add_theme_constant_override("separation", 12)
	_choices_box.mouse_filter = Control.MOUSE_FILTER_PASS
	add_child(_choices_box)

	_toast = UITheme.make_label("", 26, "accent")
	_toast.autowrap_mode = TextServer.AUTOWRAP_OFF
	_toast.set_anchors_preset(Control.PRESET_CENTER_TOP)
	_toast.grow_horizontal = Control.GROW_DIRECTION_BOTH
	_toast.position.y = 70.0
	_toast.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_toast.modulate.a = 0.0
	_toast.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_toast)

	_build_history_panel()


func _build_textbox() -> void:
	_textbox = UITheme.make_panel(14)
	_textbox.set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
	_textbox.offset_left = 28.0
	_textbox.offset_right = -28.0
	_textbox.offset_bottom = -22.0
	_textbox.offset_top = -(22.0 + TEXTBOX_HEIGHT)
	_textbox.grow_vertical = Control.GROW_DIRECTION_BEGIN
	_textbox.mouse_filter = Control.MOUSE_FILTER_PASS
	add_child(_textbox)

	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 6)
	column.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_textbox.add_child(column)

	_name_label = UITheme.make_label("", 32, "accent")
	_name_label.autowrap_mode = TextServer.AUTOWRAP_OFF
	_name_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	column.add_child(_name_label)

	_text_label = RichTextLabel.new()
	_text_label.bbcode_enabled = false
	_text_label.scroll_active = false
	_text_label.fit_content = false
	_text_label.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_text_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_text_label.add_theme_font_size_override("normal_font_size", 28)
	_text_label.add_theme_color_override("default_color", UITheme.color("text"))
	column.add_child(_text_label)

	_next_hint = UITheme.make_label("v", 20, "muted")
	_next_hint.autowrap_mode = TextServer.AUTOWRAP_OFF
	_next_hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_next_hint.mouse_filter = Control.MOUSE_FILTER_IGNORE
	column.add_child(_next_hint)


func _build_top_bar() -> void:
	_day_label = UITheme.make_label("", 24, "text")
	_day_label.autowrap_mode = TextServer.AUTOWRAP_OFF
	_day_label.position = Vector2(20.0, 14.0)
	_day_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_day_label)

	var bar := HBoxContainer.new()
	bar.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	bar.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	bar.offset_right = -20.0
	bar.offset_top = 12.0
	bar.add_theme_constant_override("separation", 8)
	bar.mouse_filter = Control.MOUSE_FILTER_PASS
	add_child(bar)

	var history_button := UITheme.make_button(Tr.t("Riwayat"), Vector2(96, 38), 17)
	history_button.pressed.connect(_toggle_history)
	bar.add_child(history_button)

	_auto_button = UITheme.make_button("Auto", Vector2(80, 38), 17)
	_auto_button.toggle_mode = true
	_auto_button.toggled.connect(_on_auto_toggled)
	bar.add_child(_auto_button)

	_skip_button = UITheme.make_button("Skip", Vector2(80, 38), 17)
	_skip_button.toggle_mode = true
	_skip_button.toggled.connect(_on_skip_toggled)
	bar.add_child(_skip_button)

	var menu_button := UITheme.make_button("Menu", Vector2(80, 38), 17)
	menu_button.pressed.connect(func() -> void: menu_requested.emit())
	bar.add_child(menu_button)


func _build_history_panel() -> void:
	_history_panel = UITheme.make_panel(14)
	_history_panel.set_anchors_preset(Control.PRESET_FULL_RECT)
	_history_panel.offset_left = 90.0
	_history_panel.offset_right = -90.0
	_history_panel.offset_top = 60.0
	_history_panel.offset_bottom = -60.0
	_history_panel.visible = false
	_history_panel.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(_history_panel)

	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 10)
	_history_panel.add_child(column)

	column.add_child(UITheme.make_label(Tr.t("Riwayat Dialog"), 26, "accent"))

	var scroll := ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	column.add_child(scroll)

	_history_list = VBoxContainer.new()
	_history_list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_history_list.add_theme_constant_override("separation", 10)
	scroll.add_child(_history_list)

	var close_button := UITheme.make_button(Tr.t("Tutup"), Vector2(140, 42), 18)
	close_button.pressed.connect(_toggle_history)
	column.add_child(close_button)


# ------------------------------------------------------------------ flow

func _go_to(node_id: String) -> void:
	_clear_choices()
	_refresh_nodes() # picks up a language change made from the pause menu
	if node_id == "" or not _nodes.has(node_id):
		if node_id != "":
			push_warning("Dialogue node not found: '%s' in '%s'" % [node_id, _sequence_id])
		_finish()
		return
	var raw: Dictionary = _nodes[node_id]
	_current = _resolve(raw)
	_apply_node(_current)


func _refresh_nodes() -> void:
	var sequences: Dictionary = DialoguePlayer.get_story().get("sequences", {})
	if sequences.has(_sequence_id):
		var sequence: Dictionary = sequences[_sequence_id]
		var fresh: Dictionary = sequence.get("nodes", {})
		if not fresh.is_empty():
			_nodes = fresh


func _resolve(raw: Dictionary) -> Dictionary:
	var node: Dictionary = raw.duplicate(true)
	var variants: Array = raw.get("variants", [])
	for variant in variants:
		var variant_data: Dictionary = variant
		if GameState.check_condition(str(variant_data.get("if", ""))):
			for key in variant_data.keys():
				if key != "if":
					node[key] = variant_data[key]
			break
	return node


func _apply_node(node: Dictionary) -> void:
	_busy = true

	if node.has("bg"):
		await _change_background(str(node["bg"]))
	if node.has("show") or node.has("hide"):
		_update_stage(node)

	if node.has("effects"):
		var effects: Dictionary = node["effects"]
		GameState.apply_effects(effects)
		_show_effect_toast(effects)

	var fx := str(node.get("fx", ""))
	if fx != "":
		await _run_fx(fx, node)

	_show_text(node)
	_busy = false

	var choices: Array = node.get("choices", [])
	if not choices.is_empty():
		_show_choices(choices)


func _next() -> void:
	if bool(_current.get("end", false)) or not _current.has("next"):
		_finish()
	else:
		_go_to(str(_current["next"]))


func _finish() -> void:
	if _finished:
		return
	_finished = true
	_skip = false
	_auto = false
	if _skip_button != null:
		_skip_button.set_pressed_no_signal(false)
		_auto_button.set_pressed_no_signal(false)
	sequence_finished.emit.call_deferred(_sequence_id)


func _advance() -> void:
	if _busy or _choices_active or _history_open or _finished:
		return
	if _typing:
		_complete_typing()
		return
	_next()


# ------------------------------------------------------------------ text

func _show_text(node: Dictionary) -> void:
	var speaker := str(node.get("name", ""))
	_speaker = speaker
	_full_text = str(node.get("text", ""))

	_name_label.text = Tr.t(speaker)
	_name_label.visible = speaker != ""
	if speaker != "":
		_name_label.add_theme_color_override("font_color", Art.character_color(speaker).lightened(0.35))

	var narration := speaker == ""
	_text_label.add_theme_color_override("default_color", UITheme.color("muted" if narration else "text"))
	_text_label.text = _full_text
	_text_label.visible_ratio = 0.0
	_char_progress = 0.0
	_typing = _full_text != ""
	_next_hint.visible = false
	_auto_timer = 0.0
	set_process(true)

	if _full_text != "":
		_history.append({"name": speaker, "text": _full_text})
	_day_label.text = "%s - %s" % [GameState.get_day_name(), GameState.get_slot_name()] if GameState.is_prep_day() else GameState.get_day_name()
	_update_speaker_focus(node)


func _complete_typing() -> void:
	_typing = false
	_text_label.visible_ratio = 1.0
	_next_hint.visible = not _choices_active


func _process(delta: float) -> void:
	if not (_typing or _auto or _skip):
		set_process(false)
		return

	if _typing:
		var speed := GameSettings.text_speed * (SKIP_TYPING_MULTIPLIER if _skip else 1.0)
		_char_progress += speed * delta
		var total := maxf(float(_full_text.length()), 1.0)
		_text_label.visible_ratio = clampf(_char_progress / total, 0.0, 1.0)
		if _char_progress >= total:
			_complete_typing()
		return

	if _busy or _choices_active or _history_open or _finished:
		return

	if _auto:
		_auto_timer += delta
		var wait := GameSettings.auto_delay + float(_full_text.length()) * AUTO_EXTRA_PER_CHAR
		if _auto_timer >= wait:
			_auto_timer = 0.0
			_next()
	elif _skip:
		_skip_timer += delta
		if _skip_timer >= SKIP_INTERVAL:
			_skip_timer = 0.0
			_next()


# ------------------------------------------------------------------ choices

func _show_choices(choices: Array) -> void:
	_choices_active = true
	_next_hint.visible = false
	if _skip:
		_skip = false
		_skip_button.set_pressed_no_signal(false)
	_auto_timer = 0.0

	for choice in choices:
		var data: Dictionary = choice
		if not GameState.check_condition(str(data.get("if", ""))):
			continue
		var button := UITheme.make_button(str(data.get("text", "...")), Vector2(520, 52), 20)
		button.pressed.connect(_on_choice_pressed.bind(data))
		_choices_box.add_child(button)


func _clear_choices() -> void:
	_choices_active = false
	for child in _choices_box.get_children():
		child.queue_free()


func _on_choice_pressed(choice: Dictionary) -> void:
	if not _choices_active:
		return
	_history.append({"name": "Pilihan", "text": str(choice.get("text", ""))})
	if choice.has("effects"):
		var effects: Dictionary = choice["effects"]
		GameState.apply_effects(effects)
		_show_effect_toast(effects)
	_clear_choices()
	var next_id := str(choice.get("next", ""))
	_go_to(next_id)


# ------------------------------------------------------------------ stage (portraits)

func _clear_stage() -> void:
	for slot_id in SLOT_IDS:
		_set_slot(slot_id, "", "", false)


func _update_stage(node: Dictionary) -> void:
	var hide_value: Variant = node.get("hide", null)
	if typeof(hide_value) == TYPE_STRING and str(hide_value) == "all":
		_clear_stage()
	elif typeof(hide_value) == TYPE_ARRAY:
		var hide_list: Array = hide_value
		for slot_id in hide_list:
			_set_slot(str(slot_id), "", "", true)

	var show_data: Dictionary = node.get("show", {})
	for slot_id in show_data.keys():
		var entry := str(show_data[slot_id])
		var parts := entry.split(":")
		var character := parts[0]
		var expression := parts[1] if parts.size() > 1 else Art.DEFAULT_EXPRESSION
		_set_slot(str(slot_id), character, expression, true)


func _update_speaker_focus(node: Dictionary) -> void:
	var speaker := str(node.get("name", ""))
	var expression := str(node.get("expr", ""))
	for slot_id in SLOT_IDS:
		var slot: Dictionary = _slots[slot_id]
		var character := str(slot["character"])
		if character == "":
			continue
		if character == speaker and expression != "":
			_set_slot(slot_id, character, expression, false)
		var view: Control = slot["view"]
		if view == null:
			continue
		var target := Color.WHITE if (speaker == "" or character == speaker) else DIM_COLOR
		create_tween().tween_property(view, "modulate", target, 0.15)


func _set_slot(slot_id: String, character: String, expression: String, animate: bool) -> void:
	if not _slots.has(slot_id):
		return
	var slot: Dictionary = _slots[slot_id]
	var holder: Control = slot["holder"]
	var old_view: Control = slot["view"]

	if character == "":
		if old_view != null:
			old_view.queue_free()
		slot["view"] = null
		slot["character"] = ""
		slot["expression"] = ""
		return

	if str(slot["character"]) == character and str(slot["expression"]) == expression and old_view != null:
		return

	var is_new := str(slot["character"]) != character
	if old_view != null:
		old_view.queue_free()
	var view := Art.make_portrait(character, expression)
	holder.add_child(view)
	slot["view"] = view
	slot["character"] = character
	slot["expression"] = expression
	if animate and is_new:
		holder.modulate.a = 0.0
		create_tween().tween_property(holder, "modulate:a", 1.0, 0.25)


func _layout_slots() -> void:
	if _slots.is_empty():
		return
	var slot_size := minf(size.y * PORTRAIT_HEIGHT_RATIO, size.x * PORTRAIT_MAX_WIDTH_RATIO)
	for slot_id in SLOT_IDS:
		var slot: Dictionary = _slots[slot_id]
		var holder: Control = slot["holder"]
		holder.size = Vector2(slot_size, slot_size)
		holder.position = Vector2(size.x * float(SLOT_CENTER_RATIO[slot_id]) - slot_size * 0.5, size.y - slot_size)


# ------------------------------------------------------------------ background

func _set_background_instant(background_id: String) -> void:
	for child in _bg_holder.get_children():
		child.queue_free()
	_bg_holder.add_child(Art.make_background(background_id))


func _change_background(background_id: String) -> void:
	await Transition.cut(func() -> void: _set_background_instant(background_id))


# ------------------------------------------------------------------ effects feedback

func _show_effect_toast(effects: Dictionary) -> void:
	const LABELS := {
		"skill": "Skill", "energy": "Energy", "mood": "Mood",
		"integrity": "Integrity", "trust": "Trust",
	}
	var parts: Array[String] = []
	for key in LABELS.keys():
		if effects.has(key):
			var amount := int(effects[key])
			if amount != 0:
				parts.append("%s %+d" % [LABELS[key], amount])
	if bool(effects.get("borrowed_ai", false)):
		parts.append(Tr.t("Skill +%d (pinjaman)") % GameState.AI_BORROWED_GAIN)
	if parts.is_empty():
		return
	_toast.text = "  ".join(PackedStringArray(parts))
	if _toast_tween:
		_toast_tween.kill()
	_toast.modulate.a = 1.0
	_toast_tween = create_tween()
	_toast_tween.tween_interval(1.6)
	_toast_tween.tween_property(_toast, "modulate:a", 0.0, 0.5)


# ------------------------------------------------------------------ special effects

func _run_fx(fx: String, node: Dictionary) -> void:
	match fx:
		"lumen_solve":
			await _fx_lumen_solve(str(node.get("fx_text", "")))
		"notice":
			_fx_notice(str(node.get("fx_text", "")))


# Day 0: Lumen solves a hard problem instantly and the score climbs. Deliberately satisfying.
func _fx_lumen_solve(question_text: String) -> void:
	var panel := UITheme.make_panel(16)
	panel.set_anchors_preset(Control.PRESET_CENTER)
	panel.grow_horizontal = Control.GROW_DIRECTION_BOTH
	panel.grow_vertical = Control.GROW_DIRECTION_BOTH
	panel.custom_minimum_size = Vector2(560, 230)
	panel.modulate.a = 0.0
	_fx_layer.add_child(panel)

	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 10)
	panel.add_child(column)

	column.add_child(UITheme.make_label("LUMEN", 26, "accent"))
	var question := UITheme.make_label(question_text if question_text != "" else Tr.t("Soal: integral dari 0 sampai 3 dari 2x dx"), 22)
	column.add_child(question)
	var status := UITheme.make_label("Menghitung...", 22, "muted")
	column.add_child(status)
	var score := UITheme.make_label(Tr.t("SKOR  0"), 28, "good")
	column.add_child(score)

	var fade_in := create_tween()
	fade_in.tween_property(panel, "modulate:a", 1.0, 0.2)
	await get_tree().create_timer(0.7).timeout

	status.text = Tr.t("Selesai dalam 0.01 detik. Jawaban: 9")
	status.add_theme_color_override("font_color", UITheme.color("good"))
	var counter := create_tween()
	counter.tween_method(func(value: float) -> void: score.text = Tr.t("SKOR  %d") % int(value), 0.0, 120.0, 0.7)
	await counter.finished
	await get_tree().create_timer(0.5).timeout

	var fade_out := create_tween()
	fade_out.tween_property(panel, "modulate:a", 0.0, 0.25)
	await fade_out.finished
	panel.queue_free()


func _fx_notice(text: String) -> void:
	var banner := UITheme.make_panel(12)
	banner.set_anchors_preset(Control.PRESET_CENTER_TOP)
	banner.grow_horizontal = Control.GROW_DIRECTION_BOTH
	banner.position.y = -80.0
	var label := UITheme.make_label(text if text != "" else "Pemberitahuan", 22, "accent")
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	# Single line: an autowrapping label in a shrink-to-fit banner gets squeezed to one letter per line.
	label.autowrap_mode = TextServer.AUTOWRAP_OFF
	banner.custom_minimum_size = Vector2(360, 0)
	banner.mouse_filter = Control.MOUSE_FILTER_IGNORE
	banner.add_child(label)
	_fx_layer.add_child(banner)

	var tween := create_tween()
	tween.tween_property(banner, "position:y", 110.0, 0.35).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tween.tween_interval(3.0)
	tween.tween_property(banner, "modulate:a", 0.0, 0.4)
	tween.tween_callback(banner.queue_free)


# ------------------------------------------------------------------ history / toggles / input

func _toggle_history() -> void:
	_history_open = not _history_open
	_history_panel.visible = _history_open
	if not _history_open:
		return
	for child in _history_list.get_children():
		child.queue_free()
	for entry in _history:
		var line: Dictionary = entry
		var speaker := str(line["name"])
		var row := UITheme.make_label(("%s: %s" % [speaker, line["text"]]) if speaker != "" else str(line["text"]), 19)
		row.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		_history_list.add_child(row)


func _on_auto_toggled(pressed: bool) -> void:
	_auto = pressed
	set_process(true)
	_auto_timer = 0.0
	if pressed and _skip:
		_skip = false
		_skip_button.set_pressed_no_signal(false)


func _on_skip_toggled(pressed: bool) -> void:
	_skip = pressed
	set_process(true)
	_skip_timer = 0.0
	if pressed and _auto:
		_auto = false
		_auto_button.set_pressed_no_signal(false)


func _on_gui_input(event: InputEvent) -> void:
	if event is InputEventMouseButton:
		var mouse_event := event as InputEventMouseButton
		if mouse_event.pressed and mouse_event.button_index == MOUSE_BUTTON_LEFT:
			_advance()
			accept_event()


func _unhandled_key_input(event: InputEvent) -> void:
	if not event.is_pressed() or event.is_echo():
		return
	if _history_open:
		if event.is_action("ui_cancel"):
			_toggle_history()
			get_viewport().set_input_as_handled()
		return
	if event.is_action("ui_accept"):
		_advance()
		get_viewport().set_input_as_handled()
	elif event.is_action("ui_cancel"):
		menu_requested.emit()
		get_viewport().set_input_as_handled()
