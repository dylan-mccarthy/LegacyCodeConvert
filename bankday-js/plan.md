# Bankday Fortran -> JavaScript/TypeScript Conversion Plan

## 1. Objectives
- Modernize the legacy Fortran risk & pricing batch engine into a maintainable, testable JavaScript/TypeScript codebase.
- Preserve financial calculation accuracy (risk metrics, pricing, scenario application) with deterministic outputs matching the Fortran baseline.
- Enable easier integration with web services / cloud deployment (Node.js container) and future UI.
- Improve developer velocity: add automated tests, CI, modular architecture, documentation.

## 2. Current Fortran Inventory (from `bankday/engine`)
| Fortran File | Role (Inferred) |
|--------------|-----------------|
| `main_batch.f90` | Program entry point: orchestrates reading positions & scenarios, calls pricing & risk modules, produces outputs. |
| `io.f90` + `io_mod.mod` | I/O utilities: read CSV input files (`positions.csv`, `scenarios.csv`), write results. |
| `pricing.f90` + `pricing.mod` | Pricing logic: valuation models for positions under base and scenario conditions. |
| `risk.f90` + `risk_mod.mod` | Risk metrics calculations (e.g., sensitivities, exposures, scenario deltas). |
| `scenarios.f90` + `scenarios_mod.mod` | Scenario parsing & transformation (shock application logic). |
| `types.f90` + `types.mod` | Shared derived types / data structures (positions, scenarios, results). |
| `version.f90` + `version.mod` | Version metadata / build info. |
| `test_bankday.f90` | Test harness (manual run) for validating core functions. |
| `Makefile` | Build instructions for gfortran compilation. |

## 3. Target JavaScript/TypeScript Architecture
```
bankday-js/
  src/
    domain/
      types.ts            # Core domain types / interfaces
      position.ts         # Position model logic
      scenario.ts         # Scenario representation & transforms
    services/
      pricingService.ts   # Pricing calculations
      riskService.ts      # Risk metrics
      scenarioService.ts  # Scenario application
    infra/
      fileIO.ts           # Read/write CSV (use fast-csv / papaparse)
      config.ts           # Runtime configuration
      version.ts          # Version metadata
    app/
      batchRunner.ts      # Orchestrates full run (equiv. main_batch)
    utils/
      math.ts             # Numeric helpers (precision wrappers)
  data/
    positions.csv
    scenarios.csv
  test/
    fixtures/            # Sample input/output for golden tests
    unit/                # Unit tests per service
    integration/         # End-to-end batch tests
  scripts/
    run-batch.ts         # CLI entry
  package.json
  tsconfig.json
  README.md
```

### Technology Choices
- Language: TypeScript (strict), transpiled to Node.js (LTS).
- CSV handling: `fast-csv` or `papaparse` (evaluate performance). For small sizes builtin parsing OK.
- Testing: `vitest` (or `jest`) + coverage thresholds.
- Linting/Formatting: `eslint` + `prettier`.
- Dependency injection: lightweight manual pattern (avoid heavy frameworks initially).
- Build: `tsc` only (no bundler) for server-side. Optionally `esbuild` for speed.
- Containerization: Multi-stage Docker (builder + slim runtime). Reuse existing root Dockerfile patterns.

## 4. Core Migration Principles
1. Fidelity First: replicate algorithms exactly before refactoring.
2. One Module at a Time: port types -> IO -> scenarios -> pricing -> risk -> orchestrator.
3. Golden Master Testing: capture Fortran outputs for a fixed input set; ensure JS outputs match within tolerance.
4. Deterministic Floating Point: use Number; if precision mismatch arises, consider `decimal.js` for specific calculations.
5. Incremental Commits: each migrated module gains unit tests + documentation.
6. Performance Baseline: measure Fortran runtime; ensure JS version within acceptable % (define SLA, e.g. <= 2x Fortran for initial release). Optionally accelerate hotspots later via WebAssembly (retain original Fortran via f2c -> C -> wasm if needed).

## 5. Data Type Mapping Strategy
| Fortran Concept | JS/TS Mapping | Notes |
|-----------------|---------------|-------|
| INTEGER | number | Ensure no implicit overflow; define bounds. |
| REAL*8 / DOUBLE PRECISION | number | Validate rounding; use helpers for financial rounding (banker's vs standard). |
| Derived Types | interface / class | Prefer interfaces + pure functions for logic. |
| Arrays (1D) | Typed arrays or number[] | Use `Float64Array` if performance-critical. |
| Modules | Namespaced folders / exported functions | Avoid global state; pass context explicitly. |

## 6. Performance & Numerical Considerations
- Use `Float64Array` for large numeric vectors to mimic double precision.
- Encapsulate math-sensitive routines (e.g., discounting, scenario shocks) in `math.ts` for future WASM swap.
- Add benchmark script using `benchmark.js` or `tinybench` after initial port.
- If drift > tolerance, implement a precision layer (e.g., scaling integers or using decimal library for money values).

## 7. Testing Strategy
| Test Type | Purpose |
|-----------|---------|
| Unit | Validate each service's pure functions (pricing formulas, risk metric calculations). |
| Golden Master | Compare JSON/CSV outputs vs Fortran baseline. |
| Property-Based (later) | Validate invariants (e.g., scenario shock reversibility). |
| Performance Bench | Identify bottlenecks post-migration. |
| Static Analysis | TypeScript + ESLint for contract enforcement. |

### Establish Baseline
1. Run existing Fortran batch with controlled inputs; capture outputs (pricing & risk results). Store under `test/fixtures/golden/`.
2. Hash baseline outputs (SHA256) to detect unintended changes.
3. In CI, run JS version; diff vs baseline with tolerance config file.

## 8. Migration Phases & Milestones
| Phase | Deliverables | Acceptance Criteria |
|-------|--------------|---------------------|
| 0: Prep | Captured baseline outputs, repo scaffolding, tooling configured | CI green, baseline fixtures committed |
| 1: Types & IO | Port `types.f90`, `io.f90` | JS can read inputs producing equivalent in-memory models |
| 2: Scenarios | Port `scenarios.f90` logic | Scenario transformations match baseline |
| 3: Pricing | Port `pricing.f90` | Pricing outputs match baseline within tolerance |
| 4: Risk | Port `risk.f90` | Risk metrics match baseline; unit tests pass |
| 5: Orchestration | Implement `batchRunner.ts` & CLI | End-to-end run matches golden output |
| 6: Performance | Benchmarks, optimize bottlenecks | Meets SLA |
| 7: Hardening | Docs, error handling, logging, versioning | Ready for production container |

## 9. Module-by-Module Mapping
| Fortran | JS Target | Notes |
|---------|-----------|-------|
| `types.f90` | `src/domain/types.ts` | Define Position, Scenario, PricingResult, RiskResult. |
| `io.f90` | `src/infra/fileIO.ts` | Functions: readPositions(), readScenarios(), writeResults(). |
| `scenarios.f90` | `src/services/scenarioService.ts` | applyScenario(position, scenario) etc. |
| `pricing.f90` | `src/services/pricingService.ts` | pricePosition(position, marketData, scenario?). |
| `risk.f90` | `src/services/riskService.ts` | calculateRisk(results, scenarios). |
| `version.f90` | `src/infra/version.ts` | Export version constants; align with package.json. |
| `main_batch.f90` | `src/app/batchRunner.ts` | Orchestrate: load data -> apply scenarios -> pricing -> risk -> output. |
| `test_bankday.f90` | `test/integration/batch.spec.ts` | Automated integration test. |

## 10. Error Handling & Logging
- Introduce a lightweight logger (e.g., `pino`) with structured JSON output.
- Standardize error types: `DataLoadError`, `CalculationError`, `InvariantError`.
- Fail fast on malformed CSV rows; aggregate warnings for non-critical anomalies.

## 11. Configuration & Environment
- `.env` for runtime options: input paths, tolerance thresholds.
- `config.ts` loads & validates env using `zod` schema.

## 12. CI/CD Outline
- GitHub Actions workflow:
  - Install deps & build
  - Run unit + integration tests
  - Compare golden outputs
  - Upload coverage
  - Lint
  - (Optional) benchmark job threshold enforcement
- Release: tag bump triggers Docker image build & publish.

## 13. Risks & Mitigation
| Risk | Impact | Mitigation |
|------|--------|------------|
| Floating point drift | Incorrect risk numbers | Golden tests + precision helper layer |
| Hidden Fortran implicit assumptions | Logic errors | Document each function with discovered assumptions during port |
| Performance regression | Longer batch windows | Profiling & typed arrays, selective WASM later |
| Incomplete test coverage early | Undetected divergences | Enforce coverage gates per phase |
| Coupled module states | Hard to refactor | Make services stateless; pass context explicitly |

## 14. Documentation Plan
- Maintain `README.md` for quick start.
- Each service file header: algorithm summary + original Fortran line refs.
- `docs/` folder (later) for domain explanations & scenario definitions.

## 15. Timeline (Indicative)
| Week | Focus |
|------|-------|
| 1 | Baseline capture, repo scaffold, tooling |
| 2 | Types + IO port + unit tests |
| 3 | Scenarios service + tests |
| 4-5 | Pricing logic port & validation |
| 6 | Risk metrics port & E2E test |
| 7 | Orchestration + golden master pass |
| 8 | Performance tuning & logging |
| 9 | Docs, CI polish, release candidate |

## 16. Immediate Next Actions
1. Capture Fortran baseline outputs (run existing `main_batch` with sample data). Commit under `bankday-js/test/fixtures/golden/`.
2. Initialize Node/TypeScript project scaffolding (package.json, tsconfig, eslint, vitest config).
3. Define domain types & IO layer.
4. Set up GitHub Actions workflow skeleton.
5. Start porting scenario logic.

## 17. Success Criteria
- 100% deterministic match (or documented tolerance) against Fortran golden outputs for pricing & risk.
- >= 85% unit test coverage across services.
- Batch runtime within 2x Fortran original for provided dataset.
- Clear developer onboarding docs (<10 min to first successful run).

---
This plan is intended to be iterative; adjust phases based on findings during deeper inspection of Fortran algorithms.
