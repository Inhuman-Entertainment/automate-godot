# Crafting Integration Delta

## ADDED Requirements

### Requirement: Hosts may own craft scheduling

The crafting adapter SHALL atomically consume affordable recipe inputs and
return a versioned portable job payload without adding that payload to its
private scheduler.

#### Scenario: A host prepares a craft

- **WHEN** a configured host prepares an affordable recipe
- **THEN** inputs are consumed atomically
- **AND** the returned payload identifies the recipe, remaining intervals, and
  namespaced outputs
- **AND** the adapter's private active-job collection is unchanged

#### Scenario: A host completes a prepared craft

- **WHEN** the host completes a prepared payload
- **THEN** the payload's outputs are credited to the configured stockpile
- **AND** workforce, persistence, queuing, and exactly-once delivery remain host
  responsibilities

### Requirement: Self-scheduled crafting remains compatible

The existing tick-driven craft API SHALL use the same preparation and
completion primitives while retaining its observable behavior.

#### Scenario: A self-scheduled craft completes

- **WHEN** an adapter configured with a dispatcher starts a craft
- **THEN** it prepares the craft through the shared transaction primitive
- **AND** it delivers the prepared outputs after the declared intervals
