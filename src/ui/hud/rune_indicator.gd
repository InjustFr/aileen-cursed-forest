class_name RuneIndicator
extends HFlowContainer
## One 16x16 cell per rune equipped on the bound player, in equip order. Hidden while unbound.

## Placeholder cell size, px (one tile) until the UI art pass.
const CELL_SIZE: Vector2 = Vector2(16, 16)

@export var player: Player:
	set(value):
		if is_instance_valid(player) and player.runes_changed.is_connected(_rebuild):
			player.runes_changed.disconnect(_rebuild)
		player = value
		visible = player != null
		if player == null:
			_clear()
			return
		player.runes_changed.connect(_rebuild)
		# Runes can be equipped before binding: draw them now.
		_rebuild()


func _init() -> void:
	visible = false
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func _clear() -> void:
	for cell: Node in get_children():
		remove_child(cell)
		cell.queue_free()


func _rebuild() -> void:
	_clear()
	for rune: Rune in player.runes:
		var cell: Control
		if rune.icon:
			var texture_rect: TextureRect = TextureRect.new()
			texture_rect.texture = rune.icon
			texture_rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
			texture_rect.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
			cell = texture_rect
		else:
			var missing: ColorRect = ColorRect.new()
			missing.name = &"MissingArt"
			missing.color = Color(1, 0, 1)
			cell = missing
		cell.custom_minimum_size = CELL_SIZE
		cell.mouse_filter = Control.MOUSE_FILTER_IGNORE
		add_child(cell)
