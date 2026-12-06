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

var current_timeframe : String = "Morning"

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

func play_event(which_event):
	var change_scene = which_event.has("change_scene")
	var change_timeframe = which_event.has("change_timeframe")
	var change_day = which_event.has("change_day")
	var add_stats = which_event.has("add_stats")
	
	if change_scene:
		$Scenes_to_Changes.change_scene(which_event.get("change_scene"))
	if change_timeframe:
		current_timeframe = which_event.get("change_timeframe")
