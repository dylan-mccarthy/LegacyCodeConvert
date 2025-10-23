# Scenarios

The engine consumes externally prepared market shock scenarios.

## File Format
CSV with required header:
```
scenario_id,dS,dr
```
Each subsequent non-empty line provides:
- `scenario_id`: identifier (string token)
- `dS`: relative equity spot shock (e.g., -0.07 for -7%)
- `dr`: absolute interest rate shift (e.g., 0.0025 for +25 bps)

## Parsing Workflow
1. Verify file exists; error if missing.
2. Read and validate header string exactly.
3. First pass counts non-empty data lines.
4. Allocate arrays `ds(count)`, `dr(count)`.
5. Second pass parses each line into scenario id, `dS`, `dr`.
6. Populate arrays; `nscen` set to final count; errors if mismatch.

## Usage in Risk Simulation
- Arrays passed to `compute_pnl` alongside trades.
- Shocks applied uniformly to all trades each scenario.

## Design Considerations
- Separation of scenario id is currently unused in computation; potential for report enrichment.
- No data type inference beyond numeric reading for `dS`, `dr`.
- Empty lines skipped gracefully.

## Assumptions
- Scenario order matters only for reproducibility; VaR sorts PnL losing original order.
- No validation of shock magnitudes or economic plausibility.

## Potential Enhancements
- Store scenario ids in output artifacts (e.g., map worst PnL to id).
- Support additional columns: volatility shift, FX move, credit spread.
- Allow scenario filtering or tagging (base, stress, regulatory).
- Integrate generation methods (historical or Monte Carlo) into codebase.
