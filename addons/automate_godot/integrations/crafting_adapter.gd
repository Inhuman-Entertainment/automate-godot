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
	return _stockpile != null


func is_self_scheduled() -> bool:
	return is_available() and _dispatcher != null


func list_recipes() -> Dictionary:
	return _recipes.duplicate() if is_available() else {}


func affordability(recipe_id: Variant) -> Dictionary:
	var recipe := _recipe(recipe_id)
	if not is_available() or recipe == null:
		return {"available": false, "shortfalls": {}}
	var missing := _stockpile.shortfalls(recipe.stockpile_inputs())
	return {"available": missing.is_empty(), "shortfalls": missing}


func craft(recipe_id: Variant) -> Dictionary:
	if not is_self_scheduled():
		return {}
	var prepared := prepare_craft(recipe_id)
	if not bool(prepared.get("started", false)):
		return prepared
	var job: Dictionary = prepared["job"]
	if int(job["remaining_intervals"]) == 0:
		complete_craft(job)
	else:
		_jobs.append(job)
	return prepared


## Atomically reserve a recipe's inputs and return a portable job payload.
## The host may persist and schedule this payload in its own job/workforce
## system, then call complete_craft() exactly once. No private scheduler state
## is changed here.
func prepare_craft(recipe_id: Variant) -> Dictionary:
	var recipe := _recipe(recipe_id)
	if not is_available() or recipe == null:
		return {}
	var reserved_inputs := recipe.stockpile_inputs()
	var missing := _stockpile.spend_all(reserved_inputs)
	if not missing.is_empty():
		return {"started": false, "shortfalls": missing}
	var job := {
		"craft_job_version": 2,
		"recipe_id": String(recipe.id),
		"remaining_intervals": maxi(recipe.days_required, 0),
		"inputs": reserved_inputs,
		"outputs": recipe.stockpile_outputs(),
	}
	return {"started": true, "job": job}


## Deliver a prepared job's outputs. Scheduling and exactly-once persistence
## belong to the caller when it uses prepare_craft() directly.
func complete_craft(job: Dictionary) -> Dictionary:
	if _stockpile == null:
		return {}
	var delivered: Dictionary = job.get("outputs", {}).duplicate(true)
	for resource_id in delivered:
		_stockpile.add(resource_id, float(delivered[resource_id]))
	return delivered


func active_jobs() -> Array[Dictionary]:
	return _jobs.duplicate(true)


func _recipe(recipe_id: Variant) -> AutomateRecipeDefinition:
	return _recipes.get(str(recipe_id)) as AutomateRecipeDefinition


func _on_interval_elapsed(_interval_index: int) -> void:
	for index in range(_jobs.size() - 1, -1, -1):
		_jobs[index]["remaining_intervals"] = \
			int(_jobs[index]["remaining_intervals"]) - 1
		if int(_jobs[index]["remaining_intervals"]) <= 0:
			complete_craft(_jobs[index])
			_jobs.remove_at(index)
