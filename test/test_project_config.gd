extends GutTest
## Guards the project settings the game design and CLAUDE.md rely on.

const ACTIONS: Array[StringName] = [
	&"move_up", &"move_down", &"move_left", &"move_right",
	&"light_attack", &"heavy_attack", &"dash", &"interact", &"transform", &"summon",
]

const LAYERS: Dictionary[int, String] = {
	1: "world", 2: "player", 3: "enemies", 4: "player_hitbox", 5: "enemy_hitbox", 6: "interactable",
}


func test_main_scene_loads() -> void:
	var path: String = ProjectSettings.get_setting("application/run/main_scene", "")
	assert_true(ResourceLoader.exists(path), "main scene must be set and exist")
	if OS.has_environment("AILEEN_NO_ASSETS"):
		return  # loading it needs the gitignored Pixel Crawler packs
	assert_not_null(load(path) as PackedScene, "main scene must load")


func test_pixel_art_display() -> void:
	assert_eq(ProjectSettings.get_setting("display/window/size/viewport_width"), 640)
	assert_eq(ProjectSettings.get_setting("display/window/size/viewport_height"), 360)
	assert_eq(ProjectSettings.get_setting("display/window/stretch/mode"), "viewport")
	assert_eq(ProjectSettings.get_setting("display/window/stretch/scale_mode"), "integer")
	assert_eq(ProjectSettings.get_setting("rendering/textures/canvas_textures/default_texture_filter"), 0, "nearest filter")


func test_every_action_has_keyboard_or_mouse_and_pad() -> void:
	for action: StringName in ACTIONS:
		assert_true(InputMap.has_action(action), "missing action %s" % action)
		if not InputMap.has_action(action):
			continue
		var events: Array[InputEvent] = InputMap.action_get_events(action)
		assert_true(events.any(func(e: InputEvent) -> bool: return e is InputEventKey or e is InputEventMouseButton),
			"%s needs a keyboard/mouse binding" % action)
		assert_true(events.any(func(e: InputEvent) -> bool: return e is InputEventJoypadButton or e is InputEventJoypadMotion),
			"%s needs a controller binding" % action)


func test_no_two_actions_share_a_binding() -> void:
	var seen: Dictionary[String, StringName] = {}
	for action: StringName in ACTIONS:
		if not InputMap.has_action(action):
			continue
		for event: InputEvent in InputMap.action_get_events(action):
			var key: String = event.as_text()
			assert_false(seen.has(key), "%s bound to both %s and %s" % [key, seen.get(key, &""), action])
			seen[key] = action


func test_physics_layer_names() -> void:
	for bit: int in LAYERS:
		assert_eq(ProjectSettings.get_setting("layer_names/2d_physics/layer_%d" % bit), LAYERS[bit])
