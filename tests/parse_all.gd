extends SceneTree

# Loads every script and scene of the game so that a parse error anywhere,
# including code the smoke tests do not run (VR, pause pages), fails the run.
var failures: Array = []

func walk(folder: String, found: Array):
	for file in DirAccess.get_files_at(folder):
		if file.ends_with(".gd") or file.ends_with(".tscn"): found.append(folder.path_join(file))
	for sub in DirAccess.get_directories_at(folder): walk(folder.path_join(sub), found)

func _init():
	var found: Array = []
	for root in ["res://scripts","res://scenes"]: walk(root, found)
	for path in found:
		var resource = load(path)
		if resource == null:
			failures.append(path)
			continue
		if resource is GDScript and not resource.can_instantiate():
			failures.append(path)
	print("PARSE_ALL checked=%d failed=%d %s" % [found.size(), failures.size(), str(failures)])
	quit(1 if not failures.is_empty() else 0)
