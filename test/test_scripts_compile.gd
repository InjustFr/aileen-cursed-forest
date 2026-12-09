extends GutTest
## Loads every script of src/ and test/ so a GDScript warning (raised to an error in project.godot) fails the gate
## even for scripts no other test or the main scene loads (GUT would silently skip a test file that fails to compile).


func _scripts(dir: String) -> Array[String]:
	var found: Array[String] = []
	for file in DirAccess.get_files_at(dir):
		if file.ends_with(".gd"):
			found.append(dir.path_join(file))
	for sub in DirAccess.get_directories_at(dir):
		found.append_array(_scripts(dir.path_join(sub)))
	return found


func test_every_script_compiles() -> void:
	var scripts := _scripts("res://src") + _scripts("res://test")
	assert_gt(scripts.size(), 0)
	for path in scripts:
		var script := load(path) as GDScript
		assert_true(script != null and script.can_instantiate(), "%s compiles" % path)
