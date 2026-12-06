class_name UITheme
extends RefCounted
## Progressive UI transformation ("Back to Basics").
## GameState.get_paper_amount() runs from 0.0 (glowing digital Lumen UI) to 1.0 (notebook paper and pencil).
## Every colour and style below is lerped between those two looks, so all screens follow the same fade.

const DIGITAL := {
	"bg_top": Color(0.04, 0.07, 0.16),
	"bg_bottom": Color(0.08, 0.14, 0.30),
	"panel": Color(0.07, 0.11, 0.22, 0.92),
	"border": Color(0.37, 0.91, 1.00),
	"text": Color(0.91, 0.97, 1.00),
	"muted": Color(0.55, 0.70, 0.82),
	"accent": Color(0.37, 0.91, 1.00),
	"good": Color(0.45, 0.95, 0.65),
	"bad": Color(1.00, 0.45, 0.55),
	"button": Color(0.10, 0.20, 0.38),
	"button_hover": Color(0.14, 0.30, 0.52),
}
const PAPER := {
	"bg_top": Color(0.95, 0.92, 0.82),
	"bg_bottom": Color(0.93, 0.89, 0.77),
	"panel": Color(0.99, 0.97, 0.90, 0.96),
	"border": Color(0.30, 0.30, 0.34),
	"text": Color(0.14, 0.14, 0.22),
	"muted": Color(0.40, 0.40, 0.46),
	"accent": Color(0.70, 0.18, 0.18),
	"good": Color(0.15, 0.45, 0.22),
	"bad": Color(0.70, 0.15, 0.15),
	"button": Color(0.96, 0.93, 0.83),
	"button_hover": Color(0.90, 0.86, 0.72),
}


## Menus drawn over the notebook artwork (main menu) force the paper look. -1 = follow GameState.
static var paper_override: float = -1.0

# Button styles are shared (they are never modified after creation) and rebuilt only when the paper amount changes.
static var _button_styles: Dictionary = {}
static var _button_styles_key: int = -1


static func _get_button_styles() -> Dictionary:
	var key := int(paper() * 100.0)
	if key == _button_styles_key and not _button_styles.is_empty():
		return _button_styles
	var normal := panel_style(10, 2, "button")
	normal.set_content_margin_all(10)
	var hover := panel_style(10, 2, "button_hover")
	hover.set_content_margin_all(10)
	var pressed := panel_style(10, 3, "button_hover")
	pressed.set_content_margin_all(10)
	var disabled := panel_style(10, 1, "button")
	disabled.set_content_margin_all(10)
	disabled.bg_color = disabled.bg_color.darkened(0.2)
	disabled.shadow_size = 0
	_button_styles = {"normal": normal, "hover": hover, "pressed": pressed, "disabled": disabled}
	_button_styles_key = key
	return _button_styles


static func paper() -> float:
	if paper_override >= 0.0:
		return paper_override
	return GameState.get_paper_amount()


static func color(key: String) -> Color:
	var a: Color = DIGITAL[key]
	var b: Color = PAPER[key]
	return a.lerp(b, paper())


static func panel_style(radius: int = 12, border_width: int = 2, fill_key: String = "panel") -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = color(fill_key)
	style.set_corner_radius_all(radius)
	style.set_border_width_all(border_width)
	style.border_color = color("border")
	style.set_content_margin_all(14)
	var glow := 1.0 - paper()
	if glow > 0.05:
		var glow_color: Color = color("accent")
		glow_color.a = 0.35 * glow
		style.shadow_color = glow_color
		style.shadow_size = int(10.0 * glow)
	return style


static func make_panel(radius: int = 12) -> PanelContainer:
	var panel := PanelContainer.new()
	panel.add_theme_stylebox_override("panel", panel_style(radius))
	return panel


static func style_label(label: Label, font_size: int = 20, key: String = "text") -> Label:
	label.add_theme_font_size_override("font_size", font_size)
	label.add_theme_color_override("font_color", color(key))
	return label


static func make_label(text: String, font_size: int = 20, key: String = "text") -> Label:
	var label := Label.new()
	label.text = text
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	return style_label(label, font_size, key)


static func style_button(button: Button, font_size: int = 20) -> Button:
	var styles := _get_button_styles()
	button.add_theme_stylebox_override("normal", styles["normal"])
	button.add_theme_stylebox_override("hover", styles["hover"])
	button.add_theme_stylebox_override("pressed", styles["pressed"])
	button.add_theme_stylebox_override("hover_pressed", styles["pressed"])
	button.add_theme_stylebox_override("disabled", styles["disabled"])
	button.add_theme_stylebox_override("focus", styles["hover"])
	button.add_theme_font_size_override("font_size", font_size)
	button.add_theme_color_override("font_color", color("text"))
	button.add_theme_color_override("font_hover_color", color("accent"))
	button.add_theme_color_override("font_pressed_color", color("accent"))
	button.add_theme_color_override("font_hover_pressed_color", color("accent"))
	button.add_theme_color_override("font_disabled_color", color("muted"))
	button.focus_mode = Control.FOCUS_NONE
	return button


static func make_button(text: String, min_size: Vector2 = Vector2(180, 48), font_size: int = 20) -> Button:
	var button := Button.new()
	button.text = text
	button.custom_minimum_size = min_size
	return style_button(button, font_size)


static func style_bar(bar: ProgressBar, fill_key: String = "accent") -> ProgressBar:
	var background := StyleBoxFlat.new()
	background.bg_color = color("panel").darkened(0.15)
	background.set_corner_radius_all(6)
	background.set_border_width_all(1)
	background.border_color = color("border")
	var fill := StyleBoxFlat.new()
	fill.bg_color = color(fill_key)
	fill.set_corner_radius_all(6)
	bar.add_theme_stylebox_override("background", background)
	bar.add_theme_stylebox_override("fill", fill)
	bar.show_percentage = false
	return bar


# Themed HSlider: thin track, filled part in the accent colour and a round knob (drawn in code, no artwork).
static func style_slider(slider: HSlider) -> HSlider:
	var track := StyleBoxFlat.new()
	track.bg_color = color("panel").darkened(0.15)
	track.set_corner_radius_all(4)
	track.set_border_width_all(1)
	track.border_color = color("border")
	track.content_margin_top = 4.0
	track.content_margin_bottom = 4.0
	var fill := StyleBoxFlat.new()
	fill.bg_color = color("accent")
	fill.set_corner_radius_all(4)
	fill.content_margin_top = 4.0
	fill.content_margin_bottom = 4.0
	slider.add_theme_stylebox_override("slider", track)
	slider.add_theme_stylebox_override("grabber_area", fill)
	slider.add_theme_stylebox_override("grabber_area_highlight", fill)
	var knob := _make_knob(22, color("accent"), color("border"))
	slider.add_theme_icon_override("grabber", knob)
	slider.add_theme_icon_override("grabber_highlight", knob)
	slider.add_theme_icon_override("grabber_disabled", knob)
	return slider


static func _make_knob(diameter: int, fill: Color, rim: Color) -> ImageTexture:
	var image := Image.create_empty(diameter, diameter, false, Image.FORMAT_RGBA8)
	var radius := diameter * 0.5
	var center := Vector2(radius, radius) - Vector2(0.5, 0.5)
	for y in diameter:
		for x in diameter:
			var distance := Vector2(float(x), float(y)).distance_to(center)
			var edge := clampf(radius - distance, 0.0, 1.0)
			var pixel := fill if distance <= radius - 3.0 else rim
			pixel.a = edge
			image.set_pixel(x, y, pixel)
	return ImageTexture.create_from_image(image)
