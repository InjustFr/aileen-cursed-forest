extends SceneTree

const Ring := preload("res://verify/ring.gd")

var _broken: Array[String] = []


func _initialize() -> void:
	_run.call_deferred()


func _option(name: String, fallback: int) -> int:
	for arg: String in OS.get_cmdline_user_args():
		if arg.begins_with(name + "="):
			return arg.get_slice("=", 1).to_int()
	return fallback


func _run() -> void:
	var fps: int = _option("fps", 60)
	var seeds: int = _option("seeds", 12)
	var totals: Dictionary = {}
	var short_dashes: int = 0
	for fight_seed: int in range(1, seeds + 1):
		var ring: Node2D = Ring.new()
		ring.setup(fight_seed, fps)
		root.add_child(ring)
		await ring.finished
		for line: String in ring.broken:
			_broken.append("seed %d, %s" % [fight_seed, line])
		short_dashes += ring.short_dashes
		for key: String in ring.seen:
			totals[key] = totals.get(key, 0) + ring.seen[key]
		ring.queue_free()
		await process_frame
	for line: String in _broken.slice(0, 6):
		print("FAIL fight at %d fps, %s" % [fps, line])
	if _broken.is_empty():
		print("ok   fight at %d fps, seeds 1 to %d: %s" % [fps, seeds, totals])
	if fps == 20:
		_known("D1", short_dashes > 0, "%d physics frames of dash where a shot still hurts" % short_dashes)
	if fps == 60:
		await _known_traps()
	print("DONE %d broken" % _broken.size())
	quit()


func _known(id: String, still: bool, what: String) -> void:
	if still:
		print("KNOWN %s still there: %s" % [id, what])
	else:
		_broken.append(id)
		print("FAIL %s no longer happens: if it was fixed, check the promise for good" % id)


func _known_traps() -> void:
	var player: Player = await _player()
	var dummy := HurtboxComponent.new()
	dummy.collision_layer = 0
	dummy.collision_mask = 8
	var shape := CollisionShape2D.new()
	shape.shape = CircleShape2D.new()
	(shape.shape as CircleShape2D).radius = 80.0
	dummy.add_child(shape)
	player.add_child(dummy)
	var hits: Array[int] = [0]
	dummy.hurt.connect(func(_attack: Attack) -> void: hits[0] += 1)
	var swings: int = 0
	while swings < 10:
		await physics_frame
		if player.light_attack.trigger(Vector2.RIGHT):
			swings += 1
	await _wait(30)
	_known("S1", hits[0] < swings, "%d light swings on an enemy in reach hurt it %d times" % [swings, hits[0]])
	player.free()

	player = await _player()
	var bear: Form = _form(50)
	var wolf: Form = _form(7)
	wolf.heavy = null
	player.transform(wolf)
	var first: int = player.heavy_attack.hitbox.attack.damage
	player.transform(bear)
	player.transform(wolf)
	var second: int = player.heavy_attack.hitbox.attack.damage
	_known("F1", first != second, "the same form without a heavy attack hits for %d, then for %d" % [first, second])
	player.free()

	player = await _player()
	await physics_frame
	player.transform(bear)
	player.light_attack.trigger(Vector2.RIGHT)
	await physics_frame
	_known("F2", player.light_attack._phase == MeleeAttackComponent.Phase.ACTIVE and player.light_attack.shape.disabled, "a swing started in the frame of a transformation cannot touch anything")
	player.free()


func _player() -> Player:
	var player: Player = Ring.PLAYER.instantiate()
	root.add_child(player)
	await _wait(2)
	return player


func _wait(frames: int) -> void:
	for i: int in frames:
		await physics_frame


func _form(damage: int) -> Form:
	var form := Form.new()
	form.light = FormAttack.new()
	form.heavy = FormAttack.new()
	for attack: FormAttack in [form.light, form.heavy]:
		attack.active_time = 0.2
		attack.attack = Attack.new()
		attack.attack.damage = damage
	return form
