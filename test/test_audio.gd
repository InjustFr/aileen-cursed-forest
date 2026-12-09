extends GutTest
## Guards the bus layout, the autoload registration and the volume API of Audio.

const BUSES: Array[StringName] = [&"Master", &"Music", &"SFX"]

var audio: Node


func before_each() -> void:
	audio = add_child_autofree(load("res://src/audio/audio.gd").new())


# AudioServer is global: put every bus back to 0 dB.
func after_each() -> void:
	for bus in BUSES:
		AudioServer.set_bus_volume_linear(AudioServer.get_bus_index(bus), 1.0)


func test_bus_layout() -> void:
	assert_eq(AudioServer.bus_count, 3)
	for bus in BUSES:
		assert_ne(AudioServer.get_bus_index(bus), -1, "bus %s exists" % bus)
	assert_eq(AudioServer.get_bus_send(AudioServer.get_bus_index(&"Music")), &"Master")
	assert_eq(AudioServer.get_bus_send(AudioServer.get_bus_index(&"SFX")), &"Master")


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
