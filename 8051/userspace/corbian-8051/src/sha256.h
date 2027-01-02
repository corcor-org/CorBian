/* SPDX-License-Identifier: LicenseRef-CPUL-1.1 */
#ifndef CORBIAN_SHA256_H
#define CORBIAN_SHA256_H
#include <stddef.h>
#include <stdint.h>
#define SHA256_DIGEST_LEN 32
struct sha256_ctx {
    uint32_t h[8];
    uint64_t total;
    uint8_t buf[64];
    size_t used;
};
void sha256_init(struct sha256_ctx *c);
void sha256_update(struct sha256_ctx *c, const uint8_t *data, size_t len);
void sha256_final(struct sha256_ctx *c, uint8_t out[SHA256_DIGEST_LEN]);
void sha256_hex(const uint8_t digest[SHA256_DIGEST_LEN], char hex_out[65]);
#endif
