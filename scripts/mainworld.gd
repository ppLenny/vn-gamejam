extends Node2D
class_name MainTree

var days : Dictionary = {
	"MINGGU":"start1",
	"SENIN":"start2",
	"SELASA":"start2",
	"RABU":"start3",
	"KAMIS":"start4",
	"JUMAT":"start5"
}

var choice_matter : Dictionary = {
	"BelajarPerpus":false,
	"BelajarContekRak":false,
	"Begadang":false,
}

var brpkali_raka := 0
var startslots := [0,0,0]

var endings : Dictionary = {
	"EarnedPass":false,
	"BarePass":false,
	"HollowPass":false,
	"Caught":false,
	"Fail":false
}

# Called when the node enters the scene tree for the first time.
func play_event(which_event):
	pass # Replace with function body.
