extends Node
# no class_name: it would clash with the autoload's global name

const MASTER := &"Master"
const MUSIC := &"Music"
const SFX := &"SFX"
const SETTINGS_SECTION := "audio"

var settings_path := "user://settings.cfg"


func _ready() -> void:
	load_settings()


func set_volume(bus: StringName, linear: float) -> void:
	var index := _index(bus)
	if index != -1:
		AudioServer.set_bus_volume_linear(index, clampf(linear, 0.0, 1.0))


func get_volume(bus: StringName) -> float:
	var index := _index(bus)
	return 0.0 if index == -1 else AudioServer.get_bus_volume_linear(index)


func load_settings() -> void:
	var config := ConfigFile.new()
	var error := config.load(settings_path)
	if error == ERR_FILE_NOT_FOUND:
		return
	if error != OK:
		push_warning("Audio: cannot read settings (error %d)" % error)
		return
	for bus: StringName in [MASTER, MUSIC, SFX]:
		var value: Variant = config.get_value(SETTINGS_SECTION, bus, NAN)
		if (typeof(value) == TYPE_INT or typeof(value) == TYPE_FLOAT) and is_finite(value as float):
			set_volume(bus, value as float)


func save_settings() -> void:
	var config := ConfigFile.new()
	config.load(settings_path)
	for bus: StringName in [MASTER, MUSIC, SFX]:
		config.set_value(SETTINGS_SECTION, bus, get_volume(bus))
	var error := config.save(settings_path)
	if error != OK:
		push_error("Audio: cannot save settings (error %d)" % error)


func _index(bus: StringName) -> int:
	var index := AudioServer.get_bus_index(bus)
	if index == -1:
		push_error("Audio: unknown bus %s" % bus)
	return index
