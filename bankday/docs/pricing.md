# Pricing Models

BankDay implements two pricing formulas for supported instruments.

## Equity European Call Option (Type `EQ_CALL`)
- Model: Black-Scholes (no dividends, continuous compounding).
- Formula: `price = S * N(d1) - K * e^{-rT} * N(d2)` where:
  - `d1 = (ln(S/K) + (r + 0.5σ^2)T) / (σ√T)`
  - `d2 = d1 - σ√T`
  - `N(·)` is the standard normal cumulative distribution function.
- Implementation details:
  - Normal CDF approximation via Abramowitz & Stegun polynomial (pricing::norm_cdf).
  - Input validation: all positive for spot, strike, vol, tenor, notional; rate can be >= 0.
  - Under scenario shock: spot scaled by `(1 + dS)` and rate shifted by `dr`.

## Zero-Coupon Bond (Type `ZCB`)
- Model: Continuous discounting.
- Formula: `price = Notional * e^{-rT}`.
- Scenario rate shock: `r' = r + dr`.

## Present Value (PV) Handling
- Base PV computed on ingest and stored in `TradeRec%base_pv`.
- Scenario PV computed inside loop; aggregate portfolio scenario PV forms basis of PnL.
- PnL per scenario: `scenario_portfolio_pv - base_total_pv`.

## Numerical Stability & Constraints
- Checks ensure PV is finite via `is_finite` after computation.
- Rejects lines where required positive conditions fail, triggering parse error.

## Model Simplifications / Assumptions
- No volatility surface or term structure; single flat inputs per trade.
- No dividends or foreign exchange adjustments.
- No daycount conventions; tenor treated as year fraction already.
- No credit risk, no bid/ask spreads.

## Potential Enhancements
- Add dividend yield `q` in Black-Scholes: `S e^{-qT}` adjustment.
- Introduce discrete compounding or yield curves for discounting.
- Additional instruments: puts (parity), forwards, swaps.
- Greeks computation for sensitivity reporting.
