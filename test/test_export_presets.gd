extends GutTest
## Guards the export presets and what they depend on (no templates or packs needed).

const PRESETS: Dictionary[String, String] = {
	"Windows Desktop": "build/windows/Aileen.exe",
	"macOS": "build/macos/Aileen.app",
}


func _presets() -> Dictionary[String, Dictionary]:
	var cfg := ConfigFile.new()
	assert_eq(cfg.load("res://export_presets.cfg"), OK, "export_presets.cfg must parse")
	var out: Dictionary[String, Dictionary] = {}
	for section: String in cfg.get_sections():
		if section.begins_with("preset.") and not section.ends_with(".options"):
			var preset: Dictionary = {}
			for key: String in cfg.get_section_keys(section):
				preset[key] = cfg.get_value(section, key)
			preset["options"] = {}
			for key: String in cfg.get_section_keys(section + ".options"):
				preset["options"][key] = cfg.get_value(section + ".options", key)
			out[preset["name"]] = preset
	return out


func test_exactly_the_two_presets() -> void:
	var presets := _presets()
	assert_eq(presets.size(), PRESETS.size())
	for preset_name: String in PRESETS:
		assert_true(presets.has(preset_name), "missing preset %s" % preset_name)
		if not presets.has(preset_name):
			continue
		var preset: Dictionary = presets[preset_name]
		assert_eq(preset["platform"], preset_name)
		assert_eq(preset["export_path"], PRESETS[preset_name])
		assert_string_contains(preset["exclude_filter"], "test/*")
		assert_string_contains(preset["exclude_filter"], "addons/gut/*")


func test_macos_is_universal_and_unsigned_by_credentials() -> void:
	var options: Dictionary = _presets().get("macOS", {}).get("options", {})
	assert_eq(options.get("application/bundle_identifier"), "studio.mossyleaf.aileen")
	assert_eq(options.get("binary_format/architecture"), "universal")
	assert_eq(options.get("codesign/identity"), "", "ad-hoc signing: no certificate in git")
	assert_eq(options.get("codesign/apple_team_id"), "", "no Apple team id in git")
	assert_eq(options.get("notarization/notarization"), 0)


func test_universal_export_needs_etc2_astc_import() -> void:
	assert_true(ProjectSettings.get_setting("rendering/textures/vram_compression/import_etc2_astc"))


func test_builds_are_gitignored() -> void:
	var lines := FileAccess.get_file_as_string("res://.gitignore").split("\n")
	assert_true("/build/" in lines, "builds embed the Pixel Crawler packs, never commit them")
