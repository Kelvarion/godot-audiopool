@tool
extends EditorPlugin

# Registers the autoloads for whichever systems you copied into the project.
const AUTOLOADS := {
	"SaveManager": "save_manager/save_manager.gd",
	"JuiceManager": "juice_manager/juice_manager.gd",
	"AudioPool": "audio_pool/audio_pool.gd",
}


func _enable_plugin() -> void:
	_add_missing_autoloads()


# Also on every editor start: a system copied in while the plugin was already on (the full kit over the
# free Lite, or one folder added later) gets its autoload when the project is next opened.
func _enter_tree() -> void:
	_add_missing_autoloads()


func _add_missing_autoloads() -> void:
	for autoload_name in AUTOLOADS:
		var path := _path_of(autoload_name)
		if FileAccess.file_exists(path) and not ProjectSettings.has_setting("autoload/" + autoload_name):
			add_autoload_singleton(autoload_name, path)


func _disable_plugin() -> void:
	for autoload_name in AUTOLOADS:
		var setting: String = "autoload/" + autoload_name
		# Only remove entries that point at our files.
		if ProjectSettings.has_setting(setting) and _target_of(setting) == _path_of(autoload_name):
			remove_autoload_singleton(autoload_name)


# Godot 4.4+ may store autoloads as uid:// references instead of paths.
func _target_of(setting: String) -> String:
	var value := String(ProjectSettings.get_setting(setting)).trim_prefix("*")
	if value.begins_with("uid://"):
		var id := ResourceUID.text_to_id(value)
		if ResourceUID.has_id(id):
			return ResourceUID.get_id_path(id)
	return value


func _path_of(autoload_name: String) -> String:
	var base: String = get_script().resource_path.get_base_dir()
	return base.path_join(AUTOLOADS[autoload_name])
