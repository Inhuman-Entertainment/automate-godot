extends RefCounted
class_name AutomateWorkforcePool

## Portable capacity ledger for jobs that reserve a host-defined workforce.
## The host decides what one unit represents and which people can contribute.

const SNAPSHOT_VERSION := 1

var _capacity: int = 0
var _reservations: Dictionary = {}


func _init(initial_capacity: int = 0, initial_reservations: Dictionary = {}) -> void:
	_capacity = maxi(initial_capacity, 0)
	for reservation_id in initial_reservations:
		var amount := maxi(int(initial_reservations[reservation_id]), 0)
		if amount > 0:
			_reservations[str(reservation_id)] = amount


func set_capacity(value: int) -> void:
	_capacity = maxi(value, 0)


func capacity() -> int:
	return _capacity


func reserved() -> int:
	var total := 0
	for amount in _reservations.values():
		total += int(amount)
	return total


func available() -> int:
	return maxi(_capacity - reserved(), 0)


func reservation(reservation_id: Variant) -> int:
	return int(_reservations.get(str(reservation_id), 0))


func can_reserve(amount: int) -> bool:
	return maxi(amount, 0) <= available()


## Atomically create or resize a named reservation. Repeating the same call is
## idempotent, which lets hosts rebuild the ledger from persisted active jobs.
func reserve(reservation_id: Variant, amount: int) -> Dictionary:
	var key := str(reservation_id)
	var requested := maxi(amount, 0)
	if key.is_empty():
		return {"reserved": false, "shortfall": requested}
	var existing := reservation(key)
	var capacity_without_existing := maxi(_capacity - (reserved() - existing), 0)
	if requested > capacity_without_existing:
		return {
			"reserved": false,
			"shortfall": requested - capacity_without_existing,
			"available": capacity_without_existing,
		}
	if requested == 0:
		_reservations.erase(key)
	else:
		_reservations[key] = requested
	return {"reserved": true, "amount": requested, "available": available()}


func release(reservation_id: Variant) -> int:
	var key := str(reservation_id)
	var released := reservation(key)
	_reservations.erase(key)
	return released


func reservations() -> Dictionary:
	return _reservations.duplicate(true)


func snapshot() -> Dictionary:
	return {
		"workforce_snapshot_version": SNAPSHOT_VERSION,
		"capacity": _capacity,
		"reservations": reservations(),
	}
