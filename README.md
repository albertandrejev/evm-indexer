# evm-indexer

Indexes ERC-20 `Transfer` events from one EVM-compatible network into PostgreSQL
and serves transfers and historical balances over gRPC. You choose the tokens in
the configuration.

I'm building this project to learn Go, gRPC, PostgreSQL, Kubernetes and Terraform.
It is designed to run locally, without paid services.

> **Status:** early development. The design and the API definition are done, but
> there is nothing to run yet. Sections marked `TODO` will be filled in as the code
> is written.

## Design

There are two services. The indexer reads blocks and logs from a JSON-RPC node and
is the only one that writes indexed data. The API reads from the same database
through a read-only role.

The reasons behind each decision are in the architecture decision records:

- [ADR-0001: Index ERC-20 transfers for a configured list of tokens](docs/adr/0001-index-erc20-transfers-for-configured-tokens.md)
- [ADR-0002: Track live and backfill progress separately](docs/adr/0002-track-live-and-backfill-progress-separately.md)
- [ADR-0003: Resolve reorgs by walking back parent hashes](docs/adr/0003-resolve-reorgs-by-walking-back-parent-hashes.md)
- [ADR-0004: Store the balance for every block in which it changed](docs/adr/0004-store-balance-per-changed-block.md)
- [ADR-0005: Separate indexer and API services with a single writer](docs/adr/0005-separate-indexer-and-api-with-a-single-writer.md)
- [ADR-0006: gRPC API with cursor pagination](docs/adr/0006-grpc-api-with-cursor-pagination.md)

## Requirements

- Go `TODO: minimum version`
- PostgreSQL `TODO: minimum version`
- An EVM JSON-RPC endpoint: a local [Anvil](https://getfoundry.sh/) node or a free
  public endpoint
- `TODO: container and Kubernetes tools`

To change the API definition, you also need the tools listed under
[Generating the gRPC code](#generating-the-grpc-code).

## Installation

```bash
git clone https://github.com/albertandrejev/evm-indexer.git
cd evm-indexer
```

`TODO: build commands`

## Configuration

`TODO: where the configuration lives and how it is loaded`

| Setting | Description | Default |
|---|---|---|
| `TODO` | JSON-RPC endpoint URL | `TODO` |
| `TODO` | RPC request limit for live indexing | `TODO` |
| `TODO` | RPC request limit for backfill | `TODO` |
| `TODO` | Database connection for the indexer (read and write) | `TODO` |
| `TODO` | Database connection for the API (read-only) | `TODO` |
| `TODO` | gRPC listen address | `TODO` |

The two RPC limits together must not exceed the limit of the endpoint.

### Tokens

Each token needs a contract address, a name, `decimals` and a start block. Use the
block in which the contract was deployed as the start block. If you start later,
balances will be wrong.

`TODO: example token configuration`

## Database migrations

`TODO: migration tool and where the migration files live`

Apply all migrations:

```text
TODO
```

Roll back the last migration:

```text
TODO
```

Create a new migration:

```text
TODO
```

The API may still be running an older version during a rollout, so schema changes
must stay compatible with it.

## Running locally

1. Start PostgreSQL: `TODO`
2. Start a local node, or set the URL of a public endpoint: `TODO`
3. Apply the [migrations](#database-migrations).
4. Start the indexer: `TODO`
5. Start the API: `TODO`

`TODO: how to check that both services work`

## API

The service is defined in
[`proto/indexer/v1/indexer.proto`](proto/indexer/v1/indexer.proto).

| Method | Returns |
|---|---|
| `ListTransfers` | Transfers of an address for one token, newest first |
| `GetBalance` | Balance of an address at a given block, or at the latest indexed block |
| `ListTokens` | Configured tokens with their state and indexing progress |

Amounts are decimal strings in the token's smallest unit. A reorg can still change
data above the `finalized_block` returned by `ListTransfers` and `GetBalance`.
Pagination and error codes are described in
[ADR-0006](docs/adr/0006-grpc-api-with-cursor-pagination.md).

`TODO: example request and response`

## Development

### Generating the gRPC code

Install [Buf](https://buf.build/docs/cli/installation/) and the two Go plugins, and
make sure the plugins are on your `PATH`:

```bash
go install google.golang.org/protobuf/cmd/protoc-gen-go@v1.36.12
go install google.golang.org/grpc/cmd/protoc-gen-go-grpc@v1.6.2
```

After editing the `.proto` file, run this from the repository root:

```bash
buf lint
buf generate
```

The generated code goes to `gen/`. Don't edit it by hand, because `buf generate`
clears that directory first.

### Tests

`TODO: commands for unit and integration tests`

## Deployment

### Kubernetes

`TODO: manifests and deploy commands`

Run the indexer as one replica with the `Recreate` strategy. The API can have
several replicas. [ADR-0005](docs/adr/0005-separate-indexer-and-api-with-a-single-writer.md)
explains why.

### Terraform

`TODO: what Terraform manages and how to apply it`

## Troubleshooting

`TODO: common problems and fixes`

## License

`TODO: choose a license`
