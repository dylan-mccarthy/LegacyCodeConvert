# bankday-js

TypeScript port of the legacy Fortran Bankday risk & pricing batch engine with streaming scenario valuation, golden baseline validation, and performance benchmarking.

## Quick Start

```bash
npm install
npm run build
npm run dev
```

Outputs (default small dataset) go to `out/` (mirrors Fortran `out`):
- `pricing.csv` – Per-trade base scenario PV
- `pnl.csv` – Portfolio PnL per scenario
- `var.csv` – VaR95 & VaR99 in one line

## Key Documentation
- Migration / architecture plan: `plan.md`
- Testing & validation methodology: `docs/testing-methodology.md`

## Scripts
- `npm run dev` – Run batch runner directly (ts-node ESM).
- `npm run build` – Compile TypeScript to `dist/`.
- `npm test` – Unit + golden diff tests (adaptive to dataset size).
- `npm run lint` – ESLint checks.
- `npm run format` – Prettier formatting.
- `npm run data:gen:large` – Generate large synthetic datasets (20k trades / 1k scenarios by default) into `../bankday/data/`.
- `npm run benchmark` – Time batch run for small + large datasets (if large files exist).
- `npm run baseline:extract` – Recreate `pnl.json` from Fortran binary output (`../bankday/out/pnl.bin`).
- `npm run baseline:hash` – Update `manifest.json` integrity hashes for golden fixtures.

## Testing Methodology (Summary)
1. **Unit Tests**: Validate pricing math & streaming services.
2. **Golden Diff**: Compare PV / PnL / VaR vs. Fortran baseline when dataset matches canonical small inputs.
3. **Adaptive Assertions**: For large synthetic datasets, tests assert structural sanity (no strict numeric comparison as distribution changes).
4. **Integrity Hashing**: `manifest.json` captures SHA256 for fixture drift detection (future: enforce in CI).
5. **Benchmarking**: Ensures streaming approach scales without OOM (previous naïve cross-product failed on 20M PV rows).

Full detail in `docs/testing-methodology.md`.

## Regenerating Golden Baseline
1. Run legacy Fortran engine to produce fresh outputs (binary `pnl.bin`, `pv.csv`, `report.json`).
2. Extract PnL JSON:
	```bash
	npm run baseline:extract
	```
3. Update / replace `pv.csv` & `report.json` if needed.
4. Re-hash:
	```bash
	npm run baseline:hash
	```
5. Commit changes (review hash diff).

## Environment Variables
| Name | Purpose | Default |
|------|---------|---------|
| `BANKDAY_POSITIONS_PATH` | Positions CSV | `../bankday/data/positions.csv` |
| `BANKDAY_SCENARIOS_PATH` | Scenarios CSV | `../bankday/data/scenarios.csv` |
| `BANKDAY_OUTPUT_PATH` | Output directory override | `out` (auto swaps to `out_large` for *_large.csv inputs) |
| `BANKDAY_TOL_PV` | PV tolerance | `1e-6` |
| `BANKDAY_TOL_PNL` | PnL tolerance | `1e-6` |
| `BANKDAY_TOL_VAR` | VaR tolerance | `1e-6` |

## Performance (Current Snapshot)
| Dataset | Trades | Scenarios | JS Streaming (~ms) | Notes |
|---------|--------|-----------|--------------------|-------|
| small (baseline) | 3 | 5 | ~218 | Fortran ~160ms earlier measurement |
| large (synthetic) | 20,000 | 1,000 | ~1,880 | Memory stable (no OOM) |

Further optimizations (SIMD, worker threads) are optional future work.

## Differences vs. Fortran Implementation
- Streaming portfolio PnL accumulation instead of full cross-product PV grid.
- Reduced output size (one PV per trade, not per trade-scenario pair).
- Adaptive tests to allow large-scale performance runs without polluting golden baseline.
- Type validation + structured logging.

## Contributing / Next Steps
- Add hash verification test.
- Introduce relative tolerance component.
- Parallelization for very large scenario sets.

## License
Internal / TBD.
