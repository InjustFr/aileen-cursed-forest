extends GutTest
## The prototype room must instantiate with its tiles. Fails when the gitignored
## Pixel Crawler packs are missing locally (see CLAUDE.md, "Assets and licence").
## CI has no packs (licence forbids committing them) and sets AILEEN_NO_ASSETS to skip.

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
