# Modules & APIs

## types
Purpose: Centralized kind parameters and exit codes.
Public Items:
- `int64`, `real64`
- `EXIT_SUCCESS`, `EXIT_BAD_INPUT`, `EXIT_PARSE_ERROR`, `EXIT_NUMERIC_FAIL`, `EXIT_OUTPUT_FAIL`

## version
Purpose: Application metadata constants.
Public Items:
- `APP_NAME`, `APP_VERSION`, `APP_COPYRIGHT`

## pricing
Purpose: Pricing primitives.
Public Procedures:
- `norm_cdf(x)` -> real(real64): standard normal CDF approximation.
- `black_scholes_call(spot,strike,rate,vol,tenor)` -> price.
- `zcb_price(notional,rate,tenor)` -> price.

## io_mod
Purpose: Input ingestion & output serialization.
Types:
- `type(TradeRec)` with fields: `trade_id, ttype, ccy, notional, spot, strike, rate, vol, tenor, base_pv`.
Public Procedures:
- `read_positions(path, trades, ntrades, rc)` allocates and populates trade array.
- `write_pv_csv(path, trades, ntrades, rc)` exports base PVs.
- `write_pnl_bin(path, pnl, nscen, rc)` writes binary PnL data.
- `append_log(path, message)` appends text line.
- `write_report_json(path, run_id, ntrades, nscen, portfolio_pv, var95, var99, alpha95, alpha99, compiler, flags, git_commit, duration_ms, notes, rc)` outputs metadata.
Internal Helpers:
- `parse_position_line`, `to_real`, `is_finite`.

## scenarios_mod
Purpose: Scenario file parsing.
Public Procedures:
- `read_scenarios(path, ds, dr, nscen, rc)` -> allocates shock arrays.

## risk_mod
Purpose: Risk simulation and distribution metrics.
Public Procedures:
- `compute_pnl(trades, ntrades, ds, dr, nscen, pnl, rc)` -> scenario PnL vector.
- `compute_var(pnl, nscen, alpha95, alpha99, var95, var99)` -> VaR metrics.
- `sort_real(a)` internal sort utility (public exposure for potential reuse).
Internal Helpers:
- `quicksort`, `partition`.

## main program (bankday_batch)
Purpose: Orchestrates entire batch.
Key Steps:
- Argument parsing (`parse_arg`, `has_flag`).
- Input validation & early exits.
- Timing & run id stamping (`timestamp_iso`).
- Calls IO, scenarios, risk modules.
- Writes outputs & logs completion.

## Design Principles
- Separation of concerns by module responsibility.
- Minimal global state; data passed explicitly via arguments.
- Allocation after counting to size arrays exactly.
- Fail-fast on parse or numeric errors.
