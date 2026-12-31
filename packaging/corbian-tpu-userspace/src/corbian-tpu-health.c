/* SPDX-License-Identifier: LicenseRef-CPUL-1.1
 * corbian-tpu-health - read-only TPU device and runtime health check.
 * Copyright (c) 2026 CorBian Project <apt@corcor.org>.
 *
 * Skeleton for package corbian-tpu-userspace (0.1.0). It only inspects
 * device node paths and probes an optional runtime library via dlopen;
 * it never writes, maps memory or calls runtime functions. The Cvitek
 * runtime package (corbian-tpu-runtime-cvitek) is not packaged yet.
 *
 * Environment overrides (test/fixture only, ignored when running as root):
 *   CORBIAN_TPU_DEV           default /dev/cvi-tpu0
 *   CORBIAN_TPU_DMA           default /dev/dma_heap/default_cma_region
 *   CORBIAN_TPU_DMA_HEAP      default /dev/dma_heap
 *   CORBIAN_TPU_RUNTIME_LIB   default libcviruntime.so
 *
 * Exit codes: 0 device present, 1 device missing, 2 usage error.
 */
#include <dlfcn.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <sys/stat.h>
#include <unistd.h>

#define TPU_HEALTH_VERSION "0.1.0"
#define DEFAULT_TPU_DEV "/dev/cvi-tpu0"
#define DEFAULT_TPU_DMA "/dev/dma_heap/default_cma_region"
#define DEFAULT_TPU_DMA_HEAP "/dev/dma_heap"
#define DEFAULT_TPU_RUNTIME_LIB "libcviruntime.so"
#define RUNTIME_SYMBOL "CVI_NN_GetModelVersion"
#define RUNTIME_MISSING_MSG "runtime library not installed (corbian-tpu-runtime-cvitek not packaged yet)"

struct runtime_probe {
    const char *lib;
    int available;
    int symbol_present;
    char message[256];
};

static const char *env_or(const char *name, const char *fallback)
{
    const char *v = getenv(name);
    if (v == NULL || v[0] == '\0')
        return fallback;
    if (geteuid() == 0) {
        fprintf(stderr, "corbian-tpu-health: ignoring %s "
                        "(environment overrides are test/fixture only, not allowed as root)\n",
                name);
        return fallback;
    }
    return v;
}

static int path_exists(const char *path)
{
    struct stat st;
    return stat(path, &st) == 0;
}

static void probe_runtime(struct runtime_probe *rp)
{
    void *handle;

    rp->available = 0;
    rp->symbol_present = 0;
    rp->message[0] = '\0';
    handle = dlopen(rp->lib, RTLD_NOW | RTLD_LOCAL);
    if (handle == NULL) {
        snprintf(rp->message, sizeof rp->message, "%s", RUNTIME_MISSING_MSG);
        return;
    }
    rp->available = 1;
    if (dlsym(handle, RUNTIME_SYMBOL) != NULL)
        rp->symbol_present = 1;
    snprintf(rp->message, sizeof rp->message,
             "runtime loaded (symbol presence only, prototype not audited)");
    dlclose(handle);
}

static void print_json_string(const char *s)
{
    putchar('"');
    for (; *s != '\0'; s++) {
        unsigned char c = (unsigned char)*s;
        if (c == '"' || c == '\\') {
            putchar('\\');
            putchar((int)c);
        } else if (c < 0x20) {
            printf("\\u%04x", (unsigned)c);
        } else {
            putchar((int)c);
        }
    }
    putchar('"');
}

static void usage(void)
{
    printf("Usage: corbian-tpu-health [--json] [--help]\n"
           "Read-only TPU health check (skeleton, version %s).\n"
           "Checks %s, %s and %s, and probes %s via dlopen.\n"
           "No writes, no memory mapping, no runtime calls.\n"
           "Exit codes: 0 device present, 1 device missing, 2 usage error.\n"
           "Env overrides (test/fixture only, ignored as root): "
           "CORBIAN_TPU_DEV, CORBIAN_TPU_DMA, CORBIAN_TPU_DMA_HEAP, "
           "CORBIAN_TPU_RUNTIME_LIB.\n",
           TPU_HEALTH_VERSION, DEFAULT_TPU_DEV, DEFAULT_TPU_DMA,
           DEFAULT_TPU_DMA_HEAP, DEFAULT_TPU_RUNTIME_LIB);
}

int main(int argc, char **argv)
{
    int want_json = 0;
    int i;
    const char *dev;
    const char *dma;
    const char *heap;
    int dev_ok;
    int dma_ok;
    int heap_ok;
    struct runtime_probe rp;
    const char *status;

    for (i = 1; i < argc; i++) {
        if (strcmp(argv[i], "--help") == 0 || strcmp(argv[i], "-h") == 0) {
            usage();
            return 0;
        } else if (strcmp(argv[i], "--json") == 0) {
            want_json = 1;
        } else {
            fprintf(stderr, "corbian-tpu-health: unknown option: %s\n", argv[i]);
            usage();
            return 2;
        }
    }

    dev = env_or("CORBIAN_TPU_DEV", DEFAULT_TPU_DEV);
    dma = env_or("CORBIAN_TPU_DMA", DEFAULT_TPU_DMA);
    heap = env_or("CORBIAN_TPU_DMA_HEAP", DEFAULT_TPU_DMA_HEAP);

    dev_ok = path_exists(dev);
    dma_ok = path_exists(dma);
    heap_ok = path_exists(heap);

    rp.lib = env_or("CORBIAN_TPU_RUNTIME_LIB", DEFAULT_TPU_RUNTIME_LIB);
    probe_runtime(&rp);

    status = dev_ok ? "ok" : "device-missing";

    if (want_json) {
        printf("{\"tool\":\"corbian-tpu-health\",\"version\":\"%s\",", TPU_HEALTH_VERSION);
        printf("\"device\":"); print_json_string(dev);
        printf(",\"device_present\":%s", dev_ok ? "true" : "false");
        printf(",\"dma_region\":"); print_json_string(dma);
        printf(",\"dma_region_present\":%s", dma_ok ? "true" : "false");
        printf(",\"dma_heap\":"); print_json_string(heap);
        printf(",\"dma_heap_present\":%s", heap_ok ? "true" : "false");
        printf(",\"runtime_lib\":"); print_json_string(rp.lib);
        printf(",\"runtime_available\":%s", rp.available ? "true" : "false");
        printf(",\"runtime_symbol_present\":%s", rp.symbol_present ? "true" : "false");
        printf(",\"runtime_message\":"); print_json_string(rp.message);
        printf(",\"status\":\"%s\"}\n", status);
    } else {
        printf("corbian-tpu-health %s\n", TPU_HEALTH_VERSION);
        printf("device: %s (%s)\n", dev, dev_ok ? "present" : "missing");
        printf("dma_region: %s (%s)\n", dma, dma_ok ? "present" : "missing");
        printf("dma_heap: %s (%s)\n", heap, heap_ok ? "present" : "missing");
        if (rp.available)
            printf("runtime: %s (symbol %s: %s; not called, prototype not audited)\n",
                   rp.lib, RUNTIME_SYMBOL, rp.symbol_present ? "present" : "not found");
        else
            printf("runtime: %s\n", rp.message);
        printf("status: %s\n", status);
    }

    return dev_ok ? 0 : 1;
}
