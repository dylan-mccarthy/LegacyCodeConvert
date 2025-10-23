# Overview

BankDay is a simplified end-of-day (EOD) batch risk and pricing engine. It ingests current positions and market shock scenarios, recomputes portfolio valuations under each scenario, and produces:

- Trade-level base present values (PV)
- Scenario profit & loss (PnL) vector
- Value-at-Risk (VaR) metrics at configurable confidence levels (default 95% and 99%)
- A structured JSON run report capturing metadata (run id, durations, parameters)

## Business Purpose
The batch answers: "What is the portfolio's potential loss at given confidence levels given today's positions and a set of hypothetical market moves?" This supports daily market risk monitoring and limits enforcement.

## Scope & Simplifications
- Two instrument types only: Equity European Call options (`EQ_CALL`) and Zero-Coupon Bonds (`ZCB`).
- Market risk factors modeled as relative equity spot shocks (dS) and absolute interest rate shifts (dr).
- No aggregation by desk, book, or counterparty; portfolio treated as a flat list of trades.
- Only vanilla Black-Scholes formula (no dividends, no daycount adjustments) and exponential discounting for bonds.
- Scenarios provided externally as a CSV file (no generation/stochastic processes inside code).
- VaR computed via historical (scenario) simulation using simple sort-based empirical quantile (floor index) without interpolation.

## High-Level Flow
1. Parse command-line arguments (paths, confidence levels, output directory) and early-exit for `--version`.
2. Read positions CSV and validate each trade; compute its base PV under current market inputs.
3. Read scenario CSV listing spot and rate shocks.
4. For each scenario: apply spot and rate shock, reprice all trades, sum scenario PV, derive scenario PnL relative to base portfolio PV.
5. Compute VaR metrics from the PnL distribution.
6. Write outputs (PV CSV, binary PnL file, JSON report) and append to run log.

## Core Modules
- `types`: kind and exit code constants.
- `io_mod`: data ingestion, parsing, output serialization, logging, run report creation.
- `pricing`: pricing primitives (normal CDF approximation, Black-Scholes call, ZCB discount formula).
- `risk_mod`: scenario PnL computation and VaR calculation including internal quicksort.
- `scenarios_mod`: scenario file parsing.
- `version`: application metadata.

## Stakeholders
- Risk management: consumes VaR numbers.
- Trading desk: validates pricing of instruments and scenario PnL profile.
- Operations / DevOps: monitors run completion, duration, and artifacts.

## Assumptions & Potential Extensions
See `risk.md` and `pricing.md` for model assumptions; `operations_runbook.md` for run-time practices; `future` section below lists possible growth areas.

### Future Extensions (Non-Implemented)
- Support for additional products (swaps, forwards, puts).
- Confidence level interpolation & Expected Shortfall (CVaR) calculation.
- Scenario generation engine (e.g., historical market data shocks or Monte Carlo).
- Intraday incremental runs with delta sets.
- Position grouping and reporting by book or risk factor.
