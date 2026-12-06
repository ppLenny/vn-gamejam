class_name Tr
extends RefCounted
## Tiny translation helper. Game text is written in Indonesian (the default language);
## Tr.t("teks") returns the English version from res://dialogue/ui_en.json when English is selected.
## Anything without an entry is shown unchanged, so a missing translation never breaks a screen.

const TABLE_PATH := "res://dialogue/ui_en.json"

static var _table: Dictionary = {}


static func is_english() -> bool:
	return GameSettings.language == "en"


static func t(text: String) -> String:
	if not is_english():
		return text
	if _table.is_empty():
		var resource := load(TABLE_PATH) as JSON
		if resource != null and typeof(resource.data) == TYPE_DICTIONARY:
			_table = resource.data
	return str(_table.get(text, text))
