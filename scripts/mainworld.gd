extends Node2D

enum days {
	MINGGU,
	SENIN,
	SELASA,
	RABU,
	KAMIS,
	JUMAT
}

var choice_matter : Dictionary = {
	"BelajarPerpus":false,
	"BelajarContekRak":false,
	"Begadang":false,
}

var brpkali_raka := 0
var startslots := [0,0,0]

var current_slots_doing := {}

var endings : Dictionary = {
	"EarnedPass":false,
	"BarePass":false,
	"HollowPass":false,
	"Caught":false,
	"Fail":false
}

# Called when the node enters the scene tree for the first time.
func _ready():
	pass # Replace with function body.
