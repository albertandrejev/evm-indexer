-- +goose Up
CREATE TABLE transfers (
    block_number BIGINT NOT NULL,
    log_index INTEGER NOT NULL,
    block_hash BYTEA NOT NULL CHECK (octet_length(block_hash) = 32),
    tx_hash BYTEA NOT NULL CHECK (octet_length(tx_hash) = 32),
    token_id INTEGER NOT NULL REFERENCES tokens(id),
    from_address BYTEA NOT NULL CHECK (octet_length(from_address) = 20),
    to_address BYTEA NOT NULL CHECK (octet_length(to_address) = 20),
    amount NUMERIC(78,0) NOT NULL CHECK (amount >= 0),
    PRIMARY KEY (block_number, log_index)
);

CREATE INDEX transfers_token_from_block_log_idx
    ON transfers (token_id, from_address, block_number, log_index);

CREATE INDEX transfers_token_to_block_log_idx
    ON transfers (token_id, to_address, block_number, log_index);

-- +goose Down
DROP TABLE transfers;
