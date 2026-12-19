# Shadow Life Simulator — Persistence Milestone 3, Stage 3B Independent Review Report

**Module Under Review:** `src/ServerScriptService/Database/SaveMigrationRunner.luau`  
**Review Branch:** `review/stage-3b-artifacts`  
**Base Commit (`main` / `origin/main`):** `8dcc39a4d5fe57424468aa6804cb85249ff55097`  
**Target Repository:** `https://github.com/jainorki26gmailcom/ShadowLifeSimulator`  
**Generated:** `2026-12-19`  
**Stage 3C Status:** Not started  
**Production Code Status:** Uncommitted (`src/ServerScriptService/Database/` contains untracked Stage 3A and Stage 3B files; `main` untouched)

> **Verification Status Notice:** None of the 20 behavioral tests (`luau`) or 5 static toolchain checks (`stylua`, `selene`, `rojo sourcemap`, `luau-lsp`, `rojo build`) could execute inside the Antigravity standard sandbox because all Rokit CLI binaries returned `System.UnauthorizedAccessException: Access is denied` (exit code `1`). Per Stage 3B instructions, sandbox restrictions were **not** bypassed. **No test or static check is claimed as passed.**

---

## 1. Review Artifact Manifest & SHA-256 Integrity

All copied artifacts under `reviews/milestone-3/stage-3b/` were copied byte-for-byte verbatim from their original locations and verified via SHA-256.

| Artifact | Bytes | Lines | Last Modified (UTC) | SHA-256 (Original == Copy) |
| :--- | ---: | ---: | :--- | :--- |
| `SaveMigrationRunner.luau` | 17,619 | 511 | `2026-12-19T11:32:49.7763885Z` | `EC49DFAAC58AB413DAC8E5D399638ADC8ACD5EBCB132790F4A3324E7D58F1227` |
| `run_stage3b_tests.ps1` | 40,688 | 903 | `2026-12-19T11:33:41.6852293Z` | `1C284BDF0C8390B4CCE389468EED5B00E012EF1F1E5E1E2A673B59BFECF15881` |
| `stage3b_bundle.luau` | 219,411 | 6,113 | `2026-12-19T11:34:01.6063621Z` | `F6B9B556865FF061C622B6696C50FC3E4808273E2E4CDC675FA54CA145A221C2` |
| `REVIEW_REPORT.md` | *(this file)* | — | `2026-12-19` | *(recorded in commit report after creation)* |

**Additional verified integrity facts:**
- `stage3b_bundle.luau` contains byte-for-byte verbatim `SaveMigrationRunner.luau`: **`True`**
- Stage 3A files remain completely unchanged (verified by SHA-256 and timestamps):
  - `src/ServerScriptService/Database/SaveSerializer.luau`: `15,878` bytes, `489` lines, `2026-12-19T10:52:42.5580364Z`, SHA-256 `90CF32C6FC53D347D0AE695701F580428AD30263F7F7C7090553775B56D6D18D`
  - `src/ServerScriptService/Database/ServerSaveValidator.luau`: `63,743` bytes, `1,710` lines, `2026-12-19T11:18:39.0960979Z`, SHA-256 `74AB868492FC24F4B7D6ECD7E89A6C1FC23DAFD06EBD93A71F74C4DFCB87A8AC`
- Read-only line-length check on `SaveMigrationRunner.luau`: `511` lines total, **0 lines over 100 characters** (does **not** replace `stylua`).

---

## 2. Implementation Summary — `SaveMigrationRunner.luau`

### Dependencies (Strict Approved DAG)
- `ReplicatedStorage.Shared.Constants.SchemaConstants`
- `ReplicatedStorage.Shared.Types.CommonTypes`
- `ReplicatedStorage.Shared.Utilities.DeepCopyUtility`
- `ServerScriptService.Database.SaveSerializer`
- `ServerScriptService.Database.ServerSaveValidator`

No DataStore services, no `HttpService`, no `os.clock` / `os.time` / `DateTime` / `math.random`, no yielding, and no external side effects. Begins with `--!strict` and exports `table.freeze(SaveMigrationRunner)`.

### Exported Types

```luau
export type MigrationStepFn = (workingEnvelope: { [unknown]: unknown }) -> unknown
export type MigrationRegistry = { [number]: MigrationStepFn }

export type MigrationStatus =
    | "AlreadyCurrent"
    | "Migrated"
    | "UninitializedSkipped"
    | "CorruptData"
    | "UnsupportedSchemaVersion"
    | "FutureSchemaVersion"
    | "MissingMigrationStep"
    | "MigrationFailed"
    | "PostValidationFailed"

export type MigrationResult = {
    success: boolean,
    status: MigrationStatus,
    sourceVersion: number?,
    targetVersion: number,
    wasMigrated: boolean,
    stepsApplied: number,
    envelope: unknown?,
    issues: { CommonTypes.ValidationIssue },
    errorMessage: string?,
}

export type PostValidatorFn = (migrated: unknown) -> CommonTypes.ValidationReport
```

### Exported Functions

1. **`SaveMigrationRunner.MigrateWithRegistry(rawEnvelope: unknown, registry: MigrationRegistry, targetCurrentVersion: number, targetMinSupported: number, postValidator: PostValidatorFn?): MigrationResult`**
   - Validates programmer/config arguments eagerly (`error(..., 2)` on invalid `targetMinSupported`, `targetCurrentVersion`, `targetCurrentVersion < targetMinSupported`, non-table or metatable-bearing `registry`, or non-function `postValidator`). Both version bounds must be finite positive safe integers (`1 <= v <= 9007199254740991`).
   - Runs `SaveSerializer.CheckDataStoreSafe(rawEnvelope)` iteratively **before** classifying version, cloning, or calling any migration step.
   - Classifies version via `ServerSaveValidator.ClassifyEnvelopeSchemaVersion(rawEnvelope, targetCurrentVersion, targetMinSupported)`.
   - Deep-copies `rawEnvelope` into `working` via `DeepCopyUtility.DeepCopy` so caller inputs are strictly isolated (including on `"AlreadyCurrent"`).
   - When `status == "SupportedCurrent"`, runs `postValidator(working)` inside `pcall` if supplied; on success returns `AlreadyCurrent`, `wasMigrated = false`, `stepsApplied = 0`, `envelope = working`.
   - When `status == "NeedsMigration"` (`targetMinSupported <= sourceVersion < targetCurrentVersion`):
     - Pre-checks and snapshots the entire `v -> v + 1` chain (`plannedSteps`) before executing any step so incomplete chains abort with `stepsApplied = 0` and mid-run mutations to `registry` cannot alter the planned execution sequence.
     - Runs each step inside `pcall(stepFn, working)`.
     - Requires each step output to be a table, pass `SaveSerializer.CheckDataStoreSafe(stepResult)`, and set `schemaVersion == v + 1` strictly (rejecting unbumped, skipped, downgraded, or non-integer versions).
     - Re-clones `working = DeepCopyUtility.DeepCopy(stepResult)` after every step to eliminate mutable subtable aliasing across steps.
     - Runs `postValidator(working)` inside `pcall` if provided; rejects malformed/metatable-bearing/sparse `ValidationReport` outputs and empty-issue failures cleanly.
     - On success returns `status = "Migrated"`, `wasMigrated = true`, `stepsApplied = targetCurrentVersion - sourceVersion`, `envelope = working`.

2. **`SaveMigrationRunner.MigrateEnvelopeIfNeeded(rawEnvelope: unknown): MigrationResult`**
   - Calls `MigrateWithRegistry` with module-local `DEFAULT_MIGRATION_REGISTRY = table.freeze({})`, `SchemaConstants.CURRENT_SCHEMA_VERSION` (`1`), `SchemaConstants.MIN_SUPPORTED_SCHEMA_VERSION` (`1`), and `ServerSaveValidator.ValidateEnvelope`.

### Migration Version Sequence & Historical Transforms
- Authoritative constants in `src/ReplicatedStorage/Shared/Constants/SchemaConstants.luau`:
  - `CURRENT_SCHEMA_VERSION = 1`
  - `MIN_SUPPORTED_SCHEMA_VERSION = 1`
- **Zero historical production schema versions exist today.** There is **no** `v0 -> v1` production migration.
- Synthetic multi-step migrations (`v1 -> v2 -> v3`, etc.) are supported strictly through `MigrateWithRegistry` for testing and future version upgrades.

### Failure Behavior & Issue Codes
Every failure returns `success = false`, `wasMigrated = false`, `envelope = nil`, a non-empty `issues` array, and a non-empty `errorMessage`:

| Failure Condition | `status` | Issue `code` | `stepsApplied` |
| :--- | :--- | :--- | :--- |
| Invalid `targetMinSupported`, `targetCurrentVersion`, `registry`, or `postValidator` | *(throws via `error(..., 2)`)* | — | — |
| Unsafe raw envelope (cycle, metatable, `NaN`/`Inf`, invalid UTF-8, unsupported type, mixed keys, sparse array, depth > 64, nodes > 100,000) | `"CorruptData"` | `preSafety.errorCode` (fallback `"UnsafePayload"`) | `0` |
| Missing/non-table/non-integer/non-finite `schemaVersion` (including `nil`) | `"CorruptData"` | `classification.issue.code` (`"InvalidType"` / `"CorruptSchemaVersion"`) | `0` |
| `schemaVersion < targetMinSupported` | `"UnsupportedSchemaVersion"` | `"UnsupportedSchemaVersion"` | `0` |
| `schemaVersion > targetCurrentVersion` | `"FutureSchemaVersion"` | `"FutureSchemaVersion"` | `0` |
| Missing or non-function step in `sourceVersion .. targetCurrentVersion - 1` | `"MissingMigrationStep"` | `"MissingMigrationStep"` | `0` |
| Step function threw an error | `"MigrationFailed"` | `"MigrationStepError"` | steps completed prior |
| Step returned non-table (`nil`, primitive, etc.) | `"MigrationFailed"` | `"InvalidMigrationOutput"` | steps completed prior |
| Step returned unsafe table (cycle, metatable, `NaN`, invalid UTF-8, etc.) | `"MigrationFailed"` | `stepSafety.errorCode` (fallback `"UnsafeMigrationOutput"`) | steps completed prior |
| Step returned `schemaVersion ~= v + 1` | `"MigrationFailed"` | `"InvalidStepSchemaVersion"` | steps completed prior |
| `postValidator` threw an error | `"PostValidationFailed"` | `"PostValidatorError"` | `0` or total steps |
| `postValidator` returned invalid/metatable/sparse report | `"PostValidationFailed"` | `"InvalidPostValidatorReport"` | `0` or total steps |
| `postValidator` returned `isValid = false` with empty `issues` | `"PostValidationFailed"` | `"PostValidationFailed"` | `0` or total steps |
| `postValidator` returned `isValid = false` with `issues` | `"PostValidationFailed"` | copied validator issues | `0` or total steps |

> Note on `"UninitializedSkipped"`: Retained in the exported `MigrationStatus` union to match the approved L5 contract for callers handling `StoredPlayerRecord` wrappers (`recordState == "Uninitialized"`, `envelope == nil`). Passing `nil` directly as an envelope fails closed with `status = "CorruptData"`.

---

## 3. Behavioral Test Harness & Execution Status

- **Harness:** `run_stage3b_tests.ps1` (bundled verbatim modules + tests to `stage3b_bundle.luau`, UTF-8 without BOM; bundle step exited `0`).
- **Execution totals:** **0 passed, 0 failed, 20 NOT EXECUTED** (blocked by sandbox `System.UnauthorizedAccessException: Access is denied` when launching `luau`).

| # | Test Name | Execution Status |
| ---: | :--- | :--- |
| 1 | `SMR-01 Production v1 envelope returns AlreadyCurrent with isolated deep copy` | NOT EXECUTED (sandbox blocked) |
| 2 | `SMR-02 Production rejects unsupported historical versions (v0, negative)` | NOT EXECUTED (sandbox blocked) |
| 3 | `SMR-03 Production rejects future schema versions (v2, v99)` | NOT EXECUTED (sandbox blocked) |
| 4 | `SMR-04 Production rejects malformed schema versions and non-table envelopes` | NOT EXECUTED (sandbox blocked) |
| 5 | `SMR-05 Production MigrateEnvelopeIfNeeded rejects invalid v1 envelope via post-validation` | NOT EXECUTED (sandbox blocked) |
| 6 | `SMR-06 Synthetic v1 -> v2 single-step migration succeeds` | NOT EXECUTED (sandbox blocked) |
| 7 | `SMR-07 Multi-version v1 -> v2 -> v3 executes strictly sequentially without yielding` | NOT EXECUTED (sandbox blocked) |
| 8 | `SMR-08 Migration preserves Chronicles, AncestorArchive, Lineage, Knowledge, and SocialLinks` | NOT EXECUTED (sandbox blocked) |
| 9 | `SMR-09 Input immutability on success and mid-chain failure` | NOT EXECUTED (sandbox blocked) |
| 10 | `SMR-10 Stepwise isolation prevents cross-step aliasing and mid-run registry mutation` | NOT EXECUTED (sandbox blocked) |
| 11 | `SMR-11 Determinism: repeated migrations produce deeply equivalent results and idempotent re-run` | NOT EXECUTED (sandbox blocked) |
| 12 | `SMR-12 Missing migration step aborts before executing any step` | NOT EXECUTED (sandbox blocked) |
| 13 | `SMR-13 Bad step outputs fail closed (nil, primitive, unbumped, skipped, downgraded, non-integer)` | NOT EXECUTED (sandbox blocked) |
| 14 | `SMR-14 Unsafe step outputs fail closed without invoking metamethods` | NOT EXECUTED (sandbox blocked) |
| 15 | `SMR-15 Unknown or ambiguous historical fields fail safely rather than being discarded` | NOT EXECUTED (sandbox blocked) |
| 16 | `SMR-16 Post-validation failure handling (invalid, empty issues, throw, malformed report)` | NOT EXECUTED (sandbox blocked) |
| 17 | `SMR-17 Unsafe raw inputs fail closed with zero migration steps and zero metamethod calls` | NOT EXECUTED (sandbox blocked) |
| 18 | `SMR-18 Invalid config, registry, or postValidator arguments throw clear errors` | NOT EXECUTED (sandbox blocked) |
| 19 | `SMR-19 Custom minSupported/current bounds classify v1 unsupported, v4 future, v2->v3 migrated` | NOT EXECUTED (sandbox blocked) |
| 20 | `SMR-20 Frozen registry and frozen rawEnvelope succeed without mutation` | NOT EXECUTED (sandbox blocked) |

---

## 4. Static Verification Results (Standard Sandbox — No Bypass Used)

All six Rokit tool invocations failed inside the standard sandbox with exit code `1` and `System.UnauthorizedAccessException: Access is denied`.

| # | Exact Command | Exit Code | Exact Error |
| ---: | :--- | ---: | :--- |
| 1 | `luau C:\Users\kamal\.gemini\antigravity\brain\7c73d37b-7f97-44df-bc3e-cf1ea6b49db8\scratch\stage3b_bundle.luau` | `1` | `Access is denied` (`System.UnauthorizedAccessException`) |
| 2 | `stylua --check src/` | `1` | `Access is denied` (`System.UnauthorizedAccessException`) |
| 3 | `selene src/` | `1` | `Access is denied` (`System.UnauthorizedAccessException`) |
| 4 | `rojo sourcemap default.project.json -o sourcemap.json` | `1` | `Access is denied` (`System.UnauthorizedAccessException`) |
| 5 | `luau-lsp analyze --sourcemap=sourcemap.json --definitions:@roblox="C:\Users\kamal\AppData\Local\Temp\pre_b1a_ws_check3\globalTypes.d.luau" src/` | `1` | `Access is denied` (`System.UnauthorizedAccessException`) |
| 6 | `rojo build default.project.json -o build/ShadowLifeSimulator.rbxlx` | `1` | `Access is denied` (`System.UnauthorizedAccessException`) |

**Recommended external verification commands (ordinary Windows PowerShell from project root):**
```powershell
luau reviews\milestone-3\stage-3b\stage3b_bundle.luau
stylua --check src/
selene src/
rojo sourcemap default.project.json -o sourcemap.json
luau-lsp analyze --sourcemap=sourcemap.json --definitions:@roblox="C:\Users\kamal\AppData\Local\Temp\pre_b1a_ws_check3\globalTypes.d.luau" src/
rojo build default.project.json -o build/ShadowLifeSimulator.rbxlx
```

---

## 5. Git Baseline Status (Before Review Branch Commit)

- **Origin:** `https://github.com/jainorki26gmailcom/ShadowLifeSimulator.git`
- **`main` & `origin/main` HEAD:** `8dcc39a4d5fe57424468aa6804cb85249ff55097` (`Finalize persistence data store adapters`)
- **Pre-existing untracked production files (intentionally NOT committed to this review branch):**
  ```text
  ?? src/ServerScriptService/Database/SaveMigrationRunner.luau
  ?? src/ServerScriptService/Database/SaveSerializer.luau
  ?? src/ServerScriptService/Database/ServerSaveValidator.luau
  ```
- **`git diff --stat` on tracked files:** *(empty — zero tracked files modified)*
- **Review branch created:** `review/stage-3b-artifacts` containing **only** the four files under `reviews/milestone-3/stage-3b/`.

---

## 6. Known Limitations

1. **All 20 behavioral tests and all 5 static checks are unexecuted** in the sandbox environment (`Access is denied` on Rokit binaries). Independent verification must run them in ordinary Windows PowerShell or live Roblox Studio.
2. **No historical production schemas exist yet:** While `MIN_SUPPORTED_SCHEMA_VERSION == CURRENT_SCHEMA_VERSION == 1`, `SaveMigrationRunner` cannot independently distinguish known vs. unknown fields of hypothetical future historical schemas; each future step registered in `DEFAULT_MIGRATION_REGISTRY` must explicitly reject unknown/ambiguous historical fields rather than discarding them, while `ServerSaveValidator.ValidateEnvelope` enforces strict allowed-key sets on the current schema.
3. **Duplicate `CheckDataStoreSafe` scan on current-schema validation:** `MigrateWithRegistry` runs `SaveSerializer.CheckDataStoreSafe` before classifying/cloning, and `ServerSaveValidator.ValidateEnvelope` runs it again (same known Stage 3A limitation, left untouched to avoid modifying Stage 3A files).
4. **Live Roblox Studio verification pending:** Module `require` resolution under `ServerScriptService`/`ReplicatedStorage`, live `Instance`/userdata safety behavior, and memory/CPU cost of deep-cloning near-limit (`~3.5 MiB`) multi-step migrations have not yet been tested inside Roblox Studio.
5. **External Roblox definitions file:** `luau-lsp analyze` references `C:\Users\kamal\AppData\Local\Temp\pre_b1a_ws_check3\globalTypes.d.luau` outside the repository.
6. **`extractSafeIssues` iteration bound:** A misbehaving custom `postValidator` returning a `ValidationReport.issues` table with an arbitrarily large number of keys is iterated completely (production `ServerSaveValidator.ValidateEnvelope` returns bounded real issues).
