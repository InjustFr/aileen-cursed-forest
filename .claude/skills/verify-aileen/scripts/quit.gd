extends "res://.claude/skills/verify-aileen/scripts/driver.gd"


func steps() -> void:
	await tap(KEY_DOWN)
	await tap(KEY_DOWN)
	check((find_text("Quit") as Button).has_focus(), "Quit has focus after Down twice")
	await tap(KEY_ENTER)
	await wait(1.0)
	check(false, "Quit did not end the game")
