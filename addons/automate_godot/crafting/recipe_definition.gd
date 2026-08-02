class_name AutomateRecipeDefinition
extends Resource

## Portable recipe contract. Hosts decide what an interval means and how
## inventory/material namespaces map onto their own persistence model.

@export var id: StringName
@export var display_name: String = ""
@export_enum("inventory", "construct", "grow") var acquisition: String = "inventory"
@export var inventory_costs: Dictionary = {}
@export var material_costs: Dictionary = {}
@export var inventory_outputs: Dictionary = {}
@export var days_required: int = 1
@export var people_required: int = 0


func to_dictionary() -> Dictionary:
	return {
		"acquisition": acquisition,
		"display_name": display_name,
		"inventory_costs": inventory_costs.duplicate(true),
		"material_costs": material_costs.duplicate(true),
		"inventory_outputs": inventory_outputs.duplicate(true),
		"days_required": days_required,
		"people_required": people_required,
	}


func stockpile_inputs() -> Dictionary:
	return _namespaced(inventory_costs, "inventory/").merged(
		_namespaced(material_costs, "material/"), true)


func stockpile_outputs() -> Dictionary:
	return _namespaced(inventory_outputs, "inventory/")


func _namespaced(values: Dictionary, prefix: String) -> Dictionary:
	var result: Dictionary = {}
	for key in values:
		result[prefix + str(key)] = maxf(float(values[key]), 0.0)
	return result
