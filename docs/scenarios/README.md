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
