# CERN lxplus GPU Workflow

This repository contains general scripts and templates for interacting with GPUs on the CERN lxplus cluster via HTCondor. Everything is pre-configured to help you query resources, run interactive sessions, perform stress tests, and submit real batch jobs (using a ParT training pipeline as an example).

## 📁 File Structure

| File | Purpose |
|------|---------|
| `gpu_query.sh` | Queries available GPUs on the HTCondor pool and displays their status. |
| `gpu_stress_test.py` | Python script to test GEMM throughput, VRAM bandwidth, and max memory. |
| `gpu_stress_test_job.sh`| Shell wrapper for the stress test to set up the LCG environment on the worker node. |
| `gpu_stress_test.sub` | HTCondor submit file for running the stress test as a batch job. |
| `gpu_interactive.sub` | Base submit file for requesting an interactive GPU session. |
| `run_gpu.sh` | Wrapper script to request an interactive GPU session and SSH into it automatically. |
| `submit_job_template.sh`| A template script to submit real workloads (like ParT training) to HTCondor. |
| `job_payload_template.sh`| The actual payload script that runs on the worker node (environment setup, data staging, execution). |

## 🚀 Usage Guide

### 1. Querying GPU Resources

To see how many GPUs are available, what models they are, and which ones are currently free:
```bash
bash gpu_query.sh
```

### 2. Interactive GPU Sessions

If you need a GPU for interactive debugging or development, use the `run_gpu.sh` wrapper. It will submit a job, wait for allocation, and SSH you into the node.

```bash
# Default: Request a workday (8 hours) session with any GPU >= 32GB VRAM
bash run_gpu.sh

# Request a 3-day session with an H200 GPU
bash run_gpu.sh testmatch H200
```
*(Valid flavours: `espresso`, `microcentury`, `longlunch`, `workday`, `tomorrow`, `testmatch`, `nextweek`)*

### 3. Running the GPU Stress Test

To run the stress test as a batch job to verify GPU performance:
```bash
# Create logs directory if it doesn't exist
mkdir -p logs/gpu_stress_test

# Submit the stress test
condor_submit gpu_stress_test.sub

# Check status
condor_q
```

### 4. Submitting a Real Job (Batch Mode)

For long-running tasks like model training (e.g., ParT), use the provided templates.

1. **`submit_job_template.sh`**: Handles the condor submission. It dynamically generates a `.sub` file and creates a unique `JOB_TAG` and log directory.
2. **`job_payload_template.sh`**: This is what actually runs on the GPU node. It sets up the LCG environment, stages data to the local scratch space (to avoid EOS bottlenecks), runs the training workload, and cleans up.

To run a test submission:
```bash
# Dry run to see what it would do
bash submit_job_template.sh --dry-run

# Actual submission
bash submit_job_template.sh
```
