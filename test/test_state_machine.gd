extends GutTest
## StateMachine: deferred transitions, last change wins, no re-entry, freed owners skipped.

enum S { A, B, C }

var fsm: StateMachine
var calls: Array[String] = []
var last_delta: float = -1.0


func before_each() -> void:
	fsm = StateMachine.new()
	calls.clear()
	last_delta = -1.0


func _add(id: int, label: String) -> void:
	fsm.add_state(id,
		func(delta: float) -> void: last_delta = delta; calls.append("update " + label),
		func() -> void: calls.append("enter " + label),
		func() -> void: calls.append("exit " + label))


func _start() -> void:
	_add(S.A, "A")
	_add(S.B, "B")
	_add(S.C, "C")
	fsm.set_initial_state(S.A)
	calls.clear()


func test_is_ref_counted() -> void:
	assert_true(StateMachine.new() is RefCounted)


func test_no_state_before_initial() -> void:
	_add(S.A, "A")
	assert_eq(fsm.current_state, -1)
	fsm.update(0.016)
	assert_eq(calls, [] as Array[String])


func test_initial_state_is_synchronous() -> void:
	_add(S.A, "A")
	fsm.set_initial_state(S.A)
	assert_eq(calls, ["enter A"] as Array[String])
	assert_eq(fsm.current_state, S.A)


func test_update_calls_current_only_with_delta() -> void:
	_start()
	fsm.update(0.25)
	assert_eq(calls, ["update A"] as Array[String])
	assert_eq(last_delta, 0.25)


func test_change_state_is_deferred() -> void:
	_start()
	fsm.change_state(S.B)
	assert_eq(calls, [] as Array[String])
	assert_eq(fsm.current_state, S.A)
	await wait_process_frames(1)
	assert_eq(calls, ["exit A", "enter B"] as Array[String])
	assert_eq(fsm.current_state, S.B)


func test_last_change_wins() -> void:
	_start()
	fsm.change_state(S.B)
	fsm.change_state(S.C)
	await wait_process_frames(1)
	assert_eq(calls, ["exit A", "enter C"] as Array[String])
	assert_eq(fsm.current_state, S.C)


func test_change_to_current_state_restarts_it() -> void:
	_start()
	fsm.change_state(S.A)
	await wait_process_frames(1)
	assert_eq(calls, ["exit A", "enter A"] as Array[String])


func test_change_state_from_enter_does_not_reenter() -> void:
	fsm.add_state(S.A, Callable(), Callable(), func() -> void: calls.append("exit A"))
	fsm.add_state(S.B, Callable(),
		func() -> void: calls.append("enter B"); fsm.change_state(S.C); calls.append("enter B done"),
		func() -> void: calls.append("exit B"))
	_add(S.C, "C")
	fsm.set_initial_state(S.A)
	calls.clear()
	fsm.change_state(S.B)
	await wait_process_frames(2)
	assert_eq(calls, ["exit A", "enter B", "enter B done", "exit B", "enter C"] as Array[String])
	assert_eq(fsm.current_state, S.C)


func test_empty_callables_are_skipped() -> void:
	fsm.add_state(S.A, Callable())
	fsm.add_state(S.B, Callable())
	fsm.set_initial_state(S.A)
	fsm.update(0.016)
	fsm.change_state(S.B)
	await wait_process_frames(1)
	assert_eq(fsm.current_state, S.B)


func test_unknown_state_is_an_error_and_ignored() -> void:
	_start()
	fsm.change_state(99)
	assert_push_error("unknown state 99")
	await wait_process_frames(1)
	assert_eq(fsm.current_state, S.A)
	assert_eq(calls, [] as Array[String])


func test_duplicate_add_keeps_first() -> void:
	_start()
	fsm.add_state(S.A, func(_d: float) -> void: calls.append("second"))
	assert_push_error("already added")
	fsm.update(0.016)
	assert_eq(calls, ["update A"] as Array[String])


func test_initial_state_drops_pending_change() -> void:
	_start()
	fsm.change_state(S.B)
	fsm.set_initial_state(S.C)
	await wait_process_frames(1)
	assert_eq(fsm.current_state, S.C)
	assert_eq(calls, ["exit A", "enter C"] as Array[String])


func test_freed_owner_callables_are_skipped() -> void:
	var node := Node.new()
	fsm.add_state(S.A, Callable(node, "get_name"), Callable(node, "get_name"), Callable(node, "get_name"))
	fsm.add_state(S.B, Callable(node, "get_name"), Callable(node, "get_name"), Callable(node, "get_name"))
	fsm.set_initial_state(S.A)
	fsm.change_state(S.B)
	node.free()
	await wait_process_frames(1)
	fsm.update(0.016)
	assert_eq(fsm.current_state, S.B)
	assert_engine_error_count(0)
