class_name SlotResult
extends MinigameBase
## Small card shown after an activity (or after sleeping) with a short vignette and the stat changes.

var title_text: String = ""
var body_text: String = ""
var button_text: String = "Lanjut"


func _build() -> void:
	_show_result(Tr.t(title_text), body_text, {}, button_text)
