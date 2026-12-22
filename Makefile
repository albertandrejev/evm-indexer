up:        ; docker compose up -d db
down:      ; docker compose down

migrate-new:    ; goose create $(name) sql
migrate-up:     ; goose up
migrate-down:   ; goose down
migrate-status: ; goose status
