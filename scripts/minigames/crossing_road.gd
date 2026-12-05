class_name CrossingRoad
extends MinigameBase
## Belajar dengan AI. A light arcade game: Dani crosses the road while Lumen finishes the homework
## in the background, showing that Dani's own brain is not doing the work.
## Move with arrow keys or WASD. Shapes only, no artwork.
## Result: {"score": int, "hits": int}

const GAME_TIME := 18.0
const FIELD_SIZE := Vector2(780.0, 308.0)
const ROW_HEIGHT := 44.0
const LANES := 5
const CAR_HEIGHT := 28.0
const PLAYER_SIZE := Vector2(24.0, 24.0)
const PLAYER_SPEED := 230.0
const CARS_PER_LANE := 2
const MIN_CAR_SPEED := 90.0
const MAX_CAR_SPEED := 210.0

var _field: Control
var _timer_label: Label
var _score_label: Label
var _lumen_bar: ProgressBar
var _lumen_label: Label
var _start_button: Button
var _hint_label: Label

var _running: bool = false
var _time_left: float = GAME_TIME
var _score: int = 0
var _hits: int = 0
var _player_pos: Vector2 = Vector2.ZERO
var _cars: Array[Dictionary] = [] # {"rect": Rect2, "speed": float, "lane": int}
var _invulnerable: float = 0.0
var _color_bg: Color
var _color_safe: Color
var _color_line: Color
var _color_car: Color
var _color_player: Color


func _build() -> void:
	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 12)
	_content.add_child(column)

	column.add_child(_make_header("Crossing Road", "Seberangi jalan. Gerak: panah atau WASD. Sementara itu Lumen mengerjakan tugasmu..."))

	var status_row := HBoxContainer.new()
	status_row.add_theme_constant_override("separation", 24)
	_timer_label = UITheme.make_label("Waktu: 18.0", 22, "accent")
	_score_label = UITheme.make_label("Seberang: 0   Tertabrak: 0", 22)
	_score_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	status_row.add_child(_timer_label)
	status_row.add_child(_score_label)
	column.add_child(status_row)

	var field_holder := CenterContainer.new()
	field_holder.size_flags_vertical = Control.SIZE_EXPAND_FILL
	column.add_child(field_holder)

	_field = Control.new()
	_field.custom_minimum_size = FIELD_SIZE
	_field.clip_contents = true
	_field.draw.connect(_draw_field)
	field_holder.add_child(_field)

	var lumen_row := HBoxContainer.new()
	lumen_row.add_theme_constant_override("separation", 12)
	_lumen_label = UITheme.make_label("Lumen mengerjakan tugas: 0%", 20, "muted")
	_lumen_bar = UITheme.style_bar(ProgressBar.new(), "good")
	_lumen_bar.max_value = 100.0
	_lumen_bar.custom_minimum_size = Vector2(300, 20)
	_lumen_bar.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	lumen_row.add_child(_lumen_label)
	lumen_row.add_child(_lumen_bar)
	column.add_child(lumen_row)

	_hint_label = UITheme.make_label("Tekan Mulai. Kamu cuma perlu nyebrang. Sisanya urusan Lumen.", 20, "muted")
	_hint_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	column.add_child(_hint_label)

	_start_button = UITheme.make_button("Mulai", Vector2(200, 50), 22)
	_start_button.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	_start_button.pressed.connect(_start_game)
	column.add_child(_start_button)

	_color_bg = UITheme.color("panel").darkened(0.1)
	_color_safe = UITheme.color("good")
	_color_safe.a = 0.25
	_color_line = UITheme.color("muted")
	_color_line.a = 0.4
	_color_car = UITheme.color("bad")
	_color_player = Art.character_color("Dani")

	_spawn_cars()
	_reset_player()
	_field.queue_redraw()


func _spawn_cars() -> void:
	_cars.clear()
	for lane in LANES:
		var direction := 1.0 if lane % 2 == 0 else -1.0
		var speed := randf_range(MIN_CAR_SPEED, MAX_CAR_SPEED) * direction
		var width := randf_range(70.0, 110.0)
		var spacing := FIELD_SIZE.x / float(CARS_PER_LANE)
		for i in CARS_PER_LANE:
			var x := spacing * i + randf_range(0.0, spacing * 0.4)
			var y := ROW_HEIGHT * float(lane + 1) + (ROW_HEIGHT - CAR_HEIGHT) * 0.5
			_cars.append({"rect": Rect2(x, y, width, CAR_HEIGHT), "speed": speed, "lane": lane})


func _reset_player() -> void:
	_player_pos = Vector2((FIELD_SIZE.x - PLAYER_SIZE.x) * 0.5, FIELD_SIZE.y - ROW_HEIGHT + (ROW_HEIGHT - PLAYER_SIZE.y) * 0.5)


func _start_game() -> void:
	_running = true
	_start_button.visible = false
	_hint_label.text = "Pindah terus. Jangan sampai ketabrak!"
	_time_left = GAME_TIME


func _process(delta: float) -> void:
	if not _running or _done:
		return

	_time_left = maxf(_time_left - delta, 0.0)
	_invulnerable = maxf(_invulnerable - delta, 0.0)
	_timer_label.text = "Waktu: %.1f" % _time_left

	var progress := (1.0 - _time_left / GAME_TIME) * 100.0
	_lumen_bar.value = progress
	_lumen_label.text = "Lumen mengerjakan tugas: %d%%" % int(progress)

	_move_player(delta)
	_move_cars(delta)
	_check_collisions()
	_check_goal()
	_field.queue_redraw()

	if _time_left <= 0.0:
		_end_game()


func _move_player(delta: float) -> void:
	var direction := Vector2.ZERO
	if Input.is_key_pressed(KEY_LEFT) or Input.is_key_pressed(KEY_A):
		direction.x -= 1.0
	if Input.is_key_pressed(KEY_RIGHT) or Input.is_key_pressed(KEY_D):
		direction.x += 1.0
	if Input.is_key_pressed(KEY_UP) or Input.is_key_pressed(KEY_W):
		direction.y -= 1.0
	if Input.is_key_pressed(KEY_DOWN) or Input.is_key_pressed(KEY_S):
		direction.y += 1.0
	if direction != Vector2.ZERO:
		_player_pos += direction.normalized() * PLAYER_SPEED * delta
	_player_pos.x = clampf(_player_pos.x, 0.0, FIELD_SIZE.x - PLAYER_SIZE.x)
	_player_pos.y = clampf(_player_pos.y, 0.0, FIELD_SIZE.y - PLAYER_SIZE.y)


func _move_cars(delta: float) -> void:
	for car in _cars:
		var rect: Rect2 = car["rect"]
		var speed: float = car["speed"]
		rect.position.x += speed * delta
		if speed > 0.0 and rect.position.x > FIELD_SIZE.x:
			rect.position.x = -rect.size.x
		elif speed < 0.0 and rect.end.x < 0.0:
			rect.position.x = FIELD_SIZE.x
		car["rect"] = rect


func _check_collisions() -> void:
	if _invulnerable > 0.0:
		return
	var player_rect := Rect2(_player_pos, PLAYER_SIZE)
	for car in _cars:
		var rect: Rect2 = car["rect"]
		if rect.intersects(player_rect):
			_hits += 1
			_invulnerable = 0.8
			_reset_player()
			_update_score_label()
			return


func _check_goal() -> void:
	if _player_pos.y <= (ROW_HEIGHT - PLAYER_SIZE.y) * 0.5:
		_score += 1
		_reset_player()
		_update_score_label()


func _update_score_label() -> void:
	_score_label.text = "Seberang: %d   Tertabrak: %d" % [_score, _hits]


func _draw_field() -> void:
	_field.draw_rect(Rect2(Vector2.ZERO, FIELD_SIZE), _color_bg)

	# Safe rows (top = goal, bottom = start)
	_field.draw_rect(Rect2(0.0, 0.0, FIELD_SIZE.x, ROW_HEIGHT), _color_safe)
	_field.draw_rect(Rect2(0.0, FIELD_SIZE.y - ROW_HEIGHT, FIELD_SIZE.x, ROW_HEIGHT), _color_safe)

	# Lane dividers
	for lane in range(1, LANES + 2):
		var y := ROW_HEIGHT * float(lane)
		_field.draw_line(Vector2(0.0, y), Vector2(FIELD_SIZE.x, y), _color_line, 1.0)

	# Cars
	for car in _cars:
		var rect: Rect2 = car["rect"]
		_field.draw_rect(rect, _color_car)

	# Player (blinks while invulnerable)
	var player_color := _color_player
	if _invulnerable > 0.0 and int(_invulnerable * 12.0) % 2 == 0:
		player_color.a = 0.3
	_field.draw_rect(Rect2(_player_pos, PLAYER_SIZE), player_color)


func _end_game() -> void:
	_running = false
	var body := "Menyeberang: %d kali\nTertabrak: %d kali\nTugasmu selesai 100%%... tapi kamu tidak ikut mengerjakannya." % [_score, _hits]
	_show_result("Waktu habis", body, {"score": _score, "hits": _hits})
