.PHONY: run build test vet check prod-build prod-run size clean

run:
	go run .

build:
	go build -o ek-container-demo .

test:
	go test ./...

vet:
	go vet ./...

check: test vet

prod-build:
	docker build -t ek-container-demo:prod .

prod-run: prod-build
	docker run --rm -p 8080:8080 ek-container-demo:prod

size: prod-build
	docker images ek-container-demo:prod

clean:
	rm -f ek-container-demo
