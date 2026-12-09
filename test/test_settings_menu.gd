extends GutTest

const SETTINGS_PATH: String = "res://src/ui/settings/settings_menu.tscn"
const TEST_SETTINGS_PATH := "user://test_settings_menu.cfg"
const VOLUMES_PATH: String = "CenterContainer/VBoxContainer/Volumes"

var previous_settings_path: String
var closed_count: int


func before_each() -> void:
	for bus: StringName in [Audio.MASTER, Audio.MUSIC, Audio.SFX]:
		Audio.set_volume(bus, 1.0)
	previous_settings_path = Audio.settings_path
	Audio.settings_path = TEST_SETTINGS_PATH
	closed_count = 0


func after_each() -> void:
	Audio.settings_path = previous_settings_path
	DirAccess.remove_absolute(TEST_SETTINGS_PATH)
	for bus: StringName in [Audio.MASTER, Audio.MUSIC, Audio.SFX]:
		Audio.set_volume(bus, 1.0)


func test_copy_and_slider_ranges() -> void:
	var menu: SettingsMenu = _menu()
	assert_eq((menu.get_node("CenterContainer/VBoxContainer/Title") as Label).text, "Settings")
	assert_eq((menu.get_node(VOLUMES_PATH + "/MasterLabel") as Label).text, "Master")
	assert_eq((menu.get_node(VOLUMES_PATH + "/MusicLabel") as Label).text, "Music")
	assert_eq((menu.get_node(VOLUMES_PATH + "/SfxLabel") as Label).text, "Sound effects")
	assert_eq((menu.get_node("CenterContainer/VBoxContainer/Back") as Button).text, "Back")
	assert_eq(menu.master_slider.accessibility_name, "Master")
	assert_eq(menu.music_slider.accessibility_name, "Music")
	assert_eq(menu.sfx_slider.accessibility_name, "Sound effects")
	for slider: HSlider in [menu.master_slider, menu.music_slider, menu.sfx_slider]:
		assert_eq(slider.min_value, 0.0)
		assert_eq(slider.max_value, 1.0)
		assert_eq(slider.step, 0.05)


func test_open_syncs_sliders_focuses_master_and_writes_nothing() -> void:
	var menu: SettingsMenu = _menu()
	Audio.set_volume(Audio.MUSIC, 0.4)
	menu.open()
	assert_true(menu.visible)
	assert_almost_eq(menu.music_slider.value, 0.4, 0.001)
	assert_eq(menu.music_value.text, "40%")
	assert_eq(menu.master_value.text, "100%")
	assert_eq(menu.get_viewport().gui_get_focus_owner(), menu.master_slider)
	assert_false(FileAccess.file_exists(TEST_SETTINGS_PATH))


func test_slider_applies_volume_updates_label_and_saves() -> void:
	var menu: SettingsMenu = _menu()
	menu.open()
	menu.music_slider.value = 0.25
	assert_almost_eq(Audio.get_volume(Audio.MUSIC), 0.25, 0.001)
	assert_eq(menu.music_value.text, "25%")
	var config := ConfigFile.new()
	assert_eq(config.load(TEST_SETTINGS_PATH), OK)
	assert_almost_eq(config.get_value("audio", "Music") as float, 0.25, 0.001)


func test_back_button_closes_once() -> void:
	var menu: SettingsMenu = _menu()
	menu.open()
	(menu.get_node("CenterContainer/VBoxContainer/Back") as Button).pressed.emit()
	assert_false(menu.visible)
	assert_eq(closed_count, 1)


func test_ui_cancel_closes_only_while_visible() -> void:
	var menu: SettingsMenu = _menu()
	var cancel := InputEventAction.new()
	cancel.action = &"ui_cancel"
	cancel.pressed = true
	menu._unhandled_input(cancel)
	assert_eq(closed_count, 0)
	menu.open()
	menu._unhandled_input(cancel)
	assert_false(menu.visible)
	assert_eq(closed_count, 1)


func _menu() -> SettingsMenu:
	var menu: SettingsMenu = add_child_autofree((load(SETTINGS_PATH) as PackedScene).instantiate())
	menu.closed.connect(func() -> void: closed_count += 1)
	return menu
