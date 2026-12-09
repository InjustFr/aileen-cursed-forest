extends GutTest

const ACTIONS: Array[StringName] = [
	&"move_up", &"move_down", &"move_left", &"move_right",
	&"light_attack", &"heavy_attack", &"dash", &"interact", &"transform", &"summon",
]

const AIM_ACTIONS: Dictionary[StringName, Vector2i] = {
	&"aim_left": Vector2i(2, -1), &"aim_right": Vector2i(2, 1),
	&"aim_up": Vector2i(3, -1), &"aim_down": Vector2i(3, 1),
}

const LAYERS: Dictionary[int, String] = {
	1: "world", 2: "player", 3: "enemies", 4: "player_hitbox", 5: "enemy_hitbox", 6: "interactable",
}


func test_main_scene_loads() -> void:
	var path: String = ProjectSettings.get_setting("application/run/main_scene", "")
	assert_eq(path, "res://src/game/main_menu.tscn")
	assert_true(ResourceLoader.exists(path), "main scene must be set and exist")
	if OS.has_environment("AILEEN_NO_ASSETS"):
		return  # the menu holds game.tscn, which needs the gitignored Pixel Crawler packs
	assert_not_null(load(path) as PackedScene, "main scene must load")


func test_game_scene_loads() -> void:
	var path: String = "res://src/game/game.tscn"
	assert_true(ResourceLoader.exists(path), "game scene must exist")
	if OS.has_environment("AILEEN_NO_ASSETS"):
		return
	assert_not_null(load(path) as PackedScene, "game scene must load")


func test_ui_accept_has_pad_a_and_keeps_keyboard() -> void:
	var events: Array[InputEvent] = InputMap.action_get_events(&"ui_accept")
	var keys: Array[Key] = []
	var pad_buttons: Array[JoyButton] = []
	for event: InputEvent in events:
		if event is InputEventKey:
			keys.append((event as InputEventKey).keycode)
		elif event is InputEventJoypadButton:
			pad_buttons.append((event as InputEventJoypadButton).button_index)
	assert_has(keys, KEY_ENTER)
	assert_has(keys, KEY_KP_ENTER)
	assert_has(keys, KEY_SPACE)
	assert_has(pad_buttons, JOY_BUTTON_A)


func test_pixel_art_display() -> void:
	assert_eq(ProjectSettings.get_setting("display/window/size/viewport_width"), 640)
	assert_eq(ProjectSettings.get_setting("display/window/size/viewport_height"), 360)
	assert_eq(ProjectSettings.get_setting("display/window/stretch/mode"), "viewport")
	assert_eq(ProjectSettings.get_setting("display/window/stretch/scale_mode"), "integer")
	assert_eq(ProjectSettings.get_setting("rendering/textures/canvas_textures/default_texture_filter"), 0, "nearest filter")
	assert_eq(ProjectSettings.get_setting("rendering/2d/snap/snap_2d_transforms_to_pixel"), true, "pixel snap")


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


func test_aim_actions_are_right_stick_only() -> void:
	for action: StringName in AIM_ACTIONS:
		assert_true(InputMap.has_action(action), "missing action %s" % action)
		if not InputMap.has_action(action):
			continue
		assert_almost_eq(InputMap.action_get_deadzone(action), 0.2, 0.001, action)
		var events: Array[InputEvent] = InputMap.action_get_events(action)
		assert_eq(events.size(), 1, action)
		var motion := events[0] as InputEventJoypadMotion
		assert_not_null(motion, "%s must be a joypad motion" % action)
		if motion != null:
			assert_eq(Vector2i(motion.axis, signi(int(motion.axis_value))), AIM_ACTIONS[action], action)


func test_no_two_actions_share_a_binding() -> void:
	var seen: Dictionary[String, StringName] = {}
	for action: StringName in ACTIONS + AIM_ACTIONS.keys():
		if not InputMap.has_action(action):
			continue
		for event: InputEvent in InputMap.action_get_events(action):
			var key: String = event.as_text()
			assert_false(seen.has(key), "%s bound to both %s and %s" % [key, seen.get(key, &""), action])
			seen[key] = action


func test_physics_layer_names() -> void:
	for bit: int in LAYERS:
		assert_eq(ProjectSettings.get_setting("layer_names/2d_physics/layer_%d" % bit), LAYERS[bit])
