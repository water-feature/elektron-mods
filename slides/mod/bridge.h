// SPDX-License-Identifier: GPL-2.0-or-later
#pragma once
// Weak imports point to core_zero when the other mod is absent.
// macro_pointer returns the record address in D0, hence the integer ABI.
struct scene_api {
    uint32_t (*held)(void);
    void (*edit)(volatile uint32_t *, uint32_t);
};
extern const struct scene_api taktone_scenes_v1;
