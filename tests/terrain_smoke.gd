extends SceneTree

## Benching: the properties a host relies on, not the numbers it happens to
## produce. A terrain generator's exact output is nobody's contract; that a
## bench is level and that fill never goes negative are.


func _init() -> void:
	call_deferred("_run")


func _fail(message: String) -> void:
	push_error(message)
	quit(1)


func _run() -> void:
	# A hillside falling steadily across eight by eight lots.
	var width := 8
	var height := 8
	var terrain: Array = []
	for row in height:
		for column in width:
			terrain.append(float(row) * 0.9 + float(column) * 0.2)

	var solved := AutomateBenchRules.solve(terrain, width, height, {
		"bench_step": 1.5, "min_bench_cells": 4, "cell_size": 12.0,
	})
	var benches: Array = solved["benches"]
	if benches.is_empty():
		_fail("Sloping ground produced no benches at all.")

	# Fill is an isopach: a thickness, never negative.
	for value in (solved["fill"] as Array):
		if float(value) < 0.0:
			_fail("Fill of %.2f m: fill is a depth and cannot be negative."
				% float(value))

	# Fill-only by default, because cut destroys whatever is buried.
	for value in (solved["cut"] as Array):
		if float(value) > 0.001:
			_fail("Cut of %.2f m with the default bias; benching should add "
				% float(value) + "material rather than remove it.")

	# Ground is terrain plus fill, and never below the terrain.
	var elevation: Array = solved["elevation"]
	for index in terrain.size():
		if float(elevation[index]) < float(terrain[index]) - 0.001:
			_fail("Built ground sits below the terrain at %d." % index)

	# A bench is level: every cell of one shares its elevation.
	var by_bench: Dictionary = {}
	for index in terrain.size():
		var bench: int = (solved["bench_of"] as Array)[index]
		if bench < 0:
			continue
		if by_bench.has(bench) \
				and not is_equal_approx(float(by_bench[bench]),
					float(elevation[index])):
			_fail("Bench %d is not level." % bench)
		by_bench[bench] = elevation[index]

	# Earthwork totals in cubic metres, for a host that costs the work.
	var earthwork := AutomateBenchRules.earthwork(solved, 144.0)
	if float(earthwork["fill_volume"]) <= 0.0:
		_fail("Benching a slope moved no material.")

	# Steep ground is not built on, so it is not benched.
	var cliff: Array = []
	for row in height:
		for column in width:
			cliff.append(float(column) * 6.0)
	var steep := AutomateBenchRules.solve(cliff, width, height, {
		"cell_size": 12.0, "max_grade": 0.15,
	})
	for value in (steep["fill"] as Array):
		if float(value) > 0.001:
			_fail("A 50%% grade was benched; ground past max_grade is not "
				+ "built on.")

	print("Benching: platforms are level, fill is a depth, and steep ground "
		+ "is left alone.")
	quit(0)
