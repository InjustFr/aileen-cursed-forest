extends GutTest

const PLAYER_SCENE: String = "res://src/entities/player/player.tscn"

var player: Player


func before_each() -> void:
	player = _new_player()


func _new_player() -> Player:
	return add_child_autofree((load(PLAYER_SCENE) as PackedScene).instantiate() as Player)


func _attack(offset: float, windup: float, active: float, recovery: float, size: Vector2, damage: int, knockback: float) -> FormAttack:
	var data: FormAttack = FormAttack.new()
	data.offset = offset
	data.windup_time = windup
	data.active_time = active
	data.recovery_time = recovery
	data.shape_size = size
	data.attack = Attack.new()
	data.attack.damage = damage
	data.attack.knockback = knockback
	return data


func _form(duration: float = 0.2) -> Form:
	var form: Form = Form.new()
	form.display_name = "Test"
	form.speed = 120.0
	form.light = _attack(20.0, 0.05, 0.2, 0.3, Vector2(30, 10), 5, 0.0)
	form.heavy = _attack(25.0, 0.1, 0.2, 0.5, Vector2(32, 32), 7, 10.0)
	form.hurtbox_size = Vector2(20, 20)
	form.duration = duration
	form.sprite_frames = SpriteFrames.new()
	return form


func _melee_snapshot(melee: MeleeAttackComponent) -> Array:
	return [
		melee.offset,
		melee.windup_time,
		melee.active_time,
		melee.recovery_time,
		(melee.shape.shape as RectangleShape2D).size,
		melee.hitbox.attack.damage,
		melee.hitbox.attack.knockback,
	]


func _snapshot(p: Player) -> Dictionary:
	return {
		"speed": p.speed,
		"frames": p.sprite.sprite_frames,
		"light": _melee_snapshot(p.light_attack),
		"heavy": _melee_snapshot(p.heavy_attack),
		"hurtbox": (p.hurtbox_shape.shape as RectangleShape2D).size,
	}


func _form_snapshot(form: Form) -> Dictionary:
	var light: FormAttack = form.light
	var heavy: FormAttack = form.heavy
	return {
		"speed": form.speed,
		"frames": form.sprite_frames,
		"light": [light.offset, light.windup_time, light.active_time, light.recovery_time, light.shape_size, light.attack.damage, light.attack.knockback],
		"heavy": [heavy.offset, heavy.windup_time, heavy.active_time, heavy.recovery_time, heavy.shape_size, heavy.attack.damage, heavy.attack.knockback],
		"hurtbox": form.hurtbox_size,
	}


func _child_counts() -> Array[int]:
	var nodes: Array[Node] = [player, player.light_attack, player.heavy_attack, player.light_attack.hitbox, player.heavy_attack.hitbox, player.hurtbox]
	var counts: Array[int] = []
	for node: Node in nodes:
		counts.append(node.get_child_count())
	return counts


func test_human_applied_on_ready() -> void:
	assert_same(player.active_form, player.human_form)
	assert_eq(player.speed, 80.0)
	assert_eq(_melee_snapshot(player.light_attack), [14.0, 0.0, 0.1, 0.25, Vector2(16, 20), 1, 40.0])
	assert_eq(_melee_snapshot(player.heavy_attack), [18.0, 0.3, 0.15, 0.45, Vector2(24, 24), 3, 120.0])
	assert_eq((player.hurtbox_shape.shape as RectangleShape2D).size, Vector2(12, 24))
	assert_not_null(player.sprite.sprite_frames)
	assert_true(player.sprite.sprite_frames.has_animation(&"idle"))


func test_transform_applies_form() -> void:
	watch_signals(player)
	var form: Form = _form()
	player.transform(form)
	assert_eq(_snapshot(player), _form_snapshot(form))
	assert_same(player.sprite.sprite_frames, form.sprite_frames)
	assert_same(player.active_form, form)
	assert_signal_emitted_with_parameters(player, "transformed", [form])


func test_timeout_restores_human() -> void:
	watch_signals(player)
	var before: Dictionary = _snapshot(player)
	player.transform(_form(0.1))
	await wait_for_signal(player.reverted, 1.0)
	assert_eq(_snapshot(player), before)
	assert_same(player.active_form, player.human_form)
	assert_signal_emit_count(player, "reverted", 1)


func test_modifiers_survive_swap() -> void:
	player.attack_modifiers.append(func(a: Attack) -> void: a.damage += 10)
	player.transform(_form())
	for melee: MeleeAttackComponent in [player.light_attack, player.heavy_attack]:
		assert_true(is_same(melee.hitbox.modifiers, player.attack_modifiers))
	assert_eq(player.light_attack.hitbox.build_attack().damage, 15)
	player.revert()
	for melee: MeleeAttackComponent in [player.light_attack, player.heavy_attack]:
		assert_true(is_same(melee.hitbox.modifiers, player.attack_modifiers))
	assert_eq(player.light_attack.hitbox.build_attack().damage, 11)


func test_retransform_is_idempotent() -> void:
	var before: Array[int] = _child_counts()
	var form: Form = _form(0.3)
	player.transform(form)
	await wait_seconds(0.2)
	player.transform(form)
	player.transform(_form(0.3))
	await wait_seconds(0.2)
	assert_eq(_child_counts(), before)
	assert_ne(player.active_form, player.human_form)


func test_transform_cancels_swing() -> void:
	player.light_attack.trigger(Vector2.RIGHT)
	assert_true(player.light_attack.busy)
	player.transform(_form())
	assert_false(player.light_attack.busy)


func test_dead_ignores_transform_and_timer() -> void:
	watch_signals(player)
	var form: Form = _form(0.1)
	player.transform(form)
	player.health.current = 0
	player.transform(_form())
	assert_same(player.active_form, form)
	await wait_seconds(0.2)
	assert_signal_not_emitted(player, "reverted")
	assert_same(player.active_form, form)


func test_invalid_forms_are_ignored() -> void:
	watch_signals(player)
	var before: Dictionary = _snapshot(player)
	player.transform(null)
	player.transform(_form(0.0))
	assert_eq(_snapshot(player), before)
	assert_signal_not_emitted(player, "transformed")


func test_no_shared_resource_mutated() -> void:
	var other: Player = _new_player()
	var before: Dictionary = _snapshot(other)
	player.transform(_form())
	assert_eq(_snapshot(other), before)
	assert_eq(player.human_form.light.attack.damage, 1)
	assert_eq((load("res://src/entities/player/forms/human.tres") as Form).speed, 80.0)



<<<<<<< HEAD
func _shapes(p: Player) -> Array[Shape2D]:
	return [p.hurtbox_shape.shape, p.light_attack.shape.shape, p.heavy_attack.shape.shape]


func _enemy_hitbox() -> HitboxComponent:
	var hitbox: HitboxComponent = HitboxComponent.new()
	hitbox.collision_layer = 16
	hitbox.collision_mask = 0
	var collision: CollisionShape2D = CollisionShape2D.new()
	var rect: RectangleShape2D = RectangleShape2D.new()
	rect.size = Vector2(40, 40)
	collision.shape = rect
	hitbox.add_child(collision)
	hitbox.attack = Attack.new()
	hitbox.attack.damage = 1
	return add_child_autofree(hitbox)


func test_shapes_are_reused_across_swaps() -> void:
	var original: Array[Shape2D] = _shapes(player)
	var form: Form = _form()
	player.transform(form)
	var transformed: Array[Shape2D] = _shapes(player)
	player.revert()
	var reverted: Array[Shape2D] = _shapes(player)
	for i: int in original.size():
		assert_true(is_same(original[i], transformed[i]))
		assert_true(is_same(original[i], reverted[i]))
	assert_eq((player.hurtbox_shape.shape as RectangleShape2D).size, Vector2(12, 24))


func test_players_do_not_share_shapes() -> void:
	var other: Player = _new_player()
	var mine: Array[Shape2D] = _shapes(player)
	var theirs: Array[Shape2D] = _shapes(other)
	for i: int in mine.size():
		assert_false(is_same(mine[i], theirs[i]))


func test_overlap_kept_across_same_size_revert() -> void:
	watch_signals(player.hurtbox)
	player.hurtbox.iframe_duration = 0.05
	var enemy: HitboxComponent = _enemy_hitbox()
	enemy.global_position = player.global_position
	await wait_physics_frames(3)
	assert_eq(player.health.current, player.health.max_value - 1)
	await wait_seconds(0.15)
	var form: Form = _form()
	form.hurtbox_size = player.human_form.hurtbox_size
	player.transform(form)
	await wait_for_signal(player.reverted, 1.0)
	await wait_physics_frames(3)
	assert_eq(player.health.current, player.health.max_value - 1)
	assert_signal_emit_count(player.hurtbox, "hurt", 1)


func test_form_without_frames_keeps_sprite() -> void:
	var form: Form = _form()
	form.sprite_frames = null
	player.transform(form)
	assert_same(player.active_form, form)
	assert_eq(player.speed, form.speed)
	assert_same(player.sprite.sprite_frames, player.human_form.sprite_frames)
	assert_true(player.sprite.visible)
	assert_eq(player.sprite.animation, &"idle")
	assert_true(player.sprite.is_playing())


func test_null_human_form_fails_loudly() -> void:
	var broken: Player = (load(PLAYER_SCENE) as PackedScene).instantiate() as Player
	broken.human_form = null
	add_child_autofree(broken)
	assert_push_error("human_form")
	for shape: Shape2D in _shapes(broken):
		assert_true(shape is RectangleShape2D)
	watch_signals(broken)
	broken.transform(_form())
	assert_null(broken.active_form)
	assert_signal_not_emitted(broken, "transformed")
=======
func test_form_time_left_follows_timer() -> void:
	assert_eq(player.form_time_left, 0.0)
	player.transform(_form(0.5))
	assert_almost_eq(player.form_time_left, 0.5, 0.05)
	await wait_seconds(0.2)
	assert_lt(player.form_time_left, 0.4)
	player.revert()
	assert_eq(player.form_time_left, 0.0)
>>>>>>> origin/milestone/0.3.0
