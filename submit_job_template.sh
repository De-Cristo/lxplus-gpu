#!/bin/bash
# ============================================================
# Example HTCondor Batch Submission Script (Based on ParT Training)
# Usage: bash submit_job_template.sh [--dry-run]
# ============================================================
set -euo pipefail

SCRIPT_DIR=$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)
PAYLOAD="$SCRIPT_DIR/job_payload_template.sh"

JOB_TAG="job_$(date +%Y%m%d_%H%M%S)"
LOG_DIR="$SCRIPT_DIR/logs/$JOB_TAG"
JOB_FLAVOUR="workday" # Options: espresso, microcentury, longlunch, workday, tomorrow, testmatch, nextweek

DRY_RUN=0
if [[ "${1:-}" == "--dry-run" ]]; then
    DRY_RUN=1
fi

mkdir -p "$LOG_DIR"

if [[ "$DRY_RUN" == "1" ]]; then
    echo "Dry run: not submitting to condor."
    echo "Payload: $PAYLOAD"
    echo "Job tag: $JOB_TAG"
    echo "Log dir: $LOG_DIR"
    exit 0
fi

submit_file=$(mktemp)
trap 'rm -f "$submit_file"' EXIT

cat >"$submit_file" <<EOF
universe = vanilla
executable = /bin/bash
transfer_executable = false
# Uncomment below line to transfer files from local to worker node
# transfer_input_files = path/to/local/file
should_transfer_files = YES
when_to_transfer_output = ON_EXIT

request_GPUs = 1
request_CPUs = 4
request_memory = 64000
getenv = True
requirements = (GPUs_GlobalMemoryMb >= 32000)
+JobFlavour = "$JOB_FLAVOUR"

# Pass any environment variables needed for the job
environment = "JOB_TAG=$JOB_TAG"

output = $LOG_DIR/stdout.log
error = $LOG_DIR/stderr.log
log = $LOG_DIR/condor.log

# Arguments to pass to the payload script
arguments = $PAYLOAD $JOB_TAG
queue
EOF

echo "Submitting batch job..."
echo "Job flavour: $JOB_FLAVOUR"
echo "Job tag:     $JOB_TAG"
echo "Log dir:     $LOG_DIR"

condor_submit "$submit_file"
