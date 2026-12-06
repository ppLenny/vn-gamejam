class_name CrossingRoad
extends MinigameBase
## Belajar dengan AI. A light arcade game: Dani crosses the road while Lumen finishes the homework
## in the background, showing that Dani's own brain is not doing the work.
## Move with arrow keys or WASD. Start with the button, Space or Enter. Shapes only, no artwork.
## Result: {"score": int, "hits": int}

const GAME_TIME := 18.0
const FIELD_SIZE := Vector2(780.0, 280.0)
const ROW_HEIGHT := 40.0
const LANES := 5
const CAR_HEIGHT := 26.0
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
# The road uses its own fixed palette so it stays readable on every day of the paper/digital fade.
const COLOR_ROAD := Color(0.17, 0.18, 0.22)
const COLOR_GOAL := Color(0.20, 0.45, 0.32)
const COLOR_START := Color(0.24, 0.34, 0.50)
const COLOR_LINE := Color(0.92, 0.92, 0.85, 0.35)
const COLOR_BORDER := Color(0.05, 0.05, 0.08)
const COLOR_PLAYER := Color(1.00, 0.86, 0.25)
const CAR_COLORS: Array[Color] = [
	Color(0.90, 0.30, 0.30),
	Color(0.35, 0.65, 0.95),
	Color(0.95, 0.60, 0.20),
	Color(0.70, 0.50, 0.90),
	Color(0.90, 0.90, 0.95),
]


func _build() -> void:
	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 12)
	_content.add_child(column)

	column.add_child(_make_header("Crossing Road", Tr.t("Seberangi jalan. Gerak: panah atau WASD. Sementara itu Lumen mengerjakan tugasmu...")))

	var status_row := HBoxContainer.new()
	status_row.add_theme_constant_override("separation", 24)
	# Autowrap must be off here: in a row, a wrapping label shrinks to one letter per line and pushes the field off-screen.
	_timer_label = UITheme.make_label(Tr.t("Waktu: 18.0"), 22, "accent")
	_timer_label.autowrap_mode = TextServer.AUTOWRAP_OFF
	_timer_label.custom_minimum_size = Vector2(170, 0)
	_score_label = UITheme.make_label(Tr.t("Seberang: 0   Tertabrak: 0"), 22)
	_score_label.autowrap_mode = TextServer.AUTOWRAP_OFF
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
	_lumen_label = UITheme.make_label(Tr.t("Lumen mengerjakan tugas: 0%"), 20, "muted")
	_lumen_label.autowrap_mode = TextServer.AUTOWRAP_OFF
	_lumen_label.custom_minimum_size = Vector2(330, 0)
	_lumen_bar = UITheme.style_bar(ProgressBar.new(), "good")
	_lumen_bar.max_value = 100.0
	_lumen_bar.custom_minimum_size = Vector2(300, 20)
	_lumen_bar.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_lumen_bar.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	lumen_row.add_child(_lumen_label)
	lumen_row.add_child(_lumen_bar)
	column.add_child(lumen_row)

	_hint_label = UITheme.make_label(Tr.t("Tekan Mulai (atau Spasi). Kamu cuma perlu nyebrang. Sisanya urusan Lumen."), 20, "muted")
	_hint_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	column.add_child(_hint_label)

	_start_button = UITheme.make_button(Tr.t("Mulai"), Vector2(200, 50), 22)
	_start_button.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	_start_button.pressed.connect(_start_game)
	column.add_child(_start_button)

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
			_cars.append({"rect": Rect2(x, y, width, CAR_HEIGHT), "speed": speed, "lane": lane, "color": CAR_COLORS[lane % CAR_COLORS.size()]})


func _reset_player() -> void:
	_player_pos = Vector2((FIELD_SIZE.x - PLAYER_SIZE.x) * 0.5, FIELD_SIZE.y - ROW_HEIGHT + (ROW_HEIGHT - PLAYER_SIZE.y) * 0.5)


func _start_game() -> void:
	if _running or _done:
		return
	_running = true
	_start_button.visible = false
	_hint_label.text = Tr.t("Pindah terus. Jangan sampai ketabrak!")
	_time_left = GAME_TIME


func _process(delta: float) -> void:
	if not _running or _done:
		return

	_time_left = maxf(_time_left - delta, 0.0)
	_invulnerable = maxf(_invulnerable - delta, 0.0)
	_timer_label.text = Tr.t("Waktu: %.1f") % _time_left

	var progress := (1.0 - _time_left / GAME_TIME) * 100.0
	_lumen_bar.value = progress
	_lumen_label.text = Tr.t("Lumen mengerjakan tugas: %d%%") % int(progress)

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
	var player_rect := Rect2(_player_pos, PLAYER_SIZE).grow(-3.0)
	for car in _cars:
		var rect: Rect2 = car["rect"]
		if rect.grow(-2.0).intersects(player_rect):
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
	_score_label.text = Tr.t("Seberang: %d   Tertabrak: %d") % [_score, _hits]


func _draw_field() -> void:
	var full := Rect2(Vector2.ZERO, FIELD_SIZE)
	_field.draw_rect(full, COLOR_ROAD)

	# Safe rows (top = goal, bottom = start)
	_field.draw_rect(Rect2(0.0, 0.0, FIELD_SIZE.x, ROW_HEIGHT), COLOR_GOAL)
	_field.draw_rect(Rect2(0.0, FIELD_SIZE.y - ROW_HEIGHT, FIELD_SIZE.x, ROW_HEIGHT), COLOR_START)

	# Dashed lane dividers between the road lanes
	for lane in range(2, LANES + 1):
		var y := ROW_HEIGHT * float(lane)
		var x := 0.0
		while x < FIELD_SIZE.x:
			_field.draw_line(Vector2(x, y), Vector2(minf(x + 18.0, FIELD_SIZE.x), y), COLOR_LINE, 2.0)
			x += 36.0

	# Cars, each with a dark outline and a lighter windscreen strip on the front
	for car in _cars:
		var rect: Rect2 = car["rect"]
		var car_color: Color = car["color"]
		var speed: float = car["speed"]
		_field.draw_rect(rect, car_color)
		var front_x := rect.end.x - 10.0 if speed > 0.0 else rect.position.x
		_field.draw_rect(Rect2(front_x, rect.position.y + 4.0, 10.0, rect.size.y - 8.0), car_color.lightened(0.45))
		_field.draw_rect(rect, COLOR_BORDER, false, 2.0)

	# Player (blinks while invulnerable)
	var player_color := COLOR_PLAYER
	if _invulnerable > 0.0 and int(_invulnerable * 12.0) % 2 == 0:
		player_color.a = 0.3
	var player_rect := Rect2(_player_pos, PLAYER_SIZE)
	_field.draw_rect(player_rect, player_color)
	_field.draw_rect(player_rect, COLOR_BORDER, false, 2.0)

	_field.draw_rect(full, COLOR_BORDER, false, 3.0)


func _unhandled_key_input(event: InputEvent) -> void:
	if _running or _done or not event.is_pressed() or event.is_echo():
		return
	var key_event := event as InputEventKey
	if key_event != null and (key_event.keycode == KEY_SPACE or key_event.keycode == KEY_ENTER or key_event.keycode == KEY_KP_ENTER):
		_start_game()
		get_viewport().set_input_as_handled()


func _end_game() -> void:
	_running = false
	var body := Tr.t("Menyeberang: %d kali\nTertabrak: %d kali\nTugasmu selesai 100%%... tapi kamu tidak ikut mengerjakannya.") % [_score, _hits]
	_show_result(Tr.t("Waktu habis"), body, {"score": _score, "hits": _hits})
