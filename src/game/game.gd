class_name Game
extends Node

@export var arena: PackedScene

var run_state: RunState
var room: Room


func _ready() -> void:
	run_state = RunState.new(randi())
	var instance: Node = arena.instantiate() if arena else null
	room = instance as Room
	if room == null:
		push_error("Game: arena must be a Room scene")
		if instance:
			instance.free()
		return
	room.run_state = run_state
	add_child(room)
