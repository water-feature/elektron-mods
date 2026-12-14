// SPDX-License-Identifier: GPL-2.0-or-later
#pragma once
#include "elekloader/sdk_alpha_machine.h"

// Both tables are terminated by a null pointer. Without machine-pages the
// weak SDK table points at core_zero. Never invoke a mod's UI callbacks.
extern const struct cm_machine *const core_machines[];
extern const struct elek_machine *const sdk_alpha_machines[];
static volatile uint16_t machine_masks[128];

// Inclusive ranges: 0..31 has 32 values, 0..32 has 33. Native ranges
// are 8.8 fixed point, while the SDK declares mapped whole units.
static int wide_range(int32_t low, int32_t high, unsigned unit)
{
    return high>low && (uint32_t)high-(uint32_t)low >= 32u*unit;
}

static unsigned native_mask(const struct cm_ui *ui)
{
    if (!ui || ui->page_from>3) return 0;
    int extended=ui->abi==cm_ui_v32 || ui->abi==cm_ui_v33;
    if (!extended && ui->abi!=cm_ui_v3 && ui->abi!=cm_ui_v31) return 0;
    unsigned mask=0;
    for (unsigned k=0;k<(extended?15u:8u);k++) {
        const struct cm_knob *n=k<8 ? &ui->knob[k] : &((const struct cm_ui32 *)ui)->extra[k-8];
        if (n->flags & (CM_DRAW|CM_HIDDEN)) continue;
        if (n->flags & CM_RANGE) {
            if (!wide_range(n->min,n->max,256)) continue;
        } else {
            // OS 1.54 table 0x401aa09c, ids 108..139, +8/+12 min/max.
            // Each bit denotes an inherited range spanning >=32 whole steps.
            static const uint8_t inherited[4]={0xfd,0x8d,0xbd,0xbd};
            if (k>=8 || !(inherited[ui->page_from] & (1u<<k))) continue;
        }
        mask |= 1u<<k;
    }
    return mask;
}

static unsigned sdk_mask(const struct elek_machine *m)
{
    unsigned mask=0;
    if (!m->knobs || m->knob_count>15) return 0;
    for (unsigned k=0;k<m->knob_count;k++) {
        const struct elek_knob *n=&m->knobs[k];
        if (!wide_range(n->min,n->max,1)) continue;
        for (unsigned p=0;p<2;p++) for (unsigned e=0;e<8;e++)
            if (m->pages[p].encoder[e]==n) mask |= 1u<<k;
    }
    return mask;
}

// UI tick only. The loader can append machines after boot. Classify each
// immutable registration once and publish a single word to the render.
void slide_scan(void *ctrl)
{
    static unsigned native_seen, sdk_seen;
    (void)ctrl;
    while (native_seen<128 && core_machines[native_seen]) {
        const struct cm_machine *m=core_machines[native_seen++];
        if ((unsigned)m->id-4u<124 && m->tag==CM_UI_TAG)
            machine_masks[m->id]=native_mask(m->ui);
    }
    while (sdk_seen<32 && sdk_alpha_machines[sdk_seen]) {
        const struct elek_machine *m=sdk_alpha_machines[sdk_seen++];
        if ((unsigned)m->id-4u<124) machine_masks[m->id]=sdk_mask(m);
    }
}

static unsigned slide_src_mask(unsigned a, unsigned b)
{
    if (a>=4 || b>=4) return a==b && a<128 ? machine_masks[a] : 0;
    unsigned mask=0;
    for (unsigned k=0;k<8;k++)
        if (src_continuous(a,17+k) && src_continuous(b,17+k)) mask |= 1u<<k;
    return mask;
}
