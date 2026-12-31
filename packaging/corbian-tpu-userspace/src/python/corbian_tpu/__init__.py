# SPDX-License-Identifier: LicenseRef-CPUL-1.0
"""CorBian TPU user-space binding (skeleton, CPUL-1.0 only).

Pure standard-library wrapper for the SG2000 TPU node (/dev/cvi-tpu0).
No binaries are vendored; the Cvitek runtime package
(corbian-tpu-runtime-cvitek) is pending licence clarification and not
packaged yet. All functions are read-only.

Environment overrides (for host tests and fixtures):
  CORBIAN_TPU_DEV          default /dev/cvi-tpu0
  CORBIAN_TPU_DMA          default /dev/dma_heap/default_cma_region
  CORBIAN_TPU_DMA_HEAP     default /dev/dma_heap
  CORBIAN_TPU_RUNTIME_LIB  override runtime library path
"""

import ctypes
import ctypes.util
import os

__version__ = "0.1.0"

__all__ = [
    "__version__",
    "DEFAULT_DEVICE",
    "DEFAULT_DMA_HEAP",
    "DEFAULT_DMA_REGION",
    "RUNTIME_PACKAGE",
    "RUNTIME_SYMBOL",
    "device_status",
    "runtime_library",
    "runtime_available",
    "model_version",
]

DEFAULT_DEVICE = "/dev/cvi-tpu0"
DEFAULT_DMA_HEAP = "/dev/dma_heap"
DEFAULT_DMA_REGION = "/dev/dma_heap/default_cma_region"
RUNTIME_PACKAGE = "corbian-tpu-runtime-cvitek"
RUNTIME_SYMBOL = "CVI_NN_GetModelVersion"


def _env_path(name, default):
    value = os.environ.get(name)
    return value if value else default


def device_status():
    """Return a read-only status dict for the TPU device and DMA heap."""
    dev = _env_path("CORBIAN_TPU_DEV", DEFAULT_DEVICE)
    dma = _env_path("CORBIAN_TPU_DMA", DEFAULT_DMA_REGION)
    heap = _env_path("CORBIAN_TPU_DMA_HEAP", DEFAULT_DMA_HEAP)
    device_present = os.path.exists(dev)
    return {
        "device": dev,
        "device_present": device_present,
        "dma_heap": heap,
        "dma_heap_present": os.path.isdir(heap),
        "dma_region": dma,
        "dma_region_present": os.path.exists(dma),
        "ok": device_present,
    }


def runtime_library():
    """Return the runtime library path/name, or None if not found."""
    override = os.environ.get("CORBIAN_TPU_RUNTIME_LIB")
    if override:
        return override
    return ctypes.util.find_library("cviruntime")


def runtime_available():
    """True if the Cvitek runtime library can be located."""
    override = os.environ.get("CORBIAN_TPU_RUNTIME_LIB")
    if override:
        return os.path.exists(override)
    return ctypes.util.find_library("cviruntime") is not None


def model_version():
    """Return the runtime model version, or None.

    The symbol CVI_NN_GetModelVersion is only probed as present; it is not
    called because its prototype has not been audited yet (open question 1
    in docs/TPU-USERS-PACKAGE.md). Returns None when the runtime package
    (corbian-tpu-runtime-cvitek) is not installed or the symbol is absent.
    """
    lib = runtime_library()
    if not lib:
        return None
    try:
        handle = ctypes.CDLL(lib)
    except OSError:
        return None
    # Symbol presence check only; do not call an unaudited prototype.
    if not getattr(handle, RUNTIME_SYMBOL, None):
        return None
    return None
