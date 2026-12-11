class_name MainMenu
extends Control

@export_file("*.tscn") var game_scene_path: String = "res://src/game/game.tscn"
@export var new_game_button: Button
@export var settings_button: Button
@export var main_panel: Control
@export var settings_menu: SettingsMenu
@export var ambient_music: AudioStream


func _ready() -> void:
	Audio.play_music(ambient_music)
	new_game_button.grab_focus()


func _on_new_game_pressed() -> void:
	get_tree().change_scene_to_file(game_scene_path)


func _on_settings_pressed() -> void:
	main_panel.hide()
	settings_menu.open()


func _on_settings_closed() -> void:
	main_panel.show()
	settings_button.grab_focus()


func _on_quit_pressed() -> void:
	get_tree().quit()
