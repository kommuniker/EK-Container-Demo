DB_URL ?= $(DATABASE_URL)

.PHONY: run build test vet check migrate seed install-ai-tools prod-build prod-run size clean

run:
	go run .

build:
	go build -o ek-container-demo .

test:
	go test ./...

vet:
	go vet ./...

check: test vet

migrate:
	@test -n "$(DB_URL)" || (echo "DATABASE_URL is not set; run this inside the dev container or pass DB_URL=postgres://..." && exit 1)
	@for file in db/migrations/*.sql; do \
		echo "Applying $$file"; \
		psql "$(DB_URL)" -v ON_ERROR_STOP=1 -f "$$file"; \
	done

seed:
	@test -n "$(DB_URL)" || (echo "DATABASE_URL is not set; run this inside the dev container or pass DB_URL=postgres://..." && exit 1)
	psql "$(DB_URL)" -v ON_ERROR_STOP=1 -f db/seed.sql

install-ai-tools:
	sudo npm install -g @anthropic-ai/claude-code@2.1.126 @openai/codex@0.128.0 @google/gemini-cli@0.40.1

prod-build:
	docker build -t ek-container-demo:prod .

prod-run: prod-build
	docker run --rm -p 8080:8080 ek-container-demo:prod

size: prod-build
	docker images ek-container-demo:prod

clean:
	rm -f ek-container-demo
