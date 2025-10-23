# BankDay Documentation

This folder provides business process and technical documentation for the BankDay batch risk & pricing engine written in modern Fortran.

## Contents

| File | Purpose |
|------|---------|
| overview.md | High-level purpose, domain scope, core concepts |
| data_flow.md | Inputs, transformations, outputs, file formats |
| pricing.md | Pricing models implemented (Equity European Call, Zero-Coupon Bond) |
| risk.md | Risk calculations (PnL simulation, VaR) |
| scenarios.md | Scenario ingestion & structure |
| operations_runbook.md | How to run, arguments, operational logging & artifacts |
| glossary.md | Domain & code terminology |

Start with `overview.md` for context, then `data_flow.md` for how data moves through the engine.
