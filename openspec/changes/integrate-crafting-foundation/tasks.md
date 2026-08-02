## Tasks
- [x] Add a stockpile store (resource -> qty plus counts) with zero-clamped spend and shortfall reporting.
- [x] Define the recipe contract: `recipe_id`, display name, `inputs`, `outputs`, and duration in intervals.
      **Adopt burb-sweeper's shipped portable core as the reference**
      (2026-07-30 partition decision): `scripts/crafting/
      {recipe_definition.gd,recipe_registry.gd}` there is
      deliberately game-type-free (enforced by its
      recipe_registry_smoke isolation guard) and already carries the
      proven shape - `inventory_costs` vs `material_costs` split,
      `acquisition` category (inventory|construct|grow), days-based
      duration to map onto dispatcher intervals. Migrate that core
      here rather than designing a second contract; burb-sweeper then
      consumes the addon.
- [x] Grow `crafting_adapter.gd` into the working seam: `is_available()`, `list_recipes()`, affordability checks, and `craft()` against a stockpile.
- [x] Keep the adapter inert (empty results, no errors) when no crafting system is installed.
- [x] Drive craft completion from dispatcher intervals: consume inputs at start, deliver outputs when the duration elapses.
- [x] Evaluate `Godot-Systems` modules for direct reuse vs. reimplementation and record the outcome per module.
- [x] Add headless tests for stockpile clamping, timed craft completion, and inert-when-missing behavior.
- [x] Document the crafting contract and adapter expectations in the README.
