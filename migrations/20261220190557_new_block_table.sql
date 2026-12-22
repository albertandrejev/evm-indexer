-- +goose Up
CREATE TABLE blocks (
    number    BIGINT PRIMARY KEY,
    hash      BYTEA NOT NULL UNIQUE CHECK (octet_length(hash) = 32)
);

-- +goose Down
DROP TABLE blocks;
