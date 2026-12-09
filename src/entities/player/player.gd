class_name Player
extends Entity
## Aileen's body: move_* actions drive velocity and facing; `aim` is the mouse or right-stick direction (nothing consumes it yet).

## Placeholder, px/s (5 tiles/s). Moves to the Form resource with #39.
@export var speed: float = 80.0
## Aileen's health (max_value placeholder: the component default). #23 points her hurtbox at it.
@export var health: ResourceComponent
## Aileen's mana (max_value placeholder: the component default). Costs and regen are #38.
@export var mana: ResourceComponent

## Placeholder: a pad axis must pass this to switch to pad mode, so a drifting stick can't steal it from the mouse.
@export var pad_switch_threshold: float = 0.5

## Emitted once per Rune.equip/unequip that succeeded, after `runes` is updated.
signal runes_changed

## Unit direction Aileen aims toward. Does not drive facing or the sprite flip.
var aim: Vector2 = Vector2.DOWN
## Last device used: false = keyboard and mouse, true = pad.
var using_pad: bool = false
## Modifiers every Aileen hitbox runs (func(attack: Attack) -> void). Runes add and remove theirs here; each player HitboxComponent shares this array (`hitbox.modifiers = attack_modifiers`).
var attack_modifiers: Array[Callable] = []
## Runes currently equipped, in equip order. Only Rune.equip/unequip write it (the HUD reads it).
var runes: Array[Rune] = []


func _input(event: InputEvent) -> void:
	if event is InputEventKey or event is InputEventMouseButton or event is InputEventMouseMotion:
		using_pad = false
	elif event is InputEventJoypadButton:
		using_pad = true
	elif event is InputEventJoypadMotion and absf((event as InputEventJoypadMotion).axis_value) >= pad_switch_threshold:
		using_pad = true


func _physics_process(_delta: float) -> void:
	var direction: Vector2 = Input.get_vector(&"move_left", &"move_right", &"move_up", &"move_down")
	velocity = direction * speed
	if direction != Vector2.ZERO:
		facing = direction.normalized()
	move_and_slide()
	update_aim(get_global_mouse_position())
	update_animation()


## Call once per physics frame. `cursor` is in global coordinates (a parameter so tests need no mouse).
func update_aim(cursor: Vector2) -> void:
	if using_pad:
		var stick: Vector2 = Input.get_vector(&"aim_left", &"aim_right", &"aim_up", &"aim_down")
		aim = stick.normalized() if stick != Vector2.ZERO else facing
		return
	var to_cursor: Vector2 = cursor - global_position
	if to_cursor.length() >= 1.0:
		aim = to_cursor.normalized()
