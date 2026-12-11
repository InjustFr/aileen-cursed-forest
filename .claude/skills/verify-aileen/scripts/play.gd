extends "res://.claude/skills/verify-aileen/scripts/driver.gd"


func steps() -> void:
	check(current_scene.name == "MainMenu", "starts on the main menu")
	var new_game: Button = find_text("New game") as Button
	check(new_game != null and new_game.has_focus(), "New game is focused")
	await tap(KEY_ENTER)
	check(await until(func() -> bool: return current_scene != null and current_scene.name == "Game"), "New game opened the game scene")
	await frames(3)
	var room: Node = current_scene.get("room")
	var player: Node2D = room.get("player")
	var dummy: Node2D = room.find_child("TargetDummy", true, false)
	check(player != null and dummy != null, "room has Aileen and the target dummy")
	var start: Vector2 = player.global_position
	note("start", start)

	await hold(KEY_D, 0.5)
	note("after D", player.global_position)
	check(player.global_position.x > start.x + 20.0, "holding D moved Aileen right")

	await hold(KEY_W, 1.0)
	note("after W", player.global_position)
	var before_dash: Vector2 = player.global_position
	await tap(KEY_D)
	await hold(KEY_SPACE, 0.05)
	await wait(0.3)
	note("dash travelled", player.global_position.x - before_dash.x)
	check(player.global_position.x - before_dash.x > 30.0, "Space dashed her right")

	var health_before: int = dummy.get("health").current
	var aim_target: Vector2 = player.get_viewport().get_canvas_transform() * dummy.global_position
	await mouse_to(aim_target)
	note("aim", player.aim)
	await click(MOUSE_BUTTON_LEFT, 0.2)
	await wait(1.0)
	note("dummy health", [health_before, dummy.get("health").current])
	check(dummy.get("health").current < health_before, "left click (light attack) hurt the dummy")
	var light_health: int = dummy.get("health").current
	await click(MOUSE_BUTTON_RIGHT, 0.2)
	await wait(1.0)
	note("heavy hit", [light_health, dummy.get("health").current])
	check(dummy.get("health").current < light_health, "right click (heavy attack) hurt the dummy")
	var summons: Node = room.get("summons")
	await tap(KEY_F)
	check(await until(func() -> bool: return summons.get_child_count() == 1), "F summoned one beast")
	save("play")
