# Error Handling Strategy

## Exit Codes
Defined in `types` module:
- `EXIT_SUCCESS = 0`
- `EXIT_BAD_INPUT = 2` (missing file or cannot open)
- `EXIT_PARSE_ERROR = 3` (header mismatch, malformed line, field validation failure)
- `EXIT_NUMERIC_FAIL = 4` (non-finite PV result)
- `EXIT_OUTPUT_FAIL = 5` (unable to write output artifact)

## Detection Points
| Stage | Possible Errors | Code |
|-------|-----------------|------|
| Positions open/read | File missing, open failure | BAD_INPUT |
| Positions header | Mismatch | PARSE_ERROR |
| Field parse | Non-numeric or wrong count | PARSE_ERROR |
| Validation | Negative/zero constraints | PARSE_ERROR |
| PV compute | Non-finite (NaN/Inf) | NUMERIC_FAIL |
| Scenario file | Missing/open fail | BAD_INPUT |
| Scenario header | Mismatch | PARSE_ERROR |
| Scenario parse | Count mismatch / malformed values | PARSE_ERROR |
| Output writes | File create or write failure | OUTPUT_FAIL |

## Propagation Model
- Each procedure sets `rc` (integer) upon completion.
- Main program checks `rc` immediately after each call and stops with that code if non-success.
- No attempt at partial recovery; fail-fast ensures consistency of output artifacts.

## Defensive Techniques
- Two-pass counting before allocation avoids reallocation complexity.
- Header string equality check prevents accidental schema drift.
- Validation of numeric ranges per instrument type.
- `is_finite` check after PV calculation.

## Logging
- On missing input paths: logs message `missing input paths` then exits.
- On success: appends completion line including run_id and duration in ms.
- Errors before log append may leave only partial or no log entry (improvement opportunity).

## Improvements (Future)
- Structured error logging per stage with timestamps.
- Accumulate multiple validation errors and report summary instead of first-fail.
- Add context (line number) for parse failures.
- Distinguish between permission vs existence for IO errors.
- Graceful cleanup of partially written output directory.
