extends GutTest

const MENU_PATH: String = "res://src/game/main_menu.tscn"
const BUTTONS_PATH: String = "CenterContainer/VBoxContainer/Buttons"
const TEST_SETTINGS_PATH := "user://test_menu_settings.cfg"

var previous_settings_path: String


func before_each() -> void:
	for bus: StringName in [Audio.MASTER, Audio.MUSIC, Audio.SFX]:
		Audio.set_volume(bus, 1.0)
	previous_settings_path = Audio.settings_path
	Audio.settings_path = TEST_SETTINGS_PATH


func after_each() -> void:
	Audio.play_music(null, 0.0)
	Audio.settings_path = previous_settings_path
	DirAccess.remove_absolute(TEST_SETTINGS_PATH)
	for bus: StringName in [Audio.MASTER, Audio.MUSIC, Audio.SFX]:
		Audio.set_volume(bus, 1.0)


func test_title_and_buttons_copy() -> void:
	var menu: MainMenu = _menu()
	if menu == null:
		return
	assert_eq((menu.get_node("CenterContainer/VBoxContainer/Title") as Label).text, "Aileen and the Cursed Forest")
	var labels: Array[String] = []
	for button: Node in menu.get_node(BUTTONS_PATH).get_children():
		labels.append((button as Button).text)
	assert_eq(labels, ["New game", "Settings", "Quit"] as Array[String])


func test_new_game_has_focus_after_ready() -> void:
	var menu: MainMenu = _menu()
	if menu == null:
		return
	assert_eq(menu.get_viewport().gui_get_focus_owner(), menu.new_game_button)


func test_settings_enabled_and_focusable() -> void:
	var menu: MainMenu = _menu()
	if menu == null:
		return
	var settings: Button = menu.get_node(BUTTONS_PATH + "/Settings")
	assert_false(settings.disabled)
	assert_eq(settings.focus_mode, Control.FOCUS_ALL)


func test_settings_opens_and_back_restores_menu_focus() -> void:
	var menu: MainMenu = _menu()
	if menu == null:
		return
	var settings: Button = menu.get_node(BUTTONS_PATH + "/Settings")
	settings.pressed.emit()
	assert_false(menu.main_panel.visible)
	assert_true(menu.settings_menu.visible)
	assert_eq(menu.get_viewport().gui_get_focus_owner(), menu.settings_menu.master_slider)
	menu.settings_menu.get_node("CenterContainer/VBoxContainer/Back").pressed.emit()
	assert_true(menu.main_panel.visible)
	assert_false(menu.settings_menu.visible)
	assert_eq(menu.get_viewport().gui_get_focus_owner(), settings)


func test_ambient_music_defaults_to_null() -> void:
	var menu: MainMenu = _menu()
	if menu == null:
		return
	assert_null(menu.ambient_music)


func test_opening_requests_ambient_music() -> void:
	if OS.has_environment("AILEEN_NO_ASSETS"):
		pending("Pixel Crawler packs not available")
		return
	var stream := AudioStreamGenerator.new()
	var menu: MainMenu = (load(MENU_PATH) as PackedScene).instantiate()
	menu.ambient_music = stream
	add_child_autofree(menu)
	assert_eq(Audio._active.stream, stream)


func test_game_scene_is_game() -> void:
	var menu: MainMenu = _menu()
	if menu == null:
		return
	assert_eq(menu.game_scene.resource_path, "res://src/game/game.tscn")


func test_buttons_wired_to_handlers() -> void:
	var menu: MainMenu = _menu()
	if menu == null:
		return
	var new_game: Button = menu.get_node(BUTTONS_PATH + "/NewGame")
	var settings: Button = menu.get_node(BUTTONS_PATH + "/Settings")
	var quit: Button = menu.get_node(BUTTONS_PATH + "/Quit")
	assert_true(new_game.pressed.is_connected(menu._on_new_game_pressed))
	assert_true(settings.pressed.is_connected(menu._on_settings_pressed))
	assert_true(menu.settings_menu.closed.is_connected(menu._on_settings_closed))
	assert_true(quit.pressed.is_connected(menu._on_quit_pressed))


func _menu() -> MainMenu:
	if OS.has_environment("AILEEN_NO_ASSETS"):
		pending("Pixel Crawler packs not available")
		return null
	return add_child_autofree((load(MENU_PATH) as PackedScene).instantiate())
