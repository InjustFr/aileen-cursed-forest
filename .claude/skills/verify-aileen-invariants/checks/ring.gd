extends Node2D

signal finished

const PLAYER: PackedScene = preload("res://src/entities/player/player.tscn")
const SHOT: PackedScene = preload("res://src/entities/projectiles/projectile.tscn")
const KEYS: Array[StringName] = [&"move_left", &"move_right", &"move_up", &"move_down", &"dash", &"light_attack", &"heavy_attack", &"summon"]
const FIGHT: int = 900
const REST: int = 240
const MAX_FORM: float = 1.2

var broken: Array[String] = []
var short_dashes: int = 0
var seen: Dictionary = {"dashes": 0, "hits taken": 0, "swings": 0, "forms": 0, "beasts": 0, "deaths": 0}

var _rng := RandomNumberGenerator.new()
var _slack: int
var _strict_dash: bool
var _frame: int = 0
var _player: Player
var _partner: HurtboxComponent
var _summons: Node2D
var _shots: Node2D
var _human: Dictionary
var _forms: Array[Form] = []
var _looks: Array[Dictionary] = []

var _health: int
var _last_hurt: int = -1000
var _safe_until: int = 0
var _died_at: int = -1
var _dead_at: Vector2
var _swing_open: bool = false
var _swing_hits: int = 0
var _swing_cut: bool = false
var _was_active: bool = false
var _form_until: int = 0


func setup(fight_seed: int, fps: int) -> void:
	_rng.seed = fight_seed
	_slack = ceili(60.0 / fps) + 1
	_strict_dash = fps == 60


func _ready() -> void:
	process_physics_priority = -100
	_summons = Node2D.new()
	_shots = Node2D.new()
	add_child(_summons)
	add_child(_shots)
	_player = PLAYER.instantiate()
	add_child(_player)
	_health = _rng.randi_range(3, 20)
	_player.health.max_value = _health
	_player.health.current = _health
	_player.summoner.container = _summons
	_player.summoner.summon_scene = preload("res://src/entities/summons/test_summon/test_summon.tscn")
	_player.hurtbox.hurt.connect(_on_hurt)
	_player.hurtbox.area_entered.connect(_on_touched)
	_player.dashed.connect(_on_dashed)
	_player.died.connect(_on_died)
	_player.reverted.connect(func() -> void: _swing_cut = true)
	_player.summoned.connect(func(_beast: Summon) -> void: _acted("summoned"))
	_add_partner()
	_human = _look()
	for i: int in 3:
		_forms.append(_make_form())
		_looks.append({})
	var after := Node.new()
	after.set_script(preload("res://verify/after.gd"))
	after.process_physics_priority = 100
	after.ring = self
	add_child(after)


func _add_partner() -> void:
	_partner = HurtboxComponent.new()
	_partner.iframe_duration = 0.0
	_partner.collision_layer = 0
	_partner.collision_mask = 8
	var shape := CollisionShape2D.new()
	var circle := CircleShape2D.new()
	circle.radius = 80.0
	shape.shape = circle
	_partner.add_child(shape)
	_partner.hurt.connect(_on_partner_hurt)
	_player.add_child(_partner)


func _make_form() -> Form:
	var form := Form.new()
	form.display_name = "Beast"
	form.speed = _rng.randf_range(20.0, 200.0)
	form.duration = _rng.randf_range(0.1, MAX_FORM)
	form.hurtbox_size = Vector2(_rng.randi_range(8, 30), _rng.randi_range(8, 30))
	form.light = _make_attack()
	form.heavy = _make_attack()
	return form


func _make_attack() -> FormAttack:
	var made := FormAttack.new()
	made.offset = _rng.randf_range(4.0, 30.0)
	made.windup_time = [0.0, 0.2][_rng.randi() % 2]
	made.active_time = _rng.randf_range(0.1, 0.3)
	made.recovery_time = _rng.randf_range(0.0, 0.4)
	made.shape_size = Vector2(_rng.randi_range(8, 40), _rng.randi_range(8, 40))
	made.attack = Attack.new()
	made.attack.damage = _rng.randi_range(1, 9)
	return made


func _look() -> Dictionary:
	var look: Dictionary = {"speed": _player.speed, "frames": _player.sprite.sprite_frames, "body": (_player.hurtbox_shape.shape as RectangleShape2D).size}
	for melee: MeleeAttackComponent in [_player.light_attack, _player.heavy_attack]:
		look[melee.name] = [melee.offset, melee.windup_time, melee.active_time, melee.recovery_time, (melee.shape.shape as RectangleShape2D).size, melee.hitbox.attack.damage, melee.hitbox.attack.knockback]
	return look


func _break(what: String) -> void:
	if broken.size() < 3:
		broken.append("frame %d: %s" % [_frame, what])


func _physics_process(_delta: float) -> void:
	_check_swing()
	_frame += 1
	if _frame > FIGHT + REST or (_died_at != -1 and _frame > _died_at + 90):
		_end()
		return
	if _frame > FIGHT:
		for key: StringName in KEYS:
			Input.action_release(key)
		return
	for key: StringName in KEYS:
		if Input.is_action_pressed(key):
			if _rng.randf() < 0.3:
				Input.action_release(key)
		elif _rng.randf() < 0.08:
			Input.action_press(key)
	if _rng.randf() < 0.06:
		_shoot()


func _process(_delta: float) -> void:
	if _frame < FIGHT and _rng.randf() < 0.01:
		var at: int = _rng.randi() % _forms.size()
		_player.transform(_forms[at])
		if _player.is_dead:
			return
		seen["forms"] += 1
		_swing_cut = true
		_form_until = _frame + ceili(_forms[at].duration * 60.0) + _slack
		if _looks[at].is_empty():
			_looks[at] = _look()
		elif _look() != _looks[at]:
			_break("a form does not give the same body and attacks as the last time")


func _shoot() -> void:
	var shot: Projectile = SHOT.instantiate()
	shot.hitbox.attack = shot.hitbox.attack.duplicate() as Attack
	shot.hitbox.attack.damage = [0, 1, 1, 1, 2, -3][_rng.randi() % 6]
	shot.hitbox.attack.knockback = [0.0, 200.0][_rng.randi() % 2]
	var from: Vector2 = _player.global_position + Vector2.from_angle(_rng.randf() * TAU) * _rng.randf_range(0.0, 40.0)
	shot.launch(_shots, from, _player.global_position - from, self)


func _dash_left() -> int:
	return int(_player._dash_timer.time_left * 60.0 + 0.01) if _player._dashing else 0


func _short_dash(what: String) -> void:
	short_dashes += 1
	if _strict_dash:
		_break(what)


func _acted(what: String) -> void:
	if _died_at != -1:
		_break("%s after death" % what)
	if what == "summoned":
		seen["beasts"] += 1


func _on_dashed(_direction: Vector2) -> void:
	_acted("dashed")
	seen["dashes"] += 1
	_safe_until = maxi(_safe_until, _frame + ceili(_player.dash_duration * 60.0))


func _on_died() -> void:
	if _died_at != -1:
		_break("died twice")
	_died_at = _frame
	_dead_at = _player.global_position
	_swing_cut = true
	seen["deaths"] += 1


func _on_hurt(attack: Attack) -> void:
	seen["hits taken"] += 1
	if _dash_left() >= 1:
		_short_dash("hurt with %d frames of dash left" % _dash_left())
	if _frame - _last_hurt < int(_player.hurtbox.iframe_duration * 60.0) - _slack:
		_break("hurt %d frames after the last hit" % (_frame - _last_hurt))
	if _died_at != -1 and _died_at != _frame:
		_break("hurt after death")
	_last_hurt = _frame
	_safe_until = maxi(_safe_until, _frame + ceili(_player.hurtbox.iframe_duration * 60.0))
	_health = maxi(_health - maxi(attack.damage, 0), 0)


func _on_touched(_area: Area2D) -> void:
	if _last_hurt != _frame and _died_at == -1 and _frame > _safe_until + _slack:
		_break("a shot touched her out of any safe time and did not hurt")


func _on_partner_hurt(attack: Attack) -> void:
	if attack.source != _player:
		return
	if _died_at != -1 and _frame > _died_at + 1:
		_break("a swing landed after death")
	_swing_hits += 1


func check() -> void:
	if _player.health.current != _health:
		_break("health is %d, the hits taken leave %d" % [_player.health.current, _health])
	if (_health == 0) != _player.is_dead:
		_break("health is %d and dead is %s" % [_health, _player.is_dead])
	if _player.hurtbox.invulnerable and _frame > _safe_until + _slack:
		_break("still safe %d frames too long" % (_frame - _safe_until))
	if not _player.is_dead and _dash_left() >= 1 and not _player.hurtbox.invulnerable:
		_short_dash("not safe with %d frames of dash left" % _dash_left())
	if _summons.get_children().filter(func(beast: Node) -> bool: return not beast.is_queued_for_deletion()).size() > _player.summoner.max_active:
		_break("too many beasts")
	if _player.active_form != _player.human_form and not _player.is_dead and _frame > _form_until:
		_break("still an animal after its time")
	if _player.active_form == _player.human_form and _look() != _human:
		_break("human again, but not as before: %s instead of %s" % [_look(), _human])
	_check_swing()
	if _died_at != -1 and _player.global_position != _dead_at:
		_break("moved after death")
	if _died_at != -1 and _frame > _died_at + 1 and (not _player.light_attack.shape.disabled or not _player.heavy_attack.shape.disabled):
		_break("an attack still hurts after death")


func _check_swing() -> void:
	var light: bool = _player.light_attack.busy
	var heavy: bool = _player.heavy_attack.busy
	if light and heavy:
		_break("both attacks at once")
	var busy: bool = light or heavy
	if busy and not _swing_open:
		_swing_open = true
		_swing_cut = false
		_swing_hits = 0
		seen["swings"] += 1
		_acted("swung")
	elif not busy and _swing_open:
		_swing_open = false
		if not _swing_cut and _swing_hits != 1:
			_break("a swing hit the enemy in reach %d times" % _swing_hits)


func _end() -> void:
	if _died_at == -1:
		if _player._dashing or _player.hurtbox.invulnerable or _player.light_attack.busy or _player.heavy_attack.busy:
			_break("not at rest after %d quiet frames" % REST)
		if _player.active_form != _player.human_form or _player.sprite.modulate != Color.WHITE or _player.velocity != Vector2.ZERO:
			_break("not herself after %d quiet frames" % REST)
	if not _player.light_attack.shape.disabled or not _player.heavy_attack.shape.disabled:
		_break("an attack still hurts with nobody swinging")
	for key: StringName in KEYS:
		Input.action_release(key)
	set_physics_process(false)
	set_process(false)
	finished.emit()
