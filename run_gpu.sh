#!/bin/bash
# ============================================================
# CERN lxplus GPU Interactive Node Request Wrapper Script (with timer)
# Usage: bash run_gpu.sh [Flavour] [GPU_TYPE]
# Example: bash run_gpu.sh testmatch        (H100+, 3 days)
#          bash run_gpu.sh workday H200      (H200 only, 8 hours)
# Default without arguments is workday + H100+ (>=32GB)
# ============================================================

FLAVOUR=${1:-workday}
GPU_TYPE=${2:-H100}

# Flavour validity check
VALID_FLAVOURS="espresso microcentury longlunch workday tomorrow testmatch nextweek"
if [[ ! " $VALID_FLAVOURS " =~ " $FLAVOUR " ]]; then
    echo "⚠️  Unknown JobFlavour: $FLAVOUR (will be passed to condor as is, valid options: $VALID_FLAVOURS)"
fi

# GPU Type -> VRAM Threshold
case "$GPU_TYPE" in
    H200)
        GPU_MEM_MB=100000
        GPU_LABEL="H200 (>=100GB)"
        ;;
    H100|*)
        GPU_MEM_MB=32000
        GPU_LABEL="H100+ (>=32GB, including H100/H200)"
        ;;
esac

echo "🚀 Submitting GPU job to HTCondor..."
echo "⏳ Requested duration (JobFlavour): $FLAVOUR"
echo "🎮 GPU Type: $GPU_LABEL"
echo "============================================================"

SCRIPT_DIR=$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)

# Submit job (non-interactive), use sleep infinity to occupy the slot
SUBMIT_OUTPUT=$(condor_submit "$SCRIPT_DIR/gpu_interactive.sub" \
    -append "+JobFlavour=\"$FLAVOUR\"" \
    -append "requirements = (GPUs_GlobalMemoryMb >= $GPU_MEM_MB)" \
    -append "executable = /usr/bin/sleep" \
    -append "arguments = infinity" 2>&1)

JOB_ID=$(echo "$SUBMIT_OUTPUT" | grep -oP 'cluster \K\d+')

if [ -z "$JOB_ID" ]; then
    echo "❌ Submission failed, condor_submit output:"
    echo "$SUBMIT_OUTPUT"
    echo "Please check the .sub file and condor configuration, then manually retry."
    exit 1
fi

echo "📋 Job ID: $JOB_ID"

# Foreground synchronous wait, print timer every 60 seconds
START_TIME=$(date +%s)
while true; do
    STATUS=$(condor_q "$JOB_ID" -af JobStatus 2>/dev/null | head -1)
    case "$STATUS" in
        1|"") ;; # Idle or condor not yet synced, keep waiting
        2) # Running!
            MINS=$(( ($(date +%s) - START_TIME) / 60 ))
            echo "✅ GPU node allocated! Waited in queue for ${MINS} minutes"
            break
            ;;
        3|4|6) # Removed/Completed/Error
            echo "⚠️ Job status abnormal (JobStatus=$STATUS), please check:"
            condor_q "$JOB_ID" 2>/dev/null
            echo "Job ID: $JOB_ID, please handle manually."
            exit 1
            ;;
        5) # Held
            echo "⚠️ Job is Held. Hold reason:"
            condor_q "$JOB_ID" -af HoldReason 2>/dev/null
            echo "Manually release: condor_rm $JOB_ID"
            exit 1
            ;;
    esac

    ELAPSED=$(( ($(date +%s) - START_TIME) ))
    MINS=$((ELAPSED / 60))
    [ $MINS -gt 0 ] && echo "⌛ Still queuing for allocation... waited ${MINS} minutes"
    sleep 60
done

# Job is Running, SSH into the node
echo "🔗 Connecting to the GPU node..."
echo "============================================================"
condor_ssh_to_job "$JOB_ID.0"

# User returns here after exiting
echo ""
echo "============================================================"
echo "👋 Disconnected from GPU node. Job is still running."
echo "💡 Reconnect:   condor_ssh_to_job $JOB_ID.0"
echo "🗑️ Free resources: condor_rm $JOB_ID"
echo "============================================================"
