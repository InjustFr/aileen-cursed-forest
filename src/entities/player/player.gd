class_name Player
extends Entity

@export var speed: float = 80.0
@export var health: ResourceComponent
@export var mana: ResourceComponent
@export var light_attack: MeleeAttackComponent

@export var pad_switch_threshold: float = 0.5

signal runes_changed

var aim: Vector2 = Vector2.DOWN
var using_pad: bool = false
var attack_modifiers: Array[Callable] = []
var runes: Array[Rune] = []


func _ready() -> void:
	if light_attack:
		light_attack.hitbox.modifiers = attack_modifiers
		light_attack.hitbox.source = self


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
	if light_attack and Input.is_action_just_pressed(&"light_attack"):
		light_attack.trigger(aim)
	update_animation()


func update_aim(cursor: Vector2) -> void:
	if using_pad:
		var stick: Vector2 = Input.get_vector(&"aim_left", &"aim_right", &"aim_up", &"aim_down")
		aim = stick.normalized() if stick != Vector2.ZERO else facing
		return
	var to_cursor: Vector2 = cursor - global_position
	if to_cursor.length() >= 1.0:
		aim = to_cursor.normalized()
