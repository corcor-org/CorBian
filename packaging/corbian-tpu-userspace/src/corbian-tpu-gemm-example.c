/* SPDX-License-Identifier: LicenseRef-CPUL-1.0
 * corbian-tpu-gemm-example - skeleton C example for the SG2000 TPU runtime.
 * Copyright (c) 2026 CorBian Project <apt@corcor.org>.
 *
 * Host-compilable stub for package corbian-tpu-userspace (0.1.0). It looks
 * for the Cvitek runtime library via dlopen and reports whether the
 * audited entry symbol CVI_NN_GetModelVersion is exported. It does NOT
 * call any runtime function and does NOT load a model or kernel.
 *
 * How a kernel would be loaded once the runtime package and audited
 * headers exist (pending clarification, see docs/TPU-USERS-PACKAGE.md):
 *   1. open the model/kernel buffer from a packaged, license-cleared asset,
 *   2. hand it to the Cvitek runtime API (symbols/prototypes to be taken
 *      from the audited cviruntime.h of corbian-tpu-runtime-cvitek),
 *   3. allocate input/output buffers from /dev/dma_heap/default_cma_region,
 *   4. invoke the GEMM kernel and verify the result on hardware.
 * None of these steps is implemented here; no API names are invented.
 *
 * Environment override: CORBIAN_TPU_RUNTIME_LIB (default libcviruntime.so;
 * test/fixture only, ignored when running as root).
 * Exit codes: 0 runtime + symbol present, 1 runtime or symbol missing,
 * 2 usage error (--help returns 0).
 */
#include <dlfcn.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <unistd.h>

#define TPU_GEMM_EXAMPLE_VERSION "0.1.0"
#define DEFAULT_TPU_RUNTIME_LIB "libcviruntime.so"
#define RUNTIME_SYMBOL "CVI_NN_GetModelVersion"
#define RUNTIME_MISSING_MSG "runtime library not installed (corbian-tpu-runtime-cvitek not packaged yet)"

static void usage(void)
{
    printf("Usage: corbian-tpu-gemm-example [--help]\n"
           "TPU GEMM example skeleton (version %s).\n"
           "Probes %s via dlopen and checks symbol %s.\n"
           "No model or kernel is loaded; inference needs the pending\n"
           "corbian-tpu-runtime-cvitek package and audited headers.\n"
           "Env override (test/fixture only, ignored as root): "
           "CORBIAN_TPU_RUNTIME_LIB.\n"
           "Exit codes: 0 runtime + symbol present, 1 missing, 2 usage error.\n",
           TPU_GEMM_EXAMPLE_VERSION, DEFAULT_TPU_RUNTIME_LIB, RUNTIME_SYMBOL);
}

static const char *runtime_lib(void)
{
    const char *v = getenv("CORBIAN_TPU_RUNTIME_LIB");

    if (v == NULL || v[0] == '\0')
        return DEFAULT_TPU_RUNTIME_LIB;
    if (geteuid() == 0) {
        fprintf(stderr, "corbian-tpu-gemm-example: ignoring CORBIAN_TPU_RUNTIME_LIB "
                        "(test/fixture only, not allowed as root)\n");
        return DEFAULT_TPU_RUNTIME_LIB;
    }
    return v;
}

int main(int argc, char **argv)
{
    const char *lib;
    const char *dl_err;
    void *handle;
    int i;

    for (i = 1; i < argc; i++) {
        if (strcmp(argv[i], "--help") == 0 || strcmp(argv[i], "-h") == 0) {
            usage();
            return 0;
        }
        fprintf(stderr, "corbian-tpu-gemm-example: unknown option: %s\n", argv[i]);
        usage();
        return 2;
    }

    lib = runtime_lib();

    handle = dlopen(lib, RTLD_NOW | RTLD_LOCAL);
    if (handle == NULL) {
        dl_err = dlerror();
        fprintf(stderr, "corbian-tpu-gemm-example: %s\n", RUNTIME_MISSING_MSG);
        if (dl_err != NULL)
            fprintf(stderr, "corbian-tpu-gemm-example: dlopen: %s\n", dl_err);
        fprintf(stderr, "corbian-tpu-gemm-example: looked for %s; "
                        "kernel loading is disabled in this skeleton\n", lib);
        return 1;
    }

    if (dlsym(handle, RUNTIME_SYMBOL) == NULL) {
        fprintf(stderr, "corbian-tpu-gemm-example: %s loaded from %s but symbol %s not found\n",
                "runtime library", lib, RUNTIME_SYMBOL);
        dlclose(handle);
        return 1;
    }

    printf("corbian-tpu-gemm-example %s\n", TPU_GEMM_EXAMPLE_VERSION);
    printf("runtime: %s loaded, symbol %s present (not called; prototype not audited)\n",
           lib, RUNTIME_SYMBOL);
    printf("result: no inference executed; model/kernel loading pending "
           "corbian-tpu-runtime-cvitek (see docs/TPU-USERS-PACKAGE.md)\n");
    dlclose(handle);
    return 0;
}
