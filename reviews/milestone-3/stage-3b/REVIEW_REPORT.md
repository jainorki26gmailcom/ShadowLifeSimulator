# Shadow Life Simulator — Persistence Milestone 3, Stage 3B Independent Review Report (Corrections Pass)

**Module Under Review:** `src/ServerScriptService/Database/SaveMigrationRunner.luau`  
**Correction Branch:** `review/stage-3b-corrections` (branched from `review/stage-3b-artifacts` at `9946c78134d7b9dda9c478afcafe8deda957f5a2`)  
**Preserved Original Review Branch:** `review/stage-3b-artifacts` (`9946c78134d7b9dda9c478afcafe8deda957f5a2`, untouched)  
**Base Commit (`main` / `origin/main`):** `8dcc39a4d5fe57424468aa6804cb85249ff55097` (untouched)  
**Target Repository:** `https://github.com/jainorki26gmailcom/ShadowLifeSimulator`  
**Generated:** `2026-12-19`  
**Stage 3B Approval Status:** **NOT APPROVED — pending external verification and independent review**  
**Stage 3C Status:** Not started

> **Verification Status Notice:** None of the 24 behavioral tests (`luau`) or 5 static toolchain checks (`stylua`, `selene`, `rojo sourcemap`, `luau-lsp`, `rojo build`) could execute inside the Antigravity standard sandbox because all Rokit CLI binaries returned `System.UnauthorizedAccessException: Access is denied` (exit code `1`). Per Stage 3B instructions, sandbox restrictions were **not** bypassed. **No test or static check is claimed as passed.**

---

## 1. Corrections Applied in This Pass

### 1.1 Resolved `UninitializedSkipped`
- **Investigation:** Searched the entire `src/` tree; `"UninitializedSkipped"` appeared nowhere outside `SaveMigrationRunner.luau`. In the approved architecture review, both `MigrateWithRegistry` and `MigrateEnvelopeIfNeeded` accept `rawEnvelope: unknown` (never `StoredPlayerRecord`), and `nil` passed directly as an envelope is explicitly required to fail closed as `"CorruptData"`.
- **Decision:** **Removed `"UninitializedSkipped"` from `MigrationStatus`** in `SaveMigrationRunner.luau` and documented the API boundary in the module header comment: wrapper-level skipping for `StoredPlayerRecord.recordState == "Uninitialized"` with `envelope == nil` belongs in the caller layer (`PlayerSaveQueue` / `PersistenceService`, Stage 4+). Passing `nil`, `{}`, or `{ recordState = "Uninitialized" }` directly to `SaveMigrationRunner` fails closed with `status = "CorruptData"` (never silently treated as valid or skipped).
- **Dependencies:** Zero new dependencies introduced (`PersistenceTypes.luau` and `PersistenceConfig.luau` untouched).

### 1.2 Bounded `extractSafeIssues()`
- Introduced `MAX_EXTRACTED_ISSUES = 256` (also exported as `SaveMigrationRunner.MAX_EXTRACTED_ISSUES = 256`, matching `SaveSerializer`'s convention).
- Updated the key-scanning loop to increment `count` and **immediately abort at entry `MAX_EXTRACTED_ISSUES + 1`**, returning a distinct structured code `"PostValidatorIssueLimitExceeded"` and clear message `"Post-validator report.issues exceeded maximum allowed count (256)."` (mapped to `status = "PostValidationFailed"`, `envelope = nil`).
- Preserved positive safe integer key validation, contiguous dense-array check (`count ~= maxIndex`, rejecting huge-index sparse arrays in O(1)), and metatable rejection across `report`, `report.issues`, and each `report.issues[i]` entry without invoking `__iter` or `__index`.
- Production validator compatibility preserved (`ServerSaveValidator.ValidateEnvelope` returns bounded real issues).

### 1.3 Portable, Reproducible Test Harness (`run_stage3b_tests.ps1`)
- Removed all hardcoded Antigravity and user-specific paths (`HARDCODED_PATH_HITS = 0` verified).
- Resolves `-RepoRoot` automatically from `$PSScriptRoot` (3 levels up) or current working directory if `default.project.json` is present.
- Creates a unique temporary directory under `[System.IO.Path]::GetTempPath()` (`ShadowLifeSimulator_Stage3B_<guid>`), writes `stage3b_bundle.luau` (UTF-8 without BOM), optionally writes `-OutputBundlePath`, runs `luau` unless `-BundleOnly` is specified (propagating nonzero `$LASTEXITCODE` on failure), and removes **only** its own temporary directory in `finally` (`TEMP_LEFTOVERS = 0` verified).
- Verified byte-for-byte reproducibility: generating a second bundle to a separate temp path produced identical SHA-256 `43543644BD648C41A5FC931BEB800D667843A3B1BAAC1B21CB91BF0C47A8B6B5` (`BUNDLE_REPRODUCIBLE = True`).

### 1.4 Existing Test Suite Audit & New Tests
- Reviewed all 20 existing tests (`SMR-01`–`SMR-20`); tightened assertions in:
  - `SMR-04`: explicitly verifies `hasIssueCode(nilRes, "InvalidType")` and non-empty `errorMessage`.
  - `SMR-09`: adds success-path input immutability checks alongside mid-chain failure immutability.
  - `SMR-10`: asserts `capturedFromStep1 ~= res.envelope` and `capturedFromStep1.sharedSub ~= res.envelope.sharedSub`.
  - `SMR-11`: asserts identical `status`, `stepsApplied`, and `wasMigrated` across repeated runs.
  - `SMR-12`: asserts `hasIssueCode(r2, "MissingMigrationStep")`.
  - `SMR-16`: asserts non-empty `errorMessage` across all 5 subcases.
  - `SMR-20`: asserts `rCurrent.envelope ~= frozenEnv`, `not table.isfrozen(rCurrent.envelope)`, and frozen inputs remain frozen.
- Updated summary output to `SUMMARY: %d passed, %d failed, %d total` (`error(...)` on any failure ensures nonzero exit).
- Added 4 targeted tests (`SMR-21`–`SMR-24`): exact max `256` issues, oversized `257` & `50000` issues, sparse/huge-sparse/invalid-key/metatable-bearing report/issues/entries, and wrapper-like `Uninitialized`/`{}`/`nil` failing closed as `CorruptData`.
- All tests execute verbatim production source files bundled from `src/` (`SMR_VERBATIM_IN_BUNDLE = True`).

---

## 2. Review Artifact Manifest & SHA-256 Integrity

| Artifact | Bytes | Lines | Last Modified (UTC) | SHA-256 |
| :--- | ---: | ---: | :--- | :--- |
| `src/ServerScriptService/Database/SaveMigrationRunner.luau` | 18,607 | 543 | `2026-12-19T11:57:22.0071507Z` | `2E08241230850A092843C1BC2D9E2BF5393E3A399049FC738343FA529286DBEF` |
| `reviews/milestone-3/stage-3b/SaveMigrationRunner.luau` | 18,607 | 543 | `2026-12-19T11:57:22.0071507Z` | `2E08241230850A092843C1BC2D9E2BF5393E3A399049FC738343FA529286DBEF` |
| `reviews/milestone-3/stage-3b/run_stage3b_tests.ps1` | 51,015 | 1,146 | `2026-12-19T11:57:56.8342429Z` | `B4C0DA0C9B685278B2293507AD2DA61CCCE6F7CD0EC7C3F2CB91857F53A0AB08` |
| `reviews/milestone-3/stage-3b/stage3b_bundle.luau` | 228,527 | 6,331 | `2026-12-19T11:58:15.4843901Z` | `43543644BD648C41A5FC931BEB800D667843A3B1BAAC1B21CB91BF0C47A8B6B5` |
| `reviews/milestone-3/stage-3b/REVIEW_REPORT.md` | *(this file)* | — | `2026-12-19` | *(reported in commit summary)* |

**Unchanged Stage 3A files (regression check):**
- `src/ServerScriptService/Database/SaveSerializer.luau`: `15,878` bytes, `489` lines, `2026-12-19T10:52:42.5580364Z`, SHA-256 `90CF32C6FC53D347D0AE695701F580428AD30263F7F7C7090553775B56D6D18D`
- `src/ServerScriptService/Database/ServerSaveValidator.luau`: `63,743` bytes, `1,710` lines, `2026-12-19T11:18:39.0960979Z`, SHA-256 `74AB868492FC24F4B7D6ECD7E89A6C1FC23DAFD06EBD93A71F74C4DFCB87A8AC`

**Line-length sanity check:** `SaveMigrationRunner.luau` has `543` lines and **0 lines over 100 characters** (does **not** replace `stylua`).

---

## 3. Current API & Failure Codes — `SaveMigrationRunner.luau`

- Exported constant: `SaveMigrationRunner.MAX_EXTRACTED_ISSUES = 256`
- Exported types: `MigrationStepFn`, `MigrationRegistry`, `MigrationStatus` (8 variants — `"UninitializedSkipped"` removed), `MigrationResult`, `PostValidatorFn`
- Exported functions: `MigrateWithRegistry(...)`, `MigrateEnvelopeIfNeeded(...)`
- Production version constants: `SchemaConstants.MIN_SUPPORTED_SCHEMA_VERSION = 1`, `SchemaConstants.CURRENT_SCHEMA_VERSION = 1` (zero historical production migrations).
- Distinct post-validator failure codes:
  - `"PostValidatorError"` (validator threw)
  - `"PostValidatorIssueLimitExceeded"` (`#issues > 256`, aborted immediately at entry `257`)
  - `"InvalidPostValidatorReport"` (non-table/metatable report, non-boolean `isValid`, non-table/metatable `issues`, invalid/non-positive/non-integer keys, sparse array, or malformed/metatable issue entry)
  - `"PostValidationFailed"` (`isValid = false` with empty `issues`)
  - copied validator issues (`isValid = false` with `1..256` valid issues)

---

## 4. Behavioral Tests (24 Defined)

**Totals:** `24` defined | **`0` passed | `0` failed | `24` NOT EXECUTED** (blocked by sandbox `System.UnauthorizedAccessException: Access is denied` when launching `luau`).

| # | Test Name | Status |
| ---: | :--- | :--- |
| 1 | `SMR-01 Production v1 envelope returns AlreadyCurrent with isolated deep copy` | NOT EXECUTED |
| 2 | `SMR-02 Production rejects unsupported historical versions (v0, negative)` | NOT EXECUTED |
| 3 | `SMR-03 Production rejects future schema versions (v2, v99)` | NOT EXECUTED |
| 4 | `SMR-04 Production rejects malformed schema versions and non-table envelopes` | NOT EXECUTED |
| 5 | `SMR-05 Production MigrateEnvelopeIfNeeded rejects invalid v1 envelope via post-validation` | NOT EXECUTED |
| 6 | `SMR-06 Synthetic v1 -> v2 single-step migration succeeds` | NOT EXECUTED |
| 7 | `SMR-07 Multi-version v1 -> v2 -> v3 executes strictly sequentially without yielding` | NOT EXECUTED |
| 8 | `SMR-08 Migration preserves Chronicles, AncestorArchive, Lineage, Knowledge, and SocialLinks` | NOT EXECUTED |
| 9 | `SMR-09 Input immutability on success and mid-chain failure` | NOT EXECUTED |
| 10 | `SMR-10 Stepwise isolation prevents cross-step aliasing and mid-run registry mutation` | NOT EXECUTED |
| 11 | `SMR-11 Determinism: repeated migrations produce deeply equivalent results and idempotent re-run` | NOT EXECUTED |
| 12 | `SMR-12 Missing migration step aborts before executing any step` | NOT EXECUTED |
| 13 | `SMR-13 Bad step outputs fail closed (nil, primitive, unbumped, skipped, downgraded, non-integer)` | NOT EXECUTED |
| 14 | `SMR-14 Unsafe step outputs fail closed without invoking metamethods` | NOT EXECUTED |
| 15 | `SMR-15 Unknown or ambiguous historical fields fail safely rather than being discarded` | NOT EXECUTED |
| 16 | `SMR-16 Post-validation failure handling (invalid, empty issues, throw, malformed report)` | NOT EXECUTED |
| 17 | `SMR-17 Unsafe raw inputs fail closed with zero migration steps and zero metamethod calls` | NOT EXECUTED |
| 18 | `SMR-18 Invalid config, registry, or postValidator arguments throw clear errors` | NOT EXECUTED |
| 19 | `SMR-19 Custom minSupported/current bounds classify v1 unsupported, v4 future, v2->v3 migrated` | NOT EXECUTED |
| 20 | `SMR-20 Frozen registry and frozen rawEnvelope succeed without mutation` | NOT EXECUTED |
| 21 | `SMR-21 Post-validator accepts exactly MAX_EXTRACTED_ISSUES (256) issues` | NOT EXECUTED |
| 22 | `SMR-22 Post-validator rejects oversized issue arrays (257 and 50000) with PostValidatorIssueLimitExceeded` | NOT EXECUTED |
| 23 | `SMR-23 Post-validator rejects sparse arrays, invalid keys, and metatable-bearing report/issues/entries` | NOT EXECUTED |
| 24 | `SMR-24 Wrapper-like Uninitialized record or nil envelope fails closed as CorruptData (never UninitializedSkipped)` | NOT EXECUTED |

---

## 5. Static Verification Results

All six Rokit commands failed in the standard sandbox (`BypassSandbox: false`) with exit code `1` and `System.UnauthorizedAccessException: Access is denied`. Status for every check is **NOT EXECUTED**.

| Check | Exact Command | Status | Exit / Error |
| :--- | :--- | :--- | :--- |
| Behavioral bundle | `luau reviews\milestone-3\stage-3b\stage3b_bundle.luau` | NOT EXECUTED | `1` — `Access is denied` |
| StyLua | `stylua --check src/` | NOT EXECUTED | `1` — `Access is denied` |
| Selene | `selene src/` | NOT EXECUTED | `1` — `Access is denied` |
| Rojo sourcemap | `rojo sourcemap default.project.json -o sourcemap.json` | NOT EXECUTED | `1` — `Access is denied` |
| Luau LSP | `luau-lsp analyze --sourcemap=sourcemap.json --definitions:@roblox="C:\Users\kamal\AppData\Local\Temp\pre_b1a_ws_check3\globalTypes.d.luau" src/` | NOT EXECUTED | `1` — `Access is denied` |
| Rojo build | `rojo build default.project.json -o build/ShadowLifeSimulator.rbxlx` | NOT EXECUTED | `1` — `Access is denied` |

**Commands to run in ordinary Windows PowerShell (from `C:\Projects\ShadowLifeSimulator`):**
```powershell
powershell -NoProfile -ExecutionPolicy Bypass -File reviews\milestone-3\stage-3b\run_stage3b_tests.ps1
stylua --check src/
selene src/
rojo sourcemap default.project.json -o sourcemap.json
luau-lsp analyze --sourcemap=sourcemap.json --definitions:@roblox="C:\Users\kamal\AppData\Local\Temp\pre_b1a_ws_check3\globalTypes.d.luau" src/
rojo build default.project.json -o build/ShadowLifeSimulator.rbxlx
```

---

## 6. Remaining Limitations

1. **Manual Windows PowerShell execution required:** All 24 behavioral tests and all 5 static checks must be executed outside the sandbox before Stage 3B can be approved.
2. **Historical schema field semantics:** No pre-v1 schema exists in the repository; future production migration steps must explicitly reject unknown/ambiguous historical fields rather than silently dropping them.
3. **Duplicate `CheckDataStoreSafe` scan on current-schema validation:** `SaveMigrationRunner` calls `CheckDataStoreSafe` before cloning/classifying, and `ServerSaveValidator.ValidateEnvelope` calls it again (known Stage 3A limitation, preserved to avoid touching Stage 3A).
4. **Live Roblox Studio verification pending:** Module `require` resolution under `ServerScriptService`/`ReplicatedStorage`, live `Instance`/userdata safety checks, and memory/CPU cost of deep-cloning near-limit (`~3.5 MiB`) saves have not yet been tested in Roblox Studio.
5. **External Roblox definitions file:** `luau-lsp` references an external temp file path outside the repository (`globalTypes.d.luau`).
6. **`MAX_EXTRACTED_ISSUES = 256` cap vs. extreme corrupt saves:** A genuinely corrupt save producing more than 256 simultaneous issues from `ServerSaveValidator.ValidateEnvelope` would be rejected with `PostValidatorIssueLimitExceeded` instead of surfacing all individual issues. (Still fails closed cleanly with `envelope = nil`.)
