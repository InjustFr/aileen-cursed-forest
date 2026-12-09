extends GutTest


func _component(max_value: int = 10) -> ResourceComponent:
	var r: ResourceComponent = ResourceComponent.new()
	r.max_value = max_value
	return r


func _bar() -> ResourceBar:
	return add_child_autofree(ResourceBar.new())


func test_bound_to_ready_component_shows_full() -> void:
	var r: ResourceComponent = add_child_autofree(_component())
	var bar: ResourceBar = _bar()
	bar.resource = r
	assert_eq(bar.max_value, 10.0)
	assert_eq(bar.value, 10.0)


func test_bound_before_component_enters_tree_fills_on_ready() -> void:
	var r: ResourceComponent = _component()
	var bar: ResourceBar = _bar()
	bar.resource = r
	assert_eq(bar.value, 0.0)
	add_child_autofree(r)
	assert_eq(bar.value, bar.max_value)


func test_change_moves_bar_and_zero_stays_visible() -> void:
	var r: ResourceComponent = add_child_autofree(_component())
	var bar: ResourceBar = _bar()
	bar.resource = r
	r.current -= 3
	assert_eq(bar.value, 7.0)
	r.current = 0
	assert_true(bar.visible)
	assert_eq(bar.value, 0.0)


func test_max_comes_from_the_signal() -> void:
	var r: ResourceComponent = add_child_autofree(_component())
	var bar: ResourceBar = _bar()
	bar.resource = r
	r.max_value = 20
	r.current = 15
	assert_eq(bar.max_value, 20.0)
	assert_eq(bar.value, 15.0)


func test_unbound_hidden_bind_shows_null_hides() -> void:
	var bar: ResourceBar = _bar()
	assert_false(bar.visible)
	bar.resource = add_child_autofree(_component())
	assert_true(bar.visible)
	bar.resource = null
	assert_false(bar.visible)


func test_rebind_ignores_old_component() -> void:
	var a: ResourceComponent = add_child_autofree(_component())
	var b: ResourceComponent = add_child_autofree(_component(5))
	var bar: ResourceBar = _bar()
	bar.resource = a
	bar.resource = b
	a.current = 2
	assert_eq(bar.value, 5.0)
	b.current = 1
	assert_eq(bar.value, 1.0)


func test_rebind_after_old_component_freed() -> void:
	var a: ResourceComponent = _component()
	add_child(a)
	var bar: ResourceBar = _bar()
	bar.resource = a
	a.free()
	var b: ResourceComponent = add_child_autofree(_component(4))
	bar.resource = b
	assert_eq(bar.value, 4.0)
	assert_push_error_count(0)


func test_hud_scene_layout_and_mouse() -> void:
	var hud: Hud = add_child_autofree((load("res://src/ui/hud/hud.tscn") as PackedScene).instantiate() as Hud)
	await wait_process_frames(2)
	assert_not_null(hud.health_bar)
	assert_false(hud.health_bar.show_percentage)
	assert_eq(hud.health_bar.get_global_rect().position, Vector2(8, 8))
	assert_not_null(hud.mana_bar)
	assert_false(hud.mana_bar.show_percentage)
	hud.health_bar.resource = add_child_autofree(_component())
	hud.mana_bar.resource = add_child_autofree(_component())
	var player: Player = add_child_autofree(Player.new())
	_rune().equip(player)
	hud.rune_indicator.player = player
	await wait_process_frames(2)
	var health_rect: Rect2 = hud.health_bar.get_global_rect()
	var mana_rect: Rect2 = hud.mana_bar.get_global_rect()
	assert_eq(mana_rect.position.x, 8.0)
	assert_gte(mana_rect.position.y, health_rect.end.y)
	assert_eq(mana_rect.size, health_rect.size)
	for node: Node in hud.find_children("*", "Control", true, false):
		assert_eq((node as Control).mouse_filter, Control.MOUSE_FILTER_IGNORE, node.name)


func test_hud_mana_bar_tracks_player_mana_only() -> void:
	var hud: Hud = add_child_autofree((load("res://src/ui/hud/hud.tscn") as PackedScene).instantiate() as Hud)
	var player: Player = add_child_autofree((load("res://src/entities/player/player.tscn") as PackedScene).instantiate() as Player)
	hud.health_bar.resource = player.health
	hud.mana_bar.resource = player.mana
	assert_eq(hud.mana_bar.value, hud.mana_bar.max_value)
	player.mana.current = 4
	assert_eq(hud.mana_bar.value, 4.0)
	assert_eq(hud.health_bar.value, hud.health_bar.max_value)


func _rune(icon: Texture2D = null) -> Rune:
	var rune: Rune = Rune.new()
	rune.icon = icon
	return rune


func _player() -> Player:
	return add_child_autofree(Player.new())


func _indicator() -> RuneIndicator:
	return add_child_autofree(RuneIndicator.new())


func test_indicator_unbound_hidden_zero_runes_no_cells_null_clears() -> void:
	var indicator: RuneIndicator = _indicator()
	assert_false(indicator.visible)
	var player: Player = _player()
	indicator.player = player
	assert_true(indicator.visible)
	assert_eq(indicator.get_child_count(), 0)
	_rune().equip(player)
	assert_eq(indicator.get_child_count(), 1)
	indicator.player = null
	assert_false(indicator.visible)
	assert_eq(indicator.get_child_count(), 0)


func test_indicator_follows_equip_and_unequip_synchronously() -> void:
	var player: Player = _player()
	var first: Rune = _rune(PlaceholderTexture2D.new())
	first.equip(player)
	_rune().equip(player)
	var indicator: RuneIndicator = _indicator()
	indicator.player = player
	assert_eq(indicator.get_child_count(), 2)
	_rune().equip(player)
	assert_eq(indicator.get_child_count(), 3)
	first.unequip()
	assert_eq(indicator.get_child_count(), 2)
	assert_is(indicator.get_child(0), ColorRect)


func test_indicator_cells_missing_art_or_icon() -> void:
	var player: Player = _player()
	var icon: PlaceholderTexture2D = PlaceholderTexture2D.new()
	_rune().equip(player)
	_rune(icon).equip(player)
	var indicator: RuneIndicator = _indicator()
	indicator.player = player
	var missing: ColorRect = indicator.get_child(0) as ColorRect
	assert_eq(missing.name, &"MissingArt")
	assert_eq(missing.custom_minimum_size, Vector2(16, 16))
	assert_eq(missing.color, Color(1, 0, 1))
	var textured: TextureRect = indicator.get_child(1) as TextureRect
	assert_eq(textured.texture, icon)
	assert_eq(textured.custom_minimum_size, Vector2(16, 16))


func test_indicator_rebind_ignores_old_player_and_survives_free() -> void:
	var a: Player = _player()
	var b: Player = _player()
	_rune().equip(b)
	_rune().equip(b)
	var indicator: RuneIndicator = _indicator()
	indicator.player = a
	indicator.player = b
	assert_eq(indicator.get_child_count(), 2)
	_rune().equip(a)
	assert_eq(indicator.get_child_count(), 2)
	b.free()
	assert_eq(indicator.get_child_count(), 2)
	indicator.player = a
	assert_eq(indicator.get_child_count(), 1)
	assert_push_error_count(0)


func test_hud_rune_indicator_layout_and_mouse() -> void:
	var hud: Hud = add_child_autofree((load("res://src/ui/hud/hud.tscn") as PackedScene).instantiate() as Hud)
	var player: Player = _player()
	for i: int in 10:
		_rune().equip(player)
	hud.health_bar.resource = add_child_autofree(_component())
	hud.mana_bar.resource = add_child_autofree(_component())
	hud.rune_indicator.player = player
	await wait_process_frames(2)
	var indicator: RuneIndicator = hud.rune_indicator
	var rect: Rect2 = indicator.get_global_rect()
	var health_rect: Rect2 = hud.health_bar.get_global_rect()
	var mana_rect: Rect2 = hud.mana_bar.get_global_rect()
	assert_eq(rect.position.x, 8.0)
	assert_gte(rect.position.y, mana_rect.end.y)
	assert_lte(rect.size.x, health_rect.size.x)
	assert_eq(health_rect.size.x, 80.0)
	assert_eq(health_rect.position, Vector2(8, 8))
	assert_eq(mana_rect.size.x, 80.0)
	var rows: Dictionary = {}
	for cell: Node in indicator.get_children():
		rows[(cell as Control).position.y] = true
	assert_eq(rows.size(), 3)
	for node: Node in hud.find_children("*", "Control", true, false):
		assert_eq((node as Control).mouse_filter, Control.MOUSE_FILTER_IGNORE, node.name)


func _form(duration: float = 0.5, display_name: String = "Bear") -> Form:
	var form: Form = Form.new()
	form.display_name = display_name
	form.duration = duration
	form.sprite_frames = SpriteFrames.new()
	return form


func _real_player() -> Player:
	return add_child_autofree((load("res://src/entities/player/player.tscn") as PackedScene).instantiate() as Player)


func _transform_hud() -> Hud:
	return add_child_autofree((load("res://src/ui/hud/hud.tscn") as PackedScene).instantiate() as Hud)


func test_transform_indicator_unbound_and_human_form_hidden() -> void:
	var indicator: TransformIndicator = _transform_hud().transform_indicator
	assert_false(indicator.visible)
	indicator.player = _real_player()
	assert_false(indicator.visible)
	indicator.player = null
	assert_false(indicator.visible)


func test_transform_indicator_shows_name_and_duration_then_reverts() -> void:
	var indicator: TransformIndicator = _transform_hud().transform_indicator
	var player: Player = _real_player()
	indicator.player = player
	var form: Form = _form()
	player.transform(form)
	assert_true(indicator.visible)
	assert_eq(indicator.name_label.text, "Bear")
	assert_eq(indicator.time_bar.max_value, form.duration)
	assert_eq(indicator.time_bar.value, form.duration)
	player.revert()
	assert_false(indicator.visible)


func test_transform_indicator_bar_follows_timer() -> void:
	var indicator: TransformIndicator = _transform_hud().transform_indicator
	var player: Player = _real_player()
	indicator.player = player
	player.transform(_form())
	await wait_process_frames(5)
	assert_lt(indicator.time_bar.value, 0.5)
	assert_almost_eq(indicator.time_bar.value, player.form_time_left, 0.05)


func test_transform_indicator_retransform_switches_without_hiding() -> void:
	var indicator: TransformIndicator = _transform_hud().transform_indicator
	var player: Player = _real_player()
	indicator.player = player
	player.transform(_form(0.5, "Bear"))
	await wait_process_frames(5)
	var wolf: Form = _form(2.0, "Wolf")
	player.transform(wolf)
	assert_true(indicator.visible)
	assert_eq(indicator.name_label.text, "Wolf")
	assert_eq(indicator.time_bar.max_value, 2.0)
	assert_eq(indicator.time_bar.value, 2.0)


func test_transform_indicator_hides_on_timeout() -> void:
	var indicator: TransformIndicator = _transform_hud().transform_indicator
	var player: Player = _real_player()
	indicator.player = player
	player.transform(_form(0.1))
	await wait_for_signal(player.reverted, 1.0)
	assert_false(indicator.visible)


func test_transform_indicator_hides_on_death() -> void:
	var indicator: TransformIndicator = _transform_hud().transform_indicator
	var player: Player = _real_player()
	indicator.player = player
	player.transform(_form())
	player.health.current = 0
	assert_false(indicator.visible)
	assert_false(indicator.is_processing())


func test_transform_indicator_bind_while_transformed() -> void:
	var indicator: TransformIndicator = _transform_hud().transform_indicator
	var player: Player = _real_player()
	player.transform(_form(2.0, "Lynx"))
	await wait_process_frames(5)
	indicator.player = player
	assert_true(indicator.visible)
	assert_eq(indicator.name_label.text, "Lynx")
	assert_lt(indicator.time_bar.value, 2.0)
	var dead: Player = _real_player()
	dead.transform(_form())
	dead.health.current = 0
	indicator.player = dead
	assert_false(indicator.visible)


func test_transform_indicator_rebind_ignores_old_player_and_survives_free() -> void:
	var indicator: TransformIndicator = _transform_hud().transform_indicator
	var a: Player = _real_player()
	var b: Player = _real_player()
	indicator.player = a
	indicator.player = b
	a.transform(_form())
	assert_false(indicator.visible)
	b.transform(_form())
	assert_true(indicator.visible)
	b.free()
	indicator.player = a
	assert_true(indicator.visible)
	assert_push_error_count(0)


func test_transform_indicator_layout_stable_and_clipped() -> void:
	var hud: Hud = _transform_hud()
	var player: Player = _real_player()
	_rune().equip(player)
	hud.health_bar.resource = player.health
	hud.mana_bar.resource = player.mana
	hud.rune_indicator.player = player
	hud.transform_indicator.player = player
	await wait_process_frames(2)
	var bars: Control = hud.transform_indicator.get_parent() as Control
	assert_eq(hud.transform_indicator, bars.get_child(bars.get_child_count() - 1))
	var before: Array[Rect2] = [hud.health_bar.get_global_rect(), hud.mana_bar.get_global_rect(), hud.rune_indicator.get_global_rect()]
	player.transform(_form(0.5, "x".repeat(100)))
	await wait_process_frames(2)
	var after: Array[Rect2] = [hud.health_bar.get_global_rect(), hud.mana_bar.get_global_rect(), hud.rune_indicator.get_global_rect()]
	assert_eq(after, before)
	var rect: Rect2 = hud.transform_indicator.get_global_rect()
	assert_eq(rect.position.x, 8.0)
	assert_gte(rect.position.y, before[2].end.y)
	assert_eq(hud.transform_indicator.time_bar.get_global_rect().size.x, 80.0)
	assert_eq(bars.get_global_rect().size.x, 80.0)
	for node: Node in hud.find_children("*", "Control", true, false):
		assert_eq((node as Control).mouse_filter, Control.MOUSE_FILTER_IGNORE, node.name)
