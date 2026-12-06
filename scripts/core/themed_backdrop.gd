class_name ThemedBackdrop
extends Control
## Full-screen backdrop drawn in code (no artwork).
## Digital look: dark gradient with a faint glowing grid. Paper look: cream page with ruled lines and a margin.

const GRID_SIZE := 48.0
const RULE_SPACING := 34.0
const MARGIN_X := 96.0


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	resized.connect(queue_redraw)
	GameState.time_changed.connect(queue_redraw)


func _draw() -> void:
	var paper := UITheme.look()
	var progress := UITheme.paper() # day-by-day progress, drives how strong the grid / ruled lines are
	var top: Color = UITheme.color("bg_top")
	var bottom: Color = UITheme.color("bg_bottom")
	var points := PackedVector2Array([Vector2.ZERO, Vector2(size.x, 0.0), size, Vector2(0.0, size.y)])
	var colors := PackedColorArray([top, top, bottom, bottom])
	draw_polygon(points, colors)

	var grid_alpha := 0.10 * (1.0 - paper) * (1.0 - progress * 0.6)
	if grid_alpha > 0.01:
		var grid_color: Color = UITheme.DIGITAL["accent"]
		grid_color.a = grid_alpha
		var x := 0.0
		while x < size.x:
			draw_line(Vector2(x, 0.0), Vector2(x, size.y), grid_color, 1.0)
			x += GRID_SIZE
		var y := 0.0
		while y < size.y:
			draw_line(Vector2(0.0, y), Vector2(size.x, y), grid_color, 1.0)
			y += GRID_SIZE

	var rule_alpha := 0.30 * paper * lerpf(0.45, 1.0, progress)
	if rule_alpha > 0.01:
		var rule_color := Color(0.35, 0.50, 0.75, rule_alpha)
		var line_y := RULE_SPACING * 1.5
		while line_y < size.y:
			draw_line(Vector2(0.0, line_y), Vector2(size.x, line_y), rule_color, 1.0)
			line_y += RULE_SPACING
		var margin_color := Color(0.80, 0.25, 0.25, 0.55 * paper * lerpf(0.45, 1.0, progress))
		draw_line(Vector2(MARGIN_X, 0.0), Vector2(MARGIN_X, size.y), margin_color, 2.0)
