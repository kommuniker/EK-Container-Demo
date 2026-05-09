# syntax=docker/dockerfile:1.7@sha256:a57df69d0ea827fb7266491f2813635de6f17269be881f696fbfdf2d83dda33e

# ---- Stage 1: build ------------------------------------------------------
FROM golang:1.26-bookworm@sha256:252599aeb51ad60b83e4d8821802068127c528c707cb7dd7afd93be057c6011c AS build
WORKDIR /src

COPY go.mod ./
# COPY go.sum ./   # uncomment once any non-stdlib deps are added
RUN go mod download

COPY . .

ENV CGO_ENABLED=0 GOOS=linux
RUN go build -trimpath -ldflags="-s -w" -o /out/ek-container-demo .

# ---- Stage 2: runtime ----------------------------------------------------
FROM gcr.io/distroless/static-debian12:nonroot@sha256:a9329520abc449e3b14d5bc3a6ffae065bdde0f02667fa10880c49b35c109fd1
USER nonroot:nonroot
WORKDIR /app
COPY --from=build /out/ek-container-demo /app/ek-container-demo
EXPOSE 8080
ENTRYPOINT ["/app/ek-container-demo"]
