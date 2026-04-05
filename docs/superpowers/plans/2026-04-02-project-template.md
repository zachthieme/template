# Project Template Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Create a reusable Go project template with overlay variants (cli, react, tui) and an interactive init script.

**Architecture:** Overlay model — base files are a valid Go project; variant-specific files in `_variants/{cli,react,tui}/` get merged on top by `init.sh`. After init, scaffolding is deleted and a jj commit is created.

**Tech Stack:** Go (Cobra), React 19 (Vite/Vitest/Playwright/Stryker), Bubble Tea, GitHub Actions, GoReleaser, Nix flakes, jj

---

## File Map

### Base files (all variants)
- Create: `main.go`
- Create: `go.mod`
- Create: `cmd/root.go`
- Create: `cmd/serve.go`
- Create: `internal/api/service.go`
- Create: `internal/api/service_test.go`
- Create: `integration_test.go`
- Create: `Makefile`
- Create: `.goreleaser.yml`
- Create: `flake.nix`
- Create: `.gitignore`
- Create: `CLAUDE.md`
- Create: `CHANGELOG.md`
- Create: `README.md`
- Modify: `.claude/settings.json`
- Create: `.github/workflows/ci.yml`
- Create: `.github/workflows/release.yml`
- Create: `docs/scenarios/README.md`
- Create: `testdata/.gitkeep`

### React variant (`_variants/react/`)
- Create: `_variants/react/embed.go`
- Create: `_variants/react/Makefile.overlay`
- Create: `_variants/react/.gitignore.overlay`
- Create: `_variants/react/.claude/settings.json`
- Create: `_variants/react/.github/workflows/ci.yml.overlay`
- Create: `_variants/react/.github/workflows/release.yml.overlay`
- Create: `_variants/react/.github/workflows/nightly.yml`
- Create: `_variants/react/web/package.json`
- Create: `_variants/react/web/vite.config.ts`
- Create: `_variants/react/web/tsconfig.json`
- Create: `_variants/react/web/eslint.config.js`
- Create: `_variants/react/web/playwright.config.ts`
- Create: `_variants/react/web/stryker.config.json`
- Create: `_variants/react/web/index.html`
- Create: `_variants/react/web/src/main.tsx`
- Create: `_variants/react/web/src/App.tsx`
- Create: `_variants/react/web/src/App.test.tsx`
- Create: `_variants/react/web/src/App.css`
- Create: `_variants/react/web/src/test-setup.ts`
- Create: `_variants/react/web/src/vite-env.d.ts`
- Create: `_variants/react/web/e2e/smoke.spec.ts`

### TUI variant (`_variants/tui/`)
- Create: `_variants/tui/internal/tui/app.go`
- Create: `_variants/tui/internal/tui/app_test.go`
- Create: `_variants/tui/Makefile.overlay`
- Create: `_variants/tui/.github/workflows/ci.yml.overlay`

### CLI variant (`_variants/cli/`)
- Create: `_variants/cli/Makefile.overlay`
- Create: `_variants/cli/.github/workflows/ci.yml.overlay`

### Init script
- Create: `init.sh`

---

### Task 1: Base Go Scaffold

**Files:**
- Create: `main.go`
- Create: `go.mod`
- Create: `cmd/root.go`
- Create: `cmd/serve.go`
- Create: `internal/api/service.go`
- Create: `internal/api/service_test.go`
- Create: `integration_test.go`

- [ ] **Step 1: Create `go.mod`**

```go
module __MODULE__

go 1.25.5

require github.com/spf13/cobra v1.10.2

require (
	github.com/inconshreveable/mousetrap v1.1.0 // indirect
	github.com/spf13/pflag v1.0.9 // indirect
)
```

- [ ] **Step 2: Create `main.go`**

```go
package main

import "__MODULE__/cmd"

func main() {
	cmd.Execute()
}
```

- [ ] **Step 3: Create `cmd/root.go`**

```go
package cmd

import (
	"fmt"
	"os"

	"github.com/spf13/cobra"
)

var version = "dev"

var rootCmd = &cobra.Command{
	Use:     "__BINARY__",
	Short:   "__PROJECT__ — TODO: add description",
	RunE:    runServe,
	Version: version,
}

func Execute() {
	if err := rootCmd.Execute(); err != nil {
		fmt.Fprintln(os.Stderr, err)
		os.Exit(1)
	}
}
```

- [ ] **Step 4: Create `cmd/serve.go`**

```go
package cmd

import (
	"context"
	"errors"
	"fmt"
	"net"
	"net/http"
	"os"
	"os/signal"
	"time"

	"github.com/spf13/cobra"
	"__MODULE__/internal/api"
)

var servePort int

func runServe(cmd *cobra.Command, args []string) error {
	svc := api.NewService()
	mux := http.NewServeMux()
	mux.HandleFunc("GET /api/health", func(w http.ResponseWriter, r *http.Request) {
		w.Header().Set("Content-Type", "application/json")
		fmt.Fprintf(w, `{"status":"ok","version":"%s"}`, version)
	})

	api.RegisterRoutes(mux, svc)

	addr := fmt.Sprintf(":%d", servePort)

	ctx, stop := signal.NotifyContext(cmd.Context(), os.Interrupt)
	defer stop()

	server := &http.Server{
		Addr:         addr,
		Handler:      mux,
		ReadTimeout:  30 * time.Second,
		WriteTimeout: 60 * time.Second,
		IdleTimeout:  120 * time.Second,
	}

	go func() {
		<-ctx.Done()
		shutdownCtx, cancel := context.WithTimeout(context.Background(), 5*time.Second)
		defer cancel()
		_ = server.Shutdown(shutdownCtx)
	}()

	ln, err := net.Listen("tcp", addr)
	if err != nil {
		return fmt.Errorf("listen: %w", err)
	}

	fmt.Fprintf(os.Stderr, "Listening on http://localhost%s\n", addr)
	err = server.Serve(ln)
	if errors.Is(err, http.ErrServerClosed) {
		return nil
	}
	return err
}

func init() {
	rootCmd.Flags().IntVarP(&servePort, "port", "p", 8080, "port to listen on")
}
```

- [ ] **Step 5: Create `internal/api/service.go`**

```go
package api

import "net/http"

type Service struct{}

func NewService() *Service {
	return &Service{}
}

func RegisterRoutes(mux *http.ServeMux, svc *Service) {
	// Register API routes here as the project grows.
}
```

- [ ] **Step 6: Create `internal/api/service_test.go`**

```go
package api

import "testing"

func TestNewService(t *testing.T) {
	svc := NewService()
	if svc == nil {
		t.Fatal("expected non-nil service")
	}
}
```

- [ ] **Step 7: Create `integration_test.go`**

```go
package main

import (
	"net/http"
	"net/http/httptest"
	"testing"

	"__MODULE__/internal/api"
)

func TestIntegration_HealthEndpoint(t *testing.T) {
	svc := api.NewService()
	mux := http.NewServeMux()
	mux.HandleFunc("GET /api/health", func(w http.ResponseWriter, r *http.Request) {
		w.Header().Set("Content-Type", "application/json")
		w.Write([]byte(`{"status":"ok","version":"test"}`))
	})
	api.RegisterRoutes(mux, svc)

	rec := httptest.NewRecorder()
	req := httptest.NewRequest("GET", "/api/health", nil)
	mux.ServeHTTP(rec, req)

	if rec.Code != 200 {
		t.Fatalf("expected 200, got %d", rec.Code)
	}
}
```

- [ ] **Step 8: Verify Go code compiles and tests pass**

Run: `cd /home/zach/code/project-template && go mod tidy && go test ./...`
Expected: All tests pass (2 tests — service_test.go and integration_test.go). Note: tests will fail until string replacements are done, so we verify after init script is complete.

- [ ] **Step 9: Commit**

```bash
jj describe -m "feat: base Go scaffold with Cobra CLI, service package, and integration test"
```

---

### Task 2: Base Makefile

**Files:**
- Create: `Makefile`

- [ ] **Step 1: Create `Makefile`**

```makefile
.PHONY: init build test lint bench fuzz cover clean check-scenarios ci

init:
	@./init.sh

build:
	go build -o __BINARY__ .

test:
	go test -race -cover ./...

lint:
	golangci-lint run ./...

bench:
	go test -bench=. -benchmem ./internal/... -count=3

fuzz:
	@echo "Running fuzz tests (5s each)..."
	@echo "No fuzz targets yet. Add them here as you write fuzz tests."

cover:
	go test -race -coverprofile=coverage.out ./...
	go tool cover -func=coverage.out | tail -1

clean:
	rm -f __BINARY__ coverage.out

check-scenarios:
	@echo "Checking scenario coverage..."
	@fail=0; \
	for f in docs/scenarios/*.md; do \
		[ "$$f" = "docs/scenarios/README.md" ] && continue; \
		[ "$$f" = "docs/scenarios/*.md" ] && continue; \
		ids=$$(grep "^\*\*ID\*\*:" "$$f" | sed 's/.*: //'); \
		for id in $$ids; do \
			if ! grep -rqw "$$id" --include='*_test.go' --include='*.test.ts' --include='*.test.tsx' --include='*.spec.ts' . 2>/dev/null; then \
				echo "  UNCOVERED: $$id ($$f)"; \
				fail=$$((fail+1)); \
			fi; \
		done; \
		if ! grep -q "^## Behavior" "$$f"; then \
			echo "  MISSING SECTION: ## Behavior in $$f"; \
			fail=$$((fail+1)); \
		fi; \
		if ! grep -q "^## Invariants" "$$f"; then \
			echo "  MISSING SECTION: ## Invariants in $$f"; \
			fail=$$((fail+1)); \
		fi; \
		if ! grep -q "^## Edge cases" "$$f"; then \
			echo "  MISSING SECTION: ## Edge cases in $$f"; \
			fail=$$((fail+1)); \
		fi; \
	done; \
	echo "Checking for orphaned test references..."; \
	if ls docs/scenarios/*.md 1>/dev/null 2>&1; then \
		defined_ids=$$(grep -rh '^\*\*ID\*\*:' docs/scenarios/*.md 2>/dev/null | sed 's/.*: //' | sort -u); \
		referenced_ids=$$(grep -rohw '[A-Z]\{2,\}-[0-9]\{3,\}' --include='*_test.go' --include='*.test.ts' --include='*.test.tsx' --include='*.spec.ts' . 2>/dev/null | sort -u); \
		orphans=0; \
		for ref_id in $$referenced_ids; do \
			if ! echo "$$defined_ids" | grep -qw "$$ref_id"; then \
				echo "  WARNING: orphaned test reference: $$ref_id (not in docs/scenarios/)"; \
				orphans=$$((orphans+1)); \
			fi; \
		done; \
		if [ $$orphans -gt 0 ]; then echo "$$orphans orphaned reference(s) (warnings only)"; fi; \
	fi; \
	if [ $$fail -gt 0 ]; then echo "$$fail issue(s) found"; exit 1; fi; \
	echo "All scenarios covered."

ci: lint test bench fuzz check-scenarios
	@echo "CI checks passed."

# --- variant targets below ---
```

- [ ] **Step 2: Commit**

```bash
jj describe -m "feat: base Makefile with test, lint, bench, fuzz, cover, scenarios, ci targets"
```

---

### Task 3: Project Documentation

**Files:**
- Create: `CLAUDE.md`
- Create: `README.md`
- Create: `CHANGELOG.md`
- Create: `docs/scenarios/README.md`
- Create: `testdata/.gitkeep`

- [ ] **Step 1: Create `CLAUDE.md`**

```markdown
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
```

- [ ] **Step 2: Create `README.md`**

```markdown
# __PROJECT__

TODO: Add project description.

## Install

### Nix

```
nix run github:zachthieme/__PROJECT__
nix profile install github:zachthieme/__PROJECT__
```

### Build from source

```
git clone https://github.com/zachthieme/__PROJECT__.git
cd __PROJECT__
make build
```

### Requirements (build only)

- Go 1.25+

## Quick Start

```
./__BINARY__
./__BINARY__ -p 3000
```

## Development

```
make build          # Build the binary
make test           # Run tests with race detector
make lint           # Lint
make ci             # Full CI suite
make clean          # Remove build artifacts
```

### Testing

```
go test ./...                   # All Go tests
make check-scenarios            # Verify scenario contract coverage
make bench                      # Benchmarks
make fuzz                       # Fuzz testing
```
```

- [ ] **Step 3: Create `CHANGELOG.md`**

```markdown
# Changelog

All notable changes to this project will be documented in this file.

## [Unreleased]

- Initial project scaffold
```

- [ ] **Step 4: Create `docs/scenarios/README.md`**

```markdown
# Scenarios

Scenarios are the source of truth for expected product behavior. They are not optional documentation — they are a contract.

## Rules

1. Read scenario files before implementing changes in that area.
2. Don't silently change existing behavior. Update the scenario explicitly and explain why.
3. Write the scenario entry first, then implement.
4. Prefix test names with scenario ID: `[AREA-NNN] test name`.
5. Run `make check-scenarios` before considering work complete.

## Schema

Each scenario file covers one area (e.g., `upload.md`, `auth.md`). Within each file, individual scenarios follow this template:

```
### AREA-001: Short description

**ID**: AREA-001
**Area**: area-name
**Tests**: `path/to/test_file.go:TestName`

## Behavior

What the system does under normal conditions.

## Invariants

What must always be true, regardless of input or state.

## Edge cases

Boundary conditions and unusual inputs to handle.
```

### Creating a new area

1. Create `docs/scenarios/<area>.md`
2. Add scenarios using the schema above
3. Assign sequential IDs within the area (e.g., UPLOAD-001, UPLOAD-002)
4. Write the test with the scenario ID prefix: `[UPLOAD-001] test name`
5. Fill in the **Tests** field pointing to the test file and function
6. Run `make check-scenarios` to verify coverage

### Required sections

Every scenario file (except this README) must contain these sections:
- `## Behavior`
- `## Invariants`
- `## Edge cases`

`make check-scenarios` enforces this and will fail the build if sections are missing or scenario IDs lack corresponding test references.
```

- [ ] **Step 5: Create `testdata/.gitkeep`**

Empty file — just `touch testdata/.gitkeep`.

- [ ] **Step 6: Commit**

```bash
jj describe -m "feat: CLAUDE.md, README, CHANGELOG, and scenario system documentation"
```

---

### Task 4: Config Files

**Files:**
- Modify: `.claude/settings.json`
- Create: `.goreleaser.yml`
- Create: `.gitignore`

- [ ] **Step 1: Update `.claude/settings.json`**

```json
{
  "enabledPlugins": {
    "superpowers@claude-plugins-official": true,
    "code-review@claude-plugins-official": true,
    "code-simplifier@claude-plugins-official": true,
    "gopls-lsp@claude-plugins-official": true
  }
}
```

- [ ] **Step 2: Create `.goreleaser.yml`**

```yaml
version: 2

before:
  hooks:
    - go mod tidy

builds:
  - id: __PROJECT__
    binary: __BINARY__
    env:
      - CGO_ENABLED=0
    goos:
      - linux
      - darwin
      - windows
    goarch:
      - amd64
      - arm64
    ldflags:
      - -s -w -X __MODULE__/cmd.version={{.Version}}

archives:
  - format: tar.gz
    name_template: "__BINARY___{{ .Os }}_{{ .Arch }}"
    format_overrides:
      - goos: windows
        format: zip

checksum:
  name_template: "checksums.txt"

changelog:
  sort: asc
  filters:
    exclude:
      - "^docs:"
      - "^chore:"
      - "^test:"
```

- [ ] **Step 3: Create `.gitignore`**

```gitignore
# Build artifacts
__BINARY__
coverage.out

# AI artifacts
.superpowers/
.claude/worktrees/

# macOS
.DS_Store
**/.DS_Store
.AppleDouble
.LSOverride
._*
.Spotlight-V100
.Trashes

# Editor / IDE
*.swp
*.swo
*~
.idea/
.vscode/
*.sublime-workspace

# OS
Thumbs.db
Desktop.ini
```

- [ ] **Step 4: Commit**

```bash
jj describe -m "feat: Claude Code plugins, GoReleaser config, and gitignore"
```

---

### Task 5: Base CI Workflows

**Files:**
- Create: `.github/workflows/ci.yml`
- Create: `.github/workflows/release.yml`

- [ ] **Step 1: Create `.github/workflows/ci.yml`**

```yaml
name: CI

on:
  push:
    tags:
      - "v*"
  pull_request:
    branches: [main]

permissions:
  contents: read

jobs:
  test:
    runs-on: ubuntu-latest
    steps:
      - uses: actions/checkout@v6
      - uses: actions/setup-go@v6
        with:
          go-version: "1.25.x"
      - name: Go tests
        run: go test -race -count=1 -coverprofile=coverage.out -covermode=atomic ./...
      - name: Go coverage summary
        run: go tool cover -func=coverage.out | tail -1
      - name: Go benchmarks
        run: |
          go test -bench=. -benchmem ./internal/... -count=5 -benchtime=100ms | tee bench-current.txt
      - name: Compare benchmarks to baseline
        run: |
          if [ -f testdata/bench-baseline.txt ]; then
            go install golang.org/x/perf/cmd/benchstat@latest
            benchstat testdata/bench-baseline.txt bench-current.txt || true
          else
            echo "No baseline found — skipping comparison. To create one, commit testdata/bench-baseline.txt."
          fi

  lint:
    runs-on: ubuntu-latest
    steps:
      - uses: actions/checkout@v6
      - uses: actions/setup-go@v6
        with:
          go-version: "1.25.x"
      - uses: golangci/golangci-lint-action@v9
        with:
          version: v2.8.0

  fuzz:
    runs-on: ubuntu-latest
    steps:
      - uses: actions/checkout@v6
      - uses: actions/setup-go@v6
        with:
          go-version: "1.25.x"
      - name: Fuzz tests
        run: make fuzz

  scenarios:
    runs-on: ubuntu-latest
    steps:
      - uses: actions/checkout@v6
      - name: Scenario coverage check
        run: make check-scenarios

# --- variant jobs below ---
```

- [ ] **Step 2: Create `.github/workflows/release.yml`**

```yaml
name: Release

on:
  push:
    tags:
      - "v*"

permissions:
  contents: write

jobs:
  release:
    runs-on: ubuntu-latest
    steps:
      - name: Checkout
        uses: actions/checkout@v6
        with:
          fetch-depth: 0

      - name: Set up Go
        uses: actions/setup-go@v6
        with:
          go-version: "1.25.x"

      - name: Run GoReleaser
        uses: goreleaser/goreleaser-action@v6
        with:
          version: "~> v2"
          args: release --clean
        env:
          GITHUB_TOKEN: ${{ secrets.GITHUB_TOKEN }}

      - name: Install Nix
        uses: DeterminateSystems/nix-installer-action@main

      - name: Update flake.nix
        run: |
          TAG="${GITHUB_REF_NAME}"
          VERSION="${TAG#v}"

          REPO="https://github.com/zachthieme/__PROJECT__/releases/download/${TAG}"

          compute_hash() {
            local url="$1"
            local hash
            hash=$(nix-prefetch-url "$url" | xargs nix hash convert --hash-algo sha256 --from nix32 --to sri)
            if [ -z "$hash" ]; then
              echo "ERROR: Failed to compute hash for $url" >&2
              exit 1
            fi
            echo "$hash"
          }

          HASH_LINUX_AMD64=$(compute_hash "${REPO}/__BINARY___linux_amd64.tar.gz")
          HASH_LINUX_ARM64=$(compute_hash "${REPO}/__BINARY___linux_arm64.tar.gz")
          HASH_DARWIN_AMD64=$(compute_hash "${REPO}/__BINARY___darwin_amd64.tar.gz")
          HASH_DARWIN_ARM64=$(compute_hash "${REPO}/__BINARY___darwin_arm64.tar.gz")

          sed -i "s|projectVersion = \".*\"|projectVersion = \"${VERSION}\"|" flake.nix
          sed -i "s|x86_64-linux = \"sha256-.*\"|x86_64-linux = \"${HASH_LINUX_AMD64}\"|" flake.nix
          sed -i "s|aarch64-linux = \"sha256-.*\"|aarch64-linux = \"${HASH_LINUX_ARM64}\"|" flake.nix
          sed -i "s|x86_64-darwin = \"sha256-.*\"|x86_64-darwin = \"${HASH_DARWIN_AMD64}\"|" flake.nix
          sed -i "s|aarch64-darwin = \"sha256-.*\"|aarch64-darwin = \"${HASH_DARWIN_ARM64}\"|" flake.nix

      - name: Push flake.nix update
        run: |
          TAG="${GITHUB_REF_NAME}"
          VERSION="${TAG#v}"
          git config user.name "github-actions[bot]"
          git config user.email "github-actions[bot]@users.noreply.github.com"
          git stash
          git fetch origin main
          git checkout -B main origin/main
          git stash pop
          git add flake.nix
          git commit -m "release: update flake.nix for v${VERSION} [skip ci]"
          git push origin main

# --- variant steps below ---
```

- [ ] **Step 3: Commit**

```bash
jj describe -m "feat: base CI and release GitHub Actions workflows"
```

---

### Task 6: Nix Flake

**Files:**
- Create: `flake.nix`

- [ ] **Step 1: Create `flake.nix`**

```nix
{
  description = "__PROJECT__";

  inputs = {
    nixpkgs.url = "github:NixOS/nixpkgs/nixos-unstable";
    flake-utils.url = "github:numtide/flake-utils";
  };

  outputs = { self, nixpkgs, flake-utils }:
    flake-utils.lib.eachDefaultSystem (system:
      let
        pkgs = nixpkgs.legacyPackages.${system};

        projectVersion = "0.1.0";

        hashes = {
          x86_64-linux = "sha256-AAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAA=";
          aarch64-linux = "sha256-AAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAA=";
          x86_64-darwin = "sha256-AAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAA=";
          aarch64-darwin = "sha256-AAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAA=";
        };

        platformMap = {
          x86_64-linux = "linux_amd64";
          aarch64-linux = "linux_arm64";
          x86_64-darwin = "darwin_amd64";
          aarch64-darwin = "darwin_arm64";
        };

        platform = platformMap.${system} or (throw "Unsupported system: ${system}");

        bin = pkgs.stdenv.mkDerivation {
          pname = "__PROJECT__";
          version = projectVersion;

          src = pkgs.fetchurl {
            url = "https://github.com/zachthieme/__PROJECT__/releases/download/v${projectVersion}/__BINARY___${platform}.tar.gz";
            hash = hashes.${system} or (throw "No hash for system: ${system}");
          };

          sourceRoot = ".";
          dontBuild = true;
          dontFixup = true;

          installPhase = ''
            mkdir -p $out/bin
            cp __BINARY__ $out/bin/
          '';
        };

        src = pkgs.buildGoModule {
          pname = "__PROJECT__";
          version = projectVersion;
          src = ./.;

          vendorHash = null;

          ldflags = [ "-s" "-w" ];
        };
      in
      {
        packages = {
          default = bin;
          __PROJECT__ = bin;
          __PROJECT__-src = src;
        };
      });
}
```

- [ ] **Step 2: Commit**

```bash
jj describe -m "feat: Nix flake with binary download and source build packages"
```

---

### Task 7: React Variant Overlay

**Files:**
- Create: `_variants/react/embed.go`
- Create: `_variants/react/Makefile.overlay`
- Create: `_variants/react/.gitignore.overlay`
- Create: `_variants/react/.claude/settings.json`
- Create: `_variants/react/.github/workflows/ci.yml.overlay`
- Create: `_variants/react/.github/workflows/release.yml.overlay`
- Create: `_variants/react/.github/workflows/nightly.yml`
- Create: `_variants/react/web/package.json`
- Create: `_variants/react/web/index.html`
- Create: `_variants/react/web/vite.config.ts`
- Create: `_variants/react/web/tsconfig.json`
- Create: `_variants/react/web/eslint.config.js`
- Create: `_variants/react/web/playwright.config.ts`
- Create: `_variants/react/web/stryker.config.json`
- Create: `_variants/react/web/src/main.tsx`
- Create: `_variants/react/web/src/App.tsx`
- Create: `_variants/react/web/src/App.test.tsx`
- Create: `_variants/react/web/src/App.css`
- Create: `_variants/react/web/src/test-setup.ts`
- Create: `_variants/react/web/src/vite-env.d.ts`
- Create: `_variants/react/web/e2e/smoke.spec.ts`

- [ ] **Step 1: Create `_variants/react/embed.go`**

```go
package main

import (
	"embed"
	"io/fs"
)

//go:embed web/dist
var frontendDist embed.FS

func getFrontendFS() (fs.FS, error) {
	return fs.Sub(frontendDist, "web/dist")
}
```

- [ ] **Step 2: Create `_variants/react/Makefile.overlay`**

This content replaces everything from `# --- variant targets below ---` onward in the base Makefile. It also overrides `build`, `lint`, and `ci` targets.

```makefile
frontend:
	cd web && npm run build

build: frontend
	go build -o __BINARY__ .

dev:
	@echo "Starting dev servers..."
	@cd web && npm run dev &
	@go run . --dev
	@wait

test-all: test
	cd web && npm test

typecheck:
	cd web && npx tsc --noEmit

e2e: build
	cd web && npx playwright test

mutate:
	cd web && npx stryker run

lint: frontend
	golangci-lint run ./...
	cd web && npx eslint src/ --max-warnings 0

ci: typecheck lint test-all e2e bench fuzz mutate check-scenarios
	@echo "CI checks passed."
```

- [ ] **Step 3: Create `_variants/react/.gitignore.overlay`**

This content is appended to the base `.gitignore`.

```gitignore

# Frontend
web/dist/
web/test-results/
web/playwright-report/
web/coverage/
web/reports/
web/tsconfig.tsbuildinfo
node_modules/
web/node_modules/
screenshots/
```

- [ ] **Step 4: Create `_variants/react/.claude/settings.json`**

This file replaces the base `.claude/settings.json`.

```json
{
  "enabledPlugins": {
    "superpowers@claude-plugins-official": true,
    "code-review@claude-plugins-official": true,
    "code-simplifier@claude-plugins-official": true,
    "gopls-lsp@claude-plugins-official": true,
    "frontend-design@claude-plugins-official": true
  }
}
```

- [ ] **Step 5: Create `_variants/react/.github/workflows/ci.yml.overlay`**

This content replaces everything from `# --- variant jobs below ---` onward in the base `ci.yml`. It also modifies the `lint` job.

```yaml
  frontend-test:
    runs-on: ubuntu-latest
    steps:
      - uses: actions/checkout@v6
      - uses: actions/setup-node@v4
        with:
          node-version: "22"
      - name: Install dependencies
        run: cd web && npm ci
      - name: Frontend tests
        run: cd web && npm test -- --coverage

  typecheck:
    runs-on: ubuntu-latest
    steps:
      - uses: actions/checkout@v6
      - uses: actions/setup-node@v4
        with:
          node-version: "22"
      - name: Install dependencies
        run: cd web && npm ci
      - name: TypeScript check
        run: cd web && npx tsc --noEmit

  e2e:
    runs-on: ubuntu-latest
    steps:
      - uses: actions/checkout@v6
      - uses: actions/setup-go@v6
        with:
          go-version: "1.25.x"
      - uses: actions/setup-node@v4
        with:
          node-version: "22"
      - name: Install dependencies
        run: cd web && npm ci
      - name: Install Playwright browsers
        run: cd web && npx playwright install --with-deps
      - name: Build and run E2E tests
        run: make e2e
```

- [ ] **Step 6: Create `_variants/react/.github/workflows/release.yml.overlay`**

This content replaces everything from `# --- variant steps below ---` onward in the base `release.yml`. It also adds a Node setup step and frontend build before GoReleaser.

The init script must insert these steps into the release workflow:
- Add `actions/setup-node@v4` step after Go setup
- Add `cd web && npm ci && npm run build` step before GoReleaser

Content to signal these insertions (processed by init.sh):

```yaml
# RELEASE_EXTRA_SETUP:
      - name: Set up Node
        uses: actions/setup-node@v4
        with:
          node-version: "22"

      - name: Build frontend
        run: cd web && npm ci && npm run build
```

- [ ] **Step 7: Create `_variants/react/.github/workflows/nightly.yml`**

```yaml
name: Nightly

on:
  schedule:
    - cron: '0 6 * * *'
  workflow_dispatch: {}

permissions:
  contents: read

jobs:
  mutation:
    runs-on: ubuntu-latest
    steps:
      - uses: actions/checkout@v6
      - uses: actions/setup-node@v4
        with:
          node-version: '22'
          cache: 'npm'
          cache-dependency-path: web/package-lock.json
      - name: Install dependencies
        run: cd web && npm ci
      - name: Run Stryker mutation tests
        run: cd web && npx stryker run
        continue-on-error: true
      - name: Upload mutation report
        uses: actions/upload-artifact@v4
        if: always()
        with:
          name: stryker-report
          path: web/reports/mutation/
          retention-days: 14
```

- [ ] **Step 8: Create `_variants/react/web/package.json`**

```json
{
  "name": "__PROJECT__-web",
  "private": true,
  "version": "0.0.0",
  "type": "module",
  "scripts": {
    "dev": "vite",
    "build": "tsc -b && vite build",
    "preview": "vite preview",
    "test": "vitest run",
    "lint": "eslint src/",
    "mutate": "stryker run"
  },
  "dependencies": {
    "react": "^19.0.0",
    "react-dom": "^19.0.0"
  },
  "devDependencies": {
    "@axe-core/playwright": "^4.11.1",
    "@eslint/js": "^10.0.1",
    "@playwright/test": "^1.58.2",
    "@stryker-mutator/core": "^9.6.0",
    "@stryker-mutator/typescript-checker": "^9.6.0",
    "@stryker-mutator/vitest-runner": "^9.6.0",
    "@testing-library/jest-dom": "^6.9.1",
    "@testing-library/react": "^16.3.2",
    "@testing-library/user-event": "^14.6.1",
    "@types/react": "^19.0.0",
    "@types/react-dom": "^19.0.0",
    "@vitejs/plugin-react": "^4.3.0",
    "@vitest/coverage-v8": "^4.1.1",
    "eslint": "^10.1.0",
    "jsdom": "^29.0.1",
    "typescript": "~5.7.0",
    "typescript-eslint": "^8.57.2",
    "vite": "^6.0.0",
    "vitest": "^4.1.0",
    "vitest-axe": "^0.1.0"
  }
}
```

- [ ] **Step 9: Create `_variants/react/web/index.html`**

```html
<!doctype html>
<html lang="en">
  <head>
    <meta charset="UTF-8" />
    <meta name="viewport" content="width=device-width, initial-scale=1.0" />
    <title>__PROJECT__</title>
  </head>
  <body>
    <div id="root"></div>
    <script type="module" src="/src/main.tsx"></script>
  </body>
</html>
```

- [ ] **Step 10: Create `_variants/react/web/vite.config.ts`**

```typescript
import { defineConfig } from 'vite'
import react from '@vitejs/plugin-react'

export default defineConfig({
  plugins: [react()],
  server: {
    proxy: {
      '/api': 'http://localhost:8080',
    },
  },
  build: {
    outDir: 'dist',
  },
  test: {
    environment: 'jsdom',
    env: { TZ: 'UTC' },
    setupFiles: ['./src/test-setup.ts'],
    exclude: ['e2e/**', 'node_modules/**'],
    coverage: {
      provider: 'v8',
      reporter: ['text', 'text-summary'],
      exclude: ['e2e/**', 'node_modules/**', '**/*.test.*', '**/*.spec.*'],
      thresholds: {
        statements: 87,
        branches: 83,
        functions: 81,
        lines: 88,
      },
    },
  },
})
```

- [ ] **Step 11: Create `_variants/react/web/tsconfig.json`**

```json
{
  "compilerOptions": {
    "target": "ES2020",
    "useDefineForClassFields": true,
    "lib": ["ES2020", "DOM", "DOM.Iterable"],
    "module": "ESNext",
    "skipLibCheck": true,
    "moduleResolution": "bundler",
    "allowImportingTsExtensions": true,
    "isolatedModules": true,
    "moduleDetection": "force",
    "noEmit": true,
    "jsx": "react-jsx",
    "strict": true,
    "noUnusedLocals": true,
    "noUnusedParameters": true,
    "noFallthroughCasesInSwitch": true,
    "noUncheckedSideEffectImports": true
  },
  "include": ["src"]
}
```

- [ ] **Step 12: Create `_variants/react/web/eslint.config.js`**

```javascript
import eslint from '@eslint/js'
import tseslint from 'typescript-eslint'

export default tseslint.config(
  eslint.configs.recommended,
  ...tseslint.configs.recommended,
  {
    ignores: ['dist/**', 'coverage/**'],
  },
  {
    rules: {
      '@typescript-eslint/no-unused-vars': ['warn', { argsIgnorePattern: '^_' }],
      '@typescript-eslint/no-explicit-any': 'warn',
    },
  },
)
```

- [ ] **Step 13: Create `_variants/react/web/playwright.config.ts`**

```typescript
import { defineConfig } from '@playwright/test'

export default defineConfig({
  testDir: './e2e',
  fullyParallel: false,
  retries: process.env.CI ? 3 : 0,
  workers: 1,
  use: {
    baseURL: 'http://localhost:9222',
    headless: true,
    screenshot: 'only-on-failure',
  },
  webServer: {
    command: 'cd .. && make build && ./__BINARY__ -p 9222',
    url: 'http://localhost:9222/api/health',
    reuseExistingServer: !process.env.CI,
    timeout: 30000,
  },
  projects: [
    { name: 'chromium', use: { browserName: 'chromium' } },
    { name: 'firefox', use: { browserName: 'firefox' } },
    { name: 'webkit', use: { browserName: 'webkit' } },
  ],
})
```

- [ ] **Step 14: Create `_variants/react/web/stryker.config.json`**

```json
{
  "$schema": "https://raw.githubusercontent.com/stryker-mutator/stryker/master/packages/core/schema/stryker-core.schema.json",
  "mutate": [
    "src/**/*.ts",
    "src/**/*.tsx",
    "!src/**/*.test.*",
    "!src/**/*.spec.*",
    "!src/main.tsx",
    "!src/vite-env.d.ts"
  ],
  "testRunner": "vitest",
  "checkers": ["typescript"],
  "tsconfigFile": "tsconfig.json",
  "reporters": ["clear-text", "html"],
  "thresholds": {
    "high": 80,
    "low": 60,
    "break": 50
  },
  "concurrency": 4,
  "timeoutMS": 30000
}
```

- [ ] **Step 15: Create `_variants/react/web/src/vite-env.d.ts`**

```typescript
/// <reference types="vite/client" />
```

- [ ] **Step 16: Create `_variants/react/web/src/main.tsx`**

```tsx
import { StrictMode } from 'react'
import { createRoot } from 'react-dom/client'
import App from './App'
import './App.css'

createRoot(document.getElementById('root')!).render(
  <StrictMode>
    <App />
  </StrictMode>,
)
```

- [ ] **Step 17: Create `_variants/react/web/src/App.tsx`**

```tsx
function App() {
  return (
    <div>
      <h1>__PROJECT__</h1>
      <p>Edit <code>src/App.tsx</code> and save to reload.</p>
    </div>
  )
}

export default App
```

- [ ] **Step 18: Create `_variants/react/web/src/App.css`**

```css
body {
  margin: 0;
  font-family: -apple-system, BlinkMacSystemFont, 'Segoe UI', Roboto, sans-serif;
  -webkit-font-smoothing: antialiased;
}
```

- [ ] **Step 19: Create `_variants/react/web/src/App.test.tsx`**

```tsx
import { render, screen } from '@testing-library/react'
import { describe, it, expect } from 'vitest'
import App from './App'

describe('App', () => {
  it('renders the project name', () => {
    render(<App />)
    expect(screen.getByText('__PROJECT__')).toBeDefined()
  })
})
```

- [ ] **Step 20: Create `_variants/react/web/src/test-setup.ts`**

```typescript
import { expect } from 'vitest'
import * as matchers from 'vitest-axe/matchers'

expect.extend(matchers)

declare module 'vitest' {
  // eslint-disable-next-line @typescript-eslint/no-empty-object-type
  interface Assertion {
    toHaveNoViolations(): void
  }
}
```

- [ ] **Step 21: Create `_variants/react/web/e2e/smoke.spec.ts`**

```typescript
import { test, expect } from '@playwright/test'

test('homepage loads', async ({ page }) => {
  await page.goto('/')
  await expect(page.locator('h1')).toContainText('__PROJECT__')
})

test('health endpoint responds', async ({ request }) => {
  const response = await request.get('/api/health')
  expect(response.ok()).toBeTruthy()
  const body = await response.json()
  expect(body.status).toBe('ok')
})
```

- [ ] **Step 22: Commit**

```bash
jj describe -m "feat: React variant overlay — Vite, Vitest, Playwright, Stryker, ESLint, a11y"
```

---

### Task 8: TUI Variant Overlay

**Files:**
- Create: `_variants/tui/internal/tui/app.go`
- Create: `_variants/tui/internal/tui/app_test.go`
- Create: `_variants/tui/Makefile.overlay`
- Create: `_variants/tui/.github/workflows/ci.yml.overlay`

- [ ] **Step 1: Create `_variants/tui/internal/tui/app.go`**

```go
package tui

import (
	"fmt"

	tea "github.com/charmbracelet/bubbletea"
)

type Model struct {
	message string
	quitting bool
}

func New() Model {
	return Model{message: "Welcome to __PROJECT__. Press q to quit."}
}

func (m Model) Init() tea.Cmd {
	return nil
}

func (m Model) Update(msg tea.Msg) (tea.Model, tea.Cmd) {
	switch msg := msg.(type) {
	case tea.KeyMsg:
		switch msg.String() {
		case "q", "ctrl+c":
			m.quitting = true
			return m, tea.Quit
		}
	}
	return m, nil
}

func (m Model) View() string {
	if m.quitting {
		return "Goodbye!\n"
	}
	return fmt.Sprintf("\n  %s\n\n", m.message)
}
```

- [ ] **Step 2: Create `_variants/tui/internal/tui/app_test.go`**

```go
package tui

import (
	"testing"

	tea "github.com/charmbracelet/bubbletea"
)

func TestNew(t *testing.T) {
	m := New()
	if m.message == "" {
		t.Fatal("expected non-empty message")
	}
	if m.quitting {
		t.Fatal("expected quitting to be false")
	}
}

func TestUpdate_Quit(t *testing.T) {
	m := New()
	updated, cmd := m.Update(tea.KeyMsg{Type: tea.KeyRunes, Runes: []rune{'q'}})
	model := updated.(Model)
	if !model.quitting {
		t.Fatal("expected quitting after 'q' key")
	}
	if cmd == nil {
		t.Fatal("expected quit command")
	}
}

func TestView(t *testing.T) {
	m := New()
	view := m.View()
	if view == "" {
		t.Fatal("expected non-empty view")
	}

	m.quitting = true
	view = m.View()
	if view != "Goodbye!\n" {
		t.Fatalf("expected goodbye message, got %q", view)
	}
}
```

- [ ] **Step 3: Create `_variants/tui/Makefile.overlay`**

```makefile
run:
	go run .
```

- [ ] **Step 4: Create `_variants/tui/.github/workflows/ci.yml.overlay`**

Empty file — the base CI is sufficient for TUI projects. No additional jobs needed.

```yaml
# No additional CI jobs for TUI variant — base CI is sufficient.
```

- [ ] **Step 5: Commit**

```bash
jj describe -m "feat: TUI variant overlay — Bubble Tea scaffold with tests"
```

---

### Task 9: CLI Variant Overlay

**Files:**
- Create: `_variants/cli/Makefile.overlay`
- Create: `_variants/cli/.github/workflows/ci.yml.overlay`

- [ ] **Step 1: Create `_variants/cli/Makefile.overlay`**

Empty overlay — base Makefile is sufficient for CLI projects.

```makefile
# No additional targets for CLI variant — base Makefile is sufficient.
```

- [ ] **Step 2: Create `_variants/cli/.github/workflows/ci.yml.overlay`**

Empty — base CI is sufficient.

```yaml
# No additional CI jobs for CLI variant — base CI is sufficient.
```

- [ ] **Step 3: Commit**

```bash
jj describe -m "feat: CLI variant overlay (base-only, no additions)"
```

---

### Task 10: Init Script

**Files:**
- Create: `init.sh`

- [ ] **Step 1: Create `init.sh`**

```bash
#!/usr/bin/env bash
set -euo pipefail

# Colors
RED='\033[0;31m'
GREEN='\033[0;32m'
BOLD='\033[1m'
NC='\033[0m'

echo -e "${BOLD}Project Template Init${NC}"
echo ""

# --- Step 1: Pick variant ---
echo "What kind of project?"
echo "  1) cli    — Go CLI/server"
echo "  2) react  — Go + embedded React SPA"
echo "  3) tui    — Go + Bubble Tea TUI"
echo ""
read -rp "> " variant_choice

case "$variant_choice" in
  1|cli)    VARIANT="cli" ;;
  2|react)  VARIANT="react" ;;
  3|tui)    VARIANT="tui" ;;
  *)
    echo -e "${RED}Invalid choice. Pick 1, 2, or 3.${NC}"
    exit 1
    ;;
esac

# --- Step 2: Module path ---
DIR_NAME=$(basename "$(pwd)")
DEFAULT_MODULE="github.com/zachthieme/${DIR_NAME}"

echo ""
echo -e "Module path: ${BOLD}${DEFAULT_MODULE}${NC}"
read -rp "Press enter to confirm, or type override: " module_override

if [ -n "$module_override" ]; then
  MODULE="$module_override"
else
  MODULE="$DEFAULT_MODULE"
fi

PROJECT="$DIR_NAME"
BINARY="$DIR_NAME"

echo ""
echo -e "Variant: ${GREEN}${VARIANT}${NC}"
echo -e "Module:  ${GREEN}${MODULE}${NC}"
echo -e "Binary:  ${GREEN}${BINARY}${NC}"
echo ""

# --- Step 3: Apply variant overlay ---
VARIANT_DIR="_variants/${VARIANT}"

if [ ! -d "$VARIANT_DIR" ]; then
  echo -e "${RED}Variant directory ${VARIANT_DIR} not found.${NC}"
  exit 1
fi

# Copy regular files from variant (not .overlay files)
find "$VARIANT_DIR" -type f ! -name '*.overlay' | while read -r src; do
  dest="${src#${VARIANT_DIR}/}"
  mkdir -p "$(dirname "$dest")"
  cp "$src" "$dest"
done

# Merge Makefile overlay: replace everything from marker comment onward
MAKEFILE_OVERLAY="${VARIANT_DIR}/Makefile.overlay"
if [ -f "$MAKEFILE_OVERLAY" ]; then
  overlay_content=$(cat "$MAKEFILE_OVERLAY")
  # Check if overlay has actual targets (not just comments)
  if echo "$overlay_content" | grep -q '^[a-zA-Z]'; then
    # Remove the base build/lint/ci targets that the overlay redefines
    # Then append overlay content at the marker
    sed -i '/^# --- variant targets below ---$/,$d' Makefile
    # Remove overridden targets from base before appending
    # For react: build, lint, ci are overridden
    if [ "$VARIANT" = "react" ]; then
      sed -i '/^build:$/,/^$/d' Makefile
      sed -i '/^lint:$/,/^$/d' Makefile
      sed -i '/^ci:/,/^$/d' Makefile
      # Add frontend to .PHONY
      sed -i 's/^\.PHONY:.*$/& frontend dev test-all typecheck e2e mutate/' Makefile
    fi
    echo "" >> Makefile
    echo "# --- variant targets ---" >> Makefile
    echo "" >> Makefile
    cat "$MAKEFILE_OVERLAY" >> Makefile
  fi
fi

# Merge .gitignore overlay: append to base
GITIGNORE_OVERLAY="${VARIANT_DIR}/.gitignore.overlay"
if [ -f "$GITIGNORE_OVERLAY" ]; then
  cat "$GITIGNORE_OVERLAY" >> .gitignore
fi

# Merge CI workflow overlay: append jobs
CI_OVERLAY="${VARIANT_DIR}/.github/workflows/ci.yml.overlay"
if [ -f "$CI_OVERLAY" ]; then
  overlay_content=$(cat "$CI_OVERLAY")
  if echo "$overlay_content" | grep -q '^  [a-zA-Z]'; then
    sed -i '/^# --- variant jobs below ---$/d' .github/workflows/ci.yml
    echo "" >> .github/workflows/ci.yml
    cat "$CI_OVERLAY" >> .github/workflows/ci.yml
  else
    sed -i '/^# --- variant jobs below ---$/d' .github/workflows/ci.yml
  fi
fi

# Handle release workflow overlay for react (add Node setup + frontend build)
RELEASE_OVERLAY="${VARIANT_DIR}/.github/workflows/release.yml.overlay"
if [ -f "$RELEASE_OVERLAY" ] && [ "$VARIANT" = "react" ]; then
  # Insert Node setup and frontend build steps before GoReleaser
  sed -i '/^# --- variant steps below ---$/d' .github/workflows/release.yml
  sed -i '/Run GoReleaser/i\
      - name: Set up Node\
        uses: actions/setup-node@v4\
        with:\
          node-version: "22"\
\
      - name: Build frontend\
        run: cd web \&\& npm ci \&\& npm run build\
' .github/workflows/release.yml
  # Also need to add Node setup to the lint job in CI for go:embed
  if [ -f .github/workflows/ci.yml ]; then
    sed -i '/golangci-lint-action/i\
      - uses: actions/setup-node@v4\
        with:\
          node-version: "22"\
      - name: Build frontend (needed for go:embed)\
        run: cd web \&\& npm ci \&\& npm run build' .github/workflows/ci.yml
  fi
fi

# For react variant, update the flake.nix source build to include frontend
if [ "$VARIANT" = "react" ]; then
  sed -i '/vendorHash = null;/a\
\
          nativeBuildInputs = [ pkgs.nodejs ];\
\
          preBuild = '"'"'\
            cd web \&\& npm ci \&\& npm run build \&\& cd ..\
          '"'"';' flake.nix
fi

# For react variant, update main.go to wire up frontend FS
if [ "$VARIANT" = "react" ]; then
  cat > main.go << 'MAINEOF'
package main

import "__MODULE__/cmd"

func main() {
	cmd.GetFrontendFS = getFrontendFS
	cmd.Execute()
}
MAINEOF

  # Add GetFrontendFS and --dev flag to cmd/serve.go
  sed -i '1,/^import/!b; /^import/,/)/{
    /\"io\/fs\"/!{/)/{i\
\t"io/fs"
    }}
  }' cmd/serve.go

  # Add the GetFrontendFS variable and --dev flag
  sed -i '/^var servePort int$/a\
var GetFrontendFS func() (fs.FS, error)\
var serveDev bool' cmd/serve.go

  # Add frontend serving and --dev flag registration
  sed -i '/api.RegisterRoutes/a\
\
\tif !serveDev {\
\t\tfrontendFS, err := GetFrontendFS()\
\t\tif err != nil {\
\t\t\treturn fmt.Errorf("loading frontend: %w", err)\
\t\t}\
\t\tmux.Handle("/", http.FileServer(http.FS(frontendFS)))\
\t}' cmd/serve.go

  sed -i '/rootCmd.Flags().IntVarP/a\
\trootCmd.Flags().BoolVar(\&serveDev, "dev", false, "dev mode (frontend served by Vite)")' cmd/serve.go

  # Update CLAUDE.md with react-specific commands and architecture
  cat >> CLAUDE.md << 'CLAUDEEOF'

### Frontend Commands

```bash
make frontend       # Build React frontend (web/dist/)
make dev            # Run Vite dev server + Go server concurrently
make typecheck      # TypeScript type check
make test-all       # Go + frontend tests
make e2e            # Playwright end-to-end tests
make mutate         # Stryker mutation testing
```

### Architecture Note

Single Go binary serving a React SPA via `go:embed`. Frontend source is in `web/src/`. The dev server proxies `/api` to the Go backend.

- `embed.go` — `//go:embed web/dist` for frontend assets
- `web/` — React frontend (Vite + TypeScript)
CLAUDEEOF

  # Update README.md with react-specific info
  sed -i 's/- Go 1.25+/- Go 1.25+\n- Node.js 22+/' README.md
  sed -i '/make build/a\make dev            # Start Vite + Go dev servers\nmake frontend       # Build just the frontend\nmake typecheck      # TypeScript check' README.md
  sed -i '/make fuzz/a\cd web \&\& npm test               # Frontend tests\ncd web \&\& npx playwright test    # E2E tests' README.md
fi

# For TUI variant, update main.go to launch the TUI
if [ "$VARIANT" = "tui" ]; then
  cat > main.go << 'MAINEOF'
package main

import "__MODULE__/cmd"

func main() {
	cmd.Execute()
}
MAINEOF

  # Replace serve.go with a TUI runner
  cat > cmd/serve.go << 'SERVEEOF'
package cmd

import (
	"fmt"
	"os"

	tea "github.com/charmbracelet/bubbletea"
	"github.com/spf13/cobra"
	"__MODULE__/internal/tui"
)

func runServe(cmd *cobra.Command, args []string) error {
	p := tea.NewProgram(tui.New())
	if _, err := p.Run(); err != nil {
		return fmt.Errorf("running TUI: %w", err)
	}
	return nil
}

func init() {
	// Add TUI-specific flags here.
	_ = os.Stderr // suppress unused import
}
SERVEEOF

  # Update CLAUDE.md architecture section
  cat >> CLAUDE.md << 'CLAUDEEOF'

### TUI

Uses Bubble Tea for the terminal UI.

- `internal/tui/app.go` — Bubble Tea model (Init, Update, View)
- `internal/tui/app_test.go` — TUI unit tests
CLAUDEEOF
fi

# --- Step 4: String replacements ---
echo "Applying string replacements..."

find . -type f \
  ! -path './.jj/*' \
  ! -path './.git/*' \
  ! -path './node_modules/*' \
  ! -path './_variants/*' \
  ! -name '*.png' \
  ! -name '*.jpg' \
  ! -name '*.gif' \
  ! -name '*.ico' \
  -print0 | xargs -0 sed -i \
    -e "s|__MODULE__|${MODULE}|g" \
    -e "s|__PROJECT__|${PROJECT}|g" \
    -e "s|__BINARY__|${BINARY}|g"

# --- Step 5: Cleanup ---
echo "Cleaning up scaffolding..."

rm -rf _variants
rm -f init.sh

# Remove the init target from Makefile
sed -i '/^init:$/,/^$/d' Makefile

# Install dependencies
echo "Installing dependencies..."
go mod tidy

if [ "$VARIANT" = "react" ]; then
  echo "Installing frontend dependencies..."
  cd web && npm install && cd ..
fi

if [ "$VARIANT" = "tui" ]; then
  echo "Adding Bubble Tea dependency..."
  go get github.com/charmbracelet/bubbletea
  go mod tidy
fi

# Initialize jj
echo "Initializing jj repository..."
if [ ! -d ".jj" ]; then
  jj git init --colocate
fi
jj describe -m "initial scaffold from project-template (${VARIANT})"

# --- Step 6: Done ---
echo ""
echo -e "${GREEN}${BOLD}Done!${NC} Project initialized as '${PROJECT}' (${VARIANT})."
echo ""
echo "Next steps:"
echo "  make build          — build the binary"
echo "  make test           — run tests"
echo "  make ci             — run full CI suite"

if [ "$VARIANT" = "react" ]; then
  echo "  make dev            — start dev servers"
  echo "  make e2e            — run E2E tests"
fi

if [ "$VARIANT" = "tui" ]; then
  echo "  make run            — run the TUI"
fi

echo ""
```

- [ ] **Step 2: Make `init.sh` executable**

Run: `chmod +x init.sh`

- [ ] **Step 3: Commit**

```bash
jj describe -m "feat: interactive init script — variant selection, overlay merge, string replacement"
```

---

### Task 11: Verification

- [ ] **Step 1: Test CLI variant init in a temp directory**

```bash
TMPDIR=$(mktemp -d)
cp -r /home/zach/code/project-template/* /home/zach/code/project-template/.* "$TMPDIR/" 2>/dev/null || true
cd "$TMPDIR"
echo -e "1\n\n" | ./init.sh
```

Expected: Script completes, `_variants/` and `init.sh` are gone, `go build -o testcli .` succeeds, `go test ./...` passes.

Run: `go build -o testcli . && go test ./... && rm testcli`
Expected: Build succeeds, 2 tests pass.

- [ ] **Step 2: Test React variant init in a temp directory**

```bash
TMPDIR=$(mktemp -d)
cp -r /home/zach/code/project-template/* /home/zach/code/project-template/.* "$TMPDIR/" 2>/dev/null || true
cd "$TMPDIR"
echo -e "2\n\n" | ./init.sh
```

Expected: Script completes, `web/` directory exists with `node_modules/`, `embed.go` exists at root, `go build` succeeds (after frontend build), `go test ./...` passes.

- [ ] **Step 3: Test TUI variant init in a temp directory**

```bash
TMPDIR=$(mktemp -d)
cp -r /home/zach/code/project-template/* /home/zach/code/project-template/.* "$TMPDIR/" 2>/dev/null || true
cd "$TMPDIR"
echo -e "3\n\n" | ./init.sh
```

Expected: Script completes, `internal/tui/` exists, `go build` succeeds, `go test ./...` passes (including TUI tests).

- [ ] **Step 4: Verify no __PLACEHOLDER__ strings remain after init**

After each variant init, run:
```bash
grep -r '__MODULE__\|__PROJECT__\|__BINARY__' --include='*.go' --include='*.yml' --include='*.yaml' --include='*.json' --include='*.md' --include='*.nix' --include='*.ts' --include='*.tsx' --include='*.html' . | grep -v '.jj/' | grep -v 'node_modules/'
```

Expected: No matches — all placeholders have been replaced.

- [ ] **Step 5: Verify CI workflow YAML is valid after each variant**

```bash
# Quick syntax check — YAML should parse without errors
python3 -c "import yaml; yaml.safe_load(open('.github/workflows/ci.yml'))"
python3 -c "import yaml; yaml.safe_load(open('.github/workflows/release.yml'))"
```

Expected: No errors.

- [ ] **Step 6: Clean up temp directories**

```bash
rm -rf "$TMPDIR"
```

- [ ] **Step 7: Final commit in project-template**

```bash
cd /home/zach/code/project-template
jj describe -m "feat: project-template — Go scaffold with cli/react/tui variants and interactive init"
```
