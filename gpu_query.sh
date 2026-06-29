#!/bin/bash
# ============================================================
# CERN lxplus GPU Resource Query Tool
# Usage: bash gpu_query.sh
# ============================================================

echo "=============================================="
echo "  CERN lxplus GPU Resource Overview  $(date '+%Y-%m-%d %H:%M')"
echo "=============================================="

echo ""
echo "📊 [1] GPU Model × Count Statistics"
echo "----------------------------------------------"
condor_status -const 'TotalGPUs > 0' \
    -af GPUs_DeviceName GPUs_GlobalMemoryMb 2>/dev/null \
    | sort | uniq -c | sort -rn \
    | awk '{vram_gb = $NF / 1024; $NF = sprintf("(%d GB)", vram_gb); print}'

echo ""
echo "🟢 [2] Currently Idle GPUs (Ready to claim)"
echo "----------------------------------------------"
printf "%-35s %-28s %8s %5s\n" "Machine" "GPU" "VRAM" "Free"
condor_status -const 'TotalGPUs > 0 && GPUs >= 1 && State == "Unclaimed"' \
    -af Machine GPUs_DeviceName GPUs_GlobalMemoryMb GPUs 2>/dev/null \
    | sort -t' ' -k3,3rn \
    | awk '{
        # Find the last two fields: VRAM_MB and GPUs_free
        n = NF
        free = $n
        vram_mb = $(n-1)
        vram_gb = sprintf("%d GB", vram_mb / 1024)
        machine = $1
        gpu = ""
        for (i=2; i<=n-2; i++) gpu = gpu (gpu ? " " : "") $i
        printf "%-35s %-28s %8s %5s\n", machine, gpu, vram_gb, free
    }'

echo ""
echo "🔥 [3] Large VRAM GPU Status (>=32GB)"
echo "----------------------------------------------"
printf "%-35s %-25s %8s %5s %-12s %-8s\n" "Machine" "GPU" "VRAM_MB" "Free" "State" "Activity"
condor_status -const 'TotalGPUs > 0 && GPUs_GlobalMemoryMb >= 32000' \
    -af Machine GPUs_DeviceName GPUs_GlobalMemoryMb GPUs State Activity 2>/dev/null \
    | sort -t' ' -k3,3rn \
    | while read m g1 g2 mem free state act; do
        # Handle multi-word GPU names (e.g. "NVIDIA H100 NVL")
        if [ "$act" = "" ]; then
            # 2-word GPU name
            printf "%-35s %-25s %8s %5s %-12s %-8s\n" "$m" "$g1" "$g2" "$mem" "$free" "$state"
        else
            printf "%-35s %-25s %8s %5s %-12s %-8s\n" "$m" "$g1 $g2" "$mem" "$free" "$state" "$act"
        fi
    done

echo ""
echo "📋 [4] Current GPU Job Queue"
echo "----------------------------------------------"
condor_q -all -const 'RequestGPUs > 0' -total 2>/dev/null

echo ""
echo "=============================================="
echo "Submit command: condor_submit -interactive gpu_interactive.sub"
echo "=============================================="
