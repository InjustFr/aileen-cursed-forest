class_name StateMachine
extends RefCounted
## Tiny Callable state machine keyed by the owner's enum values (ints).
## change_state is deferred and the last call of a frame wins; set_initial_state is immediate.

class State:
	var update: Callable
	var enter: Callable
	var exit: Callable

	func _init(p_update: Callable, p_enter: Callable, p_exit: Callable) -> void:
		update = p_update
		enter = p_enter
		exit = p_exit


var current_state: int:
	get:
		return _current

var _current: int = -1
var _states: Dictionary[int, State] = {}
var _pending: int = -1
var _has_pending: bool = false


func add_state(id: int, on_update: Callable, on_enter := Callable(), on_exit := Callable()) -> void:
	if _states.has(id):
		push_error("StateMachine: state %d already added, keeping the first registration" % id)
		return
	_states[id] = State.new(on_update, on_enter, on_exit)


func set_initial_state(id: int) -> void:
	_has_pending = false
	_transition(id)


func change_state(id: int) -> void:
	if not _states.has(id):
		push_error("StateMachine: unknown state %d" % id)
		return
	_pending = id
	if not _has_pending:
		_has_pending = true
		_flush.call_deferred()


func update(delta: float) -> void:
	if _states.has(_current) and _states[_current].update.is_valid():
		_states[_current].update.call(delta)


func _flush() -> void:
	if not _has_pending:
		return  # dropped by set_initial_state
	# Cleared before running so a change_state from enter/exit queues a new flush.
	_has_pending = false
	_transition(_pending)


func _transition(id: int) -> void:
	if not _states.has(id):
		push_error("StateMachine: unknown state %d" % id)
		return
	if _states.has(_current) and _states[_current].exit.is_valid():
		_states[_current].exit.call()
	_current = id
	if _states[id].enter.is_valid():
		_states[id].enter.call()
