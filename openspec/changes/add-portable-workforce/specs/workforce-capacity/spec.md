# Workforce Capacity

## ADDED Requirements

### Requirement: Hosts can reserve portable workforce capacity

The addon SHALL expose a host-configured workforce pool with atomic named
reservations, releases, and available-capacity reporting.

#### Scenario: Capacity is available

- **WHEN** a host reserves no more than the currently available capacity
- **THEN** the named reservation is recorded
- **AND** available capacity decreases by the reserved amount

#### Scenario: Capacity is unavailable

- **WHEN** a host requests more than the available capacity
- **THEN** the request reports its shortfall
- **AND** no reservation state changes

#### Scenario: A job completes or is cancelled

- **WHEN** the host releases a named reservation
- **THEN** the reservation is removed
- **AND** its capacity becomes available

### Requirement: Workforce state is host-portable

The pool SHALL expose a versioned dictionary snapshot that contains capacity
and named reservations without host-specific population or worker data.

#### Scenario: A host persists workforce accounting

- **WHEN** the host requests a workforce snapshot
- **THEN** the result contains a schema version, capacity, and reservations
- **AND** it contains no assumptions about worker identity, eligibility,
  calendar policy, UI, or game-specific job types
