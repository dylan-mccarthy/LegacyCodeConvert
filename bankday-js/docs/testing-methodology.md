# Testing & Validation Methodology

This document explains how the TypeScript port (`bankday-js`) is validated for functional correctness and performance parity against the legacy Fortran engine.

## Goals
- Ensure numerical results (PV, PnL, VaR) remain within tight tolerances vs. the authoritative Fortran baseline.
- Detect accidental functional regressions early (CI-friendly).
- Support scale / performance validation on large synthetic datasets without breaking golden comparisons for the canonical small baseline.
- Provide reproducibility & integrity of test fixtures.

## Layers of Testing

| Layer | Purpose | Tools / Files |
|-------|---------|---------------|
| Unit | Deterministic validation of pricing formulas and risk math in isolation | Vitest (`test/unit/*.test.ts`) |
| Golden Diff | Cross-check PV / PnL / VaR vs. Fortran-produced fixtures | `test/goldenDiff.test.ts` + `test/fixtures/golden/*` |
| Fixture Integrity | Ensure golden artifacts are not silently changed | `scripts/hash_golden.ts` -> `manifest.json` (future: verify in test) |
| Baseline Regeneration | Recreate pnl.json if Fortran baseline is updated | `scripts/extract_fortran_baseline.ts` |
| Performance Benchmark | Time streaming batch on small + large datasets | `scripts/benchmark.ts` (npm `benchmark`) |
| Large Dataset Sanity | Confirm pipeline handles scale without OOM | Same golden test file with adaptive assertions |

## Golden Data
Golden fixtures live under `test/fixtures/golden`:
- `pv.csv` – Base scenario per-trade PVs (canonical small dataset)
- `pnl.json` – Portfolio PnL vector (small dataset only)
- `report.json` – VAR metrics (small dataset only)
- `manifest.json` – SHA256 hashes of all above (integrity ledger)

The golden set reflects the canonical small input CSVs in `../bankday/data/positions.csv` and `scenarios.csv` produced by the original Fortran engine.

### Updating Golden Fixtures
1. Re-run the Fortran engine to produce fresh outputs (outside this repo step, ensures deterministic seeds if required).
2. Extract binary PnL: 
   ```bash
   npm run baseline:extract
   ```
3. Manually update `pv.csv` / `report.json` if they change (or automate similar extraction scripts).
4. Recompute hashes:
   ```bash
   npm run baseline:hash
   ```
5. Commit changes (hash manifest ensures reviewers see intentional diffs).

## Tolerances
Configured via `config.ts` & env vars:
- `BANKDAY_TOL_PV` (default 1e-6)
- `BANKDAY_TOL_PNL` (default 1e-6)
- `BANKDAY_TOL_VAR` (default 1e-6)

These tolerances are absolute differences. For relative error handling, we could extend `approxEqual(a,b,t)` to incorporate `|a-b| <= t + rel * max(|a|,|b|)`.

## Streaming vs. Cross-Product
Original naïve JS implementation materialized `trades x scenarios` PV objects, causing memory blow-up for large sets (e.g. 20k x 1k = 20M rows). The streaming approach computes:
- Base PV per trade once.
- Portfolio PnL per scenario incrementally into a `Float64Array`.

Outputs were reduced to:
- `pricing.csv` – One line per trade (base scenario PV).
- `pnl.csv` – Portfolio PnL per scenario.
- `var.csv` – Single line with `VaR95,VaR99`.

Output directories:
- Small / canonical datasets -> `out/`
- Auto-detected large datasets (filenames containing `_large`) -> `out_large/`
This mirrors the legacy Fortran naming convention and keeps artifacts logically separated without changing configuration for normal runs.

Golden tests now branch:
- If scenario/trade counts match baseline: strict PV/PnL/VAR comparison.
- If larger: only structural sanity + presence checks (to avoid false negatives from different scenario distributions).

## Performance Benchmarking
Run:
```bash
npm run build
npm run benchmark
```
Produces a console table of dataset label, counts, and elapsed ms. Large dataset files (`positions_large.csv` / `scenarios_large.csv`) are generated via:
```bash
npm run data:gen:large
```

## Integrity Hashes
`npm run baseline:hash` updates `manifest.json`. Future enhancement: add a test that recomputes hashes at runtime and fails if mismatched (ensuring fixtures not altered off-record).

## Repro Workflow Summary
```bash
# Install & build
npm install && npm run build
# Run tests (unit + golden)
npm test
# (Optional) Regenerate large dataset
npm run data:gen:large
# Benchmark small + large
npm run benchmark
# Update pnl baseline from Fortran (when needed)
npm run baseline:extract && npm run baseline:hash
```

## Future Enhancements
- Relative + absolute mixed tolerance strategy.
- Fixture hash verification test.
- Parallel scenario chunking (Worker Threads) for multi-core scaling.
- Deterministic RNG seeding for large dataset reproducibility.
- Optional JSON schema validation for generated outputs.

## Acceptance Criteria Recap
- All baseline tests pass within tolerances.
- No OOM on large synthetic dataset.
- Performance remains within an agreed factor (target < 3x Fortran small dataset runtime; currently ~218ms vs 160ms).
- Documentation (this file + README) explains reproducibility path.
