# BankDay — End-of-Day Risk & Valuation Batch

## Purpose
Demonstrate a Fortran numeric engine performing batch valuation and risk for a small portfolio (EQ_CALL, ZCB). Reads CSV inputs, produces PV table, scenario P&L binary, and JSON manifest with VaR metrics.

## Build
```
cd bankday/engine
make
```
Binary: `bankday/engine/bankday_batch`

### Standard Make Targets
```
make            # build main binary
make run        # run with sample data
make test       # build + run smoke tests
make install    # install under PREFIX (default /usr/local)
make uninstall  # remove installed files
make dist       # create release tarball in engine/dist/
```
Override installation prefix example:
```
make PREFIX=/opt/bankday install
```

## Tests
Minimal smoke test harness validates pricing, input parsing, scenario processing, P&L and VaR logic.

Run tests:
```
cd bankday/engine
make test
```
Exit code 0 indicates success. Non-zero will print a FAIL message.

## Run (sample data)
```
make run
```
Or manually:
```
./bankday_batch \
  --positions ../data/positions.csv \
  --scenarios ../data/scenarios.csv \
  --out ../out \
  --alpha95 0.95 \
  --alpha99 0.99
```

Outputs written to `bankday/out/`:
* `pv.csv`
* `pnl.bin`
* `report.json`
* `run.log`

### Wrapper Script
Instead of calling the binary directly you can use the convenience wrapper:
```
./bankday/scripts/bankday.sh --positions bankday/data/positions.csv --scenarios bankday/data/scenarios.csv --out bankday/out
```
Show version:
```
./bankday/engine/bankday_batch --version
```

## Data Contracts
Positions CSV header:
```
trade_id,type,ccy,notional,spot,strike,rate,vol,tenor_years
```
Scenarios CSV header:
```
scenario_id,dS,dr
```

## Exit Codes
* 0 success
* 2 bad/missing input files
* 3 parse error
* 4 numeric failure
* 5 output path not writable

## OpenMP
Set threads: `export OMP_NUM_THREADS=8`

## Docker Usage
Build an image:
```
docker build -t bankday:latest bankday
```
Run (ephemeral):
```
docker run --rm bankday:latest
```
Persist outputs to host:
```
mkdir -p out
docker run --rm -v $(pwd)/out:/opt/bankday/out bankday:latest --out /opt/bankday/out
```

## Cron Example
```
45 18 * * 1-5 /path/to/bankday/scripts/run_eod.sh
```

## Extensibility Notes
Add new product pricing routines in `pricing.f90` and extend `Trade` plus parser.

## Versioning
Version constants live in `version.f90`. Display with:
```
./bankday/engine/bankday_batch --version
```

## Distribution Archive
`make dist` produces a tarball `engine/dist/bankday-<date>-<commit>.tar.gz` containing the full source tree.

## Recent Improvements
* Automatic creation of output directory.
* Explicit module encapsulation (private defaults + public API lists).
* Faster quicksort implementation for VaR sorting (replaced insertion sort).
* Consistent JSON numeric formatting (fixed previous asterisks display).
* Added simple test harness and `make test` target.
* Path construction uses `trim(out_dir)` to avoid whitespace issues.

## License
Demo only.
