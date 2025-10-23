# syntax=docker/dockerfile:1
FROM mcr.microsoft.com/devcontainers/base:ubuntu

ARG DEBIAN_FRONTEND=noninteractive
ARG INSTALL_LFORTRAN=false

# Install Fortran compiler and related tooling
RUN apt-get update \
    && apt-get install -y --no-install-recommends \
        gfortran \
        build-essential \
        cmake \
        make \
        git \
        pkg-config \
        python3 python3-pip python3-venv \
        libopenmpi-dev openmpi-bin \
        liblapack-dev libblas-dev \
        libfftw3-dev \
        curl ca-certificates \
        unzip \
        nodejs npm \
    && apt-get clean \
    && rm -rf /var/lib/apt/lists/*

# Optional LFortran install in separate layer to isolate failures
RUN if [ "$INSTALL_LFORTRAN" = "true" ]; then \
        pip install --no-cache-dir lfortran; \
    else \
        echo "Skipping lfortran (set INSTALL_LFORTRAN=true to enable)"; \
    fi

# Create workspace directory variable
ARG WORKSPACE=/workspaces/LegacyCodeConvert
WORKDIR ${WORKSPACE}

# Default environment variables
ENV FC=gfortran \
    CC=gcc \
    CXX=g++ \
    OMPI_ALLOW_RUN_AS_ROOT=1 \
    OMPI_ALLOW_RUN_AS_ROOT_CONFIRM=1

# Validate Node install (optional lightweight check)
RUN node -v && npm -v || echo "Node installation check failed"

# Add a non-root user (vscode already present in base image)
USER vscode

# Setup script will run via postCreateCommand
