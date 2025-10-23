# Glossary

| Term | Definition |
|------|------------|
| Base PV | Present value of a trade under current (unshocked) market inputs when positions are ingested. |
| Scenario | A pair of shocks (dS, dr) applied uniformly to all trades. |
| dS | Relative equity spot shock (fractional). Example: -0.05 means spot decreases by 5%. |
| dr | Absolute interest rate shift. Example: 0.0025 adds 25 bps to rate. |
| PnL | Profit or Loss for a scenario: scenario portfolio PV minus base portfolio PV. |
| VaR | Value-at-Risk: quantile-based loss threshold at confidence level alpha. Computed as negative of PnL at index floor((1-alpha)*N). |
| EQ_CALL | Equity European call option instrument type in positions file. |
| ZCB | Zero-Coupon Bond instrument type in positions file. |
| Tenor | Time to maturity in years used directly in pricing formulas. |
| Black-Scholes | Option pricing model assuming lognormal spot, constant volatility, continuous compounding. |
| Historical Simulation | VaR method using empirical distribution from given scenarios without parametric assumptions. |
| alpha95/alpha99 | Confidence levels used for VaR calculation; define tail probability (1-alpha). |
| Run ID | ISO timestamp string marking execution instance, used in report and log. |
| Portfolio PV | Sum of base PVs across all trades. |
| OpenMP | Parallelization API used for distributing scenario computations across threads. |
