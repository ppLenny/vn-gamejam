#@tool
extends Node2D

const FADE_DURATION := 0.2
const MOVE_DURATION := 0.6
const ACTIVE_ALPHA := 1.0
const INACTIVE_ALPHA := 0.5

var tween: Tween
var move_tween: Tween

var cur_chrname: String = ""


func select_character(chrname: String, chrexp: String) -> void:
	var node_name := chrname + chrexp

	for child in get_children():
		child.hide()
		if child.name == node_name:
			child.show()
			cur_chrname = chrname


func activate() -> void:
	_fade_to(ACTIVE_ALPHA)


func deactivate() -> void:
	_fade_to(INACTIVE_ALPHA)


func move_char(pos_chr: Vector2) -> void:
	if move_tween:
		move_tween.kill()
	move_tween = create_tween().set_ease(Tween.EASE_IN_OUT).set_trans(Tween.TRANS_CUBIC)
	move_tween.tween_property(self, "position", pos_chr, MOVE_DURATION)


func _fade_to(alpha: float) -> void:
	if tween:
		tween.kill()
	tween = create_tween()
	tween.tween_property(self, "modulate:a", alpha, FADE_DURATION)
