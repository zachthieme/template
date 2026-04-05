# CLAUDE.md

This file provides guidance to Claude Code (claude.ai/code) when working with code in this repository.

## Version Control

This project uses **jj** (Jujutsu) for version control, colocated with git. Use `jj` commands instead of `git` for all VCS operations (commit, branch, push, etc.).

## What This Is

**__PROJECT__** — TODO: add project description.

## Development

### Commands

```bash
make build          # Build the binary (produces ./__BINARY__)
make test           # Run Go tests with race detector
make lint           # Run golangci-lint
make bench          # Run benchmarks
make fuzz           # Run fuzz tests
make cover          # Generate coverage report
make ci             # Run full CI suite locally
make clean          # Remove build artifacts
```

## Scenario Contract

Scenarios in `docs/scenarios/` are the source of truth for expected product behavior. They are not optional documentation — they are a contract.

### Rules
1. Before implementing any feature or refactor, read all scenario files in areas touched by the change.
2. Do not silently change behavior described in an existing scenario. If a scenario must change, update it explicitly and explain why.
3. When adding a new feature, write the scenario entry first, then implement.
4. All significant test names must be prefixed with their scenario ID: `[AREA-NNN] test name`.
5. Run `make check-scenarios` before considering any feature complete. A scenario without a corresponding test ID reference is a build failure.

## Architecture

Single Go binary using Cobra for CLI.

- `cmd/root.go` — Cobra root command
- `cmd/serve.go` — HTTP server with graceful shutdown
- `internal/api/` — API service and route registration
- `integration_test.go` — Integration tests at repo root
- `docs/scenarios/` — Behavioral scenario contracts
