#!/usr/bin/env bash
set -euo pipefail

ROOT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
BUILD_DIR="${ROOT_DIR}/sim_build"
mkdir -p "${BUILD_DIR}"
cd "${BUILD_DIR}"

iverilog -g2012 -Wall -o vlndp.vvp \
    "${ROOT_DIR}/rtl/CountLeadingZeros.v" \
    "${ROOT_DIR}/rtl/VLNPD_Std.v" \
    "${ROOT_DIR}/rtl/NPD_Std_Baseline.v" \
    "${ROOT_DIR}/tb/NPD_Ultra_Smart_TB.v"

vvp vlndp.vvp
