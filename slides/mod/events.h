// SPDX-License-Identifier: GPL-2.0-or-later
#pragma once
// The builder may queue ahead. PLAY may copy a prepared event, retaining
// its lock list. Match by identity before accepting a copy; never use the
// most recently built step as a substitute for the event actually heard.
struct pending_note {
    const uint32_t *event;
    uint32_t locks, sound, note;
    unsigned step;
};
static volatile struct pending_note pending[8][8];
static volatile unsigned written[8];
static unsigned started[8];

void slide_built(const uint32_t *ev, unsigned step)
{
    unsigned t=ev[2];
    if (t>=8 || step>=64 || ev[3]!=1) return;
    unsigned n=written[t];
    volatile struct pending_note *p=&pending[t][n&7];
    p->event=0;
    p->step=step;
    p->locks=ev[17];
    p->sound=ev[10];
    p->note=ev[6];
    p->event=ev;
    written[t]=n+1;
}

void slide_start(const uint32_t *ev)
{
    unsigned t=ev[2];
    if (t>=8) return;
    started[t]=0;
    if (ev[3]!=1) return;
    unsigned n=written[t];
    for (unsigned copy=0;copy<2;copy++) for (unsigned i=0;i<8;i++) {
        volatile struct pending_note *p=&pending[t][(n-1-i)&7];
        if (!p->event || (copy ? !ev[17] : p->event!=ev) ||
            p->locks!=ev[17] || p->sound!=ev[10] || p->note!=ev[6]) continue;
        started[t]=p->step+1;
        p->event=0;
        return;
    }
}
