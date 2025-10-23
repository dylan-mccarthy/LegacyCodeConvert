# Performance & Scalability

## Computational Complexity
- Positions ingest: O(N_trades) for parsing.
- Scenario PnL simulation: O(N_trades * N_scenarios).
- VaR computation: O(N_scenarios log N_scenarios) due to quicksort.

## Parallelization
- OpenMP parallel loop over scenarios: each iteration independent except read-only access to `trades(:)` and write to distinct `pnl(j)`.
- Potential improvement: also parallelize trade loop for large trade counts (nested parallel or dynamic scheduling).

## Memory Footprint (Approximate)
- Trades: ~ (size of TradeRec) * N_trades.
- Shock arrays: 2 * 8 bytes * N_scenarios.
- PnL array: 8 bytes * N_scenarios.
- Sorted copy: additional 8 bytes * N_scenarios.

## Micro-Optimizations Considered
- Inlining pricing functions (compiler likely handles).
- Avoid recomputing invariants (e.g., base_total precomputed once).
- Using stream unformatted binary for PnL for faster writes.

## Potential Bottlenecks
- Large scenario sets cause sort cost and memory duplication.
- IO parse overhead for very large CSVs (line-by-line string handling).

## Scaling Strategies
- Replace quicksort with selection algorithms for specific quantiles (without full sort).
- Chunked scenario processing + online VaR approximation for streaming input.
- Vectorization of Black-Scholes operations via arrays of trade parameters.
- Introduce product grouping to reduce repeated case branching.

## Environment Considerations
- Set `OMP_NUM_THREADS` based on core count.
- Use `-O3 -fopenmp` flags (already noted) for aggressive optimization.

## Future Enhancements
- Add performance counters (timing of each stage) to `report.json`.
- Benchmark harness generating synthetic positions/scenarios for regression tracking.
