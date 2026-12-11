class_name TargetDummy
extends Enemy

const PROJECTILE_SCENE: PackedScene = preload("res://src/entities/projectiles/projectile.tscn")

@export var health: ResourceComponent
@export var fire_interval: float = 1.5
@export var shot_direction: Vector2 = Vector2.DOWN
@export var spawn_offset: Vector2 = Vector2.ZERO
@export var projectile_container: Node
@export var shot_sound: AudioStreamPlayer2D


func _ready() -> void:
	if health:
		health.depleted.connect(_refill)
	if fire_interval > 0.0:
		var timer: Timer = Timer.new()
		timer.wait_time = fire_interval
		timer.timeout.connect(fire)
		add_child(timer)
		timer.start()


func fire() -> void:
	if not is_instance_valid(projectile_container):
		return
	var projectile: Projectile = PROJECTILE_SCENE.instantiate()
	projectile.launch(projectile_container, global_position + spawn_offset, shot_direction, self)
	if shot_sound:
		shot_sound.play()


func _refill() -> void:
	health.current = health.max_value
