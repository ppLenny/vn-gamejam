#@tool
extends Node2D

var tween : Tween

var cur_chrname : String = ""

func select_character(chrname : String, chrexp : String):
	var childrenofchr = get_children()
	var node_name = chrname + chrexp
	
	for i in childrenofchr.size():
		var getchild = get_child(i)
		getchild.hide()
		if getchild.name == node_name:
			getchild.show()
			cur_chrname = chrname

func activate():
	tween = create_tween()
	tween.tween_property(self,"modulate:a", 1, 0.2)

func deactivate():
	tween = create_tween()
	tween.tween_property(self,"modulate:a", 0.5, 0.2)

func move_char(pos_chr):
	var movetween : Tween
	movetween = create_tween().set_ease(Tween.EASE_IN_OUT).set_trans(Tween.TRANS_CUBIC)
	movetween.tween_property(self, "position", pos_chr, 0.6)
