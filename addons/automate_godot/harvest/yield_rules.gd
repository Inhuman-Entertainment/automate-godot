extends RefCounted
class_name AutomateYieldRules

## Extraction: taking a resource out of a thing that holds one.
##
## **One mechanic, five shapes.** A pond, a forest, a mycelium basket, a
## producing garden and an iron seam were four different code paths and a pair
## of constants before this. They differ only in where the store comes from
## and how it comes back:
##
## | Thing   | yields          | capacity | refill        | take |
## | ------- | --------------- | -------- | ------------- | ---- |
## | pond    | `{water: 8}`    | 0 = ∞    | -             | 1    |
## | forest  | `{wood: 2}`     | 1        | every 3 days  | all  |
## | basket  | `{fibre: 1}`    | 10       | deposits      | all  |
## | garden  | `{food: 1}`     | 10       | 0.5 / day     | all  |
## | seam    | `{iron: 5}`     | 20       | never         | 1    |
##
## Depletion needs no flag: a finite capacity with no refill *is* a seam that
## runs out.
##
## **The store counts units, not resources.** `yields` says what one unit
## produces, which is what lets a single extraction return several resources -
## the shape `resource_returns` already uses for demolition.
##
## Pure rules over plain data: no engine types and no node access. The caller
## owns where the store lives and where the resources go.

## An unbounded store - a pond fed from below, which no watering can empties.
const UNBOUNDED := 0.0


## Units available right now. Unbounded sources always have enough.
##
## An untouched thing has no store yet, and what that means depends on what it
## is: a **source** holds what it holds - a forest is croppable the day it
## finishes, a seam has ore in it - while a **container** starts empty and
## fills from elsewhere. `yield_starts_full` is that distinction, and it is the
## only place the two differ.
static func available_units(state: Dictionary) -> float:
	var capacity := float(state.get("yield_capacity", UNBOUNDED))
	if capacity <= 0.0:
		return INF
	if state.has("yield_store"):
		return maxf(float(state["yield_store"]), 0.0)
	return capacity if bool(state.get("yield_starts_full", true)) else 0.0


## Units one extraction takes. Zero means "everything stored", which is what
## emptying a basket is; a positive value is a bucket, a barrow, one swing.
static func take_size(state: Dictionary) -> float:
	var take := float(state.get("yield_take_units", 0.0))
	if take > 0.0:
		return take
	return available_units(state)


## Whether there is anything to take. Distinct from *may* the actor take it -
## reach, tools and permissions are the caller's business.
static func can_extract(state: Dictionary) -> bool:
	if (state.get("yields", {}) as Dictionary).is_empty():
		return false
	return minf(take_size(state), available_units(state)) > 0.0


## Take from the store and report what came out.
##
## Returns `{"units": float, "returns": Dictionary, "state": Dictionary}` - the
## caller writes `state` back and banks `returns`. Nothing here mutates the
## input, so the same call is safe to run speculatively for a preview.
static func extract(state: Dictionary) -> Dictionary:
	var next := state.duplicate(true)
	var units := minf(take_size(state), available_units(state))
	if units <= 0.0 or (state.get("yields", {}) as Dictionary).is_empty():
		return {"units": 0.0, "returns": {}, "state": next}
	if float(state.get("yield_capacity", UNBOUNDED)) > 0.0:
		next["yield_store"] = maxf(available_units(state) - units, 0.0)
		# A store emptied now is a store that regrows from now, not from
		# whenever it was last full.
		next["yield_emptied_on_day"] = float(state.get("day", 0.0))
	var returns: Dictionary = {}
	for resource in (state.get("yields", {}) as Dictionary):
		returns[resource] = float(state["yields"][resource]) * units
	return {"units": units, "returns": returns, "state": next}


## Refill, as a `delta_days`-scaled flow.
##
## **This is why the unification is worth doing.** Before it, four things came
## back four ways - a ready-day compared against the calendar, a stock
## accumulated elsewhere, deposits handled somewhere else again - none of them
## in the resolver, none visible to the harness, none portable. Doctrine rule 1
## says a continuous replenishment is a flow; this is that flow, and it is the
## only one.
##
## Two refill rules, and a thing may declare either or neither:
##
## - `yield_refill_per_day` trickles units back continuously.
## - `yield_refill_days` resets the store to full once that many days have
##   passed since it was emptied - regrowth, which is a step rather than a
##   trickle because a forest is not fractionally harvestable.
static func refill(state: Dictionary, delta_days: float, day: float) -> Dictionary:
	var next := state.duplicate(true)
	var capacity := float(state.get("yield_capacity", UNBOUNDED))
	if capacity <= 0.0:
		return next
	var store := available_units(state)
	if store >= capacity:
		return next

	var per_day := float(state.get("yield_refill_per_day", 0.0))
	if per_day > 0.0:
		store = minf(store + per_day * maxf(delta_days, 0.0), capacity)

	var reset_days := float(state.get("yield_refill_days", 0.0))
	if reset_days > 0.0:
		var emptied := float(state.get("yield_emptied_on_day", 0.0))
		if day - emptied >= reset_days:
			store = capacity

	next["yield_store"] = store
	return next


## Everything a caller needs to describe the thing to a player, without the
## caller knowing which of the five shapes it is.
static func summary(state: Dictionary) -> Dictionary:
	var units := minf(take_size(state), available_units(state))
	var returns: Dictionary = {}
	for resource in (state.get("yields", {}) as Dictionary):
		returns[resource] = float(state["yields"][resource]) * units
	return {
		"units": units,
		"returns": returns,
		"unbounded": float(state.get("yield_capacity", UNBOUNDED)) <= 0.0,
	}
