extends GutTest

const PLAYER_SCENE: PackedScene = preload("res://src/entities/player/player.tscn")
const DUMMY_PATH: String = "res://src/entities/enemies/target_dummy/target_dummy.tscn"
const ACTIONS: Array[StringName] = [&"light_attack", &"heavy_attack", &"dash", &"move_right"]

var player: Player
var light_sound: AudioStreamPlayer2D
var heavy_sound: AudioStreamPlayer2D
var dash_sound: AudioStreamPlayer2D


func before_each() -> void:
	player = add_child_autofree(PLAYER_SCENE.instantiate() as Player)
	player.using_pad = true
	player.dash_duration = 0.1
	player.dash_cooldown = 0.5
	light_sound = player.get_node("LightAttackSound")
	heavy_sound = player.get_node("HeavyAttackSound")
	dash_sound = player.get_node("DashSound")
	for node: AudioStreamPlayer2D in [light_sound, heavy_sound, dash_sound]:
		node.stream = AudioStreamGenerator.new()


func after_each() -> void:
	for action: StringName in ACTIONS:
		Input.action_release(action)
	await wait_physics_frames(2)


func _press(action: StringName) -> void:
	Input.action_press(action)
	await wait_physics_frames(2)
	Input.action_release(action)


func _skip_without_assets() -> bool:
	if OS.has_environment("AILEEN_NO_ASSETS"):
		pending("Pixel Crawler packs not available")
		return true
	return false


func _built_dummy() -> TargetDummy:
	var dummy: TargetDummy = TargetDummy.new()
	dummy.fire_interval = 0.0
	var sound: AudioStreamPlayer2D = AudioStreamPlayer2D.new()
	sound.stream = AudioStreamGenerator.new()
	dummy.add_child(sound)
	dummy.shot_sound = sound
	return add_child_autofree(dummy)


func test_player_scene_nodes_and_wiring() -> void:
	var fresh: Player = PLAYER_SCENE.instantiate()
	add_child_autofree(fresh)
	var light: AudioStreamPlayer2D = fresh.get_node("LightAttackSound")
	var heavy: AudioStreamPlayer2D = fresh.get_node("HeavyAttackSound")
	var dash: AudioStreamPlayer2D = fresh.get_node("DashSound")
	for node: AudioStreamPlayer2D in [light, heavy, dash]:
		assert_eq(node.bus, Audio.SFX)
		assert_null(node.stream)
		assert_eq(node.volume_db, 0.0)
		assert_eq(node.pitch_scale, 1.0)
	assert_eq(fresh.light_attack.sound, light)
	assert_eq(fresh.heavy_attack.sound, heavy)
	assert_eq(fresh.dash_sound, dash)


func test_dummy_scene_node_and_wiring() -> void:
	if _skip_without_assets():
		return
	var dummy: TargetDummy = add_child_autofree((load(DUMMY_PATH) as PackedScene).instantiate())
	var node: AudioStreamPlayer2D = dummy.get_node("ShotSound")
	assert_eq(node.bus, Audio.SFX)
	assert_null(node.stream)
	assert_eq(node.volume_db, 0.0)
	assert_eq(node.pitch_scale, 1.0)
	assert_eq(dummy.shot_sound, node)


func test_light_attack_plays_only_its_sound() -> void:
	await _press(&"light_attack")
	assert_true(light_sound.playing)
	assert_false(heavy_sound.playing)


func test_heavy_attack_plays_only_its_sound() -> void:
	await _press(&"heavy_attack")
	assert_true(heavy_sound.playing)
	assert_false(light_sound.playing)


func test_refused_swing_does_not_restart_the_sound() -> void:
	player.light_attack.recovery_time = 0.5
	await _press(&"light_attack")
	light_sound.stop()
	await _press(&"light_attack")
	assert_true(player.light_attack.busy)
	assert_false(light_sound.playing)


func test_dead_player_swing_is_silent() -> void:
	player.health.depleted.emit()
	await _press(&"light_attack")
	await _press(&"heavy_attack")
	assert_false(light_sound.playing)
	assert_false(heavy_sound.playing)


func test_dash_plays_and_cooldown_refusal_is_silent() -> void:
	await _press(&"dash")
	assert_true(dash_sound.playing)
	dash_sound.stop()
	await wait_seconds(0.2)
	await _press(&"dash")
	assert_false(dash_sound.playing)


func test_fire_plays_the_shot_sound() -> void:
	var dummy: TargetDummy = _built_dummy()
	dummy.projectile_container = add_child_autofree(Node2D.new())
	dummy.fire()
	assert_true(dummy.shot_sound.playing)


func test_fire_without_container_is_silent() -> void:
	var dummy: TargetDummy = _built_dummy()
	dummy.fire()
	assert_false(dummy.shot_sound.playing)


func test_fire_with_freed_container_is_silent() -> void:
	var dummy: TargetDummy = _built_dummy()
	var container: Node2D = Node2D.new()
	add_child(container)
	dummy.projectile_container = container
	container.free()
	dummy.fire()
	assert_false(dummy.shot_sound.playing)


func test_null_sound_exports_do_not_break_actions() -> void:
	player.light_attack.sound = null
	player.dash_sound = null
	assert_true(player.light_attack.trigger(Vector2.RIGHT))
	await _press(&"dash")
	var dummy: TargetDummy = TargetDummy.new()
	dummy.fire_interval = 0.0
	dummy.projectile_container = add_child_autofree(Node2D.new())
	add_child_autofree(dummy)
	dummy.fire()
	assert_true(is_instance_valid(dummy))
