-- +goose Up
CREATE TABLE balances (
    token_id INTEGER NOT NULL REFERENCES tokens(id),
    address BYTEA NOT NULL CHECK (octet_length(address) = 20),
    block_number BIGINT NOT NULL,
    balance NUMERIC(78,0) NOT NULL CHECK (balance >= 0),
    PRIMARY KEY (token_id, address, block_number)
);

CREATE INDEX balances_block_number_idx
    ON balances (block_number);

-- +goose Down
DROP TABLE balances;
