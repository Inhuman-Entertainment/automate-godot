extends RefCounted
class_name AutomateBenchRules

## Benching: laying flat ground onto a hillside.
##
## A **bench** is a near-level platform at a chosen elevation. Hillside
## subdivisions are built as a stack of them - the hill is cut into steps, the
## steps carry whatever is built on them, and the risers between them are slopes,
## walls or the backs of yards.
##
## > Author the terrain. Derive the benches. **The fill is the difference.**
##
## **Bench extent is a reading of the landform, not a grid.** A bench runs as far
## as the ground stays inside its step and then it steps. Gentle ground yields a
## wide bench across several blocks; steep ground yields a narrow one. So the
## number of benches on a level is a consequence of its relief rather than an
## authoring decision, and a bench per row of lots - which is what a per-block
## elevation would give - is not a bench at all. It is a staircase, and a
## staircase grades nothing: it reproduces the terrain one lot at a time, which
## is the same failure as the relaxation loop this replaces.
##
## **Two things fall out rather than being imposed.**
##
## 1. Setting a bench at the *mean* of the terrain it covers balances its cut
##    against its fill, which is what a grading contractor is trying to do -
##    move as little material off site as possible.
## 2. That puts the **deepest fill at the bench's downhill lip**, because a
##    level platform over falling ground is thinnest where it meets the terrain
##    and thickest where the terrain has dropped away. The design already says
##    deep fill is why a house is condemned, so benching places the condemned
##    line itself instead of an author aligning the clue with its cause by hand.
##
## Pure rules over plain data: heights are a row-major `Array` of floats and
## cells are integer indices, so there are no engine types and no host
## assumptions.

## Metres of fall between one bench and the next. Roughly what a slope or a
## short retaining wall absorbs; smaller values make more, flatter benches.
const DEFAULT_BENCH_STEP := 1.5

## Where a bench sits within the range of terrain it covers. 1.0 puts it at the
## high point, so the platform is **entirely fill and cuts nothing**.
##
## **Cut destroys the ground beneath, which matters if it is dug up later.** A
## balanced grading job - platform at the mean, cut the high side to fill the
## low - is what an ordinary subdivision does, and it bulldozes away whatever is
## buried. A game whose players excavate cannot recover what grading removed. The fiction agrees: a canyon filled
## with imported material is fill-only construction, which is exactly why the
## original ground survives underneath to be found.
##
## So the default is 1.0, and cut is a thing a level has to opt into.
const DEFAULT_FILL_BIAS := 1.0

## How much flatter the built surface is than the land under it, 0 to 1.
##
## **This is what makes the isopach a gradient instead of a constant.** Benches
## left at their own local heights follow the hill down, so the fill stays the
## same thickness everywhere and the level has nothing to say. Squeezing the
## spread of bench elevations toward their common mean makes the suburb fall
## more gently than the terrain does - which is what filling a drainage
## physically *is* - and the fill thickens downslope as a consequence.
##
## The design's own gradient falls straight out: thin against the foothill,
## deep on the downhill side where the condemned houses are. The clamp back to
## fill-only does the rest, because a bench squeezed below its own high point
## simply sits on it and grades nothing there.
const DEFAULT_GRADE_FLATTEN := 0.5

## Steepest ground that gets built on, as a fall per metre.
##
## **Benching is a property of built ground.** A hillside is not a platform
## waiting to happen - nobody grades a canyon wall into house pads, and a bench
## that spans open ground *and* the hill above it takes the hill's height and
## buries the houses under it. Measured: 9.26 m of fill on a board whose fan
## only rises 7 m, because the wedge walls were being read as buildable.
##
## The threshold is the one the game already records: Los Angeles permits 15%
## on residential and hillside streets, so ground past that is not somewhere a
## street can go, and therefore not somewhere the suburb sits. Unbenched ground
## keeps its terrain height and carries no fill, which is also what makes the
## wash read as land the suburb declined to build on.
const DEFAULT_MAX_GRADE := 0.15

## Tallest step permitted between two adjacent benches, in metres.
##
## A riser is a slope, a wall or the back of a yard, and all three have a
## height past which they stop being any of those and become a cliff the player
## cannot walk up. Capping it is the **grading budget** in its concrete form.
##
## **The cap is satisfied by raising the lower bench, never by lowering the
## higher one**, because lowering means cutting and cutting destroys the
## landscape the game exists to dig up. Raising is also what actually happened
## here: a canyon is brought up to the level of its shoulders with imported
## material. So the constraint deepens the fill on the low side, which is the
## design's own isopach - and it is monotone, so it settles.
const DEFAULT_MAX_RISER := 2.5

## Cells below which a bench is merged into a neighbour. Terrain is never
## perfectly smooth, and without this a single noisy cell straddling a band
## boundary becomes a bench of its own - a one-lot platform with a step all the
## way round it, which is not a thing anybody builds.
const DEFAULT_MIN_BENCH_CELLS := 6


## Solve benches for a rectangle of terrain heights.
##
## `terrain` is row-major, `width * height` long, one height per lot cell.
## Options: `bench_step`, `min_bench_cells`, `fill_bias`, `imported_depth`,
## `grade_flatten`, `max_riser`, `max_grade`, `cell_size`.
##
## Cells steeper than `max_grade` are left unbenched: `bench_of` is -1, the
## elevation is the terrain, and the fill is zero.
##
## Returns:
##   `bench_of`   - bench index per cell
##   `elevation`  - the bench elevation per cell; this is the built ground
##   `fill`       - `max(elevation - terrain, 0)`, the isopach
##   `cut`        - `max(terrain - elevation, 0)`
##   `benches`    - per bench: `{"cells", "elevation", "fill", "cut"}`
static func solve(terrain: Array, width: int, height: int,
		options: Dictionary = {}) -> Dictionary:
	var count := width * height
	if count <= 0 or terrain.size() < count:
		return {"bench_of": [], "elevation": [], "fill": [], "cut": [],
			"benches": []}

	var step := maxf(float(options.get("bench_step", DEFAULT_BENCH_STEP)), 0.01)
	var minimum := maxi(int(options.get(
		"min_bench_cells", DEFAULT_MIN_BENCH_CELLS)), 1)
	var bias := clampf(float(options.get("fill_bias", DEFAULT_FILL_BIAS)),
		0.0, 1.0)
	# Material brought in from elsewhere, on top of what levelling needs. This
	# is the canyon fill: depth the terrain underneath does not account for.
	var imported := maxf(float(options.get("imported_depth", 0.0)), 0.0)
	var flatten := clampf(float(options.get(
		"grade_flatten", DEFAULT_GRADE_FLATTEN)), 0.0, 1.0)
	var max_riser := maxf(float(options.get("max_riser", DEFAULT_MAX_RISER)),
		0.01)
	var max_grade := maxf(float(options.get("max_grade", DEFAULT_MAX_GRADE)),
		0.0001)
	var cell_size := maxf(float(options.get("cell_size", 12.0)), 0.001)

	var lowest := INF
	for i in count:
		lowest = minf(lowest, float(terrain[i]))

	# Band the terrain, then take connected runs of equal band. Banding alone
	# would put two separate hollows at the same height on one bench even with a
	# ridge between them; connectivity is what makes a bench a place.
	var band: Array = []
	band.resize(count)
	for i in count:
		band[i] = int(floorf((float(terrain[i]) - lowest) / step))

	# Steep ground is not built on, so it is not banded with the rest. Marking
	# it before the flood fill also stops a bench leaking up a hillside and
	# taking the hill's elevation with it.
	var buildable: Array = []
	buildable.resize(count)
	for i in count:
		var steepest := 0.0
		for neighbour in _neighbours(i, width, height):
			steepest = maxf(steepest,
				absf(float(terrain[neighbour]) - float(terrain[i])) / cell_size)
		buildable[i] = steepest <= max_grade
		if not buildable[i]:
			band[i] = -1

	var bench_of := _label_connected(band, width, height)
	bench_of = _absorb_small(bench_of, band, terrain, width, height, minimum)
	bench_of = _renumber(bench_of, count)

	# Two elevations per bench and a slider between them: the mean balances cut
	# against fill, the maximum fills everything and cuts nothing.
	var totals: Dictionary = {}
	var sizes: Dictionary = {}
	var peaks: Dictionary = {}
	for i in count:
		if not buildable[i]:
			continue
		var b: int = bench_of[i]
		totals[b] = float(totals.get(b, 0.0)) + float(terrain[i])
		sizes[b] = int(sizes.get(b, 0)) + 1
		peaks[b] = maxf(float(peaks.get(b, -INF)), float(terrain[i]))

	var elevation: Array = []
	var fill: Array = []
	var cut: Array = []
	elevation.resize(count)
	fill.resize(count)
	cut.resize(count)
	# Keyed by label, not indexed by it. Wild ground forms components of its
	# own, so labels outrun the number of actual benches and an array indexed
	# by label walks off the end.
	var benches: Dictionary = {}
	# The natural elevation of each bench, before the suburb is flattened onto
	# it: somewhere between balancing its own earthwork and cutting nothing.
	var natural: Dictionary = {}
	var board_mean := 0.0
	# Buildable cells only - wild ground is not part of the suburb's mean.
	var built := 0
	for b in sizes:
		natural[b] = lerpf(float(totals[b]) / float(sizes[b]),
			float(peaks[b]), bias)
		board_mean += float(natural[b]) * float(sizes[b])
		built += int(sizes[b])
	board_mean /= float(maxi(built, 1))

	for b in sizes:
		# Squeeze toward the board's mean so the built surface falls more
		# gently than the land, then refuse to go below the terrain: a bench
		# pushed down onto its own high point grades nothing rather than
		# cutting into ground the player is meant to dig up.
		var graded := board_mean + (float(natural[b]) - board_mean) * (1.0 - flatten)
		benches[b] = {
			"cells": int(sizes[b]),
			"elevation": maxf(graded, float(peaks[b])) + imported,
			"fill": 0.0, "cut": 0.0,
		}
	_cap_risers(benches, bench_of, width, height, max_riser)

	# Compact the labels that survived onto 0..n-1 so callers get a list.
	var order: Array = benches.keys()
	order.sort()
	var compact: Dictionary = {}
	var bench_list: Array = []
	for label in order:
		compact[label] = bench_list.size()
		bench_list.append(benches[label])

	for i in count:
		if not buildable[i]:
			# Wild ground: it keeps the land it has and carries no backfill.
			elevation[i] = float(terrain[i])
			fill[i] = 0.0
			cut[i] = 0.0
			bench_of[i] = -1
			continue
		var entry: Dictionary = benches[bench_of[i]]
		var e: float = float(entry["elevation"])
		elevation[i] = e
		fill[i] = maxf(e - float(terrain[i]), 0.0)
		cut[i] = maxf(float(terrain[i]) - e, 0.0)
		entry["fill"] += float(fill[i])
		entry["cut"] += float(cut[i])
		bench_of[i] = int(compact[bench_of[i]])

	return {"bench_of": bench_of, "elevation": elevation, "fill": fill,
		"cut": cut, "benches": bench_list}


## Raise low benches until no neighbouring pair steps by more than `max_riser`.
##
## Raising only, so the pass is monotone and terminates, and so it can never
## introduce a cut. A bench raised here is a bench carrying more fill, which is
## the correct reading: the step had to go somewhere and the low side is where
## material gets added.
static func _cap_risers(benches: Dictionary, bench_of: Array, width: int,
		height: int, max_riser: float) -> void:
	var pairs: Dictionary = {}
	for i in width * height:
		for neighbour in _neighbours(i, width, height):
			var a: int = bench_of[i]
			var b: int = bench_of[neighbour]
			# Wild ground has no elevation to agree with; a bench steps against
			# the hillside as steeply as the hillside does.
			if a != b and benches.has(a) and benches.has(b):
				pairs[Vector2i(mini(a, b), maxi(a, b))] = true

	for _pass in benches.size() + 1:
		var moved := false
		for pair in pairs:
			var low: Dictionary = benches[(pair as Vector2i).x]
			var high: Dictionary = benches[(pair as Vector2i).y]
			if float(low["elevation"]) > float(high["elevation"]):
				var swap := low
				low = high
				high = swap
			var gap: float = float(high["elevation"]) - float(low["elevation"])
			if gap > max_riser:
				low["elevation"] = float(high["elevation"]) - max_riser
				moved = true
		if not moved:
			return


## Total cut and fill in cubic metres, given the area one cell covers.
##
## A level that moves its own material has these roughly equal. One that does
## not is importing a mountain or exporting one, and should have to say so.
static func earthwork(solved: Dictionary, cell_area: float) -> Dictionary:
	var fill := 0.0
	var cut := 0.0
	for value in (solved.get("fill", []) as Array):
		fill += float(value)
	for value in (solved.get("cut", []) as Array):
		cut += float(value)
	return {
		"fill_volume": fill * cell_area,
		"cut_volume": cut * cell_area,
		"balance": (fill - cut) * cell_area,
	}


## The cells carrying the deepest fill, deepest first - a level marking its own
## dig sites, and the honest place to put the houses that are failing.
static func deepest_fill(solved: Dictionary, how_many: int) -> Array:
	var fill: Array = solved.get("fill", [])
	var order: Array = []
	for i in fill.size():
		if float(fill[i]) > 0.0:
			order.append(i)
	order.sort_custom(func(a, b): return float(fill[a]) > float(fill[b]))
	return order.slice(0, maxi(how_many, 0))


## Flood fill equal-band cells into connected components, 4-connected.
static func _label_connected(band: Array, width: int, height: int) -> Array:
	var count := width * height
	var labels: Array = []
	labels.resize(count)
	labels.fill(-1)
	var next_label := 0
	for start in count:
		if labels[start] != -1:
			continue
		var value: int = band[start]
		var queue: Array = [start]
		labels[start] = next_label
		while not queue.is_empty():
			var index: int = queue.pop_back()
			for neighbour in _neighbours(index, width, height):
				if labels[neighbour] == -1 and int(band[neighbour]) == value:
					labels[neighbour] = next_label
					queue.append(neighbour)
		next_label += 1
	return labels


## Merge undersized benches into whichever neighbour is closest in height.
##
## Closest in height rather than largest: absorbing a sliver into the bench it
## least disagrees with keeps the step it eventually has to make small, and a
## sliver is usually a boundary artefact of the banding rather than a place.
static func _absorb_small(labels: Array, band: Array, terrain: Array,
		width: int, height: int, minimum: int) -> Array:
	var result: Array = labels.duplicate()
	var count := width * height
	# One merge per pass, and as many passes as there could be benches. It was
	# eight, which quietly left every sliver past the eighth in place - the
	# minimum size looked enforced and was not.
	for _pass in count:
		var sizes: Dictionary = {}
		var means: Dictionary = {}
		for i in count:
			var l: int = result[i]
			sizes[l] = int(sizes.get(l, 0)) + 1
			means[l] = float(means.get(l, 0.0)) + float(terrain[i])
		for l in means:
			means[l] = float(means[l]) / float(sizes[l])

		var small: Array = []
		for l in sizes:
			if int(sizes[l]) < minimum:
				small.append(l)
		if small.is_empty():
			return result
		# Smallest first, so a sliver does not absorb another sliver.
		small.sort_custom(func(a, b): return int(sizes[a]) < int(sizes[b]))

		var merged := false
		for label in small:
			var best := -1
			var best_gap := INF
			for i in count:
				if int(result[i]) != int(label):
					continue
				for neighbour in _neighbours(i, width, height):
					var other: int = result[neighbour]
					if other == int(label):
						continue
					var gap: float = absf(
						float(means[other]) - float(means[label]))
					if gap < best_gap:
						best_gap = gap
						best = other
			if best == -1:
				continue
			for i in count:
				if int(result[i]) == int(label):
					result[i] = best
			merged = true
			break
		if not merged:
			return result
	return result


## Compact labels to 0..n-1 so they index an array.
static func _renumber(labels: Array, count: int) -> Array:
	var mapping: Dictionary = {}
	var result: Array = []
	result.resize(count)
	for i in count:
		var l: int = labels[i]
		if not mapping.has(l):
			mapping[l] = mapping.size()
		result[i] = int(mapping[l])
	return result


static func _neighbours(index: int, width: int, height: int) -> Array:
	var x := index % width
	var y := index / width
	var out: Array = []
	if x > 0:
		out.append(index - 1)
	if x < width - 1:
		out.append(index + 1)
	if y > 0:
		out.append(index - width)
	if y < height - 1:
		out.append(index + width)
	return out
