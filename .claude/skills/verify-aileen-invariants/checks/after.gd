extends Node

var ring: Node2D


func _physics_process(_delta: float) -> void:
	if ring.is_physics_processing():
		ring.check()
