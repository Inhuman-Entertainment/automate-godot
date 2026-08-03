# Crafting Integration Delta

## MODIFIED Requirements

### Requirement: Hosts may own craft scheduling

The crafting adapter SHALL atomically consume affordable recipe inputs and
return a versioned portable job payload, including the exact namespaced inputs
reserved by that transaction, without adding the payload to its private
scheduler.

#### Scenario: A host prepares a craft

- **WHEN** a configured host prepares an affordable recipe
- **THEN** inputs are consumed atomically
- **AND** the returned payload identifies the recipe, remaining intervals,
  exact namespaced inputs, and namespaced outputs
- **AND** the adapter's private active-job collection is unchanged

#### Scenario: A host completes an older prepared craft

- **WHEN** the host completes a payload created before inputs were recorded
- **THEN** the payload's outputs are still credited to the configured stockpile
