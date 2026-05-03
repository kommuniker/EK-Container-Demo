DB_URL ?= $(DATABASE_URL)

.PHONY: run dev-start build test vet check migrate seed install-ai-tools prod-build prod-run size clean

run:
	go run .

dev-start:
	@mkdir -p /tmp/ek-container-demo
	@if [ -f /tmp/ek-container-demo/server.pid ] && kill -0 "$$(cat /tmp/ek-container-demo/server.pid)" 2>/dev/null; then \
		echo "Go dev server is already running"; \
	else \
		echo "Starting Go dev server on :8080"; \
		go build -o /tmp/ek-container-demo/server .; \
		nohup /tmp/ek-container-demo/server > /tmp/ek-container-demo/server.log 2>&1 & echo $$! > /tmp/ek-container-demo/server.pid; \
		sleep 1; \
		if kill -0 "$$(cat /tmp/ek-container-demo/server.pid)" 2>/dev/null; then \
			echo "Go dev server is running on :8080"; \
		else \
			echo "Go dev server failed to start. Log:"; \
			cat /tmp/ek-container-demo/server.log; \
			exit 1; \
		fi; \
	fi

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
