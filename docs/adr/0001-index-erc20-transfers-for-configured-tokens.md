# ADR-0001: Index ERC-20 transfers for a configured list of tokens

- **Status:** Accepted
- **Date:** 2026-12-19

## Context

The project is a blockchain data indexer built to learn and demonstrate Go, gRPC,
PostgreSQL, Kubernetes and Terraform. Everything must run locally, without paid
services. Historical chain data therefore comes from a local node (Anvil) or from
free public JSON-RPC endpoints, which are rate limited.

An account's balance can be derived from `Transfer` events only if the token has
been indexed from the block in which its contract was deployed.

## Options considered

1. **A configured list of tokens, each with its own start block.** Data volume is
   bounded and balances can be derived. Adding a token requires a backfill.
2. **All ERC-20 tokens from a recent block.** High throughput, but balances cannot
   be derived and storage grows quickly.
3. **All ERC-20 tokens from genesis.** Complete data, but unrealistic with free
   endpoints and a single machine.

## Decision

Index ERC-20 `Transfer` events on one EVM-compatible network, for tokens listed in
the configuration. Each token has its own start block.

The indexer pulls blocks and logs from the node. Adding a token and resuming after
a restart use the same catch-up process: continue from the last known position, or
from the start block if there is none.

## Scope

In scope for the first version:

- transfers of a given address
- balance of a given address at block N

Out of scope for the first version:

- NFTs (ERC-721, ERC-1155)
- tokens whose balances change without `Transfer` events, such as rebasing tokens
- several networks at once
- token prices, DEX swaps, web UI

## Consequences

- Derived balances can be verified against the token's `balanceOf` at the same
  block, provided the node serves state for that block.
- Catch-up is a core process and not a one-off script, so it must be safe to
  interrupt and repeat.
- A newly added token can be far behind the others. How progress is tracked is
  described in [ADR-0002](0002-track-live-and-backfill-progress-separately.md).
- Handling of chain reorganisations is described in
  [ADR-0003](0003-resolve-reorgs-by-walking-back-parent-hashes.md).
