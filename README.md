# go-logstream

Fast log parser with real-time tailing over gRPC. Built this at BMC because I got tired of SSH-ing into five different boxes just to `tail -f` log files during incident response. The monitoring team had Splunk, but their ingest lag was 90 seconds and that's an eternity when prod is on fire.

## What it does

- Runs a gRPC server that tails log files on demand
- Parses log lines into structured fields (timestamp, level, message) - handles JSON logs, Apache CLF, and plaintext with heuristics
- Streams parsed entries back to a CLI client with optional regex filtering
- Supports follow mode (`tail -f` equivalent) and resume from byte offset
- Colored output by log level because reading a wall of white text at 2am is cruel

## Tech stack

- Go 1.12
- gRPC + Protobuf (github.com/golang/protobuf v1.3.2, google.golang.org/grpc v1.23.0)

## Quick start

```bash
# Install
git clone https://github.com/cmendezdev/go-logstream.git
cd go-logstream
make build

# Start the server on the machine with the logs
./bin/go-logstream-server -addr :5051

# From your laptop, tail a log file
./bin/go-logstream -addr logbox:5051 -file /var/log/app.log -follow

# Filter for errors only
./bin/go-logstream -addr logbox:5051 -file /var/log/app.log -filter "ERROR|FATAL"
```

## Architecture

```
cmd/
  server/main.go      -- gRPC server entry point
  client/main.go      -- CLI client with colored output
internal/
  parser/             -- Log line parsing (JSON, CLF, heuristic)
  tailer/             -- File tailing with follow and resume support
  server/             -- gRPC service implementation
api/logstream/        -- Generated protobuf Go code
proto/                -- Protobuf service definition
```

The server opens the requested log file, seeks to the requested offset, and streams lines through the parser. The tailer uses a simple polling approach (250ms interval) rather than inotify. I went back and forth on this - fsnotify is more efficient in theory, but in practice every kernel has slightly different edge cases for file rotation, and polling Just Works(tm) without cgo or platform-specific headaches. I'm still not sure it was the right call for high-throughput logs, but it's been running in staging for six months without a single tailer-related incident.

## Known limitations

- The tailer detects file truncation (log rotation) but resets to the beginning of the file rather than tracking the new inode. If you use logrotate with `copytruncate`, you'll get duplicate lines.
- No TLS support. This was fine for our internal network but I should probably add mutual TLS before anyone asks me to put this in a compliance audit.
- The parser's heuristic mode is deliberately simple. It'll miss structured data in non-JSON, non-CLF formats. I'd rather it give partial results than wrong ones.

## Running tests

```bash
make test
```
