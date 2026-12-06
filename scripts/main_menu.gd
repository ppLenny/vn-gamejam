extends Control
## Main menu: Start Game, Continue (only if a save exists), Settings, Credits, Quit.
## Uses the supplied notebook-desk art; buttons without art are plain neutral boxes.

<<<<<<< Updated upstream
const GAME_SCENE_PATH := "res://scenes/game.tscn"
=======
# Scene yang dibuka saat tombol Play ditekan.
# Sementara memakai scenes/control.tscn yang sudah ada di project.
# Ganti ke scene gameplay/VN yang sebenarnya nanti.
const GAME_SCENE_PATH := "res://scenes/main.tscn"
>>>>>>> Stashed changes

const ART_DIR := "res://assets/main_menu/"
const MUSIC_PATH := "res://assets/audio/MAINTHEME.mp3"
const DESIGN_SIZE := Vector2(1920.0, 1080.0)
# Button rects measured from the supplied 1920x1080 layers.
const START_RECT := Rect2(514.0, 476.0, 476.0, 166.0)
const QUIT_RECT := Rect2(505.0, 678.0, 469.0, 176.0)
# Continue / Settings / Credits row: centred on the Start/Quit buttons (their art is centred at x ~ 746), below Quit.
const SECONDARY_CENTER_X := 746.0
const SECONDARY_TOP := 892.0
const SECONDARY_SIZE := Vector2(160.0, 64.0)
const SECONDARY_GAP := 12.0

var _continue_button: Button
var _stage: Control


func _ready() -> void:
	GameState.reset()
	# The menu sits on the notebook artwork, so its overlays (Settings, Credits) use the paper look.
	UITheme.paper_override = 1.0
	Art.preload_characters()
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)

	# Neutral letterbox colour behind the 1920x1080 design canvas.
	var letterbox := ColorRect.new()
	letterbox.color = Color(0.18, 0.18, 0.18)
	letterbox.set_anchors_preset(Control.PRESET_FULL_RECT)
	letterbox.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(letterbox)

	# Everything is placed in 1920x1080 art coordinates and the whole stage is scaled to fit.
	_stage = Control.new()
	_stage.size = DESIGN_SIZE
	_stage.custom_minimum_size = DESIGN_SIZE
	add_child(_stage)
	resized.connect(_fit_stage)

	var background := TextureRect.new()
	background.texture = load(ART_DIR + "menu_background.png") as Texture2D
	background.size = DESIGN_SIZE
	background.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	background.stretch_mode = TextureRect.STRETCH_SCALE
	background.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_stage.add_child(background)
	if background.texture == null:
		_stage.add_child(_placeholder_box("[ MISSING: menu_background.png ]", Rect2(Vector2.ZERO, DESIGN_SIZE)))

	# Start / Quit use the supplied button art (transparent full-canvas layers cropped to the button rect).
	_add_art_button("menu_start.png", START_RECT, _on_start_pressed)
	_add_art_button("menu_quit.png", QUIT_RECT, _on_quit_pressed)

	# Continue / Settings / Credits have no art yet: plain neutral boxes under Quit, inside the notebook page.
	var row_width := SECONDARY_SIZE.x * 3.0 + SECONDARY_GAP * 2.0
	var x := SECONDARY_CENTER_X - row_width * 0.5
	_continue_button = _add_box_button("Continue", Vector2(x, SECONDARY_TOP), _on_continue_pressed)
	_continue_button.disabled = not GameState.has_save()
	x += SECONDARY_SIZE.x + SECONDARY_GAP
	_add_box_button("Settings", Vector2(x, SECONDARY_TOP), _on_settings_pressed)
	x += SECONDARY_SIZE.x + SECONDARY_GAP
	_add_box_button("Credits", Vector2(x, SECONDARY_TOP), _on_credits_pressed)

	_play_music()
	_fit_stage()


func _exit_tree() -> void:
	UITheme.paper_override = -1.0


func _fit_stage() -> void:
	if _stage == null:
		return
	var factor := minf(size.x / DESIGN_SIZE.x, size.y / DESIGN_SIZE.y)
	_stage.scale = Vector2(factor, factor)
	_stage.position = (size - DESIGN_SIZE * factor) * 0.5


func _add_art_button(file: String, rect: Rect2, callback: Callable) -> void:
	var sheet := load(ART_DIR + file) as Texture2D
	if sheet == null:
		var missing := _placeholder_box("[ MISSING: %s ]" % file, rect)
		_stage.add_child(missing)
		return
	var atlas := AtlasTexture.new()
	atlas.atlas = sheet
	atlas.region = rect
	var button := TextureButton.new()
	button.texture_normal = atlas
	button.ignore_texture_size = true
	button.stretch_mode = TextureButton.STRETCH_SCALE
	button.position = rect.position
	button.size = rect.size
	button.focus_mode = Control.FOCUS_NONE
	button.mouse_entered.connect(func() -> void: button.modulate = Color(0.82, 0.86, 0.95))
	button.mouse_exited.connect(func() -> void: button.modulate = Color.WHITE)
	button.pressed.connect(callback)
	_stage.add_child(button)


func _add_box_button(text: String, pos: Vector2, callback: Callable) -> Button:
	var button := Button.new()
	button.text = text
	button.position = pos
	button.size = SECONDARY_SIZE
	button.focus_mode = Control.FOCUS_NONE
	button.add_theme_font_size_override("font_size", 34)
	button.add_theme_color_override("font_color", Color(0.15, 0.15, 0.15))
	button.add_theme_color_override("font_hover_color", Color(0.0, 0.0, 0.0))
	button.add_theme_color_override("font_pressed_color", Color(0.0, 0.0, 0.0))
	button.add_theme_color_override("font_disabled_color", Color(0.55, 0.55, 0.55))
	button.add_theme_stylebox_override("normal", _box_style(Color(0.80, 0.80, 0.80)))
	button.add_theme_stylebox_override("hover", _box_style(Color(0.70, 0.70, 0.70)))
	button.add_theme_stylebox_override("pressed", _box_style(Color(0.62, 0.62, 0.62)))
	button.add_theme_stylebox_override("disabled", _box_style(Color(0.88, 0.88, 0.88)))
	button.add_theme_stylebox_override("focus", _box_style(Color(0.70, 0.70, 0.70)))
	button.pressed.connect(callback)
	_stage.add_child(button)
	return button


func _box_style(fill: Color) -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = fill
	style.set_border_width_all(3)
	style.border_color = Color(0.40, 0.40, 0.40)
	return style


func _placeholder_box(label_text: String, rect: Rect2) -> Control:
	var box := Art.make_placeholder(label_text, rect.size)
	box.position = rect.position
	return box


func _play_music() -> void:
	var stream := load(MUSIC_PATH) as AudioStream
	if stream == null:
		return
	if stream is AudioStreamMP3:
		(stream as AudioStreamMP3).loop = true
	var player := AudioStreamPlayer.new()
	player.stream = stream
	add_child(player)
	player.play()


func _on_start_pressed() -> void:
	UITheme.paper_override = -1.0 # the game follows its own day-by-day paper amount
	GameState.reset()
	Transition.change_scene(GAME_SCENE_PATH)


func _on_continue_pressed() -> void:
	if GameState.load_game():
		UITheme.paper_override = -1.0
		Transition.change_scene(GAME_SCENE_PATH)
	else:
		_continue_button.disabled = true # unreadable save file: don't leave a button that does nothing


func _on_settings_pressed() -> void:
	add_child(SettingsPanel.new())


func _on_credits_pressed() -> void:
	add_child(CreditsPanel.new())


func _on_quit_pressed() -> void:
	get_tree().quit()
