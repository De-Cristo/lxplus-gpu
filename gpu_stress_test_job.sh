#!/bin/bash
# ============================================================
# GPU Stress Test wrapper for HTCondor batch jobs
# Sourced inside the worker node, sets up LCG + runs the test
# ============================================================
set -euo pipefail

# Find the directory of this script
SCRIPT_DIR=$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)

LCG_SETUP=/cvmfs/sft.cern.ch/lcg/views/LCG_108_cuda/x86_64-el9-gcc13-opt/setup.sh

echo "=== GPU Stress Test ==="
echo "Hostname: $(hostname)"
echo "Date:     $(date)"
echo "CUDA_VISIBLE_DEVICES: ${CUDA_VISIBLE_DEVICES:-not set}"
echo ""

if [[ -r "$LCG_SETUP" ]]; then
    set +u
    source "$LCG_SETUP"
    set -u
    echo "LCG environment loaded."
else
    echo "LCG setup not found at $LCG_SETUP; using current environment."
fi

python3 "$SCRIPT_DIR/gpu_stress_test.py"
