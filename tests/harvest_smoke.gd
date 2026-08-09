extends SceneTree

## Extraction: one model for a spring, a forest and a seam. The differences
## are data, so what is tested is that the data expresses them.


func _init() -> void:
	call_deferred("_run")


func _fail(message: String) -> void:
	push_error(message)
	quit(1)


func _run() -> void:
	# An unbounded source: capacity zero means a spring nobody empties.
	var spring := {"yields": {"water": 8.0}, "yield_capacity": 0.0,
		"yield_take_units": 1.0}
	var drawn := AutomateYieldRules.extract(spring)
	if not is_equal_approx(float(drawn["returns"]["water"]), 8.0):
		_fail("A draw from a spring should return one unit's worth.")
	if not AutomateYieldRules.can_extract(drawn["state"]):
		_fail("An unbounded source ran dry.")

	# A seam: finite, no refill. Depletion needs no flag.
	var seam := {"yields": {"iron": 5.0}, "yield_capacity": 2.0,
		"yield_take_units": 1.0}
	var first := AutomateYieldRules.extract(seam)
	var second := AutomateYieldRules.extract(first["state"])
	if AutomateYieldRules.can_extract(second["state"]):
		_fail("A seam with capacity 2 and no refill survived two takes.")

	# A container starts empty; a source starts full.
	var basket := {"yields": {"fibre": 1.0}, "yield_capacity": 10.0,
		"yield_starts_full": false}
	if AutomateYieldRules.can_extract(basket):
		_fail("An empty container yielded something.")

	# Regrowth is a step, not a trickle: a forest is not fractionally croppable.
	var forest := {"yields": {"wood": 2.0}, "yield_capacity": 1.0,
		"yield_refill_days": 3.0}
	var cropped: Dictionary = AutomateYieldRules.extract(forest)["state"]
	if AutomateYieldRules.can_extract(
			AutomateYieldRules.refill(cropped, 1.0, 1.0)):
		_fail("A three-day regrowth came back after one.")
	if not AutomateYieldRules.can_extract(
			AutomateYieldRules.refill(cropped, 3.0, 3.0)):
		_fail("A three-day regrowth never came back.")

	# Extraction does not mutate what it was handed - previews are safe.
	var before := {"yields": {"water": 1.0}, "yield_capacity": 4.0}
	AutomateYieldRules.extract(before)
	if before.has("yield_store"):
		_fail("Extract mutated its input; a speculative preview would spend.")

	print("Extraction: springs, seams, containers and regrowth are one model "
		+ "with different data.")
	quit(0)
