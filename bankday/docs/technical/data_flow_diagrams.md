# Data Flow Diagrams

The following Mermaid diagrams illustrate key processing paths.

## High-Level Batch Flow
```mermaid
flowchart TD
    A[Start bankday_batch] --> B[Parse CLI args]
    B --> C{Version flag?}
    C -->|Yes| V[Print version & Exit]
    C -->|No| D[Read Positions CSV]
    D --> E[Compute Base PVs]
    E --> F[Read Scenarios CSV]
    F --> G[Scenario Loop: Compute PnL]
    G --> H[Compute VaR]
    H --> I[Write pv.csv]
    I --> J[Write pnl.bin]
    J --> K[Write report.json]
    K --> L[Append run.log]
    L --> M[Exit Success]
```

## Positions Ingestion
```mermaid
sequenceDiagram
    participant Main as main_batch
    participant IO as io_mod
    Main->>IO: read_positions(path)
    IO->>IO: Open file, validate header
    IO->>IO: First pass count lines
    IO->>IO: Allocate trades(count)
    IO->>IO: Parse each line -> TradeRec
    IO->>IO: Compute base_pv per trade
    IO-->>Main: trades(:), ntrades, rc
```

## Scenario PnL Loop
```mermaid
flowchart LR
    subgraph Inputs
        T[trades(:)]
        DS[ds(:)]
        DR[dr(:)]
    end
    T --> L[Base Total PV]
    DS --> S[Scenario Iterator]
    DR --> S
    S --> P[Reprice Trades]
    P --> Acc[Accumulate Scenario PV]
    Acc --> Diff[Compute PnL[j]]
    Diff --> Out[pnl(:)]
```

## VaR Computation
```mermaid
flowchart LR
    A[pnl(:)] --> B[Copy to sorted]
    B --> C[Quicksort ascending]
    C --> D[Compute index k=floor((1-alpha)*N)]
    D --> E[VaR = -sorted(k)]
```

## Output Generation
```mermaid
flowchart TD
    A[Portfolio metrics] --> B[write_pv_csv]
    A --> C[write_pnl_bin]
    A --> D[write_report_json]
    B --> E[Disk]
    C --> E
    D --> E
    E --> F[append_log]
```

## Module Interaction
```mermaid
flowchart TB
    main_batch --> io_mod
    main_batch --> scenarios_mod
    main_batch --> risk_mod
    risk_mod --> pricing
    io_mod --> pricing
    io_mod --> types
    risk_mod --> types
    scenarios_mod --> types
    pricing --> types
    main_batch --> version
```
