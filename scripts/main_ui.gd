extends CanvasLayer
class_name DialogueMain

var dialoguejson : JSON = preload("res://dialogue/PrototypeJson.json")
@export var stats : StatsDani
@export var which_start_dialogue : String = "start" 

@onready var screen_ui = $Screen
@onready var NameUI = $Screen/VBoxContainer/NameUI
@onready var TextDia = $Screen/VBoxContainer/TextDialogue
@onready var NextButton = $Screen/HBoxContainer/Next

var data_received = null
var lines : Dictionary = {}
var dialoging : bool = true

var current_line : String = ""
var characters_positions : Dictionary = {"character1":Vector3(),"character2":Vector3(),"character3":Vector3()}

func _ready():
	data_received = dialoguejson.data
	NextButton.pressed.connect(playline)
	
	if typeof(data_received) == TYPE_DICTIONARY:
		print("Data Received")
		get_dialogue(which_start_dialogue)
		current_line = which_start_dialogue
		playline()
	else:
		print("Unexpected data")

func get_dialogue(which_section):
	lines = data_received.get(which_section)

func playline():
	print("on it boss")
	
	var get_next = lines.get("next_id", "")
	var get_text = lines.get("text", "")
	var get_names =lines.get("name", "")
	
	if lines.has("add_character1"):
		pass
	elif lines.has("add_character2"):
		pass
	
	NameUI.text = get_names
	TextDia.text = get_text
	
	current_line = get_next

func generate_choices():
	pass

func on_dialogue_pressed():
	pass
