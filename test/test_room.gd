extends GutTest

const ROOM_PATH: String = "res://src/map/room.tscn"


func test_room_layers_have_tiles_and_textures() -> void:
	if OS.has_environment("AILEEN_NO_ASSETS"):
		pending("Pixel Crawler packs not available")
		return
	var room: Node2D = add_child_autofree((load(ROOM_PATH) as PackedScene).instantiate())
	for layer_name: String in ["FloorLayer", "TreeLayer"]:
		var layer: TileMapLayer = room.get_node(layer_name)
		assert_not_null(layer.tile_set, "%s has no tile set: are the Pixel Crawler packs in assets/?" % layer_name)
		if layer.tile_set == null:
			continue
		assert_gt(layer.get_used_cells().size(), 0, "%s is empty" % layer_name)
		for i: int in layer.tile_set.get_source_count():
			var source: TileSetAtlasSource = layer.tile_set.get_source(layer.tile_set.get_source_id(i)) as TileSetAtlasSource
			if source:
				assert_not_null(source.texture, "%s atlas %d lost its texture" % [layer_name, i])


func test_start_positions_inside_the_floor() -> void:
	var room: Room = _room()
	if room == null:
		return
	var dummy: TargetDummy = room.get_node("TargetDummy")
	assert_not_null(room.player)
	var floor_rect: Rect2 = Rect2(_floor_rect(room))
	for p: Vector2 in [room.player.position, dummy.position]:
		assert_eq(p, p.round())
		assert_true(floor_rect.has_point(p), "%s outside the floor" % p)


func test_camera_follows_aileen_within_the_room() -> void:
	var room: Room = _room()
	if room == null:
		return
	var camera: Camera2D = room.player.get_node("Camera2D")
	assert_true(camera.is_current())
	assert_eq(camera.zoom, Vector2.ONE)
	assert_false(camera.position_smoothing_enabled)
	var r: Rect2i = _floor_rect(room)
	assert_eq(camera.limit_left, r.position.x)
	assert_eq(camera.limit_top, r.position.y)
	assert_eq(camera.limit_right, r.end.x)
	assert_eq(camera.limit_bottom, r.end.y)


func test_dummy_fires_into_the_room() -> void:
	var room: Room = _room()
	if room == null:
		return
	var dummy: TargetDummy = room.get_node("TargetDummy")
	var projectiles: Node2D = room.get_node("Projectiles")
	assert_eq(dummy.projectile_container, projectiles)
	dummy.fire()
	var count: int = 0
	for child: Node in projectiles.get_children():
		if child is Projectile:
			count += 1
	assert_eq(count, 1)


func test_hud_bound_to_aileen() -> void:
	var room: Room = _room()
	if room == null:
		return
	var hud: Hud = room.get_node("Hud")
	var health: ResourceComponent = room.player.health
	assert_eq(hud.health_bar.resource, health)
	assert_eq(hud.mana_bar.resource, room.player.mana)
	assert_eq(hud.rune_indicator.player, room.player)
	assert_eq(hud.transform_indicator.player, room.player)
	assert_true(hud.health_bar.visible)
	assert_eq(hud.health_bar.value, float(health.max_value))
	assert_eq(hud.mana_bar.value, float(room.player.mana.max_value))
	health.current -= 3
	assert_eq(hud.health_bar.value, float(health.max_value - 3))


func test_summons_go_into_the_room() -> void:
	var room: Room = _room()
	if room == null:
		return
	assert_eq(room.player.summoner.container, room.get_node("Summons"))


func _room() -> Room:
	if OS.has_environment("AILEEN_NO_ASSETS"):
		pending("Pixel Crawler packs not available")
		return null
	return add_child_autofree((load(ROOM_PATH) as PackedScene).instantiate())


func _floor_rect(room: Room) -> Rect2i:
	var floor_layer: TileMapLayer = room.get_node("FloorLayer")
	var cells: Rect2i = floor_layer.get_used_rect()
	var tile: Vector2i = floor_layer.tile_set.tile_size
	return Rect2i(cells.position * tile, cells.size * tile)
