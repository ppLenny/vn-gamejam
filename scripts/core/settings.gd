extends Node
## Autoload: GameSettings. Persists player preferences to user://settings.cfg.

signal changed
signal language_changed

const SETTINGS_PATH := "user://settings.cfg"
const MIN_TEXT_SPEED := 10.0
const MAX_TEXT_SPEED := 120.0

var text_speed: float = 45.0 # characters per second
var auto_delay: float = 1.6 # seconds to wait in auto-play after a line is fully shown
var master_volume: float = 0.8
var fullscreen: bool = false
var language: String = "id" # "id" = Bahasa Indonesia, "en" = English


func _ready() -> void:
	load_settings()
	apply()


func apply() -> void:
	var bus := AudioServer.get_bus_index("Master")
	if bus >= 0:
		AudioServer.set_bus_volume_db(bus, linear_to_db(maxf(master_volume, 0.0001)))
	var mode := DisplayServer.WINDOW_MODE_FULLSCREEN if fullscreen else DisplayServer.WINDOW_MODE_WINDOWED
	if DisplayServer.window_get_mode() != mode:
		DisplayServer.window_set_mode(mode)
	changed.emit()


func set_language(code: String) -> void:
	var new_language := "en" if code == "en" else "id"
	if new_language == language:
		return
	language = new_language
	save_settings()
	language_changed.emit()


func save_settings() -> void:
	var config := ConfigFile.new()
	config.set_value("settings", "text_speed", text_speed)
	config.set_value("settings", "auto_delay", auto_delay)
	config.set_value("settings", "master_volume", master_volume)
	config.set_value("settings", "fullscreen", fullscreen)
	config.set_value("settings", "language", language)
	config.save(SETTINGS_PATH)


func load_settings() -> void:
	var config := ConfigFile.new()
	if config.load(SETTINGS_PATH) != OK:
		return
	text_speed = clampf(float(config.get_value("settings", "text_speed", text_speed)), MIN_TEXT_SPEED, MAX_TEXT_SPEED)
	auto_delay = clampf(float(config.get_value("settings", "auto_delay", auto_delay)), 0.5, 5.0)
	master_volume = clampf(float(config.get_value("settings", "master_volume", master_volume)), 0.0, 1.0)
	fullscreen = bool(config.get_value("settings", "fullscreen", fullscreen))
	language = str(config.get_value("settings", "language", language))
	if language != "en":
		language = "id"
