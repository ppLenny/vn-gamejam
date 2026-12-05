extends CanvasLayer

func play_transition(text_str: String, text_desc : String):
	var tween : Tween
	$transitionui.show()
	$transitionui/Label.text = text_str
	$transitionui/Label2.text = text_desc
	
	tween = create_tween().set_parallel(false)
	tween.tween_property($transitionui, "modulate:a", 1, 0.5).set_delay(0.8)
	tween.tween_property($transitionui, "modulate:a", 1, 0.5).set_delay(2)
	
	await tween.finished
	$transitionui.hide()
