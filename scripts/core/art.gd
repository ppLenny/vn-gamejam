class_name Art
extends RefCounted
## Single place that decides which artwork to show.
##
## Real art is picked up automatically when a file exists at the conventional path:
##   Characters   res://assets/Characters/<Name>/<Name>_<Expression>.png
##   Backgrounds  res://assets/backgrounds/<id>.png
##   Classroom    res://assets/classroom/<id>.png
## When a file is missing, a clearly labelled placeholder is built instead.
## Dropping real files into those folders replaces the placeholders without touching game logic.

const CHARACTER_PATH := "res://assets/Characters/%s/%s_%s.png"
const BACKGROUND_PATH := "res://assets/backgrounds/%s.png"
const CLASSROOM_PATH := "res://assets/classroom/%s.png"
const ENDING_PATH := "res://assets/endings/ending_%s.png"
const DEFAULT_EXPRESSION := "Neutral"

# Characters that use one sprite for every expression.
const SINGLE_IMAGE_CHARACTERS := {
	"Guru": "res://assets/Characters/Teacher/Teacher_Sprite1.png",
	"Murid": "res://assets/Characters/NPC/NPC_Murid.png",
}

# Optional alternate sprite for a single-image character, picked with an expression name
# (story: "Guru" + "expr": "Calm", or Art.character_texture("Guru", "Calm")).
const SINGLE_IMAGE_VARIANTS := {
	"Guru": {"Calm": "res://assets/Characters/Teacher/Teacher_Sprite2.png"},
}

const CHARACTER_COLORS := {
	"Dani": Color(0.30, 0.62, 0.42),
	"Rakha": Color(0.86, 0.55, 0.25),
	"Lumen": Color(0.25, 0.70, 0.88),
	"Guru": Color(0.55, 0.40, 0.70),
}
const NPC_COLOR := Color(0.50, 0.50, 0.55)

# Missing backgrounds are one flat neutral grey; the label says which background belongs there.
const PLACEHOLDER_BG := Color(0.36, 0.36, 0.36)
const PLACEHOLDER_FILL := Color(0.62, 0.62, 0.62)
const PLACEHOLDER_BORDER := Color(0.42, 0.42, 0.42)

const BACKGROUND_LABELS := {
	"kamar": "Kamar",
	"kelas": "Kelas",
	"perpus": "Perpustakaan",
	"toilet": "Toilet",
	"kantin": "Kantin",
	"lorong": "Lorong",
	"neutral": "",
}

const CHARACTER_EXPRESSIONS := {
	"Dani": ["Anxious", "Disappointed", "Happy", "Neutral", "Sad", "Uncomfortable"],
	"Rakha": ["Clueless", "Disappointed", "Happy1", "Happy2", "Laughing", "Neutral", "Serious", "wow"],
	"Lumen": ["Sprite1", "Sprite2"],
}

# Characters whose art is not named <Name>_<Expression>.png. Story keeps saying "Lumen" / "Lumen:Neutral".
const EXPRESSION_ALIAS := {
	"Lumen": {"Neutral": "Sprite1"},
}

static var _cache: Dictionary = {}


# Starts loading every known sprite in the background (call once at startup).
static func preload_characters() -> void:
	for character in CHARACTER_EXPRESSIONS.keys():
		var expressions: Array = CHARACTER_EXPRESSIONS[character]
		for expression in expressions:
			var path: String = CHARACTER_PATH % [character, character, expression]
			if ResourceLoader.exists(path):
				ResourceLoader.load_threaded_request(path)


static func load_texture(path: String) -> Texture2D:
	if _cache.has(path):
		return _cache[path]
	var texture: Texture2D = null
	if ResourceLoader.exists(path):
		texture = load(path) as Texture2D
	_cache[path] = texture
	return texture


static func character_texture(character: String, expression: String) -> Texture2D:
	if SINGLE_IMAGE_CHARACTERS.has(character):
		var variants: Dictionary = SINGLE_IMAGE_VARIANTS.get(character, {})
		if variants.has(expression):
			return load_texture(str(variants[expression]))
		return load_texture(str(SINGLE_IMAGE_CHARACTERS[character]))
	var aliases: Dictionary = EXPRESSION_ALIAS.get(character, {})
	var file_expression: String = aliases.get(expression, expression)
	var texture := load_texture(CHARACTER_PATH % [character, character, file_expression])
	if texture == null and expression != DEFAULT_EXPRESSION:
		texture = load_texture(CHARACTER_PATH % [character, character, aliases.get(DEFAULT_EXPRESSION, DEFAULT_EXPRESSION)])
	return texture


# Texture used for dialogue portraits (2048x2048 sprites, waist at the bottom edge).
static func portrait_texture(character: String, expression: String) -> Texture2D:
	return character_texture(character, expression)


# Full-rect portrait for a dialogue slot: sprite fills the (square) slot, or a neutral bust-shaped box if missing.
static func make_portrait(character: String, expression: String) -> Control:
	var texture := portrait_texture(character, expression)
	if texture != null:
		var rect := TextureRect.new()
		rect.texture = texture
		rect.set_anchors_preset(Control.PRESET_FULL_RECT)
		rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		rect.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
		return rect
	var label_text := "[ MISSING SPRITE ]\n%s\n(%s)" % [character, expression]
	var box := make_placeholder(label_text, Vector2.ZERO)
	box.set_anchor(SIDE_LEFT, 0.22)
	box.set_anchor(SIDE_RIGHT, 0.78)
	box.set_anchor(SIDE_TOP, 0.14)
	box.set_anchor(SIDE_BOTTOM, 1.0)
	for side in [SIDE_LEFT, SIDE_RIGHT, SIDE_TOP, SIDE_BOTTOM]:
		box.set_offset(side, 0.0)
	return box


static func background_texture(background_id: String) -> Texture2D:
	return load_texture(BACKGROUND_PATH % background_id)


static func classroom_texture(id: String) -> Texture2D:
	return load_texture(CLASSROOM_PATH % id)


# Ending artwork: "good" (blue) or "bad" (red).
static func ending_texture(kind: String) -> Texture2D:
	return load_texture(ENDING_PATH % kind)


static func character_color(character: String) -> Color:
	return CHARACTER_COLORS.get(character, NPC_COLOR)


# Returns a Control showing the character's sprite, or a labelled rectangle if no sprite exists.
static func make_character_view(character: String, expression: String, size: Vector2) -> Control:
	var texture := character_texture(character, expression)
	if texture != null:
		var rect := TextureRect.new()
		rect.texture = texture
		rect.custom_minimum_size = size
		rect.size = size
		rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		rect.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
		return rect
	var label_text := character if expression == "" else "%s\n(%s)" % [character, expression]
	return make_placeholder(label_text, size)


# Plain neutral rectangle with a label. The colour argument is kept for old callers but ignored on purpose.
static func make_placeholder(label_text: String, size: Vector2, _color: Color = PLACEHOLDER_FILL) -> Control:
	var panel := Panel.new()
	panel.custom_minimum_size = size
	panel.size = size
	panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var style := StyleBoxFlat.new()
	style.bg_color = PLACEHOLDER_FILL
	style.set_border_width_all(2)
	style.border_color = PLACEHOLDER_BORDER
	panel.add_theme_stylebox_override("panel", style)
	var label := Label.new()
	label.text = label_text
	label.set_anchors_preset(Control.PRESET_FULL_RECT)
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	label.add_theme_font_size_override("font_size", 26)
	label.add_theme_color_override("font_color", Color(0.15, 0.15, 0.15))
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	panel.add_child(label)
	return panel


# Returns a full-rect Control: the background texture if it exists, otherwise a solid colour with a small label.
static func make_background(background_id: String) -> Control:
	var root := Control.new()
	root.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var texture := background_texture(background_id)
	if texture != null:
		var rect := TextureRect.new()
		rect.texture = texture
		rect.set_anchors_preset(Control.PRESET_FULL_RECT)
		rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		rect.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
		rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
		root.add_child(rect)
		return root
	var fill := ColorRect.new()
	fill.color = PLACEHOLDER_BG
	fill.set_anchors_preset(Control.PRESET_FULL_RECT)
	fill.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(fill)
	var text: String = BACKGROUND_LABELS.get(background_id, background_id)
	if text != "":
		# Centred at the top so it never sits under the day label (top-left) or the button bar (top-right).
		var label := Label.new()
		label.text = "[ BG: %s ]" % text
		label.anchor_right = 1.0
		label.offset_top = 16.0
		label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		label.add_theme_font_size_override("font_size", 16)
		label.add_theme_color_override("font_color", Color(1, 1, 1, 0.55))
		label.mouse_filter = Control.MOUSE_FILTER_IGNORE
		root.add_child(label)
	return root
