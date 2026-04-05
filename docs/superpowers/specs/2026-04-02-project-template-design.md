# Project Template Design

**Date:** 2026-04-02
**Status:** Approved

## Overview

A reusable Go project template with three variant overlays (CLI, React embedded SPA, Bubble Tea TUI). An interactive init script scaffolds the chosen variant, sets module paths, and cleans up scaffolding artifacts. Extracted from patterns proven in the Grove project.

## Architecture: Overlay Model

A base directory contains everything shared across all Go projects. Variant-specific files live in `_variants/{cli,react,tui}/`. The init script copies base files, applies the chosen overlay on top, performs string replacements, and deletes scaffolding.

### Repository Layout

```
project-template/
├── _variants/
│   ├── react/                    # Go + embedded React SPA
│   │   ├── web/                  # Vite + React scaffold
│   │   │   ├── package.json
│   │   │   ├── vite.config.ts
│   │   │   ├── tsconfig.json
│   │   │   ├── eslint.config.js
│   │   │   ├── playwright.config.ts
│   │   │   ├── stryker.config.json
│   │   │   ├── src/
│   │   │   │   ├── main.tsx
│   │   │   │   ├── App.tsx
│   │   │   │   ├── App.test.tsx
│   │   │   │   └── test-setup.ts
│   │   │   └── e2e/
│   │   │       └── smoke.spec.ts
│   │   ├── embed.go              # go:embed web/dist
│   │   ├── Makefile.overlay      # Frontend targets merged into base
│   │   ├── .gitignore.overlay    # Frontend-specific ignores
│   │   └── .github/
│   │       └── workflows/
│   │           ├── ci.yml.overlay
│   │           ├── release.yml.overlay
│   │           └── nightly.yml
│   ├── tui/                      # Go + Bubble Tea TUI
│   │   ├── internal/tui/
│   │   │   ├── app.go
│   │   │   └── app_test.go
│   │   ├── Makefile.overlay
│   │   └── .github/
│   │       └── workflows/
│   │           └── ci.yml.overlay
│   └── cli/                      # Go CLI only
│       ├── Makefile.overlay
│       └── .github/
│           └── workflows/
│               └── ci.yml.overlay
├── .claude/
│   └── settings.json             # Plugins config
├── .github/
│   └── workflows/
│       ├── ci.yml                # Base CI
│       └── release.yml           # GoReleaser + Nix hash update
├── cmd/
│   ├── root.go                   # Cobra root command
│   └── serve.go                  # HTTP server (or just root for CLI)
├── internal/
│   └── api/
│       ├── service.go
│       └── service_test.go
├── docs/
│   └── scenarios/
│       └── README.md             # Schema + rules
├── testdata/
├── integration_test.go
├── main.go
├── go.mod
├── go.sum
├── Makefile
├── .goreleaser.yml
├── flake.nix                     # Binary download + source build (no devShell)
├── .gitignore
├── CLAUDE.md
├── CHANGELOG.md
├── README.md
└── init.sh
```

## Init Script (`init.sh`)

Invoked via `make init`. Interactive flow:

1. **Prompt for project type:**
   ```
   What kind of project?
     1) cli    — Go CLI/server
     2) react  — Go + embedded React SPA
     3) tui    — Go + Bubble Tea TUI
   >
   ```

2. **Detect project name** from current directory name. Confirm module path:
   ```
   Module path: github.com/zachthieme/<dirname> [enter to confirm, or type override]
   >
   ```

3. **Apply variant overlay:**
   - Copy files from `_variants/<choice>/` into repo root
   - `.overlay` files: merge into base counterparts (Makefile content inserted at `# --- variant targets below ---` marker; CI YAML jobs appended)
   - Regular files: copy directly

4. **String replacements** across all files:
   - `__MODULE__` → full module path
   - `__PROJECT__` → project name (directory basename)
   - `__BINARY__` → project name

5. **Cleanup:**
   - Delete `_variants/`, `init.sh`
   - Remove `init` target from Makefile
   - `go mod tidy`
   - React variant: `cd web && npm install`
   - TUI variant: `go get github.com/charmbracelet/bubbletea`
   - `jj git init --colocate`
   - `jj describe -m "initial scaffold from project-template"`

6. **Print next steps** with available make targets.

## Makefile Targets

### Base (all variants)

| Target | Command |
|--------|---------|
| `build` | `go build -o __BINARY__ .` |
| `test` | `go test -race -cover ./...` |
| `lint` | `golangci-lint run ./...` |
| `bench` | `go test -bench=. -benchmem ./internal/... -count=3` |
| `fuzz` | All fuzz targets, 5s each (grows as you add them) |
| `cover` | Coverage profile + summary |
| `clean` | Remove binary and build artifacts |
| `check-scenarios` | Validate scenario coverage |
| `ci` | `lint test bench fuzz check-scenarios` |

### React overlay adds

| Target | Command |
|--------|---------|
| `frontend` | `cd web && npm run build` |
| `build` | Overridden: `frontend` then `go build` |
| `dev` | Vite dev server + Go server concurrently |
| `test-all` | Go tests + vitest |
| `typecheck` | `cd web && npx tsc --noEmit` |
| `e2e` | Build then Playwright |
| `mutate` | Stryker mutation testing |
| `lint` | Overridden: adds ESLint |
| `ci` | Overridden: adds `typecheck test-all e2e mutate` |

### TUI overlay adds

| Target | Command |
|--------|---------|
| `run` | `go run . [args]` for quick TUI testing |

## CI Workflows

### Base CI (`ci.yml`)

Triggers: PRs to main, version tags. Jobs:
- **test:** Go 1.25.x, `go test -race -cover`, coverage summary, benchmarks with optional benchstat baseline comparison
- **lint:** golangci-lint action
- **fuzz:** `make fuzz` (separate job)
- **scenarios:** `make check-scenarios`

### React overlay adds to CI

- **frontend-test:** Node 22, vitest with coverage
- **typecheck:** `npx tsc --noEmit`
- **e2e:** Playwright, 3 browsers, screenshots on failure as artifacts
- **lint:** extended with ESLint, zero warnings

### Nightly (`nightly.yml`) — React variant only

- Stryker mutation testing
- Uploads HTML report (14-day retention)

### Release (`release.yml`)

Triggers: version tags. Steps:
- Build frontend (React variant)
- GoReleaser for multi-platform binaries (linux/darwin amd64+arm64, windows amd64+arm64)
- Nix flake hash auto-update: compute SRI hashes for all platform binaries, update `flake.nix`, commit back to main with `[skip ci]`

## GoReleaser

- Version 2
- Binary name: `__BINARY__`
- Platforms: linux (amd64, arm64), darwin (amd64, arm64), windows (amd64, arm64)
- CGO disabled
- LDFLAGS: `-s -w -X __MODULE__/cmd.version={{.Version}}`
- Archives: tar.gz for Unix, zip for Windows
- Changelog: exclude docs, chore, test commits, sort ascending
- Checksum file: `checksums.txt`

## Nix Flake

Distribution only — no devShell.

**Binary download (default package):**
- Downloads precompiled binary from GitHub releases
- Per-platform SRI hashes (linux-amd64, linux-arm64, darwin-amd64, darwin-arm64)
- Hashes start as placeholders — release workflow fills them in

**Source build (`packages.__PROJECT__-src`):**
- `buildGoModule` with `vendorHash`
- React variant: builds frontend with `buildNpmPackage` as pre-build step

Version starts at `0.1.0`.

## Claude Code Plugins (`.claude/settings.json`)

All variants:
- `superpowers@claude-plugins-official` — TDD, planning, debugging, brainstorming
- `code-review@claude-plugins-official` — PR review
- `code-simplifier@claude-plugins-official` — code quality
- `gopls-lsp@claude-plugins-official` — Go language server

React variant additionally:
- `frontend-design@claude-plugins-official` — React design assistance

## CLAUDE.md

Project-specific guidance only (no workflow duplication with superpowers):

- **Version control:** Use jj, not git
- **What this is:** Placeholder for project description
- **Development commands:** All available make targets for the variant
- **Scenario contract:** The `docs/scenarios/` convention — file format, ID prefixing (`[AREA-NNN]`), required sections, `make check-scenarios`
- **Architecture:** Variant-specific package/directory description

## Scenario System

`docs/scenarios/README.md` documents the pattern:

- **Rules:** Read before implementing, don't silently change behavior, write scenario first, prefix test names with `[AREA-NNN]`, run `make check-scenarios`
- **Schema:** Each scenario requires: ID, Area, Tests, Behavior, Invariants, Edge cases sections
- **Template** included for creating new scenarios

No example scenario files — first real scenario written with first feature.

`make check-scenarios` validates:
- Every scenario ID has a matching test reference in `*_test.go`, `*.test.ts`, `*.test.tsx`, `*.spec.ts`
- Every scenario file has required sections: `## Behavior`, `## Invariants`, `## Edge cases`
- Orphaned test references (IDs in code but not in docs) produce warnings

## Testing Layers

All variants include:
- Unit tests (Go `*_test.go`, colocated)
- Integration tests (`integration_test.go` at root)
- Race detector (`-race` on all test runs)
- Benchmarks + benchstat regression detection
- Fuzz testing targets
- Coverage reporting
- Scenario-driven contract enforcement

React variant additionally:
- Vitest with coverage thresholds (statements 87%, branches 83%, functions 81%, lines 88%)
- Playwright E2E (Chromium, Firefox, WebKit — sequential, screenshots on failure)
- Stryker mutation testing (thresholds: high 80%, low 60%, break 50%)
- Accessibility testing (vitest-axe + @axe-core/playwright)

## .gitignore

Base ignores:
- Build artifacts: binary name, `coverage.out`
- AI artifacts: `.superpowers/`, `.claude/worktrees/`
- OS files: `.DS_Store`, `Thumbs.db`, etc.
- Editor files: `.idea/`, `.vscode/`, `*.swp`, etc.

React overlay adds:
- `web/dist/`, `web/node_modules/`, `web/coverage/`
- `web/test-results/`, `web/playwright-report/`, `web/reports/`
- `web/tsconfig.tsbuildinfo`
- `node_modules/` (root)

## Out of Scope

- devShell in Nix flake (user manages dev environment separately)
- Workflow/process instructions in CLAUDE.md (handled by superpowers plugin)
- Pre-populated scenario files (written with first feature)
- Docker/container support
- Database/ORM scaffolding
