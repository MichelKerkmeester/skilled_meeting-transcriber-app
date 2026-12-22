// ───────────────────────────────────────────────────────────────
// MODULE: Local VQE Bridge
// ───────────────────────────────────────────────────────────────
// SPDX-License-Identifier: Apache-2.0
#ifndef TRANSCRIBER_LOCALVQE_BRIDGE_H
#define TRANSCRIBER_LOCALVQE_BRIDGE_H

#include <stdint.h>

#ifdef __cplusplus
extern "C" {
#endif

typedef struct TranscriberLocalVQEContext TranscriberLocalVQEContext;

TranscriberLocalVQEContext *transcriber_localvqe_create(
    const char *model_path,
    const char *library_path,
    int threads,
    char *error_buffer,
    int error_buffer_length
);

void transcriber_localvqe_destroy(TranscriberLocalVQEContext *context);
void transcriber_localvqe_reset(TranscriberLocalVQEContext *context);

int transcriber_localvqe_process_frame_f32(
    TranscriberLocalVQEContext *context,
    const float *mic,
    const float *reference,
    int hop_samples,
    float *output
);

int transcriber_localvqe_sample_rate(TranscriberLocalVQEContext *context);
int transcriber_localvqe_hop_length(TranscriberLocalVQEContext *context);
const char *transcriber_localvqe_last_error(TranscriberLocalVQEContext *context);

#ifdef __cplusplus
}
#endif

#endif
