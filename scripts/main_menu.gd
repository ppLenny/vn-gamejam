extends Control

# Scene yang dibuka saat tombol Play ditekan.
# Sementara memakai scenes/control.tscn yang sudah ada di project.
# Ganti ke scene gameplay/VN yang sebenarnya nanti.
const GAME_SCENE_PATH := "res://scenes/control.tscn"


func _on_play_button_pressed() -> void:
	get_tree().change_scene_to_file(GAME_SCENE_PATH)


func _on_quit_button_pressed() -> void:
	get_tree().quit()
