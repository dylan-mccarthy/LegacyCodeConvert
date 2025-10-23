# Architecture

## Overview
The BankDay batch application is a single executable (`bankday_batch`) composed of several Fortran modules, each encapsulating a specific concern: type definitions, IO, pricing models, risk aggregation, scenario parsing, and version metadata.

## Layering
```
+-------------------+
|     main_batch    | CLI parsing, orchestration, output path setup
+---------+---------+
          |
          v
+-------------------+
|  io_mod           | Positions ingest, output serialization, logging, report
+---------+---------+
          |
          v
+-------------------+     +------------------+
|  pricing          | <-- |  types           | Kind & constants
+-------------------+     +------------------+
          ^                          ^
          |                          |
+---------+---------+        +-------+--------+
|  risk_mod         |        | scenarios_mod  |
| (PnL + VaR)       |        | (scenario ingest)
+-------------------+        +----------------+

+-------------------+
| version           | App metadata constants
+-------------------+
```

## Execution Sequence
1. Argument parsing & validation.
2. Read positions; compute base PV for each trade.
3. Read scenarios; build shock arrays.
4. Scenario loop (parallel) to compute PnL vector.
5. VaR computation on sorted PnL.
6. Output artifacts generation.
7. Logging & exit.

## Data Structures
- `TradeRec`: holds all trade attributes plus base PV.
- Arrays: `trades(:)`, `ds(:)`, `dr(:)`, `pnl(:)`.

## Concurrency Model
- OpenMP parallelization over the outer scenario loop; inner trade loop sequential within each thread.
- No shared writes except to `pnl(j)` index (distinct per iteration) so race-free.

## Extensibility Points
- New product types: extend `parse_position_line` validation and `compute_pnl` case selection.
- Additional risk metrics: add routines to `risk_mod` (e.g., Expected Shortfall).
- Enhanced logging: new procedures in `io_mod`.
- Scenario enrichment: store scenario ids for worst cases in report JSON.

## Non-Goals / Out of Scope
- Distributed compute across multiple processes.
- Real-time event-driven pricing.
- Complex multi-factor models beyond spot & rate.
