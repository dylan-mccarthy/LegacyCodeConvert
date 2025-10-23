# Data Flow

This document describes the lifecycle of data in the BankDay batch process.

## Inputs
1. Positions file (CSV): `trade_id,type,ccy,notional,spot,strike,rate,vol,tenor_years`
   - Provided path via `--positions <file>` argument.
   - Each line becomes a `TradeRec` after validation.
2. Scenarios file (CSV): `scenario_id,dS,dr`
   - Provided path via `--scenarios <file>` argument.
   - Each line parsed into two arrays: `ds(:)` for relative equity spot shocks, `dr(:)` for absolute rate shifts.
3. Configuration via CLI args:
   - `--alpha95`, `--alpha99` for VaR confidence levels (defaults 0.95, 0.99).
   - `--out` output directory (default `./out`).

## Parsing & Validation
- `io_mod::read_positions` performs two-pass read: count lines then allocate array.
- Each position line parsed into fields, validated by instrument type rules:
  - EQ_CALL: positive spot, strike, vol, tenor, notional; non-negative rate.
  - ZCB: positive notional, tenor; non-negative rate.
- Scenario parser `scenarios_mod::read_scenarios` validates header match and counts rows, loads arrays of length `nscen`.

## Transformation Steps
1. Base PV assignment during positions ingest using pricing functions.
2. Scenario loop (`risk_mod::compute_pnl`):
   - For each scenario index `j`:
     - Shock equity spot: `spot' = spot * (1 + ds(j))`.
     - Shock rate: `rate' = rate + dr(j)`.
     - Recompute trade PV using product-specific formula.
     - Accumulate scenario portfolio PV; derive `pnl(j) = scenario_pv_total - base_total`.
3. VaR quantiles (`risk_mod::compute_var`):
   - Copy PnL array; sort ascending; compute index `k = floor((1 - alpha)*nscen)` minimum 1.
   - VaR = negative of PnL at index (loss as positive number).

## Outputs
Written into output directory (created if missing):
- `pv.csv`: trade_id + base PV (scientific format).
- `pnl.bin`: binary stream file; first record `nscen` (int64), followed by array of `real64` PnL values.
- `report.json`: structured summary (run id, counts, portfolio PV, VaR metrics, configuration, duration).
- `run.log`: appended line per run (start/end events minimal currently only completion message).

## Data Integrity & Error Handling
- Exit codes signal failure types (bad input, parse errors, numeric issues, output failures).
- Parsing functions abort on header mismatch or field count mismatch.
- Numeric validation ensures PV finite and fields logical.
- On any error, program stops with appropriate exit code before producing partial outputs.

## Data Lineage Summary
Positions and scenarios are treated as authoritative inputs. Scenario transformations are deterministic pure functions of inputs. VaR is an empirical risk metric derived solely from PnL distribution.

## Assumptions
- No currency conversion (ccy field informational only).
- Shocks apply uniformly across all trades (no idiosyncratic mapping).
- Rate shocks apply to both option discounting and bond pricing equally.
