# ADR-0003: Resolve reorgs by walking back parent hashes

- **Status:** Accepted
- **Date:** 2026-12-19

## Context

Recent blocks can be replaced by a chain reorganisation (reorg). Transfers from a
replaced block must not remain in the database. Each block header contains the
hash of its parent, so a replaced block can be detected when the next one arrives.

On Ethereum mainnet most reorgs are one block deep. The finalized block is usually
about 64 to 96 blocks behind the head. The node reports it through
`eth_getBlockByNumber("finalized", false)`.

## Options considered

1. **Walk back by parent hash to the common ancestor.** Fetches and rewrites only
   the replaced blocks. Requires storing hashes of blocks that are not finalized.
2. **Always roll back to the finalized block.** Simpler, but every reorg fetches
   and rewrites about 64 to 96 blocks, most of them unchanged.
3. **Index only finalized blocks.** No reorg handling at all, but data is always
   at least about 13 minutes old.

## Decision

Use option 1, with the finalized block as the lower bound.

1. Before storing block `N`, compare its `parentHash` with the stored hash of
   block `N - 1`.
2. If they differ, fetch earlier headers from the node until a hash matches the
   stored one. That block is the common ancestor.
3. In one database transaction, delete blocks and transfers above the ancestor and
   move the live position back to it.
4. Continue with the normal live loop, which loads the new blocks.
5. If the finalized block is reached without a match, stop with an error. The node
   is returning inconsistent data or belongs to a different network.

Supporting rules:

- Finality is stored as one block number, not as a status on every block.
- Blocks that are not finalized are read with `eth_getLogs` by `blockHash`, so that
  the logs are guaranteed to belong to the stored header. Finalized blocks are read
  by block range.
- Backfill reads only finalized blocks. If its target is not finalized yet, it
  waits.

## Consequences

- Backfill never has to handle reorgs.
- Hashes of finalized blocks can be deleted, except for the newest one, which is
  the lower bound of the walk.
- After a rollback below a token's backfill target, live and backfill may load the
  same blocks. This is safe because writes are idempotent
  ([ADR-0002](0002-track-live-and-backfill-progress-separately.md)).
- API clients can see recent transfers disappear after a reorg.
- Near the head, logs are requested one block at a time, which costs more requests
  than reading a range.
