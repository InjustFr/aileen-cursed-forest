extends GutTest
## ResourceBar and Hud. No assets needed.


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
