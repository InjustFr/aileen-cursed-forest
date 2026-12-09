extends GutTest
## Unit tests for Attack, ResourceComponent, HitboxComponent and HurtboxComponent. No assets needed.

# Physics layer bits, see project.godot layer names (guarded by test_project_config.gd).
const PLAYER_HITBOX_BIT: int = 4
const ENEMY_HITBOX_BIT: int = 5


func _health(max_value: int) -> ResourceComponent:
	var r: ResourceComponent = ResourceComponent.new()
	r.max_value = max_value
	return add_child_autofree(r)


func _hurtbox(health: ResourceComponent, iframe: float) -> HurtboxComponent:
	var h: HurtboxComponent = HurtboxComponent.new()
	h.health = health
	h.iframe_duration = iframe
	return add_child_autofree(h)


func _attack(damage: int) -> Attack:
	var a: Attack = Attack.new()
	a.damage = damage
	return a


func _shaped(area: Area2D) -> Area2D:
	var shape: CollisionShape2D = CollisionShape2D.new()
	var rect: RectangleShape2D = RectangleShape2D.new()
	rect.size = Vector2(16, 16)
	shape.shape = rect
	area.add_child(shape)
	area.collision_layer = 0
	area.collision_mask = 0
	return area


func test_resource_starts_full() -> void:
	var r: ResourceComponent = ResourceComponent.new()
	r.max_value = 5
	watch_signals(r)
	add_child_autofree(r)
	assert_eq(r.current, 5)
	assert_signal_emit_count(r, "changed", 1)
	assert_signal_emitted_with_parameters(r, "changed", [5, 5])


func test_depleted_emitted_once_and_clamped() -> void:
	var r: ResourceComponent = _health(5)
	watch_signals(r)
	r.current -= 8
	assert_eq(r.current, 0)
	assert_signal_emitted_with_parameters(r, "changed", [0, 5])
	assert_signal_emit_count(r, "depleted", 1)
	r.current -= 3
	r.current -= 3
	assert_signal_emit_count(r, "depleted", 1)
	assert_signal_emit_count(r, "changed", 1)


func test_heal_clamps_and_rearms_depleted() -> void:
	var r: ResourceComponent = _health(5)
	r.current -= 5
	watch_signals(r)
	r.current += 99
	assert_eq(r.current, 5)
	r.current += 1
	assert_signal_emit_count(r, "changed", 1)
	r.current -= 5
	assert_signal_emit_count(r, "depleted", 1)


func test_build_attack_runs_modifiers_on_a_copy() -> void:
	var hitbox: HitboxComponent = add_child_autofree(HitboxComponent.new())
	hitbox.attack = _attack(3)
	var src: Node2D = add_child_autofree(Node2D.new())
	hitbox.source = src
	hitbox.modifiers.append(func(a: Attack) -> void: a.damage *= 2)
	hitbox.modifiers.append(func(a: Attack) -> void: a.damage += 1)
	hitbox.modifiers.append(func(a: Attack) -> void: a.tags.append(&"burn"))
	var landed: Attack = hitbox.build_attack()
	assert_eq(landed.damage, 7)
	assert_true(landed.tags.has(&"burn"))
	assert_eq(landed.source, src)
	assert_eq(hitbox.attack.damage, 3)
	assert_true(hitbox.attack.tags.is_empty())
	assert_ne(landed, hitbox.attack)


func test_build_attack_with_freed_source_still_lands() -> void:
	var hitbox: HitboxComponent = add_child_autofree(HitboxComponent.new())
	hitbox.attack = _attack(3)
	var src: Node2D = Node2D.new()
	hitbox.source = src
	src.free()
	var landed: Attack = hitbox.build_attack()
	assert_not_null(landed)
	assert_null(landed.source)


func test_overlap_with_freed_source_applies_damage() -> void:
	var src: Node2D = Node2D.new()
	var health: ResourceComponent = _overlap_health(PLAYER_HITBOX_BIT, src)
	src.free()
	await wait_physics_frames(3)
	assert_eq(health.current, 6)


func test_self_removing_modifier_does_not_skip_next() -> void:
	var hitbox: HitboxComponent = add_child_autofree(HitboxComponent.new())
	hitbox.attack = _attack(3)
	hitbox.modifiers.append(func(a: Attack) -> void:
		a.damage += 10
		hitbox.modifiers.remove_at(0))
	hitbox.modifiers.append(func(a: Attack) -> void: a.damage *= 2)
	assert_eq(hitbox.build_attack().damage, 26)
	assert_eq(hitbox.modifiers.size(), 1)


func test_build_attack_without_attack_returns_null() -> void:
	var hitbox: HitboxComponent = add_child_autofree(HitboxComponent.new())
	assert_null(hitbox.build_attack())


func test_receive_applies_damage_and_starts_iframes() -> void:
	var health: ResourceComponent = _health(10)
	var hurtbox: HurtboxComponent = _hurtbox(health, 0.5)
	watch_signals(hurtbox)
	var a: Attack = _attack(3)
	hurtbox.receive(a)
	assert_eq(health.current, 7)
	assert_signal_emitted_with_parameters(hurtbox, "hurt", [a])
	assert_true(hurtbox.invulnerable)


func test_invulnerable_blocks_then_expires() -> void:
	var health: ResourceComponent = _health(10)
	var hurtbox: HurtboxComponent = _hurtbox(health, 0.05)
	watch_signals(hurtbox)
	hurtbox.receive(_attack(3))
	hurtbox.receive(_attack(3))
	assert_eq(health.current, 7)
	assert_signal_emit_count(hurtbox, "hurt", 1)
	await wait_seconds(0.2)
	assert_false(hurtbox.invulnerable)
	hurtbox.receive(_attack(3))
	assert_eq(health.current, 4)


func test_dash_path_blocks_damage() -> void:
	var health: ResourceComponent = _health(10)
	var hurtbox: HurtboxComponent = _hurtbox(health, 0.0)
	watch_signals(hurtbox)
	hurtbox.start_invulnerability(0.05)
	hurtbox.receive(_attack(3))
	assert_eq(health.current, 10)
	assert_signal_not_emitted(hurtbox, "hurt")
	await wait_seconds(0.2)
	hurtbox.receive(_attack(3))
	assert_eq(health.current, 7)


func test_shorter_window_does_not_cut_longer() -> void:
	var hurtbox: HurtboxComponent = _hurtbox(_health(10), 0.0)
	hurtbox.start_invulnerability(0.4)
	hurtbox.start_invulnerability(0.05)
	await wait_seconds(0.15)
	assert_true(hurtbox.invulnerable)


func test_zero_iframe_duration_gives_none() -> void:
	var health: ResourceComponent = _health(10)
	var hurtbox: HurtboxComponent = _hurtbox(health, 0.0)
	hurtbox.receive(_attack(3))
	assert_false(hurtbox.invulnerable)
	hurtbox.receive(_attack(3))
	assert_eq(health.current, 4)


func _overlap_health(hurtbox_mask_bit: int, src: Node2D = null) -> ResourceComponent:
	var root: Node2D = add_child_autofree(Node2D.new())
	var health: ResourceComponent = ResourceComponent.new()
	health.max_value = 10
	root.add_child(health)
	var hurtbox: HurtboxComponent = _shaped(HurtboxComponent.new()) as HurtboxComponent
	hurtbox.health = health
	hurtbox.set_collision_mask_value(hurtbox_mask_bit, true)
	var hitbox: HitboxComponent = _shaped(HitboxComponent.new()) as HitboxComponent
	hitbox.attack = _attack(3)
	hitbox.source = src
	hitbox.set_collision_layer_value(PLAYER_HITBOX_BIT, true)
	hitbox.modifiers.append(func(a: Attack) -> void: a.damage += 1)
	root.add_child(hurtbox)
	root.add_child(hitbox)
	return health


func test_overlap_on_layers_applies_modified_damage() -> void:
	var health: ResourceComponent = _overlap_health(PLAYER_HITBOX_BIT)
	await wait_physics_frames(3)
	assert_eq(health.current, 6)


func test_overlap_wrong_layer_ignored() -> void:
	var health: ResourceComponent = _overlap_health(ENEMY_HITBOX_BIT)
	await wait_physics_frames(3)
	assert_eq(health.current, 10)


func test_receive_returns_whether_damage_applied() -> void:
	var hurtbox: HurtboxComponent = _hurtbox(_health(10), 0.5)
	assert_true(hurtbox.receive(_attack(1)))
	assert_false(hurtbox.receive(_attack(1)))


func test_landed_emitted_once_with_hurtbox() -> void:
	var hurtbox: HurtboxComponent = _hurtbox(_health(10), 0.5)
	var hitbox: HitboxComponent = add_child_autofree(HitboxComponent.new())
	hitbox.attack = _attack(3)
	watch_signals(hitbox)
	hurtbox.area_entered.emit(hitbox)
	assert_signal_emit_count(hitbox, "landed", 1)
	assert_signal_emitted_with_parameters(hitbox, "landed", [hurtbox])


func test_landed_not_emitted_when_invulnerable() -> void:
	var hurtbox: HurtboxComponent = _hurtbox(_health(10), 0.0)
	hurtbox.start_invulnerability(1.0)
	var hitbox: HitboxComponent = add_child_autofree(HitboxComponent.new())
	hitbox.attack = _attack(3)
	watch_signals(hitbox)
	hurtbox.area_entered.emit(hitbox)
	assert_signal_not_emitted(hitbox, "landed")
