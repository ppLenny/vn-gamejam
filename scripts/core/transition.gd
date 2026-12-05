extends CanvasLayer
## Autoload: Transition. Fade-to-black helper for scene changes and in-scene cuts.

const FADE_TIME := 0.35

var _rect: ColorRect
var _tween: Tween
var _busy: bool = false


func _ready() -> void:
	layer = 100
	_rect = ColorRect.new()
	_rect.color = Color.BLACK
	_rect.modulate.a = 0.0
	_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_rect.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(_rect)


func change_scene(path: String) -> void:
	if _busy:
		return
	_busy = true
	await fade_out()
	get_tree().change_scene_to_file(path)
	await get_tree().process_frame
	await fade_in()
	_busy = false


func fade_out(duration: float = FADE_TIME) -> void:
	_rect.mouse_filter = Control.MOUSE_FILTER_STOP
	await _fade_to(1.0, duration)


func fade_in(duration: float = FADE_TIME) -> void:
	await _fade_to(0.0, duration)
	_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE


# Fade out, run a callable (swap background, etc.), fade back in.
func cut(action: Callable, duration: float = FADE_TIME) -> void:
	await fade_out(duration)
	action.call()
	await fade_in(duration)


func _fade_to(alpha: float, duration: float) -> void:
	if _tween:
		_tween.kill()
	_tween = create_tween()
	_tween.tween_property(_rect, "modulate:a", alpha, duration)
	await _tween.finished
