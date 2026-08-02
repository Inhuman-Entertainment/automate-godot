# Add Host-Scheduled Crafting

## Why

Long-lived games already own workforce, queues, save migrations, and calendars.
Forcing them through the adapter's private job array creates two scheduling
authorities and makes portable crafting unusable in established simulations.

## What Changes

- Split atomic craft preparation and output delivery from scheduling.
- Return a versioned, persistence-safe job dictionary from preparation.
- Keep the existing tick-driven `craft()` API as a compatible convenience.
- Leave exactly-once completion, workforce, queues, and saves with the host.

## Impact

Consumers can share recipe and stockpile behavior without surrendering their
simulation lifecycle. Existing self-scheduled consumers retain their API.
