class_name AutomateStockpile
extends RefCounted

var _quantities: Dictionary = {}


func _init(initial: Dictionary = {}) -> void:
	for resource_id in initial:
		set_quantity(resource_id, float(initial[resource_id]))


func quantity(resource_id: Variant) -> float:
	return float(_quantities.get(str(resource_id), 0.0))


func set_quantity(resource_id: Variant, amount: float) -> void:
	_quantities[str(resource_id)] = maxf(amount, 0.0)


func add(resource_id: Variant, amount: float) -> float:
	set_quantity(resource_id, quantity(resource_id) + maxf(amount, 0.0))
	return quantity(resource_id)


func shortfalls(costs: Dictionary) -> Dictionary:
	var missing: Dictionary = {}
	for resource_id in costs:
		var gap := maxf(float(costs[resource_id]) - quantity(resource_id), 0.0)
		if gap > 0.0:
			missing[str(resource_id)] = gap
	return missing


func spend(resource_id: Variant, amount: float) -> float:
	var requested := maxf(amount, 0.0)
	var available := quantity(resource_id)
	set_quantity(resource_id, available - requested)
	return maxf(requested - available, 0.0)


func spend_all(costs: Dictionary) -> Dictionary:
	var missing := shortfalls(costs)
	if not missing.is_empty():
		return missing
	for resource_id in costs:
		spend(resource_id, float(costs[resource_id]))
	return {}


func snapshot() -> Dictionary:
	return _quantities.duplicate(true)
