# project-template

A batteries-included Go project template with three variant overlays. Clone it, run `make init`, answer two questions, and start building.

Extracted from patterns proven in [Grove](https://github.com/zachthieme/grove).

## Quick Start

```bash
mkdir myapp && cd myapp
cp -r /path/to/project-template/* /path/to/project-template/.* .
make init
```

The init script will ask you two things:

1. **What kind of project?** — cli, react, or tui
2. **Module path** — defaults to `github.com/zachthieme/<dirname>`

After that it scaffolds everything, installs dependencies, and creates a jj commit.

## Variants

### cli — Go CLI / HTTP server

A Cobra CLI with an HTTP server, health endpoint, and graceful shutdown. The starting point for APIs, CLIs, web servers, or anything that doesn't need a frontend.

### react — Go + embedded React SPA

Everything from cli, plus a React 19 frontend (Vite, TypeScript) embedded into the binary via `go:embed`. Includes:

- Vite dev server with API proxy (`make dev`)
- CORS middleware for dev mode
- `--dev` flag to serve frontend from Vite instead of embedded assets

### tui — Go + Bubble Tea TUI

Everything from cli (minus the HTTP server), plus a Bubble Tea terminal UI scaffold with a model, update loop, and view.

## What's Included

### Build & Release

| Tool | Purpose |
|------|---------|
| **Makefile** | All build, test, lint, and CI targets |
| **GoReleaser** | Multi-platform binaries (linux/darwin/windows, amd64/arm64) |
| **Nix flake** | `nix run` / `nix profile install` from GitHub releases, plus source build |
| **GitHub Actions** | CI on PRs, release on tags, nightly mutation testing (react) |

### Testing

Every testing layer is included from the start:

| Layer | Tool | Variant |
|-------|------|---------|
| **Unit tests** | Go `*_test.go` | all |
| **Unit tests** | Vitest | react |
| **Integration tests** | `integration_test.go` at root | all |
| **Race detector** | `go test -race` | all |
| **Benchmarks** | `go test -bench` + benchstat regression detection | all |
| **Fuzz testing** | `go test -fuzz` targets | all |
| **Coverage** | Go coverage + Vitest v8 coverage (with thresholds) | all / react |
| **E2E** | Playwright (Chromium, Firefox, WebKit) | react |
| **Mutation testing** | Stryker (nightly CI job) | react |
| **Accessibility** | vitest-axe + @axe-core/playwright | react |
| **Scenario contracts** | `docs/scenarios/` with `make check-scenarios` | all |

### Scenario-Driven Development

Scenarios in `docs/scenarios/` are the source of truth for expected behavior. They're enforced by `make check-scenarios`, which validates:

- Every scenario ID (e.g., `UPLOAD-001`) has a matching test reference
- Every scenario file has required sections: Behavior, Invariants, Edge cases
- Orphaned test references (IDs in code but not in docs) produce warnings

The `docs/scenarios/README.md` has the full schema and instructions for creating scenarios. Write your first scenario when you start your first feature.

### CI Workflows

**CI** (`ci.yml`) — runs on PRs to main and version tags:

| Job | What it does |
|-----|-------------|
| test | Go tests with race detector, coverage, benchmarks + benchstat |
| lint | golangci-lint (+ ESLint for react) |
| fuzz | Fuzz testing targets |
| scenarios | `make check-scenarios` |
| frontend-test | Vitest with coverage (react only) |
| typecheck | `tsc --noEmit` (react only) |
| e2e | Playwright across 3 browsers (react only) |

**Release** (`release.yml`) — runs on version tags:
- GoReleaser builds multi-platform binaries
- Computes Nix SRI hashes for all platforms
- Updates `flake.nix` and commits back to main

**Nightly** (`nightly.yml`) — react variant only:
- Stryker mutation testing with HTML report artifact

### Claude Code Plugins

Pre-configured in `.claude/settings.json`:

| Plugin | Purpose |
|--------|---------|
| superpowers | TDD, planning, debugging, brainstorming workflows |
| code-review | PR review |
| code-simplifier | Code quality and refactoring |
| gopls-lsp | Go language server for LSP features |
| frontend-design | React design assistance (react variant only) |

### Version Control

Uses **jj** (Jujutsu) colocated with git. The init script runs `jj git init --colocate` and creates the initial commit. CLAUDE.md instructs AI assistants to use jj instead of git.

## Make Targets

### All variants

```
make build              # Build the binary
make test               # Go tests with race detector
make lint               # golangci-lint
make bench              # Benchmarks (3 iterations)
make fuzz               # Fuzz tests (5s each)
make cover              # Coverage profile + summary
make check-scenarios    # Validate scenario contract coverage
make ci                 # Full CI suite
make clean              # Remove build artifacts
```

### React variant adds

```
make frontend           # Build React frontend (web/dist/)
make dev                # Vite dev server + Go server concurrently
make test-all           # Go tests + Vitest
make typecheck          # tsc --noEmit
make e2e                # Playwright E2E tests
make mutate             # Stryker mutation testing
```

`make build`, `make lint`, and `make ci` are overridden to include frontend steps.

### TUI variant adds

```
make run                # go run . for quick TUI testing
```

## Nix Flake

The flake provides two packages (no devShell — you manage your dev environment separately):

**Default package** — downloads precompiled binary from GitHub releases:
```
nix run github:zachthieme/myapp
nix profile install github:zachthieme/myapp
```

**Source build** (`packages.myapp-src`) — builds from source with `buildGoModule`:
```
nix build github:zachthieme/myapp#myapp-src
```

The release workflow automatically updates the Nix SRI hashes when you push a version tag. Hashes start as placeholders until your first release.

## GoReleaser

Configured in `.goreleaser.yml`:

- **Platforms:** linux (amd64, arm64), darwin (amd64, arm64), windows (amd64, arm64)
- **CGO:** disabled
- **Version injection:** `-X module/cmd.version={{.Version}}`
- **Archives:** tar.gz for Unix, zip for Windows
- **Changelog:** excludes docs, chore, and test commits

Push a version tag to trigger a release:
```bash
jj bookmark set v0.1.0 -r @
jj git push --bookmark v0.1.0
```

## Project Structure After Init

### cli

```
myapp/
├── cmd/root.go              # Cobra root command
├── cmd/serve.go             # HTTP server with graceful shutdown
├── internal/api/service.go  # Service scaffold
├── integration_test.go      # Integration test skeleton
├── docs/scenarios/           # Behavioral contracts
├── Makefile
├── .goreleaser.yml
├── flake.nix
├── .github/workflows/       # CI + Release
├── .claude/settings.json
├── CLAUDE.md
└── main.go
```

### react

Everything from cli, plus:
```
myapp/
├── embed.go                 # go:embed web/dist
├── web/
│   ├── src/                 # React source (App.tsx, tests)
│   ├── e2e/                 # Playwright E2E tests
│   ├── package.json
│   ├── vite.config.ts
│   ├── tsconfig.json
│   ├── eslint.config.js
│   ├── playwright.config.ts
│   └── stryker.config.json
└── .github/workflows/nightly.yml  # Mutation testing
```

### tui

Everything from cli (with HTTP server replaced by TUI), plus:
```
myapp/
└── internal/tui/
    ├── app.go               # Bubble Tea model
    └── app_test.go          # TUI tests
```

## How It Works

The template uses an **overlay architecture**:

1. **Base files** at root — valid for any Go project
2. **Variant overlays** in `_variants/{cli,react,tui}/` — files that add to or replace base files
3. **`init.sh`** — copies the chosen variant's files over the base, merges overlays, replaces `__MODULE__`/`__PROJECT__`/`__BINARY__` placeholders, installs deps, and cleans up

After init, `_variants/` and `init.sh` are deleted. What remains is a clean project with no template machinery.

### Overlay mechanics

- **Regular files** in a variant directory overwrite the base (e.g., `_variants/react/cmd/serve.go` replaces `cmd/serve.go`)
- **`.overlay` files** merge into the base (Makefile targets get appended, CI jobs get added)
- **`.append` files** append to the base (CLAUDE.md gets variant-specific sections)

### Adding a new variant

1. Create `_variants/myvariant/`
2. Add any files that differ from base (they'll overwrite)
3. Add `Makefile.overlay` for extra make targets
4. Add `.github/workflows/ci.yml.overlay` for extra CI jobs
5. Add `CLAUDE.md.append` for architecture documentation
6. Update the variant menu in `init.sh`
