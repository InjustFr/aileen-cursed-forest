class_name TransformIndicator
extends VBoxContainer

@export var name_label: Label
@export var time_bar: ProgressBar
@export var player: Player:
	set(value):
		if is_instance_valid(player):
			player.transformed.disconnect(_show_form)
			player.reverted.disconnect(_hide)
			player.died.disconnect(_hide)
		player = value
		if player == null:
			_hide()
			return
		player.transformed.connect(_show_form)
		player.reverted.connect(_hide)
		player.died.connect(_hide)
		if not player.is_dead and player.active_form != null and player.active_form != player.human_form:
			_show_form(player.active_form)
		else:
			_hide()


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_hide()


func _process(_delta: float) -> void:
	if is_instance_valid(player):
		time_bar.value = player.form_time_left
	else:
		_hide()


func _show_form(form: Form) -> void:
	name_label.text = form.display_name
	time_bar.max_value = form.duration
	time_bar.value = player.form_time_left
	visible = true
	set_process(true)


func _hide() -> void:
	visible = false
	set_process(false)
