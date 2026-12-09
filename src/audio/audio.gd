extends Node
## Autoload `Audio`: owner of the audio bus names and volumes (engine-global AudioServer state).
## No class_name: it would clash with the autoload's global name.

const MASTER := &"Master"
const MUSIC := &"Music"
const SFX := &"SFX"


## Sets a bus volume in linear units, clamped to [0, 1]; 0 is silent.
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
