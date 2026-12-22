-- +goose Up
CREATE TABLE tokens (
    id                      INTEGER GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    address                 BYTEA NOT NULL UNIQUE CHECK (octet_length(address) = 20),
    name                    TEXT NOT NULL,
    decimals                SMALLINT NOT NULL,
    state                   TEXT NOT NULL DEFAULT 'backfilling'
                                CHECK (state IN ('backfilling', 'building_balances', 'live', 'failed')),
    start_block             BIGINT NOT NULL,
    backfill_next_block     BIGINT,
    backfill_target_block   BIGINT,
    version                 BIGINT NOT NULL
);

-- +goose Down
DROP TABLE tokens;
