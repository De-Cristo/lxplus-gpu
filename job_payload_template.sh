#!/bin/bash
# ============================================================
# Example Job Payload (Based on ParT Training Workflow)
# Runs on the HTCondor worker node.
# ============================================================
set -euo pipefail

# Arguments passed from submit_job_template.sh
JOB_TAG=${1:-"default_job"}
SCRATCH_ROOT=${TMPDIR:-/tmp}/${USER:-user}/$JOB_TAG

echo "=== Starting Job Payload ==="
echo "Hostname: $(hostname)"
echo "Date:     $(date)"
echo "Job Tag:  $JOB_TAG"
echo "Scratch:  $SCRATCH_ROOT"
echo ""

# 1. Setup environment (e.g. LCG CUDA setup)
LCG_SETUP=/cvmfs/sft.cern.ch/lcg/views/LCG_108_cuda/x86_64-el9-gcc13-opt/setup.sh
if [[ -r "$LCG_SETUP" ]]; then
    set +u
    source "$LCG_SETUP"
    set -u
    echo "LCG environment loaded."
else
    echo "LCG setup not found; using current environment."
fi

# 2. Stage data (e.g. copying from EOS to local scratch)
mkdir -p "$SCRATCH_ROOT"
echo "Staging data..."
# Example: xrdcp root://eosuser.cern.ch//eos/user/u/user/data.root $SCRATCH_ROOT/
# Simulate staging:
sleep 2

# 3. Run the main workload (e.g. ParT Training)
echo "Running the main training/processing workload..."
# Example: python3 train.py --data $SCRATCH_ROOT/data.root
# Simulate workload:
nvidia-smi || echo "nvidia-smi not found"
sleep 5

# 4. Clean up scratch space (optional, depending on your workflow)
echo "Cleaning up..."
rm -rf "$SCRATCH_ROOT"

echo "=== Job Completed ==="
