# Risk Calculations

Risk logic centers on scenario-based profit & loss (PnL) generation and Value-at-Risk (VaR) extraction.

## Scenario PnL Simulation
Implemented in `risk_mod::compute_pnl`.

Algorithm:
1. Precompute `base_total` = sum of all `TradeRec%base_pv` (portfolio PV under current market).
2. For each scenario index `j` in `1..nscen`:
   - Initialize `pv_total = 0`.
   - For each trade:
     - Apply scenario shocks: `spot' = spot * (1 + ds(j))`, `rate' = rate + dr(j)`.
     - Reprice trade under shocked inputs.
     - Accumulate into `pv_total`.
   - Set `pnl(j) = pv_total - base_total`.
3. Parallelism: OpenMP `parallel do` over scenarios for performance scaling.

Interpretation:
- Positive PnL => scenario gain relative to current portfolio value.
- Negative PnL => scenario loss.

## Value-at-Risk (VaR)
Implemented in `risk_mod::compute_var`.

Steps:
1. Copy PnL array to `sorted`.
2. Sort ascending via internal quicksort (`risk_mod::sort_real`). Ascending means most negative (worst loss) first.
3. Determine index `k = floor((1 - alpha) * nscen)` (minimum 1). For alpha=0.95 and 1000 scenarios, `k = floor(0.05*1000)=50`.
4. VaR(alpha) = `-sorted(k)` (convert negative loss into positive number).

Characteristics:
- Historical (non-parametric) method: empirical distribution from provided scenarios.
- No scaling for holding period; 1-day implicitly assumed.
- No interpolation between adjacent PnL values (step function quantile).

## Assumptions & Limitations
- Scenario set externally defines risk coverage; quality depends on shock design.
- VaR not sub-additive; no Expected Shortfall (ES) provided.
- Only market risk from spot and rate shocks captured.
- No correlation structure explicitly modeled; joint shocks directly encoded in scenario set.

## Potential Extensions
- Add ES (CVaR) by averaging tail losses beyond VaR index.
- Provide stress scenario reporting (list of worst N scenarios with IDs).
- Include factor sensitivities (delta, vega) for options; key rate duration for bonds.
- Support multi-factor shock dimensions (FX, volatility shifts, credit spreads).
