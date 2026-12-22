-- +goose Up
CREATE TABLE indexer_state (
    id                  SMALLINT PRIMARY KEY DEFAULT 1 CHECK (id = 1),
    block_number        BIGINT NOT NULL,
    block_hash          BYTEA NOT NULL CHECK (octet_length(block_hash) = 32),
    finalized_number    BIGINT NOT NULL,
    version             BIGINT NOT NULL
);

-- +goose Down
DROP TABLE indexer_state;
