extends CanvasLayer
class_name DialogueMain

var dialoguejson : JSON = preload("res://dialogue/PrototypeJson.json")
@export var stats : StatsDani
@export var which_start_dialogue : String = "start" 

@onready var screen_ui := $Screen
@onready var NameUI := $Screen/VBoxContainer/NameUI
@onready var TextDia := $Screen/VBoxContainer/TextDialogue
@onready var NextButton := $Screen/HBoxContainer/Next
@onready var NextSkip := $Screen/HBoxContainer
@onready var choiceslist := $Screen/Choices
@onready var tempbutton = $ChoiceTemp

var data_received = null
var lines : Dictionary = {}
var is_choicing : bool = false

var current_line : String = ""
var characters_positions : Dictionary = {"character1":Vector3(),"character2":Vector3(),"character3":Vector3()}

var dialoging : bool = false 

func _ready():
	data_received = dialoguejson.data
	NextButton.pressed.connect(on_dialogue_pressed)
	
	if typeof(data_received) == TYPE_DICTIONARY:
		print("Data Received")
		get_dialogue(which_start_dialogue)
		current_line = which_start_dialogue
		playline()
	else:
		print("Unexpected data")

func get_dialogue(which_section) -> void:
	lines = data_received.get(which_section)

func playline() -> void:
	print("on it boss")
	var get_next = lines.get("next_id", "")
	var get_text = lines.get("text", "")
	var get_names =lines.get("name", "")
	NameUI.text = get_names
	TextDia.text = get_text
	
	check_conditions()
	
	current_line = get_next

func check_conditions():
	var addcharacter1 = lines.has("add_character1")
	var addcharacter2 = lines.has("add_character2")
	var choices = lines.get("choices")
	
	if lines.has("text") == false:
		pass
	
	if choices:
		generate_choices(choices)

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

func on_choice_pressed(next_line):
	for i in choiceslist.get_children().size():
		choiceslist.get_child(i).queue_free()
	
	get_dialogue(next_line)
	playline()

func on_dialogue_pressed():
	get_dialogue(current_line)
	playline()
