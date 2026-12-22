# ADR-0007: PostgreSQL schema

- **Status:** Accepted
- **Date:** 2026-12-22

## Context

Earlier decisions define what must be stored: transfers, balances per changed
block, recent block hashes, and the progress of live and backfill. `transfers` and
`balances` can grow to many millions of rows, so the size of rows and indexes
matters.

## Decision

| Table | Contents | Primary key |
|---|---|---|
| `tokens` | configured tokens, their state and backfill progress | `id` |
| `transfers` | ERC-20 transfers | `(block_number, log_index)` |
| `balances` | balance after each block in which it changed | `(token_id, address, block_number)` |
| `blocks` | hashes of recent blocks | `number` |
| `indexer_state` | shared live position, finalized block, version; one row | `id` |

The migrations in [`migrations/`](../../migrations) are the source of truth for
columns and types.

- **Addresses and hashes are `BYTEA`.** An address takes 20 bytes instead of 42 as
  text. `CHECK` constraints on the length reject values stored as hex text.
- **Amounts are `NUMERIC(78,0)`,** which holds any `uint256`.
- **Tokens are referenced by a 4-byte `id`** instead of a 20-byte address.
- **`transfers` stores `block_hash`** and has no foreign key to `blocks`, because
  rows of finalized blocks are deleted from `blocks`
  ([ADR-0003](0003-resolve-reorgs-by-walking-back-parent-hashes.md)). The
  alternative was to keep `blocks` forever.
- **Deleting a token does not cascade.** The database refuses to delete a token
  that still has transfers or balances.
- **`indexer_state` starts empty.** The indexer creates the row on its first run
  from the current chain head.

### Indexes

- `transfers (token_id, from_address, block_number, log_index)` and
  `transfers (token_id, to_address, block_number, log_index)` serve
  `ListTransfers`. A request for both directions combines two index scans with
  `UNION ALL`.
- `balances (block_number)` serves the rollback after a reorg.

### Migrations

Migrations are plain SQL files managed with [goose](https://github.com/pressly/goose).
A migration that has been applied to a shared environment is not edited; changes go
into a new file.

## Consequences

- `block_hash` adds 32 bytes of data to every transfer.
- Every insert into `transfers` updates three indexes, which slows down backfill.
- Applications must convert between `0x` strings and bytes.
