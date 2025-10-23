# Operations Runbook

Guidance for executing and monitoring the BankDay batch process.

## Command-Line Interface
Program: `bankday_batch`

Arguments:
- `--positions <file>`: path to positions CSV.
- `--scenarios <file>`: path to scenarios CSV.
- `--out <dir>`: output directory (default `./out`).
- `--alpha95 <value>`: VaR confidence (default 0.95).
- `--alpha99 <value>`: VaR confidence (default 0.99).
- `--version`: prints application version and exits.

Example:
```
./bankday_batch \
  --positions data/positions.csv \
  --scenarios data/scenarios.csv \
  --out run_2025_10_23 \
  --alpha95 0.95 --alpha99 0.99
```

## Runtime Artifacts (in output dir)
| File | Description |
|------|-------------|
| pv.csv | Trade id, base present value per trade |
| pnl.bin | Binary stream: int64 scenario count then real64 PnL array |
| report.json | Run metadata, VaR metrics, portfolio PV |
| run.log | Append-only log lines (one per run completion) |

## Logging & Monitoring
- Minimal internal logging: only a final completion or early error message appended to `run.log`.
- Exit code communicates status; integrate with scheduling system to alert on non-zero.

## Performance Notes
- Scenario loop parallelized via OpenMP; ensure runtime has appropriate environment (e.g., `OMP_NUM_THREADS`).
- Complexity: O(ntrades * nscen) for PnL, O(nscen log nscen) for VaR sort.

## Failure Modes
| Exit Code | Meaning | Operator Action |
|-----------|---------|-----------------|
| 0 | Success | Validate outputs, archive artifacts |
| 2 | Bad input path (file missing) | Check file paths & permissions |
| 3 | Parse error (header, format) | Inspect offending CSV line; fix format |
| 4 | Numeric failure (non-finite PV) | Review inputs for extreme values |
| 5 | Output write failure | Check disk space, permissions |

## Housekeeping
- Output directory auto-created if missing.
- Recommend date-stamped directory per run for audit retention.

## Operational Enhancements (Future)
- Add start timestamp & error logging lines.
- Integrate structured logging (JSON) for easier ingestion.
- Include scenario id mapping in report for worst PnL cases.
- Add config file support (YAML/TOML) to reduce CLI verbosity.
