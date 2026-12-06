class_name EndingScreen
extends MinigameBase
## Ending card. In title mode it shows the ending and a Continue button (before the epilogue).
## In final mode it shows the closing stats with Replay / Main Menu buttons.
## Emits finished({"action": "continue" | "replay" | "menu"}).

static func get_ending_data(ending: int) -> Dictionary:
	if ending == GameState.Ending.EARNED_FAILURE:
		return {
			"title": "Earned Failure",
			"tag": "Good Ending",
			"text": Tr.t("Dani tidak lulus. Empat hari memang tidak cukup. Tapi usahanya nyata, dan Dani keluar dari ruang ujian dengan tenang. Rakha menunggu di luar."),
		}
	if ending == GameState.Ending.HOLLOW_VICTORY:
		return {
			"title": "Hollow Victory",
			"tag": "Bad Ending",
			"text": Tr.t("Dani lulus lewat jalan pintas. Nilainya ada, tapi rasanya kosong. Dani makin yakin tidak bisa apa-apa tanpa bantuan."),
		}
	if ending == GameState.Ending.CAUGHT:
		return {
			"title": "Caught",
			"tag": "Game Over",
			"text": Tr.t("Contekan ketahuan. Lembar jawaban ditarik dari meja Dani."),
		}
	if ending == GameState.Ending.FAIL_READY_ALONE:
		return {
			"title": Tr.t("Fail - Siap Sendirian"),
			"tag": "Game Over",
			"text": Tr.t("Dani sudah berusaha jujur dan tetap tenang. Tapi tidak ada yang menunggu di luar kelas."),
		}
	if ending == GameState.Ending.EARNED_PASS:
		return {
			"title": "Earned Pass",
			"tag": "Bonus Ending",
			"text": Tr.t("Dani lulus murni dengan usahanya sendiri, tanpa jalan pintas."),
		}
	return {
		"title": Tr.t("Fail - Kurang Persiapan"),
		"tag": "Game Over",
		"text": Tr.t("Dani tidak lulus dan merasa panik dan menyesal. Persiapannya belum cukup."),
	}


# Good endings get the blue art, every other ending gets the red one.
static func is_good_ending(ending: int) -> bool:
	return ending == GameState.Ending.EARNED_FAILURE or ending == GameState.Ending.EARNED_PASS


## When true, shows Replay / Main Menu instead of Continue.
var final_mode: bool = false


func _build() -> void:
	var data := get_ending_data(GameState.ending)

	var center := CenterContainer.new()
	_content.add_child(center)

	var panel := UITheme.make_panel(18)
	panel.custom_minimum_size = Vector2(620, 0)
	center.add_child(panel)

	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 14)
	panel.add_child(column)

	var art := Art.ending_texture("good" if is_good_ending(GameState.ending) else "bad")
	if art != null:
		var art_rect := TextureRect.new()
		art_rect.texture = art
		art_rect.custom_minimum_size = Vector2(0, 300)
		art_rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		art_rect.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		art_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
		column.add_child(art_rect)

	var tag := UITheme.make_label(str(data["tag"]).to_upper(), 20, "muted")
	tag.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	column.add_child(tag)

	var title := UITheme.make_label(str(data["title"]), 42, "accent")
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	column.add_child(title)

	var text := UITheme.make_label(str(data["text"]), 22)
	text.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	column.add_child(text)

	if final_mode:
		var result := GameState.exam_result
		var summary := Tr.t("Benar %d / %d   |   Skill %d   Integrity %d   Trust %d") % [
			int(result.get("correct", 0)), ExamSession.QUESTION_COUNT,
			GameState.stats.Skill_Matematika, GameState.stats.Integrity, GameState.stats.Trust,
		]
		var summary_label := UITheme.make_label(summary, 18, "muted")
		summary_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		column.add_child(summary_label)

		var row := HBoxContainer.new()
		row.alignment = BoxContainer.ALIGNMENT_CENTER
		row.add_theme_constant_override("separation", 16)
		column.add_child(row)
		var replay := UITheme.make_button(Tr.t("Main Lagi"), Vector2(200, 52), 22)
		replay.pressed.connect(func() -> void: finished.emit({"action": "replay"}))
		row.add_child(replay)
		var menu := UITheme.make_button(Tr.t("Menu Utama"), Vector2(200, 52), 22)
		menu.pressed.connect(func() -> void: finished.emit({"action": "menu"}))
		row.add_child(menu)
	else:
		var next := UITheme.make_button(Tr.t("Lanjut"), Vector2(200, 52), 22)
		next.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		next.pressed.connect(func() -> void: finished.emit({"action": "continue"}))
		column.add_child(next)
