extends Node2D

var days: Dictionary = {
	"MINGGU": "start1",
	"SENIN": "start2",
	"SELASA": "start2",
	"RABU": "start3",
	"KAMIS": "start4",
	"JUMAT": "start5",
}

var choice_matter: Dictionary = {
	"BelajarPerpus": false,
	"BelajarContekRak": false,
	"Begadang": false,
}

var brpkali_raka: int = 0
var startslots: Array[int] = [0, 0, 0]

var current_slots_doing: Dictionary = {}

var endings: Dictionary = {
	"EarnedPass": false,
	"BarePass": false,
	"HollowPass": false,
	"Caught": false,
	"Fail": false,
}


func _ready() -> void:
	pass # Replace with function body.
