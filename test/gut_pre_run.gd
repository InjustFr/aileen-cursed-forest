extends GutHookScript


func run() -> void:
	Audio.settings_path = "user://test_settings.cfg"
	for bus: StringName in [Audio.MASTER, Audio.MUSIC, Audio.SFX]:
		Audio.set_volume(bus, 1.0)
