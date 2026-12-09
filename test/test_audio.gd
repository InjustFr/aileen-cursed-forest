extends GutTest

const BUSES: Array[StringName] = [&"Master", &"Music", &"SFX"]

const TEST_PATH := "user://test_audio_settings.cfg"

var audio: Node


func before_each() -> void:
	_reset_buses()
	audio = _new_audio()


# AudioServer is global: put every bus back to 0 dB.
func after_each() -> void:
	_reset_buses()
	DirAccess.remove_absolute(TEST_PATH)


func test_bus_layout() -> void:
	assert_eq(AudioServer.bus_count, 3)
	for bus in BUSES:
		assert_ne(AudioServer.get_bus_index(bus), -1, "bus %s exists" % bus)
	assert_eq(AudioServer.get_bus_send(AudioServer.get_bus_index(&"Music")), &"Master")
	assert_eq(AudioServer.get_bus_send(AudioServer.get_bus_index(&"SFX")), &"Master")


func test_pre_run_hook_redirected_autoload_settings() -> void:
	assert_ne(Audio.settings_path, "user://settings.cfg")


func test_autoload_registered() -> void:
	assert_eq(ProjectSettings.get_setting("autoload/Audio"), "*res://src/audio/audio.gd")


func test_constants_match_buses() -> void:
	assert_eq([audio.MASTER, audio.MUSIC, audio.SFX], BUSES)


func test_volume_round_trip_leaves_other_buses() -> void:
	audio.set_volume(audio.MUSIC, 0.5)
	assert_almost_eq(audio.get_volume(audio.MUSIC), 0.5, 0.001)
	assert_almost_eq(audio.get_volume(audio.SFX), 1.0, 0.001)
	assert_almost_eq(audio.get_volume(audio.MASTER), 1.0, 0.001)


func test_volume_is_clamped() -> void:
	audio.set_volume(audio.SFX, 2.0)
	assert_almost_eq(audio.get_volume(audio.SFX), 1.0, 0.001)
	audio.set_volume(audio.SFX, -1.0)
	assert_almost_eq(audio.get_volume(audio.SFX), 0.0, 0.001)


func test_unknown_bus_pushes_error_and_changes_nothing() -> void:
	audio.set_volume(&"Nope", 0.5)
	assert_push_error("Audio: unknown bus Nope")
	assert_eq(audio.get_volume(&"Nope"), 0.0)
	assert_push_error("Audio: unknown bus Nope")
	for bus in BUSES:
		assert_almost_eq(audio.get_volume(bus), 1.0, 0.001)


func test_missing_file_keeps_defaults_and_writes_nothing() -> void:
	for bus in BUSES:
		assert_almost_eq(audio.get_volume(bus), 1.0, 0.001)
	assert_false(FileAccess.file_exists(TEST_PATH))


func test_save_then_load_restores_volumes() -> void:
	audio.set_volume(audio.MASTER, 0.5)
	audio.set_volume(audio.MUSIC, 0.25)
	audio.set_volume(audio.SFX, 0.0)
	audio.save_settings()
	_reset_buses()
	audio.load_settings()
	assert_almost_eq(audio.get_volume(audio.MASTER), 0.5, 0.001)
	assert_almost_eq(audio.get_volume(audio.MUSIC), 0.25, 0.001)
	assert_almost_eq(audio.get_volume(audio.SFX), 0.0, 0.001)


func test_fresh_instance_applies_saved_file_in_ready() -> void:
	audio.set_volume(audio.MUSIC, 0.4)
	audio.save_settings()
	_reset_buses()
	_new_audio()
	assert_almost_eq(AudioServer.get_bus_volume_linear(AudioServer.get_bus_index(&"Music")), 0.4, 0.001)


func test_bad_values_are_ignored_or_clamped() -> void:
	var config := ConfigFile.new()
	config.set_value("audio", "Music", "loud")
	config.set_value("audio", "SFX", 5.0)
	config.set_value("audio", "Master", 0.5)
	config.set_value("audio", "Unknown", 0.1)
	config.set_value("video", "Fullscreen", true)
	config.save(TEST_PATH)
	audio.load_settings()
	assert_almost_eq(audio.get_volume(audio.MASTER), 0.5, 0.001)
	assert_almost_eq(audio.get_volume(audio.MUSIC), 1.0, 0.001)
	assert_almost_eq(audio.get_volume(audio.SFX), 1.0, 0.001)


func test_non_finite_values_are_ignored() -> void:
	var file := FileAccess.open(TEST_PATH, FileAccess.WRITE)
	file.store_string("[audio]\nMaster=nan\nMusic=inf\n")
	file.close()
	audio.load_settings()
	assert_almost_eq(audio.get_volume(audio.MASTER), 1.0, 0.001)
	assert_almost_eq(audio.get_volume(audio.MUSIC), 1.0, 0.001)


func test_unparsable_file_warns_and_keeps_defaults() -> void:
	var file := FileAccess.open(TEST_PATH, FileAccess.WRITE)
	file.store_string("[audio\nMaster=")
	file.close()
	audio.load_settings()
	assert_push_warning("Audio: cannot read settings")
	assert_engine_error("ConfigFile parse error")
	for bus in BUSES:
		assert_almost_eq(audio.get_volume(bus), 1.0, 0.001)


func test_save_keeps_other_sections() -> void:
	var config := ConfigFile.new()
	config.set_value("video", "Fullscreen", true)
	config.save(TEST_PATH)
	audio.save_settings()
	config.load(TEST_PATH)
	assert_eq(config.get_value("video", "Fullscreen"), true)
	assert_almost_eq(config.get_value("audio", "Music") as float, 1.0, 0.001)


func _new_audio() -> Node:
	var instance: Node = load("res://src/audio/audio.gd").new()
	instance.settings_path = TEST_PATH
	return add_child_autofree(instance)


func _reset_buses() -> void:
	for bus in BUSES:
		AudioServer.set_bus_volume_linear(AudioServer.get_bus_index(bus), 1.0)
