#!/usr/bin/env bash
set -euo pipefail

# ── Colors ───────────────────────────────────────────────────────────
bold=$(tput bold 2>/dev/null || true)
reset=$(tput sgr0 2>/dev/null || true)
green=$(tput setaf 2 2>/dev/null || true)
cyan=$(tput setaf 6 2>/dev/null || true)
yellow=$(tput setaf 3 2>/dev/null || true)

info()  { printf '%s==>%s %s\n' "$green"  "$reset" "$1"; }
warn()  { printf '%s==>%s %s\n' "$yellow" "$reset" "$1"; }
step()  { printf '  %s->%s %s\n' "$cyan"  "$reset" "$1"; }

# ── Variant selection ────────────────────────────────────────────────
printf '\n%sChoose a project variant:%s\n\n' "$bold" "$reset"
printf '  1) cli   — Pure CLI / HTTP server (default)\n'
printf '  2) react — Go backend + React SPA (go:embed)\n'
printf '  3) tui   — Terminal UI with Bubble Tea\n\n'
printf 'Enter 1/2/3 [1]: '
read -r variant_choice
variant_choice="${variant_choice:-1}"

case "$variant_choice" in
  1|cli)   variant="cli"   ;;
  2|react) variant="react" ;;
  3|tui)   variant="tui"   ;;
  *)
    echo "ERROR: invalid choice '$variant_choice'. Expected 1, 2, or 3." >&2
    exit 1
    ;;
esac

info "Selected variant: $variant"

# ── Project naming ───────────────────────────────────────────────────
default_project="$(basename "$(pwd)")"

printf '\nProject name [%s]: ' "$default_project"
read -r project_name
project_name="${project_name:-$default_project}"

# Binary name = project name (lowercase, hyphens ok)
binary_name="$project_name"

default_module="github.com/zachthieme/${project_name}"
printf 'Go module path [%s]: ' "$default_module"
read -r module_path
module_path="${module_path:-$default_module}"

info "Project: $project_name"
info "Module:  $module_path"
info "Binary:  $binary_name"

# ── Apply variant overlay ────────────────────────────────────────────
variant_dir="_variants/$variant"

if [ ! -d "$variant_dir" ]; then
  echo "ERROR: variant directory '$variant_dir' not found." >&2
  exit 1
fi

info "Applying $variant variant..."

# Process all files in the variant directory — copy non-overlay, non-append files
while IFS= read -r -d '' src; do
  rel="${src#"$variant_dir"/}"

  # Skip overlay and append files — handled separately below
  case "$rel" in
    *.overlay|*.append) continue ;;
  esac

  dest="$rel"
  dest_dir="$(dirname "$dest")"
  [ "$dest_dir" != "." ] && mkdir -p "$dest_dir"

  step "Copy $rel"
  cp "$src" "$dest"

done < <(find "$variant_dir" -type f -print0)

# ── Apply .overlay files ─────────────────────────────────────────────

# has_content: returns 0 if file has non-comment, non-blank lines
has_content() {
  grep -qvE '^\s*#|^\s*$' "$1"
}

while IFS= read -r -d '' overlay; do
  rel="${overlay#"$variant_dir"/}"
  target="${rel%.overlay}"

  if ! has_content "$overlay"; then
    step "Skip $rel (comments only)"
    # Remove variant markers from target if present
    if [ -f "$target" ]; then
      sed -i '/^# --- variant \(jobs\|steps\|targets\) below ---$/d' "$target"
    fi
    continue
  fi

  step "Apply overlay $rel -> $target"

  case "$target" in
    Makefile)
      # Extract target names from overlay (space-separated)
      overlay_targets=$(grep -E '^[a-zA-Z0-9_-]+:' "$overlay" | sed 's/:.*//' | sort -u | tr '\n' ' ')

      # Remove overridden targets from base Makefile using awk
      if [ -n "$overlay_targets" ]; then
        cp "$target" "${target}.bak"
        awk -v targets="$overlay_targets" '
          BEGIN { n = split(targets, t, / /); for (i = 1; i <= n; i++) if (t[i] != "") skip[t[i]] = 1 }
          /^[a-zA-Z0-9_-]+:/ {
            name = $0; sub(/:.*/, "", name)
            if (name in skip) { skipping = 1; next }
          }
          skipping && /^\t/ { next }
          skipping { skipping = 0 }
          { print }
        ' "${target}.bak" > "$target"
        rm -f "${target}.bak"

        # Remove overridden names from .PHONY line (only)
        for tgt in $overlay_targets; do
          sed -i "/^\.PHONY:/s/\b${tgt}\b//" "$target"
        done
        # Add overlay targets to .PHONY and clean up spacing
        sed -i "s/^\.PHONY:.*$/& ${overlay_targets}/" "$target"
        sed -i '/^\.PHONY:/s/  \+/ /g; /^\.PHONY:/s/ $//' "$target"
      fi

      # Remove the variant marker line
      sed -i '/^# --- variant targets below ---$/d' "$target"

      # Append overlay content
      printf '\n' >> "$target"
      cat "$overlay" >> "$target"
      ;;

    .gitignore)
      cat "$overlay" >> "$target"
      ;;

    .github/workflows/ci.yml)
      # Remove the marker and append job definitions
      sed -i '/^# --- variant jobs below ---$/d' "$target"
      printf '\n' >> "$target"
      cat "$overlay" >> "$target"
      ;;

    .github/workflows/release.yml)
      # The release overlay has a "# RELEASE_EXTRA_SETUP:" header.
      # Strip it, then insert the remaining lines before "Run GoReleaser".
      tmpfile=$(mktemp)
      grep -v '^# RELEASE_EXTRA_SETUP:' "$overlay" > "$tmpfile"

      cp "$target" "${target}.bak"
      awk '
        BEGIN { while ((getline line < "'"$tmpfile"'") > 0) buf = buf line "\n" }
        /- name: Run GoReleaser/ { printf "%s\n", buf }
        { print }
      ' "${target}.bak" > "$target"
      rm -f "${target}.bak" "$tmpfile"

      # Remove the variant marker
      sed -i '/^# --- variant steps below ---$/d' "$target"
      ;;

    *)
      warn "Unknown overlay target: $target (appending)"
      cat "$overlay" >> "$target"
      ;;
  esac

done < <(find "$variant_dir" -name '*.overlay' -type f -print0)

# ── Apply .append files ──────────────────────────────────────────────
while IFS= read -r -d '' appendfile; do
  rel="${appendfile#"$variant_dir"/}"
  target="${rel%.append}"

  if [ ! -f "$target" ]; then
    warn "Append target '$target' not found, skipping $rel"
    continue
  fi

  step "Append $rel -> $target"
  cat "$appendfile" >> "$target"

done < <(find "$variant_dir" -name '*.append' -type f -print0)

# ── React-specific modifications ─────────────────────────────────────
if [ "$variant" = "react" ]; then
  info "Applying React-specific modifications..."

  # Add Node setup + frontend build to ci.yml lint job (before golangci-lint-action)
  step "Add Node setup to CI lint job"
  ci_file=".github/workflows/ci.yml"
  cp "$ci_file" "${ci_file}.bak"
  awk '
    /golangci\/golangci-lint-action/ {
      print "      - uses: actions/setup-node@v4"
      print "        with:"
      print "          node-version: \"22\""
      print "      - name: Build frontend"
      print "        run: cd web && npm ci && npm run build"
    }
    { print }
  ' "${ci_file}.bak" > "$ci_file"
  rm -f "${ci_file}.bak"

  # Add nativeBuildInputs and preBuild to flake.nix (after vendorHash = null;)
  step "Update flake.nix for frontend build"
  flake_file="flake.nix"
  cp "$flake_file" "${flake_file}.bak"
  awk '
    /vendorHash = null;/ {
      print
      print ""
      print "          nativeBuildInputs = [ pkgs.nodejs ];"
      print "          preBuild = '"'"''"'"'"
      print "            cd web && npm ci && npm run build && cd .."
      print "          '"'"''"'"';"
      next
    }
    { print }
  ' "${flake_file}.bak" > "$flake_file"
  rm -f "${flake_file}.bak"

fi

# ── String replacements ──────────────────────────────────────────────
info "Replacing placeholders..."

# Find all text files, excluding dirs that shouldn't be touched
while IFS= read -r -d '' file; do
  # Skip binary files
  if file "$file" | grep -qE 'binary|executable|image|archive'; then
    continue
  fi

  if grep -qlE '__MODULE__|__PROJECT__|__BINARY__' "$file" 2>/dev/null; then
    sed -i "s|__MODULE__|${module_path}|g" "$file"
    sed -i "s|__PROJECT__|${project_name}|g" "$file"
    sed -i "s|__BINARY__|${binary_name}|g" "$file"
    step "Replaced placeholders in $file"
  fi
done < <(find . -type f \
  -not -path './.jj/*' \
  -not -path './.git/*' \
  -not -path './node_modules/*' \
  -not -path './web/node_modules/*' \
  -not -path './_variants/*' \
  -print0)

# ── Generate project README ──────────────────────────────────────────
info "Generating README.md..."

cat > README.md << READMEEOF
# ${project_name}

TODO: Add project description.

## Install

### Nix

\`\`\`
nix run github:zachthieme/${project_name}
nix profile install github:zachthieme/${project_name}
\`\`\`

### Build from source

\`\`\`
git clone https://github.com/zachthieme/${project_name}.git
cd ${project_name}
make build
\`\`\`

### Requirements (build only)

- Go 1.25+$([ "$variant" = "react" ] && printf '\n- Node.js 22+')

## Quick Start

\`\`\`
./${binary_name}
./${binary_name} -p 3000
\`\`\`

## Development

\`\`\`
make build          # Build the binary
make test           # Run tests with race detector
make lint           # Lint
make ci             # Full CI suite
make clean          # Remove build artifacts
\`\`\`
$([ "$variant" = "react" ] && cat << 'REACTBLOCK'

### Frontend

```
make frontend                   # Build React frontend
make dev                        # Vite + Go dev servers
make typecheck                  # TypeScript check
cd web && npm test              # Frontend tests
cd web && npx playwright test   # E2E tests
```
REACTBLOCK
)
$([ "$variant" = "tui" ] && cat << 'TUIBLOCK'

### TUI

```
make run                        # Launch the TUI
```
TUIBLOCK
)

### Testing

\`\`\`
go test ./...                   # All Go tests
make check-scenarios            # Verify scenario contract coverage
make bench                      # Benchmarks
make fuzz                       # Fuzz testing$([ "$variant" = "react" ] && printf '\ncd web && npm test              # Frontend tests\ncd web && npx playwright test   # E2E tests')
\`\`\`
READMEEOF

# ── Cleanup ──────────────────────────────────────────────────────────
info "Cleaning up..."

step "Remove _variants/"
rm -rf _variants/

step "Remove template design docs"
rm -rf docs/superpowers/specs/ docs/superpowers/plans/

step "Remove init.sh"
rm -f init.sh

step "Remove init target from Makefile"
# Remove the init target block (target line + recipe lines)
awk '
  /^init:/ { skipping = 1; next }
  skipping && /^\t/ { next }
  skipping { skipping = 0 }
  { print }
' Makefile > Makefile.tmp && mv Makefile.tmp Makefile

# Remove 'init' from the .PHONY line and clean up spacing
sed -i 's/\binit\b//; s/  \+/ /g; s/ ,/,/g; s/, /,/g' Makefile

# ── Install dependencies ─────────────────────────────────────────────
info "Installing dependencies..."

case "$variant" in
  cli)
    step "go mod tidy"
    go mod tidy
    ;;
  react)
    step "go mod tidy"
    go mod tidy
    step "npm install (web/)"
    ( cd web && npm install )
    ;;
  tui)
    step "go get github.com/charmbracelet/bubbletea"
    go get github.com/charmbracelet/bubbletea
    step "go mod tidy"
    go mod tidy
    ;;
esac

# ── Initialize version control ──────────────────────────────────────
info "Initializing version control..."

if [ ! -d ".jj" ]; then
  step "jj git init --colocate"
  jj git init --colocate
fi

step "Recording initial commit"
jj describe -m "initial scaffold from project-template ($variant)"

# ── Done ─────────────────────────────────────────────────────────────
printf '\n%s%s is ready!%s\n\n' "$bold" "$project_name" "$reset"
printf 'Next steps:\n'
printf '  1. Update CLAUDE.md with your project description\n'
printf '  2. Update README.md with your project description\n'

case "$variant" in
  cli)
    printf '  3. make build && ./%s\n' "$binary_name"
    ;;
  react)
    printf '  3. make dev        # Start dev servers\n'
    printf '     make build      # Production build\n'
    ;;
  tui)
    printf '  3. make run        # Launch TUI\n'
    printf '     make build      # Build binary\n'
    ;;
esac

printf '  4. Write your first scenario in docs/scenarios/\n'
printf '  5. jj new && jj describe -m "feat: ..." to start developing\n\n'
