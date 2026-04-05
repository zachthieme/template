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
