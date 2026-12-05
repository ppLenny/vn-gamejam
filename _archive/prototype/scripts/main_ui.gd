class_name DialogueMain
extends CanvasLayer

const DIALOGUE_JSON: JSON = preload("res://dialogue/PrototypeJson.json")

const CHARACTER_POSITIONS := {
	"character1": Vector2(208.0, 393.0),
	"character2": Vector2(925.0, 393.0),
	"character3": Vector2(),
}
const OFFSCREEN_POSITIONS := {
	"character1": Vector2(-372.0, 393.0),
	"character2": Vector2(1409.0, 393.0),
	"character3": Vector2(),
}

@export var stats: StatsDani
@export var which_start_dialogue: String = "start"

@onready var screen_ui: Control = $Screen
@onready var name_ui: Label = $Screen/VBoxContainer/NameUI
@onready var text_dia: Label = $Screen/VBoxContainer/TextDialogue
@onready var next_button: Button = $Screen/HBoxContainer/Next
@onready var next_skip: HBoxContainer = $Screen/HBoxContainer
@onready var choices_list: VBoxContainer = $Screen/Choices
@onready var temp_button: Button = $ChoiceTemp

@onready var chrlist: Control = $Characters
@onready var chr1 = $Characters/Characters1
@onready var chr2 = $Characters/Characters2

var data_received = null
var lines: Dictionary = {}
var current_line: String = ""
var is_choicing: bool = false


func _ready() -> void:
	data_received = DIALOGUE_JSON.data
	next_button.pressed.connect(on_dialogue_pressed)

	if typeof(data_received) != TYPE_DICTIONARY:
		push_error("Dialogue JSON must be a Dictionary.")
		return

	current_line = which_start_dialogue
	get_dialogue(which_start_dialogue)
	playline()


func get_dialogue(which_section: String) -> void:
	lines = data_received.get(which_section, {})
	if lines.is_empty():
		push_warning("Dialogue section not found: '%s'" % which_section)


func playline() -> void:
	if lines.is_empty():
		return

	name_ui.text = lines.get("name", "")
	text_dia.text = lines.get("text", "")
	current_line = lines.get("next_id", "")

	check_conditions()


func check_conditions() -> void:
	var choices: Array = lines.get("choices", [])
	if not choices.is_empty():
		generate_choices(choices)

	add_character(lines.has("add_character1"), lines.has("add_character2"))

	for character in chrlist.get_children():
		character.deactivate()
		if character.cur_chrname == name_ui.text:
			character.select_character(name_ui.text, lines.get("expression", ""))
			character.activate()

	remove_character(lines.has("remove_character1"), lines.has("remove_character2"))


func remove_character(ac1: bool, ac2: bool) -> void:
	if ac1:
		chr1.deactivate()
		chr1.move_char(OFFSCREEN_POSITIONS["character1"])
	if ac2:
		chr2.deactivate()
		chr2.move_char(OFFSCREEN_POSITIONS["character2"])


func add_character(ac1: bool, ac2: bool) -> void:
	var expression: String = lines.get("expression", "")
	if ac1:
		chr1.select_character(lines["add_character1"], expression)
		chr1.move_char(CHARACTER_POSITIONS["character1"])
	if ac2:
		chr2.select_character(lines["add_character2"], expression)
		chr2.move_char(CHARACTER_POSITIONS["character2"])


func generate_choices(choices_new: Array) -> void:
	for choice in choices_new:
		var new_choice_button: Button = temp_button.duplicate()
		choices_list.add_child(new_choice_button)
		new_choice_button.pressed.connect(on_choice_pressed.bind(choice["next_id"]))
		new_choice_button.text = choice["text"]
		new_choice_button.show()

	next_skip.hide()
	is_choicing = true


func clear_choices() -> void:
	for child in choices_list.get_children():
		child.queue_free()

	is_choicing = false


func on_choice_pressed(next_line: String) -> void:
	clear_choices()
	get_dialogue(next_line)

	next_skip.show()

	playline()


func on_dialogue_pressed() -> void:
	if is_choicing or current_line.is_empty():
		return
	get_dialogue(current_line)
	playline()
