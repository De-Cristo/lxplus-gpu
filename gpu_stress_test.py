#!/usr/bin/env python3
"""
GPU Stress Test — GEMM Throughput + VRAM Bandwidth + Max Memory Allocation
Usage:
    source /cvmfs/sft.cern.ch/lcg/views/LCG_108_cuda/x86_64-el9-gcc13-opt/setup.sh
    python3 gpu_stress_test.py
"""
import time
import sys

try:
    import torch
except ImportError:
    print("\033[33mPyTorch not found.\033[0m")
    print("\033[33mTry: source /cvmfs/sft.cern.ch/lcg/views/LCG_108_cuda/x86_64-el9-gcc13-opt/setup.sh\033[0m")
    sys.exit(1)

if not torch.cuda.is_available():
    print("CUDA not available!")
    sys.exit(1)

dev = torch.device("cuda:0")
props = torch.cuda.get_device_properties(dev)
print(f"GPU: {props.name}")
print(f"VRAM: {props.total_memory / 1024**3:.1f} GB")
print(f"SM Count: {props.multi_processor_count}")
print(f"CUDA Version: {torch.version.cuda}")
print(f"PyTorch Version: {torch.__version__}")
print("=" * 50)

# === Test 1: GEMM Throughput (TFLOPS) ===
print("\n[Test 1] GEMM Throughput (FP32 & FP16)")
for dtype, label in [(torch.float32, "FP32"), (torch.float16, "FP16")]:
    N = 8192
    A = torch.randn(N, N, device=dev, dtype=dtype)
    B = torch.randn(N, N, device=dev, dtype=dtype)
    # warmup
    for _ in range(5):
        C = torch.mm(A, B)
    torch.cuda.synchronize()

    t0 = time.perf_counter()
    iters = 20
    for _ in range(iters):
        C = torch.mm(A, B)
    torch.cuda.synchronize()
    dt = time.perf_counter() - t0

    flops = 2 * N**3 * iters / dt
    print(f"  {label}: {flops/1e12:.1f} TFLOPS  ({dt/iters*1000:.1f} ms/iter)")

# === Test 2: VRAM Bandwidth ===
print("\n[Test 2] VRAM Bandwidth")
size = 256 * 1024 * 1024  # 256M elements = 1GB FP32
x = torch.randn(size, device=dev)
torch.cuda.synchronize()
t0 = time.perf_counter()
for _ in range(50):
    y = x.clone()
torch.cuda.synchronize()
dt = time.perf_counter() - t0
bw = 2 * 4 * size * 50 / dt  # read + write, 4 bytes
print(f"  Bandwidth: {bw/1e9:.0f} GB/s")

# === Test 3: Max Memory Allocation ===
print("\n[Test 3] Max Memory Allocation Test")
tensors = []
allocated = 0
try:
    while True:
        t = torch.randn(256, 1024, 1024, device=dev)  # ~1GB each
        tensors.append(t)
        allocated = torch.cuda.memory_allocated(dev) / 1024**3
except RuntimeError:
    pass
print(f"  Max Available: {allocated:.1f} GB / {props.total_memory/1024**3:.1f} GB")
del tensors
torch.cuda.empty_cache()

print("\n" + "=" * 50)
print("GPU stress test completed successfully!")
