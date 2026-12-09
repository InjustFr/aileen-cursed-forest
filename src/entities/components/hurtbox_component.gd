class_name HurtboxComponent
extends Area2D
## Receives HitboxComponent attacks into its health. On no layer; masks the opposing hitbox layer (scene).
## Owns invulnerability: dash and post-hit i-frames both go through start_invulnerability().

signal hurt(attack: Attack)

@export var health: ResourceComponent
@export var iframe_duration: float = 0.5  # placeholder, seconds; 0 = no post-hit i-frames

var invulnerable: bool = false
var _iframe_timer: Timer


func _ready() -> void:
	_iframe_timer = Timer.new()
	_iframe_timer.one_shot = true
	_iframe_timer.timeout.connect(_on_iframe_timeout)
	add_child(_iframe_timer)
	area_entered.connect(_on_area_entered)


func start_invulnerability(duration: float) -> void:
	if duration <= 0.0:
		return
	invulnerable = true
	if duration > _iframe_timer.time_left:
		_iframe_timer.start(duration)


## Returns true when the damage was applied, false when blocked by invulnerability.
func receive(attack: Attack) -> bool:
	if invulnerable:
		return false
	if health:
		health.current -= maxi(attack.damage, 0)
	start_invulnerability(iframe_duration)
	hurt.emit(attack)
	return true


func _on_area_entered(area: Area2D) -> void:
	var hitbox: HitboxComponent = area as HitboxComponent
	if hitbox and hitbox.attack:
		if receive(hitbox.build_attack()):
			hitbox.landed.emit(self)


func _on_iframe_timeout() -> void:
	invulnerable = false
