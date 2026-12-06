extends CanvasLayer

<<<<<<< Updated upstream:_archive/prototype/scripts/scenes_to_changes.gd

func _ready() -> void:
	pass # Replace with function body.


# Called every frame. 'delta' is the elapsed time since the previous frame.
func _process(_delta: float) -> void:
	pass
=======
func change_scene(new_scene : String):
	
	if new_scene.is_empty():
		return
	
	var scene_instance = load(new_scene).instantiate()
	if get_children().is_empty():
		add_child(scene_instance)
	else:
		for i in get_children().size():
			get_child(i).queue_free()
>>>>>>> Stashed changes:scripts/scenes_to_changes.gd
