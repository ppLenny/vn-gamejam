class_name StatPanel
extends PanelContainer
## Status display for Dani: stat bars, warnings and the exam projection.

const ROWS := [
	{"key": "Skill_Matematika", "label": "Skill Matematika", "max": 100},
	{"key": "Energy", "label": "Energy", "max": 10},
	{"key": "Mood", "label": "Mood", "max": 10},
	{"key": "Integrity", "label": "Integrity", "max": 100},
	{"key": "Trust", "label": "Trust (Rakha)", "max": 100},
]

var _value_labels: Dictionary = {}
var _bars: Dictionary = {}
var _warning_label: Label
var _projection_label: Label
var _items_label: Label


func _ready() -> void:
	add_theme_stylebox_override("panel", UITheme.panel_style(12))

	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 8)
	add_child(column)

	column.add_child(UITheme.make_label(Tr.t("Status Dani"), 24, "accent"))

	for row in ROWS:
		var data: Dictionary = row
		var header := HBoxContainer.new()
		var name_label := UITheme.make_label(Tr.t(str(data["label"])), 17)
		name_label.autowrap_mode = TextServer.AUTOWRAP_OFF
		name_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		var value_label := UITheme.make_label("", 17, "accent")
		value_label.autowrap_mode = TextServer.AUTOWRAP_OFF
		header.add_child(name_label)
		header.add_child(value_label)
		column.add_child(header)

		var bar := UITheme.style_bar(ProgressBar.new())
		bar.max_value = float(data["max"])
		bar.custom_minimum_size = Vector2(0, 12)
		column.add_child(bar)

		_value_labels[str(data["key"])] = value_label
		_bars[str(data["key"])] = bar

	_warning_label = UITheme.make_label("", 16, "bad")
	column.add_child(_warning_label)

	_projection_label = UITheme.make_label("", 17, "accent")
	column.add_child(_projection_label)

	_items_label = UITheme.make_label("", 16, "muted")
	column.add_child(_items_label)

	GameState.stats_changed.connect(refresh)
	refresh()


func refresh() -> void:
	var stats := GameState.stats
	for row in ROWS:
		var data: Dictionary = row
		var key := str(data["key"])
		var value := int(stats.get(key))
		var max_value := int(data["max"])
		(_value_labels[key] as Label).text = "%d / %d" % [value, max_value]
		(_bars[key] as ProgressBar).value = float(value)

	var warnings: Array[String] = []
	if stats.Burnout:
		warnings.append(Tr.t("Burnout: hasil belajar separuh."))
	elif stats.Energy <= StatsDani.LOW_ENERGY_THRESHOLD:
		warnings.append(Tr.t("Energi rendah: hasil belajar separuh."))
	_warning_label.text = "\n".join(PackedStringArray(warnings))
	_warning_label.visible = not warnings.is_empty()

	_projection_label.text = Tr.t("Proyeksi ujian: Tier %d\nSkor kesiapan: %.1f") % [GameState.get_exam_tier(), GameState.get_readiness_score()]

	var items := Tr.t("Contekan: %d   |   AI diam-diam: %d kali") % [GameState.cheat_sheets, GameState.ai_uses]
	_items_label.text = items
	_items_label.visible = GameState.day >= GameState.DAY_WEDNESDAY
