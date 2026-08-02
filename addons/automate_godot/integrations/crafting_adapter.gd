extends RefCounted
class_name AutomateCraftingAdapter

const SELECTED_ADDON := {
	"name": "Godot-Systems",
	"repository": "https://github.com/noufbmdev/Godot-Systems",
	"license": "MIT",
	"role": "Architectural baseline for modular inventory, crafting, and time systems."
}

var _recipes: Dictionary = {}
var _stockpile: AutomateStockpile
var _dispatcher: AutomateTickDispatcher
var _jobs: Array[Dictionary] = []


func get_selected_addon() -> Dictionary:
	return SELECTED_ADDON.duplicate(true)


func configure(recipes: Dictionary, stockpile: AutomateStockpile,
		dispatcher: AutomateTickDispatcher) -> void:
	if _dispatcher != null:
		_dispatcher.unsubscribe("crafting_adapter")
	_recipes = recipes.duplicate()
	_stockpile = stockpile
	_dispatcher = dispatcher
	if _dispatcher != null and _stockpile != null:
		_dispatcher.subscribe("crafting_adapter", _on_interval_elapsed)


func is_available() -> bool:
	return _stockpile != null and _dispatcher != null


func list_recipes() -> Dictionary:
	return _recipes.duplicate() if is_available() else {}


func affordability(recipe_id: Variant) -> Dictionary:
	var recipe := _recipe(recipe_id)
	if not is_available() or recipe == null:
		return {"available": false, "shortfalls": {}}
	var missing := _stockpile.shortfalls(recipe.stockpile_inputs())
	return {"available": missing.is_empty(), "shortfalls": missing}


func craft(recipe_id: Variant) -> Dictionary:
	var recipe := _recipe(recipe_id)
	if not is_available() or recipe == null:
		return {}
	var missing := _stockpile.spend_all(recipe.stockpile_inputs())
	if not missing.is_empty():
		return {"started": false, "shortfalls": missing}
	var job := {
		"recipe_id": String(recipe.id),
		"remaining_intervals": maxi(recipe.days_required, 0),
		"outputs": recipe.stockpile_outputs(),
	}
	if int(job["remaining_intervals"]) == 0:
		_deliver(job)
	else:
		_jobs.append(job)
	return {"started": true, "job": job.duplicate(true)}


func active_jobs() -> Array[Dictionary]:
	return _jobs.duplicate(true)


func _recipe(recipe_id: Variant) -> AutomateRecipeDefinition:
	return _recipes.get(str(recipe_id)) as AutomateRecipeDefinition


func _on_interval_elapsed(_interval_index: int) -> void:
	for index in range(_jobs.size() - 1, -1, -1):
		_jobs[index]["remaining_intervals"] = \
			int(_jobs[index]["remaining_intervals"]) - 1
		if int(_jobs[index]["remaining_intervals"]) <= 0:
			_deliver(_jobs[index])
			_jobs.remove_at(index)


func _deliver(job: Dictionary) -> void:
	for resource_id in job.get("outputs", {}):
		_stockpile.add(resource_id, float(job["outputs"][resource_id]))
