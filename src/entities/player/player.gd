class_name Player
extends Entity

enum DashDirection { MOVEMENT, AIM }

@export var health: ResourceComponent
@export var mana: ResourceComponent
@export var hurtbox: HurtboxComponent
@export var hurtbox_shape: CollisionShape2D
@export var human_form: Form = preload("res://src/entities/player/forms/human.tres")
@export var light_attack: MeleeAttackComponent
@export var dash_distance: float = 48.0
@export var dash_duration: float = 0.15
@export var dash_cooldown: float = 0.4
@export var dash_direction: DashDirection = DashDirection.MOVEMENT
@export var dash_sound: AudioStreamPlayer2D
@export var heavy_attack: MeleeAttackComponent
@export var summoner: SummonComponent
@export var knockback_duration: float = 0.15
@export var hit_flash_color: Color = Color(1, 0.25, 0.25)
@export var hit_flash_duration: float = 0.1

@export var pad_switch_threshold: float = 0.5

signal runes_changed
signal equipment_changed
signal dashed(direction: Vector2)
signal transformed(form: Form)
signal reverted
signal summoned(beast: Summon)

var speed: float = 80.0
var active_form: Form
var form_time_left: float:
	get:
		return _form_timer.time_left if _form_timer else 0.0
var aim: Vector2 = Vector2.DOWN
var using_pad: bool = false
var attack_modifiers: Array[Callable] = []
var runes: Array[Rune] = []
var equipment: Dictionary[StringName, Equipment] = {}
var is_dead: bool = false
var _knockback: Vector2 = Vector2.ZERO
var _knockback_decay: float = 0.0
var _flash_timer: Timer
var _lethal_hit: bool = false
var _dashing: bool = false
var _dash_velocity: Vector2 = Vector2.ZERO
var _dash_timer: Timer
var _dash_cooldown_timer: Timer
var _form_timer: Timer


func _ready() -> void:
	_flash_timer = Timer.new()
	_flash_timer.one_shot = true
	_flash_timer.timeout.connect(_on_flash_timeout)
	add_child(_flash_timer)
	_form_timer = Timer.new()
	_form_timer.one_shot = true
	_form_timer.timeout.connect(revert)
	add_child(_form_timer)
	_dash_timer = _make_dash_timer()
	_dash_timer.timeout.connect(_on_dash_timeout)
	_dash_cooldown_timer = _make_dash_timer()
	if health:
		health.depleted.connect(_on_depleted)
	if hurtbox:
		hurtbox.hurt.connect(_on_hurt)
	if light_attack:
		light_attack.hitbox.modifiers = attack_modifiers
		light_attack.hitbox.source = self
	if heavy_attack:
		heavy_attack.hitbox.modifiers = attack_modifiers
		heavy_attack.hitbox.source = self
	for shape_node: CollisionShape2D in _form_shape_nodes():
		shape_node.shape = RectangleShape2D.new()
	if human_form:
		_apply_form(human_form)
	else:
		push_error("Player.human_form is not set")


func _input(event: InputEvent) -> void:
	if is_dead:
		return
	if event is InputEventKey or event is InputEventMouseButton or event is InputEventMouseMotion:
		using_pad = false
	elif event is InputEventJoypadButton:
		using_pad = true
	elif event is InputEventJoypadMotion and absf((event as InputEventJoypadMotion).axis_value) >= pad_switch_threshold:
		using_pad = true


func _physics_process(delta: float) -> void:
	if is_dead:
		return
	if Input.is_action_just_pressed(&"dash"):
		_try_dash()
	if _dashing:
		velocity = _dash_velocity * clampf(_dash_timer.time_left / delta, 0.0, 1.0)
	elif _knockback != Vector2.ZERO:
		var before: Vector2 = _knockback
		_knockback = _knockback.move_toward(Vector2.ZERO, _knockback_decay * delta)
		velocity = (before + _knockback) / 2.0
	else:
		var direction: Vector2 = Input.get_vector(&"move_left", &"move_right", &"move_up", &"move_down")
		velocity = direction * speed
		if direction != Vector2.ZERO:
			facing = direction.normalized()
	move_and_slide()
	update_aim(get_global_mouse_position())
	if light_attack and heavy_attack and not light_attack.busy and not heavy_attack.busy:
		if Input.is_action_just_pressed(&"light_attack"):
			light_attack.trigger(aim)
		elif Input.is_action_just_pressed(&"heavy_attack"):
			heavy_attack.trigger(aim)
	if summoner and Input.is_action_just_pressed(&"summon"):
		var beast: Summon = summoner.trigger()
		if beast:
			summoned.emit(beast)
	update_animation()


func _make_dash_timer() -> Timer:
	var timer: Timer = Timer.new()
	timer.one_shot = true
	timer.process_callback = Timer.TIMER_PROCESS_PHYSICS
	add_child(timer)
	return timer


func _try_dash() -> void:
	if _dashing or not _dash_cooldown_timer.is_stopped() or _knockback != Vector2.ZERO:
		return
	if dash_distance <= 0.0 or dash_duration <= 0.0:
		return
	var direction: Vector2 = aim
	if dash_direction == DashDirection.MOVEMENT:
		direction = Input.get_vector(&"move_left", &"move_right", &"move_up", &"move_down").normalized()
		if direction == Vector2.ZERO:
			direction = facing
	facing = direction
	_dash_velocity = direction * dash_distance / dash_duration
	_dashing = true
	_dash_timer.start(dash_duration)
	if hurtbox:
		hurtbox.start_invulnerability(dash_duration)
	if dash_sound:
		dash_sound.play()
	dashed.emit(direction)


func _on_dash_timeout() -> void:
	_dashing = false
	if dash_cooldown > 0.0:
		_dash_cooldown_timer.start(dash_cooldown)


func transform(form: Form) -> void:
	if is_dead or form == null or human_form == null:
		return
	if form == human_form:
		revert()
		return
	if form.duration <= 0.0:
		return
	_apply_form(form)
	_form_timer.start(form.duration)
	transformed.emit(form)


func revert() -> void:
	_form_timer.stop()
	if is_dead or active_form == human_form or human_form == null:
		return
	_apply_form(human_form)
	reverted.emit()


func _apply_form(form: Form) -> void:
	active_form = form
	speed = form.speed
	if sprite:
		var frames: SpriteFrames = form.sprite_frames if form.sprite_frames else human_form.sprite_frames
		if frames:
			sprite.sprite_frames = frames
		update_animation()
	if light_attack and form.light:
		_apply_attack(light_attack, form.light)
	if heavy_attack and form.heavy:
		_apply_attack(heavy_attack, form.heavy)
	if hurtbox_shape:
		(hurtbox_shape.shape as RectangleShape2D).size = form.hurtbox_size


func _apply_attack(melee: MeleeAttackComponent, data: FormAttack) -> void:
	melee.cancel()
	melee.offset = data.offset
	melee.windup_time = data.windup_time
	melee.active_time = data.active_time
	melee.recovery_time = data.recovery_time
	(melee.shape.shape as RectangleShape2D).size = data.shape_size
	if data.attack:
		melee.hitbox.attack = data.attack.duplicate() as Attack


func _form_shape_nodes() -> Array[CollisionShape2D]:
	var nodes: Array[CollisionShape2D] = []
	if hurtbox_shape:
		nodes.append(hurtbox_shape)
	if light_attack:
		nodes.append(light_attack.shape)
	if heavy_attack:
		nodes.append(heavy_attack.shape)
	return nodes


func update_aim(cursor: Vector2) -> void:
	if using_pad:
		var stick: Vector2 = Input.get_vector(&"aim_left", &"aim_right", &"aim_up", &"aim_down")
		aim = stick.normalized() if stick != Vector2.ZERO else facing
		return
	var to_cursor: Vector2 = cursor - global_position
	if to_cursor.length() >= 1.0:
		aim = to_cursor.normalized()


func _on_hurt(attack: Attack) -> void:
	var flash: bool = not is_dead or _lethal_hit
	_lethal_hit = false
	if flash and sprite and hit_flash_duration > 0.0:
		sprite.modulate = hit_flash_color
		_flash_timer.start(hit_flash_duration)
	if is_dead or attack.knockback <= 0.0 or knockback_duration <= 0.0 or not is_instance_valid(attack.source):
		return
	var away: Vector2 = global_position - attack.source.global_position
	if away == Vector2.ZERO:
		return
	_knockback = away.normalized() * attack.knockback
	_knockback_decay = attack.knockback / knockback_duration


func _on_depleted() -> void:
	if is_dead:
		return
	is_dead = true
	_lethal_hit = true
	set_deferred("_lethal_hit", false)
	velocity = Vector2.ZERO
	_knockback = Vector2.ZERO
	_dashing = false
	_dash_timer.stop()
	_form_timer.stop()
	if light_attack:
		light_attack.cancel()
	if heavy_attack:
		heavy_attack.cancel()
	update_animation()
	if hurtbox:
		hurtbox.set_deferred("monitoring", false)
	died.emit()


func _on_flash_timeout() -> void:
	sprite.modulate = Color.WHITE
