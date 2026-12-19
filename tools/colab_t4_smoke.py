"""Quick Colab hardware and compiler check. Pass L4 or G4, default T4."""

import importlib.util
import os
import pathlib
import shutil
import subprocess
import sys
import tempfile
import time

start = time.monotonic()


def run(*args, timeout=12):
    result = subprocess.run(args, capture_output=True, timeout=timeout, text=True)
    print((result.stdout + result.stderr)[-1200:], flush=True)
    result.check_returncode()
    return result.stdout.strip()


info = run(
    "nvidia-smi",
    "--query-gpu=name,compute_cap,memory.total,driver_version",
    "--format=csv,noheader",
)
gpu = sys.argv[1] if len(sys.argv) > 1 else "T4"
model, capability = {"T4": ("T4", "7.5"), "L4": ("NVIDIA L4", "8.9"), "G4": ("Blackwell", "12.0")}[gpu]
if model not in info or f", {capability}," not in info or "\n" in info:
    raise RuntimeError("Unexpected GPU")
run("nvcc", "--version")
run("cmake", "--version")
run("g++", "--version")
print(
    "cpu",
    len(os.sched_getaffinity(0)),
    "ninja",
    shutil.which("ninja"),
    "mpmath",
    importlib.util.find_spec("mpmath") is not None,
    flush=True,
)
with tempfile.TemporaryDirectory() as tmp:
    path = pathlib.Path(tmp)
    (path / "probe.cu").write_text(r"""
#include <cstdio>
#include <cuda_runtime.h>
__global__ void f(int* v) { int i=blockIdx.x*blockDim.x+threadIdx.x; v[i]=i*i+7; }
#define TRY(x) do{cudaError_t e=(x);if(e!=cudaSuccess){puts(cudaGetErrorString(e));return 1;}}while(0)
int main(){
 int *d,h[4096]; cudaDeviceProp p;
 TRY(cudaGetDeviceProperties(&p,0)); TRY(cudaMalloc(&d,sizeof h));
 f<<<16,256>>>(d); TRY(cudaGetLastError()); TRY(cudaDeviceSynchronize());
 TRY(cudaMemcpy(h,d,sizeof h,cudaMemcpyDeviceToHost)); TRY(cudaFree(d));
 for(int i=0;i<4096;i++) if(h[i]!=i*i+7) return 2;
 printf("sm_%d%d shared=%zu optin=%zu checked=4096\n",p.major,p.minor,p.sharedMemPerBlock,p.sharedMemPerBlockOptin);
}""")
    run(
        "nvcc",
        "-arch=sm_" + capability.replace(".", ""),
        "-O2",
        str(path / "probe.cu"),
        "-o",
        str(path / "probe"),
        timeout=30,
    )
    run(str(path / "probe"))
print("SMOKE_PASS", round(time.monotonic() - start, 3), flush=True)
