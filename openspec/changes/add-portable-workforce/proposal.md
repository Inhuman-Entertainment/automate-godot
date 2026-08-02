# Add Portable Workforce Capacity

## Why

Crafting and other scheduled automation compete for limited workforce, but
capacity accounting is reusable infrastructure. Keeping it in each host game
duplicates reservation bugs and makes cross-project scheduling inconsistent.

## What Changes

- Add a portable workforce capacity and named-reservation ledger.
- Make reservation and resizing atomic and idempotent.
- Provide a versioned persistence-safe snapshot.
- Keep population, worker identity, eligibility, job semantics, and UI in the
  host game.

## Impact

Hosts can share reliable workforce accounting while retaining their own game
doctrine and simulation specifics.
