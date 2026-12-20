# ADR-0006: gRPC API with cursor pagination

- **Status:** Accepted
- **Date:** 2026-12-20

## Context

The API must return the transfers of an address and its balance at block `N`
([ADR-0001](0001-index-erc20-transfers-for-configured-tokens.md)). An address can
have millions of transfers, and new blocks arrive while a client is reading.
Recent blocks can be replaced by a reorg, and a token's history may still be
loading.

## Options considered for pagination

1. **Page number or offset.** Simple, but new transfers shift the rows between
   requests, so clients see duplicates. Large offsets are slow, because the
   database reads and discards all skipped rows.
2. **Cursor.** The client continues after the last transfer it received. New rows
   do not affect the following pages, and every page is equally fast.
3. **Server streaming.** Suits large exports, but a client that loses the
   connection still needs a cursor to resume.

## Decision

Use option 2, with the field names recommended by
[AIP-158](https://google.aip.dev/158).

| Method | Request | Response |
|---|---|---|
| `ListTransfers` | token, address, `page_size`, `page_token` | transfers, `next_page_token`, finalized block |
| `GetBalance` | token, address, optional block number | balance, block number used, finalized block |
| `ListTokens` | none | tokens with their state and indexing progress |

- Transfers are sorted from newest to oldest by `(block_number, log_index)`. The
  page token encodes this pair for the last returned transfer. Clients must treat
  the token as opaque.
- The server limits `page_size`. An empty `next_page_token` means the last page.
- Without a block number, `GetBalance` uses the latest indexed block.
- Amounts are decimal strings, because protobuf has no 256-bit integer.
- Amounts are returned in the token's smallest units.
- `ListTokens` returns the name and `decimals` of each token, so that clients can
  display amounts. Both values come from the configuration.

### Errors

| Situation | Code |
|---|---|
| Malformed address or page token | `INVALID_ARGUMENT` |
| Token is not in the configuration | `NOT_FOUND` |
| Data of the token is not ready, or the token is marked as failed | `FAILED_PRECONDITION` |
| Requested block has not been indexed yet | `OUT_OF_RANGE` |

Transfers become available when backfill has finished, balances when the token is
`live`.

## Consequences

- Clients cannot jump to an arbitrary page.
- A reorg can still remove transfers that a client has already received. Data above
  the finalized block in the response must be treated as preliminary.
- Server streaming of new transfers can be added later without changing these
  methods.
