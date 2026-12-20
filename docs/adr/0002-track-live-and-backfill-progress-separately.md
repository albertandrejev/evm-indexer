# ADR-0002: Track live and backfill progress separately

- **Status:** Accepted
- **Date:** 2026-12-19

## Context

Tokens are added to a running indexer ([ADR-0001](0001-index-erc20-transfers-for-configured-tokens.md)).
A new token can be millions of blocks behind the tokens that are already in sync.

`eth_getLogs` accepts several contract addresses, so one request can serve all
tokens that need the same block range. Free JSON-RPC endpoints limit both the
request rate and the block range.

If a token joined the live group only after its backfill had caught up, the live
position would keep moving in the meantime, and switching over could silently
skip blocks.

## Options considered

1. **One shared position.** Simple, but a new token would force every token to
   wait or to be indexed again.
2. **An independent position and loop per token.** Simple to reason about, but
   the number of requests at the chain head grows with the number of tokens.
3. **A shared live position plus a bounded backfill per new token.** One request
   covers all tokens at the head, and history is loaded separately.

## Decision

Use option 3.

- The **live** process has one position shared by all tokens.
- When a token is added, the current live position `H` is recorded as its
  backfill target. Live includes the token from block `H + 1` onwards.
- The **backfill** process loads the token from its start block up to and
  including `H`, then marks it as `live`. `H` does not change during backfill.
- If the start block is greater than `H`, no backfill is needed.
- On the very first run, the live position is initialised from the current chain
  head, and every configured token is backfilled up to it.
- The state (`backfilling` or `live`) is stored explicitly.
- Backfill has lower priority. The RPC budget is divided into separate limits for
  live and backfill whose sum does not exceed the endpoint's limit.

### Invariants

1. Transfers and the position that covers them are written in one database
   transaction.
2. The live process itself registers new tokens, between two batches. A token
   must not be added while a live batch that does not include it is in flight.
3. Writing the same transfer twice has no effect.

## Consequences

- The switch from backfill to live needs no coordination: the two ranges meet at
  `H` without a gap or an overlap.
- An interrupted backfill resumes from its own position.
- While a token is backfilling, its data has a gap between the backfill position
  and `H`. Balance requests must fail with `FAILED_PRECONDITION` instead of
  returning a wrong number.
- Block `H` itself may later be replaced by a chain reorganisation. See
  [ADR-0003](0003-resolve-reorgs-by-walking-back-parent-hashes.md).
