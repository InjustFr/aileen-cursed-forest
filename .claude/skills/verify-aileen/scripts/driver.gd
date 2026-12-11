extends SceneTree

var failures: int = 0
var notes: Dictionary = {}


func steps() -> void:
	await frames(1)


func _initialize() -> void:
	change_scene_to_file(ProjectSettings.get_setting("application/run/main_scene") as String)
	while current_scene == null:
		await process_frame
	await frames(2)
	await steps()
	quit(1 if failures > 0 else 0)


func frames(count: int) -> void:
	for i: int in count:
		await physics_frame


func wait(duration: float) -> void:
	await create_timer(duration).timeout


func until(condition: Callable, timeout: float = 3.0) -> bool:
	var deadline: int = Time.get_ticks_msec() + int(timeout * 1000.0)
	while not condition.call() and Time.get_ticks_msec() < deadline:
		await process_frame
	return condition.call()


func key(code: Key, pressed: bool) -> void:
	var event: InputEventKey = InputEventKey.new()
	event.physical_keycode = code
	event.keycode = code
	event.pressed = pressed
	Input.parse_input_event(event)


func hold(code: Key, duration: float) -> void:
	key(code, true)
	await wait(duration)
	key(code, false)
	await frames(2)


func tap(code: Key) -> void:
	key(code, true)
	await frames(2)
	key(code, false)
	await frames(2)


func mouse_to(position: Vector2) -> void:
	var event: InputEventMouseMotion = InputEventMouseMotion.new()
	event.position = position
	event.global_position = position
	Input.parse_input_event(event)
	await frames(2)


func click(button: MouseButton, duration: float = 0.1) -> void:
	var event: InputEventMouseButton = InputEventMouseButton.new()
	event.button_index = button
	event.position = root.get_mouse_position()
	event.pressed = true
	Input.parse_input_event(event)
	await wait(duration)
	event.pressed = false
	Input.parse_input_event(event)
	await frames(2)


func pad_axis(axis: JoyAxis, value: float) -> void:
	var event: InputEventJoypadMotion = InputEventJoypadMotion.new()
	event.axis = axis
	event.axis_value = value
	Input.parse_input_event(event)


func pad_button(index: JoyButton, pressed: bool) -> void:
	var event: InputEventJoypadButton = InputEventJoypadButton.new()
	event.button_index = index
	event.pressed = pressed
	Input.parse_input_event(event)


func mouse_button(button: MouseButton, pressed: bool) -> void:
	var event: InputEventMouseButton = InputEventMouseButton.new()
	event.button_index = button
	event.position = root.get_mouse_position()
	event.pressed = pressed
	Input.parse_input_event(event)


func find_text(text: String, from: Node = null) -> Node:
	var start: Node = from if from else root
	for node: Node in start.find_children("*", "", true, false):
		if node.get("text") == text:
			return node
	return null


func note(label: String, value: Variant) -> void:
	notes[label] = value
	print("NOTE ", label, " = ", var_to_str(value))


func check(condition: bool, message: String) -> void:
	if not condition:
		failures += 1
	print("PASS " if condition else "FAIL ", message)


func dump(node: Node, depth: int = 0) -> String:
	var line: String = "  ".repeat(depth) + "%s (%s)" % [node.name, node.get_class()]
	if node is CanvasItem:
		line += " visible=%s" % (node as CanvasItem).visible
	if node is Node2D:
		line += " pos=%s" % (node as Node2D).global_position
	if node.get("text") != null:
		line += " text=%s" % node.get("text")
	var out: String = line + "\n"
	for child: Node in node.get_children():
		out += dump(child, depth + 1)
	return out


func save(name: String) -> void:
	var dir: String = OS.get_environment("VERIFY_EVIDENCE")
	var scene: String = dump(current_scene) if current_scene else "no scene"
	var file: FileAccess = FileAccess.open("%s/%s.txt" % [dir, name], FileAccess.WRITE)
	file.store_string("%s\nNOTES\n%s\nTREE\n%s" % [Time.get_datetime_string_from_system(), JSON.stringify(notes, "  "), scene])
	file.close()
