extends GutTest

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


func _players() -> Array[AudioStreamPlayer]:
	var found: Array[AudioStreamPlayer] = []
	for child in audio.get_children():
		if child is AudioStreamPlayer:
			found.append(child)
	return found


func _other(player: AudioStreamPlayer) -> AudioStreamPlayer:
	var players := _players()
	return players[1] if players[0] == player else players[0]


func test_music_players_created_silent() -> void:
	var players := _players()
	assert_eq(players.size(), 2)
	for player in players:
		assert_eq(player.bus, &"Music")
		assert_null(player.stream)
		assert_false(player.playing)
		assert_eq(player.volume_linear, 0.0)


func test_instant_switch_swaps_active() -> void:
	var a := AudioStreamGenerator.new()
	var b := AudioStreamGenerator.new()
	var first: AudioStreamPlayer = audio._active
	audio.play_music(a, 0.0)
	var second: AudioStreamPlayer = audio._active
	assert_ne(second, first)
	assert_eq(second.stream, a)
	assert_eq(second.volume_linear, 1.0)
	audio.play_music(b, 0.0)
	assert_eq(audio._active, first)
	assert_eq(first.stream, b)
	assert_eq(second.volume_linear, 0.0)
	assert_false(second.playing)


func test_crossfade_ends_with_incoming_full_outgoing_stopped() -> void:
	audio.play_music(AudioStreamGenerator.new(), 0.0)
	var outgoing: AudioStreamPlayer = audio._active
	audio.play_music(AudioStreamGenerator.new(), 0.2)
	var incoming: AudioStreamPlayer = audio._active
	assert_ne(incoming, outgoing)
	assert_lt(incoming.volume_linear, 1.0)
	await wait_seconds(0.3)
	assert_eq(incoming.volume_linear, 1.0)
	assert_eq(outgoing.volume_linear, 0.0)
	assert_false(outgoing.playing)


func test_same_stream_is_noop() -> void:
	var a := AudioStreamGenerator.new()
	audio.play_music(a, 0.0)
	var active: AudioStreamPlayer = audio._active
	audio.play_music(a, 1.0)
	assert_eq(audio._active, active)
	assert_eq(active.stream, a)
	assert_eq(active.volume_linear, 1.0)
	assert_null(_other(active).stream)


func test_null_fades_out() -> void:
	audio.play_music(AudioStreamGenerator.new(), 0.0)
	var old: AudioStreamPlayer = audio._active
	audio.play_music(null, 0.2)
	await wait_seconds(0.3)
	assert_null(audio._active.stream)
	assert_eq(old.volume_linear, 0.0)
	for player in _players():
		assert_false(player.playing)


func test_null_on_fresh_autoload_changes_nothing() -> void:
	var active: AudioStreamPlayer = audio._active
	audio.play_music(null, 0.2)
	assert_eq(audio._active, active)
	assert_eq(active.volume_linear, 0.0)


func test_rapid_switch_settles_on_last() -> void:
	var c := AudioStreamGenerator.new()
	audio.play_music(AudioStreamGenerator.new(), 0.2)
	audio.play_music(AudioStreamGenerator.new(), 0.2)
	audio.play_music(c, 0.2)
	var last: AudioStreamPlayer = audio._active
	await wait_seconds(0.3)
	assert_eq(last.stream, c)
	assert_eq(last.volume_linear, 1.0)
	var other := _other(last)
	assert_eq(other.volume_linear, 0.0)
	assert_false(other.playing)


func test_bus_volume_independent_of_fade() -> void:
	audio.play_music(AudioStreamGenerator.new(), 0.0)
	audio.set_volume(audio.MUSIC, 0.3)
	assert_eq(audio._active.volume_linear, 1.0)
	assert_eq(_other(audio._active).volume_linear, 0.0)
