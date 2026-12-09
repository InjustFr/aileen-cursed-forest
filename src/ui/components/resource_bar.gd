class_name ResourceBar
extends ProgressBar
## Shows current/max_value of a ResourceComponent (health, mana). Hidden while unbound.

@export var resource: ResourceComponent:
	set(value):
		if is_instance_valid(resource) and resource.changed.is_connected(_on_changed):
			resource.changed.disconnect(_on_changed)
		resource = value
		visible = resource != null
		if resource == null:
			return
		resource.changed.connect(_on_changed)
		# Read the state now: changed only fires on a change, and the component's _ready may not have run.
		_on_changed(resource.current, resource.max_value)


func _init() -> void:
	step = 1.0
	show_percentage = false
	visible = false


func _on_changed(value: int, maximum: int) -> void:
	max_value = maximum
	self.value = value
