class_name SettingsMenu
extends Control

signal closed

@export var master_slider: HSlider
@export var master_value: Label
@export var music_slider: HSlider
@export var music_value: Label
@export var sfx_slider: HSlider
@export var sfx_value: Label


func _ready() -> void:
	master_slider.value_changed.connect(_on_volume_changed.bind(Audio.MASTER, master_value))
	music_slider.value_changed.connect(_on_volume_changed.bind(Audio.MUSIC, music_value))
	sfx_slider.value_changed.connect(_on_volume_changed.bind(Audio.SFX, sfx_value))


func open() -> void:
	_sync(master_slider, master_value, Audio.MASTER)
	_sync(music_slider, music_value, Audio.MUSIC)
	_sync(sfx_slider, sfx_value, Audio.SFX)
	show()
	master_slider.grab_focus()


func _unhandled_input(event: InputEvent) -> void:
	if visible and event.is_action_pressed(&"ui_cancel"):
		get_viewport().set_input_as_handled()
		_close()


func _sync(slider: HSlider, label: Label, bus: StringName) -> void:
	slider.set_value_no_signal(Audio.get_volume(bus))
	label.text = _percent(slider.value)


func _percent(volume: float) -> String:
	return "%d%%" % roundi(volume * 100.0)


func _on_volume_changed(value: float, bus: StringName, label: Label) -> void:
	Audio.set_volume(bus, value)
	label.text = _percent(value)
	Audio.save_settings()


func _on_back_pressed() -> void:
	_close()


func _close() -> void:
	hide()
	closed.emit()
