class_name AutomateRecipeRegistry
extends RefCounted


static func definitions(directory: String) -> Dictionary:
	var found: Dictionary = {}
	var dir := DirAccess.open(directory)
	if dir == null:
		return found
	dir.list_dir_begin()
	var entry := dir.get_next()
	while not entry.is_empty():
		if not dir.current_is_dir() \
				and (entry.ends_with(".tres") or entry.ends_with(".res")):
			var recipe := load("%s/%s" % [directory, entry]) \
				as AutomateRecipeDefinition
			if recipe != null and not String(recipe.id).is_empty():
				found[String(recipe.id)] = recipe
		entry = dir.get_next()
	dir.list_dir_end()
	return found


static func load_catalog(directory: String) -> Dictionary:
	var catalog: Dictionary = {}
	var loaded := definitions(directory)
	for recipe_id in loaded:
		catalog[recipe_id] = loaded[recipe_id].to_dictionary()
	return catalog
