# Expose Prepared Craft Inputs

## Why

Hosts that mirror their inventory into an `AutomateStockpile` need the exact
transaction selected by the adapter. Without it, they must interpret the recipe
again when committing their authoritative stores, creating a second crafting
implementation that can drift from the atomic preparation result.

## What Changes

- Include the exact namespaced inputs reserved by `prepare_craft()` in its
  versioned portable job payload.
- Advance the portable craft-job schema version while retaining completion of
  older output-only payloads.
- Keep storage layout, persistence, scheduling, and exactly-once delivery with
  the host.

## Impact

Portable hosts can project a prepared transaction onto their own stores without
re-reading recipe costs. Existing self-scheduled consumers retain their API.
