# ADR-0004: Store the balance for every block in which it changed

- **Status:** Accepted
- **Date:** 2026-12-19

## Context

The API must return the balance of an address at block `N`
([ADR-0001](0001-index-erc20-transfers-for-configured-tokens.md)). A balance is the
sum of incoming transfers minus the sum of outgoing ones, up to and including `N`.

Two earlier decisions affect how balances can be stored:

- a reorg deletes the newest blocks
  ([ADR-0003](0003-resolve-reorgs-by-walking-back-parent-hashes.md));
- live stores transfers of a new token before its history is complete
  ([ADR-0002](0002-track-live-and-backfill-progress-separately.md)), so a balance
  calculated at that moment would be wrong.

## Options considered

1. **Sum transfers on every request.** Nothing extra to store, but slow for
   addresses with millions of transfers.
2. **Store only the current balance.** Fast, but cannot answer for block `N`, and a
   reorg requires reversing individual transfers.
3. **Store the balance after every block in which it changed.** Fast to read and
   simple to roll back, at the cost of more storage.

## Decision

Use option 3. Balances of a token are calculated only after its backfill has
finished.

A row holds the token, the address, the block number and the balance after that
block. The balance at block `N` is the row with the greatest block number not
exceeding `N`. If there is no such row, the balance is zero.

### Building balances for a new token

The token gets an additional state: `backfilling` → `building_balances` → `live`.

1. After backfill, calculate balances up to a finalized block `F` in the
   background. Transfers up to `F` can no longer change.
2. Between two live batches, the live process calculates the remaining balances
   from `F + 1` to the live position and sets the state to `live`, in one
   transaction.
3. From then on, live writes transfers and balances in the same transaction.

### Calculation rules

- The zero address is skipped: it is the source of mints and the target of burns,
  not a real holder.
- All transfers of an address within one block produce one row with the net result.
- A transfer from an address to itself does not change its balance.
- A negative balance means that the start block is wrong or that the token does not
  emit `Transfer` for every change. The token is marked as failed, and the other
  tokens continue.

## Consequences

- On a reorg, rows above the common ancestor are deleted, and the previous row
  becomes the current balance again. Nothing has to be recalculated.
- Balance requests fail with `FAILED_PRECONDITION` until the token is `live`.
- Each transfer adds up to two balance rows, so storage grows noticeably.
- Balances can be rebuilt from transfers at any time.
