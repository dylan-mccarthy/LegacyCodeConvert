# syntax=docker/dockerfile:1
FROM ubuntu:24.04

ARG DEBIAN_FRONTEND=noninteractive
RUN apt-get update && apt-get install -y --no-install-recommends gfortran ca-certificates && rm -rf /var/lib/apt/lists/*

WORKDIR /opt/bankday
COPY engine/ engine/
COPY data/ data/
COPY scripts/ scripts/
COPY README.md .

# Build
RUN make -C engine

ENV OMP_NUM_THREADS=4

# Default entry runs sample batch
ENTRYPOINT ["/opt/bankday/engine/bankday_batch"]
CMD ["--positions", "/opt/bankday/data/positions.csv", "--scenarios", "/opt/bankday/data/scenarios.csv", "--out", "/opt/bankday/out", "--alpha95", "0.95", "--alpha99", "0.99"]
