extends CanvasLayer
class_name DialogueMain

var dialoguejson : JSON = preload("res://dialogue/PrototypeJson.json")
var tween : Tween

@export var stats : StatsDani
@export var which_start_dialogue : String = "start" 

@onready var screen_ui := $Screen
@onready var NameUI := $Screen/VBoxContainer/NameUI
@onready var TextDia := $Screen/VBoxContainer/TextDialogue
@onready var NextButton := $Screen/HBoxContainer/Next
@onready var NextSkip := $Screen/HBoxContainer
@onready var choiceslist := $Screen/Choices
@onready var tempbutton = $ChoiceTemp

@export var main_tree : MainTree

@onready var chrlist = $Characters
@onready var chr1 = $Characters/Characters1
@onready var chr2 = $Characters/Characters2

var data_received = null
var lines : Dictionary = {}
var is_choicing : bool = false

var current_line : String = ""
var org_characters_positions : Dictionary = {"character1":Vector2(-372.0,393.0),"character2":Vector2(1409.0,393.0),"character3":Vector2()}
var characters_positions : Dictionary = {"character1":Vector2(208.0, 393.0),"character2":Vector2(925.0,393.0),"character3":Vector2()}

var dialoging : bool = false 

func _ready():
	data_received = dialoguejson.data
	NextButton.pressed.connect(on_dialogue_pressed)
	
	if typeof(data_received) == TYPE_DICTIONARY:
		print("Data Received")
		current_line = which_start_dialogue
		get_dialogue(which_start_dialogue)
		playline()
	else:
		print("Unexpected data")

func get_dialogue(which_section: String):
	lines = data_received.get(which_section, {})

func playline() -> void:
	if lines.is_empty():
		return
	print("on it boss")
	NameUI.text = lines.get("name", "")
	TextDia.text = lines.get("text", "")
	current_line = lines.get("next_id", "")
	
	tween = create_tween()
	var duration : float = TextDia.get_total_character_count() / 70.0
	tween.tween_property(TextDia, "visible_ratio", 1.0, duration).from(0.0)
	
	check_conditions()

func check_conditions():
	var choices = lines.get("choices", [])
	var mainevent = lines.has("event")
	
	if not choices.is_empty():
		generate_choices(choices)
	if mainevent:
		main_tree.play_event(lines.get("event", ""))
	
	add_character(lines.has("add_character1"),lines.has("add_character2"))
	for character in chrlist.get_children():
		character.deactivate()
		if character.cur_chrname == NameUI.text:
			character.select_character(NameUI.text,lines.get("expression", ""))
			character.activate()
	remove_character(lines.has("remove_character1"),lines.has("remove_character2"))
	
func remove_character(ac1, ac2):
	if ac1:
		chr1.deactivate()
		chr1.move_char(org_characters_positions["character1"])
	if ac2:
		chr2.deactivate()
		chr2.move_char(org_characters_positions["character2"])

func add_character(ac1, ac2):
	if ac1:
		chr1.select_character(lines.get("add_character1"), lines.get("expression"))
		chr1.move_char(characters_positions["character1"])
	if ac2:
		chr2.select_character(lines.get("add_character2"), lines.get("expression"))
		chr2.move_char(characters_positions["character2"])

func generate_choices(choices_new):
	var how_many_choices = choices_new.size()
	
	for i in how_many_choices:
		var choice_line = choices_new[i]["text"]
		var choice_answer = choices_new[i]["next_id"]
		var new_choic_button = tempbutton.duplicate()
		choiceslist.add_child(new_choic_button)
		new_choic_button.pressed.connect(on_choice_pressed.bind(choice_answer))
		new_choic_button.text = choice_line
		new_choic_button.show()
	
	NextSkip.hide()
	is_choicing = true

func clear_choices():
	for i in choiceslist.get_children().size():
		choiceslist.get_child(i).queue_free()
	
	is_choicing = false

func on_choice_pressed(next_line):
	clear_choices()
	get_dialogue(next_line)
	
	NextSkip.show()
	
	playline()

func on_dialogue_pressed():
	if is_choicing:
		return
	if current_line.is_empty():
		return
	get_dialogue(current_line)
	playline()
