extends Node
# no class_name: it would clash with the autoload's global name

const MASTER := &"Master"
const MUSIC := &"Music"
const SFX := &"SFX"

var _active: AudioStreamPlayer
var _idle: AudioStreamPlayer
var _tween: Tween


func _ready() -> void:
	_active = _make_player(&"MusicA")
	_idle = _make_player(&"MusicB")


func play_music(stream: AudioStream, fade: float = 1.0) -> void:
	if stream == _active.stream:
		return
	if _tween:
		_tween.kill()
	var outgoing := _active
	var incoming := _idle
	incoming.stop()
	incoming.stream = stream
	incoming.volume_linear = 0.0
	if stream:
		incoming.play()
	_active = incoming
	_idle = outgoing
	if fade <= 0.0:
		incoming.volume_linear = 1.0
		outgoing.volume_linear = 0.0
		outgoing.stop()
		return
	_tween = create_tween().set_parallel()
	_tween.tween_property(incoming, "volume_linear", 1.0, fade)
	_tween.tween_property(outgoing, "volume_linear", 0.0, fade)
	_tween.finished.connect(outgoing.stop)


func set_volume(bus: StringName, linear: float) -> void:
	var index := _index(bus)
	if index != -1:
		AudioServer.set_bus_volume_linear(index, clampf(linear, 0.0, 1.0))


func get_volume(bus: StringName) -> float:
	var index := _index(bus)
	return 0.0 if index == -1 else AudioServer.get_bus_volume_linear(index)


func _index(bus: StringName) -> int:
	var index := AudioServer.get_bus_index(bus)
	if index == -1:
		push_error("Audio: unknown bus %s" % bus)
	return index


func _make_player(player_name: StringName) -> AudioStreamPlayer:
	var player := AudioStreamPlayer.new()
	player.name = player_name
	player.bus = MUSIC
	player.volume_linear = 0.0
	add_child(player)
	return player
