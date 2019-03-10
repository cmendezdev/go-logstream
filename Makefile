.PHONY: build test proto clean

# Build both server and client binaries into ./bin.
build:
	@mkdir -p bin
	go build -o bin/go-logstream-server ./cmd/server
	go build -o bin/go-logstream ./cmd/client

# Run all tests.
test:
	go test ./internal/...

# Regenerate protobuf code (requires protoc and protoc-gen-go).
proto:
	protoc --go_out=plugins=grpc:. -I proto proto/logstream.proto
	mv github.com/cmendezdev/go-logstream/api/logstream/* api/logstream/
	rm -rf github.com

# Remove build artifacts.
clean:
	rm -rf bin/

# Build and run the server (default port 5051).
run-server: build
	./bin/go-logstream-server

# Build and run the client against a local server.
run-client: build
	./bin/go-logstream -file /var/log/syslog -follow
