extends "res://.claude/skills/verify-aileen/scripts/driver.gd"

var hurt_flashes: Array[Color] = []
var dummy_lows: Array[int] = []
var dashes: int = 0


func steps() -> void:
	await menu_and_settings()
	controls()
	await tap(KEY_ENTER)
	check(await until(func() -> bool: return current_scene != null and current_scene.name == "Game"), "New game opened the game scene")
	await frames(3)
	var room: Node = current_scene.get("room")
	var player: Node2D = room.get("player")
	var dummy: Node2D = room.find_child("TargetDummy", true, false)
	room_and_hud(room, player)
	await walk_aim_dash(player, dummy)
	await attacks(player, dummy)
	await summon_and_damage(room, player, dummy)
	save("tour")


func menu_and_settings() -> void:
	check(current_scene.name == "MainMenu", "launch: the main menu")
	for words: String in ["Aileen and the Cursed Forest", "New game", "Settings", "Quit"]:
		check(find_text(words) != null, "menu shows: %s" % words)
	check((find_text("New game") as Button).has_focus(), "menu: New game focused")
	var settings: Control = current_scene.get("settings_menu")
	var panel: Control = current_scene.get("main_panel")
	await tap(KEY_DOWN)
	check((find_text("Settings") as Button).has_focus(), "menu: Down focuses Settings")
	await tap(KEY_ENTER)
	await frames(2)
	check(settings.visible and not panel.visible, "settings: opened over the menu")
	for words: String in ["Master", "Music", "Sound effects", "Back"]:
		check(find_text(words, settings) != null, "settings shows: %s" % words)
	var master: Label = settings.get("master_value")
	var music: Label = settings.get("music_value")
	var sfx: Label = settings.get("sfx_value")
	check(master.text == "100%" and music.text == "100%" and sfx.text == "100%", "settings: all volumes start at 100%")
	await tap(KEY_LEFT)
	await tap(KEY_LEFT)
	await tap(KEY_DOWN)
	await tap(KEY_LEFT)
	await tap(KEY_DOWN)
	await tap(KEY_LEFT)
	await tap(KEY_LEFT)
	await tap(KEY_LEFT)
	note("volumes", [master.text, music.text, sfx.text])
	check(master.text == "90%" and music.text == "95%" and sfx.text == "85%", "settings: Left lowers each slider by 5%")
	var config: ConfigFile = ConfigFile.new()
	check(config.load("user://settings.cfg") == OK, "settings: user://settings.cfg written")
	check(is_equal_approx(config.get_value("audio", "Master", 0.0) as float, 0.9), "settings.cfg: Master 0.9")
	check(is_equal_approx(config.get_value("audio", "SFX", 0.0) as float, 0.85), "settings.cfg: SFX 0.85")
	await tap(KEY_DOWN)
	check((find_text("Back") as Button).has_focus(), "settings: Down reaches Back")
	await tap(KEY_ENTER)
	check(not settings.visible and panel.visible and (find_text("Settings") as Button).has_focus(), "settings: Back shows the menu, Settings focused")
	await tap(KEY_ENTER)
	await tap(KEY_ESCAPE)
	check(not settings.visible and panel.visible, "settings: Esc closes it too")
	var audio: Node = root.get_node("Audio")
	config.set_value("audio", "Music", 0.5)
	config.save("user://settings.cfg")
	audio.call("load_settings")
	check(is_equal_approx(audio.call("get_volume", &"Music") as float, 0.5), "settings: a saved volume is loaded back")
	await tap(KEY_UP)
	check((find_text("New game") as Button).has_focus(), "menu: Up returns to New game")


func controls() -> void:
	var actions: Array[String] = ["move_up", "move_down", "move_left", "move_right", "aim_left", "aim_right", "aim_up", "aim_down", "light_attack", "heavy_attack", "dash", "summon", "transform", "interact", "ui_accept"]
	var missing: Array[String] = []
	for action: String in actions:
		if not InputMap.has_action(action) or InputMap.action_get_events(action).is_empty():
			missing.append(action)
	check(missing.is_empty(), "controls: all %d actions bound %s" % [actions.size(), missing])
	var audio: Node = root.get_node("Audio")
	for bus: String in ["Master", "Music", "SFX"]:
		check(AudioServer.get_bus_index(bus) != -1, "sound: bus %s exists" % bus)
	audio.call("set_volume", &"SFX", 0.25)
	check(is_equal_approx(audio.call("get_volume", &"SFX") as float, 0.25), "sound: set and get volume")


func room_and_hud(room: Node, player: Node2D) -> void:
	check(current_scene.get("run_state") != null, "game: a RunState exists for the run")
	for layer: String in ["FloorLayer", "TreeLayer", "Projectiles", "Summons"]:
		check(room.find_child(layer, true, false) != null, "room has %s" % layer)
	check(room.find_children("Sprite2D*", "Sprite2D", false, false).size() == 3, "room: three still copies of Aileen")
	var hud: Node = room.get("hud")
	var health_bar: ProgressBar = hud.get("health_bar")
	var mana_bar: ProgressBar = hud.get("mana_bar")
	check(health_bar.visible and health_bar.value == 10.0 and health_bar.max_value == 10.0, "HUD: health bar full (10/10)")
	check(mana_bar.visible, "HUD: mana bar visible (%s/%s)" % [mana_bar.value, mana_bar.max_value])
	var runes: Control = hud.get("rune_indicator")
	check(runes.visible and runes.get_child_count() == 0, "HUD: rune indicator shown and empty")
	check(not (hud.get("transform_indicator") as Control).visible, "HUD: transform indicator hidden")
	for sound: String in ["LightAttackSound", "HeavyAttackSound", "DashSound"]:
		check((player.find_child(sound, true, false) as AudioStreamPlayer2D).stream == null, "%s has no file yet" % sound)
	check(ProjectSettings.get_setting("display/window/size/viewport_width") == 640, "display: 640 px wide viewport")


func walk_aim_dash(player: Node2D, dummy: Node2D) -> void:
	var sprite: AnimatedSprite2D = player.get("sprite")
	var camera: Camera2D = player.find_child("Camera2D", true, false)
	var start: Vector2 = player.global_position
	await hold(KEY_D, 0.5)
	check(player.global_position.x > start.x + 20.0 and not sprite.flip_h, "keyboard: D walks right, sprite not flipped")
	await hold(KEY_A, 0.2)
	check(sprite.flip_h, "keyboard: A walks left, sprite flipped")
	await hold(KEY_D, 0.2)
	await hold(KEY_W, 1.0)
	await hold(KEY_S, 0.2)
	check(camera.get_screen_center_position().distance_to(player.global_position) < 2.0, "camera: follows Aileen")
	var before_pad: Vector2 = player.global_position
	pad_axis(JOY_AXIS_LEFT_X, 1.0)
	await wait(0.4)
	pad_axis(JOY_AXIS_LEFT_X, 0.0)
	check(player.global_position.x > before_pad.x + 15.0 and player.get("using_pad") == true, "pad: left stick walks right, using_pad on")
	await mouse_to(player.get_viewport().get_canvas_transform() * dummy.global_position)
	check(player.get("using_pad") == false, "mouse: using_pad off again")
	player.connect("dashed", func(_direction: Vector2) -> void: dashes += 1)
	var before_dash: Vector2 = player.global_position
	key(KEY_D, true)
	await frames(2)
	await tap(KEY_SPACE)
	await wait(0.1)
	await tap(KEY_SPACE)
	key(KEY_D, false)
	await wait(0.3)
	note("dash", [dashes, player.global_position.x - before_dash.x])
	check(dashes == 1 and player.global_position.x - before_dash.x > 30.0, "dash: Space dashes once, the second press is in cooldown")
	await wait(0.6)
	pad_button(JOY_BUTTON_A, true)
	await frames(2)
	pad_button(JOY_BUTTON_A, false)
	await wait(0.3)
	check(dashes == 2, "pad: A dashes")


func walk_to(player: Node2D, target: Vector2) -> void:
	var dx: float = target.x - player.global_position.x
	await hold(KEY_D if dx > 0.0 else KEY_A, absf(dx) / 80.0)
	var dy: float = target.y - player.global_position.y
	await hold(KEY_S if dy > 0.0 else KEY_W, absf(dy) / 80.0)


func attacks(player: Node2D, dummy: Node2D) -> void:
	await walk_to(player, dummy.global_position + Vector2(24, 16))
	var health: Node = dummy.get("health")
	health.connect("changed", func(value: int, _max: int) -> void: dummy_lows.append(value))
	await mouse_to(player.get_viewport().get_canvas_transform() * dummy.global_position)
	var light: Node = player.get("light_attack")
	var before: int = health.get("current")
	mouse_button(MOUSE_BUTTON_LEFT, true)
	await frames(2)
	check(light.get("busy") == true, "light attack: busy right after the click")
	mouse_button(MOUSE_BUTTON_LEFT, false)
	await wait(1.0)
	check(health.get("current") == before - 1, "light attack: left click takes 1 health off the dummy")
	for hit: int in 3:
		await click(MOUSE_BUTTON_RIGHT, 0.2)
		await wait(1.0)
	note("dummy health after 3 heavy hits", [health.get("current"), dummy_lows])
	check(dummy_lows.has(0) and health.get("current") == 10, "dummy: heavy hits (3 each) emptied it and it refilled to 10")


func summon_and_damage(room: Node, player: Node2D, dummy: Node2D) -> void:
	var summons: Node = room.find_child("Summons", true, false)
	await tap(KEY_F)
	check(await until(func() -> bool: return summons.get_child_count() == 1), "F: one beast under Summons")
	var beast: Node = summons.get_child(0)
	check(beast.find_child("MissingArt", true, false) != null, "beast: stand-in MissingArt")
	await tap(KEY_F)
	check(summons.get_child_count() == 1, "F again: still one beast (max_active)")
	var hurtbox: Node = player.get("hurtbox")
	hurtbox.connect("hurt", func(_attack: Variant) -> void: hurt_flashes.append((player.get("sprite") as AnimatedSprite2D).modulate))
	var health: Node = player.get("health")
	var bar: ProgressBar = room.get("hud").get("health_bar")
	await hold(KEY_A, absf(player.global_position.x - dummy.global_position.x) / 80.0)
	var projectiles: Node = room.find_child("Projectiles", true, false)
	check(await until(func() -> bool: return projectiles.get_child_count() > 0, 4.0), "dummy: fires a shot into Projectiles")
	check(projectiles.get_child(0).find_child("MissingArt", true, false) != null, "shot: stand-in MissingArt")
	check(await until(func() -> bool: return health.get("current") < 10, 8.0), "shot: hurts Aileen")
	check(bar.value == health.get("current"), "HUD: health bar follows (%s)" % bar.value)
	check(hurt_flashes.size() > 0 and hurt_flashes[0].g < 0.5, "hit: red flash on the sprite")
	var deadline: int = Time.get_ticks_msec() + 40000
	while player.get("is_dead") == false and Time.get_ticks_msec() < deadline:
		await walk_to(player, dummy.global_position + Vector2(0, 40))
		await wait(0.5)
	check(player.get("is_dead") == true, "death: ten shots empty her health")
	check(summons.get_child_count() == 0, "beast: gone after its 10 s lifetime")
	var after_death: Vector2 = player.global_position
	await hold(KEY_W, 0.4)
	check(player.global_position.distance_to(after_death) < 1.0, "death: she no longer moves")
	check(bar.value == 0.0, "HUD: health bar empty")
