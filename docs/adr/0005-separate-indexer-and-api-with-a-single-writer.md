# ADR-0005: Separate indexer and API services with a single writer

- **Status:** Accepted
- **Date:** 2026-12-19

## Context

The system does three kinds of work: live indexing, backfill and serving the gRPC
API. The load on the API and on the indexer grows independently.

Two copies of the indexer can run at the same time, for example during a Kubernetes
rollout. Idempotent inserts alone do not make this safe:

- A slow copy can write blocks of a replaced fork after the other copy has already
  handled the reorg.
- A slow copy can commit a batch that was read before a new token was registered,
  which leaves a gap in that token's data.
- Balances are calculated from the previous balance, so a copy working from an old
  state can store a wrong value.

## Options considered

1. **One service for everything.** Simplest to deploy, but the API cannot be scaled
   without also running more indexers.
2. **Two services: indexer and API.** The API scales freely, and the indexer stays
   a single writer.
3. **Three services: live, backfill and API.** Live and backfill would have to
   coordinate tokens and the RPC budget across processes.

## Decision

Use option 2. Live and backfill run inside the indexer. The API only reads from the
database and uses a read-only database role.

Only one indexer may write. This is enforced at two levels:

1. **Deployment.** The indexer runs as one replica with the `Recreate` strategy, so
   that a normal rollout stops the old copy before starting the new one. This
   reduces overlap but does not guarantee its absence.
2. **Database.** The indexer state has a `version` number. Every write transaction
   checks that the version is still the one it read before loading data and
   increases it. If it has changed, the transaction is rolled back and the state is
   read again. Live, rollback and token registration share one version; each
   backfill has its own.

Comparing only the block number and hash is not enough: after a rollback the
position can return to a value that another copy has already read.

## Consequences

- A second indexer wastes RPC requests but cannot corrupt data.
- The API can run several replicas.
- Both services depend on one database schema, so schema changes must remain
  compatible with the version of the API that is running.
- Indexing pauses briefly during a rollout and then catches up.
