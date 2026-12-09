extends GutTest

const MENU_PATH: String = "res://src/game/main_menu.tscn"
const BUTTONS_PATH: String = "CenterContainer/VBoxContainer/Buttons"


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


func test_settings_disabled_and_skipped_by_focus() -> void:
	var menu: MainMenu = _menu()
	if menu == null:
		return
	var settings: Button = menu.get_node(BUTTONS_PATH + "/Settings")
	assert_true(settings.disabled)
	assert_eq(settings.focus_mode, Control.FOCUS_NONE)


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
	var quit: Button = menu.get_node(BUTTONS_PATH + "/Quit")
	assert_true(new_game.pressed.is_connected(menu._on_new_game_pressed))
	assert_true(quit.pressed.is_connected(menu._on_quit_pressed))


func _menu() -> MainMenu:
	if OS.has_environment("AILEEN_NO_ASSETS"):
		pending("Pixel Crawler packs not available")
		return null
	return add_child_autofree((load(MENU_PATH) as PackedScene).instantiate())
