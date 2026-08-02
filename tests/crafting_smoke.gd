extends SceneTree


func _init() -> void:
	call_deferred("_run")


func _fail(message: String) -> void:
	push_error(message)
	quit(1)


func _run() -> void:
	var stockpile := AutomateStockpile.new({"material/wood": 5.0})
	var shortfall := stockpile.spend("material/wood", 8.0)
	if not is_equal_approx(stockpile.quantity("material/wood"), 0.0) \
			or not is_equal_approx(shortfall, 3.0):
		_fail("Stockpile spend did not clamp and report its shortfall.")
		return

	var recipe := AutomateRecipeDefinition.new()
	recipe.id = &"plank"
	recipe.display_name = "Make Plank"
	recipe.material_costs = {"wood": 2}
	recipe.inventory_outputs = {"plank": 1}
	recipe.days_required = 3
	stockpile.add("material/wood", 2.0)
	var dispatcher := AutomateTickDispatcher.new()
	var adapter := AutomateCraftingAdapter.new()
	adapter.configure({"plank": recipe}, stockpile, dispatcher)
	var started := adapter.craft("plank")
	if not bool(started.get("started", false)) \
			or not is_equal_approx(stockpile.quantity("material/wood"), 0.0):
		_fail("Craft did not consume its inputs at start: %s" % started)
		return
	dispatcher.advance(2)
	if not is_equal_approx(stockpile.quantity("inventory/plank"), 0.0):
		_fail("Craft delivered output before its duration elapsed.")
		return
	dispatcher.advance(1)
	if not is_equal_approx(stockpile.quantity("inventory/plank"), 1.0) \
			or not adapter.active_jobs().is_empty():
		_fail("Craft did not deliver output on completion.")
		return

	var inert := AutomateCraftingAdapter.new()
	if inert.is_available() or not inert.list_recipes().is_empty() \
			or not inert.craft("plank").is_empty():
		_fail("Unconfigured crafting adapter was not inert.")
		return

	print("Crafting smoke test passed.")
	quit(0)
